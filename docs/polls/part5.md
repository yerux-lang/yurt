# Part 5: tests

A question dated in the future should not be shown yet. First say what "recent" means, and test it:

<!-- examples/tutorial/src/part5.yx -->
```yerux
/// Published in the last day, and not in the future.
pub fn was_published_recently(published: Int, now: Int) -> Bool {
  return published <= now && published > now - 86400
}
```

Then the list and the pages must leave future questions out:

<!-- examples/tutorial/src/part5.yx -->
```yerux
/// The five newest questions that are already published.
pub fn latest_published(database: view db.Database, now: Int) -> List<db.Row> {
  match database.query("question").filter("published__lte", "{now}").order_by("-published").limit(5).all() {
    Ok(rows) => { return rows.clone() }
    Err(_) => { return List<db.Row>.new() }
  }
}
```

<!-- examples/tutorial/src/part5.yx -->
```yerux
/// Whether there is a question `id` that the public may see.
pub fn is_published(database: view db.Database, id: Int) -> Bool {
  match database.get("question", id) {
    Some(question) => { return question.int("published") <= time.unix_secs() }
    None => { return false }
  }
}
```

The views of part 4 are reused behind that check:

<!-- examples/tutorial/src/part5.yx -->
```yerux
fn detail(state: view part1.State, services: view yurt.Services, context: view yurt.Context, request: view server.Request) -> server.Response {
  if !is_published(services.database, part3.id_of(context)) { return server.text(404, "no such question") }
  return part4.detail(state, services, context, request)
}
```

A test uses a database that lives in memory and a client that runs requests through the same parser and
handler as the server:

<!-- examples/tutorial/tests/tutorial.yx -->
```yerux
fn prepared() -> db.Database {
  let database = db.test_database()
  database.migrate(part7.plan()).unwrap()
  assert(part2.seed(database).unwrap())
  return move database
}
```

<!-- examples/tutorial/tests/tutorial.yx -->
```yerux
test "part 5: questions from the future stay hidden" {
  let now = time.unix_secs()
  assert(part5.was_published_recently(now - 60, now))
  assert(!part5.was_published_recently(now + 60, now))
  assert(!part5.was_published_recently(now - 100000, now))

  let database = prepared()
  var labels = List<String>.new()
  labels.push(String.from("yes"))
  assert(part2.ask(database, "Tomorrow?", now + 86400, labels).unwrap())
  var client = testing.client(part5.application(database.handle(), SECRET).unwrap())
  let page5 = client.get("/").unwrap()
  assert(!page5.body.contains("Tomorrow?"))
  assert_eq(client.get("/2/").unwrap().status, 404)
  assert_eq(client.get("/2/results/").unwrap().status, 404)
}
```

```sh
yerux test src tests
```

[Part 6](part6.md)

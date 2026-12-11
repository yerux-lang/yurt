# Part 7: customizing the admin

The admin takes filters, actions on the selected rows and charts:

<!-- examples/tutorial/src/part7.yx -->
```yerux
// an admin action: start a choice over
fn reset_votes(database: view db.Database, id: Int) -> Result<Bool, String> {
  var pairs = List<(String, String)>.new()
  pairs.push((String.from("votes"), String.from("0")))
  if database.update("choice", id, pairs).is_err() { return Err("could not reset the votes") }
  return Ok(true)
}
```

<!-- examples/tutorial/src/part7.yx -->
```yerux
pub fn admin_pages() -> autoadmin.Site {
  var site = part2.admin_pages()
  var filters = List<String>.new()
  filters.push(String.from("question"))
  site.list_filter("choice", filters)
  site.action("choice", "reset", "Reset the votes", reset_votes)
  site.chart("choice", "question", "Choices per question")
  return move site
}
```

Because `history.migration()` is in the plan, the admin also records who added, changed and deleted
what (`/admin/log/`, and "History" on each row). Every model can be exported as CSV or JSON and imported
back.

## Sessions that survive a restart

So far a restart signed everybody out. With one more migration the sessions are kept in the database:

<!-- examples/tutorial/src/part7.yx -->
```yerux
/// The plan of part 2, plus the sessions in the database.
pub fn plan() -> List<db.Migration> {
  var steps = part2.plan()
  steps.push(auth.sessions_migration())
  return move steps
}
```

<!-- examples/tutorial/src/part7.yx -->
```yerux
pub fn application(database: db.Database, secret: view String) -> Result<yurt.App<part1.State>, String> {
  // signing in now lasts through restarts of the server
  let sessions = auth.configure_stored(secret, server.session_config(), database)?
  var app = yurt.app(part1.State {}, move sessions, part3.pages()?, part5.routes()?)
  app.install(move database, accounts.roles(), admin_pages())
  app.static_files(part6.assets())
  return Ok(move app)
}
```

Run `clearsessions` now and then to delete the expired ones.

That is the whole polls application. The [README](../../README.md) lists what else Yurt brings: groups
and permissions, REST APIs, WebSockets, background jobs, e-mail, caching and translations.

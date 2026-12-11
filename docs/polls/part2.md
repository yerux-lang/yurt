# Part 2: models, migrations and the admin

The data is described by **migrations**: ordered steps that are applied once and remembered. A question
has a text and a publication time; a choice belongs to a question.

<!-- examples/tutorial/src/part2.yx -->
```yerux
// a question and its choices, as the models.py of the Django tutorial
fn polls_models() -> db.Migration {
  var question = List<db.Field>.new()
  question.push(db.text("text"))
  question.push(db.integer("published").ordered_index())

  var choice = List<db.Field>.new()
  choice.push(db.reference("question", "question"))
  choice.push(db.text("label"))
  choice.push(db.integer("votes").with_default("0"))

  var ops = List<db.Op>.new()
  ops.push(db.Op.CreateModel(String.from("question"), move question))
  ops.push(db.Op.CreateModel(String.from("choice"), move choice))
  return db.migration("polls_0001", move ops)
}
```

The plan also has the migration of the user accounts and the one of the admin history:

<!-- examples/tutorial/src/part2.yx -->
```yerux
pub fn plan() -> List<db.Migration> {
  var steps = List<db.Migration>.new()
  steps.push(accounts.migration())
  steps.push(polls_models())
  steps.push(history.migration())
  return move steps
}
```

Rows are written as (field, value) pairs and checked against the model. `atomic` makes several changes
into one: either the question and all its choices are saved, or nothing.

<!-- examples/tutorial/src/part2.yx -->
```yerux
/// Add a question with its choices, all or nothing.
pub fn ask(database: view db.Database, text: view String, published: Int, labels: view List<String>) -> Result<Bool, String> {
  return database.atomic(|tx| {
    var question = List<(String, String)>.new()
    question.push((String.from("text"), text.clone()))
    question.push((String.from("published"), "{published}"))
    let id = match tx.insert("question", question) {
      Ok(found) => { found }
      Err(_) => { return Err("invalid question") }
    }
    for i in 0..labels.len() {
      var choice = List<(String, String)>.new()
      choice.push((String.from("question"), "{id}"))
      choice.push((String.from("label"), labels.at(i).clone()))
      if tx.insert("choice", choice).is_err() { return Err("invalid choice") }
    }
    return Ok(true)
  })
}
```

## The admin

Say which models the admin lists, and with which columns:

<!-- examples/tutorial/src/part2.yx -->
```yerux
pub fn admin_pages() -> autoadmin.Site {
  var site = autoadmin.site("Polls administration")
  var questions = List<String>.new()
  questions.push(String.from("text"))
  questions.push(String.from("published"))
  site.register("question", move questions)
  var choices = List<String>.new()
  choices.push(String.from("question"))
  choices.push(String.from("label"))
  choices.push(String.from("votes"))
  site.register("choice", move choices)
  return move site
}
```

`install` gives the application the database, the login pages under `/accounts/` and the admin under
`/admin/`:

<!-- examples/tutorial/src/part2.yx -->
```yerux
pub fn application(database: db.Database, secret: view String) -> Result<yurt.App<part1.State>, String> {
  let sessions = auth.configure(secret, server.session_config())?
  var router = yurt.router<part1.State>()
  let _ = router.on("GET", "/", "polls:index", part1.index)?
  var app = yurt.app(part1.State {}, move sessions, templates.registry(), move router)
  app.install(move database, accounts.roles(), admin_pages())
  return Ok(move app)
}
```

Create the tables and a superuser with the management commands, then run the server:

```sh
yerux run src/main.yx -- migrate
YURT_SUPERUSER_PASSWORD='a long password' yerux run src/main.yx -- createsuperuser admin
POLLS_SESSION_KEY='at least thirty-two bytes of secret' yerux run src/main.yx -- serve 8000
```

The program holds the database file while it runs, so stop the server before running a command, or open
it with `db.open_shared` in both.

[Part 3](part3.md)

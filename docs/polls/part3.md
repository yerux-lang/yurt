# Part 3: views and templates

A view reads from the database and hands data to a **template**. The newest five questions:

<!-- examples/tutorial/src/part3.yx -->
```yerux
/// The five newest questions.
pub fn latest(database: view db.Database) -> List<db.Row> {
  match database.query("question").order_by("-published").limit(5).all() {
    Ok(rows) => { return rows.clone() }
    Err(_) => { return List<db.Row>.new() }
  }
}
```

<!-- examples/tutorial/src/part3.yx -->
```yerux
pub fn question_list(services: view yurt.Services, rows: view List<db.Row>) -> server.Response {
  var questions = List<json.Value>.new()
  for i in 0..rows.len() {
    var entry = json.record()
    entry.put_str("text", rows.at(i).text("text"))
    entry.put_str("url", link_to(services, "polls:detail", rows.at(i).id))
    questions.push(entry.value())
  }
  var data = json.record()
  data.put("questions", json.Value.Arr(move questions))
  return templates.html(services.templates, "index.html", data.value())
}
```

<!-- examples/tutorial/src/part3.yx -->
```yerux
fn index(_state: view part1.State, services: view yurt.Services, _context: view yurt.Context, _request: view server.Request) -> server.Response {
  return question_list(services, latest(services.database))
}
```

The templates are in `templates/`. `base.html` has what every page shares:

<!-- examples/tutorial/templates/base.html -->
```html
<!doctype html>
<html lang="en">
<meta charset="utf-8">
<title>Polls</title>
<link rel="stylesheet" href="/static/polls.css">
<main>
{% block content %}{% endblock %}
</main>
</html>
```

<!-- examples/tutorial/templates/index.html -->
```html
{% extends 'base.html' %}
{% block content %}
<h1>Polls</h1>
<ul>
{% for question in questions %}<li><a href="{{ question.url }}">{{ question.text }}</a></li>{% endfor %}
</ul>
{% endblock %}
```

Values are escaped when they are written, so a question with `<` in it is shown, not run.

## A page for one question

`<int:id>` in a path captures a number, which the view reads from the context:

<!-- examples/tutorial/src/part3.yx -->
```yerux
/// The number captured from the address, 0 when there is none.
pub fn id_of(context: view yurt.Context) -> Int {
  let text = match context.route.param("id") {
    Some(found) => { move found }
    None => { return 0 }
  }
  var id = 0
  if !text.parse_int(id) { return 0 }
  return id
}
```

A question that does not exist is a 404:

<!-- examples/tutorial/src/part3.yx -->
```yerux
fn detail(_state: view part1.State, services: view yurt.Services, context: view yurt.Context, _request: view server.Request) -> server.Response {
  let id = id_of(context)
  let question = match services.database.get("question", id) {
    Some(found) => { move found }
    None => { return server.text(404, "no such question") }
  }
  var data = json.record()
  data.put_str("text", question.text("text"))
  data.put("choices", json.Value.Arr(choices_of(services.database, id)))
  return templates.html(services.templates, "detail.html", data.value())
}
```

Do not write addresses by hand: `reverse` builds them from the name of the route.

<!-- examples/tutorial/src/part3.yx -->
```yerux
pub fn link_to(services: view yurt.Services, name: view String, id: Int) -> String {
  var args = List<(String, String)>.new()
  args.push((String.from("id"), "{id}"))
  match services.urls.reverse(name, args) {
    Ok(path) => { return move path }
    Err(_) => { return String.from("/") }
  }
}
```

<!-- examples/tutorial/src/part3.yx -->
```yerux
pub fn application(database: db.Database, secret: view String) -> Result<yurt.App<part1.State>, String> {
  let sessions = auth.configure(secret, server.session_config())?
  var router = yurt.router<part1.State>()
  let _ = router.on("GET", "/", "polls:index", index)?
  let _ = router.on("GET", "/<int:id>/", "polls:detail", detail)?
  var app = yurt.app(part1.State {}, move sessions, pages()?, move router)
  app.install(move database, accounts.roles(), part2.admin_pages())
  return Ok(move app)
}
```

[Part 4](part4.md)

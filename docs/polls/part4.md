# Part 4: forms and voting

The question page becomes a form:

<!-- examples/tutorial/templates/vote.html -->
```html
{% extends 'base.html' %}
{% block content %}
<h1>{{ text }}</h1>
{% if error %}<p class="error">{{ error }}</p>{% endif %}
<form method="post" action="{{ action }}">
<input type="hidden" name="csrf_token" value="{{ csrf }}">
{% for choice in choices %}<p><label><input type="radio" name="choice" value="{{ choice.id }}"> {{ choice.label }}</label></p>{% endfor %}
<button>Vote</button>
</form>
{% endblock %}
```

The hidden `csrf_token` proves that the form was sent from this site. The view asks for the token of the
visitor, and passes on the cookie that goes with it:

<!-- examples/tutorial/src/part4.yx -->
```yerux
// a template with the CSRF token of this visitor, and the cookie that goes with it
fn with_token(services: view yurt.Services, request: view server.Request, name: view String, data: mut json.Record, status: Int) -> server.Response {
  var cookie = server.empty(200)
  let token = match services.accounts.csrf(request, cookie) {
    Some(found) => { move found }
    None => { return server.text(503, "could not start a session") }
  }
  data.put_str("csrf", token)
  var answer = templates.html(services.templates, name, data.value())
  answer.status = status
  for i in 0..cookie.headers.len() {
    if cookie.headers.at(i).0.eq("Set-Cookie") { server.add_header(answer, cookie.headers.at(i).0, cookie.headers.at(i).1) }
  }
  return move answer
}
```

`forms.secure` reads a submission and refuses one without the right token:

<!-- examples/tutorial/src/part4.yx -->
```yerux
pub fn vote(_state: view part1.State, services: view yurt.Services, context: view yurt.Context, request: view server.Request) -> server.Response {
  let id = part3.id_of(context)
  // refuses a form without the token
  let sent = match forms.secure(request, services.accounts) {
    Ok(found) => { move found }
    Err(answer) => { return move answer }
  }
  var chosen = 0
  if !forms.value(sent.fields, "choice").parse_int(chosen) || count_vote(services.database, id, chosen).is_err() {
    return ballot(services, request, id, "You didn't select a choice.", 422)
  }
  // redirect after a successful POST, so that reloading does not vote twice
  return yurt.redirect(part3.link_to(services, "polls:results", id))
}
```

The vote is counted inside `atomic`: without it, two visitors voting at once could both read 3 and both
write 4.

<!-- examples/tutorial/src/part4.yx -->
```yerux
/// One more vote for `chosen`, if it is a choice of the question.
pub fn count_vote(database: view db.Database, question: Int, chosen: Int) -> Result<Bool, String> {
  // `atomic` makes the read and the write one change, so that no vote is lost
  return database.atomic(|tx| {
    let choice = match tx.get("choice", chosen) {
      Some(found) => { move found }
      None => { return Err("no such choice") }
    }
    if choice.int("question") != question { return Err("no such choice") }
    var pairs = List<(String, String)>.new()
    pairs.push((String.from("votes"), "{choice.int("votes") + 1}"))
    if tx.update("choice", chosen, pairs).is_err() { return Err("could not store the vote") }
    return Ok(true)
  })
}
```

<!-- examples/tutorial/src/part4.yx -->
```yerux
pub fn results(_state: view part1.State, services: view yurt.Services, context: view yurt.Context, _request: view server.Request) -> server.Response {
  let id = part3.id_of(context)
  let question = match services.database.get("question", id) {
    Some(found) => { move found }
    None => { return server.text(404, "no such question") }
  }
  var data = json.record()
  data.put_str("text", question.text("text"))
  data.put_str("again", part3.link_to(services, "polls:detail", id))
  data.put("choices", json.Value.Arr(part3.choices_of(services.database, id)))
  return templates.html(services.templates, "results.html", data.value())
}
```

<!-- examples/tutorial/src/part4.yx -->
```yerux
pub fn application(database: db.Database, secret: view String) -> Result<yurt.App<part1.State>, String> {
  let sessions = auth.configure(secret, server.session_config())?
  var router = yurt.router<part1.State>()
  let _ = router.on("GET", "/", "polls:index", index)?
  let _ = router.on("GET", "/<int:id>/", "polls:detail", detail)?
  let _ = router.on("POST", "/<int:id>/vote/", "polls:vote", vote)?
  let _ = router.on("GET", "/<int:id>/results/", "polls:results", results)?
  var app = yurt.app(part1.State {}, move sessions, part3.pages()?, move router)
  app.install(move database, accounts.roles(), part2.admin_pages())
  return Ok(move app)
}
```

[Part 5](part5.md)

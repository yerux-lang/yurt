# Part 1: a first view

A project is a package that depends on Yurt:

<!-- examples/tutorial/yerux.toml -->
```toml
[package]
name = "tutorial"
version = "0.1.0"

[dependencies]
yurt = { path = "../.." }
```

A **view** is a function that takes the state of the application, the services of Yurt (templates, URLs,
database, sessions), the context of the request (the captured parameters and the signed-in user) and the
request, and returns a response:

<!-- examples/tutorial/src/part1.yx -->
```yerux
pub fn index(_state: view State, _services: view yurt.Services, _context: view yurt.Context, _request: view server.Request) -> server.Response {
  return server.text(200, "Hello, world. You're at the polls index.")
}
```

The **router** binds a method and a path to a view, under a name. `yurt.app` puts the state, the
sessions, the templates and the routes together. The state is empty for now.

<!-- examples/tutorial/src/part1.yx -->
```yerux
pub fn application(secret: view String) -> Result<yurt.App<State>, String> {
  let sessions = auth.configure(secret, server.session_config())?
  var router = yurt.router<State>()
  let _ = router.on("GET", "/", "polls:index", index)?
  return Ok(yurt.app(State {}, move sessions, templates.registry(), move router))
}
```

`yurt.serve(app, 8000)` serves it. To try a request without a socket, use `testing.client`:

```sh
yerux test src tests
```

[Part 2](part2.md)

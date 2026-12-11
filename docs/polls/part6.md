# Part 6: static files

Style sheets, images and scripts are served from directories:

<!-- examples/tutorial/static/polls.css -->
```css
body { font-family: system-ui, sans-serif; margin: 2rem; }
li a { color: green; }
.error { color: #b00020; }
```

<!-- examples/tutorial/src/part6.yx -->
```yerux
/// The files under static/, served at /static/.
pub fn assets() -> staticfiles.Static {
  var directories = List<String>.new()
  directories.push(String.from("static"))
  return staticfiles.files("/static/", move directories)
}
```

<!-- examples/tutorial/src/part6.yx -->
```yerux
pub fn application(database: db.Database, secret: view String) -> Result<yurt.App<part1.State>, String> {
  let sessions = auth.configure(secret, server.session_config())?
  var app = yurt.app(part1.State {}, move sessions, part3.pages()?, part5.routes()?)
  app.install(move database, accounts.roles(), part2.admin_pages())
  app.static_files(assets())
  return Ok(move app)
}
```

`base.html` already links to `/static/polls.css`. For a deployment, `collectstatic` copies the files
under names that change with their content, and `staticfiles.collected` serves them:

```sh
yerux run src/main.yx -- collectstatic public static
```

[Part 7](part7.md)

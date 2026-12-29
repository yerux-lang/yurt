# Models on `std.sql` (experimental)

`sqlorm` keeps models in a `std.sql` database file, and `sqladmin` is a small admin for them. Both are
**experimental**, like the optional `sqlaccounts`, `sqlforms` and `sqlrest` below: they are not covered by the [stability promise](STABILITY.md) and need Yerux 3.11.0 or newer
on Linux x86-64. The file format is that of `std.sql`; it is not SQLite.

## One database for `yurt.db` and `sqlorm`

`db.open_sql(path)` gives the same `db.Database` as `db.open`, kept in the tables of a `sqlorm` store. `accounts`,
`forms`, `rest` and the generated admin use it with no other change:

<!-- tests/sql_backend.yx -->
```yerux
fn users_on_sql(file: view String) -> Result<Int, String> {
  let database = db.open_sql(file)?
  var plan = List<db.Migration>.new()
  plan.push(accounts.migration())
  let _ = database.migrate(plan)?
  if database.count("users") == 0 {
    match accounts.create_user(database, "ann", "ann's password", "") {
      Ok(_) => {}
      Err(_) => { return Err("refused") }
    }
  }
  assert(accounts.authenticate(database, accounts.roles(), "ann", "ann's password").is_some())
  return Ok(database.count("users"))
}
```

- Each model is a table. A table or column named like a word of SQL gets `q_` in front.
- Each commit is one SQL transaction with bound values. Checks (required, unique, references, cascades) are those
  of `db`; the tables carry no such constraints. A migration, `flush` or `load_dump` rewrites every table.
- Rows are also held in memory and read from there. `database.sql_query(orm.query("book"))` asks the tables
  directly, for what `db` cannot express; it only reads. Do not write the file with `orm.open` behind the back of
  a running `db`: it would not see the change.
- One process opens the file. There is no `open_shared` form, so management commands cannot run beside the server.
- To move a database kept by `db.open`: `open_sql` a new file, `migrate` it with the same plan, then
  `target.load_dump(source.dump())`.
- `db.open`, `db.open_shared` and `db.memory` work as before.

## Moving from `sqlorm`'s own models to `db`

`sqlaccounts`, `sqlforms`, `sqlrest`, `sqladmin` and models declared with `sqlorm` itself, all described below, are
**deprecated**: they get fixes, no features. Everything they do is in `db`, `accounts`, `forms`, `rest` and
`autoadmin`, and `db.open_sql` keeps those in `std.sql`. To move the data:

1. Declare the same models in a `db` plan (`accounts.migration()` is the model `users`), with the same model and
   column names. A `float` column has no field of its own in `db`: use `decimal`.
2. Open and migrate both, the old store with its old plan, and the new database in a new file.
3. `database.import_sql(store)`.

The import keeps every id, so references still point at their rows, and password hashes, so nobody has to choose a
new password. It is all or none: a column the new model lacks, a model that already has rows or a value its field
does not take stops it with nothing changed. A field only the new model has takes its default. No signals are sent.

<!-- tests/unify.yx -->
```yerux
  assert(data.migrate(new_plan()).is_ok())
  assert(data.import_sql(store).unwrap() == 2)
```

## Migrations

A plan is a list of named migrations. `store.migrate(plan)` applies the pending ones in one transaction, all or
none. The plan must begin with the migrations the database already has.

<!-- tests/sql_models.yx -->
```yerux
fn initial() -> orm.Migration {
  var author = List<orm.Column>.new()
  author.push(orm.text("name").distinct())
  var book = List<orm.Column>.new()
  book.push(orm.text("title"))
  book.push(orm.reference("author", "author"))
  book.push(orm.integer("pages").with_default("100"))
  book.push(orm.boolean("lent"))
  book.push(orm.float("price").optional())
  var ops = List<orm.Op>.new()
  ops.push(orm.Op.CreateModel(String.from("author"), move author))
  ops.push(orm.Op.CreateModel(String.from("book"), move book))
  return orm.migration("0001_initial", move ops)
}
```

<!-- tests/sql_models.yx -->
```yerux
fn later() -> orm.Migration {
  var tag = List<orm.Column>.new()
  tag.push(orm.text("label"))
  var ops = List<orm.Op>.new()
  ops.push(orm.Op.CreateModel(String.from("tag"), move tag))
  ops.push(orm.Op.AddColumn(String.from("book"), orm.text("isbn").with_default("none")))
  ops.push(orm.Op.AlterColumn(String.from("book"), orm.text("pages").indexed()))
  ops.push(orm.Op.RenameColumn(String.from("book"), String.from("title"), String.from("name")))
  ops.push(orm.Op.RemoveColumn(String.from("book"), String.from("price")))
  ops.push(orm.Op.RenameModel(String.from("author"), String.from("writer")))
  return orm.migration("0002_changes", move ops)
}
```

Operations: `CreateModel`, `DeleteModel`, `RenameModel`, `AddColumn`, `RemoveColumn`, `RenameColumn` and
`AlterColumn`. Every model has an `id` that is never reused. Columns are `text`, `long_text`, `integer`, `float`,
`boolean`, `date` (`YYYY-MM-DD`), `datetime` (`YYYY-MM-DD HH:MM:SS`, UTC), `decimal(name, digits, places)` (kept
as a whole number of the smallest unit, so SQL orders and adds it exactly) and `reference`, refined with `optional`, `distinct`, `indexed`, `limit`,
`with_default`, `choices` and `secret` (never shown or taken by the admin, the forms and the API).
`AddIndex("task", "title,due", true)` adds a unique index over several columns, `RemoveIndex` drops it; a column
in such an index cannot be removed before the index is.
Names are lower case letters, digits and single underscores; reserved words and the `yurt_` prefix for models
are refused. `AlterColumn` converts the stored values row by row and fails whole when one does not fit.

### Undoing and writing migrations

`store.migrate_back(plan, target)` undoes the applied migrations after `target` (`""` for all), newest first, all
or none. The inverse of each operation comes from the schema before it, so there is nothing to write by hand.
What a migration dropped returns empty: the rows of a deleted model and the values of a removed column are lost,
and a removed required column without a default cannot come back while the model has rows.

`store.make_migration(plan, wanted, name)` compares the models of the plan with `wanted`, a list of
`sqlorm.table(name, columns)`, and returns the source of a `migration_<name>()` function, or `None` when nothing
changed. It does not guess renames (they come out as a removal and an addition) and it does not add indexes over
several columns. Read the result before adding it to the plan.

## Rows and querysets

`insert`, `update`, `get`, `delete`, `update_all` and `delete_all` take and give rows as text; the last two
change every row a query selects, all or none. A referenced row cannot be
deleted. A query is built from `sqlorm.query(model)` with `filter`, `exclude`, `order_by` (`"-pages,title"`),
`limit` and `offset`, and run by `all`, `first`, `count`, `update_all` or `delete_all`. Lookups are written `column__lookup`:
`ne`, `lt`, `lte`, `gt`, `gte`, `icontains`, `istartswith`, `in` and `isnull`.

`filter_any(pairs)` keeps the rows matching at least one (lookup, value) pair, on top of the other filters; with
no pairs it selects nothing. `sum`, `avg`, `min`, `max`, `group_count` and `group_sum` are methods of the store
that take a query without limit or offset.

Values are always bound as parameters; only names that passed the schema checks become part of a statement.
A needle of `icontains` or `istartswith` that contains `%` or `_` is compared in memory, over all the rows the
other conditions select.

`get_or_create(model, lookup, defaults)` gives the row and whether it is new, and `bulk_create(model, rows)` adds
all the rows or none and gives their ids.

## Transactions

`store.atomic(body)` commits when the body returns `Ok` and rolls back when it returns `Err`; `begin`, `commit`
and `rollback` are there too.

<!-- tests/sql_models.yx -->
```yerux
fn half(store: mut orm.Store) -> Result<Bool, String> {
  let _ = store.insert("author", pairs("name", "Eve", "", ""))?
  let _ = store.insert("author", pairs("name", "Ana", "", ""))?
  return Ok(true)
}
```

## Sharing and the admin

A `Store` is used by one thread at a time: keep it in a `Shared<Locked<sqlorm.Store>>` in the state of the
application. `sqladmin.handle` takes the locked store and locks it for one operation at a time.

<!-- tests/sql_admin.yx -->
```yerux
fn admin(state: view Data, services: view yurt.Services, context: view yurt.Context, request: view server.Request) -> server.Response {
  var site = sqladmin.site("/data/")
  site.register("note", List<String>.new())
  return sqladmin.handle(site, state.store.get(), services.accounts, context.user, request)
}
```

Route `GET` of the prefix to that handler, and `<prefix><path:rest>` with both `GET` and `POST` in one
`router.route` call. It serves the list
(50 rows a page), add, change and delete, asks for the permissions `<model>.view`, `.add`, `.change` and
`.delete`, checks CSRF on every post and escapes all output. A column with choices is a list; every other field
is a plain text input. A `secret` column is left out, so a model with a required one and no default (such as
the users below) cannot be added to from the admin.

## Accounts

`sqlaccounts.migration()` adds the model `users` to your plan. `create_user` and `set_password` store a password
hash; `authenticate`, `sign_in` and `current` take the locked store and use the sessions of `yurt.auth`. A new
password ends the older sessions. Permissions come from `accounts.Roles`.

<!-- tests/sql_app.yx -->
```yerux
fn login(state: view Data, services: view yurt.Services, context: view yurt.Context, request: view server.Request) -> server.Response {
  let name = server.query_param(request, "as").unwrap_or(String.new())
  let secret = server.query_param(request, "with").unwrap_or(String.new())
  match sqlaccounts.authenticate(state.store.get(), roles(), name, secret) {
    Some(account) => {
      var answer = server.text(200, "in")
      let _ = sqlaccounts.sign_in(state.store.get(), services.accounts, request, answer, account)
      return move answer
    }
    None => { return server.text(401, "no") }
  }
}
```

`authenticate_limited(data, granted, limits, name, password)` counts the tries for each name in a
`ratelimit.limiter(tries, window_ms)` and returns `Err(seconds)` once they are used up; a success clears the count.
The count is per name and per process, so somebody who knows a name can make its owner wait.

There are no groups or password reset pages here.

## Forms

`sqlforms.model_form` renders the form of a model and `sqlforms.save_model` validates and saves a submission;
`forms.secure` checks the CSRF token as for any other form. A save reports the first problem found.

## REST API

<!-- tests/sql_app.yx -->
```yerux
fn api() -> sqlrest.Api {
  var books = sqlrest.resource("book")
  books.filter_by("title,kind,note")
  books.ordering("title,price,note")
  books.page_size(2)
  var people = sqlrest.resource("users")
  people.filter_by("username,password")
  var out = sqlrest.api("/api/")
  out.register(move books)
  out.register(move people)
  return move out
}
```

<!-- tests/sql_app.yx -->
```yerux
fn serve_api(state: view Data, services: view yurt.Services, context: view yurt.Context, request: view server.Request) -> server.Response {
  let user = sqlaccounts.current(state.store.get(), roles(), services.accounts, request)
  return sqlrest.handle(api(), state.store.get(), services.accounts, user, request)
}
```

`GET` and `POST` on `<prefix><model>/`; `GET`, `PUT`, `PATCH` and `DELETE` on `<prefix><model>/<id>/`. Bodies are
JSON objects or forms. A resource asks for the model permissions unless `allow` says otherwise, only accepts the
filters and orderings it lists, and `users` is reserved to global administrators. There are no tokens, throttling,
search, nested objects, schema or browsable pages.

## Against the Django ORM

| Area | Covered | Pending |
|---|---|---|
| Models | text, integer, float, boolean, date, datetime, decimal, foreign key; required, unique, index, composite index, maximum length, default, choices | time zones, files, many-to-many, one-to-one, custom validators |
| Migrations | ordered and atomic; create, delete, rename model; add, remove, rename, alter column; history check; backwards; drafting from the wanted models | a `makemigrations` command, rename detection, data migrations, dependencies between apps |
| Querysets | filter, exclude, order, limit, offset, first, count, bulk update and delete; nine lookups besides equality; `OR` groups; `sum`, `avg`, `min`, `max`, counts and sums by group | queries across relations, nested boolean expressions, annotations, lazy chaining of related objects |
| Transactions | commit, rollback, `atomic` | nested transactions and savepoints |
| Admin | list, pages, add, change, delete, per-model permissions, CSRF | search, sorting, filters, actions, typed widgets, history, import and export |

# Models on `std.sql` (experimental)

`sqlorm` keeps models in a `std.sql` database file, and `sqladmin` is a small admin for them. Both are
**experimental**: they are not covered by the [stability promise](STABILITY.md) and need Yerux 3.4.0 or newer
on Linux x86-64. They are separate from `db`, the in-memory store the rest of Yurt uses: the accounts, the
generated admin, forms and REST API work with `db`, not with these models. The file format is that of
`std.sql`; it is not SQLite.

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
`boolean` and `reference`, refined with `optional`, `distinct`, `indexed`, `limit` and `with_default`.
Names are lower case letters, digits and single underscores; reserved words and the `yurt_` prefix for models
are refused. `AlterColumn` converts the stored values row by row and fails whole when one does not fit.

## Rows and querysets

`insert`, `update`, `get`, `delete` and `delete_all` take and give rows as text. A referenced row cannot be
deleted. A query is built from `sqlorm.query(model)` with `filter`, `exclude`, `order_by` (`"-pages,title"`),
`limit` and `offset`, and run by `all`, `first`, `count` or `delete_all`. Lookups are written `column__lookup`:
`ne`, `lt`, `lte`, `gt`, `gte`, `icontains`, `istartswith`, `in` and `isnull`.

Values are always bound as parameters; only names that passed the schema checks become part of a statement.
A needle of `icontains` or `istartswith` that contains `%` or `_` is compared in memory, over all the rows the
other conditions select.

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
`.delete`, checks CSRF on every post and escapes all output. Every field is a plain text input.

## Against the Django ORM

| Area | Covered | Pending |
|---|---|---|
| Models | text, integer, float, boolean, foreign key; required, unique, index, maximum length, default | dates and times, decimal, files, choices, many-to-many, one-to-one, custom validators, composite indexes |
| Migrations | ordered and atomic; create, delete, rename model; add, remove, rename, alter column; history check | `makemigrations`, data migrations, backwards migrations, dependencies between apps |
| Querysets | filter, exclude, order, limit, offset, first, count, bulk delete; nine lookups besides equality | queries across relations, `OR` groups, aggregates, annotations, bulk update, lazy chaining of related objects |
| Transactions | commit, rollback, `atomic` | nested transactions and savepoints |
| Admin | list, pages, add, change, delete, per-model permissions, CSRF | search, sorting, filters, actions, typed widgets, history, import and export |

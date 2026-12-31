# Yurt

**Documentation:** <https://yerux-lang.github.io/yurt/>

A small Django-style web toolkit over `std.http.server`: models with versioned migrations, a generated admin, accounts with roles, validated forms, named routes, template inheritance, signed sessions, middleware and an in-process test client.

Current version: **1.10.0** ([changes](CHANGELOG.md)).

## Install and take the tour

Install Yerux 3.11.0 or newer. Add the pinned release to your manifest and run `yerux lock`.

```toml
[dependencies]
yurt = { git = "https://github.com/yerux-lang/yurt.git", tag = "v1.10.0" }
```

New here? Follow the [polls tutorial](docs/polls/README.md), in seven parts, or start a project:

```sh
yerux run path/to/yurt/tools/admin/src/main.yx -- startproject mysite "$PWD/path/to/yurt"
```

[Deploying](docs/DEPLOY.md) · [API](docs/API.txt) · [Stability](docs/STABILITY.md) ·
[Migrating to 1.0](docs/MIGRATION.md) · [Benchmarks](docs/BENCHMARKS.md) ·
[Newsroom](examples/newsroom/README.md), the large example.

Start with [Hello](examples/hello/README.md) for named routes, then [Catalogue](examples/catalogue/README.md)
for a model-backed JSON view and [Polls](examples/polls/README.md) for voting, permissions and administration. [Library](examples/library/README.md)
shows models, migrations, accounts and the generated admin. [Help desk](examples/helpdesk/README.md) shows the
REST API, live notifications and background jobs.

### Polls

From `examples/polls`, using a Yerux build with `shared fn` (SPEC §2.8):

```sh
yerux run --locked
yerux test --locked
yerux test --native
```

The first command renders the index through the in-process client. The tests open the detail view, submit and count a vote, sign in, view the admin and sign out. For the browser version, set `POLLS_SESSION_KEY` to a private random secret of at least 32 bytes and run `yerux run src/main.yx -- serve 8000`. Open `http://localhost:8000`. Polls remain public. To enable the `staff` account, provide `POLLS_STAFF_HASH` in the format produced by `std.crypto.hash_password`. The server binds to loopback. Set `POLLS_DATABASE` to keep votes and title edits across restarts. Sessions reset at restart.

1. In [src/polls.yx](examples/polls/src/polls.yx), `Question` and `Choice` derive `Clone` for independent query snapshots. The first migration creates a question with two choices, and the second edits the first label. `VoteForm` derives `FromForm` and the view checks that the selected choice belongs to the question.
2. The index uses a function view. The detail URL uses `yurt.as_view<Polls>()`, which dispatches to `get` or `post` on the application state. The link and post-vote redirect use the name `polls:detail`.
3. The pages in [templates/](examples/polls/templates/) extend `base.html`. The browser posts a CSRF token tied to its signed session. After validating the form, the view commits the vote and returns a 303. With a database configured, a failed commit returns 503 and the previous results stay visible.
4. The admin registers `Question` with three visible columns. Its index links only to models the user may view. Each model listing checks the permission independently and escapes cell values. The staff form issues a new session on login and clears it on logout.

## Models, accounts and admin

Declare models in migrations. Validation, forms and the admin come from that declaration.

```yerux
var book = List<db.Field>.new()
book.push(db.text("title"))
book.push(db.reference("author", "author"))
var ops = List<db.Op>.new()
ops.push(db.Op.CreateModel(String.from("book"), move book))

var plan = List<db.Migration>.new()
plan.push(accounts.migration())                       // the "users" model
plan.push(db.migration("library_0001_initial", move ops))

let database = db.open("library.json")?
let _ = database.migrate(plan)?

var admin = autoadmin.site("Library")
admin.register("book", List<String>.new())            // empty: list every field
app.install(database.handle(), accounts.roles(), admin)
```

- **Fields** (`yurt.db`): `text`, `long_text`, `integer`, `boolean`, `email`, `choice`, `reference`, `password`,
  refined with `.optional()`, `.distinct()` (unique), `.limit(n)` and `.with_default(v)`.
- **Migrations** are applied once each, in order and all or none: `CreateModel`, `DeleteModel`, `AddField`,
  `RemoveField`, `RenameField`, `AlterField` and `Transform` (rewrite rows; a value its field does not take fails the
  migration). Their names are recorded.
- **Rows**: `insert`, `update` (only the given fields), `delete` (refused while referenced, unless the reference says `cascade` or `set_null`), `get`, `all`,
  `filter`, `first`, `count`. Read values with `row.text`, `row.int` and `row.flag`; `row.pairs()` feeds
  `derive FromForm`. Errors are `std.validation` errors, one per field.
- **Storage** is a JSON snapshot plus an append log (or memory). A row change appends one line; the log is
  folded into the snapshot when it has 1000 lines and no fewer than the rows (`compact_after`, `compact`).
  Reads copy rows and everything is held in memory: it suits small sites in one server process. Snapshots are
  synced before they replace the old file; a single row appended to the log is not, so a power cut can lose the
  last writes.
- **Accounts** (`yurt.accounts`): PBKDF2 password hashes, `create_user`, `/accounts/login/` and
  `/accounts/logout/`, and roles (`roles.define("editor", permissions)`). The role `superuser` has every
  permission. Permissions are read from the database on every request.
- **Admin** (`yurt.autoadmin`): `/admin/` with list, search, sorting, pages, add, change and delete for each
  registered model, guarded by `<model>.view`, `.add`, `.change` and `.delete`, with CSRF on every form.
  Register `"users"` to manage accounts; hashes are never shown.
- **Forms** (`yurt.forms`): `control` and `messages` render a field in your own pages; `secure` checks CSRF.
- **Tests** (`yurt.testing`): `client.login(user, password)`, `client.submit(path, pairs)` (adds the CSRF token),
  `get`, `post`, `header` and `csrf_token`.

## Storage

`db.open("app.db")` keeps a snapshot in `app.db` and a write-ahead log in `app.db.wal`. A change, or a whole
`database.atomic` transaction, is one record with a CRC, flushed with `fsync` before the call returns. After a
crash or a power cut the database opens with every commit that was acknowledged and no half of one: an
unfinished record at the end of the log is cut off. Damage with committed records after it, or a snapshot
whose checksum fails, is an error and nothing is thrown away. Snapshots are written aside, synced and renamed
over the old one. `database.sync_commits(false)` trades the latest commits after a power cut for speed.

The data lives in memory and each snapshot writes all of it: this suits small and medium applications. Files
written by Yurt 0.6 are converted when opened.

`db.open_sql("app.sqlorm")` keeps the same database in `std.sql` tables instead (experimental, one process):
`accounts`, `forms`, `rest` and the admin work unchanged. See [one database](docs/SQL.md#one-database-for-yurtdb-and-sqlorm).

`sqlitedb.open("app.sqlite")` (module `yurt.sqlitedb`, experimental) keeps the same `db.Database` in an SQLite file
through `std.sqlite`: the migrations of `db` run unchanged, each commit is one SQLite transaction with bound values
and one process holds the file. Rows are still read into memory on open. Only a program that imports the module needs
`libsqlite3.so.0`. To move an existing database, `migrate` the new one and `load_dump` the `dump` of the old.

`db.open` takes the database for one process (it keeps an empty `<path>.owner` beside it to lock), and a
second open is refused. When several processes need it (a
web server and a worker, or management commands while the site runs), open it with `db.open_shared(path)` in
all of them. A change takes the lock in `<path>.lock`, and each process reads what the others committed before
it reads or writes. Locks are `flock` locks: use a local disk, not a network file system. Signals run only in
the process that makes the change.

## Ordered indexes and cursor pagination

```yerux
fields.push(db.integer("published").ordered_index())

let first = database.query("post").order_by("-published").page_after("", 20)?
let second = database.query("post").order_by("-published").page_after(first.next, 20)?
```

`order_by` on one ordered column reads only the rows it returns, and `gt`, `gte`, `lt` and `lte` on it only
the range. `page_after` returns `rows` and `next`, the cursor of the following page ("" at the end). Rows
added or removed behind the cursor neither repeat nor skip what is ahead. It works with any order; the
index makes deep pages cheap.

## Admin

```yerux
var admin = autoadmin.site("Blog")
admin.register("post", columns)                 // List<String> of fields; empty shows all
admin.list_filter("post", filters)              // fields or many-to-many relations: a sidebar
admin.action("post", "publish", "Publish selected", publish)
```

The add and change forms show the model's many-to-many relations as check boxes. A list with ticked rows
can run its actions (offered to users with `post.change`) or delete them (`post.delete`, after a
confirmation). An action is a function `(database, id) -> Result<Bool, String>` and the whole selection runs
in one transaction: one `Err` and nothing changes.

The front page draws the number of rows of each model, and `admin.chart("post", "status", "Posts by status")`
adds the count per value of a field. The charts are inline SVG with no script or inline style.

## Toolkit

Add a path dependency named `yurt` pointing at this directory. Use the modules below directly.

| Django concept | Yerux API |
|---|---|
| `path(..., name=...)`, `resolve`, `reverse` | `yurt.urls` implements first-match routing, literal segments, `<name>`, `<int:id>` (decimal digits) and terminal `<path:rest>`. Slashes at the end are significant. Names can use namespaces such as `polls:detail`. Reverse accepts named arguments and percent-encodes them. |
| Functions and `View.as_view()` | `yurt.router<S>()` plus `on` for a function, `route` for a list of method handlers, or `as_view<S>()` for a state implementing `yurt.View`. Handlers receive the state, services, resolved context and request. GET handles HEAD unless explicitly overridden. Wrong methods return 405 with `Allow`. |
| Models and `QuerySet` | `yurt.models.table<R>()`, `insert`, `all`, then eager chainable `filter`, `exclude`, stable `order_by`, `get` and `count`. Predicates and comparators are typed functions. `get` distinguishes zero matches from multiple matches. Wrap a shared table in `Locked` and take snapshots under that lock. |
| Migrations | `models.migrate` applies a consecutive, forward list of numbered callbacks to a copy of the rows. An error leaves the original version and rows intact. Callbacks edit only the supplied rows. Run migrations before sharing a table. `yurt.storage` loads and saves a versioned snapshot in `std.kv`. For dedicated files, `replace_snapshot` writes a single KV record by atomic replacement. |
| `Form.is_valid()` | `yurt.forms.secure` checks the session's CSRF token and strips it from the URL-encoded form. Bind the remaining pairs with `YourForm.from_form`, then add domain rules using `std.validation`. `forms.invalid` returns 422. |
| Custom filters and tags | `pages.filter("money", fn)` makes `{{ price|money:'EUR' }}`; `pages.tag("greet", fn)` makes `{% greet user.name, 'hi' %}` (arguments are expressions separated by commas; the result is escaped). `pages.html_tag` writes what it returns as it is, so it must call `templates.escape` on user data. Names that a built-in uses, or that are not lowercase words, are refused. |
| Template inheritance | `yurt.templates` ships a local renderer for `extends`, named `block` overrides, loops and automatic escaping. Resolve URLs in the view and pass them as template data. Load templates from trusted local files at startup. |
| `AdminSite` / `ModelAdmin` | `yurt.admin` generates an index, list views, edit links and escaped text-field forms. The application declares the permission and supplies validation and write logic. |
| Authentication and permissions | `yurt.auth` wraps `SessionStore`, rotates credentials by issuing a new session after application-level verification, and distinguishes unauthenticated (401) from missing permission (403). Grants are stored for the session's lifetime. |
| Generic JSON views | `yurt.views.list` and `detail` render query snapshots through a projection. |
| Middleware | Register `before_request` callbacks in execution order. A returned response short-circuits routing. `after_request` callbacks run in reverse order on every handler response, including short circuits and 404s. |
| `TestClient` | `yurt.testing.client` goes through the real parser and handler in process and carries the session cookie between calls. Redirects are explicit. `set_header` adds a header (such as `Host` or `If-None-Match`) to every request. |

Polls serializes writes inside one server process. With `POLLS_DATABASE`, votes and admin edits
commit to a dedicated KV file before the server publishes them to readers. The file is synced
before replacement. Recovery after a system power loss is outside the KV example's guarantees.
Without `POLLS_DATABASE`, changes live in memory. Stop the server before running management commands
on the same file.

The [optional SQLite entry point](examples/polls/README.md#sqlite-on-linux) stores Polls snapshots
using Linux system SQLite through the foreign function interface. The library itself uses only the standard library.
Relationships, multi-table transactions and a persistent account database are outside the example.
Run `bash check.sh` to test the library and all examples, including SQLite.

## Pages, security headers and commands

`yurt.paginator.page(rows, per_page, number)` gives one page with `has_next`, `has_previous`, `start_index`,
`end_index` and `elided_range`; `paginator.number(value, pages)` reads a `?page=` value.

Every answer carries `nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy` and `Cross-Origin-Opener-Policy`
unless the view set that header itself. Change them with `app.secure(policy)`, starting from
`security.defaults()`; CSP and HSTS are off by default.

Three more settings of Django's `SecurityMiddleware` and `ConditionalGetMiddleware` are methods of the app:
`app.allow_hosts(["example.org", ".example.org"])` answers 400 to any other `Host` (as `ALLOWED_HOSTS`; ".name" admits
its subdomains, "*" anything); `app.redirect_https("example.org", "x-forwarded-proto")` sends plain-HTTP requests to
`https://example.org/...` (301 for GET and HEAD, 308 otherwise) when the proxy in front, which ends TLS, says in that
header that the visitor did not use HTTPS, and the target host is the one you name, never the request's;
`app.conditional_get()` adds an `ETag` to every 200 answer to a GET and answers 304 to a visitor whose
`If-None-Match` has it.

`yurt.manage.run(database, plan, args)` runs `migrate`, `showmigrations`, `createsuperuser NAME` (password in
`YURT_SUPERUSER_PASSWORD`), `dumpdata [FILE]`, `loaddata FILE` and `flush --yes`. A dump includes password
hashes; load only files you trust, since values are not validated again.

## Queries and relations

```yerux
let books = database.query("product")
    .filter("category__name", "Books")
    .filter("price__lt", "5000")
    .exclude("tags__name", "sale")
    .order_by("-price,name")
    .select_related("category")
    .limit(10)
    .all()?
let _ = books.at(0).text("category__name")
```

Lookups are `exact`, `ne`, `iexact`, `contains`, `icontains`, `startswith`, `endswith`, `gt`, `gte`, `lt`,
`lte`, `in` (comma separated) and `isnull`; numbers compare by value. A path follows references, a
many-to-many relation by its name, and a reference back by the other model's name (`product__price` on
`category`). `filter_any` is an OR; `where_q(db.q(..).either(..))` combines conditions. A many-to-many relation is declared with `db.Op.CreateRelation(owner, name, target)` in a migration and used with
`database.link`, `unlink` and `related`.

`sum`, `min`, `max` and `average` work on a numeric column (empty values are left out), and
`group_count("status")` or `group_sum("status", "total")` give one number per value. `group_by` keeps the rows:

```yerux
let groups = database.query("order").group_by("status")?
for i in 0..groups.len() {
  let group = groups.at(i)
  let total = group.sum("total")?
  println("{group.key}: {group.count()} orders, {total} in total")
}
```

### Get or create, many rows at once, prefetching

```yerux
let tag = database.get_or_create("tag", lookup, defaults)?       // tag.row, tag.created
let _ = database.update_or_create("tag", lookup, defaults)?      // also sets defaults on the row found
let ids = database.bulk_create("tag", rows)?                     // all of them or none, one commit

let authors = database.query("author").prefetch_related("book__tags").all()?
let books = authors.at(0).related("book")
```

`lookup`, `defaults` and each row are lists of `(field, value)` pairs, as for `insert`. Both `get_or_create` and
`update_or_create` fail when several rows match. `bulk_create` checks every row and runs its hooks as `insert`
does. `prefetch_related` takes a many-to-many name, a model that refers to this one or a reference, reads each
relation once for all the rows of the query, and `row.related(name)` gives them.

### Dates, decimals and other field types

```yerux
item.push(db.decimal("price", 10, 2))          // exact: stored and read as "12.50"
item.push(db.float("weight").optional())       // binary floating point; row.float("weight")
item.push(db.date("day").optional())           // "2026-03-01"
item.push(db.datetime("made").auto_now_add())  // "2026-03-01 09:05:00", UTC; auto_now() on every save
item.push(db.uuid("code").distinct())
item.push(db.json_data("extra").optional())
```

Values are checked and written in one form, so filters and `order_by` compare dates in time order and decimals as
numbers (`price__gt` of "9.9" finds "10.50"). Add decimals with `sum_decimal` or `annotate_sum`, which are exact.
A `float` refuses infinities and NaN and compares as a number; add it with `sum_float`.
There are no time zones: a moment is UTC, and an offset is refused. A decimal takes at most 18 digits.

### Create, update and delete views

`edit.create_view`, `update_view` and `delete_view` serve the form of a model and save it, with the CSRF check,
errors (422), 404 and a redirect when done. They do not ask who is there: put them behind your login rule.

```yerux
return edit.update_view(services.database, services.accounts, request, "note", id, include, "/notes/")
```

### One-to-one, deleting and on_delete

A reference refuses to let its row be deleted while another row holds it. Say otherwise on the field:

```yerux
profile.push(db.one_to_one("author", "author").cascade())    // at most one profile per author; goes with the author
book.push(db.reference("author", "author").cascade())        // books go with their author, and their reviews with them
loan.push(db.reference("book", "book").set_null())           // the loan stays, with no book
```

`database.delete` (and `Query.delete`) follows the cascades through every level, empties the `set_null`
fields, removes the many-to-many links of every row that goes, runs the delete signals of each of those rows, and
is one commit. If any other reference still holds one of the rows, nothing is deleted and the error names the
referrer. `first("profile", "author", "1")` reads the other side of a one-to-one; in a query path it is the model's
name, as for any reference back (`filter("profile__bio__contains", "x")`).

### Annotations and updating many rows

```yerux
let busy = database.query("author")
    .annotate_count("books", "book")            // how many books refer to each author
    .annotate_sum("pages", "book", "pages")     // and their pages (also annotate_min and annotate_max)
    .filter("books__gte", "2")
    .order_by("-pages")
    .all()?
let _ = busy.at(0).int("books")
let _ = database.query("item").filter("stock__lt", "5").increment("stock", 10)?   // F("stock") + 10, no lost update
let _ = database.query("item").filter("hidden", "true").update(changes)?          // all or none
```

An annotation takes a many-to-many name, a model that refers to this one, or a path of those
(`"book__review"`). It becomes a column of the rows: filter it, order by it, group by it, read it with `text`.
Index the reference field (`.indexed()`) when the table is large. `increment` reads and writes inside one transaction,
so concurrent increments add up; `update`, `increment` and `delete` apply to the rows the query selects and
fail as a whole when one row is refused.

### Indexes

`db.reference("post", "post").indexed()` keeps an in-memory index of the column: `database.filter`, a query
whose condition is an exact match on it, and relations that go through it no longer read every row. Unique
fields and the link tables of many-to-many relations always have one. Other lookups read the rows, unless the index is
ordered (below). Indexes are rebuilt when the database is opened, and `makemigrations` sees
`.indexed()` as a change of the field.

## Transactions

```yerux
let moved = database.atomic(|tx| {
  let _ = withdraw(tx, from, amount)?
  return deposit(tx, to, amount)
})
```

`work` gets a private copy of the database. `Ok` publishes all its changes with one synced snapshot; `Err`
discards them. Other writers wait meanwhile, so write only through `tx`. A commit rewrites the whole
snapshot.

## Unique groups and going back

`db.Op.AddUnique("task", "title,owner")` is `unique_together`: no two rows may hold the same values in all of those
fields, and every write and migration checks it (a row with one of them empty collides with none).
`models.unique_together("task", "title,owner")` declares it for `makemigrations`.

`db.Op.AddIndex("task", "owner,title")` is an entry of `Meta.indexes`: a query with exact values for `owner`, or
for `owner` and `title`, reads only the rows holding them (a value for `title` alone does not use it).
`models.index("task", "owner,title")` declares it. For one field, `.indexed()` and `.ordered_index()` also work.

`database.migrate_back(plan, "0001_first")` undoes the migrations after that one (`""` for all), newest first, all or
none; the command is `migrateback NAME|zero`. What a migration dropped comes back empty, and a data migration
(`Op.Transform`) cannot be undone.

## makemigrations

Say how the models should look today and get the migration that takes the plan there.

```yerux
var all = migrations.models()
all.model("author", author_fields)
all.model("book", book_fields)
all.relation("book", "tags", "tag")
```

Pass it to `manage.run_with_models(database, plan, all, args)`: `makemigrations LABEL [FILE]` prints or writes
the Yerux source of the new migration, to review and add to the plan, and `makemigrations --check` exits 1
when something is missing (use it in CI, or assert in a test that `migrations.make` returns `None`). Renames
are seen as a removal plus an addition, and data transforms are yours to write. By hand, `db.Op.RenameModel(old,
new)` keeps the rows, the references to the model and its many-to-many tables, and `RenameField` keeps a column.
A migration that changes a field (`AlterField`) or adds one with a default checks the rows already stored: a
text column that holds `"x"` cannot become a whole number, nor two equal values a unique field; the migration fails
whole and is not recorded.

The admin can also export a model as CSV or JSON and import it back: rows with an existing `id` are changed,
the others added, and one invalid row cancels the whole file (at most 5000 rows). Passwords are never
exported, and CSV cells that a spreadsheet would run as a formula get a leading apostrophe. With
`history.migration()` in the plan, `/admin/log/` and the "History" link of a row show who changed what; call
`history.record` for changes your own views make.

## Forms: formsets, rules and relations

```yerux
let set = formsets.bind(TagForm {}, "tag", sent.fields, 20)    // "tag-0-name", ..., "tag-TOTAL"
if !set.is_valid() { return formsets.render(TagForm {}, "tag", set, 1, token, "/tags/", "Save") }
validators.validate(errors, "slug", value, rules)              // List<validators.Rule>
let id = forms.save_model(database, "article", 0, include, sent.fields)?
```

`model_form` and `save_model` handle the many-to-many relations named in `include`. `app.strict_passwords()`
refuses common, numeric and name-like passwords on the account pages.

## Contrib

```yerux
var map = sitemaps.sitemap("https://example.org")
map.add("/")
map.add_model(database, "post", "/posts/{{id}}/")        // return map.response() from a view

var news = feeds.feed("News", "https://example.org/", "What happened")
news.add(feeds.item("Title", "https://example.org/posts/1/", "Summary", published))
// return news.rss() or news.atom()

app.use_redirects()      // model "redirect", plan redirects.migration()
app.use_flatpages()      // model "flatpage", plan flatpages.migration()
```

Redirects and flatpages answer only addresses that would be a 404, and both are edited in the admin once
registered. A flatpage's content is HTML served as it is, so give `flatpage.change` only to people you trust.
One-time messages (`django.contrib.messages`) are in `messages`.

## Sessions and access rules

`app.require_login("/account/")` and `app.require_permission("/reports/", "reports.view")` guard a path
prefix before any view runs: visitors are sent to the login page (other methods get 401) and users without the
permission get 403. With `app.install`, `/accounts/password/` lets a user change their password; sessions
started with the old one end. A login view of your own should call `accounts.sign_in` for the same guarantee,
and `services.accounts.put`, `peek` and `take` keep values in the visitor's session.

Sessions live in memory unless you ask for the database: add `auth.sessions_migration()` to the plan and use
`auth.configure_stored(key, settings, database)`. They then survive restarts and are shared by the processes of
a shared database. Only a digest of each cookie is stored. A session ends `lifetime_ms` after it began
(`idle_ms` is not applied), and two processes writing values to one session at the same instant may keep only
one of them. `clearsessions` deletes the expired ones.

## Groups, password reset and login limit

Add `accounts.groups_migration()` to the plan (at any point after `accounts.migration()`). It creates the
model `group` (name and permissions), the relation `users.groups`, and gives users an `email` and
permissions of their own. A user is allowed what their roles, their own permissions and their groups allow;
permissions are names such as `post.change` (see `accounts.model_permissions`), `post.*` or `*`. Register
`group` and `users` in the admin to manage them there, or use `accounts.join_group`.

```yerux
app.install(database, roles, admin)
app.password_reset(mailer, "site@example.org", "https://example.org", 30)
app.limit_logins(5, 900000)
```

`password_reset` serves `/accounts/reset/`: the link mailed to the user works for the given minutes and
stops working once the password changes. The answer does not say whether the address has an account, and an
address gets at most three messages an hour. The mail is sent while the request waits. Give the site's own
address: it is never taken from the request.

After ten wrong passwords for a user name (change it with `limit_logins`) the name is refused with 429 for a
while, even with the right one. The count is per name, not per address, and lives in one process.

## Auth signals

`app.on_auth(record)` calls `record(event)` after each login, failed login, lock-out, logout, password change,
reset message and reset made on the account pages. `event.signal` is one of `accounts.LOGGED_IN`,
`LOGIN_FAILED`, `LOCKED_OUT`, `LOGGED_OUT`, `PASSWORD_CHANGED`, `RESET_SENT`, `PASSWORD_RESET`;
`event.username` is the name (for a failure, what was typed) and `event.database` the data. Login views of
your own do not send them.

## Form classes and messages

A type implementing `forms.Form` declares `fields` (the same `db` fields as models) and `clean` for rules that
involve several of them. `forms.bind(form, pairs)` checks them, `forms.render` writes the HTML with errors and
the CSRF token, and `forms.unbound` is the empty form.

`messages.batch()` collects `success`, `info`, `warning` or `error` texts; `save(accounts, request, answer)`
leaves them for the next page, and `messages.take` returns them once. Save one batch per answer. Signing in or
out starts a new session, which drops messages not yet shown.

## Static files

`app.static_files(staticfiles.files("/static/", directories))` serves them from the sources while developing.
For deployment run the `collectstatic TARGET SOURCE...` command and use `staticfiles.collected("/static/",
target)`: `url("css/site.css")` then gives the hashed name, served with a year of caching. Hidden files and
links are never served or collected.

## Services

| Module | What it does |
|---|---|
| `yurt.mail` | `mailer(Backend.Console / Files(dir) / Memory / Smtp(ip, port) / SmtpTls(ip, port, name, ca_file) / SmtpAuth(ip, port, name, ca_file, user, password)).send(message(from, to, subject, text))`. `SmtpAuth` verifies TLS and sends credentials only inside the encrypted connection. `SmtpAuthInsecure` is the explicit opt-in for clear-text authentication; `Smtp` remains unauthenticated. `message.attach(name, media_type, bytes)` adds a file; accents in the subject and in file names are encoded. |
| `yurt.tasks` | `queue(attempts, retry_ms)`, `enqueue`, `enqueue_in`; implement `tasks.Worker` and call `run_due`, or `run` on a thread inside `scope`. The queue is lost on restart. |
| `yurt.cache` | `cache(max_entries)` with `get`, `set(key, value, ttl_ms)`, `add`, `incr`, `decr`, `has_key`, `touch`, `get_many`, `set_many`, `delete_many`, `delete`, `clear`. |
| `yurt.i18n` | `catalog(fallback)`, `load(lang, json)`, `text`, `format`, `plural`, `negotiate(accept_language)`. |
| `yurt.uploads` | `save(part, directory, rules)` checks size, extension and the file signature and picks the name. |
| `yurt.forms` | `model_form(database, model, include, current, errors, token, action)` and `secure_upload`. |
| `database.on` | Hooks around saves and deletes. A pre hook returns `Some(reason)` to refuse and must not write; hooks capture nothing and reach the data through `event.database`. |

`SmtpTls` and `SmtpAuth` use implicit TLS from connection start and verify the peer name and certificate; an empty
`ca_file` uses the system trust store. Programs that use these backends need the TLS runtime libraries. `SmtpAuthInsecure`
is the only backend that sends authentication without TLS.

The [shop](examples/shop/README.md) example uses all of these.

## REST API

```yerux
var posts = rest.viewset("posts", "post")
posts.allow(rest.Permission.IsAuthenticatedOrReadOnly)
posts.nest("author", "name")                     // {"author": {"id": 1, "name": "Ana"}}
posts.read_only("created")
posts.filter_by("state,author")                  // ?state=open, ?author=3
posts.search("title,body")                       // ?search=two words
posts.ordering("created,title", "-created")      // ?ordering=title
posts.page(20, 100)                              // ?page=2&page_size=50; or posts.cursor()
posts.owned_by("owner")                          // only the owner changes a row; private_to also hides it
posts.throttle(ratelimit.limiter(60, 60000))
posts.broadcast("posts")                         // tell a channel group of every change
posts.action("publish", true, "POST", publish)   // posts/<id>/publish/

var api = rest.api("/api/", "Blog")
api.register(move posts)
app.mount(move api)
```

- `/api/posts/` lists (GET) and creates (POST); `/api/posts/<id>/` reads, replaces (PUT), changes (PATCH) and
  deletes. Bodies are JSON or forms. Errors are `{"detail": ...}` or, for validation, `{"field": [...]}`.
- Permissions: `AllowAny`, `IsAuthenticatedOrReadOnly`, `IsAuthenticated` (the default), `ModelPermissions`
  ("post.add", ...) and `Has("name")`. A user with "<model>.manage" acts on rows of others.
- A viewset over "users", "group" or "api_token" answers only a global administrator ("*"), whatever it
  allows: writing them changes what accounts may do.
- Passwords are never serialized, filtered or sorted by. Filters, search and ordering only touch the fields
  you name.
- Authentication: the session of the site, or `Authorization: Token <key>` (add `rest.tokens_migration()`, then
  `rest.create_token`). A signed-in session needs the CSRF token to change anything: it comes in the
  `X-CSRFToken` header of every GET and goes back in the same header. Tokens need no CSRF.
- A browser (or `?format=api`) sees each endpoint as a page with forms; `/api/schema/` is the OpenAPI 3
  document.
- Anonymous visitors share one throttle count: Yerux does not give the peer address. Behind a proxy,
  `api.trust_proxy("x-forwarded-for")` counts them one by one.

## Live notifications

```yerux
var feed = channels.consumer()                   // signed-in users; each is in the group "user:<name>"
feed.on_connect(|connection| connection.join("news"))
feed.on_receive(|connection, message| connection.publish("news", message))
app.channel("/ws/news/", move feed)
// anywhere with the services: a view, an action, a worker
services.channels.publish("user:ana", "your report is ready")
```

Handshakes from other sites are refused. The hub lives in one process. Each open connection occupies a worker
thread; `yurt.serve` starts `app.limit_connections(n)` (32) threads for them besides the HTTP ones, and further
connections get 503. A slow reader keeps its newest 100 messages. Permissions are checked when the connection
opens.

## Background jobs

`jobs` keeps the queue in the database, so tasks survive a restart (`tasks` is the in-memory queue).

```yerux
plan.push(jobs.migration())
var queue = jobs.queue(database)
queue.enqueue("welcome", "{user_id}").unwrap()
queue.enqueue_in("digest", "", 3600000).unwrap()
scope {
  let mine = queue.handle()
  spawn move || mine.run(worker)                 // worker: a tasks.Worker
  // ... serve ...
  queue.stop()
}
```

A failed task is retried after 1 s, 2 s, 4 s, ... up to 5 attempts and then kept with its reason (`failed()`,
`retry(id)`). A task whose process died runs again when its lease (5 minutes) ends, so make the work safe to
repeat. With `db.open_shared`, workers in several processes can take from one queue.

## Models on `std.sql` (experimental)

There is one set of models: `db`. `db.open_sql` keeps it in `std.sql` tables, through `sqlorm`, and accounts, forms,
REST and the admin work on it unchanged.

The second set of models that `sqlorm` offered of its own, with `sqlaccounts`, `sqlforms`, `sqlrest` and
`sqladmin`, is deprecated: it gets fixes, no features. `database.import_sql(store)` moves its rows into `db`, ids
included. See [models on std.sql](docs/SQL.md).

## Coverage against Django

| Area | Covered | Pending |
|---|---|---|
| URLs and views | named routes, converters (`str`, `int`, `slug`, `uuid`, `path`), function and class views, JSON list and detail, create/update/delete generic views | includes, decorators |
| Models | migrations, validation, references, many-to-many, queries across relations, `select_related`, `prefetch_related`, `get_or_create`, `bulk_create`, date, datetime, decimal, float, UUID and JSON fields, aggregates, grouping and annotations, one-to-one, `cascade`/`set_null`, bulk `update`, `increment` and `delete`, data checks when a field changes, `RenameModel`, hash, ordered and composite indexes, cursor pagination, write-ahead log with crash recovery, unique fields and `unique_together`, backwards migrations, signals (save, delete, many-to-many, migrate), transactions (nested ones act as savepoints), checksummed storage, several processes (`flock`) | ranges and ordering on composite indexes, other backends, time zones, rename detection (`RenameModel` and `RenameField` exist, but `makemigrations` does not infer them) |
| Forms | form classes, field controls, errors, CSRF, forms from models with many-to-many, formsets, reusable validators, uploads | custom widgets, file model fields |
| Templates | inheritance, loops, conditions, escaping, built-in filters (`upper`, `lower`, `title`, `capitalize`, `trim`, `length`, `default`, `truncate`, `join`, `first`, `last`, `urlencode`, `yesno`, `pluralize`, `add`, `date`, `slugify`, `floatformat`, `filesizeformat`, `truncatewords`, `wordcount`, `capfirst`, `cut`, `default_if_none`, `divisibleby`, `striptags`, `slice`, `linebreaks`, `linebreaksbr`, `json_script`, `timesince`, `timeuntil`, `safe`), comparisons and `in`, `for`/`empty`, `with`, `cycle`, `firstof`, `csrf_token`, `comment`, `verbatim`, `block.super`, `include .. with .. only`, `autoescape`, `now`, filters and tags of your own, methods of texts and `items`/`keys`/`values`, `for a, b in`, `reversed`, `is None`; anything else is an error of the template, never an empty page | context processors, arithmetic, `set`, `url` and `static` tags |
| Auth | users, roles, groups, per-model permissions, login, logout, password change and reset by e-mail, login limit, password validators, path rules | per-object permissions, remember me, other user models |
| Admin | list, search, sort, pages, add, change, delete, many-to-many, list filters, bulk actions, summary charts, history, CSV/JSON import and export | inlines, date hierarchy |
| Commands | migrate, migrateback, makemigrations, showmigrations, check, createsuperuser, changepassword, clearsessions, dumpdata, loaddata, flush, collectstatic, startproject, startapp, runserver, commands of your own; tests are `yerux test` | shell (Yerux is compiled), sqlmigrate (no SQL) |
| Middleware and security | hooks, security headers, signed sessions, allowed hosts, HTTPS redirect, conditional GET (`ETag`/304) | gzip |
| Mail | console, file, memory, SMTP, verified TLS, authentication, HTML alternative, attachments, subjects with accents | accents in sender and recipient names, inline images |
| Tasks | in-memory and persistent queues, delays, retries, leases | results, scheduling |
| REST (DRF) | serializers, viewsets, router, filters, search, ordering, page and cursor pagination, permissions, ownership, throttling, tokens, OpenAPI, browsable pages | custom serializer fields, nested writes, versioning, renderers |
| Channels | WebSocket consumers, groups, publishing from views | several processes (channel layers), binary messages |
| Cache | local memory with TTL, counters, many keys at once, `touch` | file, database and remote backends, per-view caching |
| i18n | catalogues, plurals, negotiation | message extraction, template tags, localised formats, time zones |
| Other contrib | pagination, messages, static files with hashed names, media served by a view, sitemaps, RSS/Atom, flatpages, redirects, database sessions | sites, humanize, logging |
| Docs | this README, polls tutorial, deployment guide, API list, stability, migration, benchmarks, example READMEs | topic guides |

See the [security policy](SECURITY.md) for deployment assumptions and private reporting.

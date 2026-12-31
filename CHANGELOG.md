# Changelog

## Unreleased

## 1.10.0

- Fields: `db.url`, `db.slug`, `db.ip_address`, `db.time_of_day`, `db.duration` and `db.binary`.
- Applications: `re_path`, `append_slash`, `gzip` and `use_locale` with `Catalog.language_of`.
- Mail: `add_cc`, `add_bcc`, `add_reply_to` and `send_all`.
- Templates: the filters `intcomma`, `intword`, `ordinal`, `apnumber`, `naturalday` and `naturaltime`.
- `cache.file_cache`, and `testing.assert_contains`, `assert_not_contains` and `assert_redirects`.

## 1.9.0

- Templates: the tags `static`, `regroup`, `ifchanged`, `spaceless`, `filter`, `templatetag`, `widthratio`, `lorem`,
  `load` and `debug`; the filters `escapejs`, `urlize`, `urlizetrunc`, `iriencode`, `dictsort`, `dictsortreversed`,
  `unordered_list`, `random`, `linenumbers`, `addslashes`, `center`, `ljust`, `rjust`, `wordwrap`, `make_list`,
  `get_digit`, `stringformat`, `length_is` and `time`; more letters for `date`.
- Queries: `only`, `defer_fields`, `union`, `intersection`, `difference`, `iterator`, `update_with` and the lookup
  `iregex`.
- Models: `Database.validator`, `check_constraint` and `default_order`.
- Views: `edit.list_view` and `detail_view` over templates, `App.cache_page`, `security.condition`, `validated`,
  `http_date` and `ranged`.

## 1.8.0

- Templates: `{{ block.super }}`, `{% include 'x' with a=b only %}`, `{% autoescape off %}`, `{% now 'Y' %}` and the
  filters `timesince` and `timeuntil`. `date` also writes `y M F D l G h g A a`, and `\` escapes a letter: in a
  format of 1.7.0 those letters were written as they are, so escape them if that is what is meant.
- `yurt.attachment` (downloads), `App.error_page` (handler404 and handler500), `App.require_test`,
  `Router.redirect_view` and `template_view`.
- `security.cache_control`, `never_cache` and `vary`; `Auth.sign_value` and `unsign_value`, signatures that expire.
- `db`: conditions combined with `q(..).either(..)`, `both` and `negate`, used by `Query.where_q`; `Query.reverse`,
  `Database.bulk_update` and the lookup `regex`.

## 1.7.0

- Fixed: whatever a template did not understand drew nothing or something else without any error, such as
  `{{ s.upper }}`, `{% for k, v in d.items %}`, `{% for x in xs reversed %}`, `{% if x is None %}`,
  `{% if (a or b) and c %}`, `{% with a=1 b=2 %}`, `{{ block.super }}` or `{{ n + 1 }}`. Expressions are now read as
  a whole: they work or the page is an error. A filter given a value it does not take is an error too.
- Fixed: `{{ a and b|safe }}` and `{{ a|force_escape|safe }}` wrote user text without escaping it.

## 1.6.0

- Templates: filters `floatformat`, `filesizeformat`, `truncatewords`, `wordcount`, `capfirst`, `cut`,
  `default_if_none`, `divisibleby`, `striptags`, `slice:'from:to'`, `linebreaks`, `linebreaksbr` and
  `json_script:'id'`. The last three write markup and escape what they are given, only as the last step of a
  plain chain. A filter of your own with one of these names still wins.

- Fixed: `{% if n > 3 %}`, `<`, `<=`, `>=`, `'x' not in list` and decimal literals such as `1.5` gave a wrong branch without any error: the
  expression was read as a missing name or as a text. Templates now compare numbers and texts and test
  membership with `in` and `not in`. A comparison with a missing value is false; a number against something
  else is an error of the template.
- Templates: `{% for %}` takes `{% empty %}` (or `{% else %}`); `loop.index0`, `revindex`, `revindex0`,
  `length` and `parent`, also as `forloop.counter`, `counter0`, `revcounter` and `parentloop`.
- Templates: tags `cycle`, `firstof`, `csrf_token`, `comment` and `verbatim`. A tag of your own called
  `cycle`, `firstof` or `csrf_token` still wins; `empty`, `comment` and `verbatim` can no longer be the name
  of a tag or filter of your own.
- `db`: lookups `range`, `year`, `month`, `day`, `istartswith` and `iendswith`; `Query.exists`, `last`,
  `latest`, `earliest`, `in_bulk`, `values_list` and `distinct_values`.
- `edit.object_or_404` and `edit.list_or_404`.

## 1.5.0

- `db`: field type `float` (`db.float`, `Row.float`, `Query.sum_float`); it filters, orders and indexes as a
  number. `Query.average` and `Group.average` also take float and decimal fields. A file with such a field cannot
  be opened by 1.4.
- `db`: search indexes over one or several fields (`Op.AddIndex`, `Op.RemoveIndex`, `Database.indexes`,
  `migrations.Models.index`). A query with exact values for the first fields of an index reads only those rows.
  A file that has one loses it if a 1.4 release writes it.
- Mail: `Message.attach` sends files, and a subject with accents or other non-ASCII text goes encoded (RFC 2047).

## 1.4.0

- `db`: unique groups (`Op.AddUnique`, `Op.RemoveUnique`, `Database.uniques`, `migrations.Models.unique_together`).
  A file that has one loses it if a 1.3 release writes it.
- `db`: `Database.migrate_back` and the command `migrateback NAME|zero`.
- `db`: `Database.import_sql(store)` moves the rows of `sqlorm` models into `db`, ids included.
- Deprecated: the models of their own in `sqlorm`, `sqlaccounts`, `sqlforms`, `sqlrest` and `sqladmin`; use `db`
  with `db.open_sql`.
- Mail: a refused `AUTH` no longer puts the server's text, which may repeat the password, in the error; other
  replies are cut to 200 printable bytes. A NUL in the user name or password and control characters in a subject
  are refused. A failed `QUIT` after the message was accepted no longer reports a failure (which led to sending
  it twice).
## 1.3.0

Needs Yerux 3.11.0 or newer.

- `sqlitedb` (new, experimental): `sqlitedb.open(file)` keeps a `db.Database` in an SQLite file through
  `std.sqlite`, with the same migrations. Only programs that import it need `libsqlite3.so.0`.
- Nothing changes for `db.memory`, `db.open`, `db.open_shared` or `db.open_sql`.

## 1.2.0

- `db`: `get_or_create`, `update_or_create` and `bulk_create` (all or none, one commit).
- `db`: `Query.prefetch_related` and `Row.related`, over many-to-many names, referring models and references, and
  along paths such as `book__tags`.
- `db`: field types `date`, `datetime` (UTC), `decimal` (exact, compared and ordered as numbers), `uuid` and
  `json_data`; `auto_now_add` and `auto_now`; `Query.sum_decimal`. Forms, the admin, REST and `makemigrations`
  know them. `db.Kind` has new variants. A file that uses them cannot be opened by 1.1.
- `sqlorm` (experimental): `decimal` and `datetime` columns, `get_or_create` and `bulk_create`. `db` and
  `sqlorm` check days, moments and decimals with the same code, and `open_sql` keeps those fields in typed
  columns, so `sql_query` compares them as values.
- `edit` (new): generic `create_view`, `update_view` and `delete_view`.
- Templates: `{% with name=expression %}`, filters `date` and `slugify` (filters of your own with those names
  still win).
- Fixed: `forms.model_form` showed the default of a field in place of a value that was empty.

## 1.1.1

Data-integrity fix: `db.Op.Transform` now validates the values it writes. Upgrade if you use data migrations.

- Fixed: `db.Op.Transform` stored whatever the function returned, so a migration could leave text in a number
  field, an empty required field or a repeated unique value. Each value it writes is now checked as `AlterField`
  checks the stored ones (passwords excepted), and the migration fails as a whole.
- Tests for `Op.Transform`.

## 1.1.0

A wider ORM (cascades, one-to-one, annotations, bulk writes), template filters and tags, and models on `std.sql`.
Needs Yerux 3.5.0 or newer.

- `db.open_sql` (experimental): the database of `accounts`, `forms`, `rest` and the admin kept in `std.sql`
  tables, with `Database.sql_query` for `sqlorm` queries over them.
- `sqlorm`: `Store.migrate_back` (backwards migrations), `Store.make_migration` with `sqlorm.table` (drafts the next
  migration), `Query.filter_any` (`OR`), `Store.sum`, `avg`, `min`, `max`, `group_count` and `group_sum`.
- `sqlaccounts.authenticate_limited`: a limit on the tries for each name.
- `sqlorm` (experimental): models over `std.sql`, versioned migrations, querysets and transactions; `sqladmin`
  (experimental): a minimal admin for them. See `docs/SQL.md`.
- Routing: registering a path again (`router.on("GET", ..)` then `router.on("POST", ..)`) adds the method instead
  of answering 405; registering the same method twice for a path is now an error.
- `sqlorm`: `date`, `choices` and `secret` columns, `AddIndex` and `RemoveIndex`, `Store.update_all`.
- `sqlaccounts`, `sqlforms` and `sqlrest` (experimental): accounts, model forms and a JSON API over `sqlorm`.
- Templates: filters in `{{ }}`, `{% if %}` and `{% for %}` (`upper`, `lower`, `title`, `capitalize`, `trim`,
  `length`, `default`, `truncate`, `join`, `first`, `last`, `urlencode`, `yesno`, `pluralize`, `add`). Output is
  still escaped unless `|safe` is the last filter.
- ORM: `db.one_to_one`, `Field.cascade()` and `Field.set_null()` (one commit; delete signals run for every row that goes),
  `Query.annotate_count`, `annotate_sum`, `annotate_min` and `annotate_max` (filterable, orderable and groupable
  columns), `Query.update`, `increment` and `delete` (all or none), `db.Op.RenameModel`.
- Migrations: `AlterField` and `AddField` check the stored rows (kind, length, required, unique, choices,
  references) and fail whole instead of leaving values the field would refuse. This tightens what was accepted.
- Templates: `Templates.filter`, `tag` and `html_tag` for filters and tags of your own; `templates.escape`.
- Security: `yurt.redirect` ignores a location with control characters; `app.allow_hosts`, `app.redirect_https` and `app.conditional_get` (`ETag` and 304).
- Cache: `decr`, `has_key`, `touch`, `get_many`, `set_many`, `delete_many`.
- Validators: `MultipleOf`, `Uuid`, `Ipv4`, `Decimal`, `Without`, `Printable`.
- Test client: `set_header`.
- Documentation website built from `docs/`.

### Check when updating

- Migrations refuse changes that would leave stored rows invalid.
- Registering the same method twice for a path is now an error.
- `db.Op` and `validators.Rule` have new variants: a `match` over them needs a `_` arm.

### Experimental and limits

- Experimental, and outside the stability promise: `sqlorm`, `sqladmin`, `sqlaccounts`, `sqlforms`, `sqlrest`; `db.open_sql` is experimental too. All rest on `std.sql`: Linux, one process, a file of its own format.
- With `db.open_sql` the rows are still held in memory, a migration rewrites every table, and management commands cannot run beside the server.
- No database server (PostgreSQL, MySQL). No TLS: put a proxy in front. SMTP has no TLS or authentication.

## 1.0.0

Requires Yerux 2.1.2 or newer. See [Migrating to 1.0](docs/MIGRATION.md).

- Count Unicode code points in form length rules. Reject malformed template URL declarations,
  unsupported upload media types and non-UTF-8 multipart text fields.
- Add seeded properties for forms, validators and templates.

- The public API is listed in `docs/API.txt`, checked by `check.sh`; stability policy in `docs/STABILITY.md`.
- Forms: `formsets`, `validators` (reusable rules and password checks), many-to-many in `model_form` and
  `forms.save_model`, `app.strict_passwords()`.
- Signals `LinksChanged` (many-to-many) and `PostMigrate`; `db.Event.relation`.
- Commands `startproject`, `startapp`, `check`, `changepassword`, `runserver`, and `manage.run_with` for your own.
- URL converters `slug` and `uuid`.
- Guides: deploying, migrating, benchmarks (`bench/`).
- Large example `newsroom`.
- Upgrade tests: databases written by 0.7.0 and 0.9.0 open.

## 0.9.0

Needs Yerux 2.1.2 or newer.

- Changed: `db.open` now takes the database for its process; a second open of the same file is refused.
- `db.open_shared(path)`: several processes on one database, with file locks (`flock`).
- `auth.configure_stored` and `auth.sessions_migration()`: sessions kept in the database; `clearsessions`.
- Contrib: `sitemaps`, `feeds` (RSS 2.0 and Atom), `flatpages` and `redirects`
  (`app.use_flatpages()`, `app.use_redirects()`).
- Admin: history of who added, changed and deleted what (`history.migration()`), and CSV/JSON export and
  import of every model (`portability`).
- `client.held_cookie()` and `client.use_cookie()` in tests.
- A polls tutorial in seven parts (`docs/polls/`), with its code compiled and tested in CI.

## 0.8.0

Needs Yerux 2.1.2 or newer (WebSocket; 2.1.0 and 2.1.1 have HTTP server bugs).

- `rest`: a REST API over the models. Viewsets with serializers (read-only, write-only and nested fields),
  permissions, row ownership, filters, search, ordering, page and cursor pagination, throttling, extra actions,
  API tokens, OpenAPI at `schema/` and a browsable HTML view.
- `channels`: WebSocket consumers and groups; `app.channel(path, consumer)`, `services.channels.publish`.
- `jobs`: a task queue kept in the database, with retries and leases.
- `app.mount(api)`, `app.use_database(database)`, `app.limit_connections(n)`; `client.authorize(token)` in tests.
- `auth.User` is `Clone`.
- Example `helpdesk`.

## 0.7.1

- Require global administration for account and group models in generated admin routes, charts and listings.
- Add `forms.model_data` to bind the same field allowlist used to render the form.
  Use it before writing submitted records.
- Prevent caching built-in account and admin responses.
- Check change permissions before row lookup and cap a bulk selection at 500 rows.

## 0.7.0

- `app.on_auth`: signals of the account pages.
- Admin: bar charts on the front page; `site.chart(model, field, title)`.
- Changed: a database whose `.wal` is there without its snapshot is refused. To start over, delete both files.

- New storage: a write-ahead log (`<path>.wal`) of checksummed records, one per commit and flushed to the
  device; sealed snapshots; recovery after a crash; `database.sync_commits`. A transaction now writes only its
  changes. Files of 0.6 are converted on open.
- Fixed: a crash in the middle of writing could leave a delete or a link half done, or a log that could not be
  read when the cut fell inside a non-ASCII character.
- `Field.ordered_index()`: `order_by` and range lookups read only what they return.
- `query.page_after(cursor, size)`: cursor pagination.
- Sorting a column that mixes numbers and text now puts empty values first, then numbers, then text.

## 0.6.0

- Example `blog`: posts, tags and moderated comments.
- `accounts.groups_migration`: groups, per-user permissions and an e-mail address; `model.*` permissions;
  `accounts.grants`, `join_group` and `model_permissions`.
- Password reset by e-mail (`app.password_reset`).
- Failed logins are limited per user name: ten in fifteen minutes unless `app.limit_logins` says otherwise.
  New module `yurt.ratelimit`.
- Admin: many-to-many relations in the forms, `list_filter` sidebars and bulk actions (`action`, and deleting
  the selection); `database.set_related`.
- `Field.indexed()`: in-memory indexes for exact lookups and relations; unique fields and relation tables have
  one already.
- `query.group_by(field)`: the rows of each value, with `count`, `sum` and `average`.

## 0.5.0

- `yurt.migrations` and `makemigrations`: compare the declared models with the plan and write the missing
  migration. `manage.run_with_models` adds the command.
- `app.require_login` and `app.require_permission` guard path prefixes.
- `/accounts/password/`; a changed password ends the other sessions (`accounts.sign_in`, `accounts.current`).
- `database.atomic`: transactions that publish every change at once or none.
- Queries: `min`, `max`, `average`, `group_count` and `group_sum`; `sum` now refuses a column that is not there
  or not numeric.
- Snapshots are synced to disk before they replace the old one and are readable by their owner only.

## 0.4.0

- Queries: `database.query(model)` with `filter`, `exclude`, `filter_any`, `order_by`, `limit`, `offset` and
  `select_related`; lookups follow references, many-to-many relations and reverse references.
- Many-to-many: `db.Op.CreateRelation`, `database.link`, `unlink` and `related`. Links are removed with either row.
- Form classes: `forms.Form` with `fields` and `clean`, `forms.bind`, `unbound` and `render`; `db.check_value`.
- `yurt.messages`: one-time messages kept in the session; `accounts.put`, `peek` and `take`.
- `yurt.staticfiles`: serve directories under a prefix, `collectstatic` with hashed names and a manifest, and
  `app.static_files`.

## 0.3.0

- `yurt.paginator`: pages, indexes and an elided page range.
- `yurt.security`: `nosniff`, `X-Frame-Options`, `Referrer-Policy` and `Cross-Origin-Opener-Policy` on every
  answer, with opt-in CSP and HSTS through `app.secure`.
- `yurt.manage`: `migrate`, `showmigrations`, `createsuperuser`, `dumpdata`, `loaddata` and `flush`.
- `database.dump`, `load_dump` and `flush`.
- Storage: row changes append to `<path>.log` and are compacted into the snapshot; a half-written last line is
  dropped on opening. Writes no longer copy the whole database. Run one process per database file: an older
  Yurt does not read the log.
- Model hooks: `database.on(db.Signal.PreSave, model, hook)` and `PostSave`, `PreDelete`, `PostDelete`.
- `yurt.mail`: console, file, memory and SMTP (no TLS) backends.
- `yurt.tasks`: a queue with delays and retries, and a worker loop.
- `yurt.cache`, `yurt.i18n` and `yurt.uploads`.
- `forms.model_form` and `forms.secure_upload`; the test client has `upload`.
- Example `shop`.

## 0.2.0

- `yurt.db`: models declared by versioned, atomic migrations, with validation, references, unique fields and a
  JSON file store.
- `yurt.accounts`: users with hashed passwords, roles, login and logout pages. `superuser` and `*` permissions.
- `yurt.autoadmin`: list, search, sort, add, change and delete generated from the registered models.
- `yurt.forms`: field controls and error lists from model fields.
- `yurt.testing`: `login`, `submit` and `csrf_token`.
- `app.install(database, roles, admin)` serves `/accounts/` and `/admin/`.
- Example `library`.
- CI installs Yerux 2.0.0.

- Polls offers a Linux SQLite backend and generic JSON list and detail routes. The SQLite test checks CSRF and persistence after reopening.
- Polls persists votes and admin edits when `POLLS_DATABASE` is set. Failed writes leave the previous snapshot visible.

## 0.1.0

- Initial standalone package with routing, forms, an admin, templates and versioned model tables.

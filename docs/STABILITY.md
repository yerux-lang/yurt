# API stability

Yurt follows [semantic versioning](https://semver.org/) from 1.0.0 on: a minor or patch release does not remove
or change anything listed below, and a major release says how to move ([migration guide](MIGRATION.md)).

## What the promise covers

- Every line of [API.txt](API.txt): public functions, types, methods, enum variants and trait methods.
  `check.sh` regenerates it from the sources (`tools/api.sh`) and fails when they differ, so a change of API
  cannot slip in.
- The fields programs read or set directly: `Context` `route` and `user`; `Services` `accounts`, `templates`,
  `urls`, `database` and `channels`; `auth.User` `name` and `permissions`; `db.Row` `id`, `names` and `values`;
  `db.Saved` `row` and `created`; `db.Event` `model`, `id`, `created`, `row`, `database` and `relation`; `forms.Submission` `fields` and
  `token`; `forms.Upload` `fields` and `files`; `formsets.FormSet` `rows`, `deleted` and `errors`; `mail.Message`.
- **Data**: a database written by an earlier release (from 0.7.0 on) opens in a later one. `tests/upgrade.yx`
  checks it with files written by those releases.
- The management commands and their exit codes.
- The behaviour the README and these docs describe.

## What it does not cover

- The module `sqlitedb` and `db.open_stored` with its types, which are experimental.
- The modules `sqlorm`, `sqladmin`, `sqlaccounts`, `sqlforms` and `sqlrest`, which are experimental; the models of
  their own that they offer are deprecated in favour of `db` ([models on std.sql](SQL.md)).
- The modules `wal`, `filelock`, `formats` and `scaffold`, and the names listed in `tools/internal`: public only so that
  the modules of the library can call them.
- Any other field of a public type.
- The exact text of error answers and the HTML of the built-in pages and the admin.
- What `startproject` and `startapp` write: it is your code from then on.

## What a minor release may do

Add functions, types, methods, and enum variants: write a `_` arm if you `match` on an enum of the library. A
security fix may tighten behaviour (refuse a request that was accepted); the changelog says so.

## Yerux

Each release states the oldest Yerux it needs. Raising that minimum is a minor release, not a patch.

# Migrating to 1.0

The data needs no step: a database written by 0.7.0 or later opens as it is. Keep a copy before the first run
all the same.

## Before anything

Use Yerux 2.1.2 or newer.

## Changes of behaviour

| Since | What changed | What to do |
|---|---|---|
| 0.7 | storage is a snapshot and a write-ahead log (`<path>.wal`) | back up both files, or use `dumpdata` |
| 0.7.1 | the admin and REST ask global administrators (`*`) for accounts, groups and tokens | give those users the `superuser` role |
| 0.9 | `db.open` refuses a second open of the same file | share it with `db.open_shared`, or pass `database.handle()` around |
| 1.0 | `db.Signal` has `LinksChanged` and `PostMigrate`; `db.Event` has `relation` | add a `_` arm if you match on `Signal` |
| 1.0 | `link`, `unlink` and `set_related` send `LinksChanged` | nothing |

## Worth adopting

- `app.strict_passwords()`, and `validators` for your own fields.
- `auth.configure_stored`: sessions that survive a restart.
- `history.migration()` for the admin's history.
- `manage.run_with` for commands of your own, and `manage.runserver`.

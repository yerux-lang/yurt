# Changelog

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

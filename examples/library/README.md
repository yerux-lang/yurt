# Library

Models declared by migrations, a public page, accounts with roles and the generated admin.

```sh
yerux test src tests
yerux run src/main.yx                       # print the home page through the in-process client

export LIBRARY_PASSWORD='choose a long one'
yerux run src/main.yx -- createsuperuser library.json root
export LIBRARY_SESSION_KEY='a random secret of at least 32 bytes'
yerux run src/main.yx -- serve library.json 8000
```

Open <http://localhost:8000/admin/>. The server binds to loopback and the session cookie is `Secure`.

- [src/library.yx](src/library.yx): three migrations (accounts, the first models, a later column with a default),
  the roles `librarian` and `reader`, and `admin.register` for each model.
- [tests/web.yx](tests/web.yx): sign in, add, edit, search, delete, permissions and CSRF with `yurt.testing`.
- `yerux run src/main.yx -- manage makemigrations LABEL` writes the migration for a change in `library.models()`;
  [tests/migrations.yx](tests/migrations.yx) checks that models and migrations agree.
- [tests/models.yx](tests/models.yx): persistence, atomic migrations and validation.

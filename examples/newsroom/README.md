# Newsroom

The large example: accounts and roles, stored sessions, a form with a many-to-many relation, a formset,
validators, signals, a job worker that sends mail, the admin with actions and history, a REST API, a feed, a
sitemap, flatpages, redirects, a cache and two languages.

```sh
yerux test src tests
yerux run src/main.yx -- migrate
YURT_SUPERUSER_PASSWORD='...' yerux run src/main.yx -- createsuperuser admin
NEWSROOM_SECRET_KEY='at least thirty-two bytes' yerux run src/main.yx -- runserver
yerux run src/main.yx -- worker      # in another terminal
```

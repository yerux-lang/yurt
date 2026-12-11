# Help desk

A REST API over tickets (`/api/tickets/`, browsable, with its OpenAPI document at `/api/schema/`), live
notifications over WebSocket (`/ws/tickets/`) and a job queue kept in the database.

```sh
yerux run src/main.yx                                  # a tour, no network
HELPDESK_SESSION_KEY=... yerux run src/main.yx -- serve help.db 8000
yerux test src tests
```

With the server running, create a user and a token from your own program with `accounts.create_user` and
`rest.create_token`, then:

```sh
curl -H "Authorization: Token $TOKEN" -d '{"title":"No network"}' -H 'Content-Type: application/json' \
  http://127.0.0.1:8000/api/tickets/
```

In a page of the same site, after signing in at `/accounts/login/`:

```js
new WebSocket(`ws://${location.host}/ws/tickets/`).onmessage = e => console.log(e.data)
```

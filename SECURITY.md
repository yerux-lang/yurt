# Security policy

## Reporting

Report suspected vulnerabilities privately using GitHub Security Advisories.
If private reporting is unavailable, contact a maintainer privately before publishing
details. Include the version, affected surface, expected security boundary, and
impact. Keep live credentials and user data out of the report.
[Report a vulnerability](https://github.com/yerux-lang/yurt/security/advisories/new)

## Threat model

Remote clients can send arbitrary HTTP input and control their browser state.
Application code, deployment configuration and the TLS proxy are trusted. The
application owns its business authorization and any access to shared storage.

- Auth cookies use HMAC and a server-side store. Keep the default Secure flag for HTTPS deployments.
  Sign-in replaces the session, sign-out destroys it, and CSRF tokens are tied to the live session.
- Database sessions store a digest of the cookie, not the cookie. Whoever can write the database can still
  create sessions for anyone, as they can change passwords.
- The admin's import writes with the permissions of the person importing, and exports leave out passwords
  only: grant `view` with the whole row in mind. Flatpage content is unescaped HTML.
- `db.open_shared` relies on `flock` on a local file system; keep the `.lock` and `.owner` files with the data.
- The generated admin checks CSRF and model-specific permissions. Account and group models require a
  global administrator because changing their roles, credentials, or grants can affect any account.
  Treat custom bulk-action callbacks as privileged code. Give app views their own field allowlists
  and row-level policy. Bind generated forms with `forms.model_data` and the same
  explicit allowlist used to render them. Model access does not imply permission for every row a site stores.
- Template escapes protect text and quoted attributes. Only pass trusted app content to raw HTML.
  The account pages constrain login return targets to local paths.
- Serve static assets from read-only directories. Use private upload storage, size limits and an
  application policy for serving user content. Operator input and storage files, including collection
  manifests, the database and its journal, must be trusted.
- REST viewsets default to signed-in users, who then see and change every row unless the viewset sets
  ownership or a narrower permission. Account and token models require a global administrator. Name the
  filter, search and ordering fields yourself.
- WebSocket handshakes from other origins are refused and permissions are checked when the connection opens,
  not again later.
- Request framing, body limits and deadlines come from `std.http.server`. JSON API handlers must
  validate input schemas and enforce field-level authorization.

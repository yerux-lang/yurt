# Deploying

A Yurt application is one program. This guide puts it behind nginx on a Linux server, run by systemd.

## 1. Build

```sh
yerux build --release src/main.yx -o myapp
```

Copy to the server the binary, `templates/` and the static files. Gather the static files under names that
change with their content (`staticfiles.collected` serves them):

```sh
./myapp collectstatic public static
```

## 2. A user and a directory

```sh
sudo useradd --system --home /srv/myapp myapp
sudo mkdir -p /srv/myapp && sudo chown myapp /srv/myapp
```

The database lives in that directory, with its `.wal`, and `.lock` and `.owner` files. Use a local disk: the
locks are `flock`.

## 3. Secrets

Put them in a file only the service reads, never in the repository:

```sh
printf 'SECRET_KEY=%s\n' "$(openssl rand -hex 32)" | sudo tee /etc/myapp.env >/dev/null
sudo chmod 600 /etc/myapp.env
```

Changing the key signs everyone out.

## 4. systemd

`/etc/systemd/system/myapp.service`:

```ini
[Unit]
Description=myapp
After=network.target

[Service]
User=myapp
WorkingDirectory=/srv/myapp
EnvironmentFile=/etc/myapp.env
ExecStartPre=/srv/myapp/myapp migrate
ExecStart=/srv/myapp/myapp runserver 8000
Restart=on-failure
NoNewPrivileges=true
ProtectSystem=strict
ReadWritePaths=/srv/myapp
PrivateTmp=true

[Install]
WantedBy=multi-user.target
```

```sh
sudo systemctl enable --now myapp
sudo -u myapp env YURT_SUPERUSER_PASSWORD='...' /srv/myapp/myapp createsuperuser admin
```

Commands run beside the server only when the program opens the database with `db.open_shared` (projects made by
`startproject` do). A job worker is a second unit with the same files.

## 5. TLS with nginx

The server listens on the loopback only, and TLS ends at the proxy.

```nginx
server {
  listen 443 ssl;
  server_name example.org;
  ssl_certificate     /etc/letsencrypt/live/example.org/fullchain.pem;
  ssl_certificate_key /etc/letsencrypt/live/example.org/privkey.pem;
  client_max_body_size 1m;

  location / {
    proxy_pass http://127.0.0.1:8000;
    proxy_set_header Host $host;
    proxy_set_header X-Forwarded-For $remote_addr;
    # WebSocket channels
    proxy_http_version 1.1;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection $connection_upgrade;
  }
}
map $http_upgrade $connection_upgrade { default upgrade; '' ''; }
```

Keep session cookies `Secure` (the default of `server.session_config()`), and add
`Strict-Transport-Security` at the proxy once HTTPS works. To limit REST requests by client, tell the API the
header the proxy sets: `api.trust_proxy("X-Forwarded-For")`.

## 6. Backups

`./myapp dumpdata backup.json` writes the whole database, password hashes included, while the server runs
(with `db.open_shared`); `loaddata` reads it into an empty one. Protect the copies as the database.

## 7. Updating

Build the new version, stop the service, back up, replace the binary and start: `ExecStartPre` applies the new
migrations. `./myapp check` says whether any is pending.

## Checklist

- [ ] `SECRET_KEY` from a private file, 32 random bytes or more
- [ ] HTTPS, cookies `Secure`
- [ ] a superuser with a long password; `app.strict_passwords()`
- [ ] backups, and a restore tried once
- [ ] [security policy](../SECURITY.md) read

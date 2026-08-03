# User Documentation

This document is for anyone who wants to **use** the Inception stack —
visit the site, log into the admin panel, or check that everything is
running — without needing to touch Docker internals.

> **Note:** the entire stack is meant to run inside a virtual machine —
> all the commands below assume you're already inside that VM.

## 1. What services does this stack provide?

The stack is made of three containers working together to serve a single
WordPress website over HTTPS:

| Service   | Role                                                                 |
|-----------|-----------------------------------------------------------------------|
| NGINX     | The web server. It's the only entry point, reachable on port 443 (HTTPS). |
| WordPress | The website itself (blog/CMS), running via php-fpm behind NGINX.      |
| MariaDB   | The database that stores all WordPress content (posts, users, settings). |

You never talk to WordPress or MariaDB directly — everything goes
through NGINX.

## 2. Starting and stopping the project

From the project root:

```bash
make          # build (if needed) and start all three containers
```

To stop:

```bash
make stop     # stops the containers, keeps them (and your data) intact
```

To stop **and remove** the containers (data in the volumes is preserved):

```bash
make down
```

To check what's currently running:

```bash
make ps
```

## 3. Accessing the website and the admin panel

Once the stack is up, and assuming your domain is configured in
`srcs/.env` (`DOMAIN_NAME=...`) and mapped in `/etc/hosts`, open your
browser at:

- **Website:** `https://<your-domain-name>/`
  (e.g. `https://login.42.fr/`)
- **Admin panel (WordPress dashboard):** `https://<your-domain-name>/wp-admin`

Your browser will likely warn that the certificate isn't trusted — this
is expected for a self-signed/local certificate used in this project;
you can proceed past the warning.

Log into the admin panel with the WordPress admin account defined via
`WP_ADMIN_USER` in `.env` and its password (see below for where that
lives). There is also a second, regular (non-admin) WordPress user,
defined via `WP_USER` — as required by the subject, the administrator's
username never contains "admin" or "administrator" (in any casing).

## 4. Locating and managing credentials

Nothing sensitive is stored in `.env` — it only holds non-secret
configuration (domain name, database name, usernames, titles, emails).
All actual **passwords** are Docker secrets, stored as plain text files
under the `secrets/` directory at the project root (created locally,
never committed to git):

| File                        | What it's for                              |
|-----------------------------|---------------------------------------------|
| `db_password.txt`           | Password for the regular MariaDB user (`MYSQL_USER`) |
| `db_root_password.txt`      | Password for the MariaDB root user           |
| `wp_admin_password.txt`     | Password for the WordPress admin account (`WP_ADMIN_USER`) |
| `wp_user_password.txt`      | Password for the regular WordPress user (`WP_USER`) |

Inside the running containers, these are mounted read-only at
`/run/secrets/<secret_name>` — they never appear in `docker inspect` or
in the container's environment variables.

If you ever need to check or reset a credential, edit the corresponding
file under `secrets/` **before** starting the stack — changing it after
the containers already exist won't retroactively change the WordPress or
MariaDB account password (you'd need to reset it from inside WordPress
or MariaDB, or rebuild the volumes).

## 5. Checking that services are running correctly

Quick health check, from the project root:

```bash
make ps
```

You should see all three containers (`mariadb`, `wordpress`, `nginx`)
with a status of `Up`.

To watch live logs from every service (useful if something looks wrong):

```bash
make logs
```

To check one specific service, for example NGINX:

```bash
docker compose -f srcs/docker-compose.yml logs -f nginx
```

If the website loads at `https://<your-domain-name>/` and you can log
into `/wp-admin` with your WordPress credentials, the stack is healthy.
If it doesn't, see [DEV_DOC.md](./DEV_DOC.md) for troubleshooting from the
developer side (container-level debugging, volumes, rebuilds).

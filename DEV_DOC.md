# Developer Documentation

This document is for anyone setting up, building, or extending the
Inception stack from source.

## 1. Setting up the environment from scratch

### Prerequisites

- **A virtual machine** — the subject requires the whole project to run
  inside a VM, not on bare metal and not nested in another container.
- Docker Engine + Docker Compose plugin, installed inside the VM
- `make`
- The project relies on named volumes pinned to a fixed host path, so
  the same login/home path (`/home/login/data`) must exist on whichever
  host actually runs it.

### Configuration files

| File                 | Purpose                                                          |
|----------------------|-------------------------------------------------------------------|
| `srcs/.env.copy`     | Template for the environment file — committed to git, no secrets. |
| `srcs/.env`          | Your actual environment file — **not committed**, copy from `.env.copy`. |
| `secrets/*.txt`      | Actual password files (see below) — **not committed**.            |

Steps:

```bash
cp srcs/.env.copy srcs/.env
```

Fill in `srcs/.env` with real, non-secret values:

```
DOMAIN_NAME=login.42.fr
MYSQL_DATABASE=wordpress
MYSQL_USER=wp_user
WP_TITLE=My Inception Project
WP_ADMIN_USER=admin_login          # must NOT contain "admin" per subject rules
WP_ADMIN_EMAIL=admin@example.com
WP_USER=editor_login
WP_USER_EMAIL=editor@example.com
```

Then create the secret files (plain text, one password per file), at the
project root:

```bash
mkdir -p secrets
echo "your_db_password"       > secrets/db_password.txt
echo "your_db_root_password"  > secrets/db_root_password.txt
echo "your_wp_admin_password" > secrets/wp_admin_password.txt
echo "your_wp_user_password"  > secrets/wp_user_password.txt
```

These are referenced from `srcs/docker-compose.yml` under each service's
`secrets:` key and the top-level `secrets:` block, which points each
secret name at its file (`file: ../secrets/<name>.txt`, relative to
`srcs/`).

Finally, map your domain to localhost on the host (or 42 VM):

```bash
echo "127.0.0.1 login.42.fr" | sudo tee -a /etc/hosts
```

## 2. Building and launching via Makefile / Docker Compose

The `Makefile` wraps `docker compose -f srcs/docker-compose.yml` and also
makes sure the host data directories exist before the containers start
(since MariaDB and WordPress use bind-mounted volumes under
`$(DATA_DIR)`, defined as `/home/login/data`).

| Target        | What it does                                                             |
|---------------|----------------------------------------------------------------------------|
| `make` / `make all` | Alias for `make up`.                                                 |
| `make up`     | Creates the data directories, then `docker compose up -d --build`.         |
| `make build`  | Creates the data directories, then `docker compose build` (no start).      |
| `make down`   | `docker compose down` — stops and removes containers, keeps volumes.       |
| `make stop`   | `docker compose stop` — stops containers without removing them.            |
| `make start`  | `docker compose start` — restarts previously-stopped containers.           |
| `make logs`   | Tails logs from all containers.                                           |
| `make ps`     | Lists container status.                                                  |
| `make clean`  | `docker compose down -v --remove-orphans` — also removes named volumes.    |
| `make fclean` | `clean` + `docker system prune -af` + removes the host data directory entirely. |
| `make re`     | `fclean` then `up` — full rebuild from a clean state.                      |

Typical first build:

```bash
make up
```

Rebuilding after changing a Dockerfile:

```bash
make down
make up
```

Full reset (wipes containers, images, and all persisted data):

```bash
make fclean
make up
```

## 3. Managing containers and volumes directly

Beyond the Makefile, the usual `docker compose` / `docker` commands work
against `srcs/docker-compose.yml`:

```bash
# Shell into a running container
docker exec -it mariadb sh
docker exec -it wordpress sh
docker exec -it nginx sh

# Inspect the dedicated bridge network
docker network ls
docker network inspect srcs_default

# List volumes and inspect where they actually point on disk
docker volume ls
docker volume inspect srcs_mariadb_volume
docker volume inspect srcs_wordpress_volume

# Follow one container's logs only
docker logs -f mariadb
```

Build order matters at first boot: `wordpress` depends on `mariadb`
(`depends_on`), and `nginx` depends on `wordpress`, since NGINX shares the
`wordpress_volume` to serve the site's files and needs php-fpm reachable
for PHP requests.

## 4. Where project data lives and how it persists

The subject requires **named volumes** for these two persistent stores
(a plain bind mount declared directly under a service's `volumes:` list
is explicitly forbidden here), while also requiring the data to live at
a specific, known path under `/home/login/data` on the host. Both
requirements are satisfied by declaring them as named volumes in the
top-level `volumes:` section, using the `local` driver with `type: none,
o: bind` device options — Docker still manages them as named volumes
(referenced by name from each service, listed under `docker volume ls`),
but their bytes are pinned to a fixed, inspectable path on the host:

| Volume              | Host path                          | Mounted into      | Contains                          |
|---------------------|-------------------------------------|-------------------|------------------------------------|
| `mariadb_volume`    | `/home/login/data/mariadb`         | `mariadb` container | MariaDB's data directory (databases, tables) |
| `wordpress_volume`  | `/home/login/data/wordpress`       | `wordpress` **and** `nginx` containers | WordPress core, themes, plugins, uploads |

Because both volumes are bind-mounted to real host directories, data
**survives** `docker compose down`, container rebuilds, or a host
reboot — it is only wiped by `make clean` / `make fclean` (which
explicitly remove the volumes and/or the host data directory), or by
manually deleting `/home/login/data/`.

The `nginx` container mounts `wordpress_volume` read/write as well,
since it needs direct access to the WordPress PHP files it serves and
forwards to php-fpm — this is why `nginx` is listed as `depends_on:
wordpress` in the compose file.

`mariadb`'s init script (`srcs/requirements/mariadb/tools/init_db.sh`)
and WordPress's setup script
(`srcs/requirements/wordpress/tools/make_wordpress.sh`) run at container
start to initialize the database/schema and the WordPress installation
the first time the volumes are empty — on subsequent starts they detect
existing data and skip re-initialization.

## 5. A note on process management (PID 1)

None of the three containers keep themselves alive with an artificial
infinite loop (`tail -f`, `sleep infinity`, a bare `bash`/`sh`, `while
true`). Each container's entrypoint/init script ends by handing off to
the actual service binary running in the foreground as PID 1 — `mysqld`
for MariaDB, `php-fpm` (foreground mode) for WordPress, `nginx -g "daemon
off;"` for NGINX. This is what lets Docker's own process supervision
(`restart: always`) and signal handling (`docker stop`, healthchecks,
crash recovery) work correctly — a container whose PID 1 is a shell
loop with the real service running in the background wouldn't restart or
shut down cleanly, and isn't accepted by the subject.

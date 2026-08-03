*This project has been created as part of the 42 curriculum by nadoho.*

# Inception
![Inception](/_datas/images/inception.jpg)

## Description

Inception is a system administration project from the 42 common core. The
goal is to set up a small, production-like web infrastructure entirely
inside Docker containers, orchestrated with **Docker Compose**, and built
from **custom Dockerfiles** (no ready-made images pulled from Docker Hub
except the base distribution image).

The stack deployed here is made of three services, each running in its own
container, on its own dedicated Docker network:

- **NGINX** - the *only* entry point of the infrastructure, and the
  *only* container that exposes a port to the host. It accepts HTTPS
  connections on port 443 and only over **TLSv1.2 or TLSv1.3** (older
  protocols are disabled).
- **WordPress + php-fpm** - the application layer, installed and
  configured, with no NGINX inside this container. It does not listen on
  any host-facing port; it is only reachable from NGINX through the
  internal Docker network.
- **MariaDB** - the database used by WordPress to store its data, with
  no NGINX inside this container either.

Each service is built from its own `Dockerfile` under
`srcs/requirements/<service>/`, using the **penultimate stable release of
Alpine or Debian** as base image (never the `latest` tag, never a
ready-made image pulled from Docker Hub), configured with a dedicated
init/entrypoint script, and set to restart automatically if it crashes.

## Instructions

### Prerequisites

- **A virtual machine** - the whole project must be run inside a VM, as
  required by the 42 subject (not directly on bare metal, and not
  inside another container).
- Docker & Docker Compose installed inside that VM
- `make`

### Setup

1. Clone the repository.
2. Copy the environment template and fill it in:
   ```bash
   cp srcs/.env.copy srcs/.env
   ```
   then edit `srcs/.env` with real values for
   - `DOMAIN_NAME`,
   - `MYSQL_DATABASE`,
   - `MYSQL_USER`,
   - `WP_TITLE`,
   - `WP_ADMIN_USER`,
   - `WP_ADMIN_EMAIL`,
   - `WP_USER`,
   - `WP_USER_EMAIL`.

3. Create the actual secret files (never commit them) under `secrets/` at
   the project root:
   - `db_password.txt`,
   - `db_root_password.txt`,
   - `wp_admin_password.txt`,
   - `wp_user_password.txt`.
4. Add your domain to `/etc/hosts` on the host machine, e.g.:
   ```
   127.0.0.1 nadoho.42.fr
   ```

### Build & run

```bash
make          # builds and starts every container (make up)
make down     # stops and removes the containers
make clean    # stops everything and removes volumes/orphans
make fclean   # full teardown: containers, images, and local data directory
make re       # fclean + up
```

Full command reference and troubleshooting: see [DEV_DOC.md](./DEV_DOC.md).
End-user instructions (accessing the site, admin panel, credentials): see
[USER_DOC.md](./USER_DOC.md).

## Project description: Docker, sources, and design choices

### Why Docker for this project

Everything is packaged as Docker images built from Dockerfiles that this
repository owns and version-controls (`srcs/requirements/*/Dockerfile`).
Each service is isolated in its own container, talks to the others only
through a dedicated Docker network, and persists its state through
volumes, so the whole stack can be torn down and rebuilt identically on
any machine that has Docker installed.

### Main design choices

- **One container per service** (NGINX / WordPress-php-fpm / MariaDB),
  each built from its own Dockerfile, each image named after its
  service, and each built from the penultimate stable Alpine or Debian
  release - never a `latest` tag, and never pulled ready-made from
  Docker Hub.
- **NGINX as the single entry point**, listening on port 443 only and
  restricted to TLSv1.2/TLSv1.3. WordPress and MariaDB expose no port
  to the host at all - they are reachable only from inside the Docker
  network. NGINX shares the WordPress volume so it can serve static
  assets and hand PHP requests to php-fpm.
- **No hacky foreground hacks**: every container's entrypoint runs its
  real service process in the foreground as PID 1 (`nginx -g "daemon
  off;"`, `php-fpm` in foreground mode, `mysqld`) - never `tail -f`,
  `sleep infinity`, or a bare shell kept alive artificially.
- **Persistent data kept outside the containers**, in **named volumes**
  (`mariadb_volume`, `wordpress_volume`) declared in the top-level
  `volumes:` section of `docker-compose.yml` and referenced by name from
  each service - never a raw bind mount listed directly under a
  service's own `volumes:`. Each named volume is configured with the
  `local` driver and `bind` mount-type options so Docker still pins its
  data to an explicit path under `/home/nadoho/data`, satisfying both
  subject requirements at once (named volume *and* a known host path).
- **Credentials never hardcoded** in Dockerfiles or committed
  environment files: passwords are injected as Docker secrets, generated
  from local `secrets/*.txt` files that stay out of git; `.env` only
  holds non-secret configuration.
- **A dedicated bridge network** (declared explicitly via the `networks:`
  key in `docker-compose.yml`) connects the three containers - never
  `network: host` and never legacy `--link`/`links:` - keeping
  inter-container traffic private and giving containers stable
  service-name-based hostnames (`mariadb`, `wordpress`, `nginx`).
- **`restart: always`** on every service so the stack self-heals after a
  crash or host reboot.
- **Two WordPress accounts**: one administrator and one regular user,
  provisioned by the WordPress setup script from `.env` /
  secrets - the administrator's username never contains
  "admin"/"administrator" in any casing, per the subject's rule.
- **A single `Makefile`** as the one entry point for building, starting,
  stopping, and cleaning the whole stack, wrapping `docker compose`
  commands and making sure the host data directories exist before
  containers start.

### Virtual Machines vs Docker

A Virtual Machine virtualizes an entire computer, including its own
kernel, boot process, and full OS, on top of a hypervisor - it is heavy
(gigabytes of disk, its own memory allocation, slow to boot) but fully
isolated at the hardware-virtualization level. A Docker container shares
the host kernel and only packages the application and its dependencies,
which makes it far lighter (megabytes, near-instant startup) and easier
to reproduce across machines, at the cost of slightly weaker isolation
than a full VM. Inception deliberately uses Docker because the goal is to
run several small, disposable, quickly-rebuildable services side by side
on one host, not to emulate different hardware or kernels.

### Secrets vs Environment Variables

Environment variables (as set through `.env` / `env_file`) are convenient
for non-sensitive configuration (a database name, a title, a domain),
but they are visible in `docker inspect`, in the container's process
environment, and often end up logged or committed by mistake. Docker
**secrets** are mounted as read-only, in-memory files under
`/run/secrets/<name>` inside the container, are never part of the image
layers or `docker inspect` output, and are only accessible to the
services that explicitly declare them. In this project, non-sensitive
configuration (`DOMAIN_NAME`, `MYSQL_DATABASE`, `MYSQL_USER`, `WP_TITLE`,
etc.) goes through `.env`, while every password (`db_password`,
`db_root_password`, `wp_admin_password`, `wp_user_password`) is passed as
a Docker secret backed by a local file under `secrets/`.

### Docker Network vs Host Network

With the **host network**, a container shares the host's network stack
directly: no isolation, no private hostnames, and every port a container
opens is immediately exposed on the host. A custom **Docker (bridge)
network**, as used here, gives containers their own private subnet,
lets them resolve each other by service name (`mariadb`, `wordpress`,
`nginx`), and only exposes to the host the ports explicitly published
(here, only NGINX's 443). This project uses a dedicated bridge network so
that MariaDB and WordPress are reachable only from within the stack, and
the only thing the outside world can ever reach is NGINX.

### Docker Volumes vs Bind Mounts

A **named volume** is fully managed by the Docker daemon: Docker decides
where it lives on disk (normally under `/var/lib/docker/volumes/`), and
it is portable across environments since containers never need to know
the real host path. A **bind mount** instead maps an arbitrary,
explicit path on the host filesystem straight into the container, giving
direct visibility and control over where the data physically sits, at
the cost of portability (the path must exist on whichever host runs the
stack). This project uses named volumes (`mariadb_volume`,
`wordpress_volume`) declared with the `local` driver and `bind`
mount-type driver options pointing at explicit host paths
(`/home/nadoho/data/mariadb`, `/home/nadoho/data/wordpress`) - a hybrid
that keeps the Compose-level convenience of named volumes while still
pinning the data to a known, inspectable location on the host, as
required by the subject.

## Resources

- [Docker documentation](https://docs.docker.com/)
- [Docker Compose file reference](https://docs.docker.com/compose/compose-file/)
- [Docker secrets documentation](https://docs.docker.com/engine/swarm/secrets/)
- [NGINX documentation](https://nginx.org/en/docs/)
- [WordPress documentation](https://wordpress.org/documentation/)
- [MariaDB documentation](https://mariadb.com/kb/en/documentation/)
- [Alpine Linux Wiki](https://wiki.alpinelinux.org/)

### AI usage

AI (Claude) was used to help :
- draft and structure this documentation set
(`README.md`, `USER_DOC.md`, `DEV_DOC.md`)
- writing prose explanations around the actual `docker-compose.yml`, `Makefile`, and project tree
provided,
- and drafting the conceptual comparisons (VM vs Docker, secrets
vs env vars, Docker network vs host network, volumes vs bind mounts).

  It was not used to write the Dockerfiles, the `docker-compose.yml`, the
shell/init scripts, or the NGINX/MariaDB/WordPress configuration - those
are the project's own work.

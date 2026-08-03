# USER_DOC

## Introduction

This document explains how to use the Inception infrastructure once it has been configured. It covers the available services, how to start and stop the project, access the WordPress website and administration panel, manage credentials, and verify that the services are running correctly.

---

# Services Overview

The infrastructure is composed of three Docker services:

| Service | Description |
|----------|-------------|
| **NGINX** | Reverse proxy exposing the website through HTTPS (port 443). |
| **WordPress** | PHP-FPM application serving the WordPress website. |
| **MariaDB** | Database server used by WordPress. |

Only the NGINX container is accessible from outside the Docker network.

---

# Starting the Project

From the root of the repository, execute:

```bash
make
```

or

```bash
make up
```

This command will:

- create the persistent data directories (if necessary);
- build the Docker images;
- start all containers in detached mode.

---

# Stopping the Project

To stop the running containers:

```bash
make stop
```

To restart them:

```bash
make start
```

To completely remove the containers:

```bash
make down
```

To remove containers, volumes, unused images and persistent data:

```bash
make fclean
```

> **Warning:** `make fclean` permanently removes the stored database and WordPress files.

---

# Accessing the Website

Open your browser and navigate to:

```
https://<login>.42.fr
```

Replace `<login>` with your own 42 login.

Example:

```
https://nadoho.42.fr
```

The website is only available over HTTPS.

---

# Accessing the WordPress Administration Panel

The administration interface is available at:

```
https://<login>.42.fr/wp-admin
```

Log in using the administrator account defined during the initial WordPress setup.

The administrator username is configured through the `.env` file.

The administrator password is stored as a Docker Secret.

---

# Credentials

This project separates public configuration from confidential information.

## Environment Variables

General configuration values are stored inside:

```
srcs/.env
```

Typical values include:

- domain name
- database name
- database username
- WordPress title
- administrator username
- administrator email
- regular user information

---

## Docker Secrets

Sensitive information is stored outside the repository inside the `secrets/` directory.

The project expects the following secret files:

```
secrets/
├── db_password.txt
├── db_root_password.txt
├── wp_admin_password.txt
└── wp_user_password.txt
```

These files contain:

- MariaDB user password
- MariaDB root password
- WordPress administrator password
- WordPress user password

**Never commit these files to Git.**

---

# Checking the Services

## List running containers

```bash
make ps
```

or

```bash
docker compose -f srcs/docker-compose.yml ps
```

Expected containers:

- nginx
- wordpress
- mariadb

---

## View logs

To follow the logs of all services:

```bash
make logs
```

To inspect a specific container:

```bash
docker logs nginx
docker logs wordpress
docker logs mariadb
```

---

## Check container status

```bash
docker ps
```

All three containers should have the status:

```
Up
```

---

# Persistent Data

Project data is stored on the host machine under:

```
/home/<login>/data/
```

The directory contains:

```
mariadb/
wordpress/
```

These folders remain available even if the containers are recreated.

---

# Troubleshooting

## Website cannot be reached

Verify that:

- Docker is running.
- All containers are running (`make ps`).
- The domain `<login>.42.fr` resolves to your local machine.
- Port **443** is available.

---

## WordPress cannot connect to MariaDB

Verify:

- MariaDB container is running.
- Database credentials are correct.
- Secret files exist and contain valid passwords.

---

## Containers exit immediately

Inspect their logs:

```bash
docker logs mariadb
docker logs wordpress
docker logs nginx
```

The logs generally provide enough information to identify configuration or startup errors.

---

# Useful Commands

| Command | Description |
|----------|-------------|
| `make` | Build and start the infrastructure |
| `make up` | Build and start containers |
| `make stop` | Stop all containers |
| `make start` | Restart stopped containers |
| `make down` | Remove containers |
| `make logs` | Display container logs |
| `make ps` | Display running containers |
| `make clean` | Remove containers, volumes and orphan resources |
| `make fclean` | Fully clean Docker resources and persistent data |
```

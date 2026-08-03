_This project has been created as part of the 42 curriculum by nadoho_

# INCEPTION
![inception](./_datas/images/inception.jpg)

## Description

Inception is a System Administration project from the 42 curriculum focused on Docker and containerized infrastructures.

The objective is to deploy a secure and reproducible WordPress stack composed of multiple isolated services communicating through a Docker network.

This project uses Docker Compose to orchestrate the different containers while ensuring data persistence through Docker volumes and secure credential management using Docker Secrets.

## Project Overview

The infrastructure contains:

- NGINX
  - HTTPS only (TLS)
  - Reverse proxy
  - Only public entry point (port 443)

- WordPress
  - PHP-FPM
  - No embedded web server
  - Connected to MariaDB

- MariaDB
  - Dedicated database server
  - Stores all WordPress data

Persistent data is stored under:

```
/home/nadoho/data
```

through Docker volumes.

---

## Project Architecture

```
             Internet
                 │
             HTTPS :443
                 │
            ┌──────────┐
            │  NGINX   │
            └────┬─────┘
                 │
          Docker Bridge Network
                 │
        ┌────────┴────────┐
        │                 │
   WordPress          MariaDB
        │
        └───────────────┐
                        │
             Docker Volumes
```

---

## Instructions

### Build everything

```bash
make
```

or

```bash
make up
```

### Build images only

```bash
make build
```

### Stop containers

```bash
make stop
```

### Restart containers

```bash
make start
```

### Remove containers

```bash
make down
```

### Remove everything

```bash
make fclean
```

### Show logs

```bash
make logs
```

---

## Technologies

- Docker
- Docker Compose
- Debian
- NGINX
- MariaDB
- WordPress
- PHP-FPM
- OpenSSL

---

# Design Choices

## Virtual Machines vs Docker

| Virtual Machine | Docker |
|-----------------|---------|
| Includes a full operating system | Shares the host kernel |
| Heavy | Lightweight |
| Slower startup | Starts in seconds |
| High resource usage | Low resource usage |

Docker was chosen because it provides isolated environments while remaining lightweight and easy to reproduce.

---

## Secrets vs Environment Variables

Environment variables are convenient for non-sensitive configuration values such as:

- database name
- usernames
- domain name

Docker Secrets are used for confidential information:

- database password
- root password
- WordPress passwords

Secrets are mounted as files inside the containers instead of being exposed as environment variables.

---

## Docker Network vs Host Network

Bridge networking isolates the containers while allowing secure communication between services.

Using the host network would remove this isolation and expose services directly on the host, making the infrastructure less secure.

---

## Docker Volumes vs Bind Mounts

Docker Volumes

- managed by Docker
- easier backup
- portable
- persistent

Bind Mounts

- directly linked to host directories
- useful during development
- depends on host filesystem layout

This project stores persistent application data inside:

```
/home/nadoho/data
```

through Docker-managed volumes.

---

## AI Usage

AI was used as an assistant for:

- understanding Docker concepts
- reviewing configuration files
- improving documentation
- verifying best practices

Every generated content was reviewed, tested and manually validated before being integrated into the project.

---

## Resources

Official documentation

- https://docs.docker.com/
- https://docs.docker.com/compose/
- https://hub.docker.com/
- https://nginx.org/en/docs/
- https://mariadb.org/documentation/
- https://developer.wordpress.org/

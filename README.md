# Apache Ranger Docker Example

A local demo stack for running Apache Ranger services in Docker Compose.

This project builds Ranger from source, assembles runtime tarballs, and runs these services:

- Ranger Admin
- Ranger Usersync
- Ranger Tagsync
- Ranger KMS
- MySQL (demo metadata database)

It also includes example configuration for:

- Trino using Ranger for authorization
- DataHub ingesting metadata from Trino

## Project Layout

- dockerfile: multi-stage image build for Ranger
- entrypoint.sh: service-aware startup logic and demo config injection
- docker-compose.yml: full multi-service demo stack
- demo-config: minimal config files copied into service conf directories at startup
- examples/trino: example Trino Ranger plugin configuration
- examples/datahub: example DataHub ingestion recipe for Trino
- examples/ranger-policies: example Ranger policies for Trino

## Requirements

- Docker Engine with Compose support
- Internet access for first build (Maven artifacts, container images)
- Enough resources for a Java-heavy stack (at least 8 GB RAM recommended)

## Quick Start

1. Build and start everything:

   docker compose up -d --build

2. Check service status:

   docker compose ps

3. Tail admin logs:

   docker compose logs -f ranger-admin

4. Open Ranger Admin UI:

   http://localhost:6080/login.jsp

## Stop and Reset

- Stop services:

  docker compose down

- Stop and remove data volumes:

  docker compose down -v

## What The Startup Script Does

The startup flow in entrypoint.sh:

- resolves versioned Ranger script paths under /opt/ranger/dist
- seeds conf from conf.dist when needed
- copies files from demo-config into each service conf directory
- patches admin datasource properties from environment values
- starts each service and keeps the container foreground process alive by tailing service logs

## Database Defaults (Demo)

docker-compose.yml sets a demo MySQL service with:

- database: ranger
- user: ranger
- password: rangerpass
- root password: rootpass

Ranger Admin receives matching environment variables:

- RANGER_DB_HOST
- RANGER_DB_PORT
- RANGER_DB_NAME
- RANGER_DB_USER
- RANGER_DB_PASSWORD

## Known Demo Notes

- This setup is for local demo and development only.
- Credentials are hardcoded for convenience.
- TLS, external LDAP, and production hardening are not configured.

## Troubleshooting

### Admin page returns 404 or connection reset

- Wait for full admin startup:

  docker compose logs -f ranger-admin

- Validate endpoint:

  curl -i http://localhost:6080/login.jsp

### DriverSpy claims to not accept jdbcUrl

This usually means the running image does not yet include your latest Dockerfile changes.

- Force fresh rebuild:

  docker compose down -v
  docker compose build --no-cache
  docker compose up -d

- Confirm admin image has a MySQL connector jar:

  docker compose exec -T ranger-admin /bin/sh -lc "find /opt/ranger -type f -name '*mysql*jar'"

### Service keeps starting but not healthy

Check individual logs:

- docker compose logs ranger-admin
- docker compose logs ranger-usersync
- docker compose logs ranger-tagsync
- docker compose logs ranger-kms

## Useful Commands

- Rebuild only Ranger image:

  docker compose build ranger-admin

- Restart stack without rebuild:

  docker compose restart

- Inspect effective compose config:

  docker compose config

## Trino Example Config

Example Trino-side Ranger plugin configuration is provided in [examples/trino](examples/trino).

Files included:

- [examples/trino/access-control.properties](examples/trino/access-control.properties)
- [examples/trino/ranger-trino-security.xml](examples/trino/ranger-trino-security.xml)
- [examples/trino/ranger-trino-audit.xml](examples/trino/ranger-trino-audit.xml)
- [examples/trino/ranger-policymgr-ssl.xml](examples/trino/ranger-policymgr-ssl.xml)
- [examples/trino/core-site.xml](examples/trino/core-site.xml)

These examples assume:

- Ranger Admin is reachable at `http://ranger-admin:6080`
- the Ranger service name for Trino is `trino-dev`

You still need to:

- mount these files into your Trino coordinator
- create a matching Trino service in Ranger Admin
- create policies in Ranger for catalogs, schemas, tables, columns, and query execution

Example policy templates are provided in [examples/ranger-policies/trino-policy-examples.yaml](examples/ranger-policies/trino-policy-examples.yaml).

## DataHub Example Config

Example DataHub ingestion configuration for Trino is provided in [examples/datahub/trino-to-datahub.yml](examples/datahub/trino-to-datahub.yml).

This recipe shows how to:

- connect DataHub ingestion to a Trino coordinator
- ingest schemas, tables, views, and lineage
- map a Trino catalog to a connector platform

Important distinction:

- Ranger controls authorization for Trino
- DataHub ingests metadata and lineage from Trino

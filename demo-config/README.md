# Ranger Demo Config Files

This folder contains minimal runtime config files copied into each service at container startup.

## Files

- `admin/conf/core-site.xml`: Required by Ranger Admin Spring context on startup.
- `admin/conf/hdfs-site.xml`: Optional placeholder for demo Hadoop classpath completeness.
- `usersync/conf/core-site.xml`: Minimal Hadoop core config for usersync classpath.
- `tagsync/conf/core-site.xml`: Minimal Hadoop core config for tagsync classpath.
- `kms/conf/core-site.xml`: Minimal Hadoop core config for KMS classpath.

## How They Are Applied

`entrypoint.sh` copies these files into service-specific live `conf` directories after seeding from `conf.dist`.
The `docker-compose.yml` mounts this folder as `/demo-config` read-only in all services.

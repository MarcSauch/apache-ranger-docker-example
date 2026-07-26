# ============================================================
# Stage 1: Build Apache Ranger from source
# ============================================================
ARG RANGER_BASE_VERSION=20260123-2-17
FROM registry.access.redhat.com/ubi8/openjdk-11:1.21-1.1736337912 AS builder

ARG RANGER_VERSION=2.8.0
ARG RANGER_GIT_REF=release-ranger-2.8.0

USER root

# Install git and Maven (handles both Ubuntu and RHEL-based base images)
RUN if grep -qi ubuntu /etc/os-release; then \
      apt-get update && apt-get -y install --no-install-recommends curl git maven; \
    elif grep -qi rhel /etc/os-release; then \
      microdnf install -y git curl maven; \
    fi

# Download PostgreSQL JDBC driver during build (used in runtime stage)
RUN curl -fsSL \
      "https://jdbc.postgresql.org/download/postgresql-42.7.3.jar" \
      -o /tmp/postgresql.jar

WORKDIR /build

# Clone only the specified tag/branch and build — skipping tests for speed
RUN git clone --depth 1 --branch ${RANGER_GIT_REF} \
      https://github.com/apache/ranger.git . \
    && mvn clean package -T 1C -DskipTests 
# ============================================================
# Stage 2: Runtime image
# ============================================================
FROM apache/ranger-base:${RANGER_BASE_VERSION}

ARG RANGER_VERSION=2.8.0

ENV RANGER_HOME=/opt/ranger
ENV RANGER_SCRIPTS=/home/ranger/scripts

# Copy built admin tarball and JDBC driver from the build stage
COPY --from=builder /build/target/ranger-${RANGER_VERSION}-admin.tar.gz \
     /home/ranger/dist/
COPY --from=builder /tmp/postgresql.jar /usr/share/java/postgresql.jar

# Copy startup scripts from the cloned source tree
COPY --from=builder \
     /build/dev-support/ranger-docker/scripts/admin/ranger.sh \
     ${RANGER_SCRIPTS}/ranger.sh
COPY --from=builder \
     /build/dev-support/ranger-docker/scripts/admin/create-ranger-services.py \
     ${RANGER_SCRIPTS}/create-ranger-services.py

# Extract admin, create symlink, clean up default install.properties
# (install.properties is supplied at runtime via a volume mount)
RUN tar xvfz /home/ranger/dist/ranger-${RANGER_VERSION}-admin.tar.gz \
      --directory=${RANGER_HOME} \
    && ln -s ${RANGER_HOME}/ranger-${RANGER_VERSION}-admin ${RANGER_HOME}/admin \
    && rm -f /home/ranger/dist/ranger-${RANGER_VERSION}-admin.tar.gz \
    && rm -f ${RANGER_HOME}/admin/install.properties \
    && mkdir -p /var/run/ranger /var/log/ranger \
    && chown -R ranger:ranger \
         ${RANGER_HOME}/admin/ \
         ${RANGER_SCRIPTS}/ \
         /var/run/ranger/ \
         /var/log/ranger/ \
    && chmod 755 ${RANGER_SCRIPTS}/ranger.sh

EXPOSE 6080

USER ranger

ENTRYPOINT ["/home/ranger/scripts/ranger.sh"]

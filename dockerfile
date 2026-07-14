FROM fedora:42 AS builder


ARG RANGER_VERSION=2.6.0
ARG MYSQL_CONNECTOR_VERSION=8.4.0
ENV JAVA_HOME=/usr/lib/jvm/java-21-openjdk


RUN dnf -y update && \
    dnf install -y \
        git \
        wget \
        unzip \
        tar \
        which \
        procps-ng \
        findutils \
        hostname \
        shadow-utils \
        gcc \
        gcc-c++ \
        make \
        python3 \
        nodejs \
        npm \
        java-21-openjdk-devel \
        maven \
        openssl \
        krb5-devel \
        cyrus-sasl-devel \
        openldap-devel \
        libXi-devel \
        && dnf clean all


WORKDIR /build
RUN git clone \
    --depth 1 \
    https://github.com/apache/ranger.git


WORKDIR /build/ranger

RUN mvn \
        clean package \
        -DskipTests



FROM registry.access.redhat.com/ubi9/openjdk-17-runtime AS ranger-base

USER root

LABEL org.opencontainers.image.title="Apache Ranger"

ENV RANGER_HOME=/opt/ranger

ENV JAVA_HOME=/usr/lib/jvm/jre-17

WORKDIR /opt


RUN microdnf install -y \
        shadow-utils \
        hostname \
        procps-ng \
        which \
        python3 \
        openssl \
        cyrus-sasl \
        openldap \
    && microdnf clean all

RUN groupadd -g 10001 ranger && \
    useradd \
      -u 10001 \
      -g ranger \
      -d /opt/ranger \
      -s /sbin/nologin \
      ranger

COPY --from=builder \
    /build/ranger/target \
    /opt/ranger

RUN mkdir -p /opt/ranger/dist && \
    cd /opt/ranger/dist && \
    for f in /opt/ranger/*.tar.gz; do \
        tar xf "$f"; \
    done

RUN curl -fsSL -o /tmp/mysql-connector-j.jar \
            "https://repo1.maven.org/maven2/com/mysql/mysql-connector-j/${MYSQL_CONNECTOR_VERSION}/mysql-connector-j-${MYSQL_CONNECTOR_VERSION}.jar" \
        && for d in /opt/ranger/dist/ranger-*-admin/ews/webapp/WEB-INF/lib; do \
                 if [ -d "$d" ]; then \
                     cp /tmp/mysql-connector-j.jar "$d/"; \
                 fi; \
             done \
        && rm -f /tmp/mysql-connector-j.jar

RUN mkdir -p /var/run/ranger && \
    for d in /opt/ranger/dist/ranger-*-admin/ews /opt/ranger/dist/ranger-*-kms/ews; do \
        if [ -d "$d" ]; then \
            mkdir -p "$d/logs"; \
        fi; \
    done

RUN mkdir -p /var/run/ranger_kms /var/log/ranger/tagsync

RUN chown -R ranger:ranger /opt/ranger
RUN chown -R ranger:ranger /var/run/ranger
RUN chown -R ranger:ranger /var/run/ranger_kms /var/log/ranger

USER ranger


COPY  --chown=ranger:ranger entrypoint.sh /

RUN chmod +x /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]
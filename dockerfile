FROM fedora:41 AS builder


ARG RANGER_VERSION=release-ranger-2.8.0
ARG MYSQL_CONNECTOR_VERSION=8.4.0
ENV JAVA_HOME=/usr/lib/jvm/java-11-openjdk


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
        maven \
        openssl \
        krb5-devel \
        java-11-openjdk-devel \
        cyrus-sasl-devel \
        openldap-devel \
        libXi-devel \
        && dnf clean all 

ENV PATH="$JAVA_HOME/bin:$PATH"


WORKDIR /build
RUN git clone \
    --depth 1 \
    https://github.com/apache/ranger.git \
    --branch ${RANGER_VERSION} \
    --single-branch

WORKDIR /build/ranger

# RUN mvn \
#         clean package \
#         -DskipTests \
#         -T 2C \
#         -DskipTests
RUN retries=10; \
    until mvn clean package -DskipTests -T 1C -DskipTests; do \
        retries=$((retries - 1)); \
        if [ "$retries" -le 0 ]; then \
            echo "Maven build failed after 10 attempts"; \
            exit 1; \
        fi; \
        echo "Build failed, retrying in 5 seconds... ($retries retries remaining)"; \
        sleep 5; \
    done


FROM registry.access.redhat.com/ubi8/openjdk-8:1.23 AS ranger-base

USER root

LABEL org.opencontainers.image.title="Apache Ranger"

ENV RANGER_HOME=/opt/ranger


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
    /temp/ranger

RUN mkdir -p /opt/ranger && \
    cd /opt/ranger && \
    for f in /temp/ranger/*.tar.gz; do \
        tar xf "$f"; \
    done \
    && cp -r /temp/ranger/*.tar.gz /opt/ranger/



# RUN mkdir -p /var/run/ranger && \
#     for d in /opt/ranger/dist/ranger-*-admin/ews /opt/ranger/dist/ranger-*-kms/ews; do \
#         if [ -d "$d" ]; then \
#             mkdir -p "$d/logs"; \
#         fi; \
#     done

# RUN mkdir -p /var/run/ranger_kms /var/log/ranger/tagsync

RUN chown -R ranger:ranger /opt/ranger
RUN chown -R ranger:ranger /var/run/ranger
RUN chown -R ranger:ranger /var/run/ranger_kms /var/log/ranger

USER ranger


COPY  --chown=ranger:ranger entrypoint.sh /

RUN chmod +x /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]
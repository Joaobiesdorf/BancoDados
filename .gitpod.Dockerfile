FROM gitpod/workspace-full

USER root

# Instalar PostgreSQL dentro do GitPod
RUN apt-get update \
    && apt-get install -y postgresql postgresql-contrib \
    && service postgresql start \
    && sed -i "s/^#listen_addresses =.*/listen_addresses = '*'/" /etc/postgresql/*/main/postgresql.conf \
    && sed -i "s/^#port =.*/port = 5432/" /etc/postgresql/*/main/postgresql.conf

USER gitpod

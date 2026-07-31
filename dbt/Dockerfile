# Standalone dbt container — deliberately separate from the Spark image so the
# dbt/Python toolchain never mixes with Spark's JVM runtime.
FROM python:3.11-slim

RUN apt-get update && \
    apt-get install -y --no-install-recommends build-essential libsasl2-dev git && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /usr/app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Keeps the container alive so you can `docker compose exec dbt dbt <cmd>`.
CMD ["tail", "-f", "/dev/null"]

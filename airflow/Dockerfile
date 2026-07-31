# Airflow image = official Apache Airflow base + dbt installed on top, so a
# BashOperator can call `dbt` directly without shelling out to another container.
FROM apache/airflow:3.3.0-python3.11

USER airflow
COPY requirements.txt /requirements.txt
RUN pip install --no-cache-dir -r /requirements.txt

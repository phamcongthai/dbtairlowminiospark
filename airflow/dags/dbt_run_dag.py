"""Minimal DAG to prove Airflow can trigger a dbt run against the Spark
Thrift Server. Not meant to be a production pattern — just a wiring check."""

from datetime import datetime

from airflow.sdk import DAG
from airflow.providers.standard.operators.bash import BashOperator

DBT_PROJECT_DIR = "/opt/airflow/dbt/my_dbt_project"
DBT_PROFILES_DIR = "/opt/airflow/dbt"

with DAG(
    dag_id="dbt_run_example",
    description="Run the sample dbt project against Spark Thrift Server",
    start_date=datetime(2026, 1, 1),
    schedule=None,   # trigger manually from the UI
    catchup=False,
    tags=["dbt", "spark", "lab"],
) as dag:
    dbt_debug = BashOperator(
        task_id="dbt_debug",
        bash_command=f"dbt debug --project-dir {DBT_PROJECT_DIR} --profiles-dir {DBT_PROFILES_DIR}",
    )

    dbt_run = BashOperator(
        task_id="dbt_run",
        bash_command=f"dbt run --project-dir {DBT_PROJECT_DIR} --profiles-dir {DBT_PROFILES_DIR}",
    )

    dbt_debug >> dbt_run

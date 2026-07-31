#!/bin/bash
set -euo pipefail

# Extra jars (e.g. a manually-added Oracle ojdbc driver) can be dropped into
# ./spark/jars on the host, which is bind-mounted to $SPARK_HOME/jars-extra.
if [ -d "${SPARK_HOME}/jars-extra" ]; then
  find "${SPARK_HOME}/jars-extra" -name '*.jar' -exec cp -n {} "${SPARK_HOME}/jars/" \;
fi

case "${SPARK_MODE:-master}" in
  master)
    exec "${SPARK_HOME}/bin/spark-class" org.apache.spark.deploy.master.Master \
      --host 0.0.0.0 --port 7077 --webui-port 8080
    ;;

  worker)
    exec "${SPARK_HOME}/bin/spark-class" org.apache.spark.deploy.worker.Worker \
      "${SPARK_MASTER_URL:-spark://spark-master:7077}" --webui-port 8081
    ;;

  thrift)
    # start-thriftserver.sh daemonizes and exits, which kills the container.
    # Launching the HiveThriftServer2 class directly via spark-submit keeps
    # it in the foreground, which is what Docker needs (PID 1 stays alive).
    exec "${SPARK_HOME}/bin/spark-submit" \
      --class org.apache.spark.sql.hive.thriftserver.HiveThriftServer2 \
      --master "${SPARK_MASTER_URL:-spark://spark-master:7077}" \
      --name "Thrift JDBC/ODBC Server" \
      --conf spark.hadoop.hive.server2.thrift.port=10000 \
      --conf spark.hadoop.hive.server2.thrift.bind.host=0.0.0.0 \
      "${SPARK_HOME}/jars/spark-hive-thriftserver_2.12-${SPARK_VERSION_RUNTIME:-3.5.9}.jar"
    ;;

  *)
    echo "Unknown SPARK_MODE '${SPARK_MODE:-}': expected master|worker|thrift" >&2
    exec "$@"
    ;;
esac

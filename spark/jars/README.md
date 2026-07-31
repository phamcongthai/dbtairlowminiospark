# spark/jars/

Drop extra jars here that you don't want baked into the image — they're
bind-mounted read-only into `$SPARK_HOME/jars-extra` in every Spark
container and copied into `$SPARK_HOME/jars` at container start
(see `spark/entrypoint.sh`).

This is where you'll eventually put the Oracle JDBC driver
(`ojdbc8.jar` or `ojdbc11.jar`) once you're ready to connect Spark to your
Oracle training instance. Oracle's driver is under Oracle's own license and
can't be auto-downloaded — get it from:
https://www.oracle.com/database/technologies/appdev/jdbc-downloads.html

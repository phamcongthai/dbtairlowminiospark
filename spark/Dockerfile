# Apache Spark image built from the OFFICIAL Apache Spark binary distribution
# (downloaded from https://archive.apache.org/dist/spark/ — NOT bitnami/spark),
# so the configuration you see here is Spark's own, unmodified by a third-party packager.

FROM eclipse-temurin:17-jre-jammy

ARG SPARK_VERSION=3.5.9
ARG HADOOP_VERSION=3.3.4
ARG AWS_SDK_BUNDLE_VERSION=1.12.262

ENV SPARK_HOME=/opt/spark
ENV PATH="${SPARK_HOME}/bin:${SPARK_HOME}/sbin:${PATH}"

RUN apt-get update && \
    apt-get install -y --no-install-recommends curl gnupg procps && \
    rm -rf /var/lib/apt/lists/*

# --- Download the official Apache Spark distribution (pre-built for Hadoop 3) ---
# Mirrors rotate, so we fall back to the permanent archive.apache.org location if needed.
RUN set -eux; \
    SPARK_TGZ="spark-${SPARK_VERSION}-bin-hadoop3.tgz"; \
    ( curl -fsSL -o "/tmp/${SPARK_TGZ}" "https://dlcdn.apache.org/spark/spark-${SPARK_VERSION}/${SPARK_TGZ}" \
      || curl -fsSL -o "/tmp/${SPARK_TGZ}" "https://archive.apache.org/dist/spark/spark-${SPARK_VERSION}/${SPARK_TGZ}" ); \
    mkdir -p "${SPARK_HOME}"; \
    tar -xzf "/tmp/${SPARK_TGZ}" -C "${SPARK_HOME}" --strip-components=1; \
    rm "/tmp/${SPARK_TGZ}"

# --- S3A support: hadoop-aws MUST match the Hadoop version bundled in this Spark
#     distribution (3.3.4 for spark-3.5.9-bin-hadoop3), and aws-java-sdk-bundle
#     must match the version hadoop-aws-<version> was built/tested against. ---
RUN set -eux; \
    curl -fsSL -o "${SPARK_HOME}/jars/hadoop-aws-${HADOOP_VERSION}.jar" \
      "https://repo1.maven.org/maven2/org/apache/hadoop/hadoop-aws/${HADOOP_VERSION}/hadoop-aws-${HADOOP_VERSION}.jar"; \
    curl -fsSL -o "${SPARK_HOME}/jars/aws-java-sdk-bundle-${AWS_SDK_BUNDLE_VERSION}.jar" \
      "https://repo1.maven.org/maven2/com/amazonaws/aws-java-sdk-bundle/${AWS_SDK_BUNDLE_VERSION}/aws-java-sdk-bundle-${AWS_SDK_BUNDLE_VERSION}.jar"

# --- Oracle JDBC driver (added later, manually) ---
# Oracle's ojdbc8.jar (or ojdbc11.jar) is under Oracle's own license and cannot be
# auto-downloaded. When you're ready to connect to the Oracle training instance,
# download it yourself from https://www.oracle.com/database/technologies/appdev/jdbc-downloads.html
# and drop the jar into ./spark/jars/ (mounted into $SPARK_HOME/jars by docker-compose),
# or COPY it here and rebuild the image.

COPY conf/spark-defaults.conf ${SPARK_HOME}/conf/spark-defaults.conf
COPY conf/hive-site.xml ${SPARK_HOME}/conf/hive-site.xml
COPY conf/log4j2.properties ${SPARK_HOME}/conf/log4j2.properties
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 7077 8080 8081 10000 4040

ENTRYPOINT ["/entrypoint.sh"]

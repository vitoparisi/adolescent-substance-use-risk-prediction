#!/usr/bin/env bash
# Variabili d'ambiente di Spark.

# Rileva Java in automatico
export JAVA_HOME=$(readlink -f /usr/bin/java | sed "s:/bin/java::")

# Cartella di configurazione di Hadoop/YARN
export HADOOP_CONF_DIR=/usr/local/hadoop-3.4.2/etc/hadoop
export YARN_CONF_DIR=/usr/local/hadoop-3.4.2/etc/hadoop

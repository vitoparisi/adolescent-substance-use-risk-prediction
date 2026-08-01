#!/usr/bin/env bash
# RIPRESA del cluster dopo un riavvio delle VM (NON formatta: i dati in HDFS restano).
# Eseguire come utente hadoop sul node-master.
export HADOOP_HOME=/usr/local/hadoop-3.4.2
export HADOOP_CONF_DIR=$HADOOP_HOME/etc/hadoop
export PATH=$HADOOP_HOME/bin:$HADOOP_HOME/sbin:$PATH

echo "=== Avvio HDFS + YARN (senza formattare) ==="
start-dfs.sh  2>&1 | grep -iE "Starting|error"
start-yarn.sh 2>&1 | grep -iE "Starting|error"
sleep 8
echo ""
echo "=== Stato ==="
jps | grep -vE "Jps"
echo "DataNode vivi:"; hdfs dfsadmin -report 2>/dev/null | grep "Live datanodes"
echo "Dati ancora in HDFS:"; hdfs dfs -ls -h /dati 2>/dev/null | grep -v "^Found"

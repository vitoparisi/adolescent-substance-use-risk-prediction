#!/usr/bin/env bash
# Avvio del cluster HDFS + YARN. Da eseguire come utente hadoop sul node-master.
export HADOOP_HOME=/usr/local/hadoop-3.4.2
export HADOOP_CONF_DIR=$HADOOP_HOME/etc/hadoop
export PATH=$HADOOP_HOME/bin:$HADOOP_HOME/sbin:$PATH

echo "=== 1) Formatto HDFS (NameNode) ==="
hdfs namenode -format -force -nonInteractive 2>&1 | grep -iE "successfully formatted|exception|error" | head -3

echo "=== 2) Avvio HDFS (NameNode + DataNode su node1/node2) ==="
start-dfs.sh 2>&1 | grep -iE "Starting|node-master|node1|node2|error"

echo "=== 3) Avvio YARN (ResourceManager + NodeManager) ==="
start-yarn.sh 2>&1 | grep -iE "Starting|node-master|node1|node2|error"

sleep 10
echo ""
echo "=== Processi Java sul master (jps) ==="
jps | grep -vE "Jps"

echo ""
echo "=== HDFS: DataNode vivi ==="
hdfs dfsadmin -report 2>/dev/null | grep -E "Live datanodes|^Name:|^Hostname:"

echo ""
echo "=== YARN: NodeManager attivi ==="
yarn node -list 2>/dev/null | tail -5

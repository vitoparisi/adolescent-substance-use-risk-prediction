#!/usr/bin/env bash
# Carica il dataset HBSC in HDFS (distribuito sui DataNode) e stacca i jar di Spark
# su HDFS. Eseguire come utente hadoop sul master.
export HADOOP_HOME=/usr/local/hadoop-3.4.2
export HADOOP_CONF_DIR=$HADOOP_HOME/etc/hadoop
export SPARK_HOME=/usr/local/spark-4.0.1-bin-hadoop3
export PATH=$HADOOP_HOME/bin:$HADOOP_HOME/sbin:$PATH

# Decomprime il CSV se nel repo c'e' solo la versione .gz
CSV=/vagrant/data/HBSC2018OAed1.csv
if [ ! -f "$CSV" ]; then
  echo "=== CSV grezzo assente: lo decomprimo da HBSC2018OAed1.csv.gz ==="
  gunzip -k /vagrant/data/HBSC2018OAed1.csv.gz
fi

echo "=== Creo /dati in HDFS e carico il CSV ==="
hdfs dfs -mkdir -p /dati
hdfs dfs -put -f "$CSV" /dati/
echo ""
echo "=== Contenuto di /dati in HDFS ==="
hdfs dfs -ls -h /dati
echo ""
echo "=== Come e' distribuito il file (blocchi + repliche) ==="
hdfs fsck /dati/HBSC2018OAed1.csv -files -blocks 2>/dev/null | grep -iE "Total blocks|Total size|replicated blocks|Average block|default replication"

# Senza questo, ogni submission Spark ricarica l'intera installazione (~400MB) nella
# cache locale di YARN su ogni nodo, riempiendo il disco dopo poche esecuzioni (vedi
# spark.yarn.jars in conf/spark/spark-defaults.conf). Idempotente: se i jar sono gia'
# su HDFS non li ricarica.
echo ""
if hdfs dfs -test -e /spark-libs/jars 2>/dev/null; then
  echo "=== Jar di Spark gia' presenti su HDFS (/spark-libs/jars), salto il caricamento ==="
else
  echo "=== Carico i jar di Spark su HDFS (/spark-libs/jars), una tantum ==="
  hdfs dfs -mkdir -p /spark-libs
  hdfs dfs -put "$SPARK_HOME/jars" /spark-libs/jars
fi
hdfs dfs -count /spark-libs/jars

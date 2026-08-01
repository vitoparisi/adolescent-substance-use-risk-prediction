#!/usr/bin/env bash
# Avvia Jupyter sul node-master, con l'ambiente Spark/YARN, accessibile dalla rete privata.
# Eseguire come utente hadoop.
export SPARK_HOME=/usr/local/spark-4.0.1-bin-hadoop3
export HADOOP_HOME=/usr/local/hadoop-3.4.2
export HADOOP_CONF_DIR=$HADOOP_HOME/etc/hadoop
export YARN_CONF_DIR=$HADOOP_HOME/etc/hadoop
export PYSPARK_PYTHON=python3
export PATH=$HADOOP_HOME/bin:$SPARK_HOME/bin:$PATH

# Fa girare il notebook su YARN leggendo da HDFS
export SPARK_MASTER=yarn

# Se gia' attivo, non riavviare
if pgrep -f "jupyter.*8888" >/dev/null; then
  echo "Jupyter risulta gia' in esecuzione."
else
  nohup jupyter notebook --ip=0.0.0.0 --port=8888 --no-browser \
    --ServerApp.token=bigdata --ServerApp.root_dir=/vagrant \
    > /tmp/jupyter.log 2>&1 &
  sleep 9
fi

echo "=== Jupyter in ascolto? ==="
jupyter server list 2>/dev/null
echo "--- ultime righe log ---"
tail -6 /tmp/jupyter.log 2>/dev/null

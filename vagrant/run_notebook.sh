#!/usr/bin/env bash
# Esegue il notebook headless (senza browser) sul cluster e salva l'output.
# Eseguire come utente hadoop sul node-master.
export SPARK_HOME=/usr/local/spark-4.0.1-bin-hadoop3
export HADOOP_HOME=/usr/local/hadoop-3.4.2
export HADOOP_CONF_DIR=$HADOOP_HOME/etc/hadoop
export YARN_CONF_DIR=$HADOOP_HOME/etc/hadoop
export PYSPARK_PYTHON=python3
export PATH=$HADOOP_HOME/bin:$SPARK_HOME/bin:$PATH

# Fa girare il notebook su YARN leggendo da HDFS
export SPARK_MASTER=yarn
cd /vagrant

# Copia di sicurezza del notebook prima della sovrascrittura
cp -f TM_Project_Vito_Parisi.ipynb TM_Project_Vito_Parisi.backup.ipynb

echo "=== Eseguo TM_Project_Vito_Parisi.ipynb IN-PLACE (timeout 5400s/cella) ==="
# --inplace: scrive gli output nello stesso file
jupyter nbconvert --to notebook --execute --inplace \
  TM_Project_Vito_Parisi.ipynb \
  --ExecutePreprocessor.timeout=5400 \
  --ExecutePreprocessor.kernel_name=python3 2>&1
echo "EXIT_CODE=$?"

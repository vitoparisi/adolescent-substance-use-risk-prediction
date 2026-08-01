#!/usr/bin/env bash

# Disattiva i prompt di apt e i riavvii automatici dei servizi
export DEBIAN_FRONTEND=noninteractive
export NEEDRESTART_SUSPEND=1
export NEEDRESTART_MODE=a

# Estende la partizione, l'LVM e il filesystem all'intero disco da 50GB
growpart /dev/sda 3 || true       # partizione sda3
pvresize /dev/sda3 || true        # physical volume LVM
lvextend -l +100%FREE /dev/ubuntu-vg/ubuntu-lv || true   # logical volume
resize2fs /dev/ubuntu-vg/ubuntu-lv || true               # filesystem

# Crea e attiva un file di swap da 1,5 GB
if [ ! -f /swapfile ]; then
  fallocate -l 1536M /swapfile 2>/dev/null || dd if=/dev/zero of=/swapfile bs=1M count=1536
  chmod 600 /swapfile
  mkswap /swapfile
  swapon /swapfile
fi

apt-get update
# openjdk-21-jdk-headless fornisce gli strumenti JDK usati dagli script (jps)
apt-get install -y python3 default-jre openjdk-21-jdk-headless python3-pip

cd /vagrant

# Rilevamento dinamico Java
JAVA_VAL=$(readlink -f /usr/bin/java | sed "s:/bin/java::")

# Installa i pacchetti Python del notebook da wheel precompilati.
# pyspark non e' incluso: viene usato direttamente da SPARK_HOME.
python3 -m pip install --upgrade pip --break-system-packages
python3 -m pip install --break-system-packages --ignore-installed --prefer-binary jupyter notebook ipykernel findspark matplotlib pandas seaborn numpy scikit-learn

# Installa Spark dalla copia in /vagrant/downloads, oppure la scarica se assente
if ! [ -d /usr/local/spark-4.0.1-bin-hadoop3 ]; then
  if [ -f /vagrant/downloads/spark-4.0.1-bin-hadoop3.tgz ]; then
    echo "Estraggo Spark dalla copia locale condivisa..."
    tar -C /usr/local -xzf /vagrant/downloads/spark-4.0.1-bin-hadoop3.tgz
  else
    echo "Copia locale assente: scarico Spark da archive.apache.org (lento)..."
    wget -q https://archive.apache.org/dist/spark/spark-4.0.1/spark-4.0.1-bin-hadoop3.tgz
    tar -C /usr/local -xzf spark-4.0.1-bin-hadoop3.tgz
    rm spark-4.0.1-bin-hadoop3.tgz
  fi
fi

# Installa Hadoop dalla copia in /vagrant/downloads, oppure la scarica se assente
if ! [ -d /usr/local/hadoop-3.4.2 ]; then
  if [ -f /vagrant/downloads/hadoop-3.4.2.tar.gz ]; then
    echo "Estraggo Hadoop dalla copia locale condivisa..."
    tar -C /usr/local -xzf /vagrant/downloads/hadoop-3.4.2.tar.gz
  else
    echo "Copia locale assente: scarico Hadoop dal CDN..."
    wget -q https://dlcdn.apache.org/hadoop/common/hadoop-3.4.2/hadoop-3.4.2.tar.gz
    tar -C /usr/local -xzf hadoop-3.4.2.tar.gz
    rm hadoop-3.4.2.tar.gz
  fi
fi

# Copia configurazioni
cp /vagrant/conf/hosts /etc/hosts
cp -r /vagrant/conf/hadoop/* /usr/local/hadoop-3.4.2/etc/hadoop
cp -r /vagrant/conf/spark/* /usr/local/spark-4.0.1-bin-hadoop3/conf

# Creazione utente e cartelle
id -u hadoop &>/dev/null || adduser --home /home/hadoop --shell /bin/bash --disabled-password --gecos "" hadoop
mkdir -p /home/vagrant/hadoop_data/hdfs/namenode
mkdir -p /home/vagrant/hadoop_data/hdfs/datanode
chmod a+x /home/vagrant
chown -R hadoop:hadoop /usr/local/hadoop-3.4.2
chown -R hadoop:hadoop /usr/local/spark-4.0.1-bin-hadoop3
chown -R hadoop:hadoop /home/vagrant/hadoop_data

# --- SSH passwordless per l'utente hadoop ---
# Genera la chiave condivisa in /vagrant/conf/cluster_ssh al primo nodo che esegue il
# provisioning; gli altri riusano la stessa. La chiave non e' versionata (vedi .gitignore).
if [ ! -f /vagrant/conf/cluster_ssh/id_rsa ]; then
  mkdir -p /vagrant/conf/cluster_ssh
  ssh-keygen -t rsa -b 4096 -N "" -f /vagrant/conf/cluster_ssh/id_rsa
fi
install -d -o hadoop -g hadoop -m 700 /home/hadoop/.ssh
install -o hadoop -g hadoop -m 600 /vagrant/conf/cluster_ssh/id_rsa     /home/hadoop/.ssh/id_rsa
install -o hadoop -g hadoop -m 644 /vagrant/conf/cluster_ssh/id_rsa.pub /home/hadoop/.ssh/id_rsa.pub
install -o hadoop -g hadoop -m 600 /vagrant/conf/cluster_ssh/id_rsa.pub /home/hadoop/.ssh/authorized_keys
# Disattiva la conferma dell'host per i nodi del cluster
cat > /home/hadoop/.ssh/config << 'SSHCFG'
Host node-master node1 node2 localhost 0.0.0.0
    StrictHostKeyChecking no
    UserKnownHostsFile /dev/null
SSHCFG
chown hadoop:hadoop /home/hadoop/.ssh/config
chmod 600 /home/hadoop/.ssh/config

# Variabili d'ambiente per l'utente vagrant
if ! grep -q "HADOOP_HOME" /home/vagrant/.bashrc; then
  {
    echo "export JAVA_HOME=$JAVA_VAL"
    echo "export HADOOP_HOME=/usr/local/hadoop-3.4.2"  
    echo "export SPARK_HOME=/usr/local/spark-4.0.1-bin-hadoop3"
    echo 'export PATH=$PATH:$HADOOP_HOME/bin:$HADOOP_HOME/sbin:$SPARK_HOME/bin'
  } >> /home/vagrant/.bashrc
fi

# Imposta JAVA_HOME in hadoop-env.sh
sed -i "s|^#* *export JAVA_HOME=.*|export JAVA_HOME=$JAVA_VAL|" /usr/local/hadoop-3.4.2/etc/hadoop/hadoop-env.sh

# Variabili d'ambiente per l'utente hadoop
sudo -i -u hadoop bash << 'EOF'
# Rileva Java nella sessione dell'utente hadoop
JAVA_VAL=$(readlink -f /usr/bin/java | sed "s:/bin/java::")

if ! grep -q "HADOOP_HOME" ~/.bashrc; then
  {
    echo "export JAVA_HOME=$JAVA_VAL"
    echo "export HADOOP_HOME=/usr/local/hadoop-3.4.2"
    echo "export HADOOP_CONF_DIR=/usr/local/hadoop-3.4.2/etc/hadoop"
    echo "export SPARK_HOME=/usr/local/spark-4.0.1-bin-hadoop3"
    echo 'export PATH=$PATH:$JAVA_HOME/bin:$HADOOP_HOME/bin:$HADOOP_HOME/sbin:$SPARK_HOME/bin'
  } >> ~/.bashrc
fi
EOF

echo "Setup completato correttamente!"
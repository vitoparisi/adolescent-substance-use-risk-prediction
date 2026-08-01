# Predicting Substance-Use Risk in Adolescents

**Big Data Analytics and Text Mining (Module 2) — Vito Parisi**

A machine-learning system that predicts adolescent substance-use risk from psychosocial
factors, on the Health Behaviour in School-aged Children (HBSC) 2018 survey, built with
**PySpark**. It was developed to run on a real 3-node Hadoop/Spark cluster, but **also
runs standalone on a single machine**.

The entire analysis is in a single notebook:
[`vagrant/TM_Project_Vito_Parisi.ipynb`](vagrant/TM_Project_Vito_Parisi.ipynb).

---

## Quick start — just run the notebook

The notebook is self-contained: it reads the dataset included in `vagrant/data/` and runs
on a local Spark session (`local[*]`), so **no cluster is required**.

1. Install the libraries (exact versions are listed in the notebook's *Requirements* cell):

   ```shell
   pip install pyspark==4.0.1 pandas numpy matplotlib seaborn scikit-learn
   ```

2. Open `TM_Project_Vito_Parisi.ipynb` from the `vagrant/` folder and run the cells top
   to bottom.

## Repository layout

```
.
└── vagrant/
    ├── TM_Project_Vito_Parisi.ipynb   # the analysis (main deliverable)
    ├── Vagrantfile                    # defines the 3 VMs
    ├── bootstrap.sh                   # provisioning script (run automatically by `vagrant up`)
    ├── conf/                          # cluster configuration copied onto every node
    │   ├── hosts                      #   /etc/hosts (node-master, node1, node2)
    │   ├── hadoop/                    #   core/hdfs/yarn/mapred-site.xml + workers
    │   └── spark/                     #   spark-defaults.conf + spark-env.sh
    ├── downloads/                     # (git-ignored) optional local tarballs for fast provisioning
    ├── start_cluster.sh               # FIRST run: format HDFS + start HDFS/YARN
    ├── resume_cluster.sh              # after a reboot: start services WITHOUT formatting
    ├── load_to_hdfs.sh                # upload the HBSC dataset into HDFS (/dati)
    ├── start_jupyter.sh               # start Jupyter on the master (interactive use)
    ├── run_notebook.sh                # execute the notebook headless (batch use)
    └── data/
        ├── HBSC2018OAed1.csv.gz       # the dataset (compressed; the raw .csv is git-ignored)
        ├── HBSC2018OAed1.1.pdf        # the official HBSC codebook
        └── plots/                     # charts produced by the notebook
```

> **Data source:** HBSC 2017/2018, open-access after registration —
> <https://www.uib.no/en/hbscdata/113290/open-access>

---

## The distributed cluster (optional)

Everything below documents the 3-node Hadoop/Spark cluster on which the analysis was
originally run, provisioned with Vagrant and VirtualBox. To run the notebook on the
cluster (reading from HDFS instead of the local file), start it with the environment
variable `SPARK_MASTER=yarn` — the provided `start_jupyter.sh` and `run_notebook.sh` do
this automatically.

### Architecture

| Node | Hostname | IP | Roles |
|------|----------|-----|-------|
| Master | `node-master` | `192.168.33.2` | HDFS NameNode, YARN ResourceManager, Spark driver, Jupyter |
| Worker 1 | `node1` | `192.168.33.10` | HDFS DataNode, YARN NodeManager |
| Worker 2 | `node2` | `192.168.33.11` | HDFS DataNode, YARN NodeManager |

Each VM has 2 vCPU and 2560 MB RAM. Software stack: **Hadoop 3.4.2** (HDFS + YARN),
**Apache Spark 4.0.1** (running on YARN), **OpenJDK 21**, Python 3, Jupyter. The three
VMs share the host `vagrant/` folder as `/vagrant` inside the cluster.

### Prerequisites

- [VirtualBox](https://www.virtualbox.org/) and [Vagrant](https://www.vagrantup.com/) installed on the host
- About 8 GB of free RAM (3 × 2560 MB) and a few GB of disk
- The dataset is already included as `data/HBSC2018OAed1.csv.gz`; `load_to_hdfs.sh`
  decompresses it automatically, so nothing needs to be downloaded by hand

> **Note:** `bootstrap.sh` installs Hadoop and Spark from tarballs. If the (git-ignored)
> `downloads/` folder holds `hadoop-3.4.2.tar.gz` and `spark-4.0.1-bin-hadoop3.tgz`, each
> node uses those local copies; otherwise it downloads them from Apache (slower). Either
> way the cluster provisions without any manual step.

> All the cluster scripts must be run **as the `hadoop` user on `node-master`**.
> They read the shared folder as `/vagrant`.

### First-time setup and run

**1. Bring up and provision the cluster** (from the `vagrant/` folder on the host):

```shell
vagrant up --provision
```

This creates the three VMs and provisions each of them with `bootstrap.sh`, which:

- expands the root filesystem to the full 50 GB disk and adds a 1.5 GB swap file;
- installs **OpenJDK 21**, Python 3 and the Python packages used by the notebook
  (jupyter, findspark, matplotlib, pandas, seaborn, numpy, scikit-learn);
- installs **Hadoop 3.4.2** and **Spark 4.0.1**, from the tarballs in `downloads/` if
  present, otherwise downloading them from Apache;
- copies the cluster configuration from `conf/` (Hadoop, Spark and `/etc/hosts`);
- creates the `hadoop` user and sets up a shared SSH key, so the master can start the
  workers' services without a password. The key is generated during provisioning and is
  not stored in the repository.

> **Note:** on the cluster, PySpark is **not** installed via pip; it is used directly from
> `SPARK_HOME` through `findspark`. (Standalone, a normal `pip install pyspark` is enough —
> the notebook detects which case it is in.)

**2. Connect to the master and switch to the `hadoop` user:**

```shell
vagrant ssh node-master
sudo -i -u hadoop
```

**3. Start the cluster** (first time only — this **formats** HDFS, then starts HDFS and YARN):

```shell
bash /vagrant/start_cluster.sh
```

**4. Load the dataset into HDFS** (decompresses the CSV if needed, then splits it into
blocks across the two DataNodes):

```shell
bash /vagrant/load_to_hdfs.sh
```

The file is now available at `hdfs://node-master:9000/dati/HBSC2018OAed1.csv`,
which is the path the notebook reads when `SPARK_MASTER=yarn`.

The same script also stages Spark's own jars to `hdfs:///spark-libs/jars` (once,
idempotently) and points `spark.yarn.jars` at them. Without this, every Spark job
submission re-uploads the entire Spark installation (~400 MB) into YARN's local cache on
each node, which fills the small disks after a handful of runs.

**5. Run the analysis** — choose one of the two modes below.

#### Option A — Interactive (Jupyter in the browser)

```shell
bash /vagrant/start_jupyter.sh
```

Then open, from the host browser:

```
http://192.168.33.2:8888/?token=bigdata
```

Open `TM_Project_Vito_Parisi.ipynb` and run the cells top to bottom.

#### Option B — Headless (batch execution)

Runs the whole notebook on the cluster and writes the outputs back into the file:

```shell
bash /vagrant/run_notebook.sh
```

A backup of the clean notebook is saved first; on a cell error, nbconvert stops and
does **not** overwrite the source. Charts are written to `data/plots/`.

**6. Shut down** when finished (from the host):

```shell
exit          # leave the hadoop shell
exit          # leave the SSH session
vagrant halt  # power off the three VMs
```

### Resuming after a shutdown

The data in HDFS **persists** across `vagrant halt`, so there is no need to format
or reload it. To resume:

```shell
vagrant up
vagrant ssh node-master
sudo -i -u hadoop
bash /vagrant/resume_cluster.sh      # starts HDFS + YARN without formatting
```

Then run the analysis again with Option A or B above.

### Web interfaces

With the cluster running, from the host browser:

- **HDFS NameNode**: <http://192.168.33.2:9870>
- **YARN ResourceManager**: <http://192.168.33.2:8088>

### Notes

- Jupyter's working directory is the shared `/vagrant` folder, so the notebook and the
  generated plots are visible on the host as well.
- A full run of the notebook can take a while on this small cluster.

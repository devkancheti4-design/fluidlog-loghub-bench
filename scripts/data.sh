#!/bin/bash
# Download the 10 Loghub datasets (Zenodo record 8196385) into $ROOT/Denum/Logs/<name>/<name>.log,
# join multi-file datasets in sorted order, cut HDFS to its first 512 MiB at a line end, then check SHA256SUMS.
set -e; : "${ROOT:?set ROOT}"; SUMS="$(cd "$(dirname "$0")/.." && pwd)/SHA256SUMS"; L=$ROOT/Denum/Logs; Z=https://zenodo.org/api/records/8196385/files; mkdir -p $L; cd $L
for spec in Android:Android_v1.zip Apache:Apache.tar.gz BGL:BGL.zip Hadoop:Hadoop.zip HealthApp:HealthApp.tar.gz HPC:HPC.zip Linux:Linux.tar.gz Mac:Mac.tar.gz Proxifier:Proxifier.tar.gz; do
  n=${spec%%:*}; a=${spec##*:}; mkdir -p $n x
  case $a in *.zip) curl -sL -o a.zip $Z/$a/content && unzip -q -o a.zip -d x && rm a.zip;; *) curl -sL $Z/$a/content | tar -xz -C x;; esac
  find x -type f \( -name '*.log' -o -name '*.txt' \) ! -name '*structured*' ! -name '*templates*' ! -iname '*label*' ! -iname 'readme*' | sort | while read f; do cat "$f"; done > $n/$n.log
  rm -rf x; echo "$n $(wc -c < $n/$n.log) bytes"; done
mkdir -p HDFS; curl -sL -o h.zip $Z/HDFS_v1.zip/content; unzip -p h.zip HDFS.log | head -c 536870912 | sed '$d' > HDFS/HDFS.log; rm -f h.zip
cd $ROOT/Denum && shasum -a 256 -c "$SUMS"

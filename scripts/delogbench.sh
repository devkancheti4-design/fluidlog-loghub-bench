#!/bin/bash
# DeLog on the 10 datasets: size of its output folder, time, peak RAM, and a SHA-256 check of its own restore.
: "${ROOT:?set ROOT}"; cd $ROOT/Delog; mkdir -p Logs
for n in Apache Linux Proxifier Mac HealthApp HPC Hadoop Android BGL HDFS; do mkdir -p Logs/$n; ln -sf $ROOT/Denum/Logs/$n/$n.log Logs/$n/$n.log; rm -rf output/$n; mkdir -p output
  r=$( { /usr/bin/time -l ./Delog_compress $n text 100000 4 0 lzma normal >/dev/null 2>&1; } 2>&1 | awk '/ real/{t=$1}/maximum resident/{r=int($1/1048576)} END{print t"s "r"MB"}')
  z=$(find output/$n -type f -exec stat -f %z {} + | awk '{s+=$1} END{print s+0}')
  ./decompress output/$n r.log 4 >/dev/null 2>&1; a=$(shasum -a 256 < Logs/$n/$n.log | cut -c1-16); b=$(shasum -a 256 < r.log 2>/dev/null | cut -c1-16)
  [ "$a" = "$b" ] && rt=exact || rt=DIFFERS; rm -f r.log
  echo "$n DeLog=$z comp=$r restore=$rt"; rm -rf output/$n $ROOT/shm/*; done

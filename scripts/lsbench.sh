#!/bin/bash
# Set ROOT (folder holding Denum/, LogShrink/, venv/, venv311/, bin/7z) and FLUIDLOG (path to the fluidlog binary) first.
cd $ROOT/LogShrink/python_compression; export PATH=$ROOT/venv311/bin:$ROOT/bin:$PATH
for spec in Apache:6 Linux:5 Proxifier:4 Mac:5 HealthApp:3 HPC:6 Hadoop:5 Android:6 BGL:9; do n=${spec%%:*}; h=${spec##*:}; rm -rf out template/$n
  r=$( { /usr/bin/time -l python3 run.py -TN 8 -ds $n -I $ROOT/Denum/Logs/ -E E -K lzma -wh 50 -th 10 -NC 16 -C -P -V -S -outdir ./out -L $h >/dev/null 2>$ROOT/ls_$n.err; } 2>&1 | awk '/ real/{t=$1}/maximum resident/{r=int($1/1048576)} END{print t, r}')
  z=$(find out/$n -name '*.7z' -exec stat -f %z {} + 2>/dev/null | awk '{s+=$1} END{print s+0}'); tp=$(find template/$n -type f -exec stat -f %z {} + 2>/dev/null | awk '{s+=$1} END{print s+0}')
  echo "$n LogShrink 7z=$z templates=$tp time/RSS(MB)=$r" | tee -a $ROOT/ls_table.txt; rm -rf out; done

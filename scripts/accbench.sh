#!/bin/bash
# Set ROOT (folder holding Denum/, LogShrink/, venv/, venv311/, bin/7z) and FLUIDLOG (path to the fluidlog binary) first.
D=$ROOT/Denum/Logs; FL=$FLUIDLOG; O=$ROOT/o.flg
for n in Apache Linux Proxifier Mac HealthApp HPC Hadoop Android BGL HDFS; do f=$D/$n/$n.log
  r=$( { /usr/bin/time -l $FL c $f $O 2>/dev/null; } 2>&1 | awk '/ real/{t=$1}/maximum resident/{r=int($1/1048576)} END{print t" "r}'); z=$(stat -f %z $O)
  d=$( { /usr/bin/time -l $FL d $O - 2>/dev/null | cmp -s - $f && echo exact >&2 || echo BAD >&2; } 2>&1 | tr '\n' ' ')
  N=$(wc -l < $f); ok=0; bad=0; xt=0; for st in $(jot -r 10 0 $((N-5))); do s0=$(perl -MTime::HiRes=time -e 'print time'); $FL x $O $st 3 - > /tmp/.x 2>/dev/null; s1=$(perl -MTime::HiRes=time -e 'print time'); xt=$(echo "$xt+$s1-$s0" | bc); cmp -s /tmp/.x <(sed -n "$((st+1)),$((st+3))p" $f) && ok=$((ok+1)) || bad=$((bad+1)); done; rm -f /tmp/.x
  ch=$(SECDBG=1 $FL c $f /dev/null 2>&1 | grep -o "k=[0-9]" | head -1)
  echo "$n fluidlog=$z comp(s,MB)=$r dec=[$d] random10 ok=$ok bad=$bad avg=$(echo "scale=3;$xt/10" | bc)s chunk:${ch:-whole}" | tee -a acc_table.txt; rm -f $O; done

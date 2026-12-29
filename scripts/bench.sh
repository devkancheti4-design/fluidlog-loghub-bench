#!/bin/bash
# Set ROOT (folder holding Denum/, LogShrink/, venv/, venv311/, bin/7z) and FLUIDLOG (path to the fluidlog binary) first.
# Same Mac. Sizes in bytes, times in s, RSS in MB. Round trips byte-compared.
D=$ROOT/Denum; FL=$FLUIDLOG; V=$ROOT/venv/bin/python
tl(){ /usr/bin/time -l "$@" 2>&1 >/dev/null | awk '/real/{t=$1}/maximum resident/{r=int($1/1048576)} END{print t, r}'; }
for n in Apache Linux Proxifier Mac HealthApp HPC Hadoop Android BGL; do f=$D/Logs/$n/$n.log; s=$(stat -L -f %z $f)
  read fc fr <<< "$(tl $FL c $f o.flg)"; fz=$(stat -f %z o.flg); read fd fdr <<< "$(tl $FL d o.flg o.out)"; cmp -s o.out $f && fok=exact || fok=BAD; rm -f o.out
  read mc mr <<< "$(FL_MAX=1 tl $FL c $f o.flg)"; mz=$(stat -f %z o.flg); rm -f o.flg
  read zc zr <<< "$(tl zstd -q -19 --long=27 -T12 -f $f -o o.zs)"; zz=$(stat -f %z o.zs); read zd zdr <<< "$(tl zstd -q -d --long=27 -f o.zs -o o.out)"; cmp -s o.out $f && zok=exact || zok=BAD; rm -f o.zs o.out
  cd $D; mkdir -p output/$n; read dc dr <<< "$(tl ./denum_compress $n 100000 1)"; dz=$(find output/$n -maxdepth 1 -name 'compressed*.xz' -exec stat -f %z {} + | awk '{s+=$1} END{print s+0}')
  rt="n/a"; cd Denum_python_package; if grep -q "'$n'" decompress.py; then $V compress.py $n >/dev/null 2>&1; read pd pdr <<< "$(tl $V decompress.py $n)"; g=$(ls $D/decompress_output/$n/*/Decompressed$n.log 2>/dev/null | head -1)
     if [ -n "$g" ]; then cmp -s $g $f && rt=exact || rt="LOSSY:$(diff $f $g | grep -c '^<')lines"; else rt="no-output"; fi; fi; cd $ROOT
  rm -rf $D/output/$n $D/decompress_output/$n
  echo "$n raw $s | fluidlog $fz c=$fc s ${fr}MB d=$fd s ${fdr}MB $fok | fluidlog-max $mz c=$mc s | zstd19 $zz c=$zc s ${zr}MB d=$zd s ${zdr}MB $zok | Denum $dz c=$dc s ${dr}MB roundtrip=$rt" | tee -a table.txt
done

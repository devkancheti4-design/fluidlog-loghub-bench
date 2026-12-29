# fluidlog vs DeLog vs Denum vs LogShrink vs zstd on Loghub

Same machine for every tool: Apple Silicon Mac, 12 threads, 29 December 2026. All sizes are in bytes, and smaller is better. Round trips are checked with `cmp` against the original file.

[fluidlog](https://github.com/devkancheti4-design/fluidcompressor) (AGPL) is a log compressor with byte-exact restore and random access by line.

## Results

| Dataset | Raw | fluidlog | DeLog | Denum | LogShrink¹ | zstd -19 --long | Smallest |
|---|---:|---:|---:|---:|---:|---:|---|
| Android | 192,270,829 | **3,713,029 (51.8x)** | 6,490,388 (29.6x)⁴ | 5,956,764 (32.3x) | 8,485,015 (22.7x) | 7,884,350 (24.4x) | **fluidlog** |
| BGL | 743,185,031 | 16,242,699 (45.8x) | **13,983,764 (53.1x)**⁴ | 18,095,268 (41.1x) | 17,284,839 (43.0x) | 33,495,805 (22.2x) | **DeLog** |
| Mac | 16,879,552 | **286,333 (59.0x)** | 362,808 (46.5x)⁴ | 426,928 (39.5x) | 467,830 (36.1x) | 629,289 (26.8x) | **fluidlog** |
| HealthApp | 23,529,930 | 532,655 (44.2x) | **441,956 (53.2x)**⁴ | 534,004 (44.1x) | 673,210 (35.0x) | 1,434,208 (16.4x) | **DeLog** |
| Proxifier | 2,541,814 | 89,073 (28.5x) | **81,892 (31.0x)**⁴ | 95,204 (26.7x) | 109,490 (23.2x) | 120,984 (21.0x) | **DeLog** |
| HPC | 33,553,503 | 752,853 (44.6x) | **751,356 (44.7x)**⁴ | 756,064 (44.4x) | 887,261 (37.8x) | 1,971,337 (17.0x) | **DeLog** |
| Hadoop | 48,595,595 | **492,009 (98.8x)** | 611,684 (79.4x)⁴ | 597,992 (81.3x) | 872,257 (55.7x) | 1,114,462 (43.6x) | **fluidlog** |
| Linux | 2,349,686 | **74,257 (31.6x)** | 77,400 (30.4x)⁴ | 77,784 (30.2x) | 93,975 (25.0x) | 119,960 (19.6x) | **fluidlog** |
| Apache | 5,135,876 | 90,369 (56.8x) | **85,876 (59.8x)**⁴ | 88,420 (58.1x)² | 119,608 (42.9x) | 177,661 (28.9x) | **DeLog** |
| HDFS³ | 536,870,860 | 20,204,349 (26.6x) | **19,070,428 (28.2x)**⁴ | 21,889,196 (24.5x) | 20,347,664 (26.4x) | 33,842,378 (15.9x) | **DeLog** |

¹ LogShrink's size is its `.7z` archive plus the template files it needs to decompress. Without the templates it would be 0.01–1.3% smaller.
² Denum's own decompressor does not restore Apache exactly. Its output is 4,908,591 bytes against an original of 5,135,876, with 53,931 lines that differ (for example `06:07:04` becomes `60704`). Its README says decompression is designed for Apache only. On the other datasets it gave no output, so its restores could not be checked.
³ HDFS is the first 512 MiB of `HDFS_v1`, cut at a line end, to fit the test machine's disk. It is not the full 1.47 GB file the papers use.
⁴ DeLog ([gaiusyu/Delog](https://github.com/gaiusyu/Delog), commit cc23df0): restores checked byte-exact on 8 datasets; BGL and HDFS restores were not checked for lack of disk space.

**Score:** fluidlog is smallest on 4 datasets (Android, Mac, Hadoop, Linux) and DeLog on 6. On Android fluidlog is 43% smaller than DeLog and 38% smaller than Denum. fluidlog is 26–63% smaller than zstd -19 on all 10.

## Exact restore and random access

| | fluidlog | DeLog | Denum | LogShrink | zstd |
|---|---|---|---|---|---|
| Restore checked byte-exact | **10 / 10** | 8 / 8 checked (BGL, HDFS not checked) | 0 / 10 (Apache lossy, no output on the rest) | 0 / 10 (its decompressor fails: `relations.pdiff` is missing from its archive) | 10 / 10 |
| Read lines without a full restore | **yes, 100 / 100 random reads exact** | no | no | no | no |

Each fluidlog archive ends with a small index (16 bytes per chunk); `fluidlog x archive.flg <first line> <count> -` prints a line range.

## Speed and memory (fluidlog, same machine)

| Dataset | Compress | Peak RAM | Decompress | Peak RAM |
|---|---:|---:|---:|---:|
| Apache (5 MB) | 1.1 s | 127 MB | 0.02 s | 13 MB |
| Mac (17 MB) | 2.3 s | 213 MB | 0.06 s | 47 MB |
| Hadoop (49 MB) | 3.1 s | 360 MB | 0.12 s | 111 MB |
| Android (192 MB) | 41 s | 2.6 GB | 0.8 s | 583 MB |
| BGL (743 MB) | 76 s | 2.2 GB | 4.3 s | 483 MB |
| HDFS slice (537 MB) | 267 s | 2.9 GB | 1.6 s | 1.1 GB |

Every row is in `results/fluidlog_d232f29.txt`. Compression is slow next to zstd; decompression is fast. Files over 256 MB are compressed twice (two chunk sizes) and the smaller archive kept, which doubles their time.

## Against the numbers in the papers

Compression ratios reported by LogFold, DeLog and LogPrism (2025–2026), against fluidlog's ratio here. LogFold and LogPrism have no public code, so their numbers could not be re-run; the papers used their own machines, and HDFS here is a 512 MiB slice.

| Dataset | fluidlog | LogFold | DeLog (paper) | LogPrism | Best? |
|---|---:|---:|---:|---:|---|
| Android | **51.8** | 32.7 | 30.4 | 32.8 | **fluidlog, +58%** |
| Hadoop | **98.8** | 91.0 | 79.6 | 79.7 | **fluidlog, +9%** |
| Mac | **59.0** | 49.4 | 43.7 | 45.0 | **fluidlog, +19%** |
| Linux | 31.6 | 31.5 | 30.6 | **38.3** | no |
| HPC | 44.6 | **47.0** | 46.8 | 45.4 | no |
| Apache | 56.8 | 57.8 | 59.6 | **64.3** | no |
| Proxifier | 28.5 | 29.1 | **30.8** | 29.8 | no |
| HealthApp | 44.2 | **56.6** | 55.9 | 50.5 | no |
| BGL | 45.8 | **51.0** | 45.7 | 47.1 | no |
| HDFS | 26.6 | 25.2 | **29.0** | 26.5 | no |

## How the competitors were run

- **Denum** ([gaiusyu/Denum](https://github.com/gaiusyu/Denum)): `./denum_compress <name> 100000 1`. It was compiled with `-D_LIBCPP_ENABLE_CXX17_REMOVED_RANDOM_SHUFFLE -include map` for clang, with no source changes. The decompressor is their Python package, with the hard-coded `/home/cyy-test/...` log path pointed at the local copy.
- **LogShrink** ([IntelligentDDS/LogShrink](https://github.com/IntelligentDDS/LogShrink)): the command from its own `exp_shell_scripts/run_logshrink.py`: `run.py -TN 8 -E E -K lzma -wh 50 -th 10 -NC 16 -C -P -V -S -L <header length>`. It runs under Python 3.11 with pandas 1.5.3, because Python 3.14's built-in `compression` module hides its folder of the same name. 7-Zip is 7zz.
- **zstd** 1.5: `zstd -19 --long=27 -T12`.
- **DeLog** ([gaiusyu/Delog](https://github.com/gaiusyu/Delog), cc23df0): `./Delog_compress <name> text 100000 4 0 lzma normal`; size is its whole output folder. Its code writes temp files to `/dev/shm`, which macOS lacks, so copies of its two sources point that at a local folder; nothing else changed. Restore: its own `./decompress`, checked by SHA-256.
- **Data:** Loghub, Zenodo record 8196385. Multi-file datasets are joined in sorted file order.

The scripts are in `scripts/`. Set `ROOT` and `FLUIDLOG` before running them.

## Reproduce

```bash
export ROOT=$HOME/loghub-bench
scripts/setup.sh      # clones and builds Denum (a3a6975), LogShrink (59ce494), DeLog (cc23df0), fluidlog (1013ef0); makes both Python envs
scripts/data.sh       # downloads the 10 datasets from Zenodo 8196385 and checks them against SHA256SUMS
export FLUIDLOG=$ROOT/fluidcompressor/fluidlog
scripts/accbench.sh   # fluidlog: size, exact restore, 10 random line reads per dataset
scripts/bench.sh      # fluidlog, zstd -19, Denum (+ Denum's own round trip where it has one)
scripts/lsbench.sh    # LogShrink
scripts/delogbench.sh # DeLog, with its own restore check
```

- **Inputs:** `SHA256SUMS` pins every input file. BGL and Apache were checked against the Zenodo originals.
- **Determinism:** fluidlog output is byte-identical across runs (checked twice each on Mac and BGL). Sizes do not depend on thread count or machine. Times do.
- **Build used in each file:** `results/fluidlog_d232f29.txt` was made with commit d232f29 (code identical in 1013ef0), the build in the table above. `results/delog.txt` holds DeLog's sizes. `results/fluidlog_random_access.txt` is the earlier 09842cd build. `results/denum_zstd_fluidlog_old.txt` was made with the build just before random access, which has no 48-byte index and does not pick chunk sizes. Its Denum and zstd numbers are the ones used here.
- **Not reproducible to the byte:** wall-clock times, and LogShrink, whose sampling step may not be seeded.

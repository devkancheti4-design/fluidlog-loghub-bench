# fluidlog vs Denum vs LogShrink vs zstd on Loghub

Same machine for every tool: Apple Silicon Mac, 12 threads, 29 December 2026. All sizes are in bytes, and smaller is better. Round trips are checked with `cmp` against the original file.

[fluidlog](https://github.com/devkancheti4-design/fluidcompressor) (AGPL) is a log compressor with byte-exact restore and random access by line.

## Results

| Dataset | Raw | **fluidlog** | Denum | LogShrink¹ | zstd -19 --long | Smallest |
|---|---:|---:|---:|---:|---:|---|
| Android | 192,270,829 | **5,322,834** (36.1x) | 5,956,764 (32.3x) | 8,485,015 (22.7x) | 7,884,350 (24.4x) | **fluidlog** |
| BGL | 743,185,031 | **16,985,800** (43.8x) | 18,095,268 (41.1x) | 17,284,839 (43.0x) | 33,495,805 (22.2x) | **fluidlog** |
| Mac | 16,879,552 | **391,982** (43.1x) | 426,928 (39.5x) | 467,830 (36.1x) | 629,289 (26.8x) | **fluidlog** |
| HealthApp | 23,529,930 | **532,655** (44.2x) | 534,004 (44.1x) | 673,210 (35.0x) | 1,434,208 (16.4x) | **fluidlog** |
| Proxifier | 2,541,814 | **94,184** (27.0x) | 95,204 (26.7x) | 109,490 (23.2x) | 120,984 (21.0x) | **fluidlog** |
| HPC | 33,553,503 | 765,413 (43.8x) | **756,064** (44.4x) | 887,261 (37.8x) | 1,971,337 (17.0x) | Denum |
| Hadoop | 48,595,595 | 646,887 (75.1x) | **597,992** (81.3x) | 872,257 (55.7x) | 1,114,462 (43.6x) | Denum |
| Linux | 2,349,686 | 85,583 (27.5x) | **77,784** (30.2x) | 93,975 (25.0x) | 119,960 (19.6x) | Denum |
| Apache | 5,135,876 | 103,269 (49.7x) | **88,420** (58.1x)² | 119,608 (42.9x) | 177,661 (28.9x) | Denum² |
| HDFS³ | 536,870,860 | 25,248,665 (21.3x) | 21,889,196 (24.5x) | **20,347,664** (26.4x) | 33,842,378 (15.9x) | LogShrink |

¹ LogShrink's size is its `.7z` archive plus the template files it needs to decompress. Without the templates it would be 0.01–1.3% smaller.
² Denum's own decompressor does not restore Apache exactly. Its output is 4,908,591 bytes against an original of 5,135,876, with 53,931 lines that differ (for example `06:07:04` becomes `60704`). Its README says decompression is designed for Apache only. On the other datasets it gave no output, so its restores could not be checked.
³ HDFS is the first 512 MiB of `HDFS_v1`, cut at a line end, to fit the test machine's disk. It is not the full 1.47 GB file the papers use.

**Score:** fluidlog is smallest on 5 datasets, Denum on 4 (one with a lossy restore), and LogShrink on 1. fluidlog is 25–63% smaller than zstd -19 on all 10.

## Exact restore and random access

| | fluidlog | Denum | LogShrink | zstd |
|---|---|---|---|---|
| Restore checked byte-exact | **10 / 10** | 0 / 10 (Apache lossy, no output on the rest) | 0 / 10 (its decompressor fails: `relations.pdiff` is missing from its archive) | 10 / 10 |
| Read one line without a full restore | **yes, 100 / 100 random reads exact** | no | no | no |

One random line from fluidlog took 0.02–0.5 s on 9 datasets and 2.1 s on HDFS, which stays as one large chunk to stay small. The index adds 48 bytes per archive.

## Speed and memory (same machine)

| | fluidlog | Denum (C++) | LogShrink | zstd -19 |
|---|---|---|---|---|
| Compress BGL (743 MB) | 20.6 s | 26.7 s | 116 s | 41.3 s |
| Compress HDFS slice (537 MB) | 24.2 s | 22.3 s | — | 43.5 s |
| Peak RAM, BGL | 2.3 GB | 4.0 GB | 3.5 GB | 1.9 GB |
| Decompress BGL | 6.1 s | not measured | not measured | 1.6 s |

These times come from the build before random access. With random access on, compressing files over 64 MB adds a sample pass. `results/` lists what was recorded, including the rows where my scripts failed to capture time.

## Against the numbers in the papers

These are ratios reported in the Denum (ASE 2024) and LogShrink (ICSE 2024) papers, against fluidlog's ratio here. The papers used their own machines, and their dataset copies may differ slightly.

| Dataset | fluidlog | Denum paper | LogShrink paper | Beats both? |
|---|---:|---:|---:|---|
| Android | **36.1** | 32.5 | 21.9 | yes |
| BGL | **43.8** | 41.8 | 42.4 | yes |
| Mac | **43.1** | — | 39.9 | yes |
| HealthApp | **44.2** | — | 39.1 | yes |
| HPC | 43.8 | **45.3** | 35.9 | no |
| Hadoop | 75.1 | **78.5** | 60.1 | no |
| Proxifier | 27.0 | — | **27.03** | no, 0.1% short |
| Linux | 27.5 | — | **29.3** | no |

## How the competitors were run

- **Denum** ([gaiusyu/Denum](https://github.com/gaiusyu/Denum)): `./denum_compress <name> 100000 1`. It was compiled with `-D_LIBCPP_ENABLE_CXX17_REMOVED_RANDOM_SHUFFLE -include map` for clang, with no source changes. The decompressor is their Python package, with the hard-coded `/home/cyy-test/...` log path pointed at the local copy.
- **LogShrink** ([IntelligentDDS/LogShrink](https://github.com/IntelligentDDS/LogShrink)): the command from its own `exp_shell_scripts/run_logshrink.py`: `run.py -TN 8 -E E -K lzma -wh 50 -th 10 -NC 16 -C -P -V -S -L <header length>`. It runs under Python 3.11 with pandas 1.5.3, because Python 3.14's built-in `compression` module hides its folder of the same name. 7-Zip is 7zz.
- **zstd** 1.5: `zstd -19 --long=27 -T12`.
- **Data:** Loghub, Zenodo record 8196385. Multi-file datasets are joined in sorted file order.

The scripts are in `scripts/`. Set `ROOT` and `FLUIDLOG` before running them.

## Reproduce

```bash
export ROOT=$HOME/loghub-bench
scripts/setup.sh      # clones and builds Denum (a3a6975), LogShrink (59ce494), fluidlog (09842cd); makes both Python envs
scripts/data.sh       # downloads the 10 datasets from Zenodo 8196385 and checks them against SHA256SUMS
export FLUIDLOG=$ROOT/fluidcompressor/fluidlog
scripts/accbench.sh   # fluidlog: size, exact restore, 10 random line reads per dataset
scripts/bench.sh      # fluidlog, zstd -19, Denum (+ Denum's own round trip where it has one)
scripts/lsbench.sh    # LogShrink
```

- **Inputs:** `SHA256SUMS` pins every input file. BGL and Apache were checked against the Zenodo originals.
- **Determinism:** fluidlog output is byte-identical across runs (checked twice each on Mac and BGL). Sizes do not depend on thread count or machine. Times do.
- **Build used in each file:** `results/fluidlog_random_access.txt` was made with commit 09842cd, the build in the table above. `results/denum_zstd_fluidlog_old.txt` was made with the build just before random access, which has no 48-byte index and does not pick chunk sizes. Its Denum and zstd numbers are the ones used here.
- **Not reproducible to the byte:** wall-clock times, and LogShrink, whose sampling step may not be seeded.

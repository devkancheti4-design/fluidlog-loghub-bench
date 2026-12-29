#!/bin/bash
# Build the competitors exactly as benchmarked. Needs: clang/g++, pcre2 and 7zz (Homebrew: brew install pcre2 sevenzip zstd libarchive),
# Python 3.14 (Denum package) and Python 3.11 (LogShrink: 3.14's built-in 'compression' module hides LogShrink's folder).
set -e; : "${ROOT:?set ROOT}"; mkdir -p $ROOT && cd $ROOT
git clone -q https://github.com/gaiusyu/Denum.git && git -C Denum checkout -q a3a6975
git clone -q https://github.com/IntelligentDDS/LogShrink.git && git -C LogShrink checkout -q 59ce494
# Denum C++: no source changes, two flags for clang/libc++
(cd Denum && c++ -O3 -std=c++17 -D_LIBCPP_ENABLE_CXX17_REMOVED_RANDOM_SHUFFLE -include map -I/opt/homebrew/include -o denum_compress denum_compress.cpp -L/opt/homebrew/lib -lpthread -lpcre2-8)
# Denum Python decompressor: point its hard-coded log path at this checkout
sed -i.bak "s#/home/cyy-test/C++project/#$ROOT/Denum/#g" Denum/Denum_python_package/Denum_simplel.py
python3 -m venv venv && ./venv/bin/pip install -q pyppmd regex pandas
# LogShrink: its parser, its Python deps (incl. the ones commented out in requirements.txt) and the pandas it was written for
(cd LogShrink/python_compression/parser && make -s)
python3.11 -m venv venv311 && ./venv311/bin/pip install -q textdistance tqdm projects regex scikit-learn python-Levenshtein hdbscan scipy "pandas==1.5.3" "numpy<2"
mkdir -p bin && ln -sf "$(command -v 7zz)" bin/7z
# DeLog: its Linux code writes temp files to /dev/shm, which macOS lacks; copies point it at a local folder (no other changes)
git clone -q https://github.com/gaiusyu/Delog.git && git -C Delog checkout -q cc23df0 && mkdir -p shm
LA=$(brew --prefix libarchive)
(cd Delog && sed "s#/dev/shm#$ROOT/shm#g" compressor.cpp > compressor_mac.cpp && sed "s#/dev/shm#$ROOT/shm#g" decompressor.cpp > decompressor_mac.cpp \
  && c++ -std=c++17 -O3 -o Delog_compress compressor_mac.cpp -I/opt/homebrew/include -I$LA/include -L/opt/homebrew/lib -L$LA/lib -lpcre2-8 -pthread -larchive \
  && c++ -std=c++17 -O2 -o decompress decompressor_mac.cpp -I$LA/include -L$LA/lib -pthread -larchive)
# fluidlog at the benchmarked commit
git clone -q https://github.com/devkancheti4-design/fluidcompressor.git && git -C fluidcompressor checkout -q 1013ef0 && (cd fluidcompressor && ./build_fast.sh)
echo "export ROOT=$ROOT FLUIDLOG=$ROOT/fluidcompressor/fluidlog"

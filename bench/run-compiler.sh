#!/bin/bash
# run-compiler.sh COMPILER RATTLE [STAGE0_BINARY]: builds tally with a bootstrapped Rattle compiler, as a
# dev build and at -O3, and with Rust four ways. Checks that all agree with wc, then times them on real-looking
# text and on text whose branches are all predictable, and measures peak memory and size.
# COMPILER and RATTLE are as in ../compiler/build.sh. STAGE0_BINARY adds the stage 0 build to the tables.

set -euo pipefail
compiler=$(realpath "$1") rattle=$(realpath "$2") stage0=${3:+$(realpath "$3")}
cd "$(dirname "$(realpath "$0")")"
mkdir -p bin

../compiler/build.sh "$compiler" "$rattle" bin/rattle-dev
../compiler/build.sh "$compiler" "$rattle" bin/rattle-O3 -O3
(
  cd ../rust
  cargo build --quiet
  cargo build --quiet --release
  # Rattle compiles for x86-64-v3 by default, so Rust gets the same, and then also LTO.
  export RUSTFLAGS="-C target-cpu=x86-64-v3"
  cargo build --quiet --release --target-dir target/v3
  cargo build --quiet --release --target-dir target/v3-lto --config 'profile.release.lto="fat"' \
    --config profile.release.codegen-units=1 --config 'profile.release.panic="abort"'
)
cp ../rust/target/debug/tally bin/rust-debug
cp ../rust/target/release/tally bin/rust-release
cp ../rust/target/v3/release/tally bin/rust-v3
cp ../rust/target/v3-lto/release/tally bin/rust-v3-lto

[ -e input.txt ] || python3 -I make-input.py
[ -e predictable.txt ] || python3 -I -c '
line = b"a" * 77 + b"\n"
size = 256 * 1024 * 1024
open("predictable.txt", "wb").write((line * (size // len(line) + 1))[:size])'

programs=(rattle-O3=bin/rattle-O3 rattle-dev=bin/rattle-dev ${stage0:+rattle-stage0=$stage0}
  rust-release=bin/rust-release rust-v3=bin/rust-v3 rust-v3-lto=bin/rust-v3-lto rust-debug=bin/rust-debug)
for text in input.txt predictable.txt; do
  expected=$(LC_ALL=C wc < "$text" | xargs)
  for pair in "${programs[@]}"; do
    [ "$("${pair#*=}" < "$text")" = "$expected" ] || { echo "${pair%%=*} disagrees with wc on $text" >&2; exit 1; }
  done
done

python3 -I bench.py input.txt 7 "${programs[@]}" gnu-wc=wc | tee results-text.tsv
python3 -I bench.py predictable.txt 7 "${programs[@]}" gnu-wc=wc | tee results-predictable.tsv
python3 -I rss.py input.txt "${programs[@]}" gnu-wc=wc | tee results-memory.tsv
for pair in "${programs[@]}"; do
  cp "${pair#*=}" bin/stripped && strip bin/stripped
  printf '%s\t%s\t%s\n' "${pair%%=*}" "$(stat -c %s "${pair#*=}")" "$(stat -c %s bin/stripped)"
done | { printf 'program\tbytes\tstripped\n'; cat; } | tee results-size.tsv
rm -f bin/stripped

#!/bin/bash
# run.sh RATTLE_BINARY: builds the Rust version, checks that all three agree with wc, and times them.

set -euo pipefail
rattle=$(realpath "$1")
cd "$(dirname "$0")"
(cd ../rust && cargo build --quiet && cargo build --quiet --release)
[ -e input.txt ] || python3 -I make-input.py

expected=$(LC_ALL=C wc < input.txt | xargs)
for program in "$rattle" ../rust/target/release/tally ../rust/target/debug/tally; do
  [ "$("$program" < input.txt)" = "$expected" ] || { echo "$program disagrees with wc" >&2; exit 1; }
done

python3 -I bench.py input.txt 7 rattle-stage0="$rattle" rust-release=../rust/target/release/tally \
  rust-debug=../rust/target/debug/tally gnu-wc=wc | tee results-stage0-speed.tsv
python3 -I rss.py input.txt rattle-stage0="$rattle" rust-release=../rust/target/release/tally \
  rust-debug=../rust/target/debug/tally gnu-wc=wc | tee results-stage0-memory.tsv

#!/bin/bash
# check.sh ANTT: checks the spec and the chunk lemmas with AnTT alone, and runs the spec on a sample.
# antt-project.json expects a clone of https://github.com/anthropics/rattle beside this repository.

set -euo pipefail
antt=$(realpath "$1")
cd "$(dirname "$0")"
export TERM=dumb
"$antt" check --no-cache src/Chunks.antt
"$antt" check --no-cache src/Sample.antt
for name in sample_lines sample_words sample_inside; do
  echo "$name = $("$antt" nf src/Sample.antt $name)"
done

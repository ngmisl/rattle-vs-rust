#!/bin/bash
# build.sh COMPILER RATTLE OUTPUT [OPTION]...: compiles ../rattle/src/main.rt with a built Rattle compiler,
# against Rattle's real standard library, with no proofs. Pass -O3 for a release build.
#
# COMPILER is a bootstrapped `rattle`, such as one from https://github.com/ngmisl/rattle-toolchain/releases.
# RATTLE is a clone of https://github.com/anthropics/rattle at the commit it was built from.

set -euo pipefail
compiler=$(realpath "$1") library=$(realpath "$2")/rattle/library output=$3
shift 3
tally=$(realpath "$(dirname "$(realpath "$0")")/../rattle/src/main.rt")

# Every crate depends on core, and on what its BUILD.bazel lists, as in Rattle's bootstrap/steps.sh.
"$compiler" build --unproved "$@" \
  --library-crates core,os,access,heap,global,alloc,std \
  --crate-name tally --output "$output" \
  core="$library/core/src/lib.rt" \
  os="$library/os/src/lib.rt,core" \
  access="$library/access/src/lib.rt,core,os" \
  heap="$library/heap/src/lib.rt,core,access,os" \
  global="$library/global/src/lib.rt,core" \
  alloc="$library/alloc/src/lib.rt,core,global" \
  std="$library/std/src/lib.rt,core,access,alloc,global,heap,os" \
  tally="$tally,core,std"

#!/bin/bash
# build.sh RATTLE OUTPUT: compiles ../rattle/src/main.rt to an x86-64 Linux executable with Rattle's
# stage 0, which needs only AnTT. RATTLE is a clone of https://github.com/anthropics/rattle.
#
# No proof is checked, so the result has no guarantee of any kind. It took 24 minutes on 2 cores,
# after 15 minutes to build AnTT. Run the result in a sandbox.

set -euo pipefail
rattle=$(realpath "$1") output=$(realpath -m "$2")
here=$(dirname "$(realpath "$0")")
build=${BUILD:-$here/build}
mkdir -p "$build"

# The repository pins a nightly toolchain and links musl. The stable toolchain and glibc also build antt.
if [ ! -x "$build/cargo/release/antt" ]; then
  (cd "$rattle/antt" && RUSTUP_TOOLCHAIN=${RUSTUP_TOOLCHAIN:-stable} CARGO_TARGET_DIR=$build/cargo \
    cargo build --release --package antt --config profile.release.lto=false --config profile.release.codegen-units=16)
fi

cat > "$build/crates" <<END
core $rattle/rattle/library/core/src/lib.rt
std $here/standin-std/lib.rt
tally $here/../rattle/src/main.rt std
END

export REAL_ANTT=$build/cargo/release/antt ANTT=$here/antt-shim ANTT_CACHE_DIR=$build/antt-cache
export JOBS=${JOBS:-2} JOB_MEMORY=${JOB_MEMORY:-3} WORK=${WORK:-$build/work} TERM=dumb
mkdir -p "$ANTT_CACHE_DIR"
"$rattle/rattle/reference/stage0/stage0.sh" --unproved "$build/crates" "$output"

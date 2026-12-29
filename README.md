# tally: one small program in Rattle and in Rust

[![Awesome Blood](https://img.shields.io/badge/Awesome-Blood-7a1f2b)](https://ngmisl.github.io/awesome-blood/)

`tally` counts the lines, words and bytes of its input, like `wc`. This repository has it twice, in
[Rust](rust/src/main.rs) and in [Rattle](rattle/src/main.rt), with the same algorithm line for line, and compares
the two on speed, tokens, security and memory safety. A third column covers [Blood](https://blood-lang.org),
on its published claims only.

[Rattle](https://github.com/anthropics/rattle) is Anthropic's research preview of a Rust-like language whose
compiler proves programs against contracts, down to the bytes of the x86-64 Linux executable. Everything here
is against commit `3237c1496` (2026-12-17). It was first measured with Rattle's stage 0 on 2026-12-19, and
again with the bootstrapped compiler on 2026-12-21.

## Read this first

Rattle ships no compiler binaries, and bootstrapping one takes hours and 32 GiB of memory. So this
comparison first used stage 0, the route that the compiler itself is bootstrapped by, which needs only
AnTT and does not optimize. Since then, [rattle-toolchain](https://github.com/ngmisl/rattle-toolchain) has
bootstrapped the real compiler, and the numbers below come from its release `rattle-3237c1496bb7`. Still:

- **Every Rattle binary here is unproved.** The compiler's `build --unproved` checks no proof, so no theorem
  covers these executables. They have neither Rust's run-time checks nor a proof in their place.
- **The contracts in `main.rt` were never checked against the code.** That needs a proved build.
- **The Blood compiler is not released**, so there is no Blood version.

What a machine did check is listed [below](#what-was-checked).

## Summary

| | Rust 1.97, best build | Rattle, `-O3`, unproved | Blood |
|---|---|---|---|
| 256 MB of text | 0.55 s | 0.35 s | Not measurable |
| 256 MB of predictable text | 0.25 s | 0.35 s | Not measurable |
| Peak memory | 2.0 MB | 0.12 MB | Not measurable |
| Executable | 375 KB, links glibc | 64 KB, static, no libc | Not measurable |
| Build from scratch | 0.3 s, with `std` prebuilt | 1 s, compiling `std` too | Not measurable |
| Tokens | 627 | 770 with contracts, 1,464 with spec and invariants | Unknown, no language reference |
| Memory safety | Type system, plus run-time checks | Proved, if you build with proofs. None without. | Claimed, unverified |
| Maturity | Production | Research preview, not audited | Compiler unreleased |

## The program

It reads standard input in 64 KiB chunks. `scan` walks a chunk once and returns the lines and words that
it adds, and whether it ends inside a word, which the next chunk needs. A word is a run of bytes that are
not ASCII white space. Totals saturate instead of wrapping. It prints `lines words bytes`.

On text it agrees with GNU `wc`. On binary data its word count is higher, because GNU `wc` does not count
bytes that are not printable as part of a word.

The Rattle version differs from the Rust one in three ways:

- **Contracts.** `scan` promises that its three results equal three functions in
  [`specs/Lib.antt`](rattle/specs/Lib.antt), which define the counts on a list of bytes.
- **No checked operators.** In plain Rattle `+`, `[i]`, `as` and slicing are not checked at run time. Each
  is a proof obligation instead. So the code uses `split_at`, whose contract gives the bound, and the loop
  invariants in [`proofs/Invariants.antt`](rattle/proofs/Invariants.antt) say why no count overflows.
- **Raw IO.** It calls `std::io::read` and `write` on descriptors 0 and 1, as Rattle's `cat` example does.

## Speed

`bench/run-compiler.sh` builds `tally` with the bootstrapped compiler and with Rust, checks that every
binary prints what `wc` prints, and times 7 runs of each on two inputs of 256 MB. One is made-up text with
words of random length. The other is lines of 77 `a`s, where every branch is predictable. The table keeps
the best run. The machine is a virtual one with 2 cores of a 2.3 GHz Xeon.

| Program | Text | Predictable text |
|---|---|---|
| Rattle, `-O3` | 0.349 s, 768 MB/s | 0.346 s, 777 MB/s |
| Rattle, dev build | 0.685 s, 392 MB/s | 0.316 s, 849 MB/s |
| Rattle, stage 0 | 7.359 s, 36 MB/s | 7.030 s, 38 MB/s |
| Rust, release | 0.549 s, 489 MB/s | 0.256 s, 1,047 MB/s |
| Rust, release for x86-64-v3 | 0.545 s, 493 MB/s | 0.256 s, 1,048 MB/s |
| Rust, x86-64-v3, fat LTO, one codegen unit | 0.546 s, 491 MB/s | 0.252 s, 1,066 MB/s |
| Rust, debug | 1.356 s, 198 MB/s | 1.156 s, 232 MB/s |
| GNU `wc` 9.4, C locale | 3.130 s, 86 MB/s | 2.977 s, 90 MB/s |

On text, Rattle's `-O3` build is 1.56 times as fast as Rust's best. On predictable text, Rust's best is
1.37 times as fast as Rattle's.

The machine code shows why. Neither compiler vectorizes the loop. Rattle's loop over a chunk is 23
instructions with one branch, its own, and settles spaces, line feeds and word starts with conditional
moves, with an unrolled copy for full chunks. LLVM's loop has up to 13 branches per byte. In text, whether
the next byte starts a word is hard to guess, and the mispredictions cost LLVM more than its shorter path
saves. When every branch is predictable, LLVM wins. Rattle's speed hardly moves with the input.

Rattle compiles for x86-64-v3, with AVX2, by default. Two of the Rust builds target the same level, and it
made no difference. A proved build would compile through Rattle's `verdict` step rather than
`build --unproved`, and its speed was not measured.

The stage 0 build is 21 times slower than `-O3`, because its backend is built to be proved and to
bootstrap, not to optimize. This is one small program on one machine. Rattle's README also reports a
verified zlib that decompresses about 1.5 times as fast as libdeflate, as a preliminary figure, which was
not reproduced here.

### Memory, size and build time

| Program | Peak memory | Executable | Stripped |
|---|---|---|---|
| Rattle, `-O3` | 124 KB | 64 KB | 55 KB |
| Rattle, stage 0 | 308 KB | 127 KB | 37 KB |
| Rust, release | 2,128 KB | 448 KB | 344 KB |
| Rust, x86-64-v3 with LTO | 2,008 KB | 375 KB | 304 KB |

Rattle's executables are static and use no libc. Rust's link glibc, which accounts for most of their
memory: GNU `wc`, a C program, peaks at 1.7 MB.

The compiler builds `tally` and Rattle's whole standard library from source in about 1 s, as a dev build
or at `-O3`, in three runs each. Cargo builds the Rust version from a clean target in 0.3 s, with Rust's
standard library already compiled. Stage 0 took 23 min 41 s, most of it compiling `core` with an
interpreter. Rattle's stated goal of under 100 ms from an edit to a binary, with `--incremental`, was not
measured.

## Tokens

Counted with the `o200k_base` tokenizer, as a stand-in for whichever model reads or writes the code.
License headers are left out.

| Part | Tokens | Lines |
|---|---|---|
| Rust: `main.rs` | 627 | 79 |
| Rattle: `main.rt`, code and contracts | 770 | 105 |
| Rattle: `specs/Lib.antt` | 314 | 26 |
| Rattle: `proofs/Invariants.antt` | 323 | 27 |
| Rattle: `proofs/Lib.antt` | 57 | 5 |
| **Rattle, total** | **1,464** | **163** |
| Lemmas about the spec, in `checked/` | 315 | 22 |

So the same program costs 1.2 times the tokens with contracts, and 2.3 times with its spec and invariants.
That is a floor. The proofs here are the first draft that Rattle's skill for AI agents tells you to write,
and the skill then expects twenty runs or more of the prover to close what the default tactic leaves open.

For what finished proofs cost, here is the same count over Rattle's own verified examples
(`tools/ratio.mjs`):

| Example in `rattle/` | Code | Specs | Proofs | Specs and proofs per code token |
|---|---|---|---|---|
| `tests/first_programs/word_frequency`, safety only | 501 | 0 | 0 | 0 |
| `tests/programs/text` | 779 | 14 | 534 | 0.7 |
| `tests/programs/separate/a` | 380 | 52 | 338 | 1.0 |
| `tests/programs/set/tree` | 564 | 232 | 2,874 | 5.5 |
| `examples/exprc`, a verified compiler | 5,873 | 5,484 | 48,229 | 9.1 |
| `tests/programs/save` | 303 | 461 | 2,563 | 10.0 |
| `tests/programs/head` | 240 | 573 | 2,275 | 11.9 |
| `tests/programs/cat` | 364 | 634 | 4,034 | 12.8 |
| `tests/programs/vec/vec`, a `Vec` with unsafe code | 981 | 945 | 28,179 | 29.7 |

In these examples, memory safety alone is free in the Rust dialect, simple functional contracts on safe
code cost about as much again as the code, claims about IO cost about 10 times the code, and the one with
unsafe code costs about 30 times.

## Memory safety

**Rust.** Safe Rust rules out use after free, double frees and data races by its type system, and out of
bounds indices by run-time checks that panic. Integer overflow panics in debug builds and wraps in release
builds. The guarantee rests on the compiler and on the `unsafe` code in `std` and in dependencies being
right, and none of that is formally proved. Rust's `tally` has no `unsafe` of its own.

**Rattle, with proofs.** A verified build has no undefined behavior for any input and any thread
schedule, and that covers `unsafe` blocks, which are proved like everything else. Nothing is checked at
run time: each operator that could overflow or index out of bounds needs a proof. In the Rust dialect
(`#![dialect(Rust)]`) those operators abort instead, and ordinary Rust code gets a safety proof with no
contracts. A verified program can still abort when it runs out of stack or heap.

**Rattle, without proofs.** There is no guarantee at all, and the threat model says that "even safe code
can corrupt memory". Every Rattle build in this repository is one, from stage 0 and from the compiler
alike. Their `digits[start]` and their additions have neither a run-time check nor a checked proof. So the
Rust binaries are the safer ones here, and the fastest Rattle build is not a safe one.

**Blood.** Its site claims no `unsafe` anywhere, refinement types that prove bounds at compile time, and
a compiler that drops the bounds and overflow checks it can prove redundant. No compiler or reference is
public, so none of it can be checked.

## Security

**Rust** is the only one of the three to deploy today. It has a stable toolchain, an advisory database
and audit tooling for dependencies, sanitizers and Miri. It proves nothing about what a program does. For
that there are separate tools, such as Kani, Verus and Creusot.

**Rattle** is the only one that can prove what a program does: that it never panics, that it ends, which
system calls it makes, or that its output equals a spec. Against that:

- Its README warns that it is not security audited and "should not be used for deployment".
- The trusted base is large and new: AnTT's kernel, the front end that lowers source to MIR, the models
  of x86 and Linux, and the build. The threat model lists known holes, and says that the front end
  silently miscompiles some programs.
- It makes no claim about timing, memory use or side channels.
- A call into C takes the C function's contract as an axiom.
- It targets only x86-64 Linux, with no package manager. It cannot build for WebAssembly.

**Blood** claims typed effects: a function declares the services that it uses, such as the file system
or the network, and using one that it did not declare is a compile error. That would be a useful
capability model for sandboxed tools. It cannot be tested until the compiler ships.

## Blood

The request was to add a Blood version. There is none, because there is nothing to write it in or build
it with:

- The repository at `anomalyco/blood` holds a README, a license and a security policy. Its README says
  that the compiler and standard library source "drops next week".
- The site shows fragments of syntax and no complete program, and has no language reference.
- What is released is five command line tools as binaries: `bgrep`, `bfd`, `bdu`, `bjq` and `bawk`.

The site's own benchmarks put `bgrep` at 1.15 to 3.26 times the speed of ripgrep 16.0.0 on an M5 Max,
with a binary 1.87 times smaller. Those are the vendor's numbers for the vendor's tool, and they were not
run here. Writing `tally` in a language with no published grammar would be guessing, so this column stays
empty until the compiler is out.

## What was checked

By a machine:

- **The spec is well typed.** AnTT accepts `specs/Lib.antt`.
- **The spec says what `wc` says.** AnTT evaluates it on the bytes of a small text to 3 lines and 9 words.
- **Counting in chunks equals counting the whole input.** [`checked/src/Chunks.antt`](checked/src/Chunks.antt)
  proves three lemmas by induction, and AnTT accepts them with no cache. A false variant, in which the
  word count ignores the earlier chunk, is refused with a counterexample.
- **The binaries agree.** The stage 0 binary, the compiler's dev and `-O3` builds, the Rust builds and
  `wc` print the same counts on eight inputs, including empty input, CRLF text, a word that crosses a
  chunk boundary and the 256 MB file. On 1 MB of random bytes the binaries agree with each other, and
  differ from `wc` as said above. `bench/run-compiler.sh` checks both 256 MB inputs against `wc` again.
- **`-O3` ran every pass.** The `-O3` build passes with `--no-fallback`, which fails rather than optimizing
  less, and `--notes` names no function that a pass gave up on.
- **The backend repeats.** A second run of the build script, which keeps the front end's cached steps
  and runs the backend again, gave the same bytes.

Not checked:

- **The contracts against the code.** Nothing here shows that `scan` meets its `ensures`, or that the
  invariants are strong enough. The files follow the pattern of the loop example in Rattle's reference.
- **The backend's proof.** Stage 0 starts by checking it. That check was skipped for lack of memory.
- **The real `std`, for stage 0.** Stage 0 needs 17 GB to resolve its names, so its binary links
  [a 37-line stand-in](stage0/standin-std/lib.rt) for the two functions that `tally` calls. The
  compiler's builds use the real one.
- **The compiler itself.** It comes from a full bootstrap whose last two stages matched byte for byte, as
  its release's provenance file says. No theorem covers it, or what it builds without proofs.
- **The toolchain's pins.** AnTT was built with stable Rust 1.97 and glibc, not the pinned nightly and
  musl, because the pinned toolchain could not be downloaded.

## Reproduce

Clone `anthropics/rattle` beside this repository. Stage 0 runs unproved programs, so use a sandbox.

```sh
stage0/build.sh ../rattle ./tally-rattle        # builds AnTT, then the binary. About 40 minutes on 2 cores.
bench/run.sh ./tally-rattle                     # checks the outputs against wc, then times them
checked/check.sh stage0/build/cargo/release/antt
(cd tools && npm install && node count.mjs rust=../rust/src/main.rs rattle=../rattle/src/main.rt)
```

The largest step of `stage0/build.sh` was seen at 3.5 GB of memory, and the build left 1.5 GB on disk.

With the bootstrapped compiler, which needs no AnTT and took about 4 minutes on 2 cores:

```sh
curl -fLO https://github.com/ngmisl/rattle-toolchain/releases/download/rattle-3237c1496bb7/rattle-3237c1496bb7
sha256sum rattle-3237c1496bb7    # f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0
chmod +x rattle-3237c1496bb7
bench/run-compiler.sh ./rattle-3237c1496bb7 ../rattle [stage0-binary]
```

## Sources

- Rattle: `README.md`, `rattle/README.md`, `rattle/docs/GUIDE.md`, `rattle/docs/REFERENCE.md`,
  `rattle/docs/THREAT_MODEL.md`, `rattle/reference/stage0/README.md`, `rattle/tests/dialect/README.md` and
  `skills/rattle/SKILL.md`, at the commit above.
- Blood: <https://blood-lang.org> and <https://github.com/anomalyco/blood>, read on 2026-12-19.

The stand-in for `std` follows the signatures of `library/std/src/io.rt` in Rattle, which is under the
Apache License 2.0.

Disclosure: the code, proofs and measurements were produced by Claude, a model made by Anthropic, which
also makes Rattle.

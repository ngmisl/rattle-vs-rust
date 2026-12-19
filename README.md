# tally: one small program in Rattle and in Rust

`tally` counts the lines, words and bytes of its input, like `wc`. This repository has it twice, in
[Rust](rust/src/main.rs) and in [Rattle](rattle/src/main.rt), with the same algorithm line for line, and compares
the two on speed, tokens, security and memory safety. A third column covers [Blood](https://blood-lang.org),
on its published claims only.

[Rattle](https://github.com/anthropics/rattle) is Anthropic's research preview of a Rust-like language whose
compiler proves programs against contracts, down to the bytes of the x86-64 Linux executable. Everything here
is against commit `3237c1496` (2026-12-17), measured on 2026-12-19.

## Read this first

Rattle ships no binaries. Bootstrapping its compiler takes four to six hours on 12 cores with 32 GiB of
memory, and this was done on 2 cores with 8 GB. So:

- **The Rattle binary was built by stage 0**, the route that the compiler itself is bootstrapped by. It needs
  only AnTT, Rattle's proof assistant. It checks no proof and its backend does not optimize.
- **The speed figure is of that bootstrap backend**, not of Rattle's optimizing compiler, which was never built.
- **The contracts in `main.rt` were never checked against the code.** That needs the full compiler.
- **The Blood compiler is not released**, so there is no Blood version.

What a machine did check is listed [below](#what-was-checked).

## Summary

| | Rust 1.97 | Rattle, as built here | Blood |
|---|---|---|---|
| Time for 256 MB | 0.74 s release, 1.84 s debug | 9.95 s, unoptimized bootstrap backend | Not measurable |
| Peak memory | 2.1 MB | 0.3 MB | Not measurable |
| Executable | 448 KB, links glibc | 127 KB, static, no libc | Not measurable |
| Cold build | 0.25 s | 24 min by stage 0, which is no guide to the real compiler | Not measurable |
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

`bench/run.sh` times 7 runs of each on 256 MB of made-up text, and keeps the best. All four print the same
counts. The machine is a virtual one, with 2 cores of a 2.1 GHz Xeon.

| Program | Best | Median | Throughput |
|---|---|---|---|
| Rust, release | 0.744 s | 0.762 s | 361 MB/s |
| Rust, debug | 1.843 s | 2.085 s | 146 MB/s |
| GNU `wc` 9.4, C locale | 4.367 s | 4.483 s | 61 MB/s |
| Rattle, stage 0 | 9.947 s | 10.541 s | 27 MB/s |

The stage 0 binary is 13 times slower than Rust's release build and 5 times slower than its debug build.
That measures a backend that is built to be proved and to bootstrap, and it says nothing about the
optimizing one. Rattle's README states the goal of an O3 backend that is competitive with LLVM's, and
reports a verified zlib that decompresses about 1.5 times as fast as libdeflate, as a preliminary figure.
Neither was reproduced here.

On build speed, Rattle's stated goals are debug builds 10 times faster than Rust's and under 100 ms from an
edit to a binary. Those were not measured either. Stage 0 took 23 min 41 s, most of it compiling `core`
with an interpreter, after 14 min 55 s to build AnTT.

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
can corrupt memory". That is the build in this repository. Its `digits[start]` and its additions have
neither a run-time check nor a checked proof. So of the two binaries here, the Rust one is the safer.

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
- **The binaries agree.** The Rattle binary, both Rust binaries and `wc` print the same counts on eight
  inputs, including empty input, CRLF text, a word that crosses a chunk boundary and the 256 MB file.
  On 1 MB of random bytes the three binaries agree with each other, and differ from `wc` as said above.
- **The backend repeats.** A second run of the build script, which keeps the front end's cached steps
  and runs the backend again, gave the same bytes.

Not checked:

- **The contracts against the code.** Nothing here shows that `scan` meets its `ensures`, or that the
  invariants are strong enough. The files follow the pattern of the loop example in Rattle's reference.
- **The backend's proof.** Stage 0 starts by checking it. That check was skipped for lack of memory.
- **The real `std`.** Stage 0 needs 17 GB to resolve its names, so the binary links
  [a 37-line stand-in](stage0/standin-std/lib.rt) for the two functions that `tally` calls.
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

## Sources

- Rattle: `README.md`, `rattle/README.md`, `rattle/docs/GUIDE.md`, `rattle/docs/REFERENCE.md`,
  `rattle/docs/THREAT_MODEL.md`, `rattle/reference/stage0/README.md`, `rattle/tests/dialect/README.md` and
  `skills/rattle/SKILL.md`, at the commit above.
- Blood: <https://blood-lang.org> and <https://github.com/anomalyco/blood>, read on 2026-12-19.

The stand-in for `std` follows the signatures of `library/std/src/io.rt` in Rattle, which is under the
Apache License 2.0.

Disclosure: the code, proofs and measurements were produced by Claude, a model made by Anthropic, which
also makes Rattle.

# sbcl+

A fork of [SBCL](https://www.sbcl.org/) that supports only **modern mode**.

The build produced by this repository will be named `sbcl+`.

Developed with [DeepSeek](https://www.deepseek.com/).

Status: under development. Gate 1 (native modern construction and stage-2
self-hosting) and Gate 2 (release hardening on x86-64 Linux) are complete;
build and run procedures are still evolving.

## Modern semantics

This implementation follows these definitions:

- Standard symbol names are lowercase:
  `(symbol-name 'car)` => `"car"`, `(symbol-name 'nil)` => `"nil"`.
- The default `(readtable-case *readtable*)` is `:preserve`.
- `FIND-SYMBOL` and `INTERN` remain strictly case-sensitive:
  `(find-symbol "CAR" "CL")` => `NIL, NIL`;
  `(find-symbol "car" "CL")` => `CAR, :EXTERNAL`.
  `(eq (read-from-string "foo") (read-from-string "Foo"))` => `NIL`.
- The image has the `:modern` feature; `*print-case*` defaults to `:downcase`.
  With the default `:preserve` readtable case the printer outputs the stored
  lowercase symbol names (per CLHS, `:print-case` does not apply when the
  readtable case is `:preserve`).
- Package names are also lowercase. Legacy ANSI uppercase designators still
  resolve through compatibility fallbacks (`FIND-PACKAGE` and `DEFPACKAGE`
  normalization). Converted modern images may additionally retain uppercase
  aliases; native modern images contain only lowercase package names and
  nicknames.

## Native modern build (Gate 1)

Gate 1 produces a native modern SBCL whose target symbols and packages are
lowercase from creation, without a final rename. The local bootstrap chain is:

- `stage0/` — converted modern bootstrap host.
- `stage1/` — native modern image built by `stage0/`.
- `stage2/` — native modern image built by `stage1/` (self-host).

These prefixes are local build artifacts and are ignored by git. Build
stage-1 from the pinned stage-0 host:

```sh
cd sbcl
SBCL_MODERN_NATIVE=true sh make.sh --with-modern-native \
  --xc-host="$PWD/../tools/native-host.sh"
```

Copy the resulting `src/runtime/sbcl`, `output/sbcl.core`, and
`obj/sbcl-home/contrib` into `stage1/` and provide a `run.sh` that sets
`SBCL_HOME` and invokes that runtime/core. Build stage-2 from the pinned
stage-1 prefix:

```sh
cd sbcl
SBCL_NATIVE_HOST="$PWD/../stage1" SBCL_MODERN_NATIVE=true \
sh make.sh --with-modern-native --xc-host="$PWD/../tools/native-host.sh"
```

Run the native image checks with:

```sh
./stage1/run.sh --noinform --no-sysinit --no-userinit \
  --non-interactive --load tools/native-modern-verify.lisp
./stage1/run.sh --noinform --no-sysinit --no-userinit \
  --non-interactive --load tools/modern-mode-smoke-test.lisp
```

`tools/native-modern-verify.lisp` checks the feature split, reader/printer
defaults, all-interned-symbol and package casing, symbol hash consistency
with the target's case-sensitive hash, NIL handling, legacy package fallback,
and quasiquote behavior. Full clean stage-1 and stage-2 builds (including all
21 contribs), ANSI and converted-modern regression builds, and the smoke,
ASDF/UIOP, contrib, and save/restart tests are recorded in
[docs/native-modern-mode-task.md](docs/native-modern-mode-task.md).

## Gate 2 verification (x86-64 Linux)

The full SBCL test suite passes against the pinned stage-2 image:

```sh
cd sbcl/tests
sh run-tests.sh --no-color
```

The final run reported 0 `Failure`, 0 `Unhandled Error`, and 0 invalid shell
test exit statuses; the remaining entries are the upstream known expected
failures and skipped tests. See
[gate2-tests-final.log](gate2-tests-final.log) and
[docs/native-modern-mode-task.md](docs/native-modern-mode-task.md) §5.1 for
the complete results.

Gate 2 also modernized tests and source tokens to lowercase (scripts in
[tools/](tools/)), fixed symbol-name strings in the reader/printer, build
scripts, and debugger command matching, and updated the shell tests. Symbol
lookup in the native image is allocation-free for existing symbols
(benchmarks in [gate2-benchmark-native.log](gate2-benchmark-native.log) and
[gate2-benchmark-converted.log](gate2-benchmark-converted.log)); legacy
uppercase package designators still use the deliberate `FIND-PACKAGE` fallback.
Additional save/thread coverage and a 512 MiB large-heap smoke test are
recorded in [gate2-stress.log](gate2-stress.log). Non-x86-64 backends were not
validated on this machine.

The retained ANSI and converted-modern build paths were also rebuilt from the
current source in isolated copies; logs are
[build-ansi-gate2.log](build-ansi-gate2.log),
[gate2-ansi-check.log](gate2-ansi-check.log),
[build-modern-gate2.log](build-modern-gate2.log), and
[gate2-modern-check.log](gate2-modern-check.log).

## Verified so far

- All of the modern-mode semantic assertions above.
- `compile-file`/`load`: `defpackage`, `defstruct` (constructor and predicate
  names become lowercase), `loop`, `cadr`, `make-string :initial-element`, etc.
  all work correctly.
- ASDF/UIOP can be loaded on the modern core; a small system was compiled and
  loaded with `asdf:load-system`.
- Loaded and called contribs including `SB-POSIX`, `SB-BSD-SOCKETS`, and
  `SB-MD5`.
- After `save-lisp-and-die` and a restart, `*print-case*`, readtable-case,
  lowercase symbol names, and user-defined functions are preserved.

## Implementation overview

Two construction paths are supported. The converted path
(`--with-modern`, described below) builds in ANSI mode and calls
`modernize-image` before saving. The native path (`--with-modern-native`,
described above) creates lowercase target symbols from the start and skips
the final rename.

- Build-time `:modern` feature
  (`src/cold/base-target-features.lisp-expr`). The host phase still bootstraps
  in ANSI mode; before the final save,
  [make-target-2.sh](/home/crf/Projects/sbcl+/sbcl/make-target-2.sh) calls
  [modernize-image](/home/crf/Projects/sbcl+/sbcl/src/code/modern.lisp#L112)
  to convert the image.
- **Hash compatibility**: existing symbol name hashes and package tables are not
  modified. Lookups first uppercase the name before computing the old hash, but
  the final name comparison still uses `STRING=` and is case-sensitive. This
  avoids rebuilding package tables and keeps symbol hashes consistent with
  `EQ` hash tables.
- **GC safety**: `SYMBOL-NAME` has a symbol-specific write barrier in
  `%SET-SYMBOL-NAME`; the immobile-space GC assumption that a symbol's name must
  be older than the symbol itself was also corrected (see
  [immobile-space.c](/home/crf/Projects/sbcl+/sbcl/src/runtime/immobile-space.c#L732)).
  After finalization, symbol names survive full GC and saving correctly.
- **Compatibility layer**: several case-sensitive name construction paths were
  corrected, including the LOOP keyword table, `CxR` source transforms,
  `SYMBOLICATE`, the array fill transform, assembler `M:` macro lookup, the FASL
  header implementation name, C-side assembler routine-name lookup, special
  symbol names at save time, and xfloat validation. See
  [modern-mode-implementation.md](/home/crf/Projects/sbcl+/docs/modern-mode-implementation.md)
  for details.
- ANSI-style sources of bundled contribs are read using a `READTABLE-CASE
  :DOWNCASE` compatibility reader during the build. `DEFPACKAGE` and package
  lookup normalize old uppercase designators to lowercase packages/symbols
  (all-uppercase designators; mixed case is left unchanged).

## Compatibility notes

- The modern image's default reader is `:preserve`. Compiling a legacy source
  file that still follows ANSI conventions with all-uppercase identifiers would
  create new symbols distinct from the lowercase standard symbols. Such source
  files need to be lowercased, or read with a `:downcase` compatibility
  readtable.
- Bundled contribs are compiled this way, so their FASLs load correctly in the
  modern core.
- `DEFPACKAGE` and package-name lookup perform lowercase compatibility handling
  for old all-uppercase designators. This is a source-compatibility layer that
  preserves strict symbol lookup; ordinary `FIND-SYMBOL`/`INTERN` remain strictly
  case-sensitive.
- This implementation covers only the modern semantics defined here (lowercase
  standard names, case-sensitive lookup, and the preserve reader), together with
  the compatibility fixes needed to make SBCL itself and the bundled contribs
  work. It is not a complete reproduction of Allegro CL's modern mode.

## License and provenance

This repository is named `sbcl+` and is an unofficial fork of SBCL. The SBCL
sources under `sbcl/` and its contribs retain their original licenses, copyright
notices, and third-party notices: see [sbcl/COPYING](sbcl/COPYING),
[sbcl/CREDITS](sbcl/CREDITS), [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md),
and [LICENSES/](LICENSES/). Licensing for documentation, tools, and modifications
added by sbcl+ is described in [LICENSE](LICENSE).

This project is not an official Steel Bank Common Lisp project and is not
affiliated with the SBCL maintainers.

## Related files

- [docs/modern-mode-minimal.md](/home/crf/Projects/sbcl+/docs/modern-mode-minimal.md)
  — the initial minimal implementation route
- [docs/modern-mode-plan.md](/home/crf/Projects/sbcl+/docs/modern-mode-plan.md)
  — overall plan
- [docs/modern-mode-implementation.md](/home/crf/Projects/sbcl+/docs/modern-mode-implementation.md)
  — detailed implementation record
- [docs/native-modern-mode-task.md](/home/crf/Projects/sbcl+/docs/native-modern-mode-task.md)
  — task plan for a native modern-mode SBCL
- [tools/modern-mode-smoke-test.lisp](/home/crf/Projects/sbcl+/tools/modern-mode-smoke-test.lisp)
  — smoke test script
- [tools/native-modern-verify.lisp](tools/native-modern-verify.lisp)
  — native modern image assertions
- [tools/native-host.sh](tools/native-host.sh)
  — cross-compilation host wrapper for stage-0/stage-1
- [tools/modernize-lisp-case.py](tools/modernize-lisp-case.py)
  — lowercase ANSI-style symbol tokens in Lisp source
- [tools/modernize-escaped-symbols.py](tools/modernize-escaped-symbols.py)
  — rewrite legacy uppercase escaped symbol names
- [tools/modernize-shell-tests.py](tools/modernize-shell-tests.py)
  — modernize Lisp snippets embedded in shell tests
- [tools/symbol-lookup-benchmark.lisp](tools/symbol-lookup-benchmark.lisp)
  — native vs converted symbol-lookup benchmark
- [gate2-tests-final.log](gate2-tests-final.log)
  — full test-suite result on pinned stage-2
- [gate2-benchmark-native.log](gate2-benchmark-native.log) and
  [gate2-benchmark-converted.log](gate2-benchmark-converted.log)
  — symbol-lookup benchmarks

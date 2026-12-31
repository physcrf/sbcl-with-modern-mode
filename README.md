# sbcl+

A fork of [SBCL](https://www.sbcl.org/) that uses only **modern mode**.

The build produced by this repository will be named `sbcl+`.

Developed with [DeepSeek](https://www.deepseek.com/).

Status: under development. On x86-64 Linux, Gate 1 (native modern
construction and stage-2 self-hosting), Gate 2 (release hardening), and
Gate 3 (removal of all runtime-internal case folding and of the converted
build path) are complete. Only the native modern build is supported; see
[docs/native-modern-mode-task.md](docs/native-modern-mode-task.md) for the
full history and acceptance records.

## Modern semantics

This implementation follows these definitions:

- Standard symbol names are lowercase:
  `(symbol-name 'car)` => `"car"`, `(symbol-name 'nil)` => `"nil"`.
- The default `(readtable-case *readtable*)` is `:preserve`.
- `FIND-SYMBOL` and `INTERN` are strictly case-sensitive:
  `(find-symbol "CAR" "CL")` => `NIL, NIL`;
  `(find-symbol "car" "CL")` => `CAR, :EXTERNAL`.
  `(eq (read-from-string "foo") (read-from-string "Foo"))` => `NIL`.
- The image has the `:modern` feature; `*print-case*` defaults to `:downcase`.
  With the default `:preserve` readtable case the printer outputs the stored
  lowercase symbol names (per CLHS, `:print-case` does not apply when the
  readtable case is `:preserve`).
- Package names are also lowercase, and package lookup is strictly
  case-sensitive. `(find-package "COMMON-LISP")` returns `NIL`; only
  `"common-lisp"` and its lowercase nickname `"cl"` resolve. `DEFPACKAGE`
  preserves the exact spelling of package names, nicknames, and symbol names.
- There is **no runtime-internal case folding**. The reader has no
  modern-downcase or symbol-folding branch; `FIND-SYMBOL`/`INTERN`,
  `FIND-PACKAGE`, and `DEFPACKAGE` never retry or normalize another case;
  `SYMBOLICATE` and `%SYMBOL-CONCAT` concatenate names exactly as given;
  `FORMAT` does not upcase user function names. The image has no
  `*modernized*` or `*fold-symbol-case*` variable, no case-folded
  symbol-name hash, and no finalization-time symbol or package renaming.
- Standard Common Lisp case-insensitive operations are retained:
  `STRING-EQUAL`, `CHAR-EQUAL`, `APROPOS`/`APROPOS-LIST`, `NAME-CHAR`,
  logical pathname translation, `FORMAT` directive names, and `YES-OR-NO-P`,
  among others.

## Native modern build

Only native modern construction is supported. The converted build path and
`modernize-image` have been removed: `--with-modern` is rejected, and
`make-config.sh` refuses to configure a build that does not request
`--with-modern-native`. A modern SBCL is still needed as the
cross-compilation host. The local bootstrap chain is:

- `stage0/` — pinned earlier converted modern SBCL, used only as the
  bootstrap host; the current source tree no longer produces this kind of
  image.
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

The build scripts are not fully migrated to modern source style. The
build-time host shim (see `tools/native-host-init.lisp`) still uses a
`:downcase` host reader and build-host `INTERN`/`FIND-SYMBOL`/`FIND-PACKAGE`
compatibility while reading legacy build scripts and target sources.
Target-facing build data that must match target names (for example export
lists and warm-load feature strings) uses lowercase spellings. The shim runs
only in the build host process; none of it is present in the final image's
API semantics.

Run the native image checks with:

```sh
./stage1/run.sh --noinform --no-sysinit --no-userinit \
  --non-interactive --load tools/native-modern-verify.lisp
./stage1/run.sh --noinform --no-sysinit --no-userinit \
  --non-interactive --load tools/modern-mode-smoke-test.lisp
```

`tools/native-modern-verify.lisp` checks the feature split, reader/printer
defaults, all-interned-symbol and package casing, symbol hash consistency
with the target's case-sensitive hash, NIL handling, strict package lookup,
absence of the old folding state, quasiquote behavior, and that standard CL
case-insensitive APIs (`STRING-EQUAL`, `CHAR-EQUAL`, `APROPOS`, `NAME-CHAR`,
`FORMAT` directives) still work.

## Verification (x86-64 Linux)

The final stage-1 and stage-2 builds produced this tree's current artifacts.
Stage-2 was built from the pinned stage-1 host and passed the image checks
and the complete SBCL test suite:

```sh
cd sbcl/tests
sh run-tests.sh --no-color
```

The final run reported 0 `Failure`, 0 `Unhandled Error`, and 0 invalid shell
test exit statuses; the remaining entries are upstream known expected
failures and skipped tests. Key shell tests (`hide-packages`, `genheaders`,
`elfcore`) also pass on the final stage-1 image. Current logs:

- [build-nofold-stage1.log](build-nofold-stage1.log) and
  [build-nofold-stage2.log](build-nofold-stage2.log) — clean full builds
  (core plus all contribs);
- [gate-nofold-smoke-stage2.log](gate-nofold-smoke-stage2.log) and
  [gate-nofold-verify-stage2.log](gate-nofold-verify-stage2.log) — smoke and
  native-modern image checks on the final stage-2;
- [gate-nofold-shell-stage1.log](gate-nofold-shell-stage1.log) — key shell
  tests on the final stage-1;
- [gate-nofold-tests.log](gate-nofold-tests.log) — full test suite on the
  final stage-2;
- [gate-nofold-config.log](gate-nofold-config.log) — rejection of the removed
  `--with-modern` converted configuration and of a non-native configuration.

Gate 1 and Gate 2 build and test records, including the earlier converted
and ANSI regression builds, are retained in
[docs/native-modern-mode-task.md](docs/native-modern-mode-task.md).

## Implementation overview

The implementation and the source tree were migrated together so that target
names are lowercase from creation and stay exact at runtime:

- Target sources, PCL, contribs, and tests use lowercase name strings and
  symbol tokens. `DEFSTRUCT` `:conc-name` prefixes, PCL symbol generation,
  assembler `M:` macro names, debugger command names, disassembler
  mnemonics, external-format aliases, and genesis package/symbol names were
  migrated accordingly.
- Symbol name hashes and package symbol tables are built from the lowercase
  names. There is no case-folded name hash and no `calc-symbol-name-hash`
  compatibility wrapper.
- The runtime reader starts in `:preserve` mode, and `*print-case*` starts as
  `:downcase`. `sb-impl::finalize-modern-image` only performs final
  bookkeeping (print case, readtable case, and removal of package-name
  keywords created while reading source); it never renames symbols or
  packages.
- The converted path was deleted: `src/code/modern.lisp`,
  `modernize-image`, `initialize-native-modern-image`,
  `*modernized*`/`*fold-symbol-case*`, `modernized-name`,
  `case-converted-name`, and the case-folded name-hash installer no longer
  exist. `make-target-2.sh` calls `finalize-modern-image` directly.
- Debugger commands and aliases are lowercase and matched with `STRING=`.
  Disassembler mnemonics are shown lowercase; register names remain
  uppercase in disassembly output.
- The symbol-name setter and its write barrier remain low-level runtime
  infrastructure, but the modern image no longer uses them for bulk
  renaming.

See [docs/modern-mode-implementation.md](docs/modern-mode-implementation.md)
for the detailed implementation record.

## Compatibility notes

- The modern image's default reader is `:preserve`. Compiling a legacy source
  file that still follows ANSI conventions with all-uppercase identifiers
  creates new symbols distinct from the lowercase standard symbols. Such
  source files must be lowercased, or read with a `:downcase` compatibility
  readtable.
- `DEFPACKAGE`, `FIND-PACKAGE`, `FIND-SYMBOL`, and `INTERN` are strictly
  case-sensitive. There is no runtime package-name or symbol-name fallback.
- The `sb-manual` documentation generator is not part of the final runtime
  and still accepts the uppercase markup used by the bundled manual sources.
  That compatibility is confined to the documentation build tooling.
- A few contribs retain explicit `#+modern (string-downcase ...)` naming
  conventions for their own Lisp APIs; these are API naming rules, not core
  lookup or reader folding.
- This implementation covers the modern semantics defined here (lowercase
  standard names, case-sensitive lookup, preserve reader, and no
  runtime-internal folding), together with the source migration needed to
  make SBCL itself and the bundled contribs work. It is not a complete
  reproduction of Allegro CL's modern mode. Non-x86-64 backends have not been
  validated.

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

- [docs/modern-mode-minimal.md](docs/modern-mode-minimal.md)
  — the initial minimal implementation route (historical)
- [docs/modern-mode-plan.md](docs/modern-mode-plan.md)
  — overall plan (historical)
- [docs/modern-mode-implementation.md](docs/modern-mode-implementation.md)
  — current implementation record
- [docs/native-modern-mode-task.md](docs/native-modern-mode-task.md)
  — Gate 1/2 history and Gate 3 acceptance record
- [tools/modern-mode-smoke-test.lisp](tools/modern-mode-smoke-test.lisp)
  — smoke test script
- [tools/native-modern-verify.lisp](tools/native-modern-verify.lisp)
  — native modern image assertions
- [tools/native-host.sh](tools/native-host.sh)
  — cross-compilation host wrapper for stage-0/stage-1
- [tools/native-host-init.lisp](tools/native-host-init.lisp)
  — build-time host compatibility shim (not part of the final image)
- [tools/symbol-lookup-benchmark.lisp](tools/symbol-lookup-benchmark.lisp)
  — symbol lookup benchmark
- [tools/gate2-stress-smoke.lisp](tools/gate2-stress-smoke.lisp)
  — save/restart, thread, and large-heap smoke test

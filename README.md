# sbcl+

A fork of [SBCL](https://www.sbcl.org/) that supports only **modern mode**.

The build produced by this repository will be named `sbcl+`.

Developed with [DeepSeek](https://www.deepseek.com/).

Status: under development. Build and run procedures are not yet stable and are
intentionally not documented in this README.

## Modern semantics

This implementation follows these definitions:

- Standard symbol names are lowercase:
  `(symbol-name 'car)` => `"car"`, `(symbol-name 'nil)` => `"nil"`.
- The default `(readtable-case *readtable*)` is `:preserve`.
- `FIND-SYMBOL` and `INTERN` remain strictly case-sensitive:
  `(find-symbol "CAR" "CL")` => `NIL, NIL`;
  `(find-symbol "car" "CL")` => `CAR, :EXTERNAL`.
  `(eq (read-from-string "foo") (read-from-string "Foo"))` => `NIL`.
- The image has the `:modern` feature; `*print-case*` defaults to `:downcase`,
  so symbols are printed and formatted in lowercase.
- Package names are also lowercase. The old ANSI uppercase names are kept as
  aliases so compatibility code that refers to standard packages still works.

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

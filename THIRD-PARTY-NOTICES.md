# Third-party notices for sbcl+

This repository is an unofficial fork of Steel Bank Common Lisp (SBCL).
The files under `sbcl/` retain their original licenses and copyright
notices. This file and the texts in [`LICENSES/`](LICENSES/) supplement
`sbcl/COPYING`, `sbcl/CREDITS`, and the per-component `LICENSE`/`COPYING`
files in the tree.

If there is any conflict, the license text and copyright notice shipped
with the component govern.

## Upstream SBCL and components covered by SBCL's notices

SBCL is released into the public domain where possible and under a
FreeBSD-style license where not, subject to retained notices. See
[`sbcl/COPYING`](sbcl/COPYING), [`sbcl/CREDITS`](sbcl/CREDITS), and the
notices in individual source files. In particular:

- LOOP includes code copyright MIT and Symbolics (see
  `sbcl/COPYING`, `sbcl/CREDITS`, and `sbcl/src/code/loop.lisp`).
- The PCL implementation of CLOS includes code copyright Xerox Corporation
  (see `sbcl/CREDITS` and the `sbcl/src/pcl/` file headers).
- Some profiling and compiler code includes code copyright Gerd Moellmann
  (see `sbcl/COPYING` and the affected source headers).
- `sbcl/src/code/float.lisp` includes a Sun Microsystems permission notice
  that must be retained (see the comment before `SCALE-FLOAT`).

## ASDF and UIOP

- Files: `sbcl/contrib/asdf/asdf.lisp`, `sbcl/contrib/asdf/uiop.lisp`, and
  related documentation under `sbcl/contrib/asdf/`.
- License: MIT / Expat.
- Copyright: 2001-2019 Daniel Barlow, Francois-Rene Rideau, Robert P.
  Goldman, and contributors.
- Full license text: [`LICENSES/Expat.txt`](LICENSES/Expat.txt).

## sb-simd

- Files: `sbcl/contrib/sb-simd/`.
- License: MIT (declared in `sb-simd.asd`).
- Authors: Marco Heisig, Bela Pecsek, Tomas Wain, Stas Boukarev.
- Full license text: [`LICENSES/MIT.txt`](LICENSES/MIT.txt).

## sb-perf

- Files: `sbcl/contrib/sb-perf/`.
- License: BSD, as declared in `sb-perf.asd`.
- Author: Philipp Marek; original idea by Luke Gorrie.
- This snapshot does not contain a separate license text for this
  contribution. The `:licence "BSD"` declaration in `sb-perf.asd` is the
  only license notice shipped with it. If you redistribute binaries or
  need the exact BSD variant, confirm the terms with the upstream SBCL
  project or the author.

## sb-gmp and sb-mpfr

- Files: `sbcl/contrib/sb-gmp/`, `sbcl/contrib/sb-mpfr/`.
- License: 3-clause BSD.
- Copyright: 2013-2014 Stephan Frank.
- Full license texts: [`sbcl/contrib/sb-gmp/LICENSE`](sbcl/contrib/sb-gmp/LICENSE)
  and [`sbcl/contrib/sb-mpfr/LICENSE`](sbcl/contrib/sb-mpfr/LICENSE).

These contribs are Lisp bindings. The GMP and MPFR libraries themselves
are not included in this repository. If you distribute binaries that
bundle or link those libraries, comply with their respective licenses.

## sb-sprof

- Files: `sbcl/contrib/sb-sprof/`.
- License: 3-clause BSD.
- Copyright: 2003 Gerd Moellmann.
- Full license text: [`sbcl/contrib/sb-sprof/COPYING`](sbcl/contrib/sb-sprof/COPYING).

## sb-md5

- Files: `sbcl/contrib/sb-md5/`.
- License: public domain / CC0.
- Full notice: [`sbcl/contrib/sb-md5/COPYING`](sbcl/contrib/sb-md5/COPYING).

## sb-rt

- Files: `sbcl/contrib/sb-rt/rt.lisp`.
- License: MIT-style permission notice with the MIT name-use restriction.
- Copyright: 1990 Massachusetts Institute of Technology.
- The notice is retained at the top of `sbcl/contrib/sb-rt/rt.lisp`.

## TLSF-BSD

- Files: `sbcl/tlsf-bsd/`.
- License: 2-clause BSD.
- Copyright: National Cheng Kung University, Taiwan; Matthew Conte.
- Full license text: [`sbcl/tlsf-bsd/LICENSE`](sbcl/tlsf-bsd/LICENSE).

## MurmurHash (gRPC)

- Files: `sbcl/src/runtime/murmur_hash.c`, `sbcl/src/runtime/murmur_hash.h`.
- License: Apache License 2.0.
- Copyright: 2015 gRPC authors.
- Full license text: [`LICENSES/Apache-2.0.txt`](LICENSES/Apache-2.0.txt).
- The source files retain their original Apache notice. No separate
  NOTICE file was included with these source files.

## Unicode data

- Files: `sbcl/tests/data/` and Unicode data files under
  `sbcl/tools-for-build/`.
- License: Unicode License V3.
- Copyright: 1991-2026 Unicode, Inc.
- Full license text: [`LICENSES/Unicode-3.0.txt`](LICENSES/Unicode-3.0.txt).
- The data files retain their original Unicode copyright and terms-of-use
  headers.

## Other bundled code

Other files in `sbcl/` may carry their own notices. Retain the original
copyright, license, and attribution notices when redistributing the
source or binary forms of this repository.

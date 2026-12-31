#!/bin/sh
# Cross-compilation host for a native modern build.
#
# The host defaults to the pinned stage-0 modern SBCL (see
# docs/native-modern-mode-task.md, N0.1).  Set SBCL_NATIVE_HOST to the
# pinned stage-1 prefix to build stage-2 from stage-1.  When the build is a
# native modern build (SBCL_MODERN_NATIVE=true, exported from build-config),
# tools/native-host-init.lisp switches the host reader to :downcase and
# normalizes legacy designators before any build script or target source is
# read, and sets the CL-USER flag that the bootstrap scripts consult.
#
# Usage: make.sh --with-modern-native \
#          --xc-host="$PWD/../tools/native-host.sh"
set -e

here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
host_prefix=${SBCL_NATIVE_HOST:-"$here/../stage0"}
host="$host_prefix/run.sh"

if [ ! -x "$host" ]; then
    echo "native modern build: pinned host not found at $host" >&2
    echo "set SBCL_NATIVE_HOST or see docs/native-modern-mode-task.md (N0.1)" >&2
    exit 1
fi

if [ "$SBCL_MODERN_NATIVE" = true ]; then
    exec "$host" --no-userinit --no-sysinit --disable-debugger \
         --load "$here/native-host-init.lisp"
else
    exec "$host" --no-userinit --no-sysinit --disable-debugger
fi

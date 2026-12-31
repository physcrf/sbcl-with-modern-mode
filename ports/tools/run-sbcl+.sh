#!/bin/sh
# Run the pinned stage-2 sbcl+ with the port workspace's own FASL cache.
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
upper=$(CDPATH= cd -- "$root/.." && pwd)

: "${PORT_CACHE:=$root/cache}"
export XDG_CACHE_HOME="$PORT_CACHE"

exec "$upper/sbcl+/stage2/run.sh" \
  --noinform --no-sysinit --no-userinit --non-interactive "$@"

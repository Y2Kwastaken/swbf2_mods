#!/usr/bin/env bash
# Runs read.c under Wine and checks that a packet that cannot be read does not hold up the ones after it. WINEPREFIX as for freeze.sh.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; OUT="$HERE/../build/test-read"; mkdir -p "$OUT"
i686-w64-mingw32-gcc -O2 -w -mincoming-stack-boundary=2 -fno-omit-frame-pointer -static-libgcc -Wl,--image-base,0x400000 -o "$OUT/read.exe" "$HERE/read.c"
cd "$OUT"
WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml=;winex11.drv,winewayland.drv=" timeout 60 wine read.exe >/dev/null 2>&1 && ok=1 || ok=0
grep 'test:\|thrown' swbf2_netfix.log
[ $ok = 1 ] && echo "== read loop works"

#!/usr/bin/env bash
# Runs freeze.c under Wine (about 20 s) and checks its log. WINEPREFIX has to be one with 32-bit support, such as the Mod Tools' (bf2_tools/modtools.py).
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; OUT="$HERE/../build/test"; mkdir -p "$OUT"
i686-w64-mingw32-gcc -O2 -w -mincoming-stack-boundary=2 -fno-omit-frame-pointer -static-libgcc -Wl,--image-base,0x400000 -o "$OUT/freeze.exe" "$HERE/freeze.c"
(cd "$OUT" && WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml=;winex11.drv,winewayland.drv=;winedbg.exe=d" timeout 60 wine freeze.exe >/dev/null 2>&1 || true)
cat "$OUT/swbf2_netfix.log"
[ "$(grep -c 'FREEZE: it is at' "$OUT/swbf2_netfix.log")" = 5 ]
grep -q 'FREEZE: over' "$OUT/swbf2_netfix.log"; grep -q 'access violation, writing 44' "$OUT/swbf2_netfix.log"
echo "== freeze and crash log work"

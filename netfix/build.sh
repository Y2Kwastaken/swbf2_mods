#!/usr/bin/env bash
# Builds build/dsound.dll (swbf2_netfix) with mingw. Needs i686-w64-mingw32-gcc.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$HERE/build"
# (-mincoming-stack-boundary=2: the hooks are entered from the game's code, whose
# stack is only 4-byte aligned)
i686-w64-mingw32-gcc -O2 -Wall -Wextra -mincoming-stack-boundary=2 -fno-omit-frame-pointer -shared -static-libgcc -s \
	-o "$HERE/build/dsound.dll" "$HERE/src/netfix.c" "$HERE/src/dsound.def"
echo "== built $HERE/build/dsound.dll ($(stat -c %s "$HERE/build/dsound.dll") bytes)"
# (a library of the compiler's that players do not have would keep the DLL from loading)
if i686-w64-mingw32-objdump -p "$HERE/build/dsound.dll" | grep -iE "DLL Name: *(lib|.*pthread)"; then echo "!! dsound.dll needs a library that players do not have"; exit 1; fi

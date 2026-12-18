"""Compile a Haxe project (a folder with a build.hxml) to one script the game can run.
build.py uses this for addons, vanilla_plus_menus/build.sh for the menus.
    haxelua.py project out.lua"""
import os, re, subprocess, sys
TOOLS = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, TOOLS)
from lua50 import convert, Unsupported

BIGGEST_INT = 2 ** 24            # whole numbers above this are rounded by the game

def compile_haxe(project):
    os.makedirs(project + "/build", exist_ok=True)
    if subprocess.run(["haxe", "build.hxml"], cwd=project).returncode: sys.exit(1)
    code = open(project + "/build/haxe.lua").read()
    try: code = convert(code)
    except Unsupported as e: sys.exit("!! build/haxe.lua " + str(e))
    for n in re.findall(r"(?<![\w.\"])\d{8,}(?![\w.])", code):
        if BIGGEST_INT < int(n) and n not in ("2147483648", "2147483647", "2251798999999999"): print("== note: %s is too big for the game's numbers, it will be rounded" % n)
    return open(TOOLS + "/shim.lua").read() + code

if __name__ == "__main__":
    if len(sys.argv) != 3: sys.exit(__doc__)
    open(sys.argv[2], "w").write(compile_haxe(os.path.abspath(sys.argv[1])))

"""Confirms that every function in Game.hx and Events.hx exists in the game.
   python3 -I check_names.py <GameData>"""
import os, re, sys
lib = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../bf2_haxe/lib/bf2lib/")
exe = open(sys.argv[1] + "/BattlefrontII.exe", "rb").read()
names = [n for f in ("Game.hx", "Events.hx") for n in re.findall(r"static function (\w+)", open(lib + f).read())]
def there(n): return re.search(rb"(?<![A-Za-z0-9_])" + n.encode() + rb"\0", exe)
def event(n):              # the game puts these together from "On%s%s" and the event's name
    m = re.fullmatch(r"(?:On|Release)(\w+?)(?:Name|Team|Class)?", n)
    return m and (there(m[1]) or there(n[2:]) or there(n[7:]))
missing = [n for n in names if not there(n) and not event(n)]
print("%d functions, %d not found" % (len(names), len(missing))); print("\n".join(missing)); sys.exit(bool(missing))

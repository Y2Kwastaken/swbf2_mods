"""Write the slot loader scripts and .req files: python3 make_stubs.py outdir

The 1.3 patch loads custom_gc_11.lvl, 12, ... (main menus) in order, and
stops at the first missing number. So the mod can't have one fixed slot: another mod may hold
it. Each loader here is a tiny .lvl for one slot that loads the mod's real
file, which has a fixed name. install.sh / Install.bat copy the one for
the first free slot.

If two loaders end up installed, only the first one that runs loads the
mod (vpm_LoaderSlot remembers which; the same slot loading again later, as
it does each time the menus are rebuilt, is fine).
"""
import os, sys

SLOTS = range(11, 21)
KINDS = [
    # (file prefix, data file, data script, slot variable)
    ("custom_gc_", "vanilla_plus_menus", "vanilla_plus_menus", "vpm_LoaderSlot"),
]

LUA = """-- {name}: Vanilla Plus Menus loader (loads {data}.lvl)
print("{name}: Vanilla Plus Menus loader")
if {var} and {var} ~= "{name}" then
	print("{name}: Vanilla Plus Menus already loaded by " .. {var} .. ", skipping")
elseif ScriptCB_IsFileExist("{data}.lvl") == 0 then
	print("{name}: {data}.lvl is missing, Vanilla Plus Menus not loaded")
else
	{var} = "{name}"
	ReadDataFile("{data}.lvl")
	ScriptCB_DoFile("{script}")
end
"""

REQ = """ucft
{{
    REQN
    {{
        "script"
        "{name}"
    }}
}}
"""


def main():
    out = sys.argv[1]
    os.makedirs(os.path.join(out, "scripts"), exist_ok=True)
    n = 0
    for prefix, data, script, var in KINDS:
        for slot in SLOTS:
            name = prefix + str(slot)
            with open(os.path.join(out, "scripts", name + ".lua"), "w") as f:
                f.write(LUA.format(name=name, data=data, script=script, var=var))
            with open(os.path.join(out, name + ".req"), "w") as f:
                f.write(REQ.format(name=name))
            n += 1
    print("== loader scripts: %d (slots %d-%d)" % (n, SLOTS[0], SLOTS[-1]))


main()

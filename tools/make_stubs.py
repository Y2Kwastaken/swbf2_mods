"""Write the slot loader scripts and .req files: python3 make_stubs.py outdir

The 1.3 patch loads custom_gc_11.lvl, 12, ... (main menus) and
user_script_11.lvl, 12, ... (every map) in order, and stops at the first
missing number. So the mod can't have one fixed slot: another mod may hold
it. Each loader here is a tiny .lvl for one slot that loads the mod's real
files, which have fixed names. install.sh / Install.bat copy the one for
the first free slot.

If two loaders end up installed, only the first one that runs loads the
mod (bfm_LoaderSlot remembers which; the same slot loading again later, as
it does each time the menus are rebuilt, is fine).
"""
import os, sys

SLOTS = range(11, 21)
KINDS = [
    # (file prefix, data file, data script, slot variable)
    ("custom_gc_", "modern_shell_ui", "modern_shell_ui", "bfm_LoaderSlot"),
    ("user_script_", "modern_shell_ui_ingame", "modern_shell_ui_ingame", "bfm_InGameLoaderSlot"),
]

LUA = """-- {name}: Modern Shell UI loader (loads {data}.lvl)
print("{name}: Modern Shell UI loader")
if {var} and {var} ~= "{name}" then
	print("{name}: Modern Shell UI already loaded by " .. {var} .. ", skipping")
elseif ScriptCB_IsFileExist("{data}.lvl") == 0 then
	print("{name}: {data}.lvl is missing, Modern Shell UI not loaded")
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

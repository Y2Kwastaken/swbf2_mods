"""The 1.3 patch loads `custom_gc_11.lvl`, 12... in the main menus and `user_script_11.lvl`, 12... in every match, and stops
at the first missing number, so a mod cannot have a number of its own: another may hold it. The mod's data has a fixed name, and
a tiny loader file exists for each number. The installer copies the one for the first free number.

If two loaders end up installed, only the first one that runs loads the mod (`<var>` remembers which; the same one
loading again, as it does each time the menus are made, is fine). Used by bf2_haxe/build.py."""
import os, shutil
from modtools import pack, munge

SLOTS = range(11, 21)
KINDS = {"menus": "custom_gc_", "match": "user_script_"}

LOADER = """-- {name}: {title} loader (loads {data}.lvl)
print("{name}: {title} loader")
if {var} and {var} ~= "{name}" then
	print("{name}: {title} already loaded by " .. {var} .. ", skipping")
elseif ScriptCB_IsFileExist("{data}.lvl") == 0 then
	print("{name}: {data}.lvl is missing, {title} not loaded")
else
	{var} = "{name}"
	ReadDataFile("{data}.lvl")
	ScriptCB_DoFile("{script}")
end
"""

REQ = 'ucft\n{{\n    REQN\n    {{\n        "script"\n        "{name}"\n    }}\n}}\n'

def req(path, script):
    """A .req file for a package of one script."""
    open(path, "w").write(REQ.format(name=script))

def variable(mod): return mod + "_LoaderSlot"

def loaders(b, kind, mod, title, out, data=None, script=None, var=None):
    """Writes the loaders of one kind ("menus" or "match") for every number into `b`/stubs, and packs them into `out`."""
    data, script, var = data or mod, script or data or mod, var or variable(mod)
    os.makedirs(b + "/stubs/scripts", exist_ok=True); os.makedirs(out, exist_ok=True)
    for n in SLOTS:
        name = KINDS[kind] + str(n)
        open("%s/stubs/scripts/%s.lua" % (b, name), "w").write(LOADER.format(name=name, title=title, data=data, script=script, var=var))
        req("%s/stubs/%s.req" % (b, name), name)
    munge(b + "/stubs", out="..\\munged"); pack(b + "/stubs", os.path.relpath(out, b + "/stubs").replace("/", "\\"), munged="..\\munged")
    return [KINDS[kind] + "%d.lvl" % n for n in SLOTS]

def is_ours(file, var):
    return os.path.exists(file) and var.encode() in open(file, "rb").read()

def free(folder, kind, var):
    """The first number whose file is missing, or already ours."""
    return next((n for n in SLOTS if not os.path.exists("%s/%s%d.lvl" % (folder, KINDS[kind], n)) or is_ours("%s/%s%d.lvl" % (folder, KINDS[kind], n), var)), None)

def uninstall(folder, kind, var, say=print):
    """Removes our loaders, top down: removing a middle one would hide the mods after it."""
    for n in reversed(SLOTS):
        f = "%s/%s%d.lvl" % (folder, KINDS[kind], n)
        if not is_ours(f, var): continue
        if os.path.exists("%s/%s%d.lvl" % (folder, KINDS[kind], n + 1)): say("kept    %s%d.lvl (another mod uses the next number; it does nothing now)" % (KINDS[kind], n))
        else: os.remove(f); say("removed %s%d.lvl" % (KINDS[kind], n))

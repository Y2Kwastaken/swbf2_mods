"""Lifts the BX Commando Droid's models, textures and animations out of Battlefront Redux's cis.lvl into bx/, and takes
them apart into source files: the mod needs nobody to have installed Redux, and everything in bx/ can be edited.

  bx/textures/    name.png, and name.option for the texture munger
  bx/models/      name.msh (opens in Blender with a .msh add-on), and name.msh.option for the model munger
  bx/combos/      name.combo, the attacks of a melee weapon, as text
  bx/animations/  a folder for each bank: basepose.msh, and a .msh for each animation

The knife's animations are the game's own stab, sped up (`stab`), for the BX Commando's faster knife.

The build munges all of it into bfx_cis_plus_bx.lvl, with the classes that BfxCisPlus.hx makes. This only has to run
again to lift more, and it REPLACES bx/, with every change made there.

  python3 make_bx.py <Redux SIDE/cis.lvl>

Credit: the BX Commando model, animation and rifle are kinetossimpetus's, from Battlefront Redux (Raigiku)."""
import glob, os, shutil, struct, sys
HERE = os.path.dirname(os.path.abspath(__file__)); TOOLS = HERE + "/../../bf2_tools"; sys.path[:0] = [TOOLS]
os.environ.setdefault("BF2_MODTOOLS", os.path.expanduser("~/BF2_ModTools"))
import anims, assets, combos, modl, modtools, textures
from lvl import chunk, chunks, fnv, text, walk

LAYERS = ["cis_inf_tcw_commando", "cis_inf_tcw_cptcommando"]          # Redux's layers for the units
# what to lift, in Redux's order (a model comes with the skeleton just before it: their names are not unique)
LIFT = [(b"zaf_", "bx"), (b"zaa_", "bx"),
        (b"tex_", "red"), (b"tex_", "bx_commando"), (b"modl", "cis_inf_droidcommando"), (b"gmod", "cis_inf_droidcommando"),
        (b"modl", "cis_1st_commando"), (b"gmod", "cis_1st_commando"), (b"coll", "cis_1st_commando"),
        (b"tex_", "sniperrifle_partm"), (b"tex_", "sniperrifle_part1"), (b"modl", "cis_weap_inf_bx_sniper_rifle"), (b"gmod", "cis_weap_inf_bx_sniper_rifle"), (b"coll", "cis_weap_inf_bx_sniper_rifle"),
        (b"tex_", "m_scopeglass"), (b"tex_", "cis_weap_inf_rg4d"), (b"modl", "cis_weap_inf_rg4d"),
        (b"tex_", "bx_officer"), (b"tex_", "bx_sword"), (b"modl", "cis_weap_inf_sword")]
COMBO = "bxsword"                       # the sword's attacks, which only have a number for a name

def lift(source):
    b = open(source, "rb").read(); out = []; seen = {}
    for t, x, y in chunks(b, 8, len(b)):
        if t != b"lvl_" or struct.unpack_from("<I", b, x)[0] not in map(fnv, LAYERS): continue
        done = set(seen)                       # the second unit has pieces of the first again
        skeleton = None
        for t2, p, q in chunks(b, x + 8, y):
            if t2 == b"skel": skeleton = bytes(b[p - 8:q])
            if t2 == b"comb" and struct.unpack_from("<I", b, p + 8)[0] == fnv(COMBO): out.append((t2, COMBO, bytes(b[p - 8:q])))
            name = next((text(b[a:c]) for k, a, c in chunks(b, p, q) if k == b"NAME"), None)
            if name is None: continue
            for want in LIFT:
                if want[0] != t2 or want[1].lower() != name.lower() or want in done: continue
                seen[want] = True
                if t2 == b"modl" and skeleton: out.append((b"skel", name, skeleton))
                out.append((t2, name, chunk(t2, assets.texture(b, p, q) if t2 == b"tex_" else bytes(b[p:q]))))
    for want in LIFT:
        if want not in seen: sys.exit("!! Redux's file has no %s %s" % (want[0].decode(), want[1]))
    return out

# what the munger has to be told for a model. A model without a collision mesh in Redux gets none here
OPTIONS = {"cis_inf_droidcommando": "-lodgroup soldier -nocollision -keepmaterial override_texture", "cis_weap_inf_rg4d": "-nocollision"}
# the bank only keeps numbers for its animations: the names that give those numbers
ANIMATIONS = ["bx_sabre_" + n for n in ("stand_idle_emote_full", "stand_walkforward_full", "stand_runforward_full", "sprint_full", "stand_attack1c_full",
              "jumpattack_fall_full", "jumpattack_land_full", "jumpattack_recover_full")]
ANIMATIONS += ["bx_%s_%s_shoot_secondary_full" % (w, p) for w in ("pistol", "rifle") for p in ("stand", "crouch")]

# the game's stab (41 frames) -> ours. The pistol's only moves the upper body, so its name has no _full
STABS = {"human_rifle_stand_shoot_secondary2_full": "bx_rifle_stand_shoot_secondary2_full", "human_tool_stand_shoot_secondary2": "bx_pistol_stand_shoot_secondary2"}
STAB_FRAMES = 25

def faster(values, frames):
    """The same movement in fewer frames. Rotations (4 numbers) keep length 1 and take the short way round."""
    out = []
    for i in range(frames):
        at = i * (len(values) - 1) / (frames - 1); k = min(int(at), len(values) - 2); a, b = values[k], values[k + 1]
        if len(a) == 4 and sum(x * y for x, y in zip(a, b)) < 0: b = [-x for x in b]
        v = [x + (y - x) * (at - k) for x, y in zip(a, b)]
        size = sum(x * x for x in v) ** .5 if len(v) == 4 else 1
        out.append(tuple(x / size for x in v))
    return out

def stab(zaf, bones):
    """{file name: bytes} of the game's stabs with a knife, STAB_FRAMES long, on the BX skeleton (its bones are as long as a human's)."""
    b = open(modtools.game_folder("the knife's animations") + "/data/_lvl_pc/ingame.lvl", "rb").read()
    tree = anims.read_skeleton(zaf, bones); known = {modl.crc(j["name"]): j["name"] for j in tree}; wanted = {modl.crc(n): n for n in STABS}; made = {}
    for t, x, y in walk(b, 8, len(b)):
        if t != b"zaa_": continue
        for a in anims.read_movements(b[x - 8:y]):
            if a["crc"] not in wanted: continue
            n = STABS[wanted[a["crc"]]]
            made[n + ".msh"] = anims.to_msh(n, tree, {known[c]: (faster(q, STAB_FRAMES), faster(p, STAB_FRAMES)) for c, q, p in a["joints"] if c in known}, STAB_FRAMES)
    if len(made) != len(STABS): sys.exit("!! ingame.lvl does not have the stabs")
    return made

def save(path, data):
    os.makedirs(os.path.dirname(path), exist_ok=True); open(path, "wb").write(data)

if __name__ == "__main__":
    if len(sys.argv) != 2: sys.exit(__doc__)
    pieces = lift(sys.argv[1]); out = HERE + "/bx"; shutil.rmtree(out, ignore_errors=True); os.makedirs(out + "/textures")
    skeleton, body = None, None
    for t, name, data in pieces:
        if t == b"tex_":
            image = textures.to_image(data); _, fourcc, w, h, mips = textures.info(data[8:])
            image.save("%s/textures/%s.png" % (out, name)); save("%s/textures/%s.option" % (out, name), b"-format %s -maps %d" % (fourcc.lower().encode(), mips))
        elif t == b"comb": save("%s/combos/%s.combo" % (out, name), combos.decompile(data).replace(" Damage(200);", " Damage(300);").replace(" Damage(173);", " Damage(300);").encode())   # a swing of 300, like the MagnaGuard's
        elif t == b"skel": skeleton = modl.read_skel(data)       # comes just before its model
        elif t == b"modl":
            if name.lower() == "cis_inf_droidcommando": body = skeleton
            save("%s/models/%s.msh" % (out, name), modl.to_msh(name, modl.read_modl(data), skeleton))
            if name in OPTIONS: save("%s/models/%s.msh.option" % (out, name), OPTIONS[name].encode())
    bank = {t: (name, data) for t, name, data in pieces if t in (b"zaf_", b"zaa_")}
    made = anims.decompile(bank[b"zaf_"][1], bank[b"zaa_"][1], [b["name"] for b in body] + ["bone_root"], ANIMATIONS)
    # Redux's throw is a jab of under half a second that never comes back, and looks like a smack: without it the game uses its own throw
    made = {f: data for f, data in made.items() if "shoot_secondary" not in f}
    made.update(stab(bank[b"zaf_"][1], [b["name"] for b in body] + ["bone_root"]))
    for f, data in made.items(): save("%s/animations/%s/%s" % (out, bank[b"zaf_"][0], f), data)
    for d in ("textures/*.png", "models/*.msh", "combos/*.combo", "animations/*/*.msh"): print("== bx/%s: %d" % (d, len(glob.glob(out + "/" + d))))

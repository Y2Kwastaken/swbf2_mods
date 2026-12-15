"""Writes a core.lvl holding only text. The game reads core.lvl from the running
map's own addon before its own text, and the first text for a key wins: text loaded
later (ReadDataFile) can add names but not change the game's.
   python3 -I lvltext.py out.lvl        just the BFX names below"""
import struct, sys

LANGUAGES = ["english", "spanish", "italian", "french", "german", "uk_english"]

# Stock names BFX changes, because it uses those classes for something else
BFX_NAMES = {
    "entity.all.inf_marine": "SpecForce Marine",
    "entity.all.inf_engineer": "Rebel Pilot",
    "entity.all.inf_officer": "Rebel Assault Trooper",
    "entity.all.inf_officer_jungle": "Rebel Assault Trooper",
    "entity.all.inf_officer_snow": "Rebel Assault Trooper",
    "entity.all.fly_gunship_sc": "B-Wing",
    "entity.cis.inf_rifleman": "Battle Droid",
    "entity.cis.inf_officer": "Super Battle Droid",
    "entity.cis.fly_greviousfighter": "Belbullab-22 Starfighter",
    "entity.imp.fly_trooptrans": "TIE Defender",
    "entity.rep.inf_ep2_rocketeer": "Clone Heavy Trooper",
    "entity.rep.inf_ep3_rocketeer": "Clone Heavy Trooper",
    "entity.rep.inf_ep2_officer": "Clone Assault Trooper",
    "entity.rep.inf_ep3_officer": "Clone Assault Trooper",
    "entity.rep.fly_anakinstarfighter": "V-19 Starfighter",
    "entity.rep.fly_anakinstarfighter_sc": "V-19 Starfighter",
    "entity.rep.walk_atxt": "AT-RT",
    "weapons.cis.weap.tread_snailtank_cannon": "Laser Cannons",
    "weapons.cis.weap.tread_snailtank_mortar": "Particle Cannons",
    "weapons.wok.weap.inf_bowcaster": "Chewbacca's Bowcaster",
}

def fnv(s):
    h = 0x811c9dc5
    for c in s.encode(): h = ((h ^ (c | 0x20)) * 0x01000193) & 0xffffffff
    return h

def core_lvl(texts):
    body = b""
    for key, text in texts.items():
        t = text.encode("utf-16-le") + b"\0\0"; t += b"\0" * (-(len(t) + 6) % 4)
        body += struct.pack("<IH", fnv(key), len(t) + 6) + t
    body += b"\0" * 8
    def chunk(tag, data): return tag + struct.pack("<I", len(data)) + data + b"\0" * (-len(data) % 4)
    return chunk(b"ucfb", b"".join(chunk(b"Locl", chunk(b"NAME", l.encode() + b"\0") + chunk(b"BODY", body)) for l in LANGUAGES))

if __name__ == "__main__": open(sys.argv[1], "wb").write(core_lvl(BFX_NAMES))

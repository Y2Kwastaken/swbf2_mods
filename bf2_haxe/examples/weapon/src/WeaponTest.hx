import bf2lib.ScriptMod;
import bf2lib.names.Rep;
import bf2lib.names.RepWeapons;
import bf2lib.names.Sides;
import bfxlib.names.BfxRep;
import bfxlib.names.BfxRepWeapons;
import bfxlib.names.BfxSides;

/** Test mod: the clone rifleman gets a gun that kills with one hit and holds 5 shots, in the stock Republic
	and in BFX's. It shows whether a script can give a unit a new gun. **/
class WeaponTest {
	static function main() {
		final mod = new ScriptMod("weapon_test", {title: "Weapon Test", version: "0.2"});

		mod.gun(BfxSides.rep, BfxRepWeapons.rep_weap_DC_15_Blaster_Carbine, {
			name: "bfxrifle",
			label: "Test Rifle (1000 damage)",
			damage: 1000,
			clip: 5,
		}).giveTo(BfxRep.rep_inf_ep3_rifleman);

		mod.gun(Sides.rep, RepWeapons.rep_weap_inf_rifle, {
			name: "rifle",
			label: "Test Rifle (1000 damage)",
			damage: 1000,
			clip: 5,
		}).giveTo(Rep.rep_inf_ep3_rifleman);
	}
}

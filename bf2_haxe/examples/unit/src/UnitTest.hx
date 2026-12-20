import bf2lib.ScriptMod;
import bf2lib.ScriptMod.UnitSpec;
import bf2lib.names.Rep;
import bf2lib.names.Sides;
import bfxlib.names.BfxRep;
import bfxlib.names.BfxCis;
import bfxlib.names.BfxSides;

/** Test mod: the clone rifleman is tough, fast and jumps high, in the stock Republic and in BFX's, and
	BFX's basic battle droid gets the 450 health that research/bfx-cis-overhaul-plan.md suggests. It shows
	whether `SetClassProperty` changes a soldier class. **/
class UnitTest {
	static function main() {
		final mod = new ScriptMod("unit_test", {title: "Unit Test", version: "0.1"});

		final tough:UnitSpec = {health: 2000, speed: 12, jumpHeight: 5};
		mod.unit(BfxSides.rep, BfxRep.rep_inf_ep3_rifleman, tough);
		mod.unit(Sides.rep, Rep.rep_inf_ep3_rifleman, tough);

		mod.unit(BfxSides.cis, BfxCis.cis_inf_rifleman, {health: 1});
	}
}

package bfxlib;

import bf2lib.Addon;
import bf2lib.AddonFiles;
import bf2lib.Mission;

/** An addon with both stock and BFX eras. Players without BFX get its maps with the stock
	eras only.

	BFX calls some stock units by other names ("Rebel Pilot" for the Alliance engineer), and the
	first text the game reads for a unit stays. So those names are left out of the addon's own
	text: a BFX mission reads BFX's, a stock one those the build writes to `STOCK_NAMES`. **/
class MixedAddon extends Addon {
	/** The build puts this file together, see bf2/internal/build. **/
	static inline final STOCK_NAMES = "stock_names.lvl";

	public function new(folder:String, ?options:AddonOptions) {
		super(folder, options);
		for (key => _ in BfxAddon.RENAMED) laterText(key);
	}

	override function prepare(mission:Mission):Void
		if (!mission.needs().contains(Bfx.ADDON)) AddonFiles.own.read(STOCK_NAMES);
}

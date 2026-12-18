import PatchMenus;
import menulib.ListPopup;
import menulib.LuaList;
import menulib.LuaMap;
import menulib.LuaValue;
import menulib.MenuFunctions;

/** The eras that Instant Action does not show, and the window to choose them in. The setting
	has their letters: "a,1". `InstantActionMaps` does the hiding. **/
class HiddenEras {
	/** More than this does not fit on the screen. **/
	static inline final MAX = 10;

	static final popup = new ListPopup("bfm_EraPopup", MAX);

	public static function makePopup():Void
		popup.make();

	public static function has(era:PatchEra):Bool
		return letters().contains(era.letter);

	/** Whether a map has this era. **/
	public static function isIn(map:MapEntry, era:PatchEra):Bool
		return LuaValue.isTrue((cast map : LuaMap<LuaValue>)[era.key]);

	/** For the settings page: "All shown" or "2 hidden". **/
	public static function summary():String {
		final count = installed().filter(has).length;
		return count == 0 ? "All shown" : '$count hidden';
	}

	/** Opens the window. A click on an era shows or hides it, and the window stays until Done.
		`changed` runs after each change, with whether it was saved. **/
	public static function choose(changed:(saved:Bool) -> Void, selected = 0, title = "Eras in Instant Action"):Void {
		final eras = installed();
		if (eras.length == 0) return;
		final names = [for (era in eras) nameOf(era) + (has(era) ? ": Hidden" : ": Shown")];
		popup.choose(title, names, selected, choice -> {
			if (choice == null) return;
			final era = eras[choice];
			if (!has(era) && eras.filter(has).length == eras.length - 1) {
				choose(changed, choice, "One era has to stay");
				return;
			}
			final saved = toggle(era);
			changed(saved);
			choose(changed, choice);
		}, "Done");
	}

	static function toggle(era:PatchEra):Bool {
		final hidden = letters();
		if (!hidden.remove(era.letter)) hidden.push(era.letter);
		return Settings.save(InstantActionEras, hidden.join(","));
	}

	static function letters():Array<String>
		return (Settings.get(InstantActionEras) ?? "").split(",").filter(letter -> letter != "");

	/** The eras that Instant Action's maps have, in the patch's order. **/
	static function installed():Array<PatchEra> {
		final eras = [for (era in LuaList.of(cast PatchMenus.gMapEras)) if (firstMapWith(era) != null) (era : PatchEra)];
		return eras.slice(0, MAX);
	}

	static function firstMapWith(era:PatchEra):Null<MapEntry> {
		for (map in LuaList.of(cast PatchMenus.sp_missionselect_listbox_contents)) if (isIn(map, era)) return map;
		return null;
	}

	/** As on its checkbox: the name a mod gave it on a map, or else the patch's. **/
	static function nameOf(era:PatchEra):String {
		final changes:Null<LuaMap<EraChange>> = cast firstMapWith(era)?.change;
		final key = (changes == null ? null : changes[era.key]?.name) ?? era.nameKey;
		final text = MenuFunctions.ScriptCB_getlocalizestr(key, LuaValue.flag(true));
		return text == null ? key : MenuFunctions.ScriptCB_ununicode(text);
	}
}

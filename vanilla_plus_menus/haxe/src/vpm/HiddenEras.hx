package vpm;

import menulib.LuaList;
import menulib.LuaMap;
import menulib.LuaValue;
import menulib.MenuFunctions;
import vpm.PatchMenus;

/** The "Eras to Show" setting. `HiddenMaps` does the hiding. **/
class HiddenEras {
	public static function has(era:PatchEra):Bool
		return letters().contains(era.letter);

	/** Whether a map has this era. **/
	public static function isIn(map:MapEntry, era:PatchEra):Bool
		return LuaValue.isTrue((cast map : LuaMap<LuaValue>)[era.key]);

	/** Whether this is the only one of `eras` that is still shown. **/
	public static function isLastShown(era:PatchEra, eras:Array<PatchEra>):Bool
		return !has(era) && !Lambda.exists(eras, other -> other != era && !has(other));

	/** Shows or hides an era. False if it could not be saved. **/
	public static function toggle(era:PatchEra):Bool {
		final hidden = letters();
		if (!hidden.remove(era.letter)) hidden.push(era.letter);
		return Settings.save(ErasHidden, hidden.join(","));
	}

	static function letters():Array<String>
		return (Settings.get(ErasHidden) ?? "").split(",").filter(letter -> letter != "");

	/** The eras that any map has, in the patch's order. **/
	public static function installed():Array<PatchEra>
		return [for (era in LuaList.of(cast PatchMenus.gMapEras)) if (firstMapWith(era) != null) (era : PatchEra)];

	static function firstMapWith(era:PatchEra):Null<MapEntry> {
		for (maps in [PatchMenus.sp_missionselect_listbox_contents, PatchMenus.mp_missionselect_listbox_contents])
			for (map in LuaList.of(cast maps)) if (isIn(map, era)) return map;
		return null;
	}

	/** As on its checkbox: the name a mod gave it on a map, or else the patch's. **/
	public static function nameOf(era:PatchEra):String {
		final key = changeOf(era)?.name ?? era.nameKey;
		final text = MenuFunctions.ScriptCB_getlocalizestr(key, LuaValue.flag(true));
		return text == null ? key : MenuFunctions.ScriptCB_ununicode(text);
	}

	/** The texture of its icon, if it has one. **/
	public static function iconOf(era:PatchEra):Null<String>
		return changeOf(era)?.icon ?? PatchMenus.custom_GetIcon2FromEra(era.letter);

	static function changeOf(era:PatchEra):Null<EraChange> {
		final changes:Null<LuaMap<EraChange>> = cast firstMapWith(era)?.change;
		return changes == null ? null : changes[era.key];
	}
}

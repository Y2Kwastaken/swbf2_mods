package vpm;

import vpm.PatchMenus;
import menulib.Hooks;
import menulib.LuaList;
import menulib.LuaMap;
import menulib.LuaValue;

/** Leaves the space maps and the eras you don't want out of Instant Action, and out of Create
	too if you like (the "Space Maps", "Eras to Show" and "Hide In" settings). The same as
	in Modern Shell UI.

	The patch fills the map list anew each time one of the two screens opens, from a list that
	this does not touch. It reads a map's eras and modes from the map's entry, so a copy of
	the entry without an era is all it takes to hide that. **/
class HiddenMaps {
	/** The maps that are not in the list that is there now. `Picks` still finds these, so
		that setups and the last playlist keep them. **/
	public static var hidden(default, null):Array<MapEntry> = [];

	public static function start():Void
		Hooks.after("missionlist_ExpandMaplist", filter);

	static function filter(forCreateGame:LuaValue):Void {
		hidden = [];
		final maps = PatchMenus.missionselect_listbox_contents;
		if (maps == null || LuaValue.isTrue(forCreateGame) && Settings.get(HideIn) != "both") return;
		final hideSpace = Settings.get(SpaceMaps) == "hide";
		final eras = [for (era in LuaList.of(cast PatchMenus.gMapEras)) (era : PatchEra)];
		final hiddenEras = eras.filter(HiddenEras.has);
		if (!hideSpace && hiddenEras.length == 0) return;

		final left = [];
		final shown = [];
		for (map in maps) {
			final had = eras.filter(era -> HiddenEras.isIn(map, era));
			final gone = had.filter(era -> hiddenEras.contains(era));
			final hasNoEra = gone.length > 0 && gone.length == had.length;
			if (hasNoEra || hideSpace && isSpace(map, eras)) left.push(map);
			else shown.push(gone.length == 0 ? map : without(map, gone));
		}
		if (shown.length == 0) return; // (the screen needs a map)
		hidden = left;
		PatchMenus.missionselect_listbox_contents = LuaList.from(shown);

		// the screen looks at the map that was picked last, which can now be past the end
		final layout = PatchMenus.ifs_mspc_MapList_layout;
		if (layout != null && layout.selected != null && layout.selected > shown.length) layout.selected = shown.length;
	}

	/** A copy: the entry itself is also the one in the list the patch fills this from, and
		often the one Create Game uses. **/
	static function without(map:MapEntry, eras:Array<PatchEra>):MapEntry {
		final copy = (cast map : LuaMap<LuaValue>).copy();
		for (era in eras) {
			copy[era.key] = null;
			for (mode in LuaList.of(cast PatchMenus.gMapModes)) copy[(mode : PatchMode).key + "_" + era.letter] = null;
		}
		return cast copy;
	}

	/** The game's own and Dark Times II's are all spa-something. Others are known by having
		a space mode and no conquest. **/
	static function isSpace(map:MapEntry, eras:Array<PatchEra>):Bool {
		if (map.luaFile == null) return false;
		if (StringTools.startsWith(map.luaFile, "spa")) return true;
		final fields:LuaMap<LuaValue> = cast map;
		function has(mode:String):Bool
			return Lambda.exists(eras, era -> LuaValue.isTrue(fields[mode + "_" + era.letter]));
		return (has("mode_assault") || has("mode_space")) && !has("mode_con");
	}
}

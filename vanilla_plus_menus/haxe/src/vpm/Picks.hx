package vpm;

import vpm.PatchMenus;
import bf2lib.LuaTools;
import menulib.LuaList;
import menulib.LuaValue;
import menulib.MenuFunctions;

/** The ticked modes and eras and the playlist of a map select screen, as one text:

	m=<mode>,<mode>;e=<era>,<era>;p=<map>/<map>

	with a map as Map:mapluafile:SideChar:Team1:Team2, each of them as `SafeText`. **/
class Picks {
	static inline final MODES = "m";
	static inline final ERAS = "e";
	static inline final PLAYLIST = "p";
	static inline final MAX_MAPS = 50;

	/** What is picked now. **/
	public static function read(screen:MapSelectScreen):String {
		final modes = [for (m in modesOf(screen)) if (LuaValue.isTrue(m.ticked) && m.key != null) SafeText.encode(m.key)];
		final eras = [
			for (era in PatchMenus.custom_BuildEraList(screen))
				if (LuaValue.isTrue(era.ticked) && era.key != null) SafeText.encode(era.key)
		];
		final maps = [
			for (entry in playlist())
				if (entry.map != null && !LuaValue.isTrue(entry.isRemoveAll))
					[entry.map, entry.luaFile, entry.side, team(entry.team1), team(entry.team2)].map(SafeText.encode).join(":")
		];
		return '$MODES=${modes.join(",")};$ERAS=${eras.join(",")};$PLAYLIST=${maps.join("/")}';
	}

	/** Puts picks back and says how many maps that were. Maps this screen does not have, for
		example because their addon is gone, are skipped. **/
	public static function restore(screen:MapSelectScreen, picks:Null<String>):{restored:Int, skipped:Int} {
		if (picks == null || picks == "") return {restored: 0, skipped: 0};
		final parts = new Map<String, String>();
		for (part in picks.split(";")) parts[part.substr(0, part.indexOf("="))] = part.substr(part.indexOf("=") + 1);

		final modes = keysIn(parts[MODES]);
		for (mode in modesOf(screen)) {
			final ticked = modes.contains(mode.key);
			mode.ticked = LuaValue.flag(ticked);
			if (mode.checkbox != null) mode.checkbox.setTexture(checkbox(ticked));
		}
		final eras = keysIn(parts[ERAS]);
		for (era in PatchMenus.custom_BuildEraList(screen)) {
			final ticked = eras.contains(era.key);
			if (era.setTicked != null) era.setTicked(LuaValue.flag(ticked));
			if (era.box != null && era.box.checkbox != null) era.box.checkbox.setTexture(checkbox(ticked));
		}

		final known = new Map<String, MapEntry>();
		final all:LuaList<MapEntry> = LuaList.of(cast PatchMenus.missionselect_listbox_contents);
		for (map in all)
			if (map.luaFile != null) known[map.luaFile] = map;
		for (map in HiddenMaps.hidden) known[map.luaFile] = map;

		final max = screen.maxMaps ?? MAX_MAPS;
		final maps = [];
		var skipped = 0;
		for (text in pieces(parts[PLAYLIST], "/")) {
			final entry = text.split(":").map(SafeText.decode);
			final map = known[entry[1]];
			if (map == null || entry[0] == "" || maps.length >= max) {
				skipped++;
				continue;
			}
			maps.push(LuaTools.plain({
				Map: entry[0],
				mapluafile: map.luaFile,
				dnldable: map.dnldable,
				change: map.change,
				Side: 1,
				SideChar: orNull(entry[2]),
				Team1: orNull(entry[3]),
				Team2: orNull(entry[4]),
			}));
		}
		show(screen, cast LuaList.from(maps));
		return {restored: maps.length, skipped: skipped};
	}

	/** The playlist, empty if there is none. **/
	public static inline function playlist():LuaList<PlaylistEntry>
		return LuaList.of(cast PatchMenus.gPickedMapList);

	static function show(screen:MapSelectScreen, maps:LuaList<PlaylistEntry>):Void {
		PatchMenus.gPickedMapList = maps;
		final layout = PatchMenus.ifs_mspc_PlayList_layout;
		if (layout == null) return;
		layout.firstShown = 1;
		layout.selected = maps.length > 0 ? maps.length : null;
		layout.cursor = null;
		if (screen.playlistBox != null) MenuFunctions.ListManager_fnFillContents(screen.playlistBox, cast maps, layout);
	}

	// (a map's script can have put something else there)
	static function team(name:Null<String>):Null<String>
		return Std.isOfType(name, String) ? name : null;

	static inline function modesOf(screen:MapSelectScreen):LuaList<ModeBox>
		return LuaList.of(screen.modeBox);

	static function keysIn(part:Null<String>):Array<String>
		return pieces(part, ",").map(SafeText.decode);

	static function pieces(part:Null<String>, between:String):Array<String>
		return part == null ? [] : part.split(between).filter(piece -> piece != "");

	static inline function checkbox(ticked:Bool):String
		return ticked ? "check_yes" : "check_no";

	static inline function orNull(text:Null<String>):Null<String>
		return text == "" ? null : text;
}

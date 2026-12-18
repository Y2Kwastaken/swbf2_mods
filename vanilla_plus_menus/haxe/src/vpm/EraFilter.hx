package vpm;

import vpm.PatchMenus;
import menulib.Hooks;
import menulib.LuaValue;

/** With several maps picked, the patch shows every era it knows, under its own names (Dark
	Times as "123 Clone Wars"). This hides and unticks the ones no picked map has, and
	names the rest after the first picked map that has them, as with one map. **/
class EraFilter {
	public static function start():Void {
		Hooks.after("custom_ShowHideEra", filter);
		Hooks.after("custom_ShowHideEra", CheckLists.layout);
	}

	static function filter(screen:MapSelectScreen):Void {
		final maps = PatchMenus.missionselect_listbox_contents;
		if (maps == null) return;
		final picked = [for (m in maps) if (LuaValue.isTrue(m.selected) && m.luaFile != null) m];
		if (picked.length < 2) return;

		final firstWith = new Map<String, MapEntry>();
		var known = false;
		for (map in picked)
			for (era in PatchMenus.missionlist_ExpandEralist(map.luaFile))
				if (era.key != null && !LuaValue.isTrue(era.isWildcard) && !firstWith.exists(era.key)) {
					firstWith[era.key] = map;
					known = true;
				}
		if (!known) return; // leave the patch's list

		var shown = 0;
		for (era in PatchMenus.custom_BuildEraList(screen)) {
			final box = era.box;
			if (box == null || era.key == null || !box.visible) continue;
			final map = firstWith[era.key];
			if (map != null) {
				PatchMenus.custom_UpdateEraFields(box, map, era.key, false);
				final top = PatchMenus.custom_location_era_y;
				if (screen.wide == null && top != null) box.moveTo(box.x, top + 16 * shown);
				shown++;
			} else {
				box.visible = false;
				if (era.setTicked != null) era.setTicked(LuaValue.flag(false));
				era.ticked = LuaValue.flag(false);
				box.checkbox.setTexture("check_no");
			}
		}
	}
}

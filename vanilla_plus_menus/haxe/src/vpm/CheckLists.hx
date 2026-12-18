package vpm;

import menulib.Element;
import menulib.Hooks;
import menulib.LuaList;
import vpm.PatchMenus;

/** The Mode and Era checkboxes in their frames. However many a map has, they fit: the lines
	move closer together. **/
class CheckLists {
	// in a checkbox: where its box starts, and how far down its middle is
	static inline final BOX_X = 11;

	static inline final MODE_MIDDLE = 27;
	static inline final ERA_MIDDLE = 30;

	public static function start():Void {
		Hooks.after("custom_ShowHideGameModes", layout);
		Hooks.after("custom_ShowHideGameModesMulti", layout);
		Hooks.after("ifs_missionselect_pcMulti_fnShowHostOptionButton", SettingTabs.layout);
	}

	public static function layout(screen:MapSelectScreen):Void {
		final wide = screen.wide;
		if (wide == null) return;
		final modes:LuaList<ModeBox> = LuaList.of(screen.modeBox);
		stack([for (mode in modes) if (mode != null && mode.visible) {box: mode, checkbox: mode.checkbox}],
			wide.modeX - screen.modeBox.x, wide.modeTop - screen.modeBox.y - MODE_MIDDLE, wide.modeBottom - wide.modeTop, wide.width);
		stack([
			for (era in PatchMenus.custom_BuildEraList(screen))
				if (era.box != null && era.box.visible) {box: era.box, checkbox: era.box.checkbox}
		], wide.eraX, wide.eraTop - ERA_MIDDLE, wide.eraBottom - wide.eraTop, wide.width);
	}

	static function stack(checks:Array<{box:Element, checkbox:Null<Element>}>, x:Float, top:Float, height:Float, width:Float):Void {
		final step = Math.min(Places.h(MapSelectPlaces.CHECK_STEP), height / Math.max(1, checks.length));
		for (i => check in checks) {
			check.box.moveTo(x - BOX_X, top + (i + 0.5) * step);
			if (check.checkbox != null) check.checkbox.setClickArea(1, 1, width, 14);
		}
	}
}

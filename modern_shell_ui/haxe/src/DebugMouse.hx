import PatchMenus;
import menulib.Button;
import menulib.Element;
import menulib.LuaList;
import menulib.LuaValue;
import menulib.Log;
import menulib.Screen;

/** With debug=1 in the settings file, the map select screens log where the mouse is, what it
	is on, and once where the click area of each button really is. **/
class DebugMouse {
	static inline final STEP = 4;
	static inline final WIDTH = 1920;
	static inline final HEIGHT = 1080;

	public static function start(screen:MapSelectScreen):Void {
		if (Settings.get(Debug) != "1") return;
		var moves = 0;
		var frames = 0;
		var last:Null<String> = null;

		final mouse:ScreenWithMouse = cast screen;
		final own = mouse.onMouse ?? Engine.gIFShellScreenTemplate_fnHandleMouse;
		mouse.onMouse = (self, x, y) -> {
			if (moves++ % 60 == 0) Log.print('bfm mouse $x $y');
			return own(self, x, y);
		};
		screen.onUpdate((screen:MapSelectScreen, _) -> {
			if (screen.currentButton != last) {
				last = screen.currentButton;
				Log.print('bfm hot: $last');
			}
			if (++frames == 30) logClickAreas(screen);
		});
	}

	static function logClickAreas(screen:MapSelectScreen):Void {
		final areas = new Map<String, Null<Handle>>();
		for (name in ["add_btn", "select_btn", "remove_btn", "remove_all_btn", "up_btn", "down_btn", "launch_btn", "bfm_setup_save", "bfm_setup_load"])
			areas[name] = screen.buttons?.get(name)?.label?.handle;
		for (tab in PatchMenus.gPCMultiPlayerSettingsTabsLayout) areas["set:" + tab.tag] = labelOf(screen.settingTabs?.get(tab.tag));
		final modes:LuaList<ModeBox> = LuaList.of(screen.modeBox);
		for (mode in modes) areas['mode ${mode.key}'] = mode.checkbox?.handle;
		for (era in PatchMenus.custom_BuildEraList(screen)) areas['era ${era.key}'] = era.box?.checkbox?.handle;
		areas["source"] = screen.source?.label?.handle;
		for (name => handle in areas) if (handle != null) logClickArea(name, handle);
	}

	static function labelOf(tab:Null<Element>):Null<Handle>
		return (cast tab : Null<Button>)?.label?.handle;

	/** Tries the whole screen (in its pixels), as there is no function that tells. **/
	static function logClickArea(name:String, handle:Handle):Void {
		var left = WIDTH, right = -1, top = HEIGHT, bottom = -1;
		for (column in 0...Std.int(WIDTH / STEP) + 1)
			for (row in 0...Std.int(HEIGHT / STEP) + 1) {
				final x = column * STEP;
				final y = row * STEP;
				if (!LuaValue.isTrue(Engine.ScriptCB_IFObj_MouseOver(handle, x, y))) continue;
				if (x < left) left = x;
				if (x > right) right = x;
				if (y < top) top = y;
				if (y > bottom) bottom = y;
			}
		if (right >= 0) Log.print('bfm hotspot $name x $left..$right y $top..$bottom');
	}
}

private extern class ScreenWithMouse extends Screen {
	@:native("HandleMouse") var onMouse:Null<(Screen, Float, Float) -> LuaValue>;
}

@:native("_G")
private extern class Engine {
	static function gIFShellScreenTemplate_fnHandleMouse(screen:Screen, x:Float, y:Float):LuaValue;
	static function ScriptCB_IFObj_MouseOver(handle:Handle, x:Float, y:Float):LuaValue;
}

package vpm;

import menulib.Button;
import menulib.Call;
import menulib.Hooks;
import menulib.LuaValue;
import menulib.Text;

/** The game's push buttons: all with a click area that fits, and those of the wide map select
	screens in other sizes. **/
class MapSelectButtons {
	static inline final LAUNCH = "Launch";

	/** The game draws a button this much wider than it says. **/
	public static inline final EDGES = 16;

	static final widths = [
		"_select_all" => MapSelectPlaces.MAP_BUTTON_WIDTH, "_map_add" => MapSelectPlaces.MAP_BUTTON_WIDTH,
		"_map_remove" => MapSelectPlaces.REMOVE_WIDTH, "_map_remove_all" => MapSelectPlaces.REMOVE_ALL_WIDTH,
	];

	/** Call this again before each script that makes buttons: the function that makes them can
		be new. **/
	public static function start():Void
		Hooks.around("NewPCIFButton", make);

	static function make(call:Call):Null<() -> Void> {
		if (!call.arguments.isTable(0)) return null;
		final options:ButtonTable = call.arguments[0];
		if (options.tag != null && MapSelect.isBeingMade()) {
			final width = widths[options.tag];
			if (width != null) {
				options.width = Places.w(width) - EDGES;
				if (width < MapSelectPlaces.MAP_BUTTON_WIDTH) options.font = Tiny;
			}
			if (options.tag == LAUNCH) {
				options.width = Places.w(MapSelectPlaces.PLAYLIST_WIDTH);
				options.height = Places.h(MapSelectPlaces.LAUNCH_HEIGHT);
				options.font = Large;
				options.align = Center;
				options.hasNoBackground = LuaValue.flag(true); // `MapSelect` puts pictures behind it
				options.depth = 200;
				options.clickX = options.width * 0.5;
				options.clickY = options.height * 0.5;
				options.clickWidth = options.width;
				options.clickHeight = options.height;
			}
		}
		if (options.clickX != null || options.clickY != null || options.clickWidth != null || options.clickHeight != null) return null;
		return () -> {
			final button:Null<Button> = call.results[0];
			if (button != null) button.fitClickArea();
		};
	}
}

/** What the game's scripts give `NewPCIFButton`. **/
private extern class ButtonTable {
	final tag:Null<String>;
	@:native("btnw") var width:Float;
	@:native("btnh") var height:Float;
	var font:Font;
	@:native("halign") var align:Align;
	@:native("nocreatebackground") var hasNoBackground:LuaValue;
	@:native("ZPos") var depth:Int;
	@:native("hotspot_x") var clickX:Null<Float>;
	@:native("hotspot_y") var clickY:Null<Float>;
	@:native("hotspot_width") var clickWidth:Null<Float>;
	@:native("hotspot_height") var clickHeight:Null<Float>;
}

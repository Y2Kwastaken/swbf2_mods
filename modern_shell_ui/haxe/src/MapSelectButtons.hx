import menulib.Button;
import menulib.Call;
import menulib.Hooks;
import menulib.LuaValue;
import menulib.Text;

/** The game's push buttons: all with a click area that fits, and those of the wide map select
	screens in other sizes. **/
class MapSelectButtons {
	public static inline final LAUNCH = "Launch";

	/** Widths of the two that go next to each other under the playlist. **/
	static final widths = ["_map_remove" => 84, "_map_remove_all" => 96];

	/** Call this again before each script that makes buttons: the function that makes them can
		be new. **/
	public static function start():Void
		Hooks.around("NewPCIFButton", make);

	static function make(call:Call):Null<() -> Void> {
		if (!call.arguments.isTable(0)) return null;
		final options:ButtonTable = call.arguments[0];
		if (options.tag != null && MapSelect.isBeingMade()) {
			if (widths.exists(options.tag)) options.width = widths[options.tag];
			if (options.tag == LAUNCH) {
				options.width = MapSelectPlaces.PANEL_WIDTH;
				options.height = MapSelectPlaces.LAUNCH_HEIGHT;
				options.font = Medium;
				options.align = Center;
				options.hasNoBackground = LuaValue.flag(true); // `MapSelect` puts a picture behind it
				options.depth = 200;
				options.clickX = MapSelectPlaces.PANEL_WIDTH * 0.5;
				options.clickY = MapSelectPlaces.LAUNCH_HEIGHT * 0.5;
				options.clickWidth = MapSelectPlaces.PANEL_WIDTH;
				options.clickHeight = MapSelectPlaces.LAUNCH_HEIGHT;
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

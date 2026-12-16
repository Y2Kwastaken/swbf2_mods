import bf2lib.LuaTools;
import menulib.Hooks;
import menulib.Image;
import menulib.LuaValue;
import menulib.MenuFunctions;
import menulib.Screen;

/** The plain dark background behind all menus (or the game's own, see `Setting.Background`). **/
class Background {
	static inline final OURS = "bfm_bg";
	static inline final DIM = 0.55;

	/** All screens get theirs from one function, when they are made or from a loading screen. **/
	public static function start():Void
		Hooks.around("ifelem_shellscreen_fnAddBackground", call -> {
			if (Settings.get(Setting.Background) == "original" && call.arguments.length > 1 && call.arguments[1] != null) return null;
			final after = Widescreen.fullWidth(call.arguments[0]);
			call.arguments[1] = OURS;
			return after;
		});

	/** The game's own pictures are too bright to read on: this puts a dark layer over them.
		For before a screen is added. **/
	public static function dim(screen:ScreenWithBackground):Void {
		if (screen.background == null || screen.background.texture == OURS || screen.dimLayer != null) return;
		final size = MenuFunctions.ScriptCB_GetScreenInfo();
		screen.dimLayer = MenuFunctions.NewIFImage(LuaTools.plain({
			UseSafezone: 0,
			ZPos: 250, // the background is at 255
			ScreenRelativeX: 0.5,
			ScreenRelativeY: 0.5,
			localpos_l: -size.width,
			localpos_t: -size.height / 2,
			localpos_r: size.width,
			localpos_b: size.height / 2,
			uvs_b: size.textureBottom,
			texture: "bfm_dim",
			alpha: DIM,
			inert: LuaValue.flag(true),
		}));
	}
}

extern class ScreenWithBackground extends Screen {
	@:native("bg") final background:Null<Image>;

	/** Ours. **/
	@:native("bfmenu_dim") var dimLayer:Null<Image>;
}

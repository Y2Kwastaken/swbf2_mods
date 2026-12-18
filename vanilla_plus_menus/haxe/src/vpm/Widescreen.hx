package vpm;

import menulib.Call;
import menulib.Hooks;
import menulib.Log;
import menulib.LuaValue;
import menulib.MenuFunctions;
import menulib.Screen;

/** Menus as wide as the screen.

	The game draws its menus in a 4:3 box: scripts lay out 800x600 and the engine scales that
	up. Started with "/resolution 1920 1080" they get the whole screen, but then scripts have
	to count in pixels and nothing is scaled, so everything comes out tiny and half in place.

	In that case all scripts get a screen that is 600 tall and as wide as it should be (1067 at
	16:9). Positions and sizes are scaled where they go to the engine, and back where they come
	from it. The mouse goes from the engine through the scripts to the engine and needs nothing.

	Many screens, the 1.3 patch's most of all, still come apart when they are wider: they count
	from the left edge and from the screen's width at the same time. So a screen is made as if
	the whole were 800 wide, and put in the middle (it is "compatible"). Only the background and
	the bars at the top go over the full width.

	In the normal 4:3 mode nothing of this happens. (The same approach as Modern Shell UI's.) **/
class Widescreen {
	static inline final WIDTH = 800;
	static inline final HEIGHT = 600;

	/** The scripts of screens that look right at full width. **/
	static final fullWidthScripts = ["ifs_login"];

	/** How many pixels one menu unit is, or 1 in 4:3. **/
	public static var scale(default, null) = 1.0;

	/** How much room there is left and right of the 4:3 part, in menu units. **/
	public static var margin(default, null) = 0.0;

	/** The script that is running, in lower case. **/
	public static var script(default, null) = "";

	/** Whether what that script makes is for 800 wide. **/
	public static var isScriptCompatible(default, null) = false;

	/** Whether what is made right now is for 800 wide. **/
	static var isCompatible = false;

	/** The 4:3 part's width and left edge, as parts of the screen. **/
	static var part = 1.0;

	static var partLeft = 0.0;

	public static inline function isOn():Bool
		return scale > 1;

	public static function start():Void {
		final screen = MenuFunctions.ScriptCB_GetScreenInfo();
		if (!(screen.height > HEIGHT + 30)) return;
		scale = screen.height / HEIGHT;
		final width = screen.width / scale;
		part = WIDTH / width;
		partLeft = (1 - part) / 2;
		margin = (width - WIDTH) / 2;

		scaleArguments("ScriptCB_IFObj_SetPos", 2); // (not z)
		scaleArguments("ScriptCB_IFObj_CreateHotSpot", 4);
		scaleArguments("ScriptCB_IFText_SetTextBox", 2);
		scaleArguments("ScriptCB_IFText_SetTextScale", 2);
		scaleArguments("ScriptCB_IFText_SetLeading", 1);
		scaleArguments("ScriptCB_IFImage_SetRect", 4);
		scaleArguments("ScriptCB_IFBorder_SetRect", 6);
		scaleArguments("ScriptCB_IFFlashyText_SetBackgroundSize", 4);
		Hooks.around("ScriptCB_IFFlashyText_Setup", call -> {
			scaleArgument(call, 2); // its width
			scaleArgument(call, 4); // and tail
			return null;
		});
		scaleResults("ScriptCB_IFText_GetTextExtent", 2);
		scaleResults("ScriptCB_IFText_GetDisplayRect", 4);
		// (not ScriptCB_IFObj_MouseOver: it says where in the element the mouse is, from 0 to 1)
		Hooks.around("ScriptCB_GetScreenInfo", screenInfo);
		Hooks.around("ScriptCB_GetSafeScreenInfo", call -> JoinPage.safeWidth(call) ?? screenInfo(call));
		Hooks.around("AddIFObjectBase", moveToPart);
		Hooks.around("ScriptCB_DoFile", runScript);
		Hooks.around("ScriptCB_IFText_SetFont", scaleNewText);
		hookTitle();
		Log.print('vanilla_plus_menus: widescreen menus, scale $scale');
	}

	/** Call this for each screen before it is added, and what it gives you after. **/
	public static function prepare(screen:PreparedScreen):() -> Void {
		final before = isCompatible;
		if (isOn()) {
			if (isScriptCompatible) screen.isCompatible = LuaValue.flag(true);
			// (screens also lay out things when they open)
			screen.onOpening((screen:PreparedScreen) -> isCompatible = LuaValue.isTrue(screen.isCompatible));
			isCompatible = LuaValue.isTrue(screen.isCompatible);
		}
		return () -> isCompatible = before;
	}

	/** The last step before a screen is added: parts that count from the top left of the screen
		have to count from the 4:3 part's. **/
	public static function place(screen:Screen):Void {
		if (!isCompatible) return;
		for (element in Part.of(screen)) {
			if (element.screenX != null || LuaValue.isTrue(element.isFullWidth) || element.type == "screen") continue;
			element.screenX = partLeft;
			if (element.screenY == null) element.screenY = 0;
			element.isFullWidth = LuaValue.flag(true); // it is in place now
		}
	}

	/** Makes a screen of ours, for the full width, in the middle of one of the game's scripts. **/
	public static function makeOwn(make:() -> Void):Void {
		final before = {script: isScriptCompatible, now: isCompatible};
		isScriptCompatible = false;
		isCompatible = false;
		Hooks.attempt("making our screen", make);
		isScriptCompatible = before.script;
		isCompatible = before.now;
	}

	/** What is made until you call the function this gives you is for the full width. **/
	public static function atFullWidth():() -> Void {
		final before = isCompatible;
		isCompatible = false;
		return () -> isCompatible = before;
	}

	/** What a function adds to a screen goes over the full width: for a hook around it. **/
	public static function fullWidth(screen:Null<Screen>):Null<() -> Void> {
		if (!isOn() || screen == null) return null;
		final before = Part.of(screen);
		final restore = atFullWidth();
		return () -> {
			restore();
			for (name => element in Part.of(screen)) if (before[name] != element) element.isFullWidth = LuaValue.flag(true);
		};
	}

	static function scaleArgument(call:Call, index:Int):Void {
		final arguments = call.arguments;
		// they are given the element first when it is on screen already
		final i = arguments.length > 0 && arguments[0] != null && !arguments.isNumber(0) ? index + 1 : index;
		if (i < arguments.length && arguments.isNumber(i)) arguments[i] = arguments[i] * scale;
	}

	static function scaleArguments(name:String, count:Int):Void
		Hooks.around(name, call -> {
			for (i in 0...count) scaleArgument(call, i);
			return null;
		});

	static function scaleResults(name:String, count:Int):Void
		Hooks.around(name, call -> () -> for (i in 0...count) unscaleResult(call, i));

	static function unscaleResult(call:Call, index:Int):Void
		if (call.results.isNumber(index)) call.results[index] = call.results[index] / scale;

	static function screenInfo(call:Call):Null<() -> Void>
		return () -> {
			unscaleResult(call, 0);
			unscaleResult(call, 1);
			if (isCompatible && call.results.isNumber(0)) call.results[0] = call.results[0] * part;
		};

	/** Elements count from a part of the screen: for a compatible one, of its 4:3 part. **/
	static function moveToPart(call:Call):Null<() -> Void> {
		final element:Part = call.arguments[0];
		final x = element.screenX;
		if (!isCompatible || x == null || LuaValue.isTrue(element.isFullWidth)) return null;
		// (a strip from the left edge, like the bars of Galactic Conquest, goes all the way)
		final isStrip = x == 0 && (element.type == "image" || element.type == "border")
			&& (element.right ?? 0) - (element.left ?? 0) >= WIDTH - 10;
		if (isStrip) return null;
		element.screenX = 0.5 + (x - 0.5) * part;
		return () -> if (element.screenX != null) element.screenX = x;
	}

	static function runScript(call:Call):() -> Void {
		// (made by scripts that can run after this one)
		hookTitle();
		MapSelectButtons.start();

		final before = {script: isScriptCompatible, now: isCompatible};
		final scriptBefore = script;
		final name:Null<String> = call.arguments.length > 0 && call.arguments.isText(0) ? call.arguments[0] : null;
		if (name != null) {
			script = name.toLowerCase();
			if (StringTools.startsWith(script, "ifs_")) isScriptCompatible = !fullWidthScripts.contains(script);
		}
		isCompatible = isScriptCompatible;
		return () -> {
			script = scriptBefore;
			isScriptCompatible = before.script;
			isCompatible = before.now;
			if (name == "popup_prompt") Hooks.attempt("making the pop-ups", SetupButtons.makePopups);
		};
	}

	/** Text starts out at scale 1, and this is the first that is called for a new one. **/
	static function scaleNewText(call:Call):() -> Void
		return () -> {
			final isNew = call.arguments.length == 0 || call.arguments[0] == null || call.arguments.isText(0);
			if (isNew) ScaledText.ScriptCB_IFText_SetTextScale(1, 1); // (which is hooked above)
		};

	static function hookTitle():Void
		Hooks.around("AddPCTitleText", titleText);

	/** The line with the player's name is as high as our tabs: it goes out of sight. **/
	static function titleText(call:Call):Null<() -> Void> {
		final screen:Null<TitledScreen> = call.arguments[0];
		final restore = fullWidth(screen);
		if (restore == null) return null;
		return () -> {
			restore();
			for (line in [screen.profileLine, screen.gameLine]) if (line != null) line.y = -3000;
		};
	}
}

extern class PreparedScreen extends Screen {
	/** Ours. **/
	@:native("vpm_compat") var isCompatible:LuaValue;
}

private extern class TitledScreen extends Screen {
	@:native("PCTitleText_Profile") final profileLine:Null<Part>;
	@:native("PCTitleText_Title") final gameLine:Null<Part>;
}

@:native("_G")
private extern class ScaledText {
	static function ScriptCB_IFText_SetTextScale(x:Float, y:Float):Void;
}

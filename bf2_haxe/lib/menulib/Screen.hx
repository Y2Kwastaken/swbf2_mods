package menulib;

import bf2lib.Hooks;
import bf2lib.LuaTools;

/** A menu screen. Its parts are variables of it: extend this class to name them.

	When one of the game's screens is added, the game replaces all of them with copies. So in
	these functions use the parts of the `screen` you are given, not ones you kept from
	building it. **/
extern class Screen extends Element {
	/** A new screen: put things in its `center`, and then `add` it. **/
	static extern inline function create(o:ScreenOptions):Screen
		return ScreenMaker.make(o);

	/** Adds it to the game. `name` has to be one that no other screen has; it is also what a
		tab needs to open it. **/
	extern inline function add(name:String):Void
		ScreenMaker.add(this, name);

	/** Shows a screen. **/
	static extern inline function open(name:ScreenName):Void
		MenuFunctions.ScriptCB_SetIFScreen(name);

	/** What goes around the middle of the screen. The buttons must be in here. **/
	@:native("buttons") final center:Group;

	/** The tag of the button under the mouse. **/
	@:native("CurButton") var currentButton:Null<String>;

	final acceptSound:Null<String>;

	@:native("Enter") private var enter:Null<(Screen, LuaValue, LuaValue) -> LuaValue>;
	@:native("Exit") private var exit:Null<(Screen, LuaValue, LuaValue) -> LuaValue>;
	@:native("Update") private var update:Null<(Screen, Float) -> LuaValue>;
	@:native("Input_Accept") private var accept:Null<(Screen, LuaValue, LuaValue) -> LuaValue>;
	@:native("Input_Back") private var back:Null<Screen->Void>;
	@:native("Input_KeyDown") private var key:Null<(Screen, Int, LuaValue, LuaValue) -> LuaValue>;
	@:native("Input_GeneralLeft") private var left:Null<Screen->Void>;
	@:native("Input_GeneralRight") private var right:Null<Screen->Void>;

	/** The same as clicking the button with this tag. **/
	extern inline function click(tag:Null<String>):Void
		ScreenEvents.click(this, tag);

	/** Runs `run(screen)` just before the screen opens. **/
	extern inline function onOpening<S:Screen>(run:(screen:S) -> Void):Void
		ScreenEvents.onOpening(this, cast run);

	/** Runs `run(screen, forward)` after the screen has opened. `forward` is false when the
		player came back to it from a later screen. **/
	extern inline function onEnter<S:Screen>(run:(screen:S, forward:Bool) -> Void):Void
		ScreenEvents.onEnter(this, cast run);

	/** Runs `run(screen)` just before the screen closes. **/
	extern inline function onExit<S:Screen>(run:(screen:S) -> Void):Void
		ScreenEvents.onExit(this, cast run);

	/** Runs `run(screen, seconds)` every frame, with the time since the last one. **/
	extern inline function onUpdate<S:Screen>(run:(screen:S, seconds:Float) -> Void):Void
		ScreenEvents.onUpdate(this, cast run);

	/** Runs `run(screen, tag)` when something is clicked, before the screen's own code. Give
		back true if the click was for you: the screen then does nothing with it. **/
	extern inline function onClick<S:Screen>(run:(screen:S, tag:Null<String>) -> Bool):Void
		ScreenEvents.onClick(this, cast run);

	/** Runs `run(screen, key)` when a key is pressed, before the screen's own code. Letters
		and digits have their character's code, the others are in `Key`. Give back true if it
		was for you. **/
	extern inline function onKey<S:Screen>(run:(screen:S, key:Int) -> Bool):Void
		ScreenEvents.onKey(this, cast run);

	/** Runs `run(screen, step)` for the left (-1) and right (1) arrow keys, instead of what
		they do otherwise. **/
	extern inline function onLeftRight<S:Screen>(run:(screen:S, step:Int) -> Void):Void
		ScreenEvents.onLeftRight(this, cast run);
}

typedef ScreenOptions = {
	/** Which of the tabs at the top it belongs to. **/
	var section:Section;

	/** The second row of tabs, such as `MenuFunctions.gPCOptionsTabsLayout`. **/
	var tabs:LuaList<Dynamic>;

	/** The tag of its own tab in there, if it has one. **/
	var ?tab:String;

	/** The picture behind it, by its texture. **/
	var ?background:String;

	/** Runs each time the screen is about to open: for what the game has to know first. For
		everything else there is `onEnter`. **/
	var ?opening:() -> Void;
}

/** Keys for `Screen.onKey`. **/
enum abstract Key(Int) to Int {
	var Tab = 9;
	var Enter = 13;
	var Escape = 27;
	var Space = 32;
}

/** The game's own tabs at the top. **/
enum abstract Section(String) {
	var Singleplayer = "_tab_single";
	var Multiplayer = "_tab_multi";
	var Options = "_tab_options";
}

@:access(menulib.Screen)
@:allow(menulib.Screen)
private class ScreenMaker {
	static inline final SECOND_ROW = 1;

	static function make(o:ScreenOptions):Screen {
		final screen = MenuFunctions.NewIFShellScreen(LuaTools.plain({
			bg_texture: o.background ?? "iface_bg_1",
			music: "shell_soundtrack",
			bNohelptext_backPC: 1,
			buttons: Group.at(0.5, 0.5),
		}));
		final sections = MenuFunctions.gPCMainTabsLayout;
		screen.enter = (self, forward, _) -> {
			MenuFunctions.UpdatePCTitleText(self);
			MenuFunctions.gCurEditbox = null; // the last screen can leave its text box in use
			if (o.opening != null) Hooks.attempt("opening", o.opening);
			MenuFunctions.ifelem_tabmanager_SetSelected(self, sections, cast o.section);
			MenuFunctions.ifelem_tabmanager_SetSelected(self, o.tabs, o.tab ?? "", SECOND_ROW);
			MenuFunctions.gIFShellScreenTemplate_fnEnter(self, forward);
			MenuFunctions.SetCurButton(self.currentButton);
			return null;
		};
		screen.exit = (self, forward, _) -> {
			MenuFunctions.gIFShellScreenTemplate_fnLeave(self, forward);
			return null;
		};
		screen.accept = (self, _, _) -> {
			if (!LuaValue.isTrue(MenuFunctions.ifelem_tabmanager_HandleInputAccept(self, sections))
				&& !LuaValue.isTrue(MenuFunctions.ifelem_tabmanager_HandleInputAccept(self, o.tabs, SECOND_ROW)))
				MenuFunctions.gShellScreen_fnDefaultInputAccept(self);
			return null;
		};
		screen.back = _ -> {}; // the tabs are the way out
		MenuFunctions.AddPCTitleText(screen);
		MenuFunctions.ifelem_tabmanager_Create(screen, sections, o.tabs);
		return screen;
	}

	static function add(screen:Screen, name:String):Void {
		untyped __lua__("_G[{0}] = {1}", name, screen); // the game finds it by its name
		MenuFunctions.AddIFScreen(screen, name);
	}
}

// In each of these an error in `run` goes to the log, and the screen carries on.
@:access(menulib.Screen)
@:allow(menulib.Screen)
private class ScreenEvents {
	static function click(screen:Screen, tag:Null<String>):Void {
		screen.currentButton = tag;
		if (screen.accept != null) screen.accept(screen, null, null);
	}

	static function onOpening(screen:Screen, run:Screen->Void):Void {
		final own = screen.enter;
		screen.enter = (self, forward, other) -> {
			Hooks.attempt("opening", () -> run(self));
			return own == null ? null : own(self, forward, other);
		};
	}

	static function onEnter(screen:Screen, run:(Screen, Bool) -> Void):Void {
		final own = screen.enter;
		screen.enter = (self, forward, other) -> {
			final result = own == null ? null : own(self, forward, other);
			Hooks.attempt("Enter", () -> run(self, LuaValue.isTrue(forward)));
			return result;
		};
	}

	static function onExit(screen:Screen, run:Screen->Void):Void {
		final own = screen.exit;
		screen.exit = (self, forward, other) -> {
			Hooks.attempt("Exit", () -> run(self));
			return own == null ? null : own(self, forward, other);
		};
	}

	static function onUpdate(screen:Screen, run:(Screen, Float) -> Void):Void {
		final own = screen.update;
		screen.update = (self, seconds) -> {
			final result = own == null ? null : own(self, seconds);
			Hooks.attempt("Update", () -> run(self, seconds ?? 0));
			return result;
		};
	}

	static function onLeftRight(screen:Screen, run:(Screen, Int) -> Void):Void {
		screen.left = self -> Hooks.attempt("left", () -> run(self, -1));
		screen.right = self -> Hooks.attempt("right", () -> run(self, 1));
	}

	static function onKey(screen:Screen, run:(Screen, Int) -> Bool):Void {
		final own = screen.key;
		screen.key = (self, key, a, b) -> {
			var handled = true;
			Hooks.attempt("key", () -> handled = run(self, key));
			return handled || own == null ? null : own(self, key, a, b);
		};
	}

	static function onClick(screen:Screen, run:(Screen, Null<String>) -> Bool):Void {
		final own = screen.accept;
		screen.accept = (self, a, b) -> {
			var handled = true;
			Hooks.attempt("click", () -> handled = run(self, self.currentButton));
			return handled || own == null ? null : own(self, a, b);
		};
	}
}

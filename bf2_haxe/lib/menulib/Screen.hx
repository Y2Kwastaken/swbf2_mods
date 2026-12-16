package menulib;

/** A menu screen. Its parts are variables of it: extend this class to name them.

	When a screen is added the game replaces all of them with copies. So in these functions
	use the parts of the `screen` you are given, not ones you kept from building it. **/
extern class Screen extends Element {
	/** The tag of the button under the mouse. **/
	@:native("CurButton") var currentButton:Null<String>;

	final acceptSound:Null<String>;

	@:native("Enter") private var enter:Null<(Screen, LuaValue, LuaValue) -> LuaValue>;
	@:native("Exit") private var exit:Null<(Screen, LuaValue, LuaValue) -> LuaValue>;
	@:native("Update") private var update:Null<(Screen, Float) -> LuaValue>;
	@:native("Input_Accept") private var accept:Null<(Screen, LuaValue, LuaValue) -> LuaValue>;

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
}

// In each of these an error in `run` goes to the log, and the screen carries on.
@:access(menulib.Screen)
@:allow(menulib.Screen)
private class ScreenEvents {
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

	static function onClick(screen:Screen, run:(Screen, Null<String>) -> Bool):Void {
		final own = screen.accept;
		screen.accept = (self, a, b) -> {
			var handled = true;
			Hooks.attempt("click", () -> handled = run(self, self.currentButton));
			return handled || own == null ? null : own(self, a, b);
		};
	}
}

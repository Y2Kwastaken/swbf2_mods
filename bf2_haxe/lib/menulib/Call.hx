package menulib;

/** One call of a function that is hooked with `Hooks.around`. **/
@:keep class Call {
	/** What the function was given. Change it to give the function something else. **/
	public final arguments:LuaValues;

	/** What it gave back, which you can change too. Empty until it has run. **/
	public var results(default, null):LuaValues;

	@:allow(menulib.Hooks) final after:Array<() -> Void> = [];
	var skipped = false;

	@:allow(menulib.Hooks) function new(arguments:LuaValues) {
		this.arguments = arguments;
		results = LuaValues.none();
	}

	/** Keeps the function from running: yours took its place. **/
	public function skip():Void
		skipped = true;
}

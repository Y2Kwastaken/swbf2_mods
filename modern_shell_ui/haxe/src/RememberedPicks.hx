import PatchMenus;

/** Instant Action and Create Game open with what you picked last time (the "Remember map
	picks" setting). **/
class RememberedPicks {
	/** `section`: "sp" or "mp", each has its own picks. **/
	public static function start(screen:MapSelectScreen, section:String):Void {
		if (screen.remembers != null) return;
		screen.remembers = section;
		final name = section + "_last";

		function store(screen:MapSelectScreen):Void {
			if (!isOn()) return;
			final picks = Picks.read(screen);
			if (picks != Settings.stored[name]) Settings.save(name, picks);
		}
		screen.onExit(store);
		screen.onClick((screen, tag) -> {
			if (tag == "Launch") store(screen);
			return false;
		});
		// not when coming back from a settings page, and not over a playlist already there
		screen.onEnter((screen, forward) -> {
			if (forward && isOn() && Picks.playlist().length == 0) Picks.restore(screen, Settings.stored[name]);
		});
	}

	static function isOn():Bool
		return Settings.get("remember") == "on";
}

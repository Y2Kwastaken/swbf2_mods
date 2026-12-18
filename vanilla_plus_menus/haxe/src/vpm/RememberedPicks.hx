package vpm;

import vpm.PatchMenus;

/** Instant Action and Create Game open with what you picked last time (the "Remember
	Picks" setting). **/
class RememberedPicks {
	/** `section`: "sp" or "mp", each has its own picks. **/
	public static function start(screen:MapSelectScreen, section:String):Void {
		if (screen.remembers != null) return;
		screen.remembers = section;
		final last = Setting.lastPicks(section);

		function store(screen:MapSelectScreen):Void {
			if (!isOn()) return;
			final picks = Picks.read(screen);
			if (picks != Settings.get(last)) Settings.save(last, picks);
		}
		screen.onExit(store);
		screen.onClick((screen, tag) -> {
			if (tag == "Launch") store(screen);
			return false;
		});
		// not when coming back from a settings page, and not over a playlist already there
		screen.onEnter((screen, forward) -> {
			if (forward && isOn() && Picks.playlist().length == 0) Picks.restore(screen, Settings.get(last));
		});
	}

	static function isOn():Bool
		return Settings.get(RememberPicks) == "on";
}

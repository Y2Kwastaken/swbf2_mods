/** The setups in the settings file: setup1 (the `Picks`), setup1_name, setup2, ... and
	setup_slot, the one last used. Both map select screens share them. **/
class SavedSetups {
	public static inline final SLOTS = 3;

	/** v1.2 had one setup without a name. **/
	public static function moveOld():Void {
		final old = Settings.stored["setup"];
		if (old == null || picks(1) != null) return;
		Settings.stored["setup1"] = old;
		Settings.stored["setup"] = null;
		Settings.write();
	}

	/** Null if nothing is saved there. Slots count from 1. **/
	public static function picks(slot:Int):Null<String>
		return Settings.stored["setup" + slot];

	/** Empty if it has none. **/
	public static function name(slot:Int):String
		return SafeText.decode(Settings.stored['setup${slot}_name']);

	public static function save(slot:Int, name:String, picks:String):Void {
		Settings.stored['setup${slot}_name'] = SafeText.encode(name);
		Settings.stored["setup_slot"] = Std.string(slot);
		Settings.save("setup" + slot, picks);
	}

	public static function lastUsed():Int {
		final slot = Std.parseInt(Settings.stored["setup_slot"] ?? "1");
		return slot == null || slot < 1 || slot > SLOTS ? 1 : slot;
	}

	public static function setLastUsed(slot:Int):Void
		if (Settings.stored["setup_slot"] != Std.string(slot)) Settings.save("setup_slot", Std.string(slot));
}

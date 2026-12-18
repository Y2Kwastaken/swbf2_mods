package vpm;

/** The setups in the settings file. Both map select screens share them. They count from 1. **/
class SavedSetups {
	public static inline final SLOTS = 3;

	/** Null if nothing is saved there. **/
	public static function picks(slot:Int):Null<String>
		return Settings.get(Setting.setup(slot));

	/** Empty if it has none. **/
	public static function name(slot:Int):String
		return SafeText.decode(Settings.get(Setting.setupName(slot)));

	public static function save(slot:Int, name:String, picks:String):Void {
		Settings.set(Setting.setupName(slot), SafeText.encode(name));
		Settings.set(LastSetup, Std.string(slot));
		Settings.save(Setting.setup(slot), picks);
	}

	public static function lastUsed():Int {
		final slot = Std.parseInt(Settings.get(LastSetup) ?? "1");
		return slot == null || slot < 1 || slot > SLOTS ? 1 : slot;
	}

	public static function setLastUsed(slot:Int):Void
		if (Settings.get(LastSetup) != Std.string(slot)) Settings.save(LastSetup, Std.string(slot));
}

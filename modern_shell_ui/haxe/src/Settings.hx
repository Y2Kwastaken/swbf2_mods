import menulib.Hooks;
import menulib.Log;

/** The settings file, Modern_Shell_UI.cfg: a line of name=value for each `Setting`.

	Menu scripts cannot open files, so our dinput8.dll does that. Without it every setting
	has its default, and changes last until the game closes. **/
class Settings {
	static final defaults:Map<Setting, String> = [
		Version => "1",
		AccentColor => "amber",
		StartScreen => "cards",
		Background => "modern",
		RememberPicks => "on",
		InstantActionSpace => "show",
		InstantActionEras => "",
		HudSize => "70",
		HudPanels => "off",
	];

	static var changed = new Map<Setting, String>();

	/** Reads the file, or makes it the first time. **/
	public static function start():Void {
		read();
		Log.print("modern_shell_ui: settings " + (canSave() ? "can be saved" : "cannot be saved (no dinput8.dll)"));
		if (canSave() && !changed.keys().hasNext()) write();
	}

	public static function canSave():Bool
		return SettingsFile.bfm_LoadSettings != null && SettingsFile.bfm_SaveSettings != null;

	/** A setting, or its default. Null if it has neither. **/
	public static function get(setting:Setting):Null<String>
		return changed[setting] ?? defaults[setting];

	/** Changes a setting without writing the file yet. Null takes it out. **/
	public static function set(setting:Setting, value:Null<String>):Void
		if (value == null) changed.remove(setting) else changed[setting] = value;

	/** Changes a setting and writes the file. False if that did not work. **/
	public static function save(setting:Setting, value:String):Bool {
		set(setting, value);
		return write();
	}

	public static function write():Bool {
		if (!canSave()) return false;
		final names = [for (name in defaults.keys()) name];
		for (name in changed.keys()) if (!defaults.exists(name)) names.push(name);
		names.sort((a, b) -> Reflect.compare(a, b));

		final text = new StringBuf();
		text.add("# Modern Shell UI settings (changed from the menu's Settings page)\n");
		for (name in names) text.add('$name=${get(name)}\n');
		var result = "";
		Hooks.attempt("saving the settings", () -> result = SettingsFile.bfm_SaveSettings(text.toString()));
		return result == "ok";
	}

	static function read():Void {
		changed = new Map();
		if (!canSave()) return;
		var text:Null<String> = null;
		Hooks.attempt("reading the settings", () -> text = SettingsFile.bfm_LoadSettings());
		if (text == null) return;
		for (line in text.split("\n")) {
			final equals = line.indexOf("=");
			if (equals < 0) continue;
			final name = StringTools.trim(line.substr(0, equals));
			// (this also skips the line with #)
			if (SafeText.isName(name)) changed[cast name] = StringTools.trim(line.substr(equals + 1));
		}
	}
}

/** What dinput8.dll adds. Null without it. **/
@:native("_G")
private extern class SettingsFile {
	static final bfm_LoadSettings:Null<() -> String>;

	/** Gives back "ok" if it worked. **/
	static final bfm_SaveSettings:Null<(text:String) -> String>;
}

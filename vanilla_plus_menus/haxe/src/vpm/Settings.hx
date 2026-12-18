package vpm;

import menulib.Hooks;
import menulib.Log;

/** The settings file, Vanilla_Plus_Menus.cfg: a line of name=value for each `Setting`.

	Menu scripts cannot open files, so our dinput8.dll does that. Without it every setting
	has its default, and changes last until the game closes. **/
class Settings {
	static final defaults:Map<Setting, String> = [
		Version => "1",
		RememberPicks => "off",
		SpaceMaps => "show",
		ErasHidden => "",
		HideIn => "ia",
		FirstPage => "campaign",
		SkipLogos => "off",
		HudSize => "100",
		HudPanels => "on",
	];

	/** What "Reset to Defaults" leaves alone. **/
	static final kept:Array<Setting> = [Version, LastPage, LastSetup];

	static var changed = new Map<Setting, String>();

	/** Reads the file, or makes it the first time. **/
	public static function start():Void {
		read();
		Log.print("vanilla_plus_menus: settings " + (canSave() ? "can be saved" : "cannot be saved (no dinput8.dll)"));
		if (canSave() && !changed.keys().hasNext()) write();
	}

	public static function canSave():Bool
		return SettingsFile.vpm_LoadSettings != null && SettingsFile.vpm_SaveSettings != null;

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

	/** Everything on the settings page as it is in the stock game. Picks and setups stay. **/
	public static function reset():Bool {
		for (setting in defaults.keys()) if (!kept.contains(setting)) changed.remove(setting);
		return write();
	}

	public static function write():Bool {
		if (!canSave()) return false;
		final names = [for (name in defaults.keys()) name];
		for (name in changed.keys()) if (!defaults.exists(name)) names.push(name);
		names.sort((a, b) -> Reflect.compare(a, b));

		final text = new StringBuf();
		text.add("# Vanilla Plus Menus settings (changed from the Options > Vanilla Plus page)\n");
		for (name in names) text.add('$name=${get(name)}\n');
		var result = "";
		Hooks.attempt("saving the settings", () -> result = SettingsFile.vpm_SaveSettings(text.toString()));
		return result == "ok";
	}

	static function read():Void {
		changed = new Map();
		if (!canSave()) return;
		var text:Null<String> = null;
		Hooks.attempt("reading the settings", () -> text = SettingsFile.vpm_LoadSettings());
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
	static final vpm_LoadSettings:Null<() -> String>;

	/** Gives back "ok" if it worked. **/
	static final vpm_SaveSettings:Null<(text:String) -> String>;
}

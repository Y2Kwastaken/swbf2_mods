import menulib.LuaMap;

/** The settings file, Modern_Shell_UI.cfg. Reading and writing it is still in
	custom_gc_11.lua. **/
@:native("_G")
extern class Settings {
	/** A setting, or its default if it was never changed. **/
	@:native("bfm_GetSetting") static function get(name:String):Null<String>;

	/** Changes a setting and writes the file. **/
	@:native("bfm_SetSetting") static function save(name:String, value:String):Bool;

	/** What is in the file. Changes here are only written by `save` or `write`. **/
	@:native("bfm_Settings") static final stored:LuaMap<String>;

	@:native("bfm_WriteSettings") static function write():Bool;
}

package menulib;

import menulib.Element;

/** The game's own menu functions, under their own names. `Element`, `Text` and `Image`
	call these for you. Missing ones can be added in one line. **/
@:native("_G")
extern class MenuFunctions {
	static function IFObj_fnSetPos(element:Element, x:Float, y:Float):Void;
	static function IFObj_fnGetVis(element:Element):LuaValue;
	static function IFObj_fnSetVis(element:Element, visible:LuaValue):Void;
	static function IFImage_fnSetTexture(image:Image, texture:String):Void;
	static function IFText_fnSetString(text:Text, string:String):Void;
	static function NewIFText(options:{}):Text;
	static function ScriptCB_IFObj_CreateHotSpot(handle:Handle, left:Float, top:Float, right:Float, bottom:Float):Void;
	static function ScriptCB_IFObj_RemoveHotSpot(handle:Handle):Void;
	static function ScriptCB_IFText_GetTextExtent(handle:Handle):Null<Float>;
}

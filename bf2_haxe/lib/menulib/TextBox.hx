package menulib;

import bf2lib.LuaTools;
import menulib.Text.Font;

/** A box to type a line of text in. **/
extern class TextBox extends Element {
	/** What is in it. **/
	var text(get, set):Null<String>;

	static extern inline function create(o:TextBoxOptions):TextBox
		return MenuFunctions.NewEditbox(LuaTools.plain({
			width: o.width,
			height: o.height,
			font: o.font ?? Small,
			string: "",
			MaxLen: o.width - 30,
			MaxChars: o.maxLength,
			bKeepsFocus: LuaValue.flag(o.keepsFocus ?? false),
		}));

	private extern inline function get_text():Null<String>
		return MenuFunctions.IFEditbox_fnGetString(this);

	private extern inline function set_text(text:Null<String>):Null<String> {
		MenuFunctions.IFEditbox_fnSetString(this, text ?? "");
		return text;
	}
}

typedef TextBoxOptions = {
	var width:Float;
	var height:Float;

	/** In characters. **/
	var maxLength:Int;

	/** Small if you leave it out. **/
	var ?font:Font;

	/** True if it is the only one, so typing always goes there. **/
	var ?keepsFocus:Bool;
}

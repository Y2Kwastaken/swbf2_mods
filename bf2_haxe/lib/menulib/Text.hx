package menulib;

import bf2lib.LuaTools;
import bf2lib.Types;

/** A line of text. **/
extern class Text extends Element {
	/** A new text. Put it in a variable of your screen before the screen is added. **/
	static extern inline function create(o:TextOptions):Text
		return TextMaker.make(o);

	/** The box the text is in, for before the screen is added. **/
	@:native("textw") var width:Null<Float>;

	@:native("texth") var height:Null<Float>;

	/** Its width as drawn, or `fallback` if the game cannot tell yet. **/
	extern inline function widthOr(fallback:Float):Float
		return TextSize.width(this, fallback);

	/** Its height as drawn, with all its lines. **/
	extern inline function heightOr(fallback:Float):Float
		return TextSize.height(this, fallback);

	extern inline function setText(text:String):Void
		MenuFunctions.IFText_fnSetUString(this, MenuFunctions.ScriptCB_tounicode(text));
}

typedef TextOptions = {
	var x:Float;
	var y:Float;
	var width:Float;
	var height:Float;

	/** Your own text. **/
	var ?text:String;

	/** Or one of the game's, by its key such as "ifs.missionselect.selectmode". Those are in
		the player's language. **/
	var ?key:String;

	/** True if it goes into a `Group`: x and y then count from there. Otherwise they count
		from the top left of the screen. **/
	var ?inGroup:Bool;

	/** Whether the game fades it in when the screen opens. True if you leave it out. **/
	var ?animated:Bool;

	/** Left if you leave it out. **/
	var ?align:Align;

	/** Middle if you leave it out. **/
	var ?valign:VAlign;

	/** Tiny if you leave it out. **/
	var ?font:Font;

	/** Higher is further back. Our buttons are at 200. **/
	var ?depth:Int;

	/** White if you leave it out. Only for text that is not `animated`. **/
	var ?color:Color;
}

enum abstract Align(String) {
	var Left = "left";
	var Center = "hcenter";
	var Right = "right";
}

enum abstract VAlign(String) {
	var Top = "top";
	var Middle = "vcenter";
}

enum abstract Font(String) {
	var SuperTiny = "gamefont_super_tiny";
	var Tiny = "gamefont_tiny";
	var Small = "gamefont_small";
	var Medium = "gamefont_medium";
	var Large = "gamefont_large";
}

@:allow(menulib.Text)
private class TextMaker {
	static function make(o:TextOptions):Text {
		// (positions in a group count from the group, others need a part of the screen)
		final corner:Null<Int> = o.inGroup == true ? null : 0;
		final text = MenuFunctions.NewIFText(LuaTools.plain({
			ScreenRelativeX: corner,
			ScreenRelativeY: corner,
			x: o.x,
			y: o.y,
			textw: o.width,
			texth: o.height,
			halign: o.align ?? Left,
			valign: o.valign ?? Middle,
			font: o.font ?? Tiny,
			flashy: o.animated == false ? 0 : null,
			nocreatebackground: 1,
			ZPos: o.depth,
			ColorR: o.color?.red,
			ColorG: o.color?.green,
			ColorB: o.color?.blue,
			string: o.key,
		}));
		if (o.text != null) text.setText(o.text);
		return text;
	}
}

private class TextSize {
	public static function height(text:Text, fallback:Float):Float
		return untyped __lua__("(function(left, top, right, bottom) return top and bottom and bottom - top or {1} end)({0})",
			MenuFunctions.IFText_fnGetDisplayRect(text), fallback);

	public static function width(text:Text, fallback:Float):Float {
		if (text.handle == null) return fallback;
		final width:Null<Float> = MenuFunctions.ScriptCB_IFText_GetTextExtent(text.handle);
		return width != null && width > 0 ? width : fallback;
	}
}

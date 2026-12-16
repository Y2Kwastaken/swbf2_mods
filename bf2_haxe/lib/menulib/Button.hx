package menulib;

import bf2lib.LuaTools;
import menulib.Text.Font;

/** A button. Clicks arrive at its screen with its tag, see `Screen.onClick`. **/
extern class Button extends Element {
	var tag:String;
	final label:ButtonLabel;

	/** A new button. Put it in a variable of your screen before the screen is added. **/
	static inline function create(o:ButtonOptions):Button
		return ButtonMaker.make(o);

	/** A new button that is only its text and the click area, to put on a picture. **/
	static inline function createPlain(o:ButtonOptions):Button
		return ButtonMaker.makePlain(o);

	/** The tag of the button the arrow keys go to from here. **/
	@:native("link_up") var above:Null<String>;

	@:native("link_down") var below:Null<String>;
	@:native("link_left") var left:Null<String>;
	@:native("link_right") var right:Null<String>;

	extern inline function setText(text:String):Void
		MenuFunctions.RoundIFButtonLabel_fnSetUString(this, MenuFunctions.ScriptCB_tounicode(text));

	/** Lights it up as the one under the mouse. **/
	extern inline function setSelected(selected:Bool):Void
		MenuFunctions.IFButton_fnSelect(this, LuaValue.flag(selected));
}

typedef ButtonOptions = {
	/** The name clicks come with. **/
	var tag:String;

	/** The button's middle. **/
	var x:Float;

	var y:Float;

	/** As drawn. **/
	var width:Float;

	var height:Float;

	/** Your own text. **/
	var ?text:String;

	/** Or one of the game's, by its key such as "common.ok". **/
	var ?key:String;

	/** If you leave it out: Small, or the menus' own for a plain button. **/
	var ?font:Font;
}

extern class ButtonLabel extends Text {
	var halign:Text.Align;
	var bHotspot:LuaValue;
	var flashy:Null<Int>;
	var fHotspotX:Float;
	var fHotspotY:Float;
	var fHotspotW:Float;
	var fHotspotH:Float;
}

@:allow(menulib.Button)
private class ButtonMaker {
	// the game draws a button this much wider than it is told
	static inline final EDGES = 16;

	static function make(o:ButtonOptions):Button {
		final button = MenuFunctions.NewPCIFButton(LuaTools.plain({
			tag: o.tag,
			btnw: o.width - EDGES,
			btnh: o.height,
			font: o.font ?? Small,
			string: o.key ?? "common.none",
		}));
		button.x = o.x;
		button.y = o.y;
		// the click area, from the button's top left; the game's own is half a button too high
		final label = button.label;
		label.halign = Center;
		label.fHotspotX = -EDGES * 0.5;
		label.fHotspotY = 0;
		label.fHotspotW = o.width;
		label.fHotspotH = o.height;
		if (o.text != null) button.setText(o.text);
		return button;
	}

	static function makePlain(o:ButtonOptions):Button {
		final button = MenuFunctions.NewRoundIFButton(LuaTools.plain({
			x: o.x,
			y: o.y,
			btnw: o.width,
			btnh: o.height,
			bg_width: o.width - 10,
			font: o.font ?? cast MenuFunctions.gMenuButtonFont,
			nocreatebackground: 1,
			ZPos: 200,
		}));
		button.tag = o.tag;
		final label = button.label;
		label.bHotspot = LuaValue.flag(true);
		label.fHotspotW = o.width;
		label.fHotspotH = o.height;
		label.flashy = null;
		if (o.key != null) MenuFunctions.IFText_fnSetString(label, o.key);
		if (o.text != null) button.setText(o.text);
		return button;
	}
}

package menulib;

import bf2lib.LuaTools;
import menulib.Text.Font;

/** A button. Clicks arrive at its screen with its tag, see `Screen.onClick`. **/
extern class Button extends Element {
	final tag:String;
	final label:ButtonLabel;

	/** A new button. Put it in a variable of your screen before the screen is added. **/
	static inline function create(o:ButtonOptions):Button
		return ButtonMaker.make(o);

	/** Any text. Only works once the button is on screen, so do it in `Screen.onEnter`. **/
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

	/** A text key such as "common.ok". For other text leave it out and use `setText`. **/
	var ?text:String;

	/** Small if you leave it out. **/
	var ?font:Font;
}

extern class ButtonLabel extends Element {
	var halign:Text.Align;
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
			string: o.text ?? "common.none",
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
		return button;
	}
}

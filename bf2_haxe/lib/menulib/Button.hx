package menulib;

import bf2lib.LuaTools;
import menulib.MenuFunctions.UnicodeText;
import menulib.Text.Font;

/** A button. Clicks arrive at its screen with its tag, see `Screen.onClick`. **/
extern class Button extends Element {
	var tag:String;
	final label:ButtonLabel;

	/** As the game is told; it draws a PC button 16 wider. **/
	@:native("btnw") var width:Null<Float>;

	@:native("btnh") var height:Null<Float>;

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

	/** In a pop-up: leaves it out, and the next one takes its place. **/
	@:native("hidden") var skipped:LuaValue;

	extern inline function setText(text:String):Void
		MenuFunctions.RoundIFButtonLabel_fnSetUString(this, MenuFunctions.ScriptCB_tounicode(text));

	/** Makes the click area what is drawn of a PC button; the game's own is half a button
		too high. Before the screen is added. **/
	extern inline function fitClickArea():Void
		ButtonMaker.fitClickArea(this);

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
	// its background, in three pieces
	@:native("bgleft") var backgroundLeft:String;
	@:native("bgmid") var backgroundMiddle:String;
	@:native("bgright") var backgroundRight:String;
	@:native("bg_width") var backgroundWidth:Float;

	/** Moves the background right, or left if negative. For before the screen is added. **/
	@:native("bgoffsetx") var backgroundX:Null<Float>;

	/** Its own text, instead of `key`. For before the screen is added. **/
	@:native("ustring") var text:Null<UnicodeText>;

	@:native("string") var key:Null<String>;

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
		button.label.halign = Center;
		fitClickArea(button);
		if (o.text != null) button.setText(o.text);
		return button;
	}

	static function fitClickArea(button:Button):Void {
		final label = button.label;
		if (label == null || button.width == null || button.height == null) return;
		// (counted from the button's top left)
		label.fHotspotX = -EDGES * 0.5;
		label.fHotspotY = 0;
		label.fHotspotW = button.width + EDGES;
		label.fHotspotH = button.height;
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

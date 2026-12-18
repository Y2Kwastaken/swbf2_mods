package vpm;

import bf2lib.LuaTools;
import menulib.Call;
import menulib.Hooks;
import menulib.LuaList;
import menulib.LuaMap;
import menulib.LuaValue;
import menulib.MenuFunctions;
import menulib.Text;

/** The buttons of Campaign and Galactic Conquest: in a better order, with a title and gaps
	between groups, and on a wide screen in a frame at the left.

	The game lays these lists out again each time their page opens, because it can hide some
	of the buttons, so the frame has to follow. **/
class MenuLists {
	// in pixels of a 1920x1080 screen, see `Places`
	static inline final LEFT = 96;
	static inline final TOP = 210;
	static inline final CAMPAIGN_WIDTH = 540;
	static inline final CONQUEST_WIDTH = 640;

	// in menu units
	static inline final MARGIN = 14;
	static inline final FIRST_GAP = 10;

	/** How far a title's bottom is below the list's top, and half a button. **/
	static inline final HALF_BUTTON = 14;

	/** The game draws a bar this much wider than it says. **/
	static inline final BAR_EDGES = 26;

	/** It also draws a bar a little right of its text, so this moves the bars back. **/
	static inline final BAR_MOVE = -6.5;

	static inline final FRAME = "vpm_frame";
	static final campaignOrder = ["riseempire", "campaign", "load_campaign", "training", "spacetraining", "credits"];
	static final tidied:Array<ButtonList> = [];

	public static function start():Void {
		Hooks.around("AddVerticalButtons", make);
		Hooks.around("ShowHideVerticalButtons", call -> {
			final list:Null<ButtonList> = call.arguments[1];
			return list == null || !tidied.contains(list) || !Widescreen.isOn() ? null : () -> frameButtons(call.arguments[0], list);
		});
	}

	static function make(call:Call):Null<() -> Void> {
		final list:Null<ButtonList> = call.arguments[1];
		if (list == null) return null;
		if (!tidied.contains(list)) {
			if (list == GameLists.ifs_sp_campaign_vbutton_layout) {
				sort(list, campaignOrder);
				tidy(list, "ifs.sp.campaign", ["training" => 12, "credits" => 12], CAMPAIGN_WIDTH);
			} else if (list == GameLists.ifs_sp_gc_vbutton_layout) {
				tidy(list, "ifs.meta.title", ["custom" => 12, "load" => 12], CONQUEST_WIDTH);
			}
		}
		if (!tidied.contains(list)) return null;
		return () -> if (Widescreen.isOn()) place(call.arguments[0], list);
	}

	/** `gaps`: the space above a button, by its tag. **/
	static function tidy(list:ButtonList, title:String, gaps:Map<String, Int>, width:Float):Void {
		tidied.push(list);
		for (button in list.buttons) if (gaps.exists(button.tag)) button.gapAbove = gaps[button.tag];
		list.title = title;
		if (!Widescreen.isOn()) return;
		list.width = Places.w(width) - 2 * MARGIN;
		list.isLeftAligned = null; // (that moves the box)
		list.buttons[0].gapAbove = FIRST_GAP;
		list.top = HALF_BUTTON; // the box starts with the title
	}

	/** Others, such as those the 1.3 patch adds, go to the end. **/
	static function sort(list:ButtonList, order:Array<String>):Void {
		final all = [for (button in list.buttons) button];
		final sorted = [for (tag in order) for (button in all) if (button.tag == tag) button];
		for (button in all) if (!order.contains(button.tag)) sorted.push(button);
		list.buttons = LuaList.from(sorted);
	}

	static function place(box:ButtonBox, list:ButtonList):Void {
		box.screenX = 0;
		box.screenY = 0;
		box.x = Places.partX(LEFT) + MARGIN;
		box.y = Places.partY(TOP);
		if (box.title != null) box.title.backgroundX = BAR_MOVE;
		for (entry in list.buttons) {
			final button:Null<menulib.Button> = cast box.all[entry.tag];
			if (button != null && button.label != null) button.label.backgroundX = BAR_MOVE;
		}
		box.all[FRAME] = NewWindow.NewButtonWindow(LuaTools.plain({
			ZPos: 250,
			x: list.width / 2,
			y: 100,
			width: list.width + 2 * MARGIN,
			height: 100,
		}));
	}

	/** The frame goes around the buttons that are there, all as wide as the list. (The game
		makes them as wide as the longest text.) **/
	static function frameButtons(box:ButtonBox, list:ButtonList):Void {
		final frame:Null<Window> = box.all[FRAME];
		if (frame == null) return;
		final bar = list.width - BAR_EDGES;
		if (box.title != null) WideText.IFFlashyText_fnSetup(box.title, 0, null, bar, null, 0);
		final top = list.height;
		var bottom = list.top - list.height * 0.5 + 15 + list.height; // (as the game counts)
		var shown = 0;
		for (entry in list.buttons) {
			final button:Null<menulib.Button> = cast box.all[entry.tag];
			if (button == null || LuaValue.isTrue(button.skipped)) continue;
			shown++;
			WideText.IFFlashyText_fnSetup(button.label, shown * 0.1, null, bar, null, 0);
			bottom += (entry.gapAbove ?? 0) + list.height + list.gap;
		}
		bottom += MARGIN - list.height * 0.5 - list.gap;
		frame.moveTo(list.width / 2, (top + bottom) / 2);
		MenuFunctions.gButtonWindow_fnSetSize(frame, list.width + 2 * MARGIN, bottom - top);
	}
}

@:native("_G")
private extern class GameLists {
	static final ifs_sp_campaign_vbutton_layout:Null<ButtonList>;
	static final ifs_sp_gc_vbutton_layout:Null<ButtonList>;
}

@:native("_G")
private extern class WideText {
	static function IFFlashyText_fnSetup(text:Text, delay:Float, flipped:LuaValue, width:Float, mirrored:LuaValue, tail:Float):Void;
}

@:native("_G")
extern class NewWindow {
	static function NewButtonWindow(options:{}):Window;
}

private extern class ButtonList {
	@:native("buttonlist") var buttons:LuaList<ListedButton>;

	/** A text key. **/
	var title:String;

	var width:Float;

	/** Where the title's middle goes, instead of centering the list. **/
	@:native("yTop") var top:Null<Float>;

	@:native("bLeftJustifyButtons") var isLeftAligned:LuaValue;

	// the game fills these in: a button's height, and what is between two
	@:native("yHeight") final height:Float;
	@:native("ySpacing") final gap:Float;
}

private extern class ListedButton {
	final tag:String;
	@:native("yAdd") var gapAbove:Null<Float>;
}

private extern class ButtonBox extends menulib.Element {
	@:native("_titlebar_") final title:Null<WindowTitle>;

	/** Everything in it, by its tag. **/
	var all(get, never):LuaMap<Window>;

	private inline function get_all():LuaMap<Window>
		return cast this;
}

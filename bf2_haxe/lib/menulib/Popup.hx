package menulib;

import bf2lib.LuaTools;

/** What `ListPopup` and `TextPopup` share: a window over the screen with a title, some
	buttons under each other and Cancel as the last one.

	Give each one a name of its own, and call `make` once the game has made its pop-ups
	(when its script "popup_prompt" has run). **/
abstract class Popup {
	static inline final CANCEL = "no";

	/** For the window's first size, before its buttons are made. **/
	static inline final BUTTON_HEIGHT = 36;

	static inline final BELOW_BUTTONS = 10;

	/** True while any pop-up or text box is in use; the keys and the mouse are for that. **/
	public static function isAnyOpen():Bool
		return MenuFunctions.gCurPopup != null || MenuFunctions.gCurEditbox != null;

	final name:String;
	final buttonWidth:Int;
	final tags:Array<String>; // the buttons', without Cancel

	var layout:Null<{}>;
	var window:Null<PopupWindow>;

	function new(name:String, buttons:Int, buttonWidth:Int) {
		this.name = name;
		this.buttonWidth = buttonWidth;
		tags = [for (i in 0...buttons) "b" + i];
	}

	/** Makes the window, hidden. **/
	public function make():Void {
		if (find() != null) return;
		final made = MenuFunctions.NewPopup(build());
		made.buttons = cast MenuFunctions.NewIFContainer(LuaTools.plain({y: 15}));
		listen(made);
		MenuFunctions.AddVerticalButtons(made.buttons, buttonLayout());
		made.buttons.x2 = made.buttons.x;
		// the game finds it by its name, and replaces it with a copy
		final named = globals();
		named[name] = made;
		MenuFunctions.CreatePopupInC(made, name);
		window = MenuFunctions.DoPostDelete(made);
		named[name] = window;
	}

	/** The options for NewPopup. **/
	abstract function build():{};

	/** The player is done: `button` counts from 0, null is Cancel. **/
	abstract function answer(window:PopupWindow, button:Null<Int>):Void;

	function listen(window:PopupWindow):Void {
		window.onAccept = self -> close(self, self.currentButton);
		window.onBack = self -> close(self, CANCEL);
	}

	function close(window:PopupWindow, tag:Null<String>):Void {
		window.currentButton = tag;
		window.activate(window, LuaValue.flag(false));
		MenuFunctions.ifelm_shellscreen_fnPlaySound("shell_menu_accept");
		final button = tag == null ? -1 : tags.indexOf(tag);
		answer(window, button < 0 ? null : button);
	}

	/** Opens the window. `space` is extra height for something between title and buttons.
		With fewer names than there are buttons, the rest of the buttons are hidden. **/
	function show(window:PopupWindow, title:String, buttons:Array<String>, selected:Int, minWidth:Float, space:Float, cancel = "Cancel"):Void {
		for (i => tag in tags) window.buttons[tag].skipped = LuaValue.flag(i >= buttons.length);
		window.activate(window, LuaValue.flag(true));

		final width = ButtonsWidth.of(window.buttons, buttonLayout());
		final height = buttonStep() * (buttons.length + 1);
		window.minWidth = Math.max(minWidth, (width < 100 ? buttonWidth : width) + 40);
		window.buttonSpace = height + BELOW_BUTTONS + space;
		window.title.y2 = -(height + 24 + space) * 0.5; // the window's middle is the screen's

		for (i => name in buttons) {
			window.buttons[tags[i]].setText(name);
			window.buttons[tags[i]].setSelected(false);
		}
		window.buttons[CANCEL].setText(cancel);
		window.buttons[CANCEL].setSelected(false);
		final current = window.buttons[tags[selected]];
		window.currentButton = tags[selected];
		current.setSelected(true);
		MenuFunctions.gCurHiliteButton = current;

		// (this also gives the window the size asked for above)
		MenuFunctions.gPopup_fnSetTitleUStr(window, MenuFunctions.ScriptCB_tounicode(title));
	}

	/** The window, or null while it has not been made. **/
	function find():Null<PopupWindow> {
		if (window == null) {
			// made before the menus were loaded again: it stays, but has to call us now
			window = globals()[name];
			if (window != null) listen(window);
		}
		return window;
	}

	function title(height:Int, y:Int):{}
		return MenuFunctions.NewIFText(LuaTools.plain({
			font: MenuFunctions.gPopupTextFont,
			textw: 370,
			texth: height,
			y2: y,
			flashy: 0,
		}));

	/** From one button to the next, as ShowHideVerticalButtons does it. (The game works both
		out when it makes the buttons.) **/
	function buttonStep():Float {
		final layout:ButtonLayout = cast buttonLayout();
		return (layout.height ?? 40) + (layout.gap ?? 0);
	}

	function buttonLayout():{} {
		if (layout == null) {
			final list = [for (tag in tags) LuaTools.plain({tag: tag, string: "common.none"})];
			list.push(LuaTools.plain({tag: CANCEL, string: "common.cancel"}));
			layout = LuaTools.plain({
				yTop: 0,
				width: buttonWidth,
				font: MenuFunctions.gPopupButtonFont,
				nocreatebackground: 1,
				buttonlist: LuaList.from(list),
			});
		}
		return layout;
	}

	static inline function globals():LuaMap<PopupWindow>
		return untyped __lua__("_G");
}

/** The game's table for a pop-up window. **/
extern class PopupWindow extends Element {
	var title:PopupPart;
	var buttons:PopupButtons;

	/** Only in a `TextPopup`. **/
	var box:Null<TextBoxPart>;

	@:native("CurButton") var currentButton:Null<String>;
	@:native("fMinWidth") var minWidth:Float;
	@:native("TitleHeightHint") var titleSpace:Null<Float>;
	@:native("ButtonHeightHint") var buttonSpace:Float;

	@:native("fnActivate") var activate:(PopupWindow, LuaValue) -> Void;
	@:native("Input_Accept") var onAccept:PopupWindow->Void;
	@:native("Input_Back") var onBack:PopupWindow->Void;
	@:native("Input_KeyDown") var onKey:(PopupWindow, Int) -> Void;
}

extern class PopupPart extends Text {
	var y2:Float;
}

extern class TextBoxPart extends Element {
	final input:TextBox;
}

/** The box around the buttons, which are in it under their tags. **/
@:forward(x, x2)
abstract PopupButtons(PopupButtonsBox) {
	@:arrayAccess inline function get(tag:String):Button
		return untyped __lua__("{0}[{1}]", this, tag);
}

private extern class ButtonLayout {
	@:native("yHeight") final height:Null<Float>;
	@:native("ySpacing") final gap:Null<Float>;
}

private extern class PopupButtonsBox extends Element {
	var x2:Float;
}

private class ButtonsWidth {
	// (the first of the two things it gives back is the top button's tag)
	public static function of(buttons:PopupButtons, layout:{}):Float
		return untyped __lua__("(function(_, width) return width or 0 end)({0})", MenuFunctions.ShowHideVerticalButtons(buttons, layout));
}

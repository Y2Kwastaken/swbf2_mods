package menulib;

import bf2lib.LuaTools;
import menulib.Popup.PopupWindow;

/** A pop-up that asks for a line of text. **/
class TextPopup extends Popup {
	static inline final BOX_WIDTH = 320;
	static inline final ENTER = 13;
	static inline final NEW_LINE = 10;
	static inline final ESCAPE = 27;

	final maxLength:Int;
	var before = "";
	var done:Null<Null<String>->Void>;

	public function new(name:String, maxLength:Int) {
		super(name, 1, 200);
		this.maxLength = maxLength;
	}

	/** Opens it with `text` filled in. `done` gets what the player made of it (`text` again if
		they left it empty), or null for Cancel. False if there is no window. **/
	public function ask(title:String, button:String, text:String, done:(text:Null<String>) -> Void):Bool {
		final window = find();
		if (window == null || window.box == null) return false;
		this.done = done;
		before = text;
		window.titleSpace = 62; // the box goes in here
		show(window, title, [button], 0, BOX_WIDTH + 40, 50);
		window.box.input.text = text;
		// just under the title, however many lines that took
		window.box.moveTo(0, window.title.y2 + window.title.heightOr(24) + 28);
		return true;
	}

	function answer(window:PopupWindow, button:Null<Int>):Void {
		final input = window.box.input;
		if (MenuFunctions.gCurEditbox == input) {
			MenuFunctions.IFEditbox_fnHilight(input, LuaValue.flag(false));
			MenuFunctions.gCurEditbox = null;
		}
		final run = done;
		done = null;
		if (run != null) run(button == null ? null : clean(input.text));
	}

	override function listen(window:PopupWindow):Void {
		super.listen(window);
		window.onKey = (self, key) -> switch key {
			case ENTER | NEW_LINE: close(self, tags[0]);
			case ESCAPE: close(self, Popup.CANCEL);
			default: MenuFunctions.IFEditbox_fnAddChar(self.box.input, key);
		};
	}

	function clean(typed:Null<String>):String {
		var text = "";
		if (typed != null)
			for (i in 0...typed.length) {
				final code = typed.charCodeAt(i);
				if (code >= 32 && code != 127) text += typed.charAt(i);
			}
		text = StringTools.trim(text).substr(0, maxLength);
		return text == "" ? before : text;
	}

	function build():{}
		return LuaTools.plain({
			ScreenRelativeX: 0.5,
			ScreenRelativeY: 0.5,
			width: 400,
			height: 220,
			ZPos: 50,
			title: title(30, -90),
			box: MenuFunctions.NewIFContainer(LuaTools.plain({
				y: -40,
				input: TextBox.create({width: BOX_WIDTH, height: 30, maxLength: maxLength, keepsFocus: true}),
			})),
		});
}

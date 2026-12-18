package menulib;

import bf2lib.LuaTools;

/** A pop-up with a list to choose from. **/
class ListPopup extends Popup {
	var done:Null<Null<Int>->Void>;

	/** `buttons`: how many there are to choose from at most, besides Cancel. **/
	public function new(name:String, buttons:Int)
		super(name, buttons, 300);

	/** Opens it with these names on the buttons. `done` gets the number of the chosen one,
		from 0, or null for Cancel (which can say something else). False if there is no window
		(`make` did not work). **/
	public function choose(title:String, names:Array<String>, selected:Int, done:(choice:Null<Int>) -> Void, cancel = "Cancel"):Bool {
		final window = find();
		if (window == null) return false;
		this.done = done;
		show(window, title, names, selected, buttonWidth + 40, 0, cancel);
		return true;
	}

	function answer(window:Popup.PopupWindow, button:Null<Int>):Void {
		final run = done;
		done = null;
		if (run != null) run(button);
	}

	function build():{}
		return LuaTools.plain({
			ScreenRelativeX: 0.5,
			ScreenRelativeY: 0.5,
			width: 400,
			height: 136 + Popup.BUTTON_HEIGHT * (tags.length + 1),
			ZPos: 50,
			title: title(40, -125),
		});
}

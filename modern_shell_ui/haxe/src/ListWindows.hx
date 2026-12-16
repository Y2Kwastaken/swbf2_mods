import menulib.MenuFunctions;

/** Other sizes for windows that are made already. For before the screen is added. **/
class ListWindows {
	static inline final FRAME = 26;

	/** The window with its title, not what is in it. **/
	public static function resize(box:Window, width:Float, height:Float):Void {
		MenuFunctions.gButtonWindow_fnSetSize(box, width, height);
		final title = box.title;
		if (title == null) return;
		title.x = -width * 0.5 - 2; // as the game places it
		title.width = width;
		title.backgroundWidth = width - FRAME;
	}

	/** A list with as many rows as fit. **/
	public static function resizeList(box:ListWindow, layout:ListLayout, width:Float, height:Float):Void {
		final step = layout.rowHeight + layout.rowGap;
		final rows = Math.floor((height - FRAME) / step);
		final oldHeight = box.height ?? height;
		layout.width = width - 24; // (the scrollbar)
		layout.rows = rows;
		layout.firstRowY = -rows * step * 0.5 + layout.rowHeight * 0.5;
		resize(box, width, height);
		if (box.title != null) box.title.y = (box.title.y ?? 0) + (oldHeight - height) * 0.5;
		MenuFunctions.ListManager_fnInitList(box, layout);
	}

	/** A box to type in: the text and its cursor keep their distance to the left edge. **/
	public static function resizeTextBox(box:TextBoxWindow, width:Float):Void {
		final narrower = (box.width ?? width) - width;
		MenuFunctions.gButtonWindow_fnSetSize(box, width, box.height);
		box.innerWidth = width;
		box.clickLeft = -width * 0.5;
		box.clickWidth = width;
		for (text in [box.text, box.cursor]) {
			if (text == null) continue;
			text.x = (text.x ?? 0) + narrower * 0.5;
			text.width = width + (box.textMargin ?? -FRAME);
		}
		if (box.cursor != null) box.cursor.left = box.cursor.x;
		if (box.maxTextWidth != null) box.maxTextWidth -= narrower;
	}
}

extern class TextBoxWindow extends Window {
	@:native("w") var innerWidth:Float;
	@:native("fHotspotX") var clickLeft:Float;
	@:native("fHotspotW") var clickWidth:Float;
	@:native("showtext") final text:Null<TextCursor>;
	final cursor:Null<TextCursor>;
	@:native("text_offset_width") final textMargin:Null<Float>;
	@:native("MaxLen") var maxTextWidth:Null<Float>;
}

extern class TextCursor extends menulib.Text {
	@:native("xLeft") var left:Float;
}

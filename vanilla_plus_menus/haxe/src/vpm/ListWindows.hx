package vpm;

import menulib.LuaList;
import menulib.MenuFunctions;

/** Other sizes for windows that are made already. For before the screen is added. **/
class ListWindows {
	static inline final FRAME = 26;

	/** The game draws a title's bar a little right of the window. **/
	static inline final TITLE_MOVE = -3;

	/** Between these edges, with its title at the top. These count from the same place as the
		window itself. Not what is in it. **/
	public static function fit(box:Window, left:Float, top:Float, width:Float, bottom:Float):Void {
		final frameTop = place(box, left, top, width, bottom);
		resize(box, width, bottom - frameTop);
	}

	/** The same for a list, with as many rows as fit. **/
	public static function fitList(box:ListWindow, layout:ListLayout, left:Float, top:Float, width:Float, bottom:Float):Void {
		final frameTop = place(box, left, top, width, bottom);
		resizeList(box, layout, width, bottom - frameTop);
	}

	/** Puts the window in place, and gives back where its frame starts. **/
	public static function place(box:Window, left:Float, top:Float, width:Float, bottom:Float):Float {
		final frameTop = top + titleHeight(box);
		box.x = left + width * 0.5;
		box.y = (frameTop + bottom) * 0.5;
		return frameTop;
	}

	/** How far the title starts above the frame. **/
	static function titleHeight(box:Window):Float
		return box.title == null ? 0 : -(box.title.y ?? 0) - (box.height ?? 0) * 0.5;

	/** The window with its title, not what is in it. Its middle stays where it is. **/
	public static function resize(box:Window, width:Float, height:Float):Void {
		final taller = height - (box.height ?? height);
		MenuFunctions.gButtonWindow_fnSetSize(box, width, height);
		final title = box.title;
		if (title == null) return;
		title.y = (title.y ?? 0) - taller * 0.5;
		title.x = -width * 0.5 - 2; // as the game places it
		title.width = width;
		title.backgroundWidth = width - FRAME;
		title.backgroundX = TITLE_MOVE;
	}

	/** A list with as many rows as fit. **/
	public static function resizeList(box:ListWindow, layout:ListLayout, width:Float, height:Float):Void {
		final step = layout.rowHeight + layout.rowGap;
		final rows = Math.floor((height - FRAME) / step);
		final rowsBefore = layout.rows;
		if (Math.abs(width - (box.width ?? 0)) > 1) layout.width = width - 24; // (the scrollbar)
		layout.rows = rows;
		layout.firstRowY = -rows * step * 0.5 + layout.rowHeight * 0.5;
		resize(box, width, height);
		MenuFunctions.ListManager_fnInitList(box, layout);
		// (it was made with more rows before)
		final items:LuaList<Dynamic> = LuaList.of(box);
		for (i in rows...rowsBefore) items[i] = null;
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

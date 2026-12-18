package vpm;

import menulib.Call;
import menulib.Element;
import menulib.Hooks;
import menulib.LuaList;
import menulib.LuaValue;
import menulib.MenuFunctions;

/** Every map at once: a list that fills a wide window in columns.

	To the game it stays an ordinary list: "item i of so many shown". The 1.3 patch's picking of
	several maps, its colors and its era and mode code all count on that. Only where an item is
	drawn changes, line by line from the left, and the list scrolls by lines. **/
class MapGrid {
	// the window's frame, and room for the scrollbar
	static inline final FRAME_WIDTH = 24;
	static inline final FRAME_HEIGHT = 26;

	static inline final MIN_THUMB = 6;

	/** The lines go this far apart when there are few maps. **/
	static inline final MAX_STEP = 20;

	public static function start():Void {
		instead("ListManager_fnAutoscroll", (grid, call) -> scroll(grid, !LuaValue.isTrue(call.arguments[3])));
		instead("ListManager_fnFillContents", (grid, _) -> fill(grid));
		instead("ListManager_fnNavUp", (grid, _) -> move(grid, -1));
		instead("ListManager_fnNavDown", (grid, _) -> move(grid, 1));
		// (this one is not given the items)
		Hooks.around("ListManager_fnMoveCursor", call -> {
			final layout:Null<GridLayout> = call.arguments[1];
			if (layout == null || layout.columns == null) return null;
			call.skip();
			placeCursors(call.arguments[0], layout);
			return null;
		});
	}

	/** Turns a list that is made already into a grid with as many lines as fit. `count` is how
		many maps there will be, if that is known: the lines use the room that leaves. For
		before the screen is added. **/
	public static function make(box:ListWindow, layout:GridLayout, width:Float, height:Float, columns:Int, count:Int):Void {
		final inner = width - FRAME_WIDTH;
		final tightest = layout.rowHeight + (layout.ownGap ?? layout.rowGap);
		if (layout.ownGap == null) layout.ownGap = layout.rowGap;
		final roomy = (height - FRAME_HEIGHT) / Math.max(1, Math.ceil(count / columns));
		final step = count == 0 ? tightest : Math.max(tightest, Math.min(MAX_STEP, Math.floor(roomy)));
		layout.gap = step - layout.rowHeight;
		final lines = Math.floor((height - FRAME_HEIGHT) / step);
		final columnWidth = inner / columns;

		// the game makes all of the items, one below the other
		layout.width = columnWidth;
		layout.rows = lines * columns;
		layout.page = columns * Std.int(Math.max(1, Math.floor(lines * 0.5)));
		layout.firstRowY = -lines * step * 0.5 + layout.rowHeight * 0.5;
		MenuFunctions.ListManager_fnInitList(box, layout);
		layout.columns = columns;
		layout.lines = lines;
		layout.columnWidth = columnWidth;

		ListWindows.resize(box, width, height);
		final middle = (layout.x ?? 0) - MenuFunctions.gListboxSliderWidth * 0.5; // where it put them
		final left = middle - columns * columnWidth * 0.5;
		final items:LuaList<Element> = LuaList.of(box);
		for (i in 0...layout.rows) {
			final line = Math.floor(i / columns);
			final column = i - line * columns;
			final item = items[i];
			item.x = (item.x ?? 0) + left + (column + 0.5) * columnWidth - middle;
			item.y = (item.y ?? 0) + (line - i) * step;
		}
		box.cursor.x2 = left + 0.5 * columnWidth;
		if (box.highlight != null) box.highlight.x2 = box.cursor.x2;
		if (box.slider != null) {
			layout.sliderBottom = layout.sliderTop + lines * step;
			box.slider.x = middle + columns * columnWidth * 0.5;
			box.slider.bottom = layout.sliderBottom;
			box.slider.clickHeight = layout.sliderBottom - layout.sliderTop;
			if (box.sliderThumb != null) box.sliderThumb.x = box.slider.x;
		}
	}

	/** Runs `run` in place of one of the game's functions, when that is for a grid. **/
	static function instead(name:String, run:(grid:Grid, call:Call) -> Void):Void
		Hooks.around(name, call -> {
			final box:Null<ListWindow> = call.arguments[0];
			final layout:Null<GridLayout> = call.arguments[2] ?? cast box?.layout;
			if (layout == null || layout.columns == null) return null;
			call.skip();
			run({box: box, items: call.arguments[1] ?? box.contents, layout: layout}, call);
			return null;
		});

	static function scroll(grid:Grid, redraw:Bool):Void {
		final layout = grid.layout;
		final count = grid.items.length;
		var first = layout.firstShown ?? 1;
		if (layout.selected != null) {
			if (count > 0 && layout.selected > count) {
				layout.selected = count;
				layout.cursor = count;
			}
			if (first > layout.selected) first = layout.selected;
			if (first + layout.rows <= layout.selected) first = layout.selected + 1 - layout.rows;
		}

		// the start of a line, with the picked item in view and no empty lines at the end
		final columns = layout.columns;
		first = Math.floor((Math.max(first, 1) - 1) / columns) * columns + 1;
		if (layout.selected != null && layout.selected > first + layout.rows - 1) first += columns;
		final lastFirst = Math.max(1, (Math.ceil(count / columns) - layout.lines) * columns + 1);
		layout.firstShown = Std.int(Math.min(first, lastFirst));

		if (redraw) MenuFunctions.ListManager_fnFillContents(grid.box, grid.items, layout);
		MenuFunctions.ListManager_fnMoveCursor(grid.box, layout);
	}

	static function fill(grid:Grid):Void {
		final box = grid.box;
		final layout = grid.layout;
		scroll(grid, false);
		box.contents = grid.items;
		box.layout = layout;
		final rows:LuaList<Element> = LuaList.of(box);
		final count = grid.items.length;
		for (i in 0...layout.rows) {
			final number = layout.firstShown + i; // (from 1)
			if (number > count) {
				layout.fillRow(rows[i], null, false, null, null, null, null);
				continue;
			}
			final isPicked = number == layout.selected;
			final color = isPicked ? RowColors.gSelectedTextColor : RowColors.gUnselectedTextColor;
			final alpha = isPicked ? RowColors.gSelectedTextAlpha : RowColors.gUnselectedTextAlpha;
			layout.fillRow(rows[i], grid.items[number - 1], isPicked, color[0], color[1], color[2], alpha);
		}
		MenuFunctions.ListManager_fnMoveCursor(box, layout);
		if (box.sliderThumb != null) placeThumb(box, layout, count);
		if (layout.cursor != null) MenuFunctions.gCurListboxLayout = layout;
	}

	static function placeThumb(box:ListWindow, layout:GridLayout, count:Int):Void {
		final lines = Math.max(1, Math.ceil(count / layout.columns));
		final first = (layout.firstShown - 1) / layout.columns;
		final height = layout.sliderBottom - layout.sliderTop;
		final top = layout.sliderTop + height * (first / lines);
		final end = layout.sliderTop + height * ((first + Math.min(layout.lines, lines)) / lines);
		final bottom = Math.max(end, top + MIN_THUMB);
		box.thumbTop = (top - layout.sliderTop) / height;
		box.thumbBottom = (bottom - layout.sliderTop) / height;
		MenuFunctions.IFImage_fnSetTexturePos(box.sliderThumb, 0, top, MenuFunctions.gListboxSliderWidth, bottom);
	}

	/** The arrow keys go a whole line up or down. **/
	static function move(grid:Grid, lines:Int):Void {
		final to = (grid.layout.selected ?? 1) + lines * grid.layout.columns;
		if (to < 1 || to > grid.items.length) return;
		MenuFunctions.ifelm_shellscreen_fnPlaySound("shell_select_change");
		grid.layout.selected = to;
		MenuFunctions.ListManager_fnAutoscroll(grid.box, grid.items, grid.layout);
	}

	static function placeCursors(box:ListWindow, layout:GridLayout):Void {
		if (box.highlight != null) {
			if (layout.cursor != null && layout.cursor != layout.selected)
				placeCursor(box.highlight, layout, layout.cursor, (layout.highlightOffset ?? 0) + 4);
			else
				box.highlight.visible = false;
		}
		if (layout.selected != null) placeCursor(box.cursor, layout, layout.selected, 4);
	}

	static function placeCursor(cursor:ListCursor, layout:GridLayout, number:Int, offset:Float):Void {
		final i = number - layout.firstShown;
		cursor.visible = i >= 0 && i < layout.rows;
		if (i < 0 || i >= layout.rows) return;
		final line = Math.floor(i / layout.columns);
		final column = i - line * layout.columns;
		cursor.moveTo(cursor.x2 + column * layout.columnWidth, layout.firstRowY + line * (layout.rowHeight + layout.rowGap) + offset);
	}
}

private typedef Grid = {
	final box:ListWindow;
	final items:LuaList<Dynamic>;
	final layout:GridLayout;
}

extern class GridLayout extends ListLayout {
	// ours; only a grid has them

	@:native("vpm_cols") var columns:Null<Int>;
	@:native("vpm_rows") var lines:Int;
	@:native("vpm_colW") var columnWidth:Float;

	/** The game's gap between rows, before we changed it. **/
	@:native("vpm_gap") var ownGap:Null<Float>;

	/** The same as `rowGap`, to change it. **/
	@:native("ySpacing") var gap:Float;
}

/** Lists of red, green and blue. **/
@:native("_G")
private extern class RowColors {
	static final gSelectedTextColor:LuaList<Float>;
	static final gUnselectedTextColor:LuaList<Float>;
	static final gSelectedTextAlpha:Float;
	static final gUnselectedTextAlpha:Float;
}

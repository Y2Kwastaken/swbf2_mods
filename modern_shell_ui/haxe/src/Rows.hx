import PatchMenus;
import menulib.Element;
import menulib.Hooks;
import menulib.Image;
import menulib.LuaList;
import menulib.Text;

/** The Mode and Era checkboxes as two rows above the settings tabs. The patch has them in
	columns. **/
class Rows {
	static inline final BOX_X = 10; // in a checkbox item: where its box is
	static inline final TEXT_X = 50; // and its text
	static inline final MAX_TEXT = 170;
	static inline final GAP = 22;
	static inline final MIN_GAP = 8; // closer than this and the row takes another line
	static inline final WRAPPED_GAP = 14;

	/** Makes the labels and puts everything roughly in place, before the screen is added.
		`layout` does the rest when the names and their widths are known. **/
	public static function build(screen:MapSelectScreen):Void {
		final wide = screen.wide;
		if (wide == null) return;

		if (screen.modeBox != null) {
			screen.modeLabel = label(wide, "ifs.missionselect.selectmode", MapSelectPlaces.MODE_Y);
			screen.modeBox.x = wide.x0;
			screen.modeBox.y = -wide.top - 27; // so that a checkbox's y is its line's
			var x = 0;
			for (mode in modesOf(screen)) {
				mode.x = x;
				mode.y = MapSelectPlaces.MODE_Y;
				x += 110;
			}
		}

		final eras = PatchMenus.custom_BuildEraList(screen);
		if (eras.length > 0) {
			screen.eraLabel = label(wide, "ifs.missionselect.selectera", MapSelectPlaces.ERA_Y);
			var x = wide.x0;
			for (era in eras) {
				if (era.box != null) {
					era.box.x = x;
					era.box.y = eraY(wide, MapSelectPlaces.ERA_Y);
				}
				x += 150;
			}
		}

		Hooks.after("custom_ShowHideGameModes", layout);
		Hooks.after("custom_ShowHideGameModesMulti", layout);
		Hooks.after("ifs_missionselect_pcMulti_fnShowHostOptionButton", SettingTabs.layout);
	}

	/** Packs the checkboxes that are shown. Each row is one line normally; with many shown
		(several maps picked) it takes more, and the lines close up. **/
	public static function layout(screen:MapSelectScreen):Void {
		final wide = screen.wide;
		if (wide == null) return;

		final modes = [for (m in modesOf(screen)) if (m != null && m.visible) new CheckItem(m, m.checkbox, m.text)];
		final eras = [
			for (era in PatchMenus.custom_BuildEraList(screen)) {
				final b = era.box;
				if (b != null && b.visible) new CheckItem(b, b.checkbox, b.text);
			}
		];
		final modeLines = pack(modes, wide.rowMax);
		final eraLines = pack(eras, wide.rowMax);

		// (an empty row keeps its line, for the label)
		final firstEra = modeLines.length > 0 ? modeLines.length : 1;
		final lines = firstEra + (eraLines.length > 0 ? eraLines.length : 1);
		final step = (MapSelectPlaces.LINES_BOTTOM - MapSelectPlaces.LINES_TOP) / (lines - 1);
		function lineY(line:Int):Float {
			if (lines > 2) return MapSelectPlaces.LINES_TOP + line * step;
			return line == 0 ? MapSelectPlaces.MODE_Y : MapSelectPlaces.ERA_Y;
		}

		for (n => line in modeLines)
			for (item in line) item.place(item.x, lineY(n));
		for (n => line in eraLines)
			for (item in line) item.place(wide.x0 + item.x, eraY(wide, lineY(firstEra + n)));
		if (screen.modeLabel != null) screen.modeLabel.moveTo(wide.labelX, labelY(wide, lineY(0)));
		if (screen.eraLabel != null) screen.eraLabel.moveTo(wide.labelX, labelY(wide, lineY(firstEra)));
	}

	/** Puts items next to each other on lines of at most `width`: the gaps shrink first, and
		only then does a line wrap. **/
	static function pack(items:Array<CheckItem>, width:Float):Array<Array<CheckItem>> {
		if (items.length == 0) return [];
		var total = 0.0;
		for (item in items) total += item.width;

		var gap:Float = GAP;
		if (items.length > 1) gap = Math.min(GAP, (width - total) / (items.length - 1));
		final wrap = gap < MIN_GAP;
		if (wrap) gap = WRAPPED_GAP;

		var line:Array<CheckItem> = [];
		final lines = [line];
		var x = 0.0;
		for (item in items) {
			if (wrap && x > 0 && x + item.width > width) {
				line = [];
				lines.push(line);
				x = 0;
			}
			item.x = x;
			line.push(item);
			x += item.width + gap;
		}
		return lines;
	}

	static inline function modesOf(screen:MapSelectScreen):LuaList<ModeBox>
		return LuaList.of(screen.modeBox);

	// an era's checkbox sits 30 below its own y, a label is 18 tall
	static inline function eraY(wide:WideLayout, lineY:Float):Float
		return lineY - wide.top - 30;

	static inline function labelY(wide:WideLayout, lineY:Float):Float
		return lineY - wide.top - 9;

	static function label(wide:WideLayout, key:String, lineY:Float):Text
		return Text.create({x: wide.labelX, y: labelY(wide, lineY), width: 66, height: 18, key: key});
}

/** A checkbox with its name, on its way to a place in a row. **/
@:access(Rows)
private class CheckItem {
	public final width:Float;

	/** From the start of the row. **/
	public var x = 0.0;

	final box:Element;
	final checkbox:Null<Image>;

	public function new(box:Element, checkbox:Null<Image>, text:Text) {
		this.box = box;
		this.checkbox = checkbox;
		width = Rows.TEXT_X + Math.min(text.widthOr(90), Rows.MAX_TEXT);
	}

	/** Also ends the click area where the text ends. (The patch makes it 100 or 150 wider
		than the checkbox, which in a row can cover the next one.) **/
	public function place(x:Float, y:Float):Void {
		box.moveTo(x, y);
		if (checkbox != null) checkbox.setClickArea(1, 1, width - Rows.BOX_X, 14);
	}
}

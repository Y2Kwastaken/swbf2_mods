import ListWindows.TextBoxWindow;
import MapGrid.GridLayout;
import PatchMenus;
import bf2lib.LuaTools;
import menulib.Button;
import menulib.Element;
import menulib.Hooks;
import menulib.Image;
import menulib.LuaValue;
import menulib.MenuFunctions;
import menulib.ScreenName;
import menulib.Text;

/** Instant Action and Create Game on a wide screen: Mode, Era and the settings in rows across
	the top, all maps in a grid, and the playlist with a big Launch button on the right.

	The 1.3 patch makes both screens with the same functions, for 4:3. This moves what it made,
	just before the screen is added. `MapSelectPlaces` has all the numbers. **/
class MapSelect {
	static inline final MIN_MARGIN = 40;

	/** Parts near the edges count from a safe zone: this far down, and 4% of the width in. **/
	static inline final ZONE_Y = 30;

	static inline final ZONE_X = 0.04;

	/** Far enough away not to be seen. **/
	static inline final GONE = -3000;

	static inline final LAUNCH_PICTURE = "bfm_launch_bg";
	static inline final LAUNCH_TEXTURE = "bfm_btn_primary";
	static final launchText = {red: 30, green: 22, blue: 10};

	/** The game draws a button this much wider than it says. **/
	static inline final BUTTON_EDGES = 16;

	static final scripts = [CreateGame, InstantAction].map(name -> (name : String).toLowerCase());

	/** Parts that get a place of their own below. **/
	static final placed = [
		"MapListbox", "ModeListbox", "EraListbox", "PlayListbox", "map_buttons", "mode_checkbox", "InfoboxBot", "cheatBorder", "cheatBox",
		"cheatOutput", "option_buttons", "_Tabs2", "Map", "ProfileNameText", "SourceText", "EditContainer", "EditPwdContainer", "source_button",
		"source_listbox", "LoginAsText1", "LoginAsText2", "Gamespy_IconL", "Gamespy_IconR",
	];

	/** Whether the script of one of the two is running, and they get this layout. **/
	public static function isBeingMade():Bool
		return Widescreen.isScriptCompatible && Widescreen.margin >= MIN_MARGIN && scripts.contains(Widescreen.script);

	public static function start():Void
		// no movie of the picked map: the patch plays it in a place that is on the grid
		Hooks.around("ifelem_shellscreen_fnStartMovie", call -> {
			final isFullScreen = call.arguments.length > 3 && LuaValue.isTrue(call.arguments[3]);
			final screen:Null<MapSelectScreen> = cast MenuFunctions.gCurScreenTable;
			if (!isFullScreen && screen?.wide != null) call.skip();
			return null;
		});

	/** Call this before one of the two is added. **/
	public static function arrange(screen:MapSelectScreen):Void
		if (isBeingMade() && screen.wide == null && screen.mapBox != null && PatchMenus.ifs_mspc_MapList_layout != null)
			new MapSelect(screen).run();

	final screen:MapSelectScreen;

	// from the left edge of the whole screen
	final right:Float;
	final panelLeft:Float;
	final panelMiddle:Float;
	final gridRight:Float;

	final zoneX:Float;

	/** Where the buttons below the grid start. **/
	var stripRight:Float;

	function new(screen:MapSelectScreen) {
		this.screen = screen;
		final width = 800 + 2 * Widescreen.margin;
		zoneX = width * ZONE_X;
		right = width - MapSelectPlaces.LEFT;
		panelLeft = right - MapSelectPlaces.PANEL_WIDTH;
		panelMiddle = panelLeft + MapSelectPlaces.PANEL_WIDTH * 0.5;
		gridRight = panelLeft - MapSelectPlaces.PANEL_GAP;
		stripRight = gridRight - 330;
	}

	function run():Void {
		if (!makeGrid()) return;
		final isHosting = screen.sessionName != null || screen.password != null;
		final rowEnd = isHosting ? gridRight : right; // (a host types the session's name there)
		screen.wide = cast LuaTools.plain({
			x0: x(MapSelectPlaces.ROW_X) - 11,
			zy: ZONE_Y,
			lblX: x(MapSelectPlaces.LEFT),
			rowMax: rowEnd - MapSelectPlaces.ROW_X,
		});
		moveOthers();
		makeRows();
		if (screen.playlistBox != null && PatchMenus.ifs_mspc_PlayList_layout != null) placePlaylist();
		if (screen.buttons != null) placeButtons();
		if (screen.info != null) placeInfo();
		placeTextField(screen.sessionName, MapSelectPlaces.MODE_Y);
		placeTextField(screen.password, MapSelectPlaces.ERA_Y);
		if (screen.source != null) placeSource();
		final stripLeft = screen.loginText == null ? MapSelectPlaces.LEFT : placeLogin();
		if (screen.cheatBorder != null) placeCheatBox(stripLeft);
		DebugMouse.start(screen);
		listen();
	}

	// From the whole screen's top left to what these screens count from.

	inline function x(onScreen:Float):Float
		return onScreen - Widescreen.margin - zoneX;

	inline function y(onScreen:Float):Float
		return onScreen - ZONE_Y;

	function makeGrid():Bool {
		final box = screen.mapBox;
		final width = gridRight - MapSelectPlaces.LEFT;
		final height = MapSelectPlaces.GRID_BOTTOM - MapSelectPlaces.GRID_TOP;
		box.x = x(MapSelectPlaces.LEFT + width * 0.5);
		box.y = y(MapSelectPlaces.GRID_TOP + height * 0.5);
		if (!MapGrid.make(box, PatchMenus.ifs_mspc_MapList_layout, width, height, MapSelectPlaces.MIN_COLUMN)) return false;
		if (box.title != null) box.title.y = -5000;
		return true;
	}

	/** Everything that has no place of its own: what was at the left or right of the 4:3 screen
		goes to the left or right of the wide one. **/
	function moveOthers():Void {
		final eras = [for (era in PatchMenus.custom_BuildEraList(screen)) era.box];
		for (name => part in Part.of(screen)) {
			if (placed.contains(name) || LuaValue.isTrue(part.isFullWidth) || Lambda.exists(eras, box -> (box : Element) == part)) continue;
			final x:Null<Float> = part.x;
			if (x == null) continue;
			final isFromLeft = part.screenX == 0;
			if ((isFromLeft || part.screenX == null) && x < 150) part.x = x - Widescreen.margin;
			else if (isFromLeft && x >= 300) part.x = x + Widescreen.margin;
		}
	}

	function makeRows():Void {
		// the patch has them in boxes, and a small picture of the map
		for (box in [screen.modeList, screen.eraList, screen.preview]) if (box != null) box.x = GONE;
		Rows.build(screen);

		final label = screen.settingsLabel;
		if (label != null) {
			label.x = x(MapSelectPlaces.LEFT) + 80;
			label.y = y(MapSelectPlaces.SETTINGS_Y) - 20 - (label.text?.height ?? 19) * 0.5;
		}
		if (screen.settingTabBox != null) screen.settingTabBox.x = -Widescreen.margin;
	}

	function placePlaylist():Void {
		final height = MapSelectPlaces.PLAYLIST_BOTTOM - MapSelectPlaces.PLAYLIST_TOP;
		screen.playlistBox.x = x(panelMiddle);
		screen.playlistBox.y = y(MapSelectPlaces.PLAYLIST_TOP + height * 0.5);
		ListWindows.resizeList(screen.playlistBox, PatchMenus.ifs_mspc_PlayList_layout, MapSelectPlaces.PANEL_WIDTH, height);
	}

	function placeButtons():Void {
		final buttons = screen.buttons;

		// below the grid, from the right
		final add = buttons["add_btn"];
		final all = buttons["select_btn"];
		final addWidth = drawnWidth(add, 150);
		final allWidth = drawnWidth(all, 150);
		placeButton(add, gridRight - addWidth * 0.5, MapSelectPlaces.STRIP_Y);
		placeButton(all, gridRight - addWidth - 10 - allWidth * 0.5, MapSelectPlaces.STRIP_Y);
		stripRight = gridRight - addWidth - 10 - allWidth;

		// below the playlist
		final remove = buttons["remove_btn"];
		final removeAll = buttons["remove_all_btn"];
		final removeWidth = drawnWidth(remove, 90);
		placeButton(remove, panelLeft + removeWidth * 0.5, MapSelectPlaces.REMOVE_Y);
		placeButton(removeAll, panelLeft + removeWidth + 6 + drawnWidth(removeAll, 104) * 0.5, MapSelectPlaces.REMOVE_Y);
		// (the x of these two is their left edge)
		placeButton(buttons["up_btn"], right - 45, MapSelectPlaces.REMOVE_Y - 10);
		placeButton(buttons["down_btn"], right - 20, MapSelectPlaces.REMOVE_Y - 10);
		SetupButtons.build(screen, x(panelLeft) - screen.buttonBox.x, y(MapSelectPlaces.SETUPS_Y) - screen.buttonBox.y, MapSelectPlaces.PANEL_WIDTH, removeAll?.height ?? 25);
		for (button in [add, all, remove, removeAll]) if (button != null) button.fitClickArea();

		final launch:Null<LaunchButton> = cast buttons["launch_btn"];
		if (launch == null || launch.width != MapSelectPlaces.PANEL_WIDTH) return;
		placeButton(launch, panelMiddle, MapSelectPlaces.LAUNCH_Y);
		// its text is dark, and the game would color it again each time the mouse is on it
		if (launch.launchLabel != null) launch.launchLabel.keepsColor = LuaValue.flag(true);
		buttons[LAUNCH_PICTURE] = cast Image.create({
			texture: LAUNCH_TEXTURE,
			x: launch.x,
			y: launch.y,
			width: MapSelectPlaces.PANEL_WIDTH,
			height: MapSelectPlaces.LAUNCH_HEIGHT,
			depth: 250,
		});
	}

	function placeButton(button:Null<Button>, onScreenX:Float, onScreenY:Float):Void {
		if (button == null) return;
		button.x = x(onScreenX) - screen.buttonBox.x;
		button.y = y(onScreenY) - screen.buttonBox.y;
	}

	static inline function drawnWidth(button:Null<Button>, fallback:Float):Float
		return (button?.width ?? fallback) + BUTTON_EDGES;

	/** The description of what the mouse is on. **/
	function placeInfo():Void {
		final info = screen.info;
		info.x = x(panelLeft + 5);
		info.y = y(MapSelectPlaces.INFO_TOP + 6);
		if (info.window != null) {
			final height = MapSelectPlaces.INFO_BOTTOM - MapSelectPlaces.INFO_TOP;
			info.window.x = x(panelMiddle) - info.x;
			info.window.y = y(MapSelectPlaces.INFO_TOP + height * 0.5) - info.y;
			MenuFunctions.gButtonWindow_fnSetSize(info.window, MapSelectPlaces.PANEL_WIDTH, height);
		}
		for (line in [info.line1, info.line2, info.line3])
			if (line != null && line.width != null) line.width = MapSelectPlaces.PANEL_WIDTH - 16;
	}

	/** The session's name and password, at the top of the panel. **/
	function placeTextField(field:Null<TextField>, onScreenY:Float):Void {
		if (field == null) return;
		final labelWidth = 110;
		final width = MapSelectPlaces.PANEL_WIDTH - 106;
		field.screenX = 0;
		field.screenY = 0;
		field.x = x(panelLeft + 106 + width * 0.5);
		field.y = y(onScreenY) - 19.5; // (the box is that far below)
		final box = field.nameBox ?? field.passwordBox;
		if (box != null) ListWindows.resizeTextBox(box, width);
		final label = field.nameLabel ?? field.passwordLabel;
		if (label != null) {
			label.width = labelWidth;
			label.x = -width * 0.5 - 6 - labelWidth;
		}
	}

	/** Internet or LAN, with its drop-down list. **/
	function placeSource():Void {
		final source = screen.source;
		final fromX = source.x;
		final fromY = source.y;
		source.x = x(right - drawnWidth(source, 190) * 0.5);
		source.y = y(MapSelectPlaces.SETTINGS_Y);
		final list = screen.sourceList;
		if (list != null) {
			list.x += source.x - fromX;
			list.y += source.y - fromY;
		}
	}

	/** Who is logged in and the online logo, at the start of the strip below the grid. Gives back
		where the rest of the strip starts. **/
	function placeLogin():Float {
		final textWidth = 150;
		final logoWidth = 128;
		final login = screen.loginText;
		login.x = x(MapSelectPlaces.LEFT);
		login.y = y(MapSelectPlaces.STRIP_Y) - 13;
		if (screen.loginName != null) {
			screen.loginName.x = login.x;
			screen.loginName.y = login.y + 12;
		}
		final logoLeft = MapSelectPlaces.LEFT + textWidth;
		for (half in [screen.logoLeft, screen.logoRight]) {
			if (half == null) continue;
			half.screenX = 0;
			half.x = x(logoLeft + logoWidth / 2); // (one is left of its x, the other right)
			half.y = y(MapSelectPlaces.STRIP_Y + 16);
		}
		return logoLeft + logoWidth + 12;
	}

	/** The 1.3 patch's box for cheats gets the rest of the strip. **/
	function placeCheatBox(left:Float):Void {
		final border = screen.cheatBorder;
		final end = stripRight - 12;
		final moveX = x((left + end) * 0.5) - border.x;
		final moveY = y(MapSelectPlaces.STRIP_Y) - border.y;
		border.x += moveX;
		border.y += moveY;
		MenuFunctions.gButtonWindow_fnSetSize(border, end - left, MapSelectPlaces.CHEAT_BOX_HEIGHT);
		if (screen.cheatBox != null) {
			screen.cheatBox.x += moveX;
			screen.cheatBox.y += moveY;
		}
		final output = screen.cheatOutput;
		if (output != null) {
			output.width = end - left - 20;
			output.height = 20;
			output.x = x(left + 10);
			output.y = y(MapSelectPlaces.STRIP_Y) - 10;
		}
	}

	function listen():Void {
		var isLit:Null<Bool> = null;
		screen.onEnter((screen:MapSelectScreen, _) -> {
			Rows.layout(screen);
			SettingTabs.layout(screen);
			isLit = null;
			final launch:Null<LaunchButton> = cast screen.buttons?.get("launch_btn");
			if (launch == null || launch.launchLabel == null || !LuaValue.isTrue(launch.launchLabel.keepsColor)) return;
			MenuFunctions.IFFlashyText_fnSetTextColor(launch.launchLabel, launchText.red, launchText.green, launchText.blue);
			launch.launchLabel.setColor(launchText.red, launchText.green, launchText.blue);
		});
		screen.onUpdate((screen:MapSelectScreen, _) -> {
			final picture:Null<Image> = cast screen.buttons?.get(LAUNCH_PICTURE);
			final isHot = screen.currentButton == MapSelectButtons.LAUNCH;
			if (picture == null || isHot == isLit) return;
			isLit = isHot;
			picture.setTexture(isHot ? LAUNCH_TEXTURE + "_sel" : LAUNCH_TEXTURE);
		});
	}
}

private extern class LaunchButton extends Button {
	@:native("label") final launchLabel:Null<LaunchLabel>;
}

private extern class LaunchLabel extends Text {
	@:native("bManagedColor") var keepsColor:LuaValue;
}

package vpm;

import bf2lib.LuaTools;
import menulib.Button;
import menulib.Element;
import menulib.Hooks;
import menulib.Image;
import menulib.LuaList;
import menulib.LuaValue;
import menulib.MenuFunctions;
import menulib.ScreenName;
import vpm.PatchMenus;

/** Instant Action and Create on a wide screen: the settings at the left, all maps in three
	columns, Mode and Era in their frames, and the playlist with a big Launch button at the
	right.

	The 1.3 patch makes both screens with the same functions, for 4:3. This moves what it made,
	just before the screen is added. `MapSelectPlaces` has all the numbers. **/
class MapSelect {
	public static final CREATE_SCRIPT = (CreateGame : String).toLowerCase();
	static final INSTANT_ACTION_SCRIPT = (InstantAction : String).toLowerCase();

	/** How much wider than 4:3 the screen has to be: at 16:10 it is twice this. **/
	static inline final MIN_MARGIN = 40;

	/** Goes over the whole screen already. **/
	static inline final BACKGROUND = "bg";

	// how wide the labels on Create are
	static inline final NAME_LABEL = 112;
	static inline final PASSWORD_LABEL = 82;

	/** The Launch button's background is a picked tab, in three pieces. **/
	static final launchPieces = ["headerbuttonleft", "headerbuttonmid", "headerbuttonright"];

	/** Parts that get a place of their own below. **/
	static final placed = [
		"MapListbox", "ModeListbox", "EraListbox", "PlayListbox", "map_buttons", "mode_checkbox", "InfoboxBot", "cheatBorder", "cheatBox",
		"cheatOutput", "option_buttons", "_Tabs2", "Map", "ProfileNameText", "SourceText", "EditContainer", "EditPwdContainer", "source_button",
		"source_listbox", "LoginAsText1", "LoginAsText2", "Gamespy_IconL", "Gamespy_IconR",
	];

	/** Whether the script of one of the two is running, and they get this layout. **/
	public static function isBeingMade():Bool
		return Widescreen.isScriptCompatible && Widescreen.margin >= MIN_MARGIN
			&& (Widescreen.script == CREATE_SCRIPT || Widescreen.script == INSTANT_ACTION_SCRIPT);

	public static function start():Void
		// no movie of the picked map: in a wide menu the game draws it over half the screen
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

	/** Where the maps, modes and so on start, in pixels. **/
	final top:Float;

	function new(screen:MapSelectScreen) {
		this.screen = screen;
		top = MapSelectPlaces.top(Widescreen.script == CREATE_SCRIPT);
	}

	function run():Void {
		placeMaps();
		moveOthers();
		placeChecks();
		if (screen.playlistBox != null && PatchMenus.ifs_mspc_PlayList_layout != null) placePlaylist();
		if (screen.buttons != null) placeButtons();
		placeLeft();
		if (screen.source != null) placeSource();
		placeTextField(screen.sessionName, MapSelectPlaces.NAME_LEFT, MapSelectPlaces.NAME_WIDTH, sourceRight());
		placeTextField(screen.password, MapSelectPlaces.PASSWORD_LEFT, MapSelectPlaces.PASSWORD_WIDTH,
			x(MapSelectPlaces.NAME_LEFT + MapSelectPlaces.NAME_WIDTH));
		if (screen.loginText != null) placeLogin();
		CheckLists.start();
		screen.onEnter((screen:MapSelectScreen, _) -> {
			CheckLists.layout(screen);
			SettingTabs.layout(screen);
		});
	}

	static inline function x(pixels:Float):Float
		return Places.partX(pixels);

	static inline function y(pixels:Float):Float
		return Places.partY(pixels);

	function placeMaps():Void {
		final box = screen.mapBox;
		final layout = PatchMenus.ifs_mspc_MapList_layout;
		final width = Places.w(MapSelectPlaces.MAPS_WIDTH);
		final bottom = y(MapSelectPlaces.MAPS_BOTTOM);
		final frameTop = ListWindows.place(box, x(MapSelectPlaces.MAPS_LEFT), y(top), width, bottom);
		MapGrid.make(box, layout, width, bottom - frameTop, MapSelectPlaces.MAPS_COLUMNS, countMaps());
		OwnLayout.keep(screen, layout);
	}

	/** 0 if the maps are not there yet. **/
	static function countMaps():Int {
		final lists = [PatchMenus.sp_missionselect_listbox_contents, PatchMenus.mp_missionselect_listbox_contents];
		var most = 0;
		for (list in lists) most = Std.int(Math.max(most, LuaList.of(cast list).length));
		return most;
	}

	/** Everything that has no place of its own: what was at the left or right of the 4:3 screen
		goes to the left or right of the wide one. **/
	function moveOthers():Void {
		final eras = [for (era in PatchMenus.custom_BuildEraList(screen)) era.box];
		for (name => part in Part.of(screen)) {
			if (name == BACKGROUND || placed.contains(name) || LuaValue.isTrue(part.isFullWidth) || Lambda.exists(eras, box -> (box : Element) == part)) continue;
			final x:Null<Float> = part.x;
			if (x == null) continue;
			final isFromLeft = part.screenX == 0;
			if ((isFromLeft || part.screenX == null) && x < 150) part.x = x - Widescreen.margin;
			else if (isFromLeft && x >= 300) part.x = x + Widescreen.margin;
		}
	}

	function placeChecks():Void {
		final left = x(MapSelectPlaces.CHECKS_LEFT);
		final width = Places.w(MapSelectPlaces.CHECKS_WIDTH);
		final erasTop = top + MapSelectPlaces.ERAS_BELOW;
		if (screen.modeList != null) ListWindows.fit(screen.modeList, left, y(top), width, y(top + MapSelectPlaces.MODES_HEIGHT));
		if (screen.eraList != null) ListWindows.fit(screen.eraList, left, y(erasTop), width, y(MapSelectPlaces.BOTTOM));

		final margin = Places.h(MapSelectPlaces.CHECKS_MARGIN);
		final checksLeft = left + margin;
		screen.wide = cast LuaTools.plain({
			modeX: checksLeft,
			modeTop: frameTop(screen.modeList, y(top)) + margin,
			modeBottom: y(top + MapSelectPlaces.MODES_HEIGHT) - margin,
			eraX: checksLeft,
			eraTop: frameTop(screen.eraList, y(erasTop)) + margin,
			eraBottom: y(MapSelectPlaces.BOTTOM) - margin,
			width: width - 2 * margin,
			tabsTop: top,
		});
	}

	static function frameTop(box:Null<Window>, fallback:Float):Float
		return box == null ? fallback : box.y - (box.height ?? 0) * 0.5;

	function placePlaylist():Void {
		ListWindows.fitList(screen.playlistBox, PatchMenus.ifs_mspc_PlayList_layout, x(MapSelectPlaces.PLAYLIST_LEFT), y(top),
			Places.w(MapSelectPlaces.PLAYLIST_WIDTH), y(MapSelectPlaces.PLAYLIST_BOTTOM));
		OwnLayout.keep(screen, cast PatchMenus.ifs_mspc_PlayList_layout);
	}

	function placeButtons():Void {
		final buttons = screen.buttons;
		final mapButton = MapSelectPlaces.MAP_BUTTON_WIDTH;
		placeButton(buttons["select_btn"], MapSelectPlaces.MAPS_LEFT + mapButton / 2, MapSelectPlaces.MAP_BUTTONS_Y);
		placeButton(buttons["add_btn"], MapSelectPlaces.MAPS_LEFT + MapSelectPlaces.MAPS_WIDTH - mapButton / 2, MapSelectPlaces.MAP_BUTTONS_Y);

		// Remove and Remove All, and the arrows at the other end. (An arrow's x and y are its
		// top left corner.)
		final left = MapSelectPlaces.PLAYLIST_LEFT;
		final right = left + MapSelectPlaces.PLAYLIST_WIDTH;
		final gap = MapSelectPlaces.BUTTON_GAP;
		final arrow = MapSelectPlaces.ARROW_WIDTH;
		placeButton(buttons["remove_btn"], left + MapSelectPlaces.REMOVE_WIDTH / 2, MapSelectPlaces.REMOVE_Y);
		placeButton(buttons["remove_all_btn"], left + MapSelectPlaces.REMOVE_WIDTH + gap + MapSelectPlaces.REMOVE_ALL_WIDTH / 2,
			MapSelectPlaces.REMOVE_Y);
		placeButton(buttons["up_btn"], right - 2 * arrow - gap, MapSelectPlaces.REMOVE_Y - arrow / 2);
		placeButton(buttons["down_btn"], right - arrow, MapSelectPlaces.REMOVE_Y - arrow / 2);

		final box = screen.buttonBox;
		SetupButtons.build(screen, x(left) - box.x, y(MapSelectPlaces.SETUPS_Y) - box.y, Places.w(MapSelectPlaces.PLAYLIST_WIDTH),
			buttons["remove_btn"]?.height ?? 25);
		for (name in ["select_btn", "add_btn", "remove_btn", "remove_all_btn"]) if (buttons[name] != null) buttons[name].fitClickArea();
		placeLaunch(buttons["launch_btn"]);
	}

	function placeLaunch(launch:Null<Button>):Void {
		if (launch == null) return;
		placeButton(launch, MapSelectPlaces.PLAYLIST_LEFT + MapSelectPlaces.PLAYLIST_WIDTH / 2,
			MapSelectPlaces.LAUNCH_TOP + MapSelectPlaces.LAUNCH_HEIGHT / 2);
		final height = Places.h(MapSelectPlaces.LAUNCH_HEIGHT);
		final end = height; // (the ends of a tab are square)
		final width = Places.w(MapSelectPlaces.PLAYLIST_WIDTH);
		final widths = [end, width - 2 * end, end];
		var left = launch.x - width / 2;
		for (i => texture in launchPieces) {
			screen.buttons["vpm_launch" + i] = cast Image.create({
				texture: texture,
				x: left + widths[i] / 2,
				y: launch.y,
				width: widths[i],
				height: height,
				depth: 250,
			});
			left += widths[i];
		}
	}

	function placeButton(button:Null<Button>, pixelsX:Float, pixelsY:Float):Void {
		if (button == null) return;
		button.x = x(pixelsX) - screen.buttonBox.x;
		button.y = y(pixelsY) - screen.buttonBox.y;
	}

	/** Below the settings tabs, which `SettingTabs` places: the info and the cheat box. **/
	function placeLeft():Void {
		if (screen.settingTabBox != null) screen.settingTabBox.x = -Widescreen.margin;
		// (its tab says it already, and the picture is for the movie)
		if (screen.settingsLabel != null) screen.settingsLabel.x = Places.GONE;
		if (screen.preview != null) screen.preview.x = Places.GONE;

		final left = x(MapSelectPlaces.LEFT);
		final width = Places.w(MapSelectPlaces.LEFT_WIDTH);
		final info = screen.info;
		if (info != null) {
			// (Host is only there in Create)
			final tabs = LuaList.of(cast PatchMenus.gPCMultiPlayerSettingsTabsLayout).length - (Widescreen.script == CREATE_SCRIPT ? 0 : 1);
			final infoTop = y(top + tabs * MapSelectPlaces.TAB_STEP + MapSelectPlaces.INFO_GAP);
			final height = y(MapSelectPlaces.INFO_BOTTOM) - infoTop;
			final margin = Places.h(MapSelectPlaces.CHECKS_MARGIN);
			info.x = left + margin;
			info.y = infoTop + margin;
			if (info.window != null) {
				info.window.x = width / 2 - margin;
				info.window.y = height / 2 - margin;
				MenuFunctions.gButtonWindow_fnSetSize(info.window, width, height);
			}
			for (i => line in [info.line1, info.line2, info.line3]) {
				if (line == null) continue;
				line.y = i * Places.h(MapSelectPlaces.INFO_LINE);
				if (line.width != null) line.width = width - 2 * margin;
			}
		}

		final border = screen.cheatBorder;
		if (border == null) return;
		final cheatTop = y(MapSelectPlaces.CHEAT_TOP);
		final cheatBottom = y(MapSelectPlaces.BOTTOM);
		final middleY = (cheatTop + cheatBottom) / 2;
		final moveX = left + width / 2 - border.x;
		final moveY = middleY - border.y;
		border.x += moveX;
		border.y += moveY;
		MenuFunctions.gButtonWindow_fnSetSize(border, width, cheatBottom - cheatTop);
		if (screen.cheatBox != null) {
			screen.cheatBox.x += moveX;
			screen.cheatBox.y += moveY;
		}
		if (screen.cheatOutput != null) {
			screen.cheatOutput.x = left + 10;
			screen.cheatOutput.y = middleY - 10;
			screen.cheatOutput.width = width - 20;
			screen.cheatOutput.height = 20;
		}
	}

	/** Internet or LAN, with its drop-down list. **/
	function placeSource():Void {
		final source = screen.source;
		final fromX = source.x;
		final fromY = source.y;
		final width = (source.width ?? 190) + MapSelectButtons.EDGES;
		source.x = x(MapSelectPlaces.SOURCE_LEFT) + width / 2;
		source.y = y(MapSelectPlaces.SESSION_Y);
		final list = screen.sourceList;
		if (list != null) {
			list.x += source.x - fromX;
			list.y += source.y - fromY;
		}
	}

	/** The right edge of its button, which keeps its size on every screen. **/
	function sourceRight():Float
		return screen.source == null ? 0 : screen.source.x + ((screen.source.width ?? 190) + MapSelectButtons.EDGES) / 2;

	/** The session's name or password, with its label before it. The label starts after
		`labelLeft`, so on a narrower screen the box is shorter. **/
	function placeTextField(field:Null<TextField>, pixelsLeft:Float, pixels:Float, labelLeft:Float):Void {
		if (field == null) return;
		final labelWidth = field.nameBox == null ? PASSWORD_LABEL : NAME_LABEL;
		final left = Math.max(x(pixelsLeft), labelLeft + 4 + labelWidth + 6);
		final width = x(pixelsLeft + pixels) - left;
		final box = field.nameBox ?? field.passwordBox;
		field.screenX = 0;
		field.screenY = 0;
		field.x = left + width * 0.5;
		field.y = y(MapSelectPlaces.SESSION_Y) - (box?.y ?? 0);
		if (box != null) ListWindows.resizeTextBox(box, width);
		final label = field.nameLabel ?? field.passwordLabel;
		if (label != null) {
			label.width = labelWidth;
			label.x = -width * 0.5 - 6 - labelWidth;
		}
	}

	/** Who is logged in. The game's online logo is for a service that is gone. **/
	function placeLogin():Void {
		final login = screen.loginText;
		login.x = x(MapSelectPlaces.LOGIN_LEFT);
		login.y = y(MapSelectPlaces.SESSION_Y) - 21;
		if (screen.loginName != null) {
			screen.loginName.x = login.x;
			screen.loginName.y = login.y + 12;
		}
		for (half in [screen.logoLeft, screen.logoRight]) if (half != null) half.x = Places.GONE;
	}
}

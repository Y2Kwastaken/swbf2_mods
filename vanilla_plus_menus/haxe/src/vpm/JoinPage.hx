package vpm;

import menulib.Button;
import menulib.Call;
import menulib.Element;
import menulib.LuaMap;
import menulib.MenuFunctions;
import menulib.Screen;
import menulib.ScreenName;

/** Join: the servers over the full width, with the filters above them, and the game's info and
	players below.

	The game works out this page from the screen's width, so it gets one that makes the list as
	wide as it should be. What is left to do is to spread things out from top to bottom. **/
class JoinPage {
	// in pixels of a 1920x1080 screen, see `Places`
	static inline final LEFT = 48;
	static inline final WIDTH = 1824;
	static inline final SOURCE_Y = 138;
	static inline final FILTERS_Y = 186;
	static inline final LIST_TOP = 214;
	static inline final LIST_BOTTOM = 726;
	static inline final INFO_TOP = 740;
	static inline final INFO_BOTTOM = 976;
	static inline final BUTTONS_Y = 1012;
	static inline final BUTTON_GAP = 16;
	static inline final LOGIN_TOP = 984;

	/** The game makes the list this much wider than the safe part of the screen. **/
	static inline final LIST_PART = 1.08;

	static final SCRIPT = (JoinGame : String).toLowerCase();

	static function isBeingMade():Bool
		return Widescreen.isOn() && Widescreen.isScriptCompatible && Widescreen.script == SCRIPT;

	/** For the hook on `ScriptCB_GetSafeScreenInfo`. Null when another page is being made. **/
	public static function safeWidth(call:Call):Null<() -> Void>
		return isBeingMade() ? () -> {
			call.results[0] = Places.w(WIDTH) / LIST_PART;
			if (call.results.isNumber(1)) call.results[1] = call.results[1] / Widescreen.scale;
		} : null;

	/** For before the screen is added. **/
	public static function arrange(screen:JoinScreen):Void {
		if (!isBeingMade() || screen.servers == null || Layouts.mpsessionlist_listbox_layout == null) return;

		// the columns' names are on the list's title bar
		final titleBefore = titleTop(screen.servers);
		ListWindows.fitList(screen.servers, Layouts.mpsessionlist_listbox_layout, Places.partX(LEFT) , Places.partY(LIST_TOP), Places.w(WIDTH),
			Places.partY(LIST_BOTTOM));
		screen.servers.screenX = 0;
		if (screen.columnNames != null) screen.columnNames.y += titleTop(screen.servers) - titleBefore;

		final moveFilters = Places.partY(FILTERS_Y) - screen.filters.y;
		for (part in [screen.filters, screen.maps, screen.eras, screen.modes, screen.favorites, screen.kinds, screen.eraPicture, screen.modePicture])
			if (part != null) part.y += moveFilters;
		// these two count from the left edge, and the filters they are on from the middle
		followFilter(screen.eraPicture, screen.filterBoxes["filter_era"], 18);
		followFilter(screen.modePicture, screen.filterBoxes["filter_gamemode"], 9);

		if (screen.source != null) {
			final moveX = Places.partX(LEFT) + (screen.source.width ?? 190) / 2 + MapSelectButtons.EDGES / 2 - screen.source.x;
			final moveY = Places.partY(SOURCE_Y) - screen.source.y;
			for (part in [screen.source, screen.sourceList]) if (part != null) part.x += moveX;
			for (part in [screen.source, screen.sourceList, screen.addressLabel, screen.address, screen.passwordLabel, screen.password])
				if (part != null) part.y += moveY;
		}

		// under the list's left and right end
		if (screen.info != null) fitInfo(screen.info, Layouts.mpsessionlist_serverinfo_layout, Places.middleX(LEFT));
		final taller = screen.players == null ? 0 : fitInfo(screen.players, Layouts.mpsessionlist_playerlist_layout,
			Places.middleX(LEFT + WIDTH) - screen.players.width);
		if (screen.players != null) for (name in ["iconpoints", "iconkills", "icondeaths", "iconheropoints"]) {
			final icon = screen.playerParts[name];
			if (icon != null) icon.y -= taller / 2;
		}

		if (screen.join != null) {
			// red, like Launch
			screen.join.label.backgroundLeft = "headerbuttonleft";
			screen.join.label.backgroundMiddle = "headerbuttonmid";
			screen.join.label.backgroundRight = "headerbuttonright";
		}
		final joinWidth = drawnWidth(screen.join);
		final right = Places.partX(LEFT + WIDTH);
		placeButton(screen.join, right - joinWidth / 2);
		placeButton(screen.refresh, right - joinWidth - Places.w(BUTTON_GAP) - drawnWidth(screen.refresh) / 2);

		if (screen.loginText != null) {
			screen.loginText.x = Places.partX(LEFT);
			screen.loginText.y = Places.partY(LOGIN_TOP);
		}
		if (screen.loginName != null) {
			screen.loginName.x = Places.partX(LEFT);
			screen.loginName.y = Places.partY(LOGIN_TOP) + 12;
		}
		for (half in [screen.logoLeft, screen.logoRight]) if (half != null) half.x = Places.GONE;
	}

	static function titleTop(box:Window):Float
		return box.y + (box.title?.y ?? 0);

	static function followFilter(picture:Null<Element>, filter:Null<Element>, half:Float):Void
		if (picture != null && filter != null) picture.x = Places.partX(960) + filter.x - half;

	/** The boxes below the list keep their width. Gives back how much taller it got. **/
	static function fitInfo(box:ListWindow, layout:Null<ListLayout>, left:Float):Float {
		if (layout == null) return 0;
		final before = box.height ?? 0;
		ListWindows.fitList(box, layout, left, Places.partY(INFO_TOP), box.width, Places.partY(INFO_BOTTOM));
		return box.height - before;
	}

	static function drawnWidth(button:Null<Button>):Float
		return (button?.width ?? 180) + MapSelectButtons.EDGES;

	static function placeButton(button:Null<Button>, x:Float):Void {
		if (button == null) return;
		button.screenX = 0;
		button.screenY = 0;
		button.x = x;
		button.y = Places.partY(BUTTONS_Y);
	}
}

extern class JoinScreen extends Screen {
	@:native("listbox") final servers:Null<ListWindow>;
	@:native("ResortButtons") final columnNames:Null<Element>;
	@:native("DropBoxes") final filters:Element;
	@:native("DropBoxes") final filterBoxes:LuaMap<Element>;

	// the filters' drop-down lists
	@:native("maplistbox") final maps:Null<Element>;
	@:native("eralistbox") final eras:Null<Element>;
	@:native("gamemode_listbox") final modes:Null<Element>;
	@:native("fav_listbox") final favorites:Null<Element>;
	@:native("serverlistbox") final kinds:Null<Element>;

	// the icons of what is picked in two of them
	@:native("Era_Filter_Image") final eraPicture:Null<Element>;
	@:native("GameMode_Filter_Image") final modePicture:Null<Element>;

	/** Internet or LAN, and its drop-down list. **/
	@:native("source_button") final source:Null<Button>;

	@:native("source_listbox") final sourceList:Null<Element>;

	// to join by address
	@:native("IPText") final addressLabel:Null<Element>;
	@:native("IPEdit") final address:Null<Element>;
	@:native("GamePwdText") final passwordLabel:Null<Element>;
	@:native("PasswordEdit") final password:Null<Element>;

	@:native("serverinfo") final info:Null<ListWindow>;
	@:native("playerlist") final players:Null<ListWindow>;
	@:native("playerlist") final playerParts:LuaMap<Element>;

	@:native("donebutton") final join:Null<Button>;
	@:native("refreshbutton") final refresh:Null<Button>;

	@:native("LoginAsText1") final loginText:Null<Element>;
	@:native("LoginAsText2") final loginName:Null<Element>;
	@:native("Gamespy_IconL") final logoLeft:Null<Element>;
	@:native("Gamespy_IconR") final logoRight:Null<Element>;
}

@:native("_G")
private extern class Layouts {
	static final mpsessionlist_listbox_layout:Null<ListLayout>;
	static final mpsessionlist_serverinfo_layout:Null<ListLayout>;
	static final mpsessionlist_playerlist_layout:Null<ListLayout>;
}

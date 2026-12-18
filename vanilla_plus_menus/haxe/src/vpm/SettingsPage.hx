package vpm;

import bf2lib.LuaTools;
import menulib.Button;
import menulib.Image;
import menulib.MenuFunctions;
import menulib.Popup;
import menulib.Screen;
import menulib.Text;
import vpm.MenuLists.NewWindow;
import vpm.PatchMenus.PatchEra;

/** Options > Vanilla Plus: our settings, in four frames. Everything is as in the stock game
	until you change it. `Tabs` makes the tab for it. **/
class SettingsPage {
	public static inline final NAME = "ifs_vpm_settings";

	// in pixels of a 1920x1080 screen, see `Places`
	static inline final LEFT = 48;
	static inline final RIGHT = 972;
	static inline final WIDTH = 900;
	static inline final TOP = 124;
	static inline final SECOND_TOP = 446;
	static inline final FRAME_HEIGHT = 298;
	static inline final MARGIN = 30;
	static inline final LABEL_WIDTH = 236;
	static inline final ROW_HEIGHT = 44;
	static inline final ROW_STEP = 56;
	static inline final FIRST_ROW = 64; // from a frame's title
	static inline final NOTE_BELOW = 246;
	static inline final BOX_SIZE = 28;
	static inline final BOX_GAP = 10;
	static inline final STATUS_Y = 790;
	static inline final RESET_WIDTH = 300;

	static inline final ERA_COLUMNS = 2;
	static inline final ERA_STEP = 37;
	static inline final ERA_FIRST = 58;

	/** There is no room for more. **/
	static inline final MAX_ERAS = 10;

	static inline final BOX_DEPTH = 190;
	static inline final FRAME_DEPTH = 230;

	static inline final RESET = "vpm_reset";
	static inline final STATUS = "vpm_status";
	static inline final ERA = "vpm_era";

	static final rows:Array<SettingRow> = [
		{
			setting: SpaceMaps, name: "Space Maps", left: LEFT, top: SECOND_TOP + FIRST_ROW,
			choices: [{value: "show", name: "Show"}, {value: "hide", name: "Hide"}],
		},
		{
			setting: HideIn, name: "Hide In", left: LEFT, top: SECOND_TOP + FIRST_ROW + ROW_STEP,
			choices: [{value: "ia", name: "Instant Action Only"}, {value: "both", name: "Instant Action + Create"}],
		},
		{
			setting: RememberPicks, name: "Remember Picks", left: LEFT, top: SECOND_TOP + FIRST_ROW + 2 * ROW_STEP,
			choices: [{value: "off", name: "Off"}, {value: "on", name: "On"}],
		},
		{
			setting: FirstPage, name: "First Page", left: RIGHT, top: TOP + FIRST_ROW,
			choices: [
				{value: vpm.FirstPage.CAMPAIGN, name: "Campaign"},
				{value: vpm.FirstPage.INSTANT_ACTION, name: "Instant Action"},
				{value: vpm.FirstPage.JOIN, name: "Join"},
				{value: vpm.FirstPage.LAST_USED, name: "Last Used"},
			],
		},
		{
			setting: SkipLogos, name: "Skip Logos", left: RIGHT, top: TOP + FIRST_ROW + 2 * ROW_STEP,
			choices: [{value: "off", name: "Off"}, {value: "on", name: "On"}],
		},
		{
			setting: HudSize, name: "HUD Size", left: RIGHT, top: SECOND_TOP + FIRST_ROW, columns: 3, isInGame: true,
			choices: [{value: "100", name: "100%"}, {value: "85", name: "85%"}, {value: "70", name: "70%"}],
		},
		{
			setting: HudPanels, name: "Blue HUD Panels", left: RIGHT, top: SECOND_TOP + FIRST_ROW + ROW_STEP, columns: 3, isInGame: true,
			choices: [{value: "on", name: "Show"}, {value: "off", name: "Hide"}],
		},
	];

	/** The eras on the page now. They are known when all addons are loaded. **/
	static var eras:Array<PatchEra> = [];

	final screen:Screen;

	function new(screen:Screen)
		this.screen = screen;

	public static function build():Void {
		final screen = Screen.create({
			section: Options,
			tabs: MenuFunctions.gPCOptionsTabsLayout,
			tab: Tabs.OUR_TAB,
			background: "single_player_option",
		});
		new SettingsPage(screen).fill();
		Backgrounds.fit(cast screen);
		screen.onEnter((screen:Screen, _) -> {
			showAll(screen);
			showStatus(screen, Settings.canSave() ? "" : missing);
		});
		screen.onClick(click);
		screen.add(NAME);
	}

	static final missing = "Changes last until the game closes: Vanilla Plus Menus' dinput8.dll is not in the GameData folder.";

	function fill():Void {
		frame("eras", "Eras to Show", LEFT, TOP);
		frame("maps", "Map List", LEFT, SECOND_TOP);
		frame("start", "Starting the Game", RIGHT, TOP);
		frame("match", "In a Match", RIGHT, SECOND_TOP);
		note("eras", "A map with no era left is hidden too. One era always stays on.", LEFT, TOP);
		note("maps", "Hide In goes for eras too. Playlists and setups keep hidden maps.", LEFT, SECOND_TOP);
		note("match", "HUD changes start with the next map.", RIGHT, SECOND_TOP);

		final eraWidth = (WIDTH - 2 * MARGIN) / ERA_COLUMNS;
		for (i in 0...MAX_ERAS) {
			final line = Std.int(i / ERA_COLUMNS);
			option(ERA + i, "", "check_yes", LEFT + MARGIN + (i % ERA_COLUMNS) * eraWidth, TOP + ERA_FIRST + line * ERA_STEP, eraWidth, ERA_STEP, true);
		}
		for (row in rows) {
			text("vpm_lbl_" + (row.setting : String), row.name, row.left + MARGIN, row.top, LABEL_WIDTH, ROW_HEIGHT, Widescreen.isOn() ? Small : Tiny);
			final width = (WIDTH - 2 * MARGIN - LABEL_WIDTH) / row.columns;
			for (i => choice in row.choices) {
				final line = Std.int(i / row.columns);
				option(row.tag(i), choice.name, "bf2_radiobutton_off", row.left + MARGIN + LABEL_WIDTH + (i % row.columns) * width,
					row.top + line * (ROW_HEIGHT + 2), width, ROW_HEIGHT, false);
			}
		}

		text(STATUS, "", LEFT, STATUS_Y - ROW_HEIGHT / 2, 2 * WIDTH - RESET_WIDTH, ROW_HEIGHT, Tiny);
		screen.center.addButton(Button.create({
			tag: RESET,
			text: "Reset to Defaults",
			x: Places.middleX(RIGHT + WIDTH - RESET_WIDTH / 2),
			y: Places.middleY(STATUS_Y),
			width: Places.w(RESET_WIDTH),
			height: 19,
			font: Tiny,
		}));
		screen.currentButton = RESET;
	}

	function frame(name:String, title:String, left:Float, top:Float):Void {
		final window = NewWindow.NewButtonWindow(LuaTools.plain({
			ZPos: FRAME_DEPTH,
			width: Places.w(WIDTH),
			height: 100,
			titleText: "common.none",
			font: "gamefont_small",
		}));
		window.title.setText(title);
		ListWindows.fit(window, Places.middleX(left), Places.middleY(top), Places.w(WIDTH), Places.middleY(top + FRAME_HEIGHT));
		screen.center.add("vpm_frame_" + name, window);
	}

	function note(name:String, note:String, left:Float, top:Float):Void
		text("vpm_note_" + name, note, left + MARGIN, top + NOTE_BELOW, WIDTH - 2 * MARGIN, ROW_HEIGHT, Tiny);

	/** Places are the top left corner, in pixels. **/
	function text(name:String, text:String, left:Float, top:Float, width:Float, height:Float, font:Font):Void
		screen.center.add(name, Text.create({
			text: text,
			x: Places.middleX(left),
			y: Places.middleY(top),
			width: Places.w(width),
			height: Places.h(height),
			font: font,
			inGroup: true,
			animated: false,
		}));

	/** A box to tick with its name, and an icon between them if `hasIcon`. **/
	function option(tag:String, name:String, texture:String, left:Float, top:Float, width:Float, height:Float, hasIcon:Bool):Void {
		final size = Places.h(BOX_SIZE);
		function box(name:String, texture:String, i:Int):Void
			screen.center.add(name, Image.create({
				texture: texture,
				x: Places.middleX(left) + size / 2 + i * (size + Places.h(BOX_GAP)),
				y: Places.middleY(top + height / 2),
				width: size,
				height: size,
				depth: BOX_DEPTH,
			}));
		box(tag + "_box", texture, 0);
		if (hasIcon) box(tag + "_icon", "check_no", 1);

		final button = Button.createPlain({
			tag: tag,
			text: name,
			x: Places.middleX(left + width / 2),
			y: Places.middleY(top + height / 2),
			width: Places.w(width),
			height: Places.h(height),
			font: Tiny,
		});
		final indent = (hasIcon ? 2 : 1) * (size + Places.h(BOX_GAP));
		button.label.halign = Left;
		button.label.x += indent;
		button.label.width = Places.w(width) - indent;
		button.label.fHotspotX = -indent; // the box is part of it
		button.label.fHotspotY = 0;
		screen.center.addButton(button);
	}

	static function click(screen:Screen, tag:Null<String>):Bool {
		if (tag == null || Popup.isAnyOpen()) return false;
		if (tag == RESET) {
			finish(screen, Settings.reset(), "Back to the defaults: everything as in the stock game.");
			return true;
		}
		for (i => era in eras) {
			if (tag != ERA + i) continue;
			if (HiddenEras.isLastShown(era, eras)) {
				MenuFunctions.ifelm_shellscreen_fnPlaySound(screen.acceptSound);
				showStatus(screen, "One era has to stay on.");
			} else {
				final saved = HiddenEras.toggle(era);
				finish(screen, saved, HiddenEras.nameOf(era) + (HiddenEras.has(era) ? " is hidden." : " is shown."));
			}
			return true;
		}
		for (row in rows) for (i => choice in row.choices) {
			if (tag != row.tag(i)) continue;
			final saved = Settings.save(row.setting, choice.value);
			finish(screen, saved, row.name + ": " + choice.name + (row.isInGame ? ", from the next map on." : "."));
			return true;
		}
		return false;
	}

	static function finish(screen:Screen, saved:Bool, what:String):Void {
		MenuFunctions.ifelm_shellscreen_fnPlaySound(screen.acceptSound);
		showAll(screen);
		showStatus(screen, what + " " + (saved ? "Saved." : Settings.canSave() ? "Vanilla_Plus_Menus.cfg could not be written." : missing));
	}

	static function showAll(screen:Screen):Void {
		final center = screen.center;
		eras = HiddenEras.installed().slice(0, MAX_ERAS);
		for (i in 0...MAX_ERAS) {
			final era = eras[i];
			final icon = era == null ? null : HiddenEras.iconOf(era);
			center.button(ERA + i).visible = era != null;
			center.image(ERA + i + "_box").visible = era != null;
			center.image(ERA + i + "_icon").visible = icon != null;
			if (era == null) continue;
			center.button(ERA + i).setText(HiddenEras.nameOf(era));
			center.image(ERA + i + "_box").setTexture(HiddenEras.has(era) ? "check_no" : "check_yes");
			if (icon != null) center.image(ERA + i + "_icon").setTexture(icon);
		}
		for (row in rows) {
			final picked = row.picked();
			for (i in 0...row.choices.length)
				center.image(row.tag(i) + "_box").setTexture(i == picked ? "bf2_radiobutton_on" : "bf2_radiobutton_off");
		}
	}

	static function showStatus(screen:Screen, status:String):Void
		screen.center.text(STATUS).setText(status);
}

/** A setting with its choices next to each other. **/
@:structInit
private class SettingRow {
	public final setting:Setting;
	public final name:String;

	/** The first one also stands for a value that is not in here. **/
	public final choices:Array<{value:String, name:String}>;

	// the edges of its frame and of the row
	public final left:Float;
	public final top:Float;
	public final columns:Int = 2;

	/** Only shows in a match. **/
	public final isInGame:Bool = false;

	/** Of a choice's button. **/
	public function tag(choice:Int):String
		return "vpm_set_" + (setting : String) + choice;

	public function picked():Int {
		final value = Settings.get(setting);
		for (i => choice in choices) if (choice.value == value) return i;
		return 0;
	}
}

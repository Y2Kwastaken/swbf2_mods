import menulib.Button;
import menulib.MenuFunctions;
import menulib.Popup;
import menulib.Screen;
import menulib.Text;

/** Options > Modern UI: our own settings, one on each line. `TopBar` makes the
	tab for it. **/
class SettingsPage {
	public static inline final NAME = "ifs_bfm_settings";
	public static inline final TAB = "_tab_bfm";

	static final rows:Array<SettingRow> = [
		{
			setting: AccentColor,
			name: "Accent color",
			needsRestart: true,
			choices: [
				{value: "amber", name: "Amber"},
				{value: "blue", name: "Blue"},
				{value: "green", name: "Green"},
				{value: "red", name: "Red"},
			],
		},
		{
			setting: StartScreen,
			name: "Start screen",
			choices: [{value: "cards", name: "Mode cards"}, {value: "instant", name: "Instant Action"}],
		},
		{
			setting: Background,
			name: "Background",
			needsRestart: true,
			choices: [{value: "modern", name: "Modern"}, {value: "original", name: "Original"}],
		},
		{
			setting: RememberPicks,
			name: "Remember map picks",
			choices: [{value: "on", name: "On"}, {value: "off", name: "Off"}],
		},
		{
			setting: InstantActionSpace,
			name: "Instant Action space maps",
			choices: [{value: "show", name: "Show"}, {value: "hide", name: "Hide"}],
		},
		{
			setting: InstantActionEras,
			name: "Instant Action eras",
			window: {open: changed -> HiddenEras.choose(changed), summary: HiddenEras.summary},
		},
		{
			setting: HudSize,
			name: "HUD size (in game)",
			choices: [{value: "100", name: "100%"}, {value: "85", name: "85%"}, {value: "70", name: "70%"}],
		},
		{
			setting: HudPanels,
			name: "HUD blue panels (in game)",
			choices: [{value: "off", name: "Off"}, {value: "on", name: "On"}],
		},
	];

	// from the middle of the screen
	static inline final LEFT = -330;
	static inline final WIDTH = 660;
	static inline final FIRST_ROW_Y = -150;
	static inline final ROW_HEIGHT = 42;
	static inline final CHOICE_X = 110;
	static inline final CHOICE_WIDTH = 260;
	static inline final CHOICE_HEIGHT = 34;

	static inline final TITLE = "title";
	static inline final NOTE = "note";

	public static function build():Void {
		final screen = Screen.create({
			section: Options,
			tabs: MenuFunctions.gPCOptionsTabsLayout,
			tab: TAB,
		});

		final center = screen.center;
		final pictures = new LitPictures(screen);
		center.add(TITLE, text("Modern Shell UI", FIRST_ROW_Y - 70, WIDTH, 30, Medium));
		for (i => row in rows) {
			final y = FIRST_ROW_Y + i * ROW_HEIGHT;
			center.add(row.tag + "_lbl", text(row.name, y - 15, 300, 30, Small));
			pictures.add(row.tag + "_card", row.tag, {
				texture: "bfm_btn",
				x: CHOICE_X,
				y: y,
				width: CHOICE_WIDTH,
				height: CHOICE_HEIGHT,
				depth: 230,
			});
			final button = Button.createPlain({
				tag: row.tag,
				text: row.text(),
				x: CHOICE_X,
				y: y,
				width: CHOICE_WIDTH,
				height: CHOICE_HEIGHT,
			});
			if (i > 0) button.above = rows[i - 1].tag;
			if (i < rows.length - 1) button.below = rows[i + 1].tag;
			center.addButton(button);
		}
		center.add(NOTE, text("", FIRST_ROW_Y + rows.length * ROW_HEIGHT - 6, WIDTH, 60, Tiny, Top));
		screen.currentButton = rows[0].tag;

		screen.onEnter((screen:Screen, _) -> {
			for (row in rows) showChoice(screen, row);
			showNote(screen, Settings.canSave()
				? "Click a setting, or use Left / Right, to change it. Saved to GameData\\Modern_Shell_UI.cfg."
				: "Settings can't be saved: dinput8.dll from Modern Shell UI is missing from GameData. Changes last until the game closes.");
		});
		screen.onClick((screen:Screen, _) -> change(screen, 1));
		screen.onLeftRight((screen:Screen, step) -> change(screen, step));
		screen.add(NAME);
	}

	/** Goes to the next (1) or previous (-1) choice of the current setting. False if the mouse
		is not on a setting. **/
	static function change(screen:Screen, step:Int):Bool {
		final row = Lambda.find(rows, row -> row.tag == screen.currentButton);
		if (row == null || Popup.isAnyOpen()) return false;
		MenuFunctions.ifelm_shellscreen_fnPlaySound(screen.acceptSound);
		if (row.window != null) row.window.open(saved -> showChange(screen, row, saved));
		else showChange(screen, row, row.change(step));
		return true;
	}

	static function showChange(screen:Screen, row:SettingRow, saved:Bool):Void {
		showChoice(screen, row);
		showNote(screen, if (!Settings.canSave()) {
			"Changed for now, not saved: dinput8.dll from Modern Shell UI is missing from GameData.";
		} else if (!saved) {
			"Couldn't write GameData\\Modern_Shell_UI.cfg.";
		} else if (row.needsRestart) {
			'Saved. ${row.name} changes the next time the game starts.';
		} else {
			"Saved.";
		});
	}

	static function showChoice(screen:Screen, row:SettingRow):Void
		screen.center.button(row.tag).setText(row.text());

	static function showNote(screen:Screen, note:String):Void
		screen.center.text(NOTE).setText(note);

	static function text(text:String, y:Float, width:Float, height:Float, font:Font, valign:VAlign = Middle):Text
		return Text.create({
			text: text,
			x: LEFT,
			y: y,
			width: width,
			height: height,
			font: font,
			valign: valign,
			inGroup: true,
			animated: false,
		});
}

/** A setting on the page. **/
@:structInit
private class SettingRow {
	public final setting:Setting;
	public final name:String;

	/** What you can choose from. The first one also stands for a value that is not in here. **/
	public final choices:Array<{value:String, name:String}> = [];

	/** For a setting with a window of its own, instead of `choices`. **/
	public final window:Null<SettingWindow> = null;

	/** Changes only show the next time the game starts. **/
	public final needsRestart:Bool = false;

	/** Of its button. **/
	public var tag(get, never):String;

	/** What its button says. **/
	public function text():String
		return window == null ? choices[index()].name : window.summary();

	/** Picks the choice `step` further, and saves it. False if that did not work. **/
	public function change(step:Int):Bool {
		final next = (index() + step + choices.length) % choices.length;
		return Settings.save(setting, choices[next].value);
	}

	function index():Int {
		final value = Settings.get(setting);
		for (i => choice in choices) if (choice.value == value) return i;
		return 0;
	}

	function get_tag():String
		return "bfm_set_" + (setting : String);
}

private typedef SettingWindow = {
	/** `changed` runs after each change, with whether it was saved. **/
	final open:(changed:(saved:Bool) -> Void) -> Void;

	/** The setting in a few words. **/
	final summary:() -> String;
}

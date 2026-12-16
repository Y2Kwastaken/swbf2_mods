import menulib.Button;
import menulib.Image;
import menulib.LuaValue;
import menulib.MenuFunctions;
import menulib.Screen;
import menulib.Text;

/** Options > Modern UI: our own settings, one on each line. The tab for it is made in
	custom_gc_11.lua. **/
class SettingsPage {
	static inline final NAME = "ifs_bfm_settings";
	static inline final TAB = "_tab_bfm";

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
	static inline final ROW_HEIGHT = 54;
	static inline final CHOICE_X = 110;
	static inline final CHOICE_WIDTH = 260;
	static inline final CHOICE_HEIGHT = 34;

	static inline final TITLE = "title";
	static inline final NOTE = "note";

	/** The button that is lit up. **/
	static var lit:Null<String>;

	public static function build():Void {
		final screen:SettingsScreen = cast Screen.create({
			section: Options,
			tabs: MenuFunctions.gPCOptionsTabsLayout,
			tab: TAB,
		});
		screen.fitsWide = LuaValue.flag(true);

		final center = screen.center;
		center.add(TITLE, text("Modern Shell UI", FIRST_ROW_Y - 70, WIDTH, 30, Medium));
		for (i => row in rows) {
			final y = FIRST_ROW_Y + i * ROW_HEIGHT;
			center.add(row.tag + "_lbl", text(row.name, y - 15, 300, 30, Small));
			center.add(row.card, Image.create({
				texture: cardTexture(false),
				x: CHOICE_X,
				y: y,
				width: CHOICE_WIDTH,
				height: CHOICE_HEIGHT,
				depth: 230,
			}));
			final button = Button.createPlain({
				tag: row.tag,
				text: row.current().name,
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
			lit = null;
			for (row in rows) showChoice(screen, row);
			showNote(screen, Settings.canSave()
				? "Click a setting, or use Left / Right, to change it. Saved to GameData\\Modern_Shell_UI.cfg."
				: "Settings can't be saved: dinput8.dll from Modern Shell UI is missing from GameData. Changes last until the game closes.");
		});
		screen.onUpdate((screen:Screen, _) -> {
			if (lit == screen.currentButton) return;
			lit = screen.currentButton;
			for (row in rows) screen.center.image(row.card).setTexture(cardTexture(row.tag == lit));
		});
		screen.onClick((screen:Screen, _) -> change(screen, 1));
		screen.onLeftRight((screen:Screen, step) -> change(screen, step));
		screen.add(NAME);
	}

	/** Goes to the next (1) or previous (-1) choice of the current setting. False if the mouse
		is not on a setting. **/
	static function change(screen:Screen, step:Int):Bool {
		final row = Lambda.find(rows, row -> row.tag == screen.currentButton);
		if (row == null) return false;
		final saved = row.change(step);
		MenuFunctions.ifelm_shellscreen_fnPlaySound(screen.acceptSound);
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
		return true;
	}

	static function showChoice(screen:Screen, row:SettingRow):Void
		screen.center.button(row.tag).setText(row.current().name);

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

	static inline function cardTexture(lit:Bool):String
		return lit ? "bfm_btn_sel" : "bfm_btn";
}

extern class SettingsScreen extends Screen {
	/** Ours: made for wide screens, so custom_gc_11.lua does not squeeze it into 4:3. **/
	@:native("bfm_native") var fitsWide:LuaValue;
}

/** A setting on the page. **/
@:structInit
private class SettingRow {
	public final setting:Setting;
	public final name:String;

	/** What you can choose from. The first one also stands for a value that is not in here. **/
	public final choices:Array<{value:String, name:String}>;

	/** Changes only show the next time the game starts. **/
	public final needsRestart:Bool = false;

	/** Of its button. **/
	public var tag(get, never):String;

	/** The name of the picture behind the button. **/
	public var card(get, never):String;

	public function current():{value:String, name:String}
		return choices[index()];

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

	function get_card():String
		return tag + "_card";
}

package vpm;

import vpm.PatchMenus;
import menulib.Button;
import menulib.ListPopup;
import menulib.MenuFunctions;
import menulib.Popup;
import menulib.TextPopup;

/** Save Setup and Load Setup, under the playlist. Each opens the list of saved setups. **/
class SetupButtons {
	static inline final SAVE = "vpm_setup_save";
	static inline final LOAD = "vpm_setup_load";
	static inline final GAP = 4;
	static inline final MESSAGE_SECONDS = 2.0;

	static final texts = [SAVE => "Save Setup", LOAD => "Load Setup"];
	static final slotPopup = new ListPopup("vpm_SlotPopup", SavedSetups.SLOTS);
	static final namePopup = new TextPopup("vpm_NamePopup", 24);

	/** Buttons showing a message, and how much longer. **/
	static final messages = new Map<String, Float>();

	public static function makePopups():Void {
		slotPopup.make();
		namePopup.make();
	}

	/** Adds both buttons next to each other, before the screen is added. `left` and `y` are
		for the pair: its left edge and its middle. **/
	public static function build(screen:MapSelectScreen, left:Float, y:Float, width:Float, height:Float):Void {
		final each = (width - GAP) * 0.5;
		function add(tag:String, left:Float):Void
			screen.buttons[tag] = Button.create({tag: tag, x: left + each * 0.5, y: y, width: each, height: height, font: Tiny});
		add(SAVE, left);
		add(LOAD, left + each + GAP);

		screen.onEnter((screen:MapSelectScreen, _) -> {
			messages.clear();
			for (tag => text in texts) setText(screen, tag, text);
		});
		screen.onUpdate((screen:MapSelectScreen, seconds) -> {
			for (tag => text in texts) {
				if (!messages.exists(tag)) continue;
				messages[tag] -= seconds;
				if (messages[tag] > 0) continue;
				messages.remove(tag);
				setText(screen, tag, text);
			}
		});
		screen.onClick((screen:MapSelectScreen, tag) -> {
			if (tag == null || !texts.exists(tag) || Popup.isAnyOpen()) return false;
			MenuFunctions.ifelm_shellscreen_fnPlaySound(screen.acceptSound);
			if (tag == SAVE) save(screen) else load(screen);
			return true;
		});
	}

	static function save(screen:MapSelectScreen):Void {
		final picks = Picks.read(screen);
		final maps = Picks.playlist().length;
		chooseSlot("Save this setup to which slot?", slot -> {
			function store(name:String):Void {
				SavedSetups.save(slot, name, picks);
				showMessage(screen, SAVE, 'Saved to $slot');
			}
			final before = SavedSetups.name(slot);
			final name = before != "" ? before : '$maps maps';
			final asked = namePopup.ask("Name this setup", "Save", name, answer -> if (answer != null) store(answer));
			if (!asked) store(name);
		});
	}

	static function load(screen:MapSelectScreen):Void
		chooseSlot("Load which setup?", slot -> {
			final picks = SavedSetups.picks(slot);
			if (picks == null) {
				showMessage(screen, LOAD, 'Slot $slot is empty');
				return;
			}
			final maps = Picks.restore(screen, picks);
			SavedSetups.setLastUsed(slot);
			showMessage(screen, LOAD, maps.skipped > 0 ? '${maps.skipped} missing' : 'Loaded ${maps.restored}');
		});

	/** Slots count from 1. `use` does not run if the player cancels. **/
	static function chooseSlot(title:String, use:(slot:Int) -> Void):Void {
		final names = [
			for (slot in 1...SavedSetups.SLOTS + 1) {
				final name = SavedSetups.name(slot);
				'$slot: ' + (name != "" ? name : SavedSetups.picks(slot) != null ? "(no name)" : "Empty");
			}
		];
		final opened = slotPopup.choose(title, names, SavedSetups.lastUsed() - 1, choice -> if (choice != null) use(choice + 1));
		if (!opened) use(1);
	}

	static function showMessage(screen:MapSelectScreen, tag:String, message:String):Void {
		setText(screen, tag, message);
		messages[tag] = MESSAGE_SECONDS;
	}

	static function setText(screen:MapSelectScreen, tag:String, text:String):Void {
		final button = screen.buttons == null ? null : screen.buttons[tag];
		if (button != null) button.setText(text);
	}
}

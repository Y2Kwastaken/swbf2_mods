import menulib.Button;
import menulib.Element;
import menulib.Image;
import menulib.LuaValue;
import menulib.MenuFunctions;
import menulib.MenuFunctions.Window;
import menulib.Popup;
import menulib.Screen;
import menulib.ScreenName;

/** Small changes to some of the game's screens, just before they are added. **/
class ScreenTweaks {
	static inline final LOGO_LIFT = 14;

	// Profile, from the middle of the screen
	static inline final PROFILE_HEIGHT = 225;
	static inline final PROFILE_BUTTONS_Y = 105;

	public static function apply(screen:Screen, name:ScreenName):Void {
		final screen:TweakedScreen = cast screen;
		switch name {
			case Login:
				liftLogo(screen);
				logInWithEnter(screen);
			case JoinGame:
				liftLogo(screen);
			// these two float in the middle: start them just under the top bar, like the other pages
			case "ifs_opt_general":
				if (screen.gameOptions != null) screen.gameOptions.screenY = 0.075;
			case "ifs_opt_mp":
				if (screen.onlineOptions != null) screen.onlineOptions.screenY = 0.22;
			case "ifs_login":
				if (screen.profileBox != null) tidyProfile(screen);
			case "ifs_legal":
				skipIntroWithKeys(screen);
			default:
		}
	}

	/** The online logo is flush with the bottom of the screen. **/
	static function liftLogo(screen:TweakedScreen):Void
		for (half in [screen.logoLeft, screen.logoRight]) if (half != null) half.y = (half.y ?? 0) - LOGO_LIFT;

	/** Enter does the same as the log in button. The game's own only keeps what was typed. **/
	static function logInWithEnter(screen:TweakedScreen):Void {
		final ownKey = screen.ownKey;
		screen.onKey((screen:TweakedScreen, key) -> {
			if (key != Key.Enter && key != "\n".code) return false;
			if (Popup.isAnyOpen() || screen.acceptButton == null || !screen.acceptButton.visible) return false;
			if (ownKey != null) ownKey(screen, key);
			if (MenuFunctions.gCurEditbox != null) {
				MenuFunctions.IFEditbox_fnHilight(MenuFunctions.gCurEditbox, LuaValue.flag(false));
				MenuFunctions.gCurEditbox = null;
			}
			screen.click("login");
			return true;
		});
	}

	/** The Profile panel has empty space at the bottom, and its buttons are in the corners of
		the screen: makes the panel shorter and puts the buttons in a row under it. **/
	static function tidyProfile(screen:TweakedScreen):Void {
		final box = screen.profileBox;
		final shorter = (PROFILE_HEIGHT - box.height) / 2;
		MenuFunctions.gButtonWindow_fnSetSize(box, box.width, PROFILE_HEIGHT);
		// its top stays where it is
		box.y = (box.y ?? 0) + shorter;
		if (box.title != null) box.title.y -= shorter;
		for (part in [screen.difficultyLabel, screen.difficultyButton, screen.difficultyList]) if (part != null) part.y -= 30;

		placeProfileButton(screen.deleteButton, -138);
		placeProfileButton(screen.backButton, -138); // (never there at the same time)
		placeProfileButton(screen.createButton, 0);
		placeProfileButton(screen.acceptButton, 138);
	}

	static function placeProfileButton(button:Null<Button>, x:Float):Void {
		if (button == null) return;
		button.screenX = 0.5;
		button.screenY = 0.5;
		button.x = x;
		button.y = PROFILE_BUTTONS_Y;
		if (button.label == null) return;
		// narrower, so that the row fits the panel
		button.label.backgroundWidth = 110;
		button.label.fHotspotW = 116;
	}

	/** Space, Enter and Esc skip the logos, like a click. **/
	static function skipIntroWithKeys(screen:Screen):Void
		screen.onKey((screen:Screen, key) -> switch key {
			case Key.Space | Key.Enter | Key.Escape:
				Intro.ifs_legal_fnTryToSkip(screen);
				true;
			default: false;
		});
}

/** Each of these is only on some of the screens. **/
private extern class TweakedScreen extends Screen {
	@:native("Gamespy_IconL") final logoLeft:Null<Image>;
	@:native("Gamespy_IconR") final logoRight:Null<Image>;

	@:native("formcontainergeneral") final gameOptions:Null<Element>;
	@:native("formcontainer") final onlineOptions:Null<Element>;

	@:native("ProfileBox") final profileBox:Null<Window>;
	@:native("select_diff") final difficultyLabel:Null<Element>;
	@:native("diff_button") final difficultyButton:Null<Element>;
	@:native("diff_listbox") final difficultyList:Null<Element>;

	@:native("Helptext_Delete") final deleteButton:Null<Button>;
	@:native("Helptext_Back") final backButton:Null<Button>;
	@:native("Helptext_Create") final createButton:Null<Button>;
	@:native("Helptext_Accept") final acceptButton:Null<Button>;

	@:native("Input_KeyDown") final ownKey:Null<(screen:Screen, key:Int) -> LuaValue>;
}

@:native("_G")
private extern class Intro {
	static function ifs_legal_fnTryToSkip(screen:Screen):Void;
}

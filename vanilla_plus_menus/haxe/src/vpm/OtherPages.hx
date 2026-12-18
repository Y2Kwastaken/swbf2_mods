package vpm;

import bf2lib.LuaTools;
import menulib.Button;
import menulib.Element;
import menulib.MenuFunctions;
import menulib.Screen;
import menulib.ScreenName;
import vpm.MenuLists.NewWindow;

/** Small changes to the rest of the pages, just before they are added. **/
class OtherPages {
	// Galaxy, in pixels of a 1920x1080 screen (see `Places`)
	static inline final LOGIN_LEFT = 290;
	static inline final LOGIN_WIDTH = 1340;
	static inline final LOGIN_TOP = 258;
	static inline final LOGIN_BOTTOM = 716;
	static inline final LOGIN_BUTTON_Y = 764;

	// Profile, from the middle of the screen
	static inline final PROFILE_HEIGHT = 225;
	static inline final PROFILE_BUTTONS_Y = 105;

	public static function arrange(screen:Screen, name:ScreenName):Void {
		if (!Widescreen.isOn()) return;
		final screen:OtherScreen = cast screen;
		switch name {
			case Login:
				arrangeLogin(screen);
			case "ifs_login":
				if (screen.profileBox != null) arrangeProfile(screen);
			// these two float in the middle: they start just under the tabs, like the other pages
			case "ifs_opt_general":
				if (screen.gameOptions != null) screen.gameOptions.screenY = 0.075;
			case "ifs_opt_mp":
				if (screen.onlineOptions != null) screen.onlineOptions.screenY = 0.22;
			default:
		}
	}

	/** A frame with a title around the form, and its button under it instead of in the corner.
		The online logo is for a service that is gone. **/
	static function arrangeLogin(screen:OtherScreen):Void {
		final frame = NewWindow.NewButtonWindow(LuaTools.plain({
			ScreenRelativeX: 0.5,
			ScreenRelativeY: 0.5,
			ZPos: 230,
			width: Places.w(LOGIN_WIDTH),
			height: 100,
			titleText: "ifs.mp.tabs.gamespy",
			font: "gamefont_medium",
		}));
		ListWindows.fit(frame, Places.middleX(LOGIN_LEFT), Places.middleY(LOGIN_TOP), Places.w(LOGIN_WIDTH), Places.middleY(LOGIN_BOTTOM));
		untyped __lua__("{0}[{1}] = {2}", screen, "vpm_frame", frame);

		for (button in [screen.acceptButton, screen.signOutButton]) {
			if (button == null) continue;
			button.screenX = 0.5;
			button.screenY = 0.5;
			button.x = 0;
			button.y = Places.middleY(LOGIN_BUTTON_Y);
		}
		for (half in [screen.logoLeft, screen.logoRight]) if (half != null) half.x = Places.GONE;
	}

	/** The Profile panel has empty space at the bottom, and its buttons are in the corners of
		the screen: makes the panel shorter and puts the buttons in a row under it. **/
	static function arrangeProfile(screen:OtherScreen):Void {
		final box = screen.profileBox;
		final shorter = (PROFILE_HEIGHT - box.height) / 2;
		ListWindows.resize(box, box.width, PROFILE_HEIGHT);
		box.y = (box.y ?? 0) + shorter; // its top stays where it is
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
}

/** Each of these is only on some of the screens. **/
private extern class OtherScreen extends Screen {
	@:native("Gamespy_IconL") final logoLeft:Null<Element>;
	@:native("Gamespy_IconR") final logoRight:Null<Element>;
	@:native("LogoutButton") final signOutButton:Null<Button>;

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
}

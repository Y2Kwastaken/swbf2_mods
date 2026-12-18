package vpm;

/** Where everything on the map select screens goes, in pixels of a 1920x1080 screen (see
	`Places`). `_Y` is a middle, `_TOP` a title's top edge. **/
class MapSelectPlaces {
	/** Instant Action starts here, and Create below the line with the session's name. **/
	static inline final TOP = 124;

	static inline final CREATE_TOP = 184;

	public static inline function top(isCreate:Bool):Float
		return isCreate ? CREATE_TOP : TOP;

	/** The bottom of everything. **/
	public static inline final BOTTOM = 1036;

	// the settings tabs, the info about what the mouse is on, and the 1.3 patch's cheat box
	public static inline final LEFT = 48;
	public static inline final LEFT_WIDTH = 270;
	public static inline final TAB_STEP = 46;
	public static inline final TAB_HEIGHT = 38;
	public static inline final INFO_GAP = 14;
	public static inline final INFO_BOTTOM = 890;
	public static inline final INFO_LINE = 62;
	public static inline final CHEAT_TOP = 904;

	// the maps
	public static inline final MAPS_LEFT = 342;
	public static inline final MAPS_WIDTH = 800;
	public static inline final MAPS_COLUMNS = 3;
	public static inline final MAPS_BOTTOM = 976;
	public static inline final MAP_BUTTONS_Y = 1016;
	public static inline final MAP_BUTTON_WIDTH = 220;

	// the modes, and the eras below them
	public static inline final CHECKS_LEFT = 1166;
	public static inline final CHECKS_WIDTH = 330;
	public static inline final MODES_HEIGHT = 366;
	public static inline final ERAS_BELOW = 384;
	public static inline final CHECK_STEP = 42;
	public static inline final CHECKS_MARGIN = 12;

	// the playlist and Launch
	public static inline final PLAYLIST_LEFT = 1520;
	public static inline final PLAYLIST_WIDTH = 352;
	public static inline final PLAYLIST_BOTTOM = 836;
	public static inline final REMOVE_Y = 872;
	public static inline final REMOVE_WIDTH = 114;
	public static inline final REMOVE_ALL_WIDTH = 154;
	public static inline final ARROW_WIDTH = 36;
	public static inline final BUTTON_GAP = 4;
	public static inline final SETUPS_Y = 924;
	public static inline final LAUNCH_TOP = 964;
	public static inline final LAUNCH_HEIGHT = 72;

	// the line at the top of Create
	public static inline final SESSION_Y = 144;
	public static inline final SOURCE_LEFT = 48;
	public static inline final NAME_LEFT = 634;
	public static inline final NAME_WIDTH = 316;
	public static inline final PASSWORD_LEFT = 1110;
	public static inline final PASSWORD_WIDTH = 386;
	public static inline final LOGIN_LEFT = 1520;
}

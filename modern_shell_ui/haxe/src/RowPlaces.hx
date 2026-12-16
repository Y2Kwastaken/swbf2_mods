/** Where the rows across the top of the wide map select screens go, in menu units (the
	screen is 600 tall) from the screen's top left. **/
class RowPlaces {
	/** The first item of each row. **/
	public static inline final ROW_X = 88;

	// the middle of each row while it needs one line
	public static inline final MODE_Y = 54;
	public static inline final ERA_Y = 82;
	public static inline final SETTINGS_Y = 112;

	// where the Mode and Era lines go when they need more
	public static inline final LINES_TOP = 40;
	public static inline final LINES_BOTTOM = 92;

	public static inline final TAB_WIDTH = 84;
	public static inline final TAB_GAP = 6;

	/** The ones custom_gc_11.lua needs for the parts around the rows. **/
	public static function forLua():{}
		return bf2lib.LuaTools.plain({ROW_X: ROW_X, MODE_Y: MODE_Y, ERA_Y: ERA_Y, SET_Y: SETTINGS_Y});
}

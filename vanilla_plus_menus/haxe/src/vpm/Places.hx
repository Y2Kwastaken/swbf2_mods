package vpm;

/** Where things go. All places are in the pixels of a 1920x1080 screen, as in the mockups, and
	these turn them into what the menus count in: a screen that is 600 tall.

	On a screen wider than 16:9 everything stays together in the middle, on a narrower one it
	moves closer together. **/
class Places {
	static inline final WIDTH = 1920;
	static inline final HEIGHT = 1080;
	static inline final SCALE = HEIGHT / 600;

	/** Parts of a screen count from a safe zone: this far down, and 4% of the width in. **/
	static inline final ZONE_Y = 30;

	static inline final ZONE_X = 0.04;

	/** Far enough away not to be seen. **/
	public static inline final GONE = -3000;

	/** The whole screen. **/
	public static inline function screenWidth():Float
		return 800 + 2 * Widescreen.margin;

	/** A width. **/
	public static function w(pixels:Float):Float
		return pixels / SCALE * Math.min(1, screenWidth() * SCALE / WIDTH);

	/** A height. **/
	public static inline function h(pixels:Float):Float
		return pixels / SCALE;

	/** From the left edge of the screen. **/
	public static function x(pixels:Float):Float
		return screenWidth() * 0.5 + w(pixels - WIDTH / 2);

	/** From the top of the screen. **/
	public static inline function y(pixels:Float):Float
		return pixels / SCALE;

	// For a part of one of the game's screens with 0 for its part of the screen (screenX and
	// screenY): those are made 800 wide and then put in the middle.

	public static function partX(pixels:Float):Float
		return x(pixels) - Widescreen.margin - screenWidth() * ZONE_X;

	public static inline function partY(pixels:Float):Float
		return y(pixels) - ZONE_Y;

	// from the middle of the screen

	public static inline function middleX(pixels:Float):Float
		return w(pixels - WIDTH / 2);

	public static inline function middleY(pixels:Float):Float
		return (pixels - HEIGHT / 2) / SCALE;
}

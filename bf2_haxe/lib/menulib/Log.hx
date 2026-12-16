package menulib;

/** The game's log. **/
class Log {
	public static inline function print(text:String):Void
		untyped __lua__("_G.print({0})", text);
}

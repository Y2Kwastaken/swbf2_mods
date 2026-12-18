package vpm;

/** Text for the settings file: all but letters, digits and . _ - as %XX, so it never
	contains the signs we put between things. **/
class SafeText {
	static inline final HEX = "0123456789ABCDEF";

	public static function encode(text:Null<String>):String {
		if (text == null) return "";
		final out = new StringBuf();
		for (i in 0...text.length) {
			final code = text.charCodeAt(i);
			out.add(isSafe(code) ? text.charAt(i) : "%" + HEX.charAt(Std.int(code / 16)) + HEX.charAt(code % 16));
		}
		return out.toString();
	}

	public static function decode(text:Null<String>):String {
		if (text == null) return "";
		final pieces = text.split("%");
		final out = new StringBuf();
		out.add(pieces[0]);
		for (i in 1...pieces.length) {
			final piece = pieces[i];
			final high = digit(piece, 0);
			final low = digit(piece, 1);
			if (high < 0 || low < 0) {
				out.add("%" + piece);
			} else {
				out.add(String.fromCharCode(high * 16 + low));
				out.add(piece.substr(2));
			}
		}
		return out.toString();
	}

	/** Whether it is only letters, digits and _, and not empty. **/
	public static function isName(text:String):Bool {
		for (i in 0...text.length) if (!isNameCode(text.charCodeAt(i))) return false;
		return text != "";
	}

	static inline function isSafe(code:Int):Bool
		return isNameCode(code) || code == ".".code || code == "-".code;

	static function isNameCode(code:Int):Bool
		return code >= "a".code && code <= "z".code
			|| code >= "A".code && code <= "Z".code
			|| code >= "0".code && code <= "9".code
			|| code == "_".code;

	/** -1 if there is no hex digit there. **/
	static function digit(text:String, at:Int):Int
		return at < text.length ? HEX.indexOf(text.charAt(at).toUpperCase()) : -1;
}

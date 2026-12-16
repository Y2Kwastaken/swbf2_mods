import menulib.Hooks;

/** Our textures in place of the game's. Ours have the same name with bfm_ in front, drawn by
	tools/make_textures.py. **/
class Textures {
	public static inline final BUTTON_BACKGROUND = "ScriptCB_IFFlashyText_SetBackground";
	static inline final BORDER = "ScriptCB_IFBorder_SetTexture";
	static inline final IMAGE = "ScriptCB_IFImage_SetTexture";

	static final replaced = [
		// tabs (the game's names are backwards: _highlighted is for those not picked)
		"headerbuttonleft", "headerbuttonmid", "headerbuttonright",
		"headerbuttonleft_highlighted", "headerbuttonmid_highlighted", "headerbuttonright_highlighted",
		// lists of buttons and their titles
		"bf2_buttons_upleft", "bf2_buttons_upright",
		"bf2_buttons_midleft", "bf2_buttons_midright",
		"bf2_buttons_botleft", "bf2_buttons_botright", "bf2_buttons_items_center",
		"bf2_buttons_topleft", "bf2_buttons_topright", "bf2_buttons_title_center",
		// other buttons
		"bf2_basicbutton_left", "bf2_basicbutton_mid", "bf2_basicbutton_right",
		"bf2_dropdown_arrow",
		// frames around lists, drop-down lists and pop-ups
		"border_3_pieces", "border_3a_pieces", "border_dropdown", "border_popup",
		// small things
		"bf2_radiobutton_on", "bf2_radiobutton_off",
		"slider_fg", "bf2_buttons_scroll_tab", "bf2_buttons_scroll_box",
		"listbox_cursor", "window_arrow_solo",
		"check_no", "check_yes",
	];

	final ours:Map<String, String>;

	/** `special`: the ones that are called something else, or are only for these menus. **/
	public function new(special:Map<String, String>) {
		ours = [for (name in replaced) name => "bfm_" + name];
		for (name => own in special) ours[name] = own;
	}

	/** Our texture for one of the game's, or the same one. **/
	public function replace(name:String):String
		return ours[name.toLowerCase()] ?? name;

	/** Lets `change` pick another texture whenever one is set. Everything on screen goes
		through three of the engine's functions: when it is made, and again each time a screen
		changes it. **/
	public static function change(change:String->String, ?ofButtons:String->String):Void {
		hook(BUTTON_BACKGROUND, ofButtons ?? change);
		hook(BORDER, change);
		hook(IMAGE, change);
	}

	// They are given the textures' names, after the element they are for or without it.
	static function hook(name:String, change:String->String):Void
		Hooks.around(name, call -> {
			for (i in 0...call.arguments.length)
				if (call.arguments.isText(i)) call.arguments[i] = change(call.arguments[i]);
			return null;
		});
}

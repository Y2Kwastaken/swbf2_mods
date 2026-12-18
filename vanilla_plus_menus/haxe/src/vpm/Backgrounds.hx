package vpm;

import menulib.Image;
import menulib.Screen;

/** The game's own backgrounds, without the black band under them and no wider than the screen.
	They keep the band at the top: the tabs are on that. **/
class Backgrounds {
	/** How tall the band at the top is, as a part of the screen. **/
	static inline final TOP_BAND = 104 / 1080;

	/** Where the picture starts and ends in each texture, in lines of 1024. **/
	static final pictures = [
		"iface_bg_1" => {top: 105, bottom: 925},
		"iface_bg_2" => {top: 105, bottom: 925},
		"single_player_campaign" => {top: 105, bottom: 925},
		"single_player_conquest" => {top: 105, bottom: 925},
		"profile_manager" => {top: 105, bottom: 925},
		"single_player_option" => {top: 111, bottom: 914},
	];

	/** The map screens' own has a picture of space in the middle, behind all the lists. Their
		settings tabs have the same blue plans without it. **/
	static inline final SPACE = "iface_bgmeta_space";

	static inline final PLANS = "single_player_option";

	/** For before the screen is added. In 4:3 they fit as they are. **/
	public static function fit(screen:ScreenWithBackground):Void {
		if (!Widescreen.isOn()) return;
		for (image in [screen.background, screen.careerBackground]) {
			if (image?.texture?.toLowerCase() == SPACE) image.file = PLANS;
			final picture = image?.texture == null ? null : pictures[image.texture.toLowerCase()];
			if (picture == null) continue;
			final top = picture.top / 1024;
			final bottom = picture.bottom / 1024;
			image.right = Places.screenWidth();
			image.textureTop = (top - TOP_BAND * bottom) / (1 - TOP_BAND);
			image.textureBottom = bottom;
		}
	}
}

extern class ScreenWithBackground extends Screen {
	@:native("bg") final background:Null<BackgroundImage>;
	@:native("bgTexture") final careerBackground:Null<BackgroundImage>;
}

private extern class BackgroundImage extends Image {
	/** The same as `texture`, to change it. **/
	@:native("texture") var file:String;

	@:native("localpos_r") var right:Float;
	@:native("uvs_t") var textureTop:Float;
	@:native("uvs_b") var textureBottom:Float;
}

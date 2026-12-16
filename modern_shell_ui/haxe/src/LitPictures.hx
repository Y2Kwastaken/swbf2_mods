import menulib.Image;
import menulib.Screen;

/** Pictures on a screen that light up while the mouse is on their button. The lit version of
	a texture has the same name with _sel behind it. **/
class LitPictures {
	final screen:Screen;
	final pictures:Array<{name:String, button:String, texture:String}> = [];

	/** The button the mouse was on last time. **/
	var current:Null<String>;

	public function new(screen:Screen) {
		this.screen = screen;
		screen.onEnter((_:Screen, _) -> current = null);
		screen.onUpdate((screen:Screen, _) -> {
			if (current == screen.currentButton) return;
			current = screen.currentButton;
			for (p in pictures) screen.center.image(p.name).setTexture(p.button == current ? p.texture + "_sel" : p.texture);
		});
	}

	/** Adds a picture to the screen's center, for the button with this tag. **/
	public function add(name:String, button:String, picture:ImageOptions):Void {
		screen.center.add(name, Image.create(picture));
		pictures.push({name: name, button: button, texture: picture.texture});
	}
}

package menulib;

/** A picture, by the name of its texture. **/
extern class Image extends Element {
	extern inline function setTexture(name:String):Void
		MenuFunctions.IFImage_fnSetTexture(this, name);
}

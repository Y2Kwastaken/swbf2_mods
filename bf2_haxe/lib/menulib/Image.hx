package menulib;

import bf2lib.LuaTools;

/** A picture, by the name of its texture. **/
extern class Image extends Element {
	/** Its texture before the screen is added; then use `setTexture`. **/
	final texture:Null<String>;

	static extern inline function create(o:ImageOptions):Image
		return MenuFunctions.NewIFImage(LuaTools.plain({
			x: o.x,
			y: o.y,
			localpos_l: -o.width / 2,
			localpos_t: -o.height / 2,
			localpos_r: o.width / 2,
			localpos_b: o.height / 2,
			texture: o.texture,
			ZPos: o.depth,
		}));

	extern inline function setTexture(name:String):Void
		MenuFunctions.IFImage_fnSetTexture(this, name);
}

typedef ImageOptions = {
	var texture:String;

	/** The picture's middle. **/
	var x:Float;

	var y:Float;
	var width:Float;
	var height:Float;

	/** Higher is further back. Our buttons are at 200. **/
	var ?depth:Int;
}

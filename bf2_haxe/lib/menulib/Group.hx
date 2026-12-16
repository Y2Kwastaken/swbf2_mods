package menulib;

import bf2lib.LuaTools;

/** Elements that belong together, each under a name of its own. Their x and y count from
	where the group is. **/
abstract Group(Element) to Element {
	/** A group at a part of the screen: 0.5, 0.5 is the middle and 0, 0 the top left. **/
	public static inline function at(screenX:Float, screenY:Float):Group
		return cast MenuFunctions.NewIFContainer(LuaTools.plain({ScreenRelativeX: screenX, ScreenRelativeY: screenY}));

	public inline function add(name:String, element:Element):Void
		untyped __lua__("{0}[{1}] = {2}", this, name, element);

	/** A button's name is its tag. **/
	public inline function addButton(button:Button):Void
		add(button.tag, button);

	// null if there is none with that name

	public inline function text(name:String):Null<Text>
		return find(name);

	public inline function image(name:String):Null<Image>
		return find(name);

	public inline function button(tag:String):Null<Button>
		return find(tag);

	inline function find<T:Element>(name:String):Null<T>
		return untyped __lua__("{0}[{1}]", this, name);
}

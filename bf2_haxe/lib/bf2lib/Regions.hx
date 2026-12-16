package bf2lib;

import bf2lib.Types;

class Regions {
	// (kept, as the stock scripts do: a hook nobody holds may be cleaned up)
	static final hooks:Array<Events.EnterRegionHook> = [];

	/** Switch the region on and run this whenever somebody walks into it. **/
	public static function onEnter(name:String, callback:(character:Character) -> Void):Void {
		Game.ActivateRegion(name);
		hooks.push(Events.OnEnterRegion((region, character) -> callback(character), name));
	}
}

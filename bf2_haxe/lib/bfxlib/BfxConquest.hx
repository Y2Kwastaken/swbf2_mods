package bfxlib;

import bf2lib.ConquestMission;

/** A `ConquestMission` with BFX units: adds their names and the memory they need.
	`BfxArmies` has BFX's own armies. **/
class BfxConquest extends ConquestMission {
	override public function needs():Array<String> return [Bfx.ADDON];

	override function readTexts():Void Bfx.readUnitNames();

	override function makeRoom():Void Bfx.animationPools(map.cloth ?? 20);
}

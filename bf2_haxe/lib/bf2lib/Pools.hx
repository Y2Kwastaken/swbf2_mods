package bf2lib;

/** How much room the game sets aside. Too small crashes or leaves things out. **/
class Pools {
	/** Room for lightsaber combos and capes. Call before reading sides. **/
	public static function combos(cloth:Int = 20):Void {
		Game.SetMemoryPoolSize("ClothData", cloth);
		Game.SetMemoryPoolSize("Combo", 50);
		Game.SetMemoryPoolSize("Combo::State", 650);
		Game.SetMemoryPoolSize("Combo::Transition", 650);
		Game.SetMemoryPoolSize("Combo::Condition", 650);
		Game.SetMemoryPoolSize("Combo::Attack", 550);
		Game.SetMemoryPoolSize("Combo::DamageSample", 6000);
		Game.SetMemoryPoolSize("Combo::Deflect", 100);
	}

	/** Sizes that fit a normal land map. Call after the teams are set up. **/
	public static function landMap(cloth:Int = 41):Void {
		Game.SetMemoryPoolSize("Aimer", 75);
		Game.SetMemoryPoolSize("AmmoCounter", 1024);
		Game.SetMemoryPoolSize("BaseHint", 1024);
		Game.SetMemoryPoolSize("ConnectivityGraphFollower", 200);
		Game.SetMemoryPoolSize("EnergyBar", 1024);
		Game.SetMemoryPoolSize("EntityCloth", cloth);
		Game.SetMemoryPoolSize("EntityFlyer", 32);
		Game.SetMemoryPoolSize("EntityHover", 32);
		Game.SetMemoryPoolSize("EntityLight", 200);
		Game.SetMemoryPoolSize("EntitySoundStream", 8);
		Game.SetMemoryPoolSize("EntitySoundStatic", 45);
		Game.SetMemoryPoolSize("MountedTurret", 32);
		Game.SetMemoryPoolSize("Navigator", 150);
		Game.SetMemoryPoolSize("Obstacle", 1024);
		Game.SetMemoryPoolSize("PathFollower", 200);
		Game.SetMemoryPoolSize("PathNode", 1024);
		Game.SetMemoryPoolSize("SoundSpaceRegion", 64);
		Game.SetMemoryPoolSize("TentacleSimulator", 24);
		Game.SetMemoryPoolSize("TreeGridStack", 1024);
		Game.SetMemoryPoolSize("UnitAgent", 128);
		Game.SetMemoryPoolSize("UnitController", 128);
		Game.SetMemoryPoolSize("Weapon", 1024);
	}

	/** Walkers by leg pairs (0 = droidekas). **/
	public static function walkers(droidekas:Int = 0, onePair:Int = 0, twoPairs:Int = 0, threePairs:Int = 0):Void {
		Game.ClearWalkers();
		Game.AddWalkerType(0, droidekas);
		Game.AddWalkerType(1, onePair);
		Game.AddWalkerType(2, twoPairs);
		Game.AddWalkerType(3, threePairs);
	}
}

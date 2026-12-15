import bf2.Army;
import bf2.Game;
import bf2.LuaTools;
import bf2.Mission;
import bf2.Objectives;
import bf2.Sounds;
import bf2.Types;

enum abstract TarisPost(String) to String {
	var cp1; var cp2; var cp3; var cp4; var cp5; var cp6;
}

/** What both eras on Taris: Into the Sea share. The map itself is read from the
	Dark Times II addon, the same way bfx_dark_times does it. **/
abstract class Taris extends Mission {
	static inline final BDT = "..\\..\\addon\\BDT\\data\\_LVL_PC\\";
	static inline final BFX = "..\\..\\addon\\BFX\\data\\_LVL_PC\\";
	static inline final ATTACKERS:Team = One;
	static inline final DEFENDERS:Team = Two;

	/** The stock sound bank: dag1cw or dag1gcw. **/
	abstract function soundBank():String;

	/** Read the side files. **/
	abstract function loadSides():Void;

	abstract function attackers():ArmyOptions;

	abstract function defenders():ArmyOptions;

	function droidekas():Int return 0;

	public function init() {
		final attackers = attackers();
		final defenders = defenders();

		Game.ReadDataFile(BDT + "Load\\loadscreen.lvl");
		Game.ReadDataFile(BDT + "core.lvl"); // names of the command posts
		Game.ReadDataFile(BFX + "core.lvl"); // names of the units
		Game.ReadDataFile("ingame.lvl");
		Game.SetMaxFlyHeight(70);
		Game.SetMaxPlayerFlyHeight(70);

		pools(["SoldierAnimation" => 1800, "ClothData" => 20, "Combo" => 50, "Combo::State" => 650, "Combo::Transition" => 650,
			"Combo::Condition" => 650, "Combo::Attack" => 550, "Combo::DamageSample" => 6000, "Combo::Deflect" => 100]);

		Game.ReadDataFile(BDT + "sound\\itt.lvl;ittgcw");
		Game.ReadDataFile("sound\\dag.lvl;" + soundBank());
		loadSides();
		Army.deploy(attackers);
		Army.deploy(defenders);

		Game.ClearWalkers();
		Game.AddWalkerType(0, droidekas());
		for (legs in 1...4) Game.AddWalkerType(legs, 0);

		pools(["Aimer" => 75, "AmmoCounter" => 1024, "BaseHint" => 1024, "ConnectivityGraphFollower" => 200, "EnergyBar" => 1024,
			"EntityCloth" => 41, "EntityFlyer" => 32, "EntityHover" => 32, "EntityLight" => 200, "EntitySoundStream" => 8,
			"EntitySoundStatic" => 45, "MountedTurret" => 32, "Navigator" => 150, "Obstacle" => 1024, "PathFollower" => 200,
			"PathNode" => 1024, "SoundSpaceRegion" => 64, "TentacleSimulator" => 24, "TreeGridStack" => 1024, "UnitAgent" => 128,
			"UnitController" => 128, "Weapon" => 1024]);
		Game.SetSpawnDelay(10, 0.25);

		Game.ReadDataFile(BDT + "TIS\\TIS.lvl", "TIS_conquest");
		switch LuaTools.random(3) {
			case 0: Game.ReadDataFile(BDT + "TIS\\TIS_rsky.lvl", "TIS_rainy");
			case 1: Game.ReadDataFile(BDT + "TIS\\TIS_esky.lvl", "TIS_sunny");
			case _: Game.ReadDataFile(BDT + "TIS\\TIS_ssky.lvl", "TIS_sunny");
		}
		Game.SetDenseEnvironment(false);

		Sounds.openVoices(attackers.faction, defenders.faction);
		Game.OpenAudioStream(BDT + "sound\\itt.lvl", "itt1");
		Game.OpenAudioStream("sound\\dag.lvl", "dag1");
		Game.OpenAudioStream("sound\\dag.lvl", "dag1");
		Sounds.team(attackers.faction, ATTACKERS, DEFENDERS, "dag");
		Sounds.team(defenders.faction, DEFENDERS, ATTACKERS, "dag");
		Sounds.interfaceSounds();

		Game.AddCameraShot(-0.154426, 0.009909, -0.985927, -0.063266, 83.9595, 5.12238, -16.0623);
		Game.AddCameraShot(0.24019, 0.030394, -0.962574, 0.121805, 44.1421, 5.12238, 100.515);
		Game.AddCameraShot(0.815213, 0.088207, 0.569083, -0.061575, -9.64634, 5.12238, 151.889);
		Game.AddCameraShot(-0.370867, -0.032819, -0.924493, 0.081811, -19.9087, 3.10979, 162.734);
		Game.AddCameraShot(0.635946, -0.036858, -0.769562, -0.044602, 35.1663, 15.5979, 247.284);
	}

	public function postLoad() {
		Objectives.conquest({
			teamATT: ATTACKERS,
			teamDEF: DEFENDERS,
			textATT: "game.modes.con",
			textDEF: "game.modes.con2",
			multiplayerRules: true,
		}, [cp1, cp2, cp3, cp4, cp5, cp6]).Start();
		Game.EnableSPHeroRules();
		Game.DisableBarriers("doorbarrier");
	}

	static function pools(sizes:Map<String, Int>)
		for (pool => size in sizes) Game.SetMemoryPoolSize(pool, size);
}

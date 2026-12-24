import bf2lib.AddonFiles;
import bf2lib.ConquestMission;
import bf2lib.Events;
import bf2lib.Game;
import bf2lib.LandMission.Locals;
import bf2lib.Army;
import bfxlib.names.BfxGam;
import bfxlib.names.BfxSides;
import bf2lib.names.*;

/** The game's own maps where Death Watch fights, read from the game: nothing of them is in this addon. The values are from BFX's Clone
	Wars missions for them. **/
class StockMaps {
	/** Black Sun's fortress. The console at the lava bridge raises and drops it. **/
	public static final mustafar:ConquestMap = {
		files: AddonFiles.game,
		file: "mus/mus1.lvl",
		layer: "MUS1_CONQUEST",
		ceiling: 100,
		units: 32,
		reinforcements: 250,
		posts: ["cp1", "cp2", "cp3", "cp4", "cp5", "cp6"],
		planet: Mustafar,
		load: () -> Game.AISnipeSuitabilityDist(30),
		pools: () -> Game.SetMemoryPoolSize("EntitySoundStatic", 133),
		start: () -> {
			Game.UnblockPlanningGraphArcs("Connection74");
			for (barrier in ["1", "BALCONEY", "bALCONEY2", "hallway_f", "hackdoor", "outside"]) Game.DisableBarriers(barrier);
			raiseBridge();
			Events.OnObjectRespawnName(_ -> raiseBridge(), "DingDong");
			Events.OnObjectKillName((_, _) -> dropBridge(), "DingDong");
		},
		camera: () -> {
			Game.AddCameraShot(0.446393, -0.064402, -0.883371, -0.127445, -93.406929, 72.953865, -35.479401);
			Game.AddCameraShot(-0.297655, 0.057972, -0.935337, -0.182169, -2.384067, 71.165306, 18.453350);
			Game.AddCameraShot(0.972488, -0.098362, 0.210097, 0.021250, -42.577881, 69.453072, 4.454691);
			Game.AddCameraShot(0.951592, -0.190766, -0.236300, -0.047371, -44.607018, 77.906273, 113.228661);
			Game.AddCameraShot(0.841151, -0.105984, 0.526154, 0.066295, 109.567764, 77.906273, 7.873035);
		},
	};

	static function raiseBridge():Void {
		moveBridge("lava_bridge_drop", "lava_bridge_raise");
		for (arc in ["Connection82", "Connection83"]) Game.UnblockPlanningGraphArcs(arc);
		Game.DisableBarriers("Bridge");
	}

	static function dropBridge():Void {
		moveBridge("lava_bridge_raise", "lava_bridge_drop");
		for (arc in ["Connection82", "Connection83"]) Game.BlockPlanningGraphArcs(arc);
		Game.EnableBarriers("Bridge");
	}

	static function moveBridge(before:String, now:String):Void {
		Game.PauseAnimation(before);
		Game.RewindAnimation(now);
		Game.PlayAnimation(now);
	}

	public static final jabbasPalace:ConquestMap = {
		files: AddonFiles.game,
		file: "TAT/tat3.lvl",
		layer: "tat3_con",
		ceiling: 90,
		units: 32,
		reinforcements: 225,
		posts: ["cp1", "cp2", "cp3", "cp4", "cp5"],
		planet: JabbasPalace,
		load: () -> Game.AISnipeSuitabilityDist(30),
		pools: () -> {
			Game.SetMemoryPoolSize("RedOmniLight", 146);
			Game.SetMemoryPoolSize("SoundSpaceRegion", 80);
		},
		camera: () -> {
			Game.SetDenseEnvironment(true);
			AddonFiles.game.openStream("sound/tat.lvl", "tat3_emt");
			Game.AddCameraShot(0.685601, -0.253606, -0.639994, -0.236735, -65.939224, -0.176558, 127.400444);
			Game.AddCameraShot(0.786944, 0.050288, -0.613719, 0.039218, -80.626396, 1.175180, 133.205551);
			Game.AddCameraShot(0.997982, 0.061865, -0.014249, 0.000883, -65.227898, 1.322798, 123.976990);
			Game.AddCameraShot(0.773980, -0.100127, -0.620077, -0.080217, -61.123989, -0.629283, 176.066025);
			Game.AddCameraShot(0.971737, -0.118739, -0.202524, -0.024747, -16.591295, -1.371236, 147.933029);
		},
	};

	/** They fight both sides, as in BFX. **/
	public static function jabbasGuards():Locals return {
		name: "locals",
		count: 6,
		units: [Army.slot(BfxGam.gam_inf_gamorreanguard, 3, 3), Army.slot(BfxGam.gam_inf_weequay, 3, 3)],
		load: () -> BfxSides.gam.load([gam_inf_weequay, gam_inf_gamorreanguard]),
	};

	public static final jediTemple:ConquestMap = {
		files: AddonFiles.game,
		file: "cor/cor1.lvl",
		layer: "cor1_Conquest",
		ceiling: 40,
		units: 32,
		reinforcements: 300,
		posts: ["cp1", "cp2", "cp3", "cp4", "cp5", "cp6"],
		planet: Coruscant,
		load: () -> {
			Game.SetMapNorthAngle(180, 1);
			Game.AISnipeSuitabilityDist(30);
			BfxSides.tur.load([tur_bldg_laser]);
			// the ships in the sky
			Sides.rep.load([], [rep_fly_assault_dome, rep_fly_gunship_dome]);
			Sides.cis.load([], [cis_fly_droidfighter_dome]);
		},
		start: () -> {
			// (3 and 4 are the game's: BFX leaves them out, and one can stand on the scenery down there)
			for (region in ["death1", "death2", "death3", "death4", "DeathRegion1"]) Game.AddDeathRegion(region);
			for (size in [8, 16, 32, 64]) Game.SetClassProperty('com_inv_col_$size', "SoldierCollision", "none");
			for (door in [
				"SideDoor1", "MainLibraryDoors", "SideDoor2", "SIdeDoor3", "ComputerRoomDoor1", "StarChamberDoor1",
				"StarChamberDoor2", "WarRoomDoor1", "WarRoomDoor2", "WarRoomDoor3",
			]) Game.DisableBarriers(door);
			Game.PlayAnimation("DoorOpen01");
			Game.PlayAnimation("DoorOpen02");
		},
		camera: () -> {
			Game.SetDenseEnvironment(true);
			Game.AddCameraShot(0.419938, 0.002235, -0.907537, 0.004830, -15.639358, 5.499980, -176.911179);
			Game.AddCameraShot(0.994506, 0.104463, -0.006739, 0.000708, 1.745251, 5.499980, -118.700668);
			Game.AddCameraShot(0.008929, -0.001103, -0.992423, -0.122538, 1.366768, 16.818106, -114.422173);
			Game.AddCameraShot(0.761751, -0.117873, -0.629565, -0.097419, 59.861904, 16.818106, -81.607773);
			Game.AddCameraShot(0.947720, -0.145318, 0.280814, 0.043058, 11.650738, 16.955814, 28.359180);
		},
	};
}

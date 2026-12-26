import bf2lib.AddonFiles;
import bf2lib.ConquestMission;
import bf2lib.Game;
import bf2lib.Regions;
import bf2lib.Types;
import bfxlib.names.BfxSides;

/** Death Watch Bunker by AQT (in the list without "Endor": the game has an "Endor: Bunker", another map): a forest at night, in the rain or in the sun, and a bunker under it. The values are from its own mission.
	Its armies, Ewoks and campaign stay out. **/
class Bunker {
	public static final map:ConquestMap = {
		files: AddonFiles.own,
		file: "DWB/DWB.lvl",
		layer: "DWB_conquest",
		loadingScreen: "Load/dwb.lvl",
		ceiling: 100,
		units: 32,
		reinforcements: 250,
		posts: [for (i in 1...9) "cp" + i],
		skies: [
			for (weather in ["sunny", "rainy", "night"])
				{file: "DWB/sky.lvl", layer: weather, mapLayer: "DWB_" + weather}
		],
		planet: Yavin,
		also: {cloneWars: [PolisMassa]}, // for the doors
		sounds: [{file: "Sound/dwb.lvl", bank: "dwbgcw", stream: "dwbgcw"}], // the doors, and the forest
		load: () -> BfxSides.tur.load([tur_bldg_laser, tur_bldg_chaingun_roof]),
		pools: () -> {
			Game.SetMemoryPoolSize("EntityLight", 200);
			Game.SetMemoryPoolSize("PathNode", 1024);
			Game.SetMemoryPoolSize("Obstacle", 1024);
			Game.SetMemoryPoolSize("TreeGridStack", 1024);
			Game.SetMemoryPoolSize("SoundSpaceRegion", 64);
		},
		start: () -> {
			Game.AddDeathRegion("deathregion");
			for (barrier in ["Lift", "Shield0", "Shield1"].concat([for (i in 0...13) if (i != 10) "Door" + i])) Game.DisableBarriers("Barrier" + barrier);
			for (i in 0...9) Game.SetProperty("terminal_collision" + (i == 0 ? "" : "" + i), "IsVisible", 0);
			Game.SetProperty("neu_prop_corridor_door6", "IsLocked", 1); // (the campaign's)
			for (i in 0...16) Game.SetProperty("tur_bldg_chaingun_roof" + (i == 0 ? "" : "" + i), "Team", "0");
			// the Ewoks' posts: one for each side
			Game.SetProperty("cp7", "Team", "1");
			Game.SetProperty("cp1", "Team", "2");
			for (i in 1...3)
				Regions.onEnter("teleport" + i, character -> {
					final unit = Game.GetCharacterUnit(character);
					if (unit != null) Game.SetEntityMatrix(unit, Game.GetPathPoint("teleport" + i + "_spawn", 0));
				});
		},
		camera: () -> {
			Game.SetNumBirdTypes(1);
			Game.SetBirdType(0, 1, "bird");
			Game.AddCameraShot(-0.479274, 0.052212, -0.870958, -0.094883, -30.9684, 56.8542, 159.032);
			Game.AddCameraShot(0.622061, -0.043287, -0.779885, -0.054269, 17.5693, 37.4907, -60.6298);
			Game.AddCameraShot(0.817872, -0.121119, -0.556439, -0.082403, -76.7804, 40.7874, -4.50832);
		},
	};
}

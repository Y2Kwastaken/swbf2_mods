import bf2lib.AddonFiles;
import bf2lib.ConquestMission;
import bf2lib.Game;
import bf2lib.Types;
import bf2lib.names.Sides;
import bfxlib.names.BfxSides;

/** Other people's maps, copied into this addon by the build, with the values from their own missions. The unpacked downloads are in
	mods/ (not in git). **/
class OtherMaps {
	/** Galidraan: Snowcapped Forest by bobfinkl: a forest in the snow, with a bunker of the old Mandalorians under it. **/
	public static final galidraan:ConquestMap = {
		files: AddonFiles.own,
		file: "GAD/GAD.lvl",
		layer: "GAD_conquest",
		ceiling: 30,
		units: 32,
		reinforcements: 250,
		posts: ["cp1", "cp2", "cp3", "cp4", "cp5", "cp6", "cp7", "cp8"],
		planet: Yavin,
		also: {cloneWars: [Hoth]}, // for the turret
		load: () -> BfxSides.tur.load([tur_bldg_laser, tur_bldg_chaingun_tripod]),
		start: () -> {
			Game.BlockPlanningGraphArcs("balance");
			for (barrier in ["nobunker1", "nobunker2", "nobunker3"]) Game.DisableBarriers(barrier);
		},
		camera: () -> {
			AddonFiles.game.openStream("sound/yav.lvl", "yav1_emt");
			Game.AddCameraShot(0.908386, -0.209095, -0.352873, -0.081226, -45.9225, -19.1141, 77.0226);
			Game.AddCameraShot(-0.481173, 0.024248, -0.875181, -0.044103, 14.7673, -30.6023, -144.507);
			Game.AddCameraShot(0.839161, 0.012048, -0.543698, 0.007806, 19.1524, -49.8023, 24.3373);
			Game.AddCameraShot(0.765213, -0.051873, 0.640215, 0.0434, 57.6925, -48.3023, 16.5407);
			Game.AddCameraShot(-0.38232, 0.022132, -0.922222, -0.053386, 20.671, -42.9023, 135.513);
		},
	};

	/** Nal Hutta: Slums by EraOfDesann. **/
	public static final nalHutta:ConquestMap = {
		files: AddonFiles.own,
		file: "HUT/HUT.lvl",
		layer: "HUT_conquest",
		ceiling: 40,
		units: 32,
		reinforcements: 250,
		posts: ["cp1", "cp2", "cp3", "cp4", "cp5", "cp6", "cp7", "cp8"],
		planet: Kashyyyk,
		load: () -> {
			BfxSides.tur.load([tur_bldg_laser, tur_bldg_tower]);
			// the ships overhead
			AddonFiles.own.readUnits("SIDE/FLY.lvl", [for (ship in ["domeship", "Domeship2", "Passengership", "rax_scollector_v4_t"]) UnitClass.named(ship)]);
			Sides.imp.load([], [imp_fly_destroyer_dome]);
		},
		camera: () -> {
			Game.SetNumBirdTypes(1);
			Game.SetBirdType(0, 1, "bird");
			Game.AddCameraShot(0.848782, 0.066194, 0.522995, -0.040787, 176.365, 6.00916, 81.6283);
			Game.AddCameraShot(-0.312871, 0.034323, -0.943515, -0.103508, 263.294, 16.7572, -60.3833);
			Game.AddCameraShot(0.794501, 0.100186, 0.594236, -0.074933, 120.152, 2.22087, -67.2721);
			Game.AddCameraShot(0.888544, 0.065466, -0.45287, 0.033366, 67.6155, 3.76254, 61.7961);
		},
	};

	/** Coruscant: Streets by Rends. **/
	public static final coruscant:ConquestMap = {
		files: AddonFiles.own,
		file: "CO2/CO2.lvl",
		layer: "CO2_conquest",
		pits: [ // the alleys behind the houses: one can drop in from the walkway, and nothing leads out
			{x: [185, 199], z: [30, 87], below: 3},
			{x: [185, 199], z: [114, 157], below: 3},
			{x: [50, 185], z: [150.5, 157], below: 3},
		],
		ceiling: 30,
		units: 32,
		reinforcements: 250,
		posts: ["cp1", "cp2", "cpCasino", "cpDisco", "cpEmpore", "cpHaus", "cpMarket"],
		planet: Utapau,
		load: () -> {
			BfxSides.tur.load([tur_bldg_laser, tur_bldg_tower]);
			// the buses overhead
			AddonFiles.own.readUnits("SIDE/cor.lvl", [for (bus in ["cor_fly_airbus2_dome", "cor_fly_airbus_dome"]) UnitClass.named(bus)]);
		},
		start: () -> Game.AddDeathRegion("deathregion"),
		camera: () -> {
			Game.AddCameraShot(0.711211, -0.052765, 0.699075, 0.051864, 164.155, 15.5388, 112.475);
			Game.AddCameraShot(0.939568, 0.10511, 0.32381, -0.036225, 23.3395, 14.6336, 37.0233);
			Game.AddCameraShot(0.998328, -0.047958, -0.03224, -0.001549, 93.0787, 5.72608, 17.7838);
			Game.AddCameraShot(0.782956, -0.099783, -0.609096, -0.077626, -47.2862, 15.5587, 116.04);
		},
	};
}

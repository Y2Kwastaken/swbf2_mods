import bf2lib.FallNet;
import bf2lib.AddonFiles;
import bf2lib.ConquestMission;
import bf2lib.Game;
import bf2lib.Types;
import bf2lib.names.*;

/** The pack's 21 land maps, with the values from its own Conquest missions. The build copies their
	files from the pack (`copyFrom` in ConversionLite). **/
class ConversionMaps {
	/** The pack's vehicle sounds, 5 KB. **/
	static final VEHICLES:SoundBank = {file: "RAX/tes.lvl", bank: "tescw"};

	/** Alderaan (AB1) **/
	public static final alderaan:ConquestMap = {
		files: AddonFiles.own,
		file: "AB1/AB1.lvl",
		layer: "AB1_conquest",
		pits: [{x: [-7, 10], z: [116, 176], below: 3}], // between the walls behind the building in the east
		ceiling: 70,
		posts: ["cp1", "cp2", "cp3", "cp4", "cp5"],
		planet: Mygeeto,
		civilWarPlanet: Hoth,
		also: {cloneWars: [Yavin], civilWar: [Yavin]}, // (its small waterfall too)
		sounds: [VEHICLES],
		loadingScreen: "Load/alscreen.lvl",
		camera: () -> {
			Game.AddCameraShot(0.974338, -0.22218, 0.035172, 0.00802, -82.6646, 23.6683, 43.9557);
			Game.AddCameraShot(0.390197, -0.089729, -0.89304, -0.205362, 23.5636, 12.9149, -101.466);
			Game.AddCameraShot(0.169759, 0.002225, -0.985398, 0.012916, 126.973, 4.03963, -22.0206);
			Game.AddCameraShot(0.677453, -0.041535, 0.733016, 0.044942, 97.5178, 4.03963, 36.8535);
			Game.AddCameraShot(0.866029, -0.156506, 0.467299, 0.084449, 7.68564, 7.13069, -10.8952);
		},
	};

	/** Naboo: Plains (AT4) **/
	public static final nabooPlains:ConquestMap = {
		files: AddonFiles.own,
		file: "AT4/at4.lvl",
		layer: "naboo1_conquest",
		loadingScreen: "Load/AT4.lvl",
		ceiling: 40,
		posts: ["CP1", "CP2", "CP3", "CP4", "CP11"],
		planet: Yavin,
		civilWarPlanet: Mygeeto,
		sounds: [VEHICLES],
		camera: () -> {
			Game.AddCameraShot(0.908386, -0.209095, -0.352873, -0.081226, -45.9225, -19.1141, 77.0226);
			Game.AddCameraShot(-0.481173, 0.024248, -0.875181, -0.044103, 14.7673, -30.6023, -144.507);
			Game.AddCameraShot(0.999914, -0.012495, -0.004416, -5.5e-05, 1.14325, -33.6023, -76.8844);
			Game.AddCameraShot(0.839161, 0.012048, -0.543698, 0.007806, 19.1524, -49.8023, 24.3373);
			Game.AddCameraShot(0.467324, 0.006709, -0.883972, 0.012691, 11.8252, -49.8023, -7.00072);
			Game.AddCameraShot(0.861797, 0.001786, -0.507253, 0.001051, -11.986, -59.7022, 23.2632);
			Game.AddCameraShot(0.628546, -0.042609, -0.774831, -0.052525, 20.4299, -48.3023, 9.77171);
			Game.AddCameraShot(0.765213, -0.051873, 0.640215, 0.0434, 57.6925, -48.3023, 16.5407);
		},
	};

	/** Kashyyyk: Docks (AT5) **/
	public static final kashyyykDocks:ConquestMap = {
		files: AddonFiles.own,
		file: "AT5/AT5.lvl",
		layer: "Kas2_conquest",
		loadingScreen: "Load/AT5.lvl",
		ceiling: 40,
		posts: ["cp1", "cp2", "cp3", "cp4", "cp5", "cp10", "cp11"],
		planet: Kashyyyk,
		sounds: [VEHICLES],
		birdsAndFish: true,
		load: () -> Sides.tur.load([tur_bldg_laser, tur_weap_built_gunturret]),
		camera: () -> {
			Game.AddCameraShot(0.999802, -0.015964, 0.01184, 0.000189, 113.108, 1.02273, 269.667);
			Game.AddCameraShot(0.953681, -0.012084, -0.300552, -0.003808, 19.1689, 2.54273, 119.975);
			Game.AddCameraShot(0.523602, -0.007785, 0.851833, 0.012665, 262.619, 16.203, -53.651);
		},
	};

	/** Kashyyyk: Islands (AT6) **/
	public static final kashyyykIslands:ConquestMap = {
		files: AddonFiles.own,
		file: "AT6/AT6.lvl",
		layer: "Kashyyyk1_conquest",
		loadingScreen: "Load/AT6.lvl",
		ceiling: 40,
		posts: ["CP1", "CP2", "CP3", "CP4", "CP5", "CP6"],
		planet: Mygeeto,
		also: {cloneWars: [Kashyyyk], civilWar: [Kashyyyk]},
		sounds: [VEHICLES],
		camera: () -> {
			Game.AddCameraShot(-0.421137, 0.025737, -0.904943, -0.055304, 216.392, -19.4225, -249.232);
			Game.AddCameraShot(0.701411, 0.037622, -0.710742, 0.038123, 49.0563, -29.0808, -87.6052);
			Game.AddCameraShot(0.916854, -0.005262, 0.399181, 0.002291, 222.269, -30.4381, -130.61);
		},
	};

	/** Naboo: Theed (AT7) **/
	public static final nabooTheed:ConquestMap = {
		files: AddonFiles.own,
		file: "AT7/AT7.lvl",
		layer: "naboo2_conquest",
		loadingScreen: "Load/AT7.lvl",
		ceiling: 40,
		posts: ["CP1", "CP2", "CP3", "CP4", "CP5", "CP6"],
		planet: Naboo,
		also: {cloneWars: [Yavin], civilWar: [Yavin]}, // its small waterfall
		sounds: [VEHICLES],
		load: () -> Sides.tur.load([tur_bldg_laser]),
		camera: () -> {
			Game.AddCameraShot(0.043175, -0.004986, -0.99246, -0.114603, -35.2906, -41.9914, -49.2245);
			Game.AddCameraShot(-0.301639, 0.004091, -0.953326, -0.012928, -156.348, -41.9914, -123.165);
			Game.AddCameraShot(0.080383, -0.004731, -0.995031, -0.058563, -257.164, -36.5703, -111);
		},
	};

	/** Bespin: Platforms (BS1) **/
	public static final bespinPlatforms:ConquestMap = {
		files: AddonFiles.own,
		file: "BS1/BS1.lvl",
		layer: "BS1_conquest",
		loadingScreen: "Load/BS1.lvl",
		ceiling: 225,
		posts: ["cp9", "cp12", "cp15", "cp16", "cp17", "cp18", "cp19"],
		planet: Mygeeto,
		sounds: [VEHICLES],
		units: 30,
		pools: () -> {
			Game.SetMemoryPoolSize("Aimer", 250);
			Game.SetMemoryPoolSize("EntityFlyer", 50);
			Game.SetMemoryPoolSize("MountedTurret", 40);
		},
		load: () -> AddonFiles.own.readUnits("SIDE/vehicles.lvl", [UnitClass.named("bes_bldg_aaa_turret")]), // part of the map
		camera: () -> {
			Game.AddCameraShot(0.793105, -0.062986, -0.603918, -0.047962, -170.584, 118.982, -150.443);
			Game.AddCameraShot(0.189716, 0.000944, -0.981826, 0.004887, -27.5943, 100.584, -176.478);
			Game.AddCameraShot(0.492401, 0.010387, -0.870113, 0.018354, 19.5907, 100.494, -47.8469);
		},
	};

	/** Bespin: Cloud City (BS2) **/
	public static final bespinCloudCity:ConquestMap = {
		files: AddonFiles.own,
		file: "BS2/BS2.lvl",
		layer: "BS2_conquest",
		loadingScreen: "Load/BS2.lvl",
		ceiling: -15,
		posts: ["CP1", "CP2", "CP3", "CP4", "CP5", "CP7"],
		planet: Yavin,
		civilWarPlanet: MosEisley,
		start: () -> for (thing in ["flag", "team1_capture_object", "team2_capture_object"]) Game.KillObject(thing), // the capture the flag modes use these
		camera: () -> {
			Game.AddCameraShot(0.364258, -0.004224, -0.931226, -0.010797, -206.27, -44.2047, 88.8371);
			Game.AddCameraShot(0.327508, 0.002799, -0.94481, 0.008076, -184.781, -59.802, -28.1189);
			Game.AddCameraShot(0.572544, -0.01356, -0.819532, -0.01941, -244.788, -61.5416, -44.2605);
		},
	};

	/** Concord Dawn (CDN) **/
	public static final concordDawn:ConquestMap = {
		files: AddonFiles.own,
		file: "CDN/CDN.lvl",
		layer: "CDN_conquest",
		loadingScreen: "Load/CDN.lvl",
		ceiling: 160,
		posts: ["CP1", "CP2", "CP3", "CP4", "CP5", "CP6"],
		planet: Mygeeto,
		also: {cloneWars: [Geonosis], civilWar: [Hoth]},
		sounds: [VEHICLES],
		units: 32,
		reinforcements: 300,
		camera: () -> {
			Game.AddCameraShot(0.986498, 0.081488, 0.141581, -0.011695, -570.892, 51.2549, -147.236);
			Game.AddCameraShot(-0.278518, 0.019196, -0.960069, -0.018102, -463.541, 57.8857, 135.108);
			Game.AddCameraShot(0.619917, -0.023518, -0.783703, -0.030979, -859.906, 8.46555, 830.603);
		},
	};

	/** Endar Spire (ESK) **/
	public static final endarSpire:ConquestMap = {
		files: AddonFiles.own,
		file: "ESK/ESK.lvl",
		layer: "ESK_conquest",
		ceiling: 40,
		posts: ["cp1", "cp2", "cp3", "cp4"],
		planet: TantiveIV,
		loadingScreen: "Load/esscreen.lvl",
		camera: () -> {
			Game.AddCameraShot(0.794304, -0.044058, 0.604991, 0.033557, -51.3199, 4.99803, 151.245);
		},
	};

	/** Geonosis: Spire (GO1) **/
	public static final geonosisSpire:ConquestMap = {
		files: AddonFiles.own,
		file: "GO1/GO1.lvl",
		layer: "GO1_conquest",
		loadingScreen: "Load/GO1.lvl",
		ceiling: 30,
		posts: ["cp2", "cp3", "cp5", "cp6", "cp7", "cp10", "cp13", "cp14"],
		planet: Geonosis,
		civilWarPlanet: MosEisley,
		also: {civilWar: [Mygeeto, Geonosis]},
		sounds: [VEHICLES],
		units: 28,
		load: () -> Sides.tur.load([tur_bldg_geoturret]),
		camera: () -> {
			Game.AddCameraShot(0.996091, 0.085528, -0.022005, 0.001889, -6.9427, -59.1972, 26.1369);
			Game.AddCameraShot(0.906778, 0.081875, -0.411906, 0.037192, 26.374, -59.9379, 122.554);
			Game.AddCameraShot(0.994219, 0.074374, 0.077228, -0.005777, 90.9396, -49.2939, -69.5711);
		},
	};

	/** Haruun Kal (HAR) **/
	public static final haruunKal:ConquestMap = {
		files: AddonFiles.own,
		file: "HAR/HAR.lvl",
		layer: "HAR_conquest",
		loadingScreen: "Load/HAR.lvl",
		ceiling: 120,
		posts: ["cp1", "cp2", "cp3", "cp4", "cp5", "cp6", "cp7", "cp8"],
		planet: Yavin,
		civilWarPlanet: Mygeeto,
		also: {cloneWars: [Geonosis]},
		sounds: [VEHICLES],
		units: 32,
		reinforcements: 300,
		camera: () -> {
			Game.AddCameraShot(0.913273, -0.010095, 0.407214, 0.002721, -506.912, 22.7674, 354.174);
			Game.AddCameraShot(0.973274, -0.105948, -0.203541, -0.009134, -194.301, -0.816396, 179.866);
			Game.AddCameraShot(-0.235349, 0.017979, -0.968921, -0.074021, -680.82, 72.5403, -246.573);
			Game.AddCameraShot(0.675171, 0.016582, -0.737474, -0.001257, 481.74, 25.4695, -153.953);
			Game.AddCameraShot(0.836509, 0.016097, 0.546544, 0.035818, -48.3693, -3.76731, -674.659);
		},
	};

	/** Ord Ibanna (IBN) **/
	public static final ordIbanna:ConquestMap = {
		files: AddonFiles.own,
		file: "IBN/IBN.lvl",
		layer: "IBN_conquest",
		loadingScreen: "Load/IBN.lvl",
		ceiling: 150,
		posts: ["CP1", "CP2", "CP3", "CP4", "CP5"],
		planet: Yavin,
		civilWarPlanet: MosEisley,
		sounds: [VEHICLES],
		camera: () -> {
			Game.AddCameraShot(0.733008, -0.04226, 0.67778, 0.039076, -0.30263, 28.7944, 75.828);
			Game.AddCameraShot(0.752832, 0.032206, 0.656823, -0.028098, 80.7, 52.8641, 7.29323);
			Game.AddCameraShot(0.738173, -0.186605, 0.628518, 0.158885, 80.2878, 56.5165, 7.3138);
			Game.AddCameraShot(0.977212, -0.185205, 0.1019, 0.019312, 68.3826, 45.0972, -38.3068);
		},
	};

	/** Kamino: Tipoca City (KM1) **/
	public static final kaminoTipocaCity:ConquestMap = {
		files: AddonFiles.own,
		file: "KM1/KM1.lvl",
		layer: "KM1_conquest",
		loadingScreen: "Load/KM1.lvl",
		ceiling: 230,
		posts: ["CP2", "CP4", "CP5", "CP10", "CP11", "CP12", "CP13"],
		planet: Kamino,
		units: 28,
		load: () -> Sides.tur.load([tur_bldg_chaingun_roof, tur_weap_built_gunturret]),
		camera: () -> {
			Game.AddCameraShot(0.190478, -0.010945, -0.980014, -0.056312, -26.0913, 55.965, 159.458);
			Game.AddCameraShot(-0.376571, -0.019637, -0.924923, 0.048232, 176.042, 53.9576, 244.261);
			Game.AddCameraShot(0.639254, -0.073533, 0.760457, 0.087475, 78.3953, 72.5386, 344.087);
		},
	};

	/** Methlyn (MTH) **/
	public static final methlyn:ConquestMap = {
		files: AddonFiles.own,
		file: "MTH/MTH.lvl",
		layer: "MTH_conquest",
		loadingScreen: "Load/MTH.lvl",
		ceiling: 50,
		posts: ["CP1CON", "CP2CON", "CP3CON", "CP4CON", "CP5CON", "CP6CON"],
		planet: Yavin,
		civilWarPlanet: MosEisley,
		camera: () -> {
			Game.AddCameraShot(0.798351, -0.043309, 0.599752, 0.032535, -0.736712, 6.043, 63.256);
			Game.AddCameraShot(0.885518, -0.014688, 0.464309, 0.007701, -57.9395, 4.92685, 245.475);
			Game.AddCameraShot(0.038566, -0.002294, -0.99749, -0.059332, -51.8671, 15.3608, -9.70728);
			Game.AddCameraShot(0.92931, -0.109244, -0.350361, -0.041186, 139.699, 6.50296, 70.0408);
			Game.AddCameraShot(0.754869, -0.211106, -0.598027, -0.167244, 159.477, 31.5016, 137.945);
			Game.AddCameraShot(-0.183564, -0.001329, -0.982981, 0.007116, 92.3848, 46.8178, -100.556);
		},
	};

	/** Naboo: Prototype (NPT) **/
	public static final nabooPrototype:ConquestMap = {
		files: AddonFiles.own,
		file: "NPT/nabproto.lvl",
		loadingScreen: "Load/NPT.lvl",
		ceiling: 40,
		posts: ["LandingZone", "Ruins", "AirTerminal", "Orchard", "CentralBridge"],
		planet: Mygeeto,
		also: {cloneWars: [Geonosis]},
		sounds: [VEHICLES],
		camera: () -> {
			Game.AddCameraShot(0.908386, -0.209095, -0.352873, -0.081226, -45.9225, -19.1141, 77.0226);
			Game.AddCameraShot(-0.481173, 0.024248, -0.875181, -0.044103, 14.7673, -30.6023, -144.507);
			Game.AddCameraShot(0.999914, -0.012495, -0.004416, -5.5e-05, 1.14325, -33.6023, -76.8844);
			Game.AddCameraShot(0.839161, 0.012048, -0.543698, 0.007806, 19.1524, -49.8023, 24.3373);
			Game.AddCameraShot(0.467324, 0.006709, -0.883972, 0.012691, 11.8252, -49.8023, -7.00072);
			Game.AddCameraShot(0.861797, 0.001786, -0.507253, 0.001051, -11.986, -59.7022, 23.2632);
			Game.AddCameraShot(0.628546, -0.042609, -0.774831, -0.052525, 20.4299, -48.3023, 9.77171);
			Game.AddCameraShot(0.765213, -0.051873, 0.640215, 0.0434, 57.6925, -48.3023, 16.5407);
		},
	};

	/** Rattatak (RAT) **/
	public static final rattatak:ConquestMap = {
		files: AddonFiles.own,
		file: "RAT/RAT.lvl",
		layer: "RAT_conquest",
		loadingScreen: "Load/RAT.lvl",
		ceiling: 200,
		posts: ["con_cp1", "con_cp2", "con_cp3", "con_cp4", "con_cp5", "con_cp6", "con_cp7"],
		planet: Geonosis,
		civilWarPlanet: MosEisley,
		camera: () -> {
			Game.AddCameraShot(0.925813, -0.008002, -0.377883, -0.003266, 137.176, 37.8492, 37.0135);
			Game.AddCameraShot(0.695085, 0.008553, 0.718822, -0.008845, 148.212, 37.8492, 42.8508);
			Game.AddCameraShot(-0.249973, 0.025334, -0.962989, -0.097595, -47.8034, 7.35802, 42.1607);
			Game.AddCameraShot(0.902956, 0.17622, -0.384682, 0.075074, -9.3298, 1.7231, 119.55);
		},
	};

	/** Raxus Prime (RAX) **/
	public static final raxusPrime:ConquestMap = {
		files: AddonFiles.own,
		file: "RAX/RAX.lvl",
		layer: "RAX_con",
		loadingScreen: "Load/RAX.lvl",
		ceiling: 40,
		posts: ["CP1_con", "CP2_con", "CP3_con", "CP4_con", "CP5_con", "CP6_con"],
		planet: Kashyyyk,
		civilWarPlanet: Mygeeto,
		also: {cloneWars: [Utapau]},
		sounds: [VEHICLES],
		units: 32,
		reinforcements: 300,
		start: () -> for (thing in ["flag1", "flag2", "team1_base", "team2_base"]) Game.KillObject(thing), // the capture the flag modes use these
		camera: () -> {
			Game.AddCameraShot(0.598649, 0.016461, 0.800737, 0.012998, 252.598, 2.82176, -379.664);
			Game.AddCameraShot(-0.336018, -0.029464, -0.940641, -0.03765, -59.6647, 13.8964, -35.0112);
			Game.AddCameraShot(0.875354, 0.006404, -0.481297, -0.045479, -72.3119, 14.3262, -29.4822);
			Game.AddCameraShot(0.95201, 0.120255, -0.279233, 0.035272, 40.652, 1.82798, 273.955);
		},
	};

	/** Rhen Var: Harbor (RH1) **/
	public static final rhenVarHarbor:ConquestMap = {
		files: AddonFiles.own,
		file: "RH1/RH1.lvl",
		layer: "RH1_conquest",
		loadingScreen: "Load/RH1.lvl",
		ceiling: 40,
		posts: ["cp2", "cp3", "cp5", "cp6", "cp7"],
		planet: Geonosis,
		civilWarPlanet: Mygeeto,
		also: {civilWar: [Hoth]},
		sounds: [VEHICLES],
		camera: () -> {
			Game.AddCameraShot(0.237977, 0.038345, -0.958155, 0.154386, -231.233, 9.04029, 33.1241);
			Game.AddCameraShot(0.931093, 0.004173, -0.364754, 0.001635, -111.029, 7.04915, 58.5976);
			Game.AddCameraShot(0.912982, -0.196456, -0.349585, -0.075224, -152.504, 46.8031, 144.81);
		},
		start: () -> FallNet.start(), // (three gaps in the cliffs)
	};

	/** Rhen Var: Citadel (RNV) **/
	public static final rhenVarCitadel:ConquestMap = {
		files: AddonFiles.own,
		file: "RNV/RNV.lvl",
		layer: "RNV_conquest",
		pits: [ // the chasm: the map's own death region begins below its floor
			{x: [-326, -239], z: [-209.5, -115], below: -5},
			{x: [-106, -93], z: [-228, -197], below: 4},
		],
		loadingScreen: "Load/RNV.lvl",
		ceiling: 32,
		posts: ["cp1", "cp2", "cp3", "cp4", "cp5", "cp6", "cp7"],
		planet: Mygeeto,
		load: () -> Sides.tur.load([tur_bldg_laser]),
		start: () -> Game.AddDeathRegion("DeathRegion"),
		camera: () -> {
			Game.AddCameraShot(0.994005, -0.109073, 0.007486, 0.000821, -203.098, 26.6248, -101.682);
			Game.AddCameraShot(0.104328, -0.022317, -0.972296, -0.207984, -266.398, 24.9532, -251.514);
			Game.AddCameraShot(0.908227, 0.026135, 0.417489, -0.012014, -101.176, 12.7841, -199.054);
		},
	};

	/** Tatooine: Dune Sea (TA1) **/
	public static final tatooineDuneSea:ConquestMap = {
		files: AddonFiles.own,
		file: "TA1/tat1.lvl",
		layer: "tat1_conquest",
		loadingScreen: "Load/TA1.lvl",
		ceiling: 115,
		posts: ["cp1", "cp2", "cp3", "cp4", "cp7", "cp10"],
		planet: Yavin,
		civilWarPlanet: Mygeeto,
		also: {cloneWars: [MosEisley], civilWar: [MosEisley]},
		sounds: [VEHICLES],
		load: () -> AddonFiles.own.readUnits("SIDE/tat_stuff.lvl", [UnitClass.named("tat1_bldg_sarlaccpit")]),
		camera: () -> {
			Game.AddCameraShot(-0.404895, 0.000992, -0.91436, -0.00224, -85.5399, 20.5363, 141.699);
			Game.AddCameraShot(0.040922, 0.004049, -0.994299, 0.098381, -139.73, 17.5466, -34.3609);
			Game.AddCameraShot(-0.31236, 0.016223, -0.948547, -0.049263, -217.381, 20.151, 54.5143);
		},
	};

	/** Yavin 4: Arena (YV2) **/
	public static final yavinArena:ConquestMap = {
		files: AddonFiles.own,
		file: "YV2/YV2.lvl",
		layer: "YAV2_conquest",
		loadingScreen: "Load/YV2.lvl",
		ceiling: 40,
		posts: ["cp1", "cp2", "cp3", "cp4", "cp5"],
		planet: Yavin,
		civilWarPlanet: Mygeeto,
		sounds: [VEHICLES],
		camera: () -> {
			Game.AddCameraShot(0.998324, 0.042165, -0.039592, 0.001672, 2.72989, -49.0618, -56.202);
			Game.AddCameraShot(0.394474, -0.064969, -0.904423, -0.148957, -42.978, -33.6854, -31.2365);
			Game.AddCameraShot(0.499178, -0.030334, -0.864374, -0.052527, -46.4706, -46.5742, 89.6588);
		},
	};
}

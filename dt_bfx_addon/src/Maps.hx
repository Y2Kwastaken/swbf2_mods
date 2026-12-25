import DarkTimesNames;
import bf2lib.FallNet;
import bf2lib.AddonFiles;
import bf2lib.ConquestMission;
import bf2lib.Game;
import bf2lib.Regions;
import bf2lib.names.*;

/** The 13 land maps of Dark Times II, with the values from its own Conquest missions. **/
class Maps {
	public static final darkTimes = new AddonFiles(AddonId.DarkTimes);

	/** Sullust: Jedi Conclave (SJC) **/
	public static final sullust:ConquestMap = {
		files: darkTimes,
		file: MapFile.Sullust,
		layer: Layer.SullustConquest,
		loadingScreen: LoadingScreen.Sullust,
		ceiling: 40,
		posts: [SullustPost.Cp1, SullustPost.Cp2, SullustPost.Cp3, SullustPost.Cp4, SullustPost.Cp5],
		skies: [
			{file: SkyFile.SullustDay, layer: Layer.SullustDay},
			{file: SkyFile.SullustNight, layer: Layer.SullustNight},
		],
		planet: MosEisley,
		sounds: [
			{file: SoundFile.SullustAndTaris, bank: BankName.SullustAndTaris, stream: SoundStream.SullustAndTaris},
			{file: SoundFile.Korriban, bank: BankName.Korriban},
		],
		start: () -> {
			// the kolto tanks bubble when a player walks up to them
			for (i => tank in [KoltoTank.Tank1, KoltoTank.Tank2, KoltoTank.Tank3, KoltoTank.Tank4, KoltoTank.Tank5])
				Regions.onEnter(KoltoTank.region(i + 1), character -> if (Game.IsCharacterHuman(character)) {
					Game.PauseAnimation(tank);
					Game.RewindAnimation(tank);
					Game.PlayAnimation(tank);
				});
		},
		camera: () -> {
			Game.AddCameraShot(0.963251, -0.014002, -0.26821, -0.003899, -132.056, 14.7152, 190.897);
		},
	};

	/** Taris: Into the Sea (TIS) **/
	public static final taris:ConquestMap = {
		files: darkTimes,
		file: MapFile.Taris,
		layer: Layer.TarisConquest,
		loadingScreen: LoadingScreen.Taris,
		ceiling: 70,
		posts: [Post.Cp1, Post.Cp2, Post.Cp3, Post.Cp4, Post.Cp5, Post.Cp6],
		skies: [
			{file: SkyFile.TarisRain, layer: Layer.TarisRainy},
			{file: SkyFile.TarisEvening, layer: Layer.TarisSunny},
			{file: SkyFile.TarisSunny, layer: Layer.TarisSunny},
		],
		planet: Dagobah,
		sounds: [
			{file: SoundFile.SullustAndTaris, bank: BankName.SullustAndTaris, stream: SoundStream.SullustAndTaris},
		],
		start: () -> Game.DisableBarriers(TarisBarrier.Doors),
		camera: () -> {
			Game.AddCameraShot(-0.154426, 0.009909, -0.985927, -0.063266, 83.9595, 5.12238, -16.0623);
			Game.AddCameraShot(0.24019, 0.030394, -0.962574, 0.121805, 44.1421, 5.12238, 100.515);
			Game.AddCameraShot(0.815213, 0.088207, 0.569083, -0.061575, -9.64634, 5.12238, 151.889);
			Game.AddCameraShot(-0.370867, -0.032819, -0.924493, 0.081811, -19.9087, 3.10979, 162.734);
			Game.AddCameraShot(0.635946, -0.036858, -0.769562, -0.044602, 35.1663, 15.5979, 247.284);
		},
	};

	/** Korriban: Catacombs (KSC) **/
	public static final korriban:ConquestMap = {
		files: darkTimes,
		file: MapFile.Korriban,
		layer: Layer.KorribanConquest,
		loadingScreen: LoadingScreen.Korriban,
		ceiling: 300,
		posts: [Post.Cp1, Post.Cp2, Post.Cp3, Post.Cp4, Post.Cp5, Post.Cp6, Post.Cp7, Post.Cp8],
		planet: MosEisley,
		sounds: [
			{file: SoundFile.Korriban, bank: BankName.Korriban},
		],
		start: () -> {
			// teleporters
			for (i in 1...5)
				Regions.onEnter(Teleporter.region(i), character -> {
					final unit = Game.GetCharacterUnit(character);
					if (unit != null) Game.SetEntityMatrix(unit, Game.GetPathPoint(Teleporter.exit(i), 0));
				});
		},
		camera: () -> {
			Game.AddCameraShot(0.902795, -0.102654, 0.414966, 0.047185, 30.1937, 85.0569, 566.618);
			Game.AddCameraShot(-0.052631, 0.002001, -0.997891, -0.037942, -139.179, 79.9681, 488.733);
			Game.AddCameraShot(-0.290291, -0.002097, -0.956911, 0.006912, -55.0794, 79.9681, 207.124);
		},
	};

	/** Kashyyyk: Treetops (KTV) **/
	public static final kashyyyk:ConquestMap = {
		files: darkTimes,
		file: MapFile.Kashyyyk,
		layer: Layer.KashyyykConquest,
		loadingScreen: LoadingScreen.Kashyyyk,
		ceiling: 40,
		posts: [Post.Cp1, Post.Cp2, Post.Cp3, Post.Cp4, Post.Cp5, Post.Cp6],
		skies: [
			{file: SkyFile.KashyyykRain, layer: Layer.KashyyykRain},
			{file: SkyFile.KashyyykDay, layer: Layer.KashyyykNormal},
			{file: SkyFile.KashyyykNight, layer: Layer.KashyyykNormal},
		],
		planet: MosEisley,
		sounds: [
			{file: SoundFile.Kashyyyk, bank: BankName.Kashyyyk, stream: SoundStream.Kashyyyk},
		],
		load: () -> Sides.tur.load([tur_bldg_tat_barge]),
		camera: () -> {
			Game.AddCameraShot(0.506099, -0.01215, -0.862141, -0.020697, -150.04, 1.84293, 229.122);
			Game.AddCameraShot(0.629276, -0.065973, 0.770156, 0.080743, -58.3852, 16.52, 33.2316);
			Game.AddCameraShot(0.157208, -0.025626, -0.974373, -0.158831, -170.738, 16.52, 112.506);
		},
	};

	/** Raxus Prime: Canyon (RXC) **/
	public static final raxusPrime:ConquestMap = {
		files: darkTimes,
		file: MapFile.RaxusPrime,
		layer: Layer.RaxusPrimeConquest,
		loadingScreen: LoadingScreen.RaxusPrime,
		ceiling: 50,
		posts: [Post.Cp1, Post.Cp2, Post.Cp3, Post.Cp4, Post.Cp5, Post.Cp6],
		skies: [
			{file: SkyFile.RaxusPrimeNight, layer: Layer.RaxusPrimeRain},
			{file: SkyFile.RaxusPrimeDay, layer: Layer.RaxusPrimeNormal},
		],
		planet: MosEisley,
		sounds: [
			{file: SoundFile.RaxusPrime, bank: BankName.RaxusPrime, stream: SoundStream.RaxusPrime},
		],
		camera: () -> {
			Game.AddCameraShot(-0.149538, -0.013887, -0.984422, 0.091421, 57.4232, 1.79454, -93.2504);
			Game.AddCameraShot(-0.183314, -0.020375, -0.976828, 0.108572, 78.7654, 2.09359, 74.5182);
			Game.AddCameraShot(0.233847, 0.027796, -0.965082, 0.114715, 130.661, 62.791, 438.689);
			Game.AddCameraShot(-0.043304, 0.008422, -0.980652, -0.190725, 65.3232, 142.875, -311.436);
			Game.AddCameraShot(0.982308, -0.186682, -0.014579, -0.002771, 55.586, 142.875, 320.128);
			Game.AddCameraShot(0.111818, 0.014156, -0.98576, 0.124795, 100.275, 1.46336, -127.54);
		},
	};

	/** Imdaar: Shore (IMD) **/
	public static final imdaar:ConquestMap = {
		files: darkTimes,
		file: MapFile.Imdaar,
		layer: Layer.ImdaarConquest,
		loadingScreen: LoadingScreen.Imdaar,
		ceiling: 40,
		posts: [Post.Cp1, Post.Cp2, Post.Cp3, Post.Cp4, Post.Cp5, Post.Cp6],
		skies: [
			{file: SkyFile.ImdaarNight, layer: Layer.ImdaarNight},
			{file: SkyFile.ImdaarDay, layer: Layer.ImdaarDay},
			{file: SkyFile.ImdaarMidnight, layer: Layer.ImdaarMidnight},
		],
		planet: Kashyyyk,
		also: {cloneWars: [Mygeeto], civilWar: [Mygeeto]},
		camera: () -> {
			Game.AddCameraShot(-0.06066, -0.00304, -0.996903, 0.049959, 140.942, 31.6035, 144.273);
			Game.AddCameraShot(0.92703, 0.049998, 0.371101, -0.020015, 94.1407, 4.46621, 102.049);
			Game.AddCameraShot(0.598125, -0.020174, 0.800693, 0.027007, 29.9508, 13.6397, 67.4642);
			Game.AddCameraShot(-0.335317, 0.084549, -0.909827, -0.22941, 75.8282, 13.6397, -20.4842);
			Game.AddCameraShot(-0.35274, -0.03304, -0.931062, 0.087211, 242.247, -10.4523, 64.5174);
			Game.AddCameraShot(0.906183, 0.072275, 0.415345, -0.033127, 206.152, -1.06322, -22.5494);
		},
	};

	/** Fest: Imperial Base (FES) **/
	public static final fest:ConquestMap = {
		files: darkTimes,
		file: MapFile.Fest,
		layer: Layer.FestConquest,
		loadingScreen: LoadingScreen.Fest,
		ceiling: 40,
		posts: [Post.Cp1, Post.Cp2, Post.Cp3, Post.Cp4, Post.Cp5, Post.Cp6, Post.Cp7, Post.Cp8],
		skies: [
			{file: SkyFile.FestDay, layer: Layer.FestDay, dense: true},
			{file: SkyFile.FestNight, layer: Layer.FestNight},
		],
		planet: Kashyyyk,
		also: {cloneWars: [Mygeeto], civilWar: [Mygeeto]},
		sounds: [
			{file: SoundFile.FestAndBalmorra, bank: BankName.FestAndBalmorra},
		],
		units: 30,
		reinforcements: 180,
		camera: () -> {
			Game.AddCameraShot(0.908467, -0.050641, 0.414235, 0.023091, -70.574, 15.897, 187.022);
		},
	};

	/** Nar Shaddaa: Docks (NSD) **/
	public static final narShaddaa:ConquestMap = {
		files: darkTimes,
		file: MapFile.NarShaddaa,
		layer: Layer.NarShaddaaConquest,
		pits: [{x: [-300, 300], z: [-300, 300], below: -20}], // the bottom between the docks
		loadingScreen: LoadingScreen.NarShaddaa,
		ceiling: 40,
		posts: [Post.Cp1, Post.Cp2, Post.Cp3, Post.Cp4, Post.Cp5, Post.Cp6],
		skies: [
			{file: SkyFile.NarShaddaaRain, layer: Layer.NarShaddaaRain},
			{file: SkyFile.NarShaddaaNight, layer: Layer.NarShaddaaNight},
		],
		planet: Coruscant,
		sounds: [
			{file: SoundFile.NarShaddaa, bank: BankName.NarShaddaa, stream: SoundStream.NarShaddaa},
		],
		camera: () -> {
			Game.AddCameraShot(0.841593, -0.082861, -0.53115, -0.052296, -101.736, 5.14343, 46.6915);
		},
	};

	/** Tibrin: Coral Island (TIB) **/
	public static final tibrin:ConquestMap = {
		files: darkTimes,
		file: MapFile.Tibrin,
		layer: Layer.TibrinConquest,
		loadingScreen: LoadingScreen.Tibrin,
		ceiling: 40,
		posts: [Post.Cp1, Post.Cp2, Post.Cp3, Post.Cp4, Post.Cp5, Post.Cp6, Post.Cp7],
		skies: [
			{file: SkyFile.TibrinRain, layer: Layer.TibrinHurricane, wind: true},
			{file: SkyFile.TibrinDay, layer: Layer.TibrinDay},
		],
		planet: Kashyyyk,
		sounds: [
			{file: SoundFile.Tibrin, bank: BankName.Tibrin, stream: SoundStream.Tibrin},
		],
		load: () -> Sides.tur.load([tur_bldg_tat_barge]),
		birdsAndFish: true,
		cloth: 100,
		camera: () -> {
			Game.AddCameraShot(0.83692, 0.010829, 0.547172, -0.00708, 143.738, 18.7039, 87.0925);
		},
	};

	/** Balmorra: Outpost (ST7) **/
	public static final balmorra:ConquestMap = {
		files: darkTimes,
		file: MapFile.Balmorra,
		layer: Layer.BalmorraConquest,
		loadingScreen: LoadingScreen.Balmorra,
		ceiling: 18,
		posts: [Post.Cp1, Post.Cp2, Post.Cp3, Post.Cp4, Post.Cp5, Post.Cp6],
		planet: Utapau,
		also: {civilWar: [Mygeeto]}, // for the AT-ST
		sounds: [
			{file: SoundFile.Balmorra, bank: BankName.Balmorra},
			{file: SoundFile.FestAndBalmorra, bank: BankName.FestAndBalmorra},
		],
		camera: () -> {
			Game.AddCameraShot(0.958205, -0.15374, 0.238215, 0.038221, 95.6601, 13.8275, 30.0168);
		},
	};

	/** Dantooine: Farmland (DFL) **/
	public static final dantooine:ConquestMap = {
		files: darkTimes,
		file: MapFile.Dantooine,
		layer: Layer.DantooineConquest,
		loadingScreen: LoadingScreen.Dantooine,
		ceiling: 20,
		posts: [Post.Cp1, Post.Cp2, Post.Cp3, Post.Cp4, Post.Cp5, Post.Cp6],
		skies: [
			{file: SkyFile.DantooineDay, layer: Layer.DantooineDay},
			{file: SkyFile.DantooineEvening, layer: Layer.DantooineEvening},
			{file: SkyFile.DantooineNight, layer: Layer.DantooineNight},
		],
		planet: Kashyyyk,
		sounds: [
			{file: SoundFile.Dantooine, bank: BankName.Dantooine, stream: SoundStream.Dantooine},
		],
		camera: () -> {
			Game.AddCameraShot(-0.303711, 0.000553, -0.952762, -0.001734, 142.509, 11.3121, -132.654);
		},
	};

	/** Mon Calamari: Glacier (MCA) **/
	public static final monCalamari:ConquestMap = {
		files: darkTimes,
		file: MapFile.MonCalamari,
		layer: Layer.MonCalamariConquest,
		loadingScreen: LoadingScreen.MonCalamari,
		ceiling: 40,
		posts: [Post.Cp1, Post.Cp2, Post.Cp3, Post.Cp4, Post.Cp5, Post.Cp6],
		skies: [
			{file: SkyFile.MonCalamariHail, layer: Layer.MonCalamariHail},
			{file: SkyFile.MonCalamariWind, layer: Layer.MonCalamariWind},
			{file: SkyFile.MonCalamariDay, layer: Layer.MonCalamariDay},
		],
		planet: Kashyyyk,
		sounds: [
			{file: SoundFile.MonCalamari, bank: BankName.MonCalamari, stream: SoundStream.MonCalamari},
		],
		camera: () -> {
			Game.AddCameraShot(0.518355, -0.018966, -0.854383, -0.031261, -24.526, 37.8269, -128.275);
		},
	};

	/** Corellia: Coronet Rail (CCR) **/
	public static final corellia:ConquestMap = {
		files: darkTimes,
		file: MapFile.Corellia,
		layer: Layer.CorelliaConquest,
		loadingScreen: LoadingScreen.Corellia,
		ceiling: 40,
		posts: [Post.Cp1, Post.Cp2, Post.Cp3, Post.Cp4, Post.Cp5],
		skies: [
			{file: SkyFile.CorelliaNight, layer: Layer.CorelliaNight},
			{file: SkyFile.CorelliaEvening, layer: Layer.CorelliaEvening},
			{file: SkyFile.CorelliaDay, layer: Layer.CorelliaDay},
		],
		planet: PolisMassa,
		sounds: [
			{file: SoundFile.Corellia, bank: BankName.Corellia, stream: SoundStream.Corellia},
		],
		camera: () -> {
			Game.AddCameraShot(0.963061, -0.022388, 0.268278, 0.006237, -53.0549, 2.40498, 90.9485);
		},
		start: () -> FallNet.start(), // (the floor under the transport at the north end is open)
	};
}

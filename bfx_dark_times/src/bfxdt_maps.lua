-- What each Dark Times II map needs, taken from its own conquest mission.
--   dir, mode   the map's folder/.lvl and its conquest layer
--   load        loading screen
--   sky         one is picked at random: { file, layer, dense = "true" }
--   fly         flight ceiling
--   cps         command posts (names as placed in the map)
--   planet      stock planet whose music and unit sounds are used
--   own         the map's own sound file { bank, stream } (either can be nil)
--   a, b        BFX rosters: bfxdt_sides.lua
--   units, tickets   only where the map differs from 20 / 150
--   shots       camera shots for the spawn screen

BFXDT_MAPS = {
	SJC = { -- Sullust: Jedi Conclave
		dir = "SJC", mode = "SJC_conquest", load = "sulload", fly = 40,
		sky = { { "SJC_dsky", "SJC_day" }, { "SJC_nsky", "SJC_night" } },
		cps = { "CP1", "CP2", "CP3", "CP4", "CP5" },
		planet = "tat2", own = { "itt", "ittgcw", "itt1" }, extra = { "ksc", "kscgcw" },
		a = "mustafar", b = "coruscant",
		shots = { { 0.963251, -0.014002, -0.26821, -0.003899, -132.056, 14.7152, 190.897 } },
	},
	TIS = { -- Taris: Into the Sea
		dir = "TIS", mode = "TIS_conquest", load = "loadscreen", fly = 70,
		sky = { { "TIS_rsky", "TIS_rainy" }, { "TIS_esky", "TIS_sunny" }, { "TIS_ssky", "TIS_sunny" } },
		cps = { "cp1", "cp2", "cp3", "cp4", "cp5", "cp6" },
		planet = "dag1", own = { "itt", "ittgcw", "itt1" },
		a = "dagobah", b = "dagobah",
		shots = {
			{ -0.154426, 0.009909, -0.985927, -0.063266, 83.9595, 5.12238, -16.0623 },
			{ 0.24019, 0.030394, -0.962574, 0.121805, 44.1421, 5.12238, 100.515 },
			{ 0.815213, 0.088207, 0.569083, -0.061575, -9.64634, 5.12238, 151.889 },
			{ -0.370867, -0.032819, -0.924493, 0.081811, -19.9087, 3.10979, 162.734 },
			{ 0.635946, -0.036858, -0.769562, -0.044602, 35.1663, 15.5979, 247.284 },
		},
	},
	KSC = { -- Korriban: Catacombs
		dir = "KSC", mode = "KSC_conquest", load = "kscload", fly = 300,
		cps = { "cp1", "cp2", "cp3", "cp4", "cp5", "cp6", "cp7", "cp8" },
		planet = "tat2", own = { "ksc", "kscgcw" },
		a = "coruscant", b = "geonosis",
		shots = {
			{ 0.902795, -0.102654, 0.414966, 0.047185, 30.1937, 85.0569, 566.618 },
			{ -0.052631, 0.002001, -0.997891, -0.037942, -139.179, 79.9681, 488.733 },
			{ -0.290291, -0.002097, -0.956911, 0.006912, -55.0794, 79.9681, 207.124 },
		},
	},
	KTV = { -- Kashyyyk: Treetops
		dir = "KTV", mode = "KTV_conquest", load = "kasload", fly = 40,
		sky = { { "KTV_rsky", "KTV_rain" }, { "KTV_dsky", "KTV_normal" }, { "KTV_nsky", "KTV_normal" } },
		cps = { "cp1", "cp2", "cp3", "cp4", "cp5", "cp6" },
		planet = "tat2", own = { "ktv", "ktvgcw", "ktv1" }, turret = 1,
		a = "kashyyyk", b = "kashyyyk",
		shots = {
			{ 0.506099, -0.01215, -0.862141, -0.020697, -150.04, 1.84293, 229.122 },
			{ 0.629276, -0.065973, 0.770156, 0.080743, -58.3852, 16.52, 33.2316 },
			{ 0.157208, -0.025626, -0.974373, -0.158831, -170.738, 16.52, 112.506 },
		},
	},
	RXC = { -- Raxus Prime: Canyon
		dir = "RPC", mode = "RPC_conquest", load = "rxcload", fly = 50,
		sky = { { "RPC_nsky", "RPC_rain" }, { "RPC_dsky", "RPC_normal" } },
		cps = { "cp1", "cp2", "cp3", "cp4", "cp5", "cp6" },
		planet = "tat2", own = { "rpc", "rpcgcw", "rpc1" },
		a = "tatooine", b = "kamino",
		shots = {
			{ -0.149538, -0.013887, -0.984422, 0.091421, 57.4232, 1.79454, -93.2504 },
			{ -0.183314, -0.020375, -0.976828, 0.108572, 78.7654, 2.09359, 74.5182 },
			{ 0.233847, 0.027796, -0.965082, 0.114715, 130.661, 62.791, 438.689 },
			{ -0.043304, 0.008422, -0.980652, -0.190725, 65.3232, 142.875, -311.436 },
			{ 0.982308, -0.186682, -0.014579, -0.002771, 55.586, 142.875, 320.128 },
			{ 0.111818, 0.014156, -0.98576, 0.124795, 100.275, 1.46336, -127.54 },
		},
	},
	IMD = { -- Imdaar: Shore
		dir = "SWN", mode = "SWN_conquest", load = "imdload", fly = 40,
		sky = { { "SWN_nsky", "SWN_night" }, { "SWN_dsky", "SWN_day" }, { "SWN_msky", "SWN_midnight" } },
		cps = { "cp1", "cp2", "cp3", "cp4", "cp5", "cp6" },
		planet = "kas2", also = "myg1",
		a = "felucia", b = "yavin",
		shots = {
			{ -0.06066, -0.00304, -0.996903, 0.049959, 140.942, 31.6035, 144.273 },
			{ 0.92703, 0.049998, 0.371101, -0.020015, 94.1407, 4.46621, 102.049 },
			{ 0.598125, -0.020174, 0.800693, 0.027007, 29.9508, 13.6397, 67.4642 },
			{ -0.335317, 0.084549, -0.909827, -0.22941, 75.8282, 13.6397, -20.4842 },
			{ -0.35274, -0.03304, -0.931062, 0.087211, 242.247, -10.4523, 64.5174 },
			{ 0.906183, 0.072275, 0.415345, -0.033127, 206.152, -1.06322, -22.5494 },
		},
	},
	FES = { -- Fest: Imperial Base
		dir = "RYK", mode = "RYK_conquest", load = "fesload", fly = 40,
		sky = { { "RYK_dsky", "RYK_day", dense = "true" }, { "RYK_nsky", "RYK_night" } },
		cps = { "cp1", "cp2", "cp3", "cp4", "cp5", "cp6", "cp7", "cp8" },
		planet = "kas2", also = "myg1", extra = { "tes", "tescw" },
		a = "hoth", b = "hoth", units = 30, tickets = 180,
		-- The map's vehicle spots only name Dark Times vehicles
		vehicles = {
			a = {
				load = { { "SIDE\\BFX\\rep.lvl", "rep_hover_fightertank" }, { "SIDE\\BFX\\cis.lvl", "cis_tread_snailtank" } },
				spawns = {
					{ "com_item_vehicle_spawn7", "ClassRepATK", "rep_hover_fightertank" },
					{ "com_item_vehicle_spawn7", "ClassCisDEF", "cis_tread_snailtank" },
					{ "com_item_vehicle_spawn10", "ClassRepATK", "rep_hover_fightertank" },
					{ "com_item_vehicle_spawn12", "ClassRepATK", "rep_hover_fightertank" },
					{ "com_item_vehicle_spawn11", "ClassCisDEF", "cis_tread_snailtank" },
				},
			},
			b = { load = { { "bdt:SIDE\\tfuvehicles.lvl", "imp_walk_atpt", "all_hover_t1b" } } },
		},
		walkers = { [1] = 5, [3] = 1 },
		shots = { { 0.908467, -0.050641, 0.414235, 0.023091, -70.574, 15.897, 187.022 } },
	},
	NSD = { -- Nar Shaddaa: Docks
		dir = "NSD", mode = "NSD_conquest", load = "nsdload", fly = 40,
		sky = { { "NSD_rsky", "NSD_rain" }, { "NSD_nsky", "NSD_night" } },
		cps = { "cp1", "cp2", "cp3", "cp4", "cp5", "cp6" },
		planet = "cor1", own = { "nsd", "nsdgcw", "nsd1" },
		a = "mospalace", b = "tatooine",
		shots = { { 0.841593, -0.082861, -0.53115, -0.052296, -101.736, 5.14343, 46.6915 } },
	},
	TIB = { -- Tibrin: Coral Island
		dir = "TIB", mode = "TIB_conquest", load = "tibload", fly = 40,
		sky = { { "TIB_rsky", "TIB_hurricane", wind = 1 }, { "TIB_dsky", "TIB_day" } },
		cps = { "cp1", "cp2", "cp3", "cp4", "cp5", "cp6", "cp7" },
		planet = "kas2", own = { "TIB", "TIBgcw", "TIB1" }, turret = 1, birds = 1, cloth = 100,
		a = "utapau", b = "endor",
		shots = { { 0.83692, 0.010829, 0.547172, -0.00708, 143.738, 18.7039, 87.0925 } },
	},
	ST7 = { -- Balmorra: Outpost
		dir = "ST7", mode = "ST7_conquest", load = "balload", fly = 18,
		cps = { "cp1", "cp2", "cp3", "cp4", "cp5", "cp6" },
		planet = "uta1", own = { "st7", "st7gcw" }, extra = { "tes", "tescw" },
		a = "polis", b = "tantive",
		vehicles = { b = { load = { { "bdt:SIDE\\haul.lvl", "imp_tread_tiehauler" }, { "bdt:SIDE\\ift.lvl", "imp_walk_atst" } } } },
		walkers = { [1] = 2 },
		shots = { { 0.958205, -0.15374, 0.238215, 0.038221, 95.6601, 13.8275, 30.0168 } },
	},
	DFL = { -- Dantooine: Farmland
		dir = "DFL", mode = "DFL_conquest", load = "dflload", fly = 20,
		sky = { { "DFL_dsky", "DFL_day" }, { "DFL_esky", "DFL_evening" }, { "DFL_nsky", "DFL_night" } },
		cps = { "cp1", "cp2", "cp3", "cp4", "cp5", "cp6" },
		planet = "kas2", own = { "dfl", "dflgcw", "dfl1" },
		a = "episode2", b = "geonosis",
		shots = { { -0.303711, 0.000553, -0.952762, -0.001734, 142.509, 11.3121, -132.654 } },
	},
	MCA = { -- Mon Calamari: Glacier
		dir = "MCA", mode = "MCA_conquest", load = "mcaload", fly = 40,
		sky = { { "MCA_hsky", "MCA_hail" }, { "MCA_wsky", "MCA_wind" }, { "MCA_dsky", "MCA_day" } },
		cps = { "cp1", "cp2", "cp3", "cp4", "cp5", "cp6" },
		planet = "kas2", own = { "mca", "mcagcw", "mca1" },
		a = "polis", b = "hoth",
		shots = { { 0.518355, -0.018966, -0.854383, -0.031261, -24.526, 37.8269, -128.275 } },
	},
	CCR = { -- Corellia: Coronet Rail
		dir = "CCR", mode = "CCR_conquest", load = "ccrload", fly = 40,
		sky = { { "CCR_nsky", "CCR_night" }, { "CCR_esky", "CCR_evening" }, { "CCR_dsky", "CCR_day" } },
		cps = { "cp1", "cp2", "cp3", "cp4", "cp5" },
		planet = "pol1", own = { "ccr", "ccrgcw", "ccr1" },
		a = "coruscant", b = "coruscant",
		shots = { { 0.963061, -0.022388, 0.268278, 0.006237, -53.0549, 2.40498, 90.9485 } },
	},
}

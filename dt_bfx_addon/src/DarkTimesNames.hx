import bf2lib.Types;

/** Dark Times' own maps, by their id in the map list. **/
enum abstract MapId(String) to String {
	var Balmorra = "ST7";
	var Corellia = "CCR";
	var Dantooine = "DFL";
	var Fest = "FES";
	var Imdaar = "IMD";
	var Kashyyyk = "KTV";
	var Korriban = "KSC";
	var MonCalamari = "MCA";
	var NarShaddaa = "NSD";
	var RaxusPrime = "RXC";
	var Sullust = "SJC";
	var Taris = "TIS";
	var Tibrin = "TIB";

	var SpaceAnoat = "spaA";
	var SpaceCorellia = "spaC";
	var SpaceDantooine = "spaD";
	var SpaceMonCalamari = "spaM";
	var SpaceNarShaddaa = "spaN";
	var SpaceRaxusPrime = "spaR";
}

/** Where vehicles appear on Fest, by which team the map has a vehicle for there. **/
enum abstract FestSpot(String) to String {
	var BothTeams = "com_item_vehicle_spawn7";
	var Attackers1 = "com_item_vehicle_spawn10";
	var Attackers2 = "com_item_vehicle_spawn12";
	var Defenders = "com_item_vehicle_spawn11";
}

/** Dark Times' side files with vehicles. **/
enum abstract VehicleFile(String) to String {
	/** AT-PT and T1-B **/
	var Fest = "SIDE/tfuvehicles.lvl";

	var TieHauler = "SIDE/haul.lvl";
	var AtSt = "SIDE/ift.lvl";
}

/** The vehicles in those files. **/
enum abstract Vehicle(String) {
	var AtPt = "imp_walk_atpt";
	var AtSt = "imp_walk_atst";
	var T1bTank = "all_hover_t1b";
	var TieHauler = "imp_tread_tiehauler";

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}

/** Addon folders. **/
enum abstract AddonId(String) to String {
	var DarkTimes = "BDT";
	var BfxForDarkTimes = "BDX";
}

/** The land maps' own files. **/
enum abstract MapFile(String) to String {
	var Balmorra = "ST7/ST7.lvl";
	var Corellia = "CCR/CCR.lvl";
	var Dantooine = "DFL/DFL.lvl";
	var Fest = "RYK/RYK.lvl";
	var Imdaar = "SWN/SWN.lvl";
	var Kashyyyk = "KTV/KTV.lvl";
	var Korriban = "KSC/KSC.lvl";
	var MonCalamari = "MCA/MCA.lvl";
	var NarShaddaa = "NSD/NSD.lvl";
	var RaxusPrime = "RPC/RPC.lvl";
	var Sullust = "SJC/SJC.lvl";
	var Taris = "TIS/TIS.lvl";
	var Tibrin = "TIB/TIB.lvl";
}

/** Their loading screens. **/
enum abstract LoadingScreen(String) to String {
	var Balmorra = "Load/balload.lvl";
	var Corellia = "Load/ccrload.lvl";
	var Dantooine = "Load/dflload.lvl";
	var Fest = "Load/fesload.lvl";
	var Imdaar = "Load/imdload.lvl";
	var Kashyyyk = "Load/kasload.lvl";
	var Korriban = "Load/kscload.lvl";
	var MonCalamari = "Load/mcaload.lvl";
	var NarShaddaa = "Load/nsdload.lvl";
	var RaxusPrime = "Load/rxcload.lvl";
	var Sullust = "Load/sulload.lvl";
	var Taris = "Load/loadscreen.lvl";
	var Tibrin = "Load/tibload.lvl";
}

/** The parts of a map that a mission turns on: the Conquest objects and the weather. **/
enum abstract Layer(String) to String {
	var BalmorraConquest = "ST7_conquest";
	var CorelliaConquest = "CCR_conquest";
	var CorelliaDay = "CCR_day";
	var CorelliaEvening = "CCR_evening";
	var CorelliaNight = "CCR_night";
	var DantooineConquest = "DFL_conquest";
	var DantooineDay = "DFL_day";
	var DantooineEvening = "DFL_evening";
	var DantooineNight = "DFL_night";
	var FestConquest = "RYK_conquest";
	var FestDay = "RYK_day";
	var FestNight = "RYK_night";
	var ImdaarConquest = "SWN_conquest";
	var ImdaarDay = "SWN_day";
	var ImdaarMidnight = "SWN_midnight";
	var ImdaarNight = "SWN_night";
	var KashyyykConquest = "KTV_conquest";
	var KashyyykNormal = "KTV_normal";
	var KashyyykRain = "KTV_rain";
	var KorribanConquest = "KSC_conquest";
	var MonCalamariConquest = "MCA_conquest";
	var MonCalamariDay = "MCA_day";
	var MonCalamariHail = "MCA_hail";
	var MonCalamariWind = "MCA_wind";
	var NarShaddaaConquest = "NSD_conquest";
	var NarShaddaaNight = "NSD_night";
	var NarShaddaaRain = "NSD_rain";
	var RaxusPrimeConquest = "RPC_conquest";
	var RaxusPrimeNormal = "RPC_normal";
	var RaxusPrimeRain = "RPC_rain";
	var SullustConquest = "SJC_conquest";
	var SullustDay = "SJC_day";
	var SullustNight = "SJC_night";
	var TarisConquest = "TIS_conquest";
	var TarisRainy = "TIS_rainy";
	var TarisSunny = "TIS_sunny";
	var TibrinConquest = "TIB_conquest";
	var TibrinDay = "TIB_day";
	var TibrinHurricane = "TIB_hurricane";
}

/** The skies a map picks from. **/
enum abstract SkyFile(String) to String {
	var CorelliaDay = "CCR/CCR_dsky.lvl";
	var CorelliaEvening = "CCR/CCR_esky.lvl";
	var CorelliaNight = "CCR/CCR_nsky.lvl";
	var DantooineDay = "DFL/DFL_dsky.lvl";
	var DantooineEvening = "DFL/DFL_esky.lvl";
	var DantooineNight = "DFL/DFL_nsky.lvl";
	var FestDay = "RYK/RYK_dsky.lvl";
	var FestNight = "RYK/RYK_nsky.lvl";
	var ImdaarDay = "SWN/SWN_dsky.lvl";
	var ImdaarMidnight = "SWN/SWN_msky.lvl";
	var ImdaarNight = "SWN/SWN_nsky.lvl";
	var KashyyykDay = "KTV/KTV_dsky.lvl";
	var KashyyykNight = "KTV/KTV_nsky.lvl";
	var KashyyykRain = "KTV/KTV_rsky.lvl";
	var MonCalamariDay = "MCA/MCA_dsky.lvl";
	var MonCalamariHail = "MCA/MCA_hsky.lvl";
	var MonCalamariWind = "MCA/MCA_wsky.lvl";
	var NarShaddaaNight = "NSD/NSD_nsky.lvl";
	var NarShaddaaRain = "NSD/NSD_rsky.lvl";
	var RaxusPrimeDay = "RPC/RPC_dsky.lvl";
	var RaxusPrimeNight = "RPC/RPC_nsky.lvl";
	var SullustDay = "SJC/SJC_dsky.lvl";
	var SullustNight = "SJC/SJC_nsky.lvl";
	var TarisEvening = "TIS/TIS_esky.lvl";
	var TarisRain = "TIS/TIS_rsky.lvl";
	var TarisSunny = "TIS/TIS_ssky.lvl";
	var TibrinDay = "TIB/TIB_dsky.lvl";
	var TibrinRain = "TIB/TIB_rsky.lvl";
}

/** Sound files. Some are shared by two maps. **/
enum abstract SoundFile(String) to String {
	var Balmorra = "sound/st7.lvl";
	var Corellia = "sound/ccr.lvl";
	var Dantooine = "sound/dfl.lvl";
	var FestAndBalmorra = "sound/tes.lvl";
	var Kashyyyk = "sound/ktv.lvl";
	var Korriban = "sound/ksc.lvl";
	var MonCalamari = "sound/mca.lvl";
	var NarShaddaa = "sound/nsd.lvl";
	var RaxusPrime = "sound/rpc.lvl";
	var SullustAndTaris = "sound/itt.lvl";
	var Tibrin = "sound/TIB.lvl";
}

/** The sound bank in each of those files. **/
enum abstract BankName(String) to String {
	var Balmorra = "st7gcw";
	var Corellia = "ccrgcw";
	var Dantooine = "dflgcw";
	var FestAndBalmorra = "tescw";
	var Kashyyyk = "ktvgcw";
	var Korriban = "kscgcw";
	var MonCalamari = "mcagcw";
	var NarShaddaa = "nsdgcw";
	var RaxusPrime = "rpcgcw";
	var SullustAndTaris = "ittgcw";
	var Tibrin = "TIBgcw";
}

/** The ambient stream in each of those files. **/
enum abstract SoundStream(String) to String {
	var Corellia = "ccr1";
	var Dantooine = "dfl1";
	var Kashyyyk = "ktv1";
	var MonCalamari = "mca1";
	var NarShaddaa = "nsd1";
	var RaxusPrime = "rpc1";
	var SullustAndTaris = "itt1";
	var Tibrin = "TIB1";
}

/** Command posts. **/
enum abstract Post(String) to String {
	var Cp1 = "cp1";
	var Cp2 = "cp2";
	var Cp3 = "cp3";
	var Cp4 = "cp4";
	var Cp5 = "cp5";
	var Cp6 = "cp6";
	var Cp7 = "cp7";
	var Cp8 = "cp8";
}

/** Sullust spells its command posts in capitals. **/
enum abstract SullustPost(String) to String {
	var Cp1 = "CP1";
	var Cp2 = "CP2";
	var Cp3 = "CP3";
	var Cp4 = "CP4";
	var Cp5 = "CP5";
}

/** Sullust's kolto tanks, and the region in front of each one (from 1). **/
enum abstract KoltoTank(String) to String {
	var Tank1 = "koltotank";
	var Tank2 = "koltotank1";
	var Tank3 = "koltotank2";
	var Tank4 = "koltotank3";
	var Tank5 = "koltotank4";

	public static inline function region(number:Int):String return "anim" + number;
}

enum abstract TarisBarrier(String) to String {
	var Doors = "doorbarrier";
}

/** Korriban's teleporters (from 1): the region you walk into and the path you come out at. **/
class Teleporter {
	public static inline function region(number:Int):String return 'tele$number';

	public static inline function exit(number:Int):String return 'tele${number}path';
}

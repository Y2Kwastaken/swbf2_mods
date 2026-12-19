import bf2lib.Types;

/** Our maps in the map list: the id of the original pack with a C in front, so both can be
	installed and nobody joins the wrong one. **/
enum abstract MapId(String) to String {
	var Alderaan = "CAB1";
	var NabooPlains = "CAT4";
	var KashyyykDocks = "CAT5";
	var KashyyykIslands = "CAT6";
	var NabooTheed = "CAT7";
	var BespinPlatforms = "CBS1";
	var BespinCloudCity = "CBS2";
	var ConcordDawn = "CCDN";
	var EndarSpire = "CESK";
	var GeonosisSpire = "CGO1";
	var HaruunKal = "CHAR";
	var OrdIbanna = "CIBN";
	var KaminoTipocaCity = "CKM1";
	var Methlyn = "CMTH";
	var NabooPrototype = "CNPT";
	var Rattatak = "CRAT";
	var RaxusPrime = "CRAX";
	var RhenVarHarbor = "CRH1";
	var RhenVarCitadel = "CRNV";
	var TatooineDuneSea = "CTA1";
	var YavinArena = "CYV2";
}

/** Vehicles of the game that work on land. BFX has its own versions of most. **/
enum abstract Ride(String) to String {
	var all_fly_awing;
	var all_fly_snowspeeder;
	var all_fly_xwing_sc;
	var all_fly_ywing_sc;
	var all_hover_combatspeeder;
	var cis_fly_droidfighter_sc;
	var cis_fly_greviousfighter;
	var cis_fly_tridroidfighter;
	var cis_hover_aat;
	var cis_hover_stap;
	var cis_tread_hailfire;
	var cis_walk_spider;
	var gun_walk_kaadu;
	var imp_fly_tiebomber_sc;
	var imp_fly_tiefighter_sc;
	var imp_fly_tieinterceptor;
	var imp_hover_fightertank;
	var imp_hover_speederbike;
	var imp_walk_atat;
	var imp_walk_atst;
	var rep_fly_anakinstarfighter_sc;
	var rep_fly_arc170fighter_sc;
	var rep_fly_gunship;
	var rep_fly_vwing;
	var rep_hover_barcspeeder;
	var rep_hover_fightertank;
	var rep_walk_atte;
	var rep_walk_oneman_atst;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}

/** Units that come as part of another entry of their side file. **/
enum abstract Native(String) to String {
	var wok_inf_warrior;
	var wok_inf_rocketeer;
	var wok_inf_mechanic;
	var geo_inf_geonosian;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}

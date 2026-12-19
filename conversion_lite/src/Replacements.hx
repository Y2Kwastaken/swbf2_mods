import ConversionNames;
import bf2lib.Addon;
import bf2lib.Types;

/** The pack's maps name many vehicles of its own. Here is what stands there instead: something like it
	that the game and BFX already have. Includes a few names the pack itself misspelled. **/
class Replacements {
	static final REPUBLIC:Map<Ride, Array<String>> = [
		rep_fly_anakinstarfighter_sc => [
			"rep_fly_anakinstarfighter", "rep_fly_anakinstarstarfighter", "rep_fly_jedifighter", "rep_fly_macestarfighter",
			"rep_fly_obiwanstarfighter", "rep_fly_plokoonstarfighter", "rep_fly_saeseetinstarfighter",
		],
		rep_fly_arc170fighter_sc => ["rep_fly_arc170fighter"],
		rep_fly_vwing => ["rep_fly_v19", "bes_fly_cloudcar_cw"],
		rep_fly_gunship => ["rep_fly_arc_gunship"],
		rep_walk_oneman_atst => ["rep_walk_atxt"],
		rep_walk_atte => ["rep_hover_atte"],
		rep_hover_fightertank => ["rep_hover_fightertank_bf1"],
		rep_hover_barcspeeder => [
			"rep_hover_speederbike", "rep_hover_swampspeeder", "com_hover_gianspeeder", "com_hover_light_attack_speeder",
			"tat_hover_landspeeder", "tat_hover_skiff",
		],
	];

	static final CIS_:Map<Ride, Array<String>> = [
		cis_fly_droidfighter_sc => ["cis_fly_droidfighter", "cis_fly_geofighter", "bes_fly_cloudcar_cw"],
		cis_fly_tridroidfighter => ["cis_fly_droidgunship", "cis_fly_maf"], // (the game's own gunship is for space only)
		cis_fly_greviousfighter => ["cis_fly_scarab"],
		cis_hover_aat => ["cis_hover_aatx", "cis_hover_gat", "cis_hover_mtt"],
		cis_hover_stap => ["com_hover_gianspeeder", "com_hover_light_attack_speeder", "tat_hover_landspeeder", "tat_hover_skiff"],
	];

	/** For both sides of the Civil War: on some maps, one finds the other's. **/
	static final CIVIL_WAR:Map<Ride, Array<String>> = [
		all_fly_xwing_sc => ["all_fly_xwing", "all_fly_virago"],
		all_fly_ywing_sc => ["all_fly_ywing", "all_fly_bwing", "all_fly_kwing"],
		all_hover_combatspeeder => ["all_hover_combatspeeder_bf1", "all_hover_hovernaut", "all_walk_atpt", "all_walk_atlt"],
		imp_fly_tiefighter_sc => ["imp_fly_tiefighter", "com_fly_r41"],
		imp_fly_tiebomber_sc => ["imp_fly_tiebomber", "imp_fly_tiebombter_te", "imp_fly_trooptrans"], // (that one is for space only)
		imp_fly_tieinterceptor => ["imp_fly_tie_x1", "imp_fly_tiephantom"],
		imp_walk_atat => ["imp_hover_atat"],
	];

	/** Vehicles that either side of the Civil War has, each getting one of its own. **/
	static final SHARED_SPEEDERS = [
		"rep_hover_swampspeeder", "com_hover_light_attack_speeder", "tat_hover_landspeeder", "tat_hover_skiff",
	];

	public static function apply(addon:Addon):Void {
		function all(side:Faction, table:Map<Ride, Array<String>>)
			for (ride => names in table) for (name in names) addon.replaceVehicle(side, name, ride);
		all(Republic, REPUBLIC);
		all(CIS, CIS_);
		all(Alliance, CIVIL_WAR);
		all(Empire, CIVIL_WAR);
		for (name in SHARED_SPEEDERS) {
			addon.replaceVehicle(Alliance, name, Ride.all_hover_combatspeeder);
			addon.replaceVehicle(Empire, name, Ride.imp_hover_speederbike);
		}
		addon.replaceVehicle(Alliance, "bes_fly_cloudcar", Ride.all_fly_awing);
		addon.replaceVehicle(Empire, "bes_fly_cloudcar", Ride.imp_fly_tiefighter_sc);
	}
}

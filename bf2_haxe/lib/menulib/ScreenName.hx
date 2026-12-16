package menulib;

/** The game's own screens, for `Screen.open`. Any other name works too. **/
enum abstract ScreenName(String) from String to String {
	var Campaign = "ifs_sp_campaign";
	var GalacticConquest = "ifs_sp_gc_main";
	var InstantAction = "ifs_missionselect";
	var Career = "ifs_careerstats";
	var JoinGame = "ifs_mp_sessionlist";
	var CreateGame = "ifs_missionselect_pcMulti";
	var Leaderboard = "ifs_mp_leaderboard";
	var Friends = "ifs_mpgs_friends";

	/** The online account. **/
	var Login = "ifs_mpgs_login";
}

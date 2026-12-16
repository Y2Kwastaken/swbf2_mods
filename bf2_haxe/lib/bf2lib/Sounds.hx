package bf2lib;

import bf2lib.Types;

/** The sound setup every stock mission repeats. **/
class Sounds {
	static inline final GLOBAL = "sound\\global.lvl";

	/** Opens both sides' unit voices and the era's music. **/
	public static function openVoices(first:Faction, second:Faction):Void {
		final slow = Game.OpenAudioStream(GLOBAL, first + "_unit_vo_slow");
		Game.AudioStreamAppendSegments(GLOBAL, second + "_unit_vo_slow", slow);
		Game.AudioStreamAppendSegments(GLOBAL, "global_vo_slow", slow);
		final quick = Game.OpenAudioStream(GLOBAL, first + "_unit_vo_quick");
		Game.AudioStreamAppendSegments(GLOBAL, second + "_unit_vo_quick", quick);
		Game.OpenAudioStream(GLOBAL, (first == Republic || first == CIS) ? "cw_music" : "gcw_music");
	}

	/** Announcer lines and music of one team. `planet` is the stock music set:
		cor, dag, dea, end, fel, geo, hot, kam, kas, mus, myg, nab, pol, tan, tat, uta, yav. **/
	public static function team(side:Faction, team:Team, enemy:Team, planet:String):Void {
		Game.SetBleedingVoiceOver(team, team, side + "_off_com_report_us_overwhelmed", 1);
		Game.SetBleedingVoiceOver(team, enemy, side + "_off_com_report_enemy_losing", 1);
		Game.SetLowReinforcementsVoiceOver(team, team, side + "_off_defeat_im", 0.1, 1);
		Game.SetLowReinforcementsVoiceOver(team, enemy, side + "_off_victory_im", 0.1, 1);
		Game.SetOutOfBoundsVoiceOver(team, side + "leaving");
		final music = side + "_" + planet + "_amb_";
		Game.SetAmbientMusic(team, 1.0, music + "start", 0, 1);
		Game.SetAmbientMusic(team, 0.8, music + "middle", 1, 1);
		Game.SetAmbientMusic(team, 0.2, music + "end", 2, 1);
		Game.SetVictoryMusic(team, music + "victory");
		Game.SetDefeatMusic(team, music + "defeat");
	}

	/** Menu sounds of the spawn screen and the scope. **/
	public static function interfaceSounds():Void {
		Game.SetSoundEffect("ScopeDisplayZoomIn", "binocularzoomin");
		Game.SetSoundEffect("ScopeDisplayZoomOut", "binocularzoomout");
		Game.SetSoundEffect("SpawnDisplayUnitChange", "shell_select_unit");
		Game.SetSoundEffect("SpawnDisplayUnitAccept", "shell_menu_enter");
		Game.SetSoundEffect("SpawnDisplaySpawnPointChange", "shell_select_change");
		Game.SetSoundEffect("SpawnDisplaySpawnPointAccept", "shell_menu_enter");
		Game.SetSoundEffect("SpawnDisplayBack", "shell_menu_exit");
	}
}

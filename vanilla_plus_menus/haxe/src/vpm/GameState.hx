package vpm;

import menulib.LuaValue;
import menulib.Screen;

/** What we use of the game itself. **/
@:native("_G")
extern class GameState {
	static function ScriptCB_GetInTrainingMission():LuaValue;
	static function ScriptCB_IsCampaignStateSaved():LuaValue;

	/** What a click on the Multiplayer tab does: to the login, or to Join when logged in. **/
	static function fnPCMainTabs_Multi(screen:Screen, target:Null<String>):Void;
}

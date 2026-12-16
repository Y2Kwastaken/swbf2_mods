import menulib.LuaValue;
import menulib.Screen;

/** What we use of the game's network and profile functions, and of its own screens. **/
@:native("_G")
extern class GameState {
	static function ScriptCB_GetGameRules():Null<GameRules>;
	static function ScriptCB_SetGameRules(rules:GameRules):Void;

	/** Whether the match just played was our own server. **/
	static function ScriptCB_GetWasHost():LuaValue;

	static function ScriptCB_GetAmHost():LuaValue;
	static function ScriptCB_IsLoggedIn():LuaValue;
	static function ScriptCB_CancelLogin():Void;

	/** "lan" or "wan" **/
	static function ScriptCB_SetConnectType(type:String):Void;

	static function ScriptCB_CloseNetShell(on:LuaValue):Void;
	static function ScriptCB_SetInNetGame(on:LuaValue):Void;
	static function ScriptCB_SetSplitscreen(on:LuaValue):Void;

	static function ScriptCB_GetInTrainingMission():LuaValue;
	static function ScriptCB_IsCampaignStateSaved():LuaValue;

	static function ScriptCB_IsCurProfileDirty():LuaValue;
	static function ScriptCB_GetPrimaryController():Int;
	static function ScriptCB_GetProfileName(number:Int):Dynamic;

	// the game's screens; null until they are made

	static final ifs_main:Null<MainScreen>;
	static final ifs_sp:Null<SingleplayerScreen>;
	static final ifs_sp_campaign:Null<Screen>;
	static final ifs_mpgs_login:Null<LoginScreen>;
	static final ifs_saveop:Null<SaveScreen>;
}

enum abstract GameRules(String) {
	var InstantAction = "instantaction";
	var GalacticConquest = "metagame";
	var Campaign = "campaign";
	var Multiplayer = "mp";
}

extern class MainScreen extends Screen {
	@:native("option_mp") var isMultiplayer:LuaValue;
}

extern class SingleplayerScreen extends Screen {
	@:native("bForSplitScreen") var isSplitScreen:LuaValue;
}

extern class LoginScreen extends Screen {
	/** Logs in as soon as the screen opens. **/
	@:native("enable_autologin") var logsInAlone:LuaValue;
}

extern class SaveScreen extends Screen {
	/** What to do, such as "SaveProfile". **/
	@:native("doOp") var task:String;

	@:native("OnSuccess") var onSaved:() -> Void;
	@:native("OnCancel") var onCanceled:() -> Void;
	@:native("saveName") var name:Dynamic;
	@:native("saveProfileNum") var number:Int;
}

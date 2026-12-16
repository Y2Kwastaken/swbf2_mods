package bf2lib;

import bf2lib.Types;

typedef ObjectiveOptions = {
	var teamATT:Team;
	var teamDEF:Team;
	var ?text:String;
	var ?textATT:String;
	var ?textDEF:String;
	var ?popupText:String;
	/** true for Instant Action and online, false for campaign rules. **/
	var ?multiplayerRules:Bool;
	/** Seconds; leave out for no limit. **/
	var ?timeLimit:Float;
	var ?timeLimitWinningTeam:Team;
	var ?AIGoalWeight:Float;
}

typedef OneFlagOptions = ObjectiveOptions & {
	var flag:String;
	var captureRegionATT:String;
	var captureRegionDEF:String;
	var ?homeRegion:String;
	var ?captureLimit:Int;
	var ?capRegionDummyObjectATT:String;
	var ?capRegionDummyObjectDEF:String;
	var ?flagIcon:String;
	var ?flagIconScale:Float;
}

typedef CTFOptions = ObjectiveOptions & {
	var ?captureLimit:Int;
}

typedef TDMOptions = ObjectiveOptions & {
	var ?pointsPerKillATT:Int;
	var ?pointsPerKillDEF:Int;
	/** Hero assault (the "eli" modes). **/
	var ?isCelebrityDeathmatch:Bool;
	var ?isUberMode:Bool;
	var ?uberScoreLimit:Int;
}

typedef FlagOptions = {
	var name:String;
	var captureRegion:String;
	var ?homeRegion:String;
	var ?capRegionMarker:String;
	var ?capRegionMarkerScale:Float;
	var ?capRegionDummyObjectATT:String;
	var ?capRegionDummyObjectDEF:String;
	var ?mapIcon:String;
	var ?mapIconScale:Float;
}

/** The stock objective scripts (Objective*.lua). **/
extern class Objective {
	function Start():Void;
	function Complete(winner:Team):Void;
	function AddHint(textKey:String):Void;
	/** Assign a function to run extra code; the objective itself comes first. **/
	var OnStart:(self:Objective) -> Void;
	var OnComplete:(self:Objective, winner:Team) -> Void;
}

extern class ConquestObjective extends Objective {
	function AddCommandPost(post:CommandPost):Void;
	function AddBleedThreshold(team:Team, threshold:Float, rate:Float):Void;
	function GetOpposingTeam(team:Team):Team;
}

extern class CTFObjective extends Objective {
	function AddFlag(flag:FlagOptions):Void;
	var OnCapture:(self:CTFObjective, flag:GameObject) -> Void;
	var OnPickup:(self:CTFObjective, flag:GameObject) -> Void;
	var OnDrop:(self:CTFObjective, flag:GameObject) -> Void;
	var OnReturn:(self:CTFObjective, flag:GameObject) -> Void;
	var OnReset:(self:CTFObjective, flag:GameObject) -> Void;
}

extern class OneFlagObjective extends Objective {
	var OnCapture:(self:OneFlagObjective, flag:GameObject, carrier:Character) -> Void;
	var OnTaken:(self:OneFlagObjective, flag:GameObject, carrier:Character) -> Void;
}

extern class CommandPost {}

class Objectives {
	public static inline function commandPost(name:String):CommandPost
		return untyped __lua__("CommandPost:New({ name = {0} })", name);

	/** Conquest over these command posts (names as placed in the map). Call Start(). **/
	public static function conquest(options:ObjectiveOptions, posts:Array<String>):ConquestObjective {
		final o:ConquestObjective = untyped __lua__("ObjectiveConquest:New({0})", LuaTools.plain(options));
		for (post in posts) o.AddCommandPost(commandPost(post));
		return o;
	}

	public static function ctf(options:CTFOptions, flags:Array<FlagOptions>):CTFObjective {
		final o:CTFObjective = untyped __lua__("ObjectiveCTF:New({0})", LuaTools.plain(options));
		for (flag in flags) o.AddFlag(LuaTools.plain(flag));
		return o;
	}

	public static function oneFlag(options:OneFlagOptions):OneFlagObjective
		return untyped __lua__("ObjectiveOneFlagCTF:New({0})", LuaTools.plain(options));

	public static function deathmatch(options:TDMOptions):Objective
		return untyped __lua__("ObjectiveTDM:New({0})", LuaTools.plain(options));
}

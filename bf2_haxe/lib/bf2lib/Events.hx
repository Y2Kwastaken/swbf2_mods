package bf2lib;

import bf2lib.Types;

/**
	The game's events. Every one exists plain and with filters, e.g.
	`OnObjectKill(f)`, `OnObjectKillName(f, "console")`, `OnObjectKillTeam(f, One)`.
	From the Mod Tools' scripting guide and the stock scripts.
**/
@:native("_G")
extern class Events {
	// Players and bots
	static function OnCharacterSpawn(callback:(character:Character)->Void):CharacterSpawnHook;
	static function OnCharacterSpawnName(callback:(character:Character)->Void, name:String):CharacterSpawnHook;
	static function OnCharacterSpawnTeam(callback:(character:Character)->Void, team:Team):CharacterSpawnHook;
	static function OnCharacterSpawnClass(callback:(character:Character)->Void, unit:UnitClass):CharacterSpawnHook;
	static function ReleaseCharacterSpawn(hook:CharacterSpawnHook):Void;

	static function OnCharacterDeath(callback:(character:Character, killer:Null<Character>)->Void):CharacterDeathHook;
	static function OnCharacterDeathName(callback:(character:Character, killer:Null<Character>)->Void, name:String):CharacterDeathHook;
	static function OnCharacterDeathTeam(callback:(character:Character, killer:Null<Character>)->Void, team:Team):CharacterDeathHook;
	static function OnCharacterDeathClass(callback:(character:Character, killer:Null<Character>)->Void, unit:UnitClass):CharacterDeathHook;
	static function ReleaseCharacterDeath(hook:CharacterDeathHook):Void;

	static function OnCharacterChangeClass(callback:(character:Character)->Void):CharacterChangeClassHook;
	static function ReleaseCharacterChangeClass(hook:CharacterChangeClassHook):Void;

	static function OnCharacterEnterVehicle(callback:(character:Character, vehicle:GameObject)->Void):CharacterEnterVehicleHook;
	static function ReleaseCharacterEnterVehicle(hook:CharacterEnterVehicleHook):Void;

	static function OnCharacterLandedFlyer(callback:(character:Character, flyer:GameObject)->Void):CharacterLandedFlyerHook;
	static function ReleaseCharacterLandedFlyer(hook:CharacterLandedFlyerHook):Void;

	// Command posts
	static function OnBeginCapture(callback:(post:GameObject)->Void):BeginCaptureHook;
	static function OnBeginCaptureName(callback:(post:GameObject)->Void, name:String):BeginCaptureHook;
	static function OnBeginCaptureTeam(callback:(post:GameObject)->Void, team:Team):BeginCaptureHook;
	static function ReleaseBeginCapture(hook:BeginCaptureHook):Void;

	static function OnAbortCapture(callback:(post:GameObject)->Void):AbortCaptureHook;
	static function OnAbortCaptureName(callback:(post:GameObject)->Void, name:String):AbortCaptureHook;
	static function OnAbortCaptureTeam(callback:(post:GameObject)->Void, team:Team):AbortCaptureHook;
	static function ReleaseAbortCapture(hook:AbortCaptureHook):Void;

	static function OnFinishCapture(callback:(post:GameObject)->Void):FinishCaptureHook;
	static function OnFinishCaptureName(callback:(post:GameObject)->Void, name:String):FinishCaptureHook;
	static function OnFinishCaptureTeam(callback:(post:GameObject)->Void, team:Team):FinishCaptureHook;
	static function ReleaseFinishCapture(hook:FinishCaptureHook):Void;

	static function OnBeginNeutralize(callback:(post:GameObject)->Void):BeginNeutralizeHook;
	static function OnBeginNeutralizeName(callback:(post:GameObject)->Void, name:String):BeginNeutralizeHook;
	static function OnBeginNeutralizeTeam(callback:(post:GameObject)->Void, team:Team):BeginNeutralizeHook;
	static function ReleaseBeginNeutralize(hook:BeginNeutralizeHook):Void;

	static function OnAbortNeutralize(callback:(post:GameObject)->Void):AbortNeutralizeHook;
	static function OnAbortNeutralizeName(callback:(post:GameObject)->Void, name:String):AbortNeutralizeHook;
	static function OnAbortNeutralizeTeam(callback:(post:GameObject)->Void, team:Team):AbortNeutralizeHook;
	static function ReleaseAbortNeutralize(hook:AbortNeutralizeHook):Void;

	static function OnFinishNeutralize(callback:(post:GameObject)->Void):FinishNeutralizeHook;
	static function OnFinishNeutralizeName(callback:(post:GameObject)->Void, name:String):FinishNeutralizeHook;
	static function OnFinishNeutralizeTeam(callback:(post:GameObject)->Void, team:Team):FinishNeutralizeHook;
	static function ReleaseFinishNeutralize(hook:FinishNeutralizeHook):Void;

	static function OnCommandPostKill(callback:(post:GameObject, killer:Null<Character>)->Void):CommandPostKillHook;
	static function OnCommandPostKillName(callback:(post:GameObject, killer:Null<Character>)->Void, name:String):CommandPostKillHook;
	static function OnCommandPostKillTeam(callback:(post:GameObject, killer:Null<Character>)->Void, team:Team):CommandPostKillHook;
	static function ReleaseCommandPostKill(hook:CommandPostKillHook):Void;

	static function OnCommandPostRespawn(callback:(post:GameObject)->Void):CommandPostRespawnHook;
	static function OnCommandPostRespawnName(callback:(post:GameObject)->Void, name:String):CommandPostRespawnHook;
	static function OnCommandPostRespawnTeam(callback:(post:GameObject)->Void, team:Team):CommandPostRespawnHook;
	static function ReleaseCommandPostRespawn(hook:CommandPostRespawnHook):Void;

	// Flags
	static function OnFlagPickUp(callback:(flag:GameObject, carrier:Character)->Void):FlagPickUpHook;
	static function OnFlagPickUpName(callback:(flag:GameObject, carrier:Character)->Void, name:String):FlagPickUpHook;
	static function OnFlagPickUpTeam(callback:(flag:GameObject, carrier:Character)->Void, team:Team):FlagPickUpHook;
	static function OnFlagPickUpClass(callback:(flag:GameObject, carrier:Character)->Void, unit:UnitClass):FlagPickUpHook;
	static function ReleaseFlagPickUp(hook:FlagPickUpHook):Void;

	static function OnFlagDrop(callback:(flag:GameObject, carrier:Character)->Void):FlagDropHook;
	static function OnFlagDropName(callback:(flag:GameObject, carrier:Character)->Void, name:String):FlagDropHook;
	static function OnFlagDropTeam(callback:(flag:GameObject, carrier:Character)->Void, team:Team):FlagDropHook;
	static function OnFlagDropClass(callback:(flag:GameObject, carrier:Character)->Void, unit:UnitClass):FlagDropHook;
	static function ReleaseFlagDrop(hook:FlagDropHook):Void;

	static function OnFlagReturn(callback:(flag:GameObject, carrier:Character)->Void):FlagReturnHook;
	static function OnFlagReturnName(callback:(flag:GameObject, carrier:Character)->Void, name:String):FlagReturnHook;
	static function OnFlagReturnTeam(callback:(flag:GameObject, carrier:Character)->Void, team:Team):FlagReturnHook;
	static function OnFlagReturnClass(callback:(flag:GameObject, carrier:Character)->Void, unit:UnitClass):FlagReturnHook;
	static function ReleaseFlagReturn(hook:FlagReturnHook):Void;

	static function OnFlagCapture(callback:(flag:GameObject, carrier:Character)->Void):FlagCaptureHook;
	static function OnFlagCaptureName(callback:(flag:GameObject, carrier:Character)->Void, name:String):FlagCaptureHook;
	static function OnFlagCaptureTeam(callback:(flag:GameObject, carrier:Character)->Void, team:Team):FlagCaptureHook;
	static function OnFlagCaptureClass(callback:(flag:GameObject, carrier:Character)->Void, unit:UnitClass):FlagCaptureHook;
	static function ReleaseFlagCapture(hook:FlagCaptureHook):Void;

	static function OnFlagReset(callback:(flag:GameObject)->Void):FlagResetHook;
	static function ReleaseFlagReset(hook:FlagResetHook):Void;

	// Objects
	static function OnObjectInit(callback:(object:GameObject)->Void):ObjectInitHook;
	static function OnObjectInitName(callback:(object:GameObject)->Void, name:String):ObjectInitHook;
	static function OnObjectInitTeam(callback:(object:GameObject)->Void, team:Team):ObjectInitHook;
	static function OnObjectInitClass(callback:(object:GameObject)->Void, unit:UnitClass):ObjectInitHook;
	static function ReleaseObjectInit(hook:ObjectInitHook):Void;

	static function OnObjectDamage(callback:(object:GameObject, damager:Null<Character>)->Void):ObjectDamageHook;
	static function OnObjectDamageName(callback:(object:GameObject, damager:Null<Character>)->Void, name:String):ObjectDamageHook;
	static function OnObjectDamageTeam(callback:(object:GameObject, damager:Null<Character>)->Void, team:Team):ObjectDamageHook;
	static function OnObjectDamageClass(callback:(object:GameObject, damager:Null<Character>)->Void, unit:UnitClass):ObjectDamageHook;
	static function ReleaseObjectDamage(hook:ObjectDamageHook):Void;

	static function OnObjectRepair(callback:(object:GameObject, repairer:Character)->Void):ObjectRepairHook;
	static function OnObjectRepairName(callback:(object:GameObject, repairer:Character)->Void, name:String):ObjectRepairHook;
	static function OnObjectRepairTeam(callback:(object:GameObject, repairer:Character)->Void, team:Team):ObjectRepairHook;
	static function OnObjectRepairClass(callback:(object:GameObject, repairer:Character)->Void, unit:UnitClass):ObjectRepairHook;
	static function ReleaseObjectRepair(hook:ObjectRepairHook):Void;

	static function OnObjectHack(callback:(object:GameObject, hacker:Character)->Void):ObjectHackHook;
	static function OnObjectHackName(callback:(object:GameObject, hacker:Character)->Void, name:String):ObjectHackHook;
	static function OnObjectHackTeam(callback:(object:GameObject, hacker:Character)->Void, team:Team):ObjectHackHook;
	static function OnObjectHackClass(callback:(object:GameObject, hacker:Character)->Void, unit:UnitClass):ObjectHackHook;
	static function ReleaseObjectHack(hook:ObjectHackHook):Void;

	static function OnObjectKill(callback:(object:GameObject, killer:Null<Character>)->Void):ObjectKillHook;
	static function OnObjectKillName(callback:(object:GameObject, killer:Null<Character>)->Void, name:String):ObjectKillHook;
	static function OnObjectKillTeam(callback:(object:GameObject, killer:Null<Character>)->Void, team:Team):ObjectKillHook;
	static function OnObjectKillClass(callback:(object:GameObject, killer:Null<Character>)->Void, unit:UnitClass):ObjectKillHook;
	static function ReleaseObjectKill(hook:ObjectKillHook):Void;

	static function OnObjectHeadshot(callback:(object:GameObject, killer:Null<Character>)->Void):ObjectHeadshotHook;
	static function OnObjectHeadshotName(callback:(object:GameObject, killer:Null<Character>)->Void, name:String):ObjectHeadshotHook;
	static function OnObjectHeadshotTeam(callback:(object:GameObject, killer:Null<Character>)->Void, team:Team):ObjectHeadshotHook;
	static function OnObjectHeadshotClass(callback:(object:GameObject, killer:Null<Character>)->Void, unit:UnitClass):ObjectHeadshotHook;
	static function ReleaseObjectHeadshot(hook:ObjectHeadshotHook):Void;

	static function OnObjectRespawn(callback:(object:GameObject)->Void):ObjectRespawnHook;
	static function OnObjectRespawnName(callback:(object:GameObject)->Void, name:String):ObjectRespawnHook;
	static function OnObjectRespawnTeam(callback:(object:GameObject)->Void, team:Team):ObjectRespawnHook;
	static function OnObjectRespawnClass(callback:(object:GameObject)->Void, unit:UnitClass):ObjectRespawnHook;
	static function ReleaseObjectRespawn(hook:ObjectRespawnHook):Void;

	// Regions (call Game.ActivateRegion first)
	static function OnEnterRegion(callback:(region:Region, character:Character)->Void, region:RegionRef):EnterRegionHook;
	static function OnEnterRegionName(callback:(region:Region, character:Character)->Void, region:RegionRef, name:String):EnterRegionHook;
	static function OnEnterRegionTeam(callback:(region:Region, character:Character)->Void, region:RegionRef, team:Team):EnterRegionHook;
	static function OnEnterRegionClass(callback:(region:Region, character:Character)->Void, region:RegionRef, unit:UnitClass):EnterRegionHook;
	static function ReleaseEnterRegion(hook:EnterRegionHook):Void;

	static function OnLeaveRegion(callback:(region:Region, character:Character)->Void, region:RegionRef):LeaveRegionHook;
	static function OnLeaveRegionName(callback:(region:Region, character:Character)->Void, region:RegionRef, name:String):LeaveRegionHook;
	static function OnLeaveRegionTeam(callback:(region:Region, character:Character)->Void, region:RegionRef, team:Team):LeaveRegionHook;
	static function OnLeaveRegionClass(callback:(region:Region, character:Character)->Void, region:RegionRef, unit:UnitClass):LeaveRegionHook;
	static function ReleaseLeaveRegion(hook:LeaveRegionHook):Void;

	// Teams
	static function OnTicketCountChange(callback:(team:Team, count:Int)->Void):TicketCountChangeHook;
	static function OnTicketCountChangeTeam(callback:(team:Team, count:Int)->Void, team:Team):TicketCountChangeHook;
	static function ReleaseTicketCountChange(hook:TicketCountChangeHook):Void;

	static function OnTicketBleedChange(callback:(team:Team, bleed:Float)->Void):TicketBleedChangeHook;
	static function OnTicketBleedChangeTeam(callback:(team:Team, bleed:Float)->Void, team:Team):TicketBleedChangeHook;
	static function ReleaseTicketBleedChange(hook:TicketBleedChangeHook):Void;

	static function OnTeamPointsChange(callback:(team:Team, points:Int)->Void):TeamPointsChangeHook;
	static function OnTeamPointsChangeTeam(callback:(team:Team, points:Int)->Void, team:Team):TeamPointsChangeHook;
	static function ReleaseTeamPointsChange(hook:TeamPointsChangeHook):Void;

	// Timers
	static function OnTimerElapse(callback:(timer:Timer)->Void, timer:TimerRef):TimerElapseHook;
	static function ReleaseTimerElapse(hook:TimerElapseHook):Void;
}

// What each `On...` returns. One type per event, so a hook only fits its own `Release...`.
extern class CharacterSpawnHook {}
extern class CharacterDeathHook {}
extern class CharacterChangeClassHook {}
extern class CharacterEnterVehicleHook {}
extern class CharacterLandedFlyerHook {}
extern class BeginCaptureHook {}
extern class AbortCaptureHook {}
extern class FinishCaptureHook {}
extern class BeginNeutralizeHook {}
extern class AbortNeutralizeHook {}
extern class FinishNeutralizeHook {}
extern class CommandPostKillHook {}
extern class CommandPostRespawnHook {}
extern class FlagPickUpHook {}
extern class FlagDropHook {}
extern class FlagReturnHook {}
extern class FlagCaptureHook {}
extern class FlagResetHook {}
extern class ObjectInitHook {}
extern class ObjectDamageHook {}
extern class ObjectRepairHook {}
extern class ObjectHackHook {}
extern class ObjectKillHook {}
extern class ObjectHeadshotHook {}
extern class ObjectRespawnHook {}
extern class EnterRegionHook {}
extern class LeaveRegionHook {}
extern class TicketCountChangeHook {}
extern class TicketBleedChangeHook {}
extern class TeamPointsChangeHook {}
extern class TimerElapseHook {}

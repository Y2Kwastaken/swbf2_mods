package bf2lib;

import bf2lib.Types;
import haxe.extern.Rest;

/**
	The game's own mission functions, under their own names. Argument types come
	from the Mod Tools' scripting guide and from how the stock missions call them;
	`bf2 names check` confirms every name exists in the game.
	Menu functions are not in here.
**/
@:native("_G")
extern class Game {
	// Files ------------------------------------------------------------------
	/** "dc:x.lvl" is this addon's data folder, "x.lvl" the game's. Extra names pick
		layers or classes; for sides prefer `Sides.rep.load([...])`. **/
	static function ReadDataFile(path:String, names:Rest<String>):Void;
	static function ScriptCB_DoFile(script:String):Void;
	/** 0 if the file is not there, 1 if it is. **/
	static function ScriptCB_IsFileExist(file:String):Int;
	static function StealArtistHeap(bytes:Int):Void;
	static function SetPS2ModelMemory(bytes:Int):Void;
	static function SetMemoryPoolSize(pool:String, size:Int):Void;
	static function GetWorldFilename():String;

	// Teams --------------------------------------------------------------------
	static function SetTeamName(team:Team, name:String):Void;
	static function SetTeamIcon(team:Team, icon:String, ?reinforcementIcon:String, ?flagIcon:String):Void;
	static function SetAttackingTeam(team:Team):Void;
	static function SetTeamAsEnemy(team:Team, other:Team):Void;
	static function SetTeamAsFriend(team:Team, other:Team):Void;
	static function SetTeamAsNeutral(team:Team, other:Team):Void;
	static function SetTeamAggressiveness(team:Team, amount:Float):Void;
	static function SetUnitCount(team:Team, count:Int):Void;
	static function GetUnitCount(team:Team):Int;
	static function AddUnitClass(team:Team, unit:UnitClass, ?min:Int, ?max:Int):Void;
	static function GetTeamClassCount(team:Team):Int;
	static function SetHeroClass(team:Team, hero:UnitClass):Void;
	static function UnlockHeroForTeam(team:Team):Void;
	static function EnableSPHeroRules():Void;
	static function EnableSPScriptedHeroes():Void;
	static function SetReinforcementCount(team:Team, count:Int):Void;
	static function GetReinforcementCount(team:Team):Int;
	static function AddReinforcements(team:Team, count:Int):Void;
	static function SetBleedRate(team:Team, perSecond:Float):Void;
	static function GetTeamSize(team:Team):Int;
	static function GetTeamMember(team:Team, index:Int):Null<Character>;
	static function GetNumTeamMembersAlive(team:Team):Int;
	static function BatchChangeTeams(from:Team, to:Team, count:Int):Void;
	static function ForceHumansOntoTeam1():Void;
	static function GetTeamPoints(team:Team):Int;
	static function SetTeamPoints(team:Team, points:Int):Void;
	static function AddTeamPoints(team:Team, points:Int):Void;
	static function ShowTeamPoints(team:Team, show:Bool):Void;
	static function MissionVictory(team:Team):Void;
	static function MissionDefeat(team:Team):Void;

	// Spawning and bots -----------------------------------------------------------
	static function SetSpawnDelay(delay:Float, perPlayer:Float):Void;
	static function SetSpawnDelayTeam(delay:Float, perPlayer:Float, team:Team):Void;
	static function AllowAISpawn(team:Team, allow:Bool):Void;
	static function AddAIGoal(team:Team, type:GoalType, weight:Float, ?target:ObjectRef, ?radius:Float):AIGoal;
	static function DeleteAIGoal(goal:AIGoal):Void;
	static function ClearAIGoals(team:Team):Void;
	static function AICanCaptureCP(post:String, team:Team, can:Bool):Void;
	static function AISnipeSuitabilityDist(distance:Float):Void;
	static function SetDefenderSnipeRange(distance:Float):Void;
	static function SetAIDifficulty(player:Int, enemy:Int, ?level:String):Void;
	static function SetAIViewMultiplier(amount:Float):Void;
	static function SetAIVehicleNotifyRadius(radius:Float):Void;
	static function SetAIDamageThreshold(object:ObjectRef, fraction:Float):Void;
	static function SetStayInTurrets(stay:Int):Void;
	static function SetAllowBlindJetJumps(allow:Int):Void;
	static function ForceAIOutOfVehicles(team:Team, force:Bool):Void;
	static function EnableAIAutoBalance():Void;
	static function DisableAIAutoBalance():Void;
	static function EnableBarriers(name:String):Void;
	static function DisableBarriers(name:String):Void;
	static function BlockPlanningGraphArcs(name:haxe.extern.EitherType<String, Int>):Void;
	static function UnblockPlanningGraphArcs(name:haxe.extern.EitherType<String, Int>):Void;

	// Players and bots ----------------------------------------------------------------
	static function GetCharacterUnit(character:Character):Null<GameObject>;
	static function GetCharacterTeam(character:Character):Team;
	static function GetCharacterClass(character:Character):Int;
	static function GetCharacterVehicle(character:Character):Null<GameObject>;
	static function IsCharacterHuman(character:Character):Bool;
	static function IsCharacterInRegion(character:Character, region:RegionRef):Bool;
	static function SelectCharacterClass(character:Character, unit:UnitClass):Void;
	static function SpawnCharacter(character:Character, where:Matrix):Void;
	static function ExitVehicle(character:Character):Void;

	// Objects in the world --------------------------------------------------------------
	static function GetObjectPtr(name:ObjectRef):Null<GameObject>;
	static function GetEntityPtr(name:ObjectRef):Null<GameObject>;
	static function GetEntityName(object:ObjectRef):String;
	static function GetEntityClass(object:ObjectRef):ClassHandle;
	static function FindEntityClass(unit:UnitClass):Null<ClassHandle>;
	static function CreateEntity(unit:UnitClass, where:Matrix, name:String):GameObject;
	static function DeleteEntity(object:ObjectRef):Void;
	static function KillObject(object:ObjectRef):Void;
	static function RespawnObject(object:ObjectRef):Void;
	static function IsObjectAlive(object:ObjectRef):Bool;
	static function GetObjectHealth(object:ObjectRef):Float;
	static function GetObjectShield(object:ObjectRef):Float;
	static function GetObjectTeam(object:ObjectRef):Team;
	static function SetObjectTeam(object:ObjectRef, team:Team):Void;
	static function GetObjectLastHitWeaponClass(object:ObjectRef):String;
	static function SetProperty(object:ObjectRef, property:String, value:PropertyValue):Void;
	static function SetClassProperty(unit:String, property:String, value:PropertyValue):Void;
	static function GetEntityMatrix(object:ObjectRef):Matrix;
	/** `Game.GetWorldPosition(unit).y` is how high it is. **/
	static function GetWorldPosition(object:ObjectRef):Position;
	static function SetEntityMatrix(object:ObjectRef, where:Matrix):Void;
	static function GetPathPoint(path:String, index:Int):Matrix;
	static function EnableBuildingLockOn(object:ObjectRef, enable:Bool):Void;

	static function PlayAnimation(name:String):Void;
	static function PauseAnimation(name:String):Void;
	static function RewindAnimation(name:String):Void;
	static function SetAnimationStartPoint(name:String):Void;
	static function PlayAnimationFromTo(name:String, from:Float, to:Float):Void;

	// Command posts and flags ---------------------------------------------------------------
	static function GetCommandPostTeam(post:ObjectRef):Team;
	static function GetCommandPostBleedValue(post:ObjectRef, team:Team):Float;
	static function GetFlagCarrier(flag:ObjectRef):Null<Character>;
	static function CanCharacterInteractWithFlag(character:Character):Bool;
	static function SetFlagGameplayType(type:String):Void;

	// Regions -----------------------------------------------------------------------------------
	static function GetRegion(name:RegionRef):Null<Region>;
	static function GetRegionName(region:RegionRef):String;
	/** A region sends no events until this is called. **/
	static function ActivateRegion(region:RegionRef):Void;
	static function DeactivateRegion(region:RegionRef):Void;
	static function RemoveRegion(region:RegionRef):Void;
	static function AddDeathRegion(name:String):Void;
	static function AddLandingRegion(name:String):Void;

	// Timers --------------------------------------------------------------------------------------
	static function CreateTimer(name:String):Timer;
	static function FindTimer(name:String):Null<Timer>;
	static function DestroyTimer(timer:TimerRef):Void;
	static function StartTimer(timer:TimerRef):Void;
	static function StopTimer(timer:TimerRef):Void;
	static function SetTimerValue(timer:TimerRef, seconds:Float):Void;
	static function GetTimerValue(timer:TimerRef):Float;
	static function SetTimerRate(timer:TimerRef, rate:Float):Void;
	/** null hides it. **/
	static function ShowTimer(timer:Null<TimerRef>):Void;
	static function SetVictoryTimer(timer:Null<TimerRef>, team:Team):Void;
	static function SetDefeatTimer(timer:Null<TimerRef>, team:Team):Void;

	// Messages and map markers -----------------------------------------------------------------------
	static function ShowMessageText(key:String, ?team:Team):Void;
	static function ShowObjectiveTextPopup(key:String, ?team:Team):Void;
	static function AddMissionObjective(team:Team, textKey:String, ?popupKey:String):Void;
	static function ActivateObjective(textKey:String):Void;
	static function CompleteObjective(textKey:String):Void;
	static function AddMissionHint(textKey:String):Void;
	static function MapAddEntityMarker(object:ObjectRef, icon:String, size:Float, team:Team, color:String, flash:Bool, ?showOnHud:Bool, ?showDistance:Bool):Void;
	static function MapRemoveEntityMarker(object:ObjectRef, ?team:Team):Void;
	static function MapAddRegionMarker(region:RegionRef, icon:String, size:Float, team:Team, color:String, flash:Bool, ?showOnHud:Bool, ?showDistance:Bool):Void;
	static function MapRemoveRegionMarker(region:RegionRef):Void;
	static function MapAddClassMarker(unit:UnitClass, icon:String, size:Float, team:Team, color:String, flash:Bool):Void;
	static function MapRemoveClassMarker(unit:UnitClass, ?team:Team):Void;
	static function MapHideCommandPosts(?hide:Bool):Void;
	static function DisableSmallMapMiniMap():Void;

	// Sound and music ------------------------------------------------------------------------------------
	static function OpenAudioStream(file:String, stream:String):Int;
	static function AudioStreamAppendSegments(file:String, stream:String, onto:Int):Void;
	static function SetSoundEffect(event:String, sound:String):Void;
	static function ScaleSoundParameter(group:String, parameter:String, scale:Float):Void;
	static function BroadcastVoiceOver(sound:String, ?team:Team):Void;
	static function SetBleedingVoiceOver(listener:Team, about:Team, sound:String, ?repeats:Int):Void;
	static function SetLowReinforcementsVoiceOver(listener:Team, about:Team, sound:String, fraction:Float, ?repeats:Int):Void;
	static function SetPlanetaryBonusVoiceOver(listener:Team, about:Team, bonus:Int, sound:String):Void;
	static function SetOutOfBoundsVoiceOver(team:Team, sound:String):Void;
	static function SetAmbientMusic(team:Team, fromFraction:Float, music:String, stage:Int, gameState:Int):Void;
	static function SetVictoryMusic(team:Team, music:String):Void;
	static function SetDefeatMusic(team:Team, music:String):Void;
	static function ScriptCB_EnableHeroMusic(on:Int):Void;
	static function ScriptCB_EnableHeroVO(on:Int):Void;
	static function ScriptCB_EnableCommandPostVO(on:Int):Void;
	static function ScriptCB_SndPlaySound(sound:String):Void;
	static function ScriptCB_PlayInGameMusic(music:String):Void;
	static function ScriptCB_StopInGameMusic(music:String):Void;
	static function ScriptCB_SetDopplerFactor(factor:Float):Void;
	static function ScriptCB_SetSpawnDisplayGain(gain:Float, fade:Float):Void;

	// World setup ------------------------------------------------------------------------------------------------
	static function SetMaxFlyHeight(height:Float):Void;
	static function SetMaxPlayerFlyHeight(height:Float):Void;
	static function SetMinFlyHeight(height:Float):Void;
	static function SetMinPlayerFlyHeight(height:Float):Void;
	static function SetGroundFlyerMap(on:Int):Void;
	static function SetDenseEnvironment(dense:Flag):Void;
	static function SetWorldExtents(size:Float):Void;
	static function SetMaxCollisionDistance(distance:Float):Void;
	static function SetParticleLODBias(bias:Float):Void;
	static function SetMapNorthAngle(degrees:Float, ?flag:Int):Void;
	static function SetUberMode(on:Int):Void;
	static function ClearWalkers():Void;
	/** Pool for walkers with this many leg pairs (0 = droidekas). **/
	static function AddWalkerType(legPairs:Int, count:Int):Void;
	static function SetNumBirdTypes(count:Int):Void;
	static function SetBirdType(index:Int, size:Float, name:String):Void;
	static function SetBirdFlockMinHeight(height:Float):Void;
	static function SetNumFishTypes(count:Int):Void;
	static function SetFishType(index:Int, size:Float, name:String):Void;
	/** A view for the spawn screen; with several the game switches between them.
		@param qw the first four are the direction it looks in (a quaternion: w, x, y, z).
		Copy them from ZeroEdit or an existing mission, do not write them by hand.
		@param x the last three are where the camera stands; y is the height. **/
	static function AddCameraShot(qw:Float, qx:Float, qy:Float, qz:Float, x:Float, y:Float, z:Float):Void;

	// Match info ----------------------------------------------------------------------------------------------------
	static function ScriptCB_InMultiplayer():Bool;
	static function ScriptCB_GetPlatform():String;
	static function ScriptCB_GetMissionTime():Float;
	static function ScriptCB_SetGameRules(rules:String):Void;
	static function ScriptCB_SetNumBots(count:Int):Void;
	static function ScriptCB_GetCONNumBots():Int;
	static function ScriptCB_GetCTFNumBots():Int;
	static function ScriptCB_GetCTFCaptureLimit():Int;
	static function IsCampaign():Bool;
	static function ScriptCB_PlayInGameMovie(file:String, movie:String):Void;

	/** Goes to the game's log (BFront2.log with the debug exe). **/
	static function print(text:String):Void;
}

@:multiReturn extern class Position {
	var x:Float;
	var y:Float;
	var z:Float;
}

package bf2lib;

import bf2lib.Types;

/** For maps where one can fall off and nothing ends the fall: they have no death region, or not everywhere. Whoever falls farther than
	any real drop, without landing once, dies as in a death region. It goes by the fall and not by a height, so valleys and cellars are
	safe however deep they are. Call it from `postLoad`. **/
class FallNet {
	static inline final TIMER = "fall_net";
	static inline final SECONDS = 0.5;

	/** Slower than this (in meters a second) is no fall: a slope, stairs, or a jetpack that brakes. **/
	static inline final FALLING = 8;

	/** By the character's number: its unit, how high it was the last time, and how far it has fallen since it last stood. **/
	static final falls:Map<Int, {unit:GameObject, height:Float, fallen:Float}> = [];

	/** `drop` is in meters: farther than one can fall anywhere on the map and still land. **/
	public static function start(drop:Float = 120):Void {
		Game.CreateTimer(TIMER);
		Events.OnTimerElapse(_ -> {
			for (team in [Team.One, Team.Two, Team.Three, Team.Four]) look(team, drop);
			wait();
		}, TIMER);
		wait();
	}

	static function wait():Void {
		Game.SetTimerValue(TIMER, SECONDS);
		Game.StartTimer(TIMER);
	}

	static function look(team:Team, drop:Float):Void {
		for (i in 0...Game.GetTeamSize(team)) {
			final member = Game.GetTeamMember(team, i);
			if (member == null) continue;
			final number:Int = cast member;
			final unit = Game.GetCharacterUnit(member);
			final height:Null<Float> = unit == null || !Game.IsObjectAlive(unit) ? null : Game.GetWorldPosition(unit).y;
			if (unit == null || height == null) {
				falls.remove(number);
				continue;
			}
			final before = falls[number];
			final down = before == null || before.unit != unit ? 0 : before.height - height;
			final fallen = down < FALLING * SECONDS ? 0 : before.fallen + down;
			falls[number] = {unit: unit, height: height, fallen: fallen};
			if (fallen > drop) {
				Log.print("fell off the map");
				falls.remove(number);
				Game.KillObject(unit);
			}
		}
	}
}

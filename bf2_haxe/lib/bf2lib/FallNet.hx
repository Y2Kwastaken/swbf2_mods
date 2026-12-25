package bf2lib;

import bf2lib.Types;

/** For maps where one can fall off and nothing ends the fall: they have no death region, or not everywhere. Whoever falls farther than
	any real drop, without landing once, dies as in a death region. It goes by the fall and not by a height, so valleys and cellars are
	safe however deep they are. Call it from `postLoad`.

	It also ends the wait of whoever is stuck: in the pits that a map names, which one can fall into and never leave (`lab walk` finds them:
	"no way back out"). A jetpack has the time to get out. **/
class FallNet {
	static inline final TIMER = "fall_net";
	static inline final SECONDS = 0.5;

	/** Slower than this (in meters a second) is no fall: a slope, stairs, or a jetpack that brakes. **/
	static inline final FALLING = 8;

	/** In meters: farther than one can fall anywhere on a map and still land. **/
	static inline final DROP = 120;

	/** How long one can be in a pit. **/
	static inline final STUCK = 10;

	/** Since how many seconds a character has been in a pit, by its number. **/
	static final stuck:Map<Int, Float> = [];

	/** By the character's number: its unit, how high it was the last time, and how far it has fallen since it last stood. **/
	static final falls:Map<Int, {unit:GameObject, height:Float, fallen:Float}> = [];

	static var running = false;
	static var pits:Array<Pit> = [];

	/** (A second call only adds pits.) **/
	public static function start(?more:Array<Pit>):Void {
		if (more != null) pits = pits.concat(more);
		if (running) return;
		running = true;
		Game.CreateTimer(TIMER);
		Events.OnTimerElapse(_ -> {
			for (team in [Team.One, Team.Two, Team.Three, Team.Four]) look(team);
			wait();
		}, TIMER);
		wait();
	}

	static function wait():Void {
		Game.SetTimerValue(TIMER, SECONDS);
		Game.StartTimer(TIMER);
	}

	static function look(team:Team):Void {
		for (i in 0...Game.GetTeamSize(team)) {
			final member = Game.GetTeamMember(team, i);
			if (member == null) continue;
			final number:Int = cast member;
			final unit = Game.GetCharacterUnit(member);
			final at = unit == null || !Game.IsObjectAlive(unit) ? null : Game.GetWorldPosition(unit);
			if (unit == null || at == null) {
				falls.remove(number);
				stuck.remove(number);
				continue;
			}
			final height = at.y;
			final before = falls[number];
			final down = before == null || before.unit != unit ? 0 : before.height - height;
			final fallen = down < FALLING * SECONDS ? 0 : before.fallen + down;
			falls[number] = {unit: unit, height: height, fallen: fallen};
			var caught = 0.0;
			if (inside(at.x, at.y, at.z)) {
				final so = stuck[number];
				caught = so == null ? SECONDS : so + SECONDS;
			}
			stuck[number] = caught;
			if (fallen > DROP || caught > STUCK) {
				if (fallen > DROP) Log.print("fell off the map"); else Log.print("was stuck in a pit");
				falls.remove(number);
				stuck.remove(number);
				Game.KillObject(unit);
			}
		}
	}

	static function inside(x:Float, y:Float, z:Float):Bool {
		for (p in pits)
			if (y < p.below && x > p.x[0] && x < p.x[1] && z > p.z[0] && z < p.z[1]) return true;
		return false;
	}
}

/** A box, open at the bottom: from the first to the second x and z, and lower than `below`. **/
typedef Pit = {
	var x:Array<Float>;
	var z:Array<Float>;
	var below:Float;
}

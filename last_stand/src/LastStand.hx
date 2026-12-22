import bf2lib.ModInfo;
import bf2lib.Call;
import bf2lib.Game;
import bf2lib.Hooks;
import bf2lib.Log;
import bf2lib.Match;
import bf2lib.ScriptMod;

/** Last Stand: a team is not beaten while a human on it is alive.

	How the game ends a match on tickets (`Objective.lua`): every death on a team, a human's too, takes one ticket, and
	the moment the count is 0 a script calls `MissionDefeat(team)`, with a human and bots still alive. This holds that call
	back when the team has a human alive, and sets the count to the units still alive, the human among them. Every death
	takes one of those, and the call goes through when no human is alive at 0. The game itself spawns no bots once the
	units alive equal the count.

	It does not touch the other ways to lose: all command posts held by the enemy, a flag limit, the time. **/
class LastStand {
	static final tag = "last_stand: ";

	static function main() {
		new ScriptMod("last_stand", {title: "Last Stand", version: ModInfo.version()});
		if (!(untyped __lua__("(rawget(_G, 'BF2HX_DESCRIBING') ~= nil)") : Bool)) Match.whenUnitsLoaded(waitForSetup);
	}

	/** The mission sets itself up in `ScriptPostLoad`, and `MissionDefeat` is called after it. **/
	static function waitForSetup():Void
		Hooks.after("ScriptPostLoad", listen);

	static function listen(_:Dynamic):Void
		Hooks.around("MissionDefeat", defeat);

	/** The game calls this when a team's count reaches 0. **/
	static function defeat(call:Call):Null<() -> Void> {
		final given:Dynamic = call.arguments[0];
		final t:Null<Int> = untyped __lua__("tonumber({0})", given);
		if (t == null || t < 1 || t > 4) return null; // (not one team: someone else's call)
		final humans = scan(t);
		if (humans <= 0) {
			Log.print(tag + "team " + t + " is beaten: " + Game.GetReinforcementCount(t) + " tickets, nobody human alive");
			return null;
		}
		call.skip();
		final left = Game.GetNumTeamMembersAlive(t);
		Game.SetReinforcementCount(t, left);
		Log.print(tag + "team " + t + " is not beaten: " + humans + " human(s) alive, count set to " + left);
		return null;
	}

	/** How many humans on the team are in the world right now: the team's members that are human and have a unit.
		Asked each time and not counted from spawns and deaths, which drifted in a real match. **/
	static function scan(team:Int):Int {
		var n = 0;
		for (i in 0...Game.GetTeamSize(team)) {
			final member = Game.GetTeamMember(team, i);
			if (member != null && Game.IsCharacterHuman(member) && Game.GetCharacterUnit(member) != null) n++;
		}
		return n;
	}
}

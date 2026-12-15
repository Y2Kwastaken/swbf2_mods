package bf2;

import bf2.Types;

/** One slot on the spawn screen: `min` and `max` bots of that class. **/
@:structInit class Slot {
	public final unit:UnitClass;
	public final min:Int;
	public final max:Int;
}

typedef ArmyOptions = {
	var faction:Faction;
	var team:Team;
	var units:Int;
	var reinforcements:Int;
	var soldier:Slot;
	var ?pilot:Slot;
	var ?assault:Slot;
	var ?sniper:Slot;
	var ?marine:Slot;
	var ?engineer:Slot;
	var ?officer:Slot;
	var ?special:Slot;
	/** Added after the standard slots, in this order. **/
	var ?extra:Array<Slot>;
	var ?hero:UnitClass;
}

class Army {
	public static inline function slot(unit:UnitClass, min:Int, max:Int):Slot
		return {unit: unit, min: min, max: max};

	/** Name, icon, unit counts and classes of one team, through the stock SetupTeams. **/
	public static function deploy(a:ArmyOptions):Void {
		final side:lua.Table<String, Dynamic> = untyped __lua__("{ team = {0}, units = {1}, reinforcements = {2} }", a.team, a.units, a.reinforcements);
		function add(job:String, s:Null<Slot>)
			if (s != null) untyped __lua__("{0}[{1}] = { {2}, {3}, {4} }", side, job, s.unit, s.min, s.max);
		add("soldier", a.soldier);
		add("pilot", a.pilot);
		add("assault", a.assault);
		add("sniper", a.sniper);
		add("marine", a.marine);
		add("engineer", a.engineer);
		add("officer", a.officer);
		add("special", a.special);
		untyped __lua__("SetupTeams({ [{0}] = {1} })", a.faction, side);
		if (a.extra != null) for (s in a.extra) Game.AddUnitClass(a.team, s.unit, s.min, s.max);
		if (a.hero != null) Game.SetHeroClass(a.team, a.hero);
	}
}

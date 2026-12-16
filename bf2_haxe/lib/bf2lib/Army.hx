package bf2lib;

import bf2lib.Types;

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

/**
	One side of a battle: its units and how to load them. `StockArmies` has ready ones; or
	write your own:

		static function myRebels():Army return {
			faction: Alliance,
			load: () -> Sides.all.load([all_inf_rifleman, all_inf_rocketeer, all_hero_leia]),
			soldier: All.all_inf_rifleman,
			assault: All.all_inf_rocketeer,
			hero: All.all_hero_leia,
		};
**/
@:structInit class Army {
	public final faction:Faction;

	/** Reads the side files with these units. **/
	public final load:() -> Void;

	/** 9 to 25 bots; the others up to `special` 1 to 4, as in the stock missions. **/
	public final soldier:UnitClass;

	public final pilot:Null<UnitClass> = null;
	public final assault:Null<UnitClass> = null;
	public final sniper:Null<UnitClass> = null;
	public final marine:Null<UnitClass> = null;
	public final engineer:Null<UnitClass> = null;
	public final officer:Null<UnitClass> = null;
	public final special:Null<UnitClass> = null;

	/** More classes after the standard ones: `Army.slot(unit, 1, 2)`. **/
	public final extra:Null<Array<Slot>> = null;

	public final hero:Null<UnitClass> = null;

	/** Sets this army up as a team. **/
	public function join(team:Team, units:Int, reinforcements:Int):Void {
		function few(unit:Null<UnitClass>):Null<Slot> return unit == null ? null : slot(unit, 1, 4);
		deploy({
			faction: faction, team: team, units: units, reinforcements: reinforcements,
			soldier: slot(soldier, 9, 25),
			pilot: few(pilot),
			assault: few(assault),
			sniper: few(sniper),
			marine: few(marine),
			engineer: few(engineer),
			officer: few(officer),
			special: few(special),
			extra: extra,
			hero: hero,
		});
	}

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

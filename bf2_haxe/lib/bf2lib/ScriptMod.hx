package bf2lib;

import bf2lib.Types;

/**
	A mod that is a script run in every match, with no maps of its own: the 1.3 patch runs it from
	`user_script_N.lvl`. Make it in `main`, like an `Addon`:

		final mod = new ScriptMod("my_mod", {title: "My Mod", version: "0.1"});

		mod.gun(BfxSides.rep, BfxRepWeapons.rep_weap_DC_15_Blaster_Carbine, {name: "rifle", damage: 1000, clip: 5})
			.giveTo(BfxRep.rep_inf_ep3_rifleman);

	From this the build writes the script, a file for each gun and the loader that the patch finds.
	Everything runs only in the matches that have what it needs: the gun above only where the match
	read `rep_inf_ep3_rifleman` from BFX's `rep.lvl`.
**/
class ScriptMod {
	final id:String;
	final options:ScriptModOptions;
	final guns:Array<Gun<Dynamic>> = [];
	final tweaks:Array<UnitTweak> = [];
	final lineups:Array<Lineup> = [];
	final packs:Array<Pack> = [];
	final classes:Array<NewClass> = [];
	final pendingRows:Array<{team:Dynamic, unit:String}> = [];
	final rowSwaps:Array<{team:Dynamic, from:String, to:String}> = [];
	var lineupsHooked = false;

	/** `id` is the mod's name for files and classes: letters, digits and `_`, short, and nobody else's. **/
	public function new(id:String, ?options:ScriptModOptions) {
		this.id = id;
		this.options = options ?? {};
		final describe = describe;
		untyped __lua__("_G.BF2HX_describe = {0}", (say:haxe.Constraints.Function) -> describe(say));
		// (the build runs this script to ask what is in it, and then nothing is a match)
		if (!(untyped __lua__("(rawget(_G, 'BF2HX_DESCRIBING') ~= nil)") : Bool)) {
			final apply = apply;
			Match.whenUnitsLoaded(() -> apply());
		}
	}

	/** A new weapon: a copy of `parent`, a weapon of the side file, with the values in `spec` changed. It is
		a weapon of its own, so what the units of `file` already use stays as it is. Give it to the
		classes that should have it with `giveTo`. **/
	public function gun<U, P, W>(file:SideFile<U, P, W>, parent:W, spec:GunSpec):Gun<U> {
		final gun = new Gun<U>(id + "_" + spec.name, file, cast parent, spec);
		guns.push(cast gun);
		return gun;
	}

	/** A side file of the mod's own: the source files in `assets/<name>/` (`models/*.msh`, `animations/<bank>/*.msh`, `combos/*.combo`,
		`textures/*.png`, with the munger's options beside them) and the classes made with `shot`, `weapon` and `newUnit`, packed into one file when
		the mod is built. `parents` is the side file whose classes they are made from. Give it as `file` to those, and to `lineup`
		to put its units in a match; `U` is the names of its units. **/
	public function pack<U>(name:String, parents:SideFile<Dynamic, Dynamic, Dynamic>):SideFile<U, NoUnits, NoUnits> {
		final file = id + "_" + name + ".lvl";
		packs.push({file: file, parents: parents});
		return new SideFile<U, NoUnits, NoUnits>(file);
	}

	/** A shot (ordnance), a copy of `parent` with `values` said again. Write it before the weapon that fires it. **/
	public function shot(file:SideFile<Dynamic, Dynamic, Dynamic>, name:String, parent:String, values:Array<Prop>):Void
		classes.push({file: file, kind: "ordnance", name: name, parent: parent, values: values, label: ""});

	/** A weapon, a copy of `parent`. A weapon says its models again: `GeometryName` and `HighResGeometry`. `label` is its name in the menu. **/
	public function weapon(file:SideFile<Dynamic, Dynamic, Dynamic>, name:String, parent:String, values:Array<Prop>, ?label:String):Void
		classes.push({file: file, kind: "weapon", name: name, parent: parent, values: values, label: label ?? ""});

	/** A unit class, a copy of `parent` with `values` said again, in order (`WEAPONSECTION`, then its `WeaponName`...).
		`label` is its name on the spawn screen. **/
	public function newUnit<U>(file:SideFile<U, NoUnits, NoUnits>, name:U, parent:String, values:Array<Prop>, ?label:String):Void
		classes.push({file: file, kind: "unit", name: cast name, parent: parent, values: values, label: label ?? ""});

	/** Changes values of a unit class (health, speed...) with `SetClassProperty`, in the matches that read
		`unit` from `file`. Soldiers that spawn after the match starts have them. **/
	public function unit<U, P, W>(file:SideFile<U, P, W>, unit:U, spec:UnitSpec):Void {
		final values:Array<{property:String, value:String}> = [];
		function add(property:String, value:Null<Float>)
			if (value != null) values.push({property: property, value: Std.string(value)});
		add("MaxHealth", spec.health);
		add("MaxSpeed", spec.speed);
		add("MaxStrafeSpeed", spec.strafeSpeed);
		add("Acceleration", spec.acceleration);
		add("JumpHeight", spec.jumpHeight);
		add("EnergyBar", spec.energy);
		final extra = spec.properties ?? new Map();
		final names = [for (name in extra.keys()) name];
		names.sort((a, b) -> a < b ? -1 : a > b ? 1 : 0);
		for (name in names) values.push({property: name, value: Std.string(extra[name])});
		tweaks.push({file: file, unit: cast unit, values: values});
	}

	/** Changes who a mission's team fields, in the matches on these maps. `banks` are the maps: a planet's sound bank for
		the game's own (`"hot1cw"`), the loading screen for an addon's (`"load:at4"`), see `Match.onMap`; `faction` is the name of the team in the mission's
		`SetupTeams` (`"cis"`). Each class named in `spec` takes the place of the mission's class in that slot, or is
		added as another row after the others. `swap` changes the rows that the mission adds itself after its slots, by the class
		it names there, and `except` lists banks to leave alone. The class is read from `file` first, so the mission does not have to
		name it. Only the matches on these maps change (no maps: every match). `requires` are the units the match must
		have read, or nothing happens: a class of your own that is a child of BFX's units cannot be used where those are not there.
		A `file` that is not in `SIDE` is one of the mod's own and is read whole. **/
	public function lineup<U, P, W>(file:SideFile<U, P, W>, faction:String, banks:Array<String>, spec:LineupSpec<U>, ?requires:Array<Needs>):Void {
		lineups.push({file: file, faction: faction, banks: banks, spec: cast spec, requires: requires ?? [{file: file, units: []}]});
		if (lineupsHooked || (untyped __lua__("(rawget(_G, 'BF2HX_DESCRIBING') ~= nil)") : Bool)) return;
		lineupsHooked = true;
		// (the mission defines SetupTeams itself, with `ScriptCB_DoFile("setup_teams")`)
		if ((untyped __lua__("(type(_G.SetupTeams) == 'function')") : Bool)) hookSetup();
		else Hooks.around("ScriptCB_DoFile", call -> call.arguments.isText(0) && call.arguments[0] == "setup_teams" ? () -> hookSetup() : null);
	}

	function hookSetup():Void {
		Hooks.around("SetupTeams", setupTeams);
		Hooks.around("SetHeroClass", heroClass);
		Hooks.around("AddUnitClass", swapRow);
	}

	/** The mission's teams: change the slots of the lineups that are for this map. **/
	function setupTeams(call:Call):Null<() -> Void> {
		final teams:Dynamic = call.arguments[0];
		for (rule in lineups) {
			if (Lambda.exists(rule.spec.except ?? [], b -> Match.onMap(b))) continue;
			if (rule.banks.length > 0 && !Lambda.exists(rule.banks, b -> Match.onMap(b))) continue;
			if (!Lambda.foreach(rule.requires, n -> Match.wasReadFile(n.file) && Lambda.foreach(n.units, u -> Match.wasReadNamed(n.file, u)))) continue;
			final team:Dynamic = untyped __lua__("{0}[{1}]", teams, rule.faction);
			if (team == null) continue;
			for (slot in LINEUP_SLOTS) {
				final unit:String = Reflect.field(rule.spec, slot);
				if (unit == null) continue;
				readUnit(rule.file, unit);
				untyped __lua__("{0}[{1}][1] = {2}", team, slot, unit);
				Log.print(id + ": " + rule.faction + " " + slot + " is " + unit);
			}
			for (swap in (rule.spec.swap ?? [])) {
				if (!Match.wasReadNamed(swap.file, swap.from)) continue;
				readUnit(rule.file, swap.to);
				rowSwaps.push({team: untyped __lua__("{0}.team", team), from: swap.from, to: swap.to});
			}
			for (unit in (rule.spec.more ?? [])) {
				readUnit(rule.file, unit);
				pendingRows.push({team: untyped __lua__("{0}.team", team), unit: unit});
			}
		}
		return null;
	}

	function readUnit(file:String, unit:String):Void
		if ((untyped __lua__("(string.find(string.lower({0}), 'side', 1, true) ~= nil)", file) : Bool)) Game.ReadDataFile(file, unit);
		else Game.ReadDataFile(file);

	/** The mission adds a row: put the other class in it, if a lineup says so. **/
	function swapRow(call:Call):Null<() -> Void> {
		final swap = Lambda.find(rowSwaps, s -> s.team == call.arguments[0] && s.from == (call.arguments[1] : Dynamic));
		if (swap == null) return null;
		call.arguments[1] = swap.to;
		Log.print(id + ": " + swap.to + " takes the row of " + swap.from);
		return null;
	}

	/** The mission is about to name the hero, the last thing it does with a team's rows: add the extra rows now. **/
	function heroClass(call:Call):Null<() -> Void> {
		final team:Dynamic = call.arguments[0];
		final mine = pendingRows.filter(row -> row.team == team);
		for (row in mine) {
			pendingRows.remove(row);
			Game.AddUnitClass(team, UnitClass.named(row.unit), 1, 2);
			Log.print(id + ": team " + team + " gets another row, " + row.unit);
		}
		return null;
	}

	/** Runs in each match, once its units are loaded. **/
	function apply():Void {
		for (tweak in tweaks) {
			if (!Match.wasReadNamed(tweak.file, tweak.unit)) continue;
			for (v in tweak.values) {
				Game.SetClassProperty(tweak.unit, v.property, v.value);
				Log.print(id + ": " + tweak.unit + " " + v.property + " = " + v.value);
			}
		}
		for (gun in guns) {
			final wanted = gun.gives.filter(give -> Match.wasReadNamed(gun.file, give.unit));
			if (wanted.length == 0 || !read(gun.name + ".lvl")) continue;
			for (give in wanted) {
				// (the slot is one number for the whole game, so it is set each time)
				Game.SetClassProperty(give.unit, "WEAPONSECTION", give.slot);
				Game.SetClassProperty(give.unit, "WeaponName", gun.name);
				Log.print(id + ": " + give.unit + " slot " + give.slot + " now has " + gun.name);
			}
		}
	}

	/** Reads a file of the mod, if it is there. **/
	function read(file:String):Bool {
		if (Game.ScriptCB_IsFileExist(file) == 0) {
			Log.print(id + ": " + file + " is missing, its guns are not loaded");
			return false;
		}
		Game.ReadDataFile(file);
		return true;
	}

	/** Runs in the build: tells it what to write. **/
	function describe(say:haxe.Constraints.Function):Void {
		function tell(kind:String, fields:Array<String>)
			untyped __lua__("{0}({1}, unpack(BF2HX_list({2})))", say, kind, fields);
		tell("scriptmod", [id, options.title ?? id, options.version ?? "0.1"]);
		for (tweak in tweaks)
			for (v in tweak.values)
				tell("unitset", [tweak.file, tweak.unit, v.property, v.value]);
		for (rule in lineups)
			tell("lineup", [rule.file, rule.faction, rule.banks.join(" "), [for (slot in LINEUP_SLOTS) if (Reflect.field(rule.spec, slot) != null) slot + "=" + Reflect.field(rule.spec, slot)].concat([for (u in (rule.spec.more ?? [])) "more=" + u]).concat([for (s in (rule.spec.swap ?? [])) "swap=" + s.from + ">" + s.to]).concat([for (b in (rule.spec.except ?? [])) "except=" + b]).join(" "), [for (n in rule.requires) n.file + "|" + n.units.join(",")].join(";")]);
		for (pack in packs) tell("pack", [pack.file, pack.parents]);
		for (c in classes) {
			tell("class", [c.file, c.kind, c.name, c.parent, c.label]);
			for (v in c.values) tell("cset", [c.file, c.name, v.k, Std.string(v.v)]);
		}
		for (gun in guns) {
			tell("gun", [gun.name, gun.file, gun.parent, gun.spec.label ?? ""]);
			for (property => value in gun.weaponValues())
				tell("set", [gun.name, "weapon", property, Std.string(value)]);
			for (property => value in gun.ordnanceValues())
				tell("set", [gun.name, "ordnance", property, Std.string(value)]);
			for (give in gun.gives)
				tell("give", [gun.name, give.unit, Std.string(give.slot)]);
		}
	}
}

/** One value of a class: `prop("MaxHealth", 450)`. **/
inline function prop(k:String, v:Any):Prop
	return {k: k, v: v};

typedef Prop = {final k:String; final v:Any;}

typedef Pack = {final file:String; final parents:String;}

typedef NewClass = {
	final file:String;
	final kind:String;
	final name:String;
	final parent:String;
	final values:Array<Prop>;
	final label:String;
}

/** The slots of a mission's `SetupTeams` that a lineup can change. **/
final LINEUP_SLOTS = ["soldier", "assault", "engineer", "sniper", "officer", "special"];

typedef Lineup = {
	final file:String;
	final faction:String;
	final banks:Array<String>;
	final spec:LineupSpec<String>;
	final requires:Array<Needs>;
}

/** Units of a side file that a match has to have read. **/
typedef Needs = {
	final file:String;
	final units:Array<String>;
}

/** What a lineup puts in place of the mission's class, by slot, and the rows it adds after the others. **/
typedef LineupSpec<U> = {
	final ?soldier:U;
	final ?assault:U;
	final ?engineer:U;
	final ?sniper:U;
	final ?officer:U;
	final ?special:U;

	/** More rows (1 to 2 bots each) on the spawn screen. **/
	final ?more:Array<U>;

	/** Rows the mission adds itself, with another class in them: `swapRow(BfxSides.cis, BfxCis.cis_inf_recon, MyUnits.spy)`. **/
	final ?swap:Array<RowSwap>;

	/** Sound banks (maps) that stay as they are. **/
	final ?except:Array<String>;
}

typedef RowSwap = {
	final file:String;
	final from:String;
	final to:String;
}

/** `to` in the row where a mission puts `from`, a class of `file`. Nothing happens where the mission did not read `from`. **/
inline function swapRow<U, P, W>(file:SideFile<U, P, W>, from:U, to:String):RowSwap
	return {file: file, from: cast from, to: to};

typedef ScriptModOptions = {
	/** Names the release zip, together with the version. **/
	var ?title:String;

	var ?version:String;
}

typedef UnitTweak = {
	final file:String;
	final unit:String;
	final values:Array<{property:String, value:String}>;
}

/** New values for a unit class. Leave out what stays. **/
typedef UnitSpec = {
	/** `MaxHealth` **/
	final ?health:Float;

	/** `MaxSpeed`, meters per second (stock soldiers 7.0). **/
	final ?speed:Float;

	final ?strafeSpeed:Float;
	final ?acceleration:Float;

	/** `JumpHeight`, meters (stock 1.78). **/
	final ?jumpHeight:Float;

	/** `EnergyBar` **/
	final ?energy:Float;

	/** Any other single-valued property, with the ODF's name: `["JumpForwardSpeedFactor" => 1.5]`. **/
	final ?properties:Map<String, PropertyValue>;
}

/** What is different about a new weapon. Everything else is the parent's. **/
typedef GunSpec = {
	/** Short, for the class name `<mod id>_<name>`, which has to be new. **/
	final name:String;

	/** The weapon's name in menus. Without one the menus show the class name. **/
	final ?label:String;

	/** Damage of a hit up close. Far away it is `damageFar`, or this too. **/
	final ?damage:Float;

	final ?damageFar:Float;

	/** Shots before a reload. **/
	final ?clip:Int;

	final ?reloadTime:Float;

	/** Seconds between shots. **/
	final ?shotDelay:Float;

	/** Any other values of the weapon, with the names of the ODF files: `["MaxRange" => 100]`.
		`tools/weapons.py show` lists a weapon's. **/
	final ?weapon:Map<String, PropertyValue>;

	/** The same for the shot it fires (a copy of the parent's), where the damage is. **/
	final ?ordnance:Map<String, PropertyValue>;
}

/** A new weapon of a `ScriptMod`, made with `ScriptMod.gun`. `U` is the class of unit of its side file. **/
@:allow(bf2lib.ScriptMod)
class Gun<U> {
	/** The class name. **/
	public final name:String;

	final file:String;
	final parent:String;
	final spec:GunSpec;
	final gives:Array<{unit:String, slot:Int}> = [];

	function new(name:String, file:String, parent:String, spec:GunSpec) {
		this.name = name;
		this.file = file;
		this.parent = parent;
		this.spec = spec;
	}

	/** Gives every soldier of this class the weapon, in slot 1 (the main one) or another. A unit that
		a match does not read from the side file does not get it. **/
	public function giveTo(unit:U, slot = 1):Gun<U> {
		gives.push({unit: cast unit, slot: slot});
		return this;
	}

	function weaponValues():Map<String, PropertyValue> {
		final out = new Map<String, PropertyValue>();
		if (spec.clip != null) out["RoundsPerClip"] = spec.clip;
		if (spec.reloadTime != null) out["ReloadTime"] = spec.reloadTime;
		if (spec.shotDelay != null) out["ShotDelay"] = spec.shotDelay;
		for (property => value in spec.weapon ?? new Map())
			out[property] = value;
		return out;
	}

	function ordnanceValues():Map<String, PropertyValue> {
		final out = new Map<String, PropertyValue>();
		if (spec.damage != null) out["MaxDamage"] = spec.damage;
		final far = spec.damageFar ?? spec.damage;
		if (far != null) out["DamageFinalDamage"] = far;
		for (property => value in spec.ordnance ?? new Map())
			out[property] = value;
		return out;
	}
}

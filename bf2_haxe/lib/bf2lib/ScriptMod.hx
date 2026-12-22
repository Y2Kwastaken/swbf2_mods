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
	final packs:Array<Pack> = [];
	final classes:Array<NewClass> = [];
	final patches:Array<MissionPatchEntry> = [];
	final announcements:Array<{name:String, files:Array<String>}> = [];

	/** `id` is the mod's name for files and classes: letters, digits and `_`, short, and nobody else's. **/
	public function new(id:String, ?options:ScriptModOptions) {
		this.id = id;
		this.options = options ?? {};
		Hooks.mod = id; // (before anything is hooked)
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
		the mod is built. `parents` is the side file whose classes they are made from. Give it as `file` to those, and to
		`patchMission`'s `packs` to have a mission read it; `U` is the names of its units. **/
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

	/** Changes what a mission of another mod names, in the compiled script of its `mission.lvl`. The build does it, not the game:
		it takes the mod's file from the game folder (`addon`, such as `"BFX"`), changes the mission, and writes the file with the
		change made; the installer keeps the original and puts this one in its place. So a mission is changed where it knows its
		map, and nothing in a match has to guess.

		What `spec` says is done to the mission's calls, which have to be plain (a global, and constants for its arguments):
		`swap` puts another class where the mission names one (in `SetupTeams` and `AddUnitClass`, not in the `ReadDataFile` of `file`,
		which has to go on reading the old one); `read` adds classes of `file` to its read; `packs` are files of this mod that are
		read straight after it (one with only pictures can go after any file, to repaint what that file holds). The build stops when the mission does not name what `swap` says, or has not read what a pack is made from. **/
	public function patchMission<U, P, W>(addon:String, mission:String, file:SideFile<U, P, W>, spec:MissionPatch<U>):Void
		patches.push({addon: addon, mission: mission, file: file, swap: spec.swap ?? [], read: [for (u in (spec.read ?? [])) (cast u : String)],
			packs: [for (p in (spec.packs ?? [])) (cast p : String)]});

	/** Says to the missions and mods that come later that this one is installed and working: when a match starts, the global
		`name` is a table with this mod's `version`. It is only set when every file in `files` is there, so a mod that uses another
		one's classes asks `name` and not the disk. **/
	public function announce(name:String, ?files:Array<String>):Void {
		announcements.push({name: name, files: files ?? []});
		if ((untyped __lua__("(rawget(_G, 'BF2HX_DESCRIBING') ~= nil)") : Bool)) return;
		for (file in files ?? [])
			if (Game.ScriptCB_IsFileExist(file) == 0) {
				Log.print(id + ": " + file + " is missing, so " + name + " is not set");
				return;
			}
		final marker = LuaTools.plain({version: options.version ?? "0.1", id: id});
		untyped __lua__("rawset(_G, {0}, {1})", name, marker);
		Log.print(id + ": " + name + " is set");
	}

	/** Room for more units with swords than a mission has asked for. A mod that adds one to a mission of the game or of another mod
		needs this: without the room the game crashes (`Pools`). **/
	public function roomForCombos():Void
		if (!(untyped __lua__("(rawget(_G, 'BF2HX_DESCRIBING') ~= nil)") : Bool)) Pools.atLeastCombos();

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
		for (p in patches)
			tell("patch", [p.addon, p.mission, p.file, [for (w in p.swap) w.from + ">" + w.to].join(" "), p.read.join(" "), p.packs.join(" ")]);
		for (a in announcements) tell("announce", [a.name, a.files.join(" ")]);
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

/** What a mission of another mod gets (`ScriptMod.patchMission`). Leave out what stays. **/
typedef MissionPatch<U> = {
	/** Another class where the mission names `from`: `swapUnit(BfxSides.cis, BfxCis.cis_inf_recon, MyUnits.spy)`. **/
	final ?swap:Array<UnitSwap>;

	/** More classes of the side file for the mission to read. **/
	final ?read:Array<U>;

	/** Side files of this mod (`pack`) to read straight after it. **/
	final ?packs:Array<SideFile<Dynamic, Dynamic, Dynamic>>;
}

typedef UnitSwap = {
	final from:String;
	final to:String;
}

typedef MissionPatchEntry = {
	final addon:String;
	final mission:String;
	final file:String;
	final swap:Array<UnitSwap>;
	final read:Array<String>;
	final packs:Array<String>;
}

/** `to` where a mission names `from`, a class of `file`. **/
inline function swapUnit<U, P, W>(file:SideFile<U, P, W>, from:U, to:String):UnitSwap
	return {from: cast from, to: to};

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
		`bf2 show class` lists a weapon's. **/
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

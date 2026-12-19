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

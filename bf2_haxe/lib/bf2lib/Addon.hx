package bf2lib;

import bf2lib.Types;

/**
	An addon: one folder in GameData/addon. Make it in `main`, then give it its maps:

		final addon = new Addon("ABX", {title: "My Addon", version: "0.1"});

		addon.addMap("ABC", "My Map", "What the menu says about it.")
			.mission(CloneWars, Conquest, new MyCloneWars())
			.mission(CivilWar, Conquest, new MyCivilWar());

	From this the build writes the addon's menu script (addme.script), its missions
	(mission.lvl) and its texts (core.lvl). The map above gets ABCc_con and ABCg_con.
**/
class Addon {
	final folder:String;
	final options:AddonOptions;
	final maps:Array<AddonMap> = [];
	final texts:Array<{key:String, text:String}> = [];
	final later:Array<String> = [];
	final baked:Array<{file:String, look:String}> = [];
	final moved:Array<{file:String, object:String, to:String}> = [];
	final replaced:Array<{side:String, vehicle:String, by:String}> = [];

	/** `folder` is the addon's name in GameData/addon. Folders load in alphabetical order:
		to extend another addon's map it has to come after that one. **/
	public function new(folder:String, ?options:AddonOptions) {
		this.folder = folder;
		this.options = options ?? {};
		// what the game and the build call; everything else stays inside this script
		final start = start;
		final describe = describe;
		untyped __lua__("_G.BF2HX_start = {0}", (mission:String) -> start(mission));
		untyped __lua__("_G.BF2HX_describe = {0}", (say:haxe.Constraints.Function) -> describe(say));
	}

	/** A new map in the menu. `id` is 3 or 4 letters or digits that no other map uses. **/
	public function addMap(id:String, name:String, ?description:String):AddonMap {
		final map = new AddonMap(id, name, description ?? name);
		maps.push(map);
		return map;
	}

	/** More eras and modes for a map that the game or a needed addon already has. **/
	public function extendMap(id:String):AddonMap {
		final map = new AddonMap(id, null, null);
		maps.push(map);
		return map;
	}

	/** A text of your own, for `Game.ShowMessageText("my.text")` and the like. **/
	public function text(key:String, text:String):Void
		texts.push({key: key, text: text});

	/** Where a copied map (`copyFrom`) names this vehicle for that side, the build writes another one. **/
	public function replaceVehicle(side:Faction, vehicle:String, by:String):Void
		replaced.push({side: side, vehicle: vehicle, by: by});

	/** The build puts an object of a copied map (`file` as the mission reads it) in another place; it faces the way it did. For a command post
		it has to be this: one moved by `Game.SetEntityMatrix` leaves its hologram behind. **/
	public function moveObject(file:String, object:String, x:Float, y:Float, z:Float):Void
		moved.push({file: file, object: object, to: '$x $y $z'});

	/** Gives a copied map (`file` as the mission reads it, such as "MNF/MNF.lvl") the look of a stock one: the game's textures, light worked
		out ahead, objects from the game's maps, and no surfaces that flicker. `look` is a settings file of the project; see bf2/internal/bake. **/
	public function bake(file:String, look:String):Void baked.push({file: file, look: look});

	/** The game's own text for this key is not put in the addon's text, so a mission can read
		another one first. **/
	function laterText(key:String):Void later.push(key);

	/** Runs in the game: the small script of each mission calls this. **/
	function start(name:String):Void {
		for (map in maps)
			for (entry in map.missions)
				if (map.id + entry.era + "_" + entry.mode == name) {
					final mission = entry.mission;
					// (plain functions: the game calls these two globals itself)
					final init = () -> {
						prepare(mission);
						mission.init();
					};
					final postLoad = () -> mission.postLoad();
					untyped __lua__("_G.ScriptInit = {0}", init);
					untyped __lua__("_G.ScriptPostLoad = {0}", postLoad);
					return;
				}
		throw 'no mission called $name';
	}

	/** Runs before a mission's `init`. **/
	function prepare(mission:Mission):Void {}

	/** Runs in the build: tells it what to write. **/
	function describe(say:haxe.Constraints.Function):Void {
		function tell(kind:String, a:String, ?b:String, ?c:String)
			untyped __lua__("{0}({1}, {2}, {3}, {4})", say, kind, a, b, c);
		tell("addon", folder, options.title, options.version);
		for (need in options.needs ?? [])
			tell("need", need);
		for (map in maps) {
			tell("map", map.id, map.name, map.description);
			if (map.rgb != null)
				tell("color", '${map.rgb.red}', '${map.rgb.green}', '${map.rgb.blue}');
			for (e in map.eras)
				tell("era", e.era, e.name, e.icon);
			for (entry in map.missions)
				tell("mission", entry.era, entry.mode, entry.mission.needs().join(" "));
		}
		for (folder in options.copyFrom ?? [])
			tell("copy", folder);
		for (t in texts)
			tell("text", t.key, t.text);
		for (r in replaced)
			tell("replace", r.side, r.vehicle, r.by);
		for (m in moved)
			tell("move", m.file, m.object, m.to);
		for (b in baked)
			tell("bake", b.file, b.look);
		for (key in later)
			tell("later", key);
	}
}

typedef AddonOptions = {
	/** Other addons whose files you read. Without them the maps stay out of the menu. **/
	var ?needs:Array<String>;

	/** Folders with other mods' files, seen from the project. What missions read with `AddonFiles.own`
		is copied from the first of these that has it, without layers nobody reads. **/
	var ?copyFrom:Array<String>;

	/** Names the release zip, together with the version. **/
	var ?title:String;

	var ?version:String;
}

/** A map in the menu and its missions. **/
@:allow(bf2lib.Addon)
class AddonMap {
	final id:String;
	final name:Null<String>;
	final description:Null<String>;
	var rgb:Null<Color> = null;
	final missions:Array<{era:Era, mode:Mode, mission:Mission}> = [];
	final eras:Array<{era:Era, name:String, icon:Null<String>}> = [];

	function new(id:String, name:Null<String>, description:Null<String>) {
		this.id = id;
		this.name = name;
		this.description = description;
	}

	/** Adds one era and mode to the map. **/
	public function mission(era:Era, mode:Mode, mission:Mission):AddonMap {
		missions.push({era: era, mode: mode, mission: mission});
		return this;
	}

	/** What the menu calls an era on this map, for one that is not the game's: `.eraName(Era.named("m"), "Death Watch")`. `icon` is a
		texture that the menus have, such as "rep_icon". Also for a map that is in the list already (`extendMap`): the names other mods gave its eras stay. Part of the 1.3 patch. **/
	public function eraName(era:Era, name:String, ?icon:String):AddonMap {
		eras.push({era: era, name: name, icon: icon});
		return this;
	}

	/** Sets the in menu color of the map. **/
	public function color(color:Color):AddonMap {
		this.rgb = color;
		return this;
	}
}

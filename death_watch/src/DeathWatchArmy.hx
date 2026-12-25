import bf2lib.Addon;
import bf2lib.AddonFiles;
import bf2lib.Army;
import bf2lib.Types;
import bfxlib.BfxArmies;
import bfxlib.names.BfxSides;

/** The units in assets/dw/odf. **/
enum abstract DeathWatchUnit(String) to String {
	/** The hero, with the darksaber. **/
	var rep_inf_cw_vizsla;
	var rep_inf_cw_trooper;
	var rep_inf_cw_heavy;
	var rep_inf_cw_sniper;
	/** The engineer. **/
	var rep_inf_cw_pilot;
	var rep_inf_cw_captain;
	var rep_inf_cw_bokatan;
	/** Jetpack and two pistols. **/
	var rep_inf_cw_niteowl;
	/** Bombs, a cloak and a silenced pistol. **/
	var rep_inf_cw_saboteur;
	/** The elite: health and shield of a Republic Commando, and everything on the wrists. **/
	var rep_inf_cw_commando;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}

class DeathWatchArmy {
	/** The logo as a picture (assets/menu). As a model it is assets/logo. **/
	public static inline final ICON = "dwt_icon";

	/** Nine classes, as many as BFX's armies have. **/
	public static function deathWatch():Army return {
		faction: CIS,
		load: () -> {
			// The Saboteur's cloak and bombs are this clone's. Not every clone army has it (the 501st), and without them the game stops
			BfxSides.rep.load([rep_inf_ep3_recon]);
			AddonFiles.own.read("sound/dw.lvl"); // assets/sound: the darksaber, and what the voices are for
			AddonFiles.own.openStream("sound/dw_voices.lvl", "dwt_vo"); // (played from the file: in memory they are too big, and the game drops them all)
			AddonFiles.own.read("SIDE/dw.lvl"); // assets/dw
			// The weapons' icons. The HUD has a place and a size for each model it knows, and draws others huge: so these have names that it
			// knows, of weapons that are not on this map (HUDTag in the .odf files)
			AddonFiles.own.read("SIDE/icons.lvl"); // assets/icons
			AddonFiles.own.read("menu.lvl"); // assets/menu
		},
		soldier: DeathWatchUnit.rep_inf_cw_trooper,
		assault: DeathWatchUnit.rep_inf_cw_heavy,
		engineer: DeathWatchUnit.rep_inf_cw_pilot,
		sniper: DeathWatchUnit.rep_inf_cw_sniper,
		officer: DeathWatchUnit.rep_inf_cw_captain,
		special: DeathWatchUnit.rep_inf_cw_niteowl,
		// (the last one is the commander: there is only one Bo-Katan)
		extra: BfxArmies.elites(DeathWatchUnit.rep_inf_cw_saboteur, DeathWatchUnit.rep_inf_cw_commando, DeathWatchUnit.rep_inf_cw_bokatan),
		hero: DeathWatchUnit.rep_inf_cw_vizsla,
	};

	/** What the game calls the units and their weapons. **/
	public static function names(addon:Addon):Void {
		for (key => name in [
			"entity.rep.inf_cw_trooper" => "Death Watch Trooper",
			"entity.rep.inf_cw_heavy" => "Death Watch Heavy",
			"entity.rep.inf_cw_pilot" => "Death Watch Engineer",
			"entity.rep.inf_cw_sniper" => "Death Watch Sniper",
			"entity.rep.inf_cw_captain" => "Death Watch Captain",
			"entity.rep.inf_cw_niteowl" => "Nite Owl",
			"entity.rep.inf_cw_saboteur" => "Death Watch Saboteur",
			"entity.rep.inf_cw_commando" => "Death Watch Commando",
			"entity.rep.inf_cw_bokatan" => "Bo-Katan Kryze",
			"entity.rep.inf_cw_vizsla" => "Pre Vizsla",
			"weapons.rep.weap.blasterrifle_B" => "Blaster Rifle",
			"weapons.rep.weap.pistol_A" => "Blaster Pistol",
			"weapons.rep.weap.pistol_bo" => "Twin Blaster Pistols",
			"weapons.rep.weap.sniperrifle_A" => "Sniper Rifle",
			"weapons.rep.weap.rocketlauncher" => "Rocket Launcher",
			"weapons.dwt.weap.inf_wrist_grenade" => "Wrist Grenade",
			"weapons.dwt.weap.inf_trooper_grenade" => "Wrist Grenade",
			"weapons.rep.weap.darksaber" => "Darksaber",
			"weapons.dwt.weap.whack" => "Melee",
			"weapons.dwt.weap.inf_mine_dispenser" => "Mines",
			"weapons.dwt.weap.wrist_flamethrower" => "Wrist Flamethrower",
			"weapons.dwt.weap.hero_flamethrower" => "Wrist Flamethrower",
			"weapons.dwt.weap.inf_heavyrifle" => "Heavy Blaster Rifle",
			"weapons.dwt.weap.inf_heavylauncher" => "Heavy Rocket Launcher",
			"weapons.dwt.weap.inf_pistols" => "Twin Blaster Pistols",
			"weapons.dwt.weap.inf_silenced" => "Silenced Pistol",
			"weapons.dwt.weap.inf_wrist_rocket" => "Wrist Rocket",
			"weapons.dwt.weap.hero_wrist_rocket" => "Wrist Rocket",
			"weapons.dwt.weap.inf_wrist_dart" => "Poison Dart",
			"weapons.dwt.weap.inf_sniper_dart" => "Poison Dart",
			"weapons.dwt.weap.inf_fusioncutter" => "Fusion Cutter",
			"weapons.dwt.weap.inf_buff_damage" => "Battle Fury",
			"weapons.dwt.weap.inf_buff_defense" => "Beskar Resolve",
		])
			addon.text(key, name);
	}
}

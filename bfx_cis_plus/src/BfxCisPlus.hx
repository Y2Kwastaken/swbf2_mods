import bf2lib.ModInfo;
import bf2lib.ScriptMod;
import bf2lib.Types;
import bfxlib.names.BfxCis;
import bfxlib.names.BfxCisWeapons;
import bfxlib.CisPlus;
import bfxlib.names.BfxSides;

/** BFX CIS Plus: the Separatists of Battlefront Extreme 2.2, on a level with the other armies (research/bfx-cis.md). **/
class BfxCisPlus {
	static function main() {
		final mod = new ScriptMod("bfx_cis_plus", {title: "BFX CIS Plus", version: ModInfo.version()});
		mod.roomForCombos(); // (the BX Captain has a sword. Mustafar crashed when Darth Maul came: BFX gives that mission no room at all)
		stats(mod);
		guns(mod);
		droideka(mod);
		final bx = bxUnits(mod);
		missions(mod, bx);
		paints(mod);
		// the mods that use these droids (BFX for Dark Times, Conversion Lite) ask for this: `bfxlib.CisPlus`
		mod.announce(CisPlus.MARKER, [bx]);
	}

	/** BFX gave the clones 30% more health than the stock game and took 12% to 36% from the droids. This closes most of that: a
		clone (520) falls to one hit less than it did, and a droid stands one or two more. Not all of it: a droid is no clone. **/
	static function stats(mod:ScriptMod) {
		for (droid in [BfxCis.cis_inf_rifleman, BfxCis.cis_inf_engineer, BfxCis.cis_inf_pilot, BfxCis.cis_inf_sniper])
			mod.unit(BfxSides.cis, droid, {health: 450, strafeSpeed: 6.5, jumpHeight: 1.2});
		mod.unit(BfxSides.cis, BfxCis.cis_inf_rocketeer, {health: 500, strafeSpeed: 6.5, jumpHeight: 1.2});
		mod.unit(BfxSides.cis, BfxCis.cis_inf_commander, {health: 600, strafeSpeed: 6.5, jumpHeight: 1.2}); // has to outlive its own buff
		// the clones' stealth troopers have 520 health and jump 1.38
		for (recon in [BfxCis.cis_inf_recon, BfxCis.cis_inf_recon_alt])
			mod.unit(BfxSides.cis, recon, {health: 500, strafeSpeed: 6.5, jumpHeight: 1.38});
		mod.unit(BfxSides.cis, BfxCis.cis_inf_nem_sniper, {health: 450});
		// the answer to the jet trooper: it has a jetpack already, so this is the jump off the ground
		mod.unit(BfxSides.cis, BfxCis.cis_inf_airdroid, {health: 450, strafeSpeed: 6.5, jumpHeight: 4.0});
		// the Droid Marine is a Super Battle Droid in all but name: a faster one, for the same points
		mod.unit(BfxSides.cis, BfxCis.cis_inf_marine, {speed: 6.5, strafeSpeed: 5.5, properties: ["PointsToUnlock" => 8]});
	}

	static function guns(mod:ScriptMod) {
		// 5 hits for a clone instead of 6 (it was 100 / 80, the same as the clones' own)
		mod.gun(BfxSides.cis, BfxCisWeapons.cis_weap_E_5_Blaster_Carbine, {name: "e5", label: "E-5 Blaster Carbine", damage: 110, damageFar: 88})
			.giveTo(BfxCis.cis_inf_rifleman, 1);

		// BFX's E-5s is a repeater: three shots of 150 do not kill a clone. This is what the other three armies have
		final sniper = mod.gun(BfxSides.cis, BfxCisWeapons.cis_weap_E_5s_Repeating_Rifle, {
			name: "e5s",
			label: "E-5s Sniper Rifle",
			damage: 650,
			clip: 8,
			reloadTime: 2.0,
			shotDelay: 0.8,
			weapon: [
				"TriggerSingle" => 1, "SalvoCount" => 1, "SalvoDelay" => 0.0, "ZoomMax" => 16.0, "ZoomRate" => 4.0, "YawSpread" => 0.0, "PitchSpread" => 0.0,
				"KickStrength" => 2.0, "SpreadPerShot" => 1.1, "SpreadRecoverRate" => 4.8, "SpreadThreshold" => 1.6, "SpreadLimit" => 6.0,
			],
			ordnance: ["Velocity" => 2000.0, "LifeSpan" => 0.225],
		});
		sniper.giveTo(BfxCis.cis_inf_sniper, 1);
		sniper.giveTo(BfxCis.cis_inf_nem_sniper, 1);

		// BFX gave the clones' stealth troopers a silenced mode (500 damage, no bolt to see), and the droids' only the cloak. This is
		// the droids' own, in place of the 60-damage pistol: it kills a clone (520) in one shot, and overheats after a few
		final silenced = mod.gun(BfxSides.cis, BfxCisWeapons.cis_weap_SE_9_Blaster_Pistol, {
			name: "silenced",
			label: "Silenced SE-9",
			damage: 525,
			shotDelay: 0.8,
			weapon: [
				"HeatPerShot" => 0.4, "HeatRecoverRate" => 0.2, "YawSpread" => 0.2, "PitchSpread" => 0.2, "ZoomMax" => 4.0, "OptimalRange" => 32.0, "MaxRange" => 64.0,
				"MuzzleFlash" => "0", "FlashColor" => "0 0 0 0", "FlashLength" => 0.0, "FlashLightColor" => "0 0 0 0", "FlashLightRadius" => 0.0, "FlashLightDuration" => 0.0,
			],
			ordnance: [
				"Velocity" => 2000.0, "LaserTexture" => "0", "LaserGlowColor" => "0 0 0 0", "LightColor" => "0 0 0 0", "LaserLength" => 0.0, "LaserWidth" => 0.0,
				"GlowLength" => 0.0, "BlurLength" => 0.0, "LightRadius" => 0.0,
			],
		});
		silenced.giveTo(BfxCis.cis_inf_recon, 2);
		silenced.giveTo(BfxCis.cis_inf_recon_alt, 2);
	}

	/** Who the droids field on which of BFX's maps (research/bfx-cis.md). These are changes to BFX's own missions, made when
		the mod is built: each mission knows its map, so there is nothing to guess in a match. Every change puts another class in a row
		that is there already: no mission has more than nine. The maps of BFX for Dark Times and Conversion Lite choose in their own
		code (`BfxArmies.droids`). **/
	static function missions(mod:ScriptMod, bx:SideFile<BxUnits, NoUnits, NoUnits>) {
		// The BX droids are special, so only these maps have them: the BX Commando in the Shadow Droid's row, the BX Captain in the
		// MagnaGuard's. The other maps keep their army.
		final commando = ["cor1", "hot1", "mus1", "myg1", "pol1", "tan1", "uta1"]; // about half of the Shadow Droid's 13 maps
		final captain = ["cor1", "dea1", "kam1", "tan1", "tat2", "tat3", "uta1", "yav1"];
		// the Galactic Marine maps: the Droid Marine, which no map uses, for the Super Battle Droid
		final marine = ["hot1", "myg1", "pol1"];
		for (map in ["cor1", "dag1", "dea1", "end1", "fel1", "geo1", "hot1", "kam1", "kas2", "mus1", "myg1", "nab2", "pol1", "tan1", "tat2", "tat3", "uta1", "yav1"]) {
			final swap:Array<UnitSwap> = [];
			final read:Array<BfxCis> = [];
			if (commando.contains(map)) swap.push(swapUnit(BfxSides.cis, BfxCis.cis_inf_recon, BxUnits.cis_inf_bx_commando));
			if (captain.contains(map)) swap.push(swapUnit(BfxSides.cis, BfxCis.cis_inf_magnaguard, BxUnits.cis_inf_bx_captain));
			final plus = swap.length > 0;
			if (marine.contains(map)) {
				swap.push(swapUnit(BfxSides.cis, BfxCis.cis_inf_officer, BfxCis.cis_inf_marine));
				read.push(BfxCis.cis_inf_marine);
			}
			// Hoth's engineer is a Pilot Droid: a leftover, and the weakest class there is
			if (map == "hot1") {
				swap.push(swapUnit(BfxSides.cis, BfxCis.cis_inf_pilot, BfxCis.cis_inf_engineer));
				read.push(BfxCis.cis_inf_engineer);
			}
			if (swap.length > 0) mod.patchMission("BFX", map + "a_con", BfxSides.cis, {swap: swap, read: read, packs: plus ? [bx] : []});
		}
	}

	/** Droids painted for the map, as BFX does it for its clones: only pictures, read over the ones of `cis.lvl` (the last one read is used), so
		the classes, models and guns stay as they are. The colors that tell the classes apart stay too: green for the engineer, yellow for the
		commander, orange for the Aerial Battle Droid. The other maps keep BFX's paint. Pictures: `assets/<paint>/textures/`. **/
	static function paints(mod:ScriptMod) {
		final snow:SideFile<NoUnits, NoUnits, NoUnits> = mod.pack("snow", BfxSides.cis);
		final jungle:SideFile<NoUnits, NoUnits, NoUnits> = mod.pack("jungle", BfxSides.cis);
		final volcanic:SideFile<NoUnits, NoUnits, NoUnits> = mod.pack("volcanic", BfxSides.cis);
		// (not the Battle Droid: BFX has a red one for this map, and these match it)
		final geonosis:SideFile<NoUnits, NoUnits, NoUnits> = mod.pack("geonosis", BfxSides.cis);

		mod.patchMission("BFX", "myg1a_con", BfxSides.cis, {packs: [snow]});
		for (map in ["dag1", "end1", "fel1", "yav1"]) mod.patchMission("BFX", map + "a_con", BfxSides.cis, {packs: [jungle]});
		mod.patchMission("BFX", "geo1a_con", BfxSides.cis, {packs: [geonosis]});
		// these read a paint of BFX's own from jungle.lvl, after cis.lvl: ours has to come after that
		mod.patchMission("BFX", "hot1a_con", BfxSides.jungle, {packs: [snow]});
		mod.patchMission("BFX", "kas2a_con", BfxSides.jungle, {packs: [jungle]});
		mod.patchMission("BFX", "mus1a_con", BfxSides.jungle, {packs: [volcanic]});
	}

	/** The BX droids: a commando with a burst rifle and a fast knife, and a captain with a carbine and a vibrosword. Models, textures and
		animations are the source files in `assets/bx/` (lifted from Battlefront Redux with `assets/bx.json`); everything else
		about them is here. The parents are BFX's own, so they play at BFX's scale. **/
	static function bxUnits(mod:ScriptMod) {
		final bx:SideFile<BxUnits, NoUnits, NoUnits> = mod.pack("bx", BfxSides.cis);
		final rifleSounds = [
			prop("ReloadSound", "com_weap_inf_reload_med"), prop("ChangeModeSound", "com_weap_inf_equip_med"),
			prop("FireEmptySound", "com_weap_inf_ammo_empty"), prop("WeaponChangeSound", "com_weap_inf_equip_med"),
			prop("JumpSound", "com_weap_inf_rifle_mvt_jump"), prop("LandSound", "com_weap_inf_rifle_mvt_land"),
			prop("RollSound", "com_weap_inf_rifle_mvt_roll"), prop("SquatSound", "com_weap_inf_rifle_mvt_squat")];

		// Bursts of three, as BFX's own E-5s fired them (0.1 s apart), for close and middle range: two bursts for a clone (520), or one
		// and a stab. Past 50 m the damage falls off: far away is for the droids with the E-5s sniper rifle.
		// (HUDTag: the HUD has a list of guns with the size of their picture. A gun that is not in it is drawn huge, so these two
		// use the place of a gun that is)
		mod.shot(bx, "cis_weap_inf_bx_burst_ord", "cis_weap_inf_sniper_rifle_ord", [
			prop("MaxDamage", 140), prop("DamageFinalDamage", 90), prop("Velocity", 500), prop("DamageTransitionDelay", 0.1), prop("DamageTransitionPeriod", 0.1)]);
		mod.weapon(bx, "cis_weap_inf_bx_burst", "com_weap_inf_sniper_rifle", [
			prop("GeometryName", "cis_weap_inf_bx_sniper_rifle"), prop("HighResGeometry", "cis_weap_inf_bx_sniper_rifle"), prop("HUDTag", "cis_weap_inf_sniperrifle"),
			prop("OrdnanceName", "cis_weap_inf_bx_burst_ord"), prop("FirePointName", "hp_fire"), prop("FireSound", "cis_weap_inf_sniper_rifle_fire"),
			prop("SalvoCount", 3), prop("SalvoDelay", 0.1), prop("ShotDelay", 0.35), prop("TriggerSingle", 0), prop("RoundsPerClip", 24), prop("ReloadTime", 1.75),
			prop("ZoomMax", 6.0), prop("KickStrength", 0.5), prop("YawSpread", 0.1), prop("PitchSpread", 0.1), prop("SpreadPerShot", 0.4), prop("SpreadLimit", 1.25),
			prop("MinRange", 0), prop("OptimalRange", 32), prop("MaxRange", 80),
			prop("FlashColor", "255 249 169 255"), prop("FlashLightColor", "255 249 169 175")].concat(rifleSounds), "BX Burst Rifle");
		// BFX's knife, faster: the stab lands after 0.3 s (0.5), the next can follow 0.3 s later (0.5), the heavy one charges for 0.5 s (0.8), and
		// both take less energy (20 and 60). The damage is BFX's, 350 and 800. The movement is 25 frames for 41, see "faster" in assets/bx.json
		mod.weapon(bx, "cis_weap_inf_bx_knife", "com_weap_melee_attack", [
			prop("InitialSalvoDelay", 0.3), prop("ShotDelay", 0.3), prop("ReloadTime", 0.2), prop("MaxPressedTime", 0.7),
			prop("OrdnanceName", "com_weap_melee_ord"), prop("EnergyDrain", 15.0), prop("NEXTCHARGE", 0.5),
			prop("OrdnanceName", "com_weap_melee_ord_high"), prop("EnergyDrain", 45.0)], "Knife");
		// (`kylan` is the model of the other droids' SE-9. The HUD draws the model with the tag's name, and the stock `cis_weap_inf_pistol` is only there with Jango Fett)
		mod.weapon(bx, "cis_weap_inf_bx_pistol", "cis_weap_SE-9_Blaster_Pistol", [
			prop("GeometryName", "cis_weap_inf_rg4d"), prop("HighResGeometry", "cis_weap_inf_rg4d"), prop("HUDTag", "kylan"), prop("ZoomMin", 2.0), prop("ZoomMax", 4.0), prop("ReloadTime", 1.25)], "RG-4D Blaster Pistol");

		mod.shot(bx, "cis_weap_inf_bx_carbine_ord", "cis_weap_inf_carbine_ord", [prop("MaxDamage", 130), prop("DamageFinalDamage", 110)]);
		mod.weapon(bx, "cis_weap_inf_bx_carbine", "cis_weap_E-5_Blaster_Carbine", [
			prop("GeometryName", "cis_weap_inf_rifle"), prop("HighResGeometry", "cis_1st_weap_inf_rifle"), prop("OrdnanceName", "cis_weap_inf_bx_carbine_ord")], "E-5 Blaster Carbine");
		// (no blade of light and no hum: the values of BFX's own vibroblades. `bxsword` is assets/bx/combos/bxsword.combo, with the damage)
		mod.weapon(bx, "cis_weap_inf_bx_sword", "com_weap_inf_lightsaber", [
			prop("GeometryName", "cis_weap_inf_sword"), prop("HighResGeometry", "cis_weap_inf_sword"), prop("ComboAnimationBank", "human_sabre melee bxsword"), prop("NumDamageEdges", 2), prop("FirePointName", "hp_effect"),
			prop("LightSaberLength", 0.2), prop("LightSaberWidth", 0.0), prop("LightSaberTexture", "clear"), prop("LightSaberTrailColor", "0 0 0 0"),
			prop("OnSound", "nosound"), prop("TurnOnSound", "nosound"), prop("TurnOffSound", "nosound")], "Vibrosword");

		final body = [
			prop("GeometryName", "cis_inf_droidcommando"), prop("GeometryLowRes", "cis_inf_droidcommando"),
			prop("SkeletonName", "BX"), prop("SkeletonLowRes", "BX"), prop("AnimationName", "BX"), prop("FirstPerson", "CIS\\cisbdrd;cis_1st_commando"),
			prop("MaxStrafeSpeed", 7.0), prop("JumpHeight", 2.2), prop("JumpForwardSpeedFactor", 1.0), prop("JumpStrafeSpeedFactor", 1.0)];
		mod.newUnit(bx, BxUnits.cis_inf_bx_commando, "cis_inf_default_rifleman", body.concat([
			prop("MaxHealth", 600), prop("PointsToUnlock", 16),
			prop("WEAPONSECTION", 1), prop("WeaponName", "cis_weap_inf_bx_burst"), prop("WeaponAmmo", 8),
			prop("WEAPONSECTION", 2), prop("WeaponName", "cis_weap_inf_bx_pistol"), prop("WeaponAmmo", 0),
			prop("WEAPONSECTION", 3), prop("WeaponName", "cis_weap_inf_thermaldetonator"), prop("WeaponAmmo", 2), prop("WeaponChannel", 1),
			prop("WEAPONSECTION", 4), prop("WeaponName", "cis_weap_inf_bx_knife"), prop("WeaponAmmo", 0), prop("WeaponChannel", 1)]), "BX Commando Droid");
		mod.newUnit(bx, BxUnits.cis_inf_bx_captain, "cis_inf_default_rifleman", body.concat([
			// health, shield and rifle are the Republic Commando's, for the same points
			prop("OverrideTexture", "bx_officer"), prop("MaxHealth", 800), prop("MaxShield", 400), prop("AddShield", 5), prop("MaxSpeed", 9.0), prop("PointsToUnlock", 20),
			// The order matters, the sword has to be last: the game gives a soldier's weapons their keys in this order, and after a sword the ones of
			// channel 1 get the reload key (BattlefrontII.exe 0x4dedd2). With the sword first the soldier would have the Jedi keys (0x61a388)
			prop("WEAPONSECTION", 1), prop("WeaponName", "cis_weap_inf_bx_carbine"), prop("WeaponAmmo", 8), prop("WeaponChannel", 0),
			prop("WEAPONSECTION", 2), prop("WeaponName", "cis_weap_inf_thermaldetonator"), prop("WeaponAmmo", 3), prop("WeaponChannel", 1),
			prop("WEAPONSECTION", 3), prop("WeaponName", "cis_weap_inf_debuff_poison"), prop("WeaponAmmo", 3), prop("WeaponChannel", 1),
			prop("WEAPONSECTION", 4), prop("WeaponName", "cis_weap_inf_bx_sword"), prop("WeaponAmmo", 0), prop("WeaponChannel", 0)]), "BX Captain");
		return bx;
	}

	/** BFX turned the droideka's machine gun into a scatter gun that cools slowly and roots it in place
		(research/bfx-cis.md). The gun gets back what the stock game had: shots that go where it
		aims, full-speed-ish movement, the stock cool-down, and a longer burst than either. The shield is made tougher on top. **/
	static function droideka(mod:ScriptMod) {
		mod.gun(BfxSides.cis, BfxCisWeapons.cis_weap_inf_repeater, {
			name: "repeater",
			label: "Repeating Blaster",
			damage: 130,
			damageFar: 110,
			weapon: [
				"YawSpread" => 0.6,
				"PitchSpread" => 0.6,
				"SpreadPerShot" => 0.3,
				"SpreadLimit" => 1.0,
				"HeatPerShot" => 0.065, // BFX 0.075, vanilla 0.09. Not 0.05: at 10 shots a second that is no more than it cools
				"HeatRecoverRate" => 0.5,
				"ThrustFactor" => 0.5,
			],
		}).giveTo(BfxCis.cis_inf_droideka, 1);

		// (the shield is a weapon of its own, in slot 2; if the droideka should stay rooted only by the gun,
		// take ThrustFactor out of here and test them one at a time)
		mod.gun(BfxSides.cis, BfxCisWeapons.cis_weap_walk_droideka_shield, {
			name: "shield",
			label: "Shield",
			weapon: [
				"MaxShield" => 3000,
				"AddShield" => -50, // 50 wearout per second
				"AddShieldOff" => 200,
				"ThrustFactor" => 0.5,
			],
		}).giveTo(BfxCis.cis_inf_droideka, 2);
	}
}

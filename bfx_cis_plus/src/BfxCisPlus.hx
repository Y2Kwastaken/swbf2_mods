import bf2lib.ScriptMod;
import bf2lib.Types;
import bfxlib.names.BfxCis;
import bfxlib.names.BfxCisWeapons;
import bfxlib.names.BfxSides;

/** The units of the mod's own file `bx` (see `bxUnits`). **/
enum abstract BxUnits(String) to String {
	/** BX Commando Droid **/
	var cis_inf_bx_commando;
	/** BX Captain **/
	var cis_inf_bx_captain;
}

/** BFX CIS Plus: the Separatists of Battlefront Extreme 2.2, on a level with the other armies (research/bfx-cis-*.md). **/
class BfxCisPlus {
	static function main() {
		final mod = new ScriptMod("bfx_cis_plus", {title: "BFX CIS Plus", version: "1.0"});
		stats(mod);
		guns(mod);
		droideka(mod);
		lineups(mod);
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

	/** Who the droids field on which map (research/bfx-cis-lineups.md). Matches are told apart by the sound bank their mission
		reads first, which is its planet. Every change puts another class in a row that is there: no mission has more than nine. **/
	static function lineups(mod:ScriptMod) {
		// the Galactic Marine maps: the Droid Marine, which no map uses, for the Super Battle Droid
		mod.lineup(BfxSides.cis, "cis", ["hot1cw", "myg1cw", "pol1cw"], {officer: BfxCis.cis_inf_marine});
		// Hoth's engineer is a Pilot Droid: a leftover, and the weakest class there is
		mod.lineup(BfxSides.cis, "cis", ["hot1cw"], {engineer: BfxCis.cis_inf_engineer});

		// The BX droids are special, so only these maps have them: the BX Commando in the Shadow Droid's row, the BX Captain in the
		// MagnaGuard's. `load:` is a map of an addon, by its loading screen; an addon's map that is not named keeps its army.
		final commando = ["cor1cw", "dea1cw", "fel1cw", "hot1cw", "kas2cw", "mus1cw", "myg1cw", "pol1cw", "tan1cw", "tat3cw", "uta1cw",
			"load:at5", "load:bs2", "load:esscreen", "load:ibn", // Conversion Lite: Kashyyyk Docks, Bespin Cloud City, Endar Spire, Ord Ibanna
			"load:ccrload", "load:nsdload"]; // Dark Times: Corellia, Nar Shaddaa
		final captain = ["cor1cw", "dea1cw", "kam1cw", "tan1cw", "tat2cw", "tat3cw", "uta1cw", "yav1cw",
			"load:bs2", "load:esscreen", "load:km1", "load:yv2", // Bespin Cloud City, Endar Spire, Kamino Tipoca City, Yavin Arena
			"load:balload", "load:nsdload"]; // Balmorra, Nar Shaddaa
		// The units are made from the rifleman, a sniper (there are two, each map has one) and the MagnaGuard: all have to be there.
		final bx = bxUnits(mod);
		for (sniper in [BfxCis.cis_inf_sniper, BfxCis.cis_inf_nem_sniper]) {
			final parents:Array<Needs> = [{file: BfxSides.cis, units: [BfxCis.cis_inf_rifleman, sniper, BfxCis.cis_inf_magnaguard]}];
			mod.lineup(bx, "cis", commando, {swap: [swapRow(BfxSides.cis, BfxCis.cis_inf_recon, BxUnits.cis_inf_bx_commando)]}, parents);
			mod.lineup(bx, "cis", captain, {swap: [swapRow(BfxSides.cis, BfxCis.cis_inf_magnaguard, BxUnits.cis_inf_bx_captain)]}, parents);
		}
	}

	/** The BX droids: a commando with a burst rifle and a fast knife, and a captain with a carbine and a vibrosword. Models, textures and
		animations are the source files in `assets/bx/` (lifted from Battlefront Redux by `assets/make_bx.py`); everything else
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
		// both take less energy (20 and 60). The damage is BFX's, 350 and 800. The movement is 25 frames for 41, see STABS in assets/make_bx.py
		mod.weapon(bx, "cis_weap_inf_bx_knife", "com_weap_melee_attack", [
			prop("InitialSalvoDelay", 0.3), prop("ShotDelay", 0.3), prop("ReloadTime", 0.2), prop("MaxPressedTime", 0.7),
			prop("OrdnanceName", "com_weap_melee_ord"), prop("EnergyDrain", 15.0), prop("NEXTCHARGE", 0.5),
			prop("OrdnanceName", "com_weap_melee_ord_high"), prop("EnergyDrain", 45.0)], "Knife");
		mod.weapon(bx, "cis_weap_inf_bx_pistol", "cis_weap_SE-9_Blaster_Pistol", [
			prop("GeometryName", "cis_weap_inf_rg4d"), prop("HighResGeometry", "cis_weap_inf_rg4d"), prop("HUDTag", "cis_weap_inf_pistol"), prop("ZoomMin", 2.0), prop("ZoomMax", 4.0), prop("ReloadTime", 1.25)], "RG-4D Blaster Pistol");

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
		(research/bfx-cis-droideka.md). The gun gets back what the stock game had: shots that go where it
		aims, full-speed-ish movement, the stock cool-down. The shield is made tougher on top. **/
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
				"HeatPerShot" => 0.09, // vanilla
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

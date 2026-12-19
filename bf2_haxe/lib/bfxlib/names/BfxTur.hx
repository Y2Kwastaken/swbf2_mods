package bfxlib.names;

import bf2lib.Types;

// Written by bf2_tools/gen_names.py
/** Units in SIDE\BFX\tur.lvl **/
enum abstract BfxTur(String) to String {
	/** Particle Cannon Turret **/
	var tur_bldg_all_recoilless;
	/** Beam Cannon Turret **/
	var tur_bldg_beam;
	var tur_bldg_built_beam;
	var tur_bldg_built_chaingun;
	/** Repeating Blaster Turret **/
	var tur_bldg_chaingun;
	/** Auto Turret **/
	var tur_bldg_chaingun_roof;
	/** Repeating Blaster Turret **/
	var tur_bldg_chaingun_tripod;
	/** Repeating Blaster Turret **/
	var tur_bldg_cis_chaingun;
	/** Proton Torpedo Turret **/
	var tur_bldg_cis_missile;
	/** LR1K Cannon **/
	var tur_bldg_geoturret;
	/** Remote Rocket Turret **/
	var tur_bldg_guided_rocket;
	/** Hoth Dish Turret **/
	var tur_bldg_hoth_dishturret;
	/** Hoth Defense Turret **/
	var tur_bldg_hoth_lasermortar;
	/** Beam Cannon Turret **/
	var tur_bldg_imp_beam;
	/** Laser Turret **/
	var tur_bldg_laser;
	/** Mortar Cannon Turret **/
	var tur_bldg_mortar;
	/** Particle Cannon Turret **/
	var tur_bldg_recoilless_fel_auto;
	/** Concussion Cannon Turret **/
	var tur_bldg_recoilless_kas;
	/** Particle Cannon Turret **/
	var tur_bldg_recoilless_lg;
	/** Particle Cannon Turret **/
	var tur_bldg_recoilless_md;
	/** Particle Cannon Turret **/
	var tur_bldg_recoilless_myg_auto;
	/** Particle Cannon Turret **/
	var tur_bldg_recoilless_nab_auto;
	/** Shock Rifle Turret **/
	var tur_bldg_rep_cannon;
	/** Beam Cannon Turret **/
	var tur_bldg_spa_all_beam;
	/** Shock Rifle Turret **/
	var tur_bldg_spa_all_cannon;
	/** Repeating Blaster Turret **/
	var tur_bldg_spa_all_chaingun;
	/** Remote Rocket Turret **/
	var tur_bldg_spa_all_guided_rocket;
	/** Particle Cannon Turret **/
	var tur_bldg_spa_all_recoilless;
	/** Beam Cannon Turret **/
	var tur_bldg_spa_cis_beam;
	/** Shock Rifle Turret **/
	var tur_bldg_spa_cis_cannon;
	/** Repeating Blaster Turret **/
	var tur_bldg_spa_cis_chaingun;
	/** Remote Rocket Turret **/
	var tur_bldg_spa_cis_guided_rocket;
	/** Particle Cannon Turret **/
	var tur_bldg_spa_cis_recoilless;
	var tur_bldg_spa_guided_rocket;
	/** Beam Cannon Turret **/
	var tur_bldg_spa_imp_beam;
	/** Shock Rifle Turret **/
	var tur_bldg_spa_imp_cannon;
	/** Repeating Blaster Turret **/
	var tur_bldg_spa_imp_chaingun;
	/** Remote Rocket Turret **/
	var tur_bldg_spa_imp_guided_rocket;
	/** Particle Cannon Turret **/
	var tur_bldg_spa_imp_recoilless;
	/** Beam Cannon Turret **/
	var tur_bldg_spa_rep_beam;
	/** Shock Rifle Turret **/
	var tur_bldg_spa_rep_cannon;
	/** Repeating Blaster Turret **/
	var tur_bldg_spa_rep_chaingun;
	/** Remote Rocket Turret **/
	var tur_bldg_spa_rep_guided_rocket;
	/** Particle Cannon Turret **/
	var tur_bldg_spa_rep_recoilless;
	var tur_bldg_tat_barge;
	/** Yavin Tower Turret **/
	var tur_bldg_tower;
	/** Laser Turret **/
	var tur_weap_built_gunturret;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);

	@:to inline function toProperty():PropertyValue return this;
}

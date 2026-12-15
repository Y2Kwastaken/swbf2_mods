package bf2.names;

import bf2.Types;

// Written by tools/gen_names.py
/** Classes in SIDE\BFX\tur.lvl **/
enum abstract BfxTur(String) to String {
	var tur_bldg_all_recoilless;
	var tur_bldg_beam;
	var tur_bldg_built_beam;
	var tur_bldg_built_chaingun;
	var tur_bldg_chaingun;
	var tur_bldg_chaingun_roof;
	var tur_bldg_chaingun_tripod;
	var tur_bldg_cis_chaingun;
	var tur_bldg_cis_missile;
	var tur_bldg_geoturret;
	var tur_bldg_guided_rocket;
	var tur_bldg_hoth_dishturret;
	var tur_bldg_hoth_lasermortar;
	var tur_bldg_imp_beam;
	var tur_bldg_laser;
	var tur_bldg_mortar;
	var tur_bldg_recoilless_fel_auto;
	var tur_bldg_recoilless_kas;
	var tur_bldg_recoilless_lg;
	var tur_bldg_recoilless_md;
	var tur_bldg_recoilless_myg_auto;
	var tur_bldg_recoilless_nab_auto;
	var tur_bldg_rep_cannon;
	var tur_bldg_spa_all_beam;
	var tur_bldg_spa_all_cannon;
	var tur_bldg_spa_all_chaingun;
	var tur_bldg_spa_all_guided_rocket;
	var tur_bldg_spa_all_recoilless;
	var tur_bldg_spa_cis_beam;
	var tur_bldg_spa_cis_cannon;
	var tur_bldg_spa_cis_chaingun;
	var tur_bldg_spa_cis_guided_rocket;
	var tur_bldg_spa_cis_recoilless;
	var tur_bldg_spa_guided_rocket;
	var tur_bldg_spa_imp_beam;
	var tur_bldg_spa_imp_cannon;
	var tur_bldg_spa_imp_chaingun;
	var tur_bldg_spa_imp_guided_rocket;
	var tur_bldg_spa_imp_recoilless;
	var tur_bldg_spa_rep_beam;
	var tur_bldg_spa_rep_cannon;
	var tur_bldg_spa_rep_chaingun;
	var tur_bldg_spa_rep_guided_rocket;
	var tur_bldg_spa_rep_recoilless;
	var tur_bldg_tat_barge;
	var tur_bldg_tower;
	var tur_weap_built_gunturret;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);
}

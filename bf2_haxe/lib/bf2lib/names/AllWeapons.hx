package bf2lib.names;

import bf2lib.Types;

// Written by bf2_tools/gen_names.py
/** Weapons in SIDE\all.lvl **/
enum abstract AllWeapons(String) to String {
	/** AWARD Pistol **/
	var all_weap_award_pistol = "all_weap_award_pistol";
	/** AWARD Rifle **/
	var all_weap_award_rifle = "all_weap_award_rifle";
	/** AWARD Guided Rocket **/
	var all_weap_award_rocket_launcher = "all_weap_award_rocket_launcher";
	/** AWARD Shotgun **/
	var all_weap_award_shotgun = "all_weap_award_shotgun";
	/** AWARD Sniper Rifle **/
	var all_weap_award_sniper_rifle = "all_weap_award_sniper_rifle";
	/** Laser Cannons **/
	var all_weap_fly_awing_cannon = "all_weap_fly_awing_cannon";
	/** Homing Rockets **/
	var all_weap_fly_awing_missile = "all_weap_fly_awing_missile";
	/** Beam Cannon **/
	var all_weap_fly_gunship_ball = "all_weap_fly_gunship_ball";
	/** Particle Cannons **/
	var all_weap_fly_gunship_cannon = "all_weap_fly_gunship_cannon";
	/** Remote Rocket **/
	var all_weap_fly_gunship_guided_rocket = "all_weap_fly_gunship_guided_rocket";
	/** Proton Torpedoes **/
	var all_weap_fly_gunship_missile = "all_weap_fly_gunship_missile";
	/** Laser Cannons **/
	var all_weap_fly_snowspeeder_cannon = "all_weap_fly_snowspeeder_cannon";
	/** Harpoon Gun **/
	var all_weap_fly_snowspeeder_reargun = "all_weap_fly_snowspeeder_reargun";
	/** Particle Cannon **/
	var all_weap_fly_snowspeeder_recoilless = "all_weap_fly_snowspeeder_recoilless";
	/** Proton Torpedo **/
	var all_weap_fly_xwing_ptorpedo = "all_weap_fly_xwing_ptorpedo";
	/** Laser Cannons **/
	var all_weap_fly_xwing_sc_cannon = "all_weap_fly_xwing_sc_cannon";
	/** Proton Bomb **/
	var all_weap_fly_ywing_bomb = "all_weap_fly_ywing_bomb";
	/** Laser Cannons **/
	var all_weap_fly_ywing_cannon = "all_weap_fly_ywing_cannon";
	/** Cannon **/
	var all_weap_fly_ywing_turret_cannon = "all_weap_fly_ywing_turret_cannon";
	/** DL44 Blaster **/
	var all_weap_hero_hanpistol = "all_weap_hero_hanpistol";
	/** Guided Rocket **/
	var all_weap_hero_rocket_launcher = "all_weap_hero_rocket_launcher";
	/** Sporting Blaster **/
	var all_weap_hero_targetpistol = "all_weap_hero_targetpistol";
	/** Laser Cannon **/
	var all_weap_hover_combatspeeder_cannon = "all_weap_hover_combatspeeder_cannon";
	/** Particle Cannon **/
	var all_weap_hover_combatspeeder_cannon1 = "all_weap_hover_combatspeeder_cannon1";
	/** Missiles **/
	var all_weap_hover_combatspeeder_missile = "all_weap_hover_combatspeeder_missile";
	/** Autoturret **/
	var all_weap_inf_autoturret = "all_weap_inf_autoturret";
	/** Auto Turret **/
	var all_weap_inf_autoturret_dispenser = "all_weap_inf_autoturret_dispenser";
	/** Bowcaster **/
	var all_weap_inf_bowcaster = "all_weap_inf_bowcaster";
	/** Rage (Damage Increase) **/
	var all_weap_inf_buff_damage = "all_weap_inf_buff_damage";
	/** Rally (Defense Increase) **/
	var all_weap_inf_buff_defense = "all_weap_inf_buff_defense";
	/** Regeneration **/
	var all_weap_inf_buff_health = "all_weap_inf_buff_health";
	/** Invulnerability **/
	var all_weap_inf_buff_invuln = "all_weap_inf_buff_invuln";
	/** Commando Pistol **/
	var all_weap_inf_commando_pistol = "all_weap_inf_commando_pistol";
	/** Detpack **/
	var all_weap_inf_detpack = "all_weap_inf_detpack";
	/** Fusion Cutter **/
	var all_weap_inf_fusioncutter = "all_weap_inf_fusioncutter";
	/** Incinerator **/
	var all_weap_inf_incinerator = "all_weap_inf_incinerator";
	/** Stealth **/
	var all_weap_inf_invisibility = "all_weap_inf_invisibility";
	/** Mines **/
	var all_weap_inf_mine_dispenser = "all_weap_inf_mine_dispenser";
	/** Grenade Launcher **/
	var all_weap_inf_mortar_launcher = "all_weap_inf_mortar_launcher";
	/** Blaster Pistol **/
	var all_weap_inf_pistol = "all_weap_inf_pistol";
	/** Dispenser Health & Ammo **/
	var all_weap_inf_powerup_dispenser = "all_weap_inf_powerup_dispenser";
	/** Recon Droid **/
	var all_weap_inf_remotedroid = "all_weap_inf_remotedroid";
	/** Blaster **/
	var all_weap_inf_remotedroid_blaster = "all_weap_inf_remotedroid_blaster";
	/** Self-Destruct Sequence **/
	var all_weap_inf_remotedroid_destruct = "all_weap_inf_remotedroid_destruct";
	/** Blaster Rifle **/
	var all_weap_inf_rifle = "all_weap_inf_rifle";
	/** Rocket Launcher **/
	var all_weap_inf_rocket_launcher = "all_weap_inf_rocket_launcher";
	/** Shotgun **/
	var all_weap_inf_shotgun = "all_weap_inf_shotgun";
	/** Sniper Rifle **/
	var all_weap_inf_sniper_rifle = "all_weap_inf_sniper_rifle";
	/** Thermal Detonator **/
	var all_weap_inf_thermaldetonator = "all_weap_inf_thermaldetonator";
	/** Time Bomb **/
	var all_weap_inf_timebomb = "all_weap_inf_timebomb";
	/** Lightsaber **/
	var all_weap_lightsaber = "all_weap_lightsaber";
	/** Lightsaber **/
	var all_weap_lightsaber_blue = "all_weap_lightsaber_blue";
	var com_weap_award_pistol = "com_weap_award_pistol";
	var com_weap_award_rifle = "com_weap_award_rifle";
	/** Guided Rocket Launcher **/
	var com_weap_award_rocket_launcher = "com_weap_award_rocket_launcher";
	var com_weap_award_shotgun = "com_weap_award_shotgun";
	var com_weap_award_sniper_rifle = "com_weap_award_sniper_rifle";
	var com_weap_inf_autoturret = "com_weap_inf_autoturret";
	var com_weap_inf_autoturret_dispenser = "com_weap_inf_autoturret_dispenser";
	var com_weap_inf_bowcaster = "com_weap_inf_bowcaster";
	var com_weap_inf_buff = "com_weap_inf_buff";
	var com_weap_inf_commando_pistol = "com_weap_inf_commando_pistol";
	var com_weap_inf_detpack = "com_weap_inf_detpack";
	/** Force Push **/
	var com_weap_inf_force_push = "com_weap_inf_force_push";
	var com_weap_inf_fusioncutter = "com_weap_inf_fusioncutter";
	var com_weap_inf_incinerator = "com_weap_inf_incinerator";
	/** Lightsaber **/
	var com_weap_inf_lightsaber = "com_weap_inf_lightsaber";
	var com_weap_inf_mine_dispenser = "com_weap_inf_mine_dispenser";
	var com_weap_inf_mortar_launcher = "com_weap_inf_mortar_launcher";
	var com_weap_inf_pistol = "com_weap_inf_pistol";
	var com_weap_inf_remotedroid = "com_weap_inf_remotedroid";
	var com_weap_inf_remotedroid_blaster = "com_weap_inf_remotedroid_blaster";
	var com_weap_inf_remotedroid_destruct = "com_weap_inf_remotedroid_destruct";
	/** Common Rifle **/
	var com_weap_inf_rifle = "com_weap_inf_rifle";
	var com_weap_inf_rocket_launcher = "com_weap_inf_rocket_launcher";
	/** Saber Throw **/
	var com_weap_inf_sabre_throw = "com_weap_inf_sabre_throw";
	var com_weap_inf_shotgun = "com_weap_inf_shotgun";
	var com_weap_inf_sniper_rifle = "com_weap_inf_sniper_rifle";
	var com_weap_inf_thermaldetonator = "com_weap_inf_thermaldetonator";
	var com_weap_inf_timebomb = "com_weap_inf_timebomb";
	/** Remote Rocket **/
	var com_weap_null = "com_weap_null";
	var com_weap_veh_fly_beam = "com_weap_veh_fly_beam";
	var com_weap_veh_fly_bombs = "com_weap_veh_fly_bombs";
	var com_weap_veh_fly_chaingun = "com_weap_veh_fly_chaingun";
	/** Remote Rocket **/
	var com_weap_veh_fly_guided_rocket = "com_weap_veh_fly_guided_rocket";
	var com_weap_veh_fly_multilasers = "com_weap_veh_fly_multilasers";
	var com_weap_veh_fly_recoilless = "com_weap_veh_fly_recoilless";
	var com_weap_veh_fly_scoutlasers = "com_weap_veh_fly_scoutlasers";
	var com_weap_veh_fly_stingers = "com_weap_veh_fly_stingers";
	var com_weap_veh_fly_torpedo = "com_weap_veh_fly_torpedo";
	/** Remote Rocket **/
	var com_weap_veh_guided_rocket = "com_weap_veh_guided_rocket";
	var com_weap_veh_laser = "com_weap_veh_laser";
	var com_weap_veh_missile = "com_weap_veh_missile";
	var com_weap_veh_recoilless = "com_weap_veh_recoilless";
}

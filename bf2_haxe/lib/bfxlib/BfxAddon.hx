package bfxlib;

import bf2lib.Addon;
import bf2lib.Types;

/** An `Addon` whose missions use BFX units: it needs BFX, and the units get the names
	BFX gives them. **/
class BfxAddon extends Addon {
	public function new(folder:String, ?options:AddonOptions) {
		final o = options ?? {};
		super(folder, {title: o.title, version: o.version, copyFrom: o.copyFrom, needs: (o.needs ?? []).concat([Bfx.ADDON])});
		for (key => name in RENAMED) text(key, name);
	}

	/** Stock names BFX changes, because it uses those classes for something else. They have
		to be in the addon's own text: what a mission reads later cannot replace a name. **/
	@:allow(bfxlib.MixedAddon)
	static final RENAMED = [
		"entity.all.inf_marine" => "SpecForce Marine",
		"entity.all.inf_engineer" => "Rebel Pilot",
		"entity.all.inf_officer" => "Rebel Assault Trooper",
		"entity.all.inf_officer_jungle" => "Rebel Assault Trooper",
		"entity.all.inf_officer_snow" => "Rebel Assault Trooper",
		"entity.all.fly_gunship_sc" => "B-Wing",
		"entity.cis.inf_rifleman" => "Battle Droid",
		"entity.cis.inf_officer" => "Super Battle Droid",
		"entity.cis.fly_greviousfighter" => "Belbullab-22 Starfighter",
		"entity.imp.fly_trooptrans" => "TIE Defender",
		"entity.rep.inf_ep2_rocketeer" => "Clone Heavy Trooper",
		"entity.rep.inf_ep3_rocketeer" => "Clone Heavy Trooper",
		"entity.rep.inf_ep2_officer" => "Clone Assault Trooper",
		"entity.rep.inf_ep3_officer" => "Clone Assault Trooper",
		"entity.rep.fly_anakinstarfighter" => "V-19 Starfighter",
		"entity.rep.fly_anakinstarfighter_sc" => "V-19 Starfighter",
		"entity.rep.walk_atxt" => "AT-RT",
		"weapons.cis.weap.tread_snailtank_cannon" => "Laser Cannons",
		"weapons.cis.weap.tread_snailtank_mortar" => "Particle Cannons",
		"weapons.wok.weap.inf_bowcaster" => "Chewbacca's Bowcaster",
	];
}

/** The eras BFX adds to the menu. **/
enum abstract BfxEra(String) {
	var BfxCloneWars = "a";
	var BfxCivilWar = "b";

	@:to inline function toEra():Era return Era.named(this);
}

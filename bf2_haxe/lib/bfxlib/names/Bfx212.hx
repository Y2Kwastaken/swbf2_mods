package bfxlib.names;

import bf2lib.Types;

// Written by bf2_tools/gen_names.py
/** Units in SIDE\BFX\212.lvl **/
enum abstract Bfx212(String) to String {
	/** Anakin Skywalker **/
	var rep_hero_ep2_anakin;
	/** Obi-Wan Kenobi **/
	var rep_hero_ep2_obiwan;
	/** Clone Commander **/
	var rep_inf_212_commander;
	/** Clone Paratrooper **/
	var rep_inf_212_sniper;

	@:to inline function toUnitClass():UnitClass return UnitClass.named(this);

	@:to inline function toProperty():PropertyValue return this;
}

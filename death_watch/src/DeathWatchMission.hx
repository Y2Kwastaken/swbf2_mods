import bf2lib.AddonFiles;
import bf2lib.Army;
import bf2lib.ConquestMission.ConquestMap;
import bf2lib.FallNet;
import bf2lib.Game;
import bf2lib.Types;
import bfxlib.BfxConquest;

/** Conquest with Death Watch on one of the two teams. **/
class DeathWatchMission extends BfxConquest {
	/** The teams of Death Watch and of the Republic. **/
	final us:Team;

	final them:Team;

	/** Other addons that the map is read from. **/
	final mapFrom:Array<String>;

	public function new(map:ConquestMap, attackers:Army, defenders:Army, ?mapFrom:Array<String>) {
		super(map, attackers, defenders);
		us = attackers.faction == CIS ? One : Two;
		them = us == One ? Two : One;
		this.mapFrom = mapFrom ?? [];
	}

	override public function needs():Array<String> return super.needs().concat(mapFrom);

	/** Death Watch has an announcer of its own; the CIS's is a battle droid. The sounds are in assets/sound/dw.lvl. **/
	override public function init():Void {
		// The logo for the command posts, the spawn screen and the end of the match. The program asks for "com_icon_CIS" by name and takes the
		// first one loaded, so this is read before the game's own (in ingame.lvl)
		AddonFiles.own.read("SIDE/logo.lvl");
		super.init();
		Game.SetTeamIcon(us, DeathWatchArmy.ICON, "hud_reinforcement_icon", "flag_icon");
		Game.SetBleedingVoiceOver(us, us, "dw_ann_losing", 1);
		Game.SetBleedingVoiceOver(us, them, "dw_ann_winning", 1);
		Game.SetLowReinforcementsVoiceOver(us, us, "dw_ann_defeat", 0.1, 1);
		Game.SetLowReinforcementsVoiceOver(us, them, "dw_ann_victory", 0.1, 1);
		Game.SetOutOfBoundsVoiceOver(us, "dw_ann_leaving");
	}

	override public function postLoad():Void {
		super.postLoad();
		FallNet.start(); // the Piazza, Galidraan and Nal Hutta have no death region
		for (post in map.posts) {
			Game.SetProperty(post, "VO_CIS_CISCapture", "dw_ann_captured");
			Game.SetProperty(post, "VO_CIS_CISLost", "dw_ann_lost");
			Game.SetProperty(post, "VO_CIS_RepCapture", "dw_ann_lost");
		}
	}
}

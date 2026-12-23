import bf2lib.ConquestMission;
import bf2lib.Game;
import bf2lib.Types;

/** Conquest where Death Watch is team two. **/
class DeathWatchMission extends ConquestMission {
	static inline final US:Team = Two;
	static inline final THEM:Team = One;

	/** Death Watch has an announcer of its own; the CIS's is a battle droid. The sounds are in sound/dw.lvl of mods/DeathWatch. **/
	override public function init():Void {
		super.init();
		Game.SetBleedingVoiceOver(US, US, "dw_ann_losing", 1);
		Game.SetBleedingVoiceOver(US, THEM, "dw_ann_winning", 1);
		Game.SetLowReinforcementsVoiceOver(US, US, "dw_ann_defeat", 0.1, 1);
		Game.SetLowReinforcementsVoiceOver(US, THEM, "dw_ann_victory", 0.1, 1);
		Game.SetOutOfBoundsVoiceOver(US, "dw_ann_leaving");
	}

	override public function postLoad():Void {
		super.postLoad();
		for (post in map.posts) {
			Game.SetProperty(post, "VO_CIS_CISCapture", "dw_ann_captured");
			Game.SetProperty(post, "VO_CIS_CISLost", "dw_ann_lost");
			Game.SetProperty(post, "VO_CIS_RepCapture", "dw_ann_lost");
		}
	}
}

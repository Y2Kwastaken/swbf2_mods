import bf2lib.Types;
import menulib.Element;
import menulib.Hooks;
import menulib.Log;
import menulib.LuaMap;

/** Modern Shell UI in a match: the pause menu, the options, picking a side and a class, and
	the results. The 1.3 patch runs this at the start of every map, before the scripts that
	make those. (The HUD's size is up to dinput8.dll, as the HUD loads.) **/
class InGame {
	static final amber:Color = {red: 242, green: 184, blue: 75};

	static final textures = new Textures([
		"border_3_pieces" => "bfm_border_3_pieces_solid", // almost solid, as the map is behind it
		"statsscreens_bg" => "bfm_bg",
	]);

	static function main() {
		Log.print("modern_shell_ui_ingame (menu mod, in-game): Entered");
		MenuColors.set(amber);
		Textures.change(textures.replace);
		Hooks.after("ScriptCB_DoFile", (script:Null<String>) -> switch script {
			case "interface_util": // sets the game's colors
				MenuColors.set(amber);
				Hooks.around("IFObj_fnSetColor", call -> {
					// the results have their own yellow
					final color = call.arguments;
					if (color[1] == 255 && color[2] == 255 && color[3] == 0) {
						color[1] = amber.red;
						color[2] = amber.green;
						color[3] = amber.blue;
					}
					return null;
				});
			case "ifs_pc_SpawnSelect":
				Hooks.after("ifs_pc_SpawnSelect_fnBuildScreen", tidyClasses);
			default:
		});
		Log.print("modern_shell_ui_ingame (menu mod, in-game): hooks installed");
	}

	/** The game always makes 11 boxes for classes, and the ones that are not used show up cut
		off. The text about the weapons is 3 lines now, not 4, so it can be larger. **/
	static function tidyClasses(screen:SpawnScreen):Void {
		if (screen.classes == null) return;
		final used = Math.max(Match.GetTeamClassCount(1) ?? 0, Match.GetTeamClassCount(2) ?? 0);
		for (i in 0...11) {
			final box = screen.classes['SlotWindow$i'];
			if (box == null) continue;
			if (used > 0 && i >= used) {
				box.y = -2000;
			} else if (box.weapons != null && box.weapons.scaleX != null) {
				box.weapons.scaleX *= 4 / 3;
				box.weapons.scaleY *= 4 / 3;
			}
		}
	}
}

private extern class SpawnScreen {
	@:native("Info") final classes:Null<LuaMap<ClassBox>>;
}

private extern class ClassBox extends Element {
	@:native("InfoText") final weapons:Null<WeaponText>;
}

private extern class WeaponText {
	@:native("HScale") var scaleX:Null<Float>;
	@:native("VScale") var scaleY:Null<Float>;
}

@:native("_G")
private extern class Match {
	static function GetTeamClassCount(team:Int):Null<Int>;
}

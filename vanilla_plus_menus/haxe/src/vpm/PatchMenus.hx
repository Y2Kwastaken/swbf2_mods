package vpm;

import vpm.ListWindows.TextBoxWindow;
import vpm.MapGrid.GridLayout;
import menulib.Button;
import menulib.Element;
import menulib.Image;
import menulib.LuaList;
import menulib.LuaMap;
import menulib.LuaValue;
import menulib.MenuFunctions;
import menulib.Screen;
import menulib.Text;

/** What we use of the 1.3 patch's map select screens (Instant Action and Create Game).
	The patch makes all this; nothing here checks that it is right. **/
@:native("_G")
extern class PatchMenus {
	static function custom_BuildEraList(screen:MapSelectScreen):LuaList<Era>;

	/** Gives an era's checkbox the name and icon it has on this map. **/
	static function custom_UpdateEraFields(box:EraBox, map:MapEntry, era:String, usePatchNames:Bool):Void;

	/** The texture of an era's small icon, by its letter. **/
	static function custom_GetIcon2FromEra(letter:String):Null<String>;

	static function missionlist_ExpandEralist(mapLuaFile:String):LuaList<MapEra>;

	/** The map list. **/
	static var missionselect_listbox_contents:Null<LuaList<MapEntry>>;

	/** Every era the patch knows. **/
	static final gMapEras:Null<LuaList<PatchEra>>;

	static final gMapModes:Null<LuaList<PatchMode>>;

	/** All of Instant Action's maps. **/
	static final sp_missionselect_listbox_contents:Null<LuaList<MapEntry>>;

	/** All of Create Game's. **/
	static final mp_missionselect_listbox_contents:Null<LuaList<MapEntry>>;

	static var gPickedMapList:Null<LuaList<PlaylistEntry>>;
	static final ifs_mspc_PlayList_layout:Null<ListLayout>;

	/** Both map select screens make their map list from this one. **/
	static final ifs_mspc_MapList_layout:Null<GridLayout>;

	/** Where the patch starts its column of eras. **/
	static final custom_location_era_y:Null<Float>;

	/** The settings tabs: Session, Global, Host, ... **/
	static final gPCMultiPlayerSettingsTabsLayout:Null<LuaList<TabLayout>>;
}

extern class MapSelectScreen extends Screen {
	/** The box with all mode checkboxes, which is also the list of them. **/
	@:native("mode_checkbox") final modeBox:Null<Element>;

	@:native("_Tabs2") final settingTabs:Null<LuaMap<Element>>;
	@:native("_Tabs2") final settingTabBox:Null<Element>;

	/** What is left of the settings tabs. **/
	@:native("option_buttons") final settingsLabel:Null<SettingsLabel>;

	/** The buttons around the map list and the playlist. **/
	@:native("map_buttons") final buttons:Null<LuaMap<Button>>;

	@:native("map_buttons") final buttonBox:Null<Element>;

	@:native("MapListbox") final mapBox:Null<ListWindow>;
	@:native("PlayListbox") final playlistBox:Null<ListWindow>;

	// the boxes around the modes and the eras, and the picture of the map
	@:native("ModeListbox") final modeList:Null<Window>;
	@:native("EraListbox") final eraList:Null<Window>;
	@:native("Map") final preview:Null<Element>;

	/** The description of what the mouse is on. **/
	@:native("InfoboxBot") final info:Null<InfoBox>;

	final cheatBorder:Null<Window>;
	final cheatBox:Null<Element>;
	final cheatOutput:Null<Text>;

	// only in Create Game

	@:native("EditContainer") final sessionName:Null<TextField>;
	@:native("EditPwdContainer") final password:Null<TextField>;

	/** Internet or LAN, and its drop-down list. **/
	@:native("source_button") final source:Null<Button>;

	@:native("source_listbox") final sourceList:Null<Element>;

	/** "Logged in as", and the name. **/
	@:native("LoginAsText1") final loginText:Null<Text>;

	@:native("LoginAsText2") final loginName:Null<Text>;

	// the online logo, in two halves
	@:native("Gamespy_IconL") final logoLeft:Null<Image>;
	@:native("Gamespy_IconR") final logoRight:Null<Image>;

	@:native("iMaxMissions") final maxMaps:Null<Int>;

	/** Ours: whose picks `RememberedPicks` keeps for this screen. **/
	@:native("vpm_picks") var remembers:Null<String>;

	/** Ours: set by `MapSelect`, so null in 4:3. **/
	@:native("vpm_layout") var wide:Null<WideLayout>;
}

/** The room for the checkboxes in the Mode and the Era frame. **/
extern class WideLayout {
	final modeX:Float;
	final modeTop:Float;
	final modeBottom:Float;
	final eraX:Float;
	final eraTop:Float;
	final eraBottom:Float;

	/** Of a checkbox with its name. **/
	final width:Float;

	/** The settings tabs' top edge, in pixels as `MapSelectPlaces` has it. **/
	final tabsTop:Float;
}

extern class SettingsLabel extends Element {
	@:native("setting") final text:Null<Text>;
}

extern class InfoBox extends Element {
	@:native("InfoListbox") final window:Null<Window>;
	@:native("Text1") final line1:Null<Text>;
	@:native("Text2") final line2:Null<Text>;
	@:native("Text3") final line3:Null<Text>;
}

/** Either the session's name or its password. **/
extern class TextField extends Element {
	@:native("EditGameName") final nameBox:Null<TextBoxWindow>;
	@:native("EditGameText") final nameLabel:Null<Text>;
	@:native("EditPass") final passwordBox:Null<TextBoxWindow>;
	@:native("EditPassText") final passwordLabel:Null<Text>;
}

extern class ModeBox extends Element {
	/** Such as "mode_con" **/
	final key:Null<String>;

	@:native("bChecked") var ticked:LuaValue;
	final checkbox:Image;
	final text:Text;
}

extern class EraBox extends Element {
	@:native("Check_Era") final checkbox:Image;
	@:native("Text_Era") final text:Text;
}

extern class Era {
	/** Such as "era_c" **/
	final key:Null<String>;

	final box:Null<EraBox>;
	@:native("bool") var ticked:LuaValue;
	@:native("SetBool") final setTicked:Null<LuaValue->Void>;
}

extern class MapEntry {
	@:native("mapluafile") final luaFile:Null<String>;
	@:native("bSelected") final selected:LuaValue;

	// copied to the playlist with the map
	final dnldable:LuaValue;
	final change:LuaValue;
}

extern class PlaylistEntry {
	/** The mission, such as "NBPc_con" **/
	@:native("Map") final map:Null<String>;

	@:native("mapluafile") final luaFile:Null<String>;
	@:native("SideChar") final side:Null<String>;
	@:native("Team1") final team1:Null<String>;
	@:native("Team2") final team2:Null<String>;
	@:native("bIsRemoveAll") final isRemoveAll:LuaValue;
}

extern class PatchEra {
	/** Such as "era_c": a map with this era has that. **/
	final key:String;

	/** Such as "c": a map with conquest in this era has "mode_con_c". **/
	@:native("subst") final letter:String;

	@:native("showstr") final nameKey:String;
}

extern class PatchMode {
	/** Such as "mode_con" **/
	final key:String;
}

/** What an addon wants an era to be called on its map. **/
extern class EraChange {
	/** A key into the game's text, or the name itself. **/
	final name:Null<String>;

	/** The texture of its small icon. **/
	@:native("icon2") final icon:Null<String>;
}

extern class MapEra {
	final key:Null<String>;
	@:native("bIsWildcard") final isWildcard:LuaValue;
}

extern class TabLayout {
	final tag:String;
	var xPos:Float;
	var yPos:Float;
	var width:Float;

	/** What it opens: runs this, or else goes to the screen with this name. **/
	var callback:Null<() -> Void>;

	var screen:Null<String>;
}

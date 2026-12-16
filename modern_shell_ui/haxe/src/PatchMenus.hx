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

	static function missionlist_ExpandEralist(mapLuaFile:String):LuaList<MapEra>;

	/** The map list. **/
	static final missionselect_listbox_contents:Null<LuaList<MapEntry>>;

	static var gPickedMapList:Null<LuaList<PlaylistEntry>>;
	static final ifs_mspc_PlayList_layout:Null<ListLayout>;

	/** Where the patch starts its column of eras. **/
	static final custom_location_era_y:Null<Float>;

	/** The settings tabs: Session, Global, Host, ... **/
	static final gPCMultiPlayerSettingsTabsLayout:Null<LuaList<TabLayout>>;
}

extern class MapSelectScreen extends Screen {
	/** The box with all mode checkboxes, which is also the list of them. **/
	@:native("mode_checkbox") final modeBox:Null<Element>;

	@:native("_Tabs2") final settingTabs:Null<LuaMap<Element>>;

	/** The buttons around the map list and the playlist. **/
	@:native("map_buttons") final buttons:Null<LuaMap<Button>>;

	@:native("PlayListbox") final playlistBox:Null<Element>;
	@:native("iMaxMissions") final maxMaps:Null<Int>;

	/** Ours: whose picks `RememberedPicks` keeps for this screen. **/
	@:native("bfm_picks") var remembers:Null<String>;

	/** Set by our own wide layout (custom_gc_11.lua), so null in 4:3. **/
	@:native("bfm_dc") final wide:Null<WideLayout>;

	@:native("bfm_lbl_mode") var modeLabel:Null<Text>;
	@:native("bfm_lbl_era") var eraLabel:Null<Text>;
}

extern class WideLayout {
	/** Where a row's first checkbox starts. **/
	final x0:Float;

	/** Where the rows' labels start. **/
	@:native("lblX") final labelX:Float;

	/** How far down the screen's own zero is. **/
	@:native("zy") final top:Float;

	/** How wide a row can get. **/
	final rowMax:Float;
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

extern class MapEra {
	final key:Null<String>;
	@:native("bIsWildcard") final isWildcard:LuaValue;
}

extern class TabLayout {
	final tag:String;
	var xPos:Float;
	var yPos:Float;
	var width:Float;
}

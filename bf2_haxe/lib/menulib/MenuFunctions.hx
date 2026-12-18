package menulib;

import menulib.Element;
import menulib.Popup;

/** The game's own menu functions, under their own names. `Element`, `Text`, `Button`
	and the others call these for you. Missing ones can be added in one line. **/
@:native("_G")
extern class MenuFunctions {
	static function IFObj_fnSetPos(element:Element, x:Float, y:Float):Void;
	static function IFObj_fnGetVis(element:Element):LuaValue;
	static function IFObj_fnSetVis(element:Element, visible:LuaValue):Void;
	static function IFObj_fnSetColor(element:Element, red:Float, green:Float, blue:Float):Void;
	static function IFFlashyText_fnSetTextColor(text:Text, red:Float, green:Float, blue:Float):Void;
	static function IFImage_fnSetTexture(image:Image, texture:String):Void;
	static function IFText_fnSetString(text:Text, key:String):Void;
	static function IFText_fnSetUString(text:Text, string:UnicodeText):Void;
	static function NewIFText(options:{}):Text;
	static function NewIFImage(options:{}):Image;
	static function ScriptCB_IFObj_CreateHotSpot(handle:Handle, left:Float, top:Float, right:Float, bottom:Float):Void;
	static function ScriptCB_IFObj_RemoveHotSpot(handle:Handle):Void;
	static function ScriptCB_IFText_GetTextExtent(handle:Handle):Null<Float>;

	/** Gives back left, top, right and bottom. **/
	static function IFText_fnGetDisplayRect(text:Text):Dynamic;

	/** The game's own kind of text, for functions with UStr in their name. **/
	static function ScriptCB_tounicode(text:String):UnicodeText;

	static function ScriptCB_ununicode(text:UnicodeText):String;

	/** The text for a key. Without it: null if `orNull`, otherwise something to show that. **/
	static function ScriptCB_getlocalizestr(key:String, orNull:LuaValue):Null<UnicodeText>;

	static function ifelm_shellscreen_fnPlaySound(sound:Null<String>):Void;

	static function NewIFContainer(options:{}):Element;
	static function NewPCIFButton(options:{}):Button;
	static function NewRoundIFButton(options:{}):Button;
	static function IFButton_fnSelect(button:Button, selected:LuaValue):Void;
	static function RoundIFButtonLabel_fnSetUString(button:Button, text:UnicodeText):Void;

	/** Makes the buttons of a layout, one under the other. **/
	static function AddVerticalButtons(box:PopupButtons, layout:{}):Void;

	/** Gives back the first button's tag and the buttons' width. Skips the `skipped` ones. **/
	static function ShowHideVerticalButtons(box:PopupButtons, layout:{}):Dynamic;

	static function NewEditbox(options:{}):TextBox;
	static function IFEditbox_fnGetString(box:TextBox):Null<String>;
	static function IFEditbox_fnSetString(box:TextBox, text:String):Void;
	static function IFEditbox_fnAddChar(box:TextBox, key:Int):Void;
	static function IFEditbox_fnHilight(box:TextBox, on:LuaValue):Void;

	static function NewIFShellScreen(options:{}):Screen;
	static function AddIFScreen(screen:Screen, name:String):Void;
	static function gIFShellScreenTemplate_fnEnter(screen:Screen, forward:LuaValue):Void;
	static function gIFShellScreenTemplate_fnLeave(screen:Screen, forward:LuaValue):Void;
	static function gShellScreen_fnDefaultInputAccept(screen:Screen):LuaValue;
	static function SetCurButton(tag:Null<String>):Void;

	/** The line at the top with the player's name. **/
	static function AddPCTitleText(screen:Screen):Void;

	static function UpdatePCTitleText(screen:Screen):Void;

	/** Makes the rows of tabs. Row 1 is the one under the sections. **/
	static function ifelem_tabmanager_Create(screen:Screen, sections:LuaList<Dynamic>, row1:LuaList<Dynamic>):Void;

	static function ifelem_tabmanager_SetSelected(screen:Screen, tabs:LuaList<Dynamic>, tag:String, ?row:Int):Void;

	/** Opens the tab that was clicked, if one was. **/
	static function ifelem_tabmanager_HandleInputAccept(screen:Screen, tabs:LuaList<Dynamic>, ?row:Int):LuaValue;

	static function ScriptCB_SetIFScreen(name:String):Void;

	/** Puts a screen on top, such as the one that saves the profile. **/
	static function ifs_movietrans_PushScreen(screen:Screen):Void;

	static final gPCMainTabsLayout:LuaList<Dynamic>;
	static final gPCSinglePlayerTabsLayout:LuaList<Dynamic>;
	static final gPCMultiPlayerTabsLayout:LuaList<Dynamic>;
	static final gPCOptionsTabsLayout:LuaList<Dynamic>;

	static function NewPopup(options:{}):PopupWindow;
	static function CreatePopupInC(popup:PopupWindow, name:String):Void;
	static function gPopup_fnSetTitleUStr(popup:PopupWindow, title:UnicodeText):Void;

	/** Gives back a copy without what only building it needed. **/
	static function DoPostDelete<T:Element>(element:T):T;

	/** The screen's size in menu units, and how much of a background's texture fits it. **/
	static function ScriptCB_GetScreenInfo():ScreenInfo;

	static function gButtonWindow_fnSetSize(window:Window, width:Float, height:Float):Void;

	/** Moves the edges of a picture, counted from where it is. **/
	static function IFImage_fnSetTexturePos(image:Image, left:Float, top:Float, right:Float, bottom:Float):Void;

	/** Makes the rows of a list, for before the screen is added. **/
	static function ListManager_fnInitList(box:ListWindow, layout:ListLayout):Void;

	/** Puts the cursor on the picked row. **/
	static function ListManager_fnMoveCursor(box:ListWindow, layout:ListLayout):Void;

	/** Scrolls until the picked row is in view. **/
	static function ListManager_fnAutoscroll(box:ListWindow, contents:LuaList<Dynamic>, layout:ListLayout, ?noRedraw:LuaValue):Void;

	static final gListboxSliderWidth:Float;
	static var gCurListboxLayout:Null<ListLayout>;

	static function ListManager_fnFillContents(box:Element, contents:LuaList<Dynamic>, layout:ListLayout):Void;

	static final gMenuButtonFont:String;
	static final gPopupTextFont:String;
	static final gPopupButtonFont:String;

	/** What is open or lit up right now, or null. **/
	static var gCurPopup:Null<PopupWindow>;

	static var gCurEditbox:Null<TextBox>;
	/** The screen that is open. **/
	static final gCurScreenTable:Null<Screen>;

	static var gCurHiliteButton:Null<Button>;
}

extern class UnicodeText {}

@:multiReturn extern class ScreenInfo {
	var width:Float;
	var height:Float;
	var textureBottom:Float;
	var widescreen:Float;
}

/** A box with a frame, and maybe a title on top. **/
extern class Window extends Element {
	final width:Null<Float>;
	final height:Null<Float>;
	@:native("titleBarElement") final title:Null<WindowTitle>;
}

extern class WindowTitle extends Text {
	@:native("bg_width") var backgroundWidth:Float;

	/** Moves its background right, or left if negative. For before the screen is added. **/
	@:native("bgoffsetx") var backgroundX:Null<Float>;
}

/** The box a list is in. Its rows are in it too: `LuaList.of(window)`. **/
extern class ListWindow extends Window {
	/** The frame around the picked row, and the one around the row under the mouse. **/
	final cursor:ListCursor;

	@:native("hilight") final highlight:Null<ListCursor>;

	// the scrollbar
	@:native("sliderbg") final slider:Null<Slider>;
	@:native("sliderfg") final sliderThumb:Null<Image>;

	/** Top and bottom of the scrollbar's thumb, from 0 to 1. **/
	@:native("fSliderYTop") var thumbTop:Float;

	@:native("fSliderYBot") var thumbBottom:Float;

	/** What it shows now. **/
	@:native("Contents") var contents:LuaList<Dynamic>;

	@:native("Layout") var layout:ListLayout;
}

extern class ListCursor extends Element {
	/** Where it goes when it is moved. **/
	var x2:Float;
}

extern class Slider extends Image {
	@:native("localpos_b") var bottom:Float;
	@:native("fHotspotH") var clickHeight:Float;
}

/** How a list looks and where it is. Counts from 1, and null is none. **/
extern class ListLayout {
	@:native("FirstShownIdx") var firstShown:Null<Int>;
	@:native("SelectedIdx") var selected:Null<Int>;

	/** The line under the mouse. **/
	@:native("CursorIdx") var cursor:Null<Int>;

	/** How many rows are on screen. **/
	@:native("showcount") var rows:Int;

	/** How many rows a click beside the scrollbar's thumb moves. **/
	@:native("scrollby") var page:Int;

	@:native("yHeight") final rowHeight:Float;
	@:native("ySpacing") final rowGap:Float;

	/** The middle of the first row. **/
	@:native("yTop") var firstRowY:Float;

	var width:Float;
	final x:Null<Float>;
	@:native("slider_top") final sliderTop:Float;
	@:native("slider_bot") var sliderBottom:Float;
	@:native("hilight_offset_y") final highlightOffset:Null<Float>;

	/** Shows an item in a row; without one the row is empty. **/
	@:native("PopulateFn") final fillRow:(row:Element, item:Dynamic, selected:Bool, red:Null<Float>, green:Null<Float>, blue:Null<Float>,
		alpha:Null<Float>) -> Void;
}

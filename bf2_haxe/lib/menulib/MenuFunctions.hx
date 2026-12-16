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
	static function IFImage_fnSetTexture(image:Image, texture:String):Void;
	static function IFText_fnSetString(text:Text, string:String):Void;
	static function NewIFText(options:{}):Text;
	static function ScriptCB_IFObj_CreateHotSpot(handle:Handle, left:Float, top:Float, right:Float, bottom:Float):Void;
	static function ScriptCB_IFObj_RemoveHotSpot(handle:Handle):Void;
	static function ScriptCB_IFText_GetTextExtent(handle:Handle):Null<Float>;

	/** Gives back left, top, right and bottom. **/
	static function IFText_fnGetDisplayRect(text:Text):Dynamic;

	/** The game's own kind of text, for functions with UStr in their name. **/
	static function ScriptCB_tounicode(text:String):UnicodeText;

	static function ifelm_shellscreen_fnPlaySound(sound:Null<String>):Void;

	static function NewIFContainer(options:{}):Element;
	static function NewPCIFButton(options:{}):Button;
	static function IFButton_fnSelect(button:Button, selected:LuaValue):Void;
	static function RoundIFButtonLabel_fnSetUString(button:Button, text:UnicodeText):Void;

	/** Makes the buttons of a layout, one under the other. **/
	static function AddVerticalButtons(box:PopupButtons, layout:{}):Void;

	/** Gives back the first button's tag and the buttons' width. **/
	static function ShowHideVerticalButtons(box:PopupButtons, layout:{}):Dynamic;

	static function NewEditbox(options:{}):TextBox;
	static function IFEditbox_fnGetString(box:TextBox):Null<String>;
	static function IFEditbox_fnSetString(box:TextBox, text:String):Void;
	static function IFEditbox_fnAddChar(box:TextBox, key:Int):Void;
	static function IFEditbox_fnHilight(box:TextBox, on:LuaValue):Void;

	static function NewPopup(options:{}):PopupWindow;
	static function CreatePopupInC(popup:PopupWindow, name:String):Void;
	static function gPopup_fnSetTitleUStr(popup:PopupWindow, title:UnicodeText):Void;

	/** Gives back a copy without what only building it needed. **/
	static function DoPostDelete<T:Element>(element:T):T;

	static function ListManager_fnFillContents(box:Element, contents:LuaList<Dynamic>, layout:ListLayout):Void;

	static final gPopupTextFont:String;
	static final gPopupButtonFont:String;

	/** What is open or lit up right now, or null. **/
	static var gCurPopup:Null<PopupWindow>;

	static var gCurEditbox:Null<TextBox>;
	static var gCurHiliteButton:Null<Button>;
}

extern class UnicodeText {}

/** Where a list on screen is. Counts from 1, and null is none. **/
extern class ListLayout {
	@:native("FirstShownIdx") var firstShown:Int;
	@:native("SelectedIdx") var selected:Null<Int>;

	/** The line under the mouse. **/
	@:native("CursorIdx") var cursor:Null<Int>;
}

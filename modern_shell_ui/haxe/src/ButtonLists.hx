import menulib.Hooks;
import menulib.LuaList;
import menulib.LuaValue;
import menulib.Text;

/** The lists of buttons on the Campaign and Galactic Conquest pages: in a better order, with
	gaps between groups and a title on top. **/
class ButtonLists {
	static final campaignOrder = ["riseempire", "load_campaign", "campaign", "training", "spacetraining", "credits"];

	static final tidied:Array<ButtonList> = [];

	public static function start():Void
		Hooks.around("AddVerticalButtons", call -> {
			final list:Null<ButtonList> = call.arguments[1];
			if (list == null) return null;
			if (!tidied.contains(list)) {
				if (list == GameLists.ifs_sp_campaign_vbutton_layout) {
					sort(list, campaignOrder);
					tidy(list, "ifs.sp.campaign", ["training" => 16, "credits" => 28]);
				} else if (list == GameLists.ifs_sp_gc_vbutton_layout) {
					tidy(list, "ifs.meta.title", ["load" => 16]);
				}
			}
			if (!tidied.contains(list)) return null;
			return () -> {
				final box:ButtonBox = call.arguments[0];
				// so that its bar starts where the buttons do
				if (box.title != null) box.title.align = Left;
			};
		});

	/** `gaps`: the space above a button, by its tag. **/
	static function tidy(list:ButtonList, title:String, gaps:Map<String, Int>):Void {
		tidied.push(list);
		for (button in list.buttons) if (gaps.exists(button.tag)) button.gapAbove = gaps[button.tag];
		list.title = title;
		list.isLeftAligned = LuaValue.flag(true);
	}

	/** Others, such as those the 1.3 patch adds, go to the end. **/
	static function sort(list:ButtonList, order:Array<String>):Void {
		final all = [for (button in list.buttons) button];
		final sorted = [for (tag in order) for (button in all) if (button.tag == tag) button];
		for (button in all) if (!order.contains(button.tag)) sorted.push(button);
		list.buttons = LuaList.from(sorted);
	}
}

@:native("_G")
private extern class GameLists {
	static final ifs_sp_campaign_vbutton_layout:Null<ButtonList>;
	static final ifs_sp_gc_vbutton_layout:Null<ButtonList>;
}

private extern class ButtonList {
	@:native("buttonlist") var buttons:LuaList<ListedButton>;

	/** A text key. **/
	var title:String;

	@:native("LeftJustify") var isLeftAligned:LuaValue;
}

private extern class ListedButton {
	final tag:String;
	@:native("yAdd") var gapAbove:Float;
}

private extern class ButtonBox {
	@:native("_titlebar_") final title:Null<ListTitle>;
}

private extern class ListTitle extends Text {
	@:native("halign") var align:Align;
}

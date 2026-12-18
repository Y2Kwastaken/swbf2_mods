package vpm;

import menulib.Screen;
import vpm.MapGrid.GridLayout;

/** Instant Action and Create share the tables that say how their lists look, and both lists
	are not equally tall: this puts a screen's own numbers back each time it opens. **/
class OwnLayout {
	/** Call this when the screen's list is made, before the screen is added. **/
	public static function keep(screen:Screen, shared:GridLayout):Void {
		final rows = shared.rows;
		final page = shared.page;
		final firstRowY = shared.firstRowY;
		final gap = shared.gap;
		final sliderTop = shared.sliderTop;
		final sliderBottom = shared.sliderBottom;
		final lines = shared.lines;
		screen.onOpening(_ -> {
			shared.rows = rows;
			shared.page = page;
			shared.firstRowY = firstRowY;
			shared.gap = gap;
			(cast shared : SliderLayout).top = sliderTop;
			shared.sliderBottom = sliderBottom;
			shared.lines = lines;
			shared.firstShown = 1;
		});
	}
}

private extern class SliderLayout {
	@:native("slider_top") var top:Float;
}

import menulib.Button;
import menulib.LuaList;
import menulib.MenuFunctions;
import menulib.Screen;
import menulib.ScreenName;
import menulib.Text;

/** The first screen of Singleplayer and of Multiplayer: a row of big cards, and a wide button
	under it. `SingleplayerCards` and `MultiplayerCards` say what is on them. **/
abstract class CardScreen {
	// from the middle of the screen; a card's name is at 0, its icon above and the rest below
	static inline final CARD_WIDTH = 236;
	static inline final CARD_GAP = 14;
	static inline final CARD_TOP = -112;
	static inline final CARD_BOTTOM = 72;
	static inline final CARD_HEIGHT = CARD_BOTTOM - CARD_TOP;
	static inline final CARD_MIDDLE = (CARD_TOP + CARD_BOTTOM) / 2;
	static inline final BORDER = 14;
	static inline final BAR_Y = CARD_BOTTOM + 30;
	static inline final BAR_HEIGHT = 34;

	static inline final CARD_DEPTH = 230;
	static inline final ICON_DEPTH = 210;
	static inline final TEXT_DEPTH = 190;

	public final name:ScreenName;

	/** Null until it is made. **/
	public var screen(default, null):Null<Screen>;

	final cards:Array<Card>;
	final bar:Bar;

	/** The tag of the card with LAST PLAYED on it. **/
	var lastPlayed:Null<String>;

	function new(name:ScreenName, cards:Array<Card>, bar:Bar) {
		this.name = name;
		this.cards = cards;
		this.bar = bar;
	}

	/** Goes to these cards, or to where the player should be instead. **/
	public abstract function show():Void;

	/** Makes the screen. **/
	public abstract function build():Void;

	/** Opens what was picked. **/
	abstract function open(target:ScreenName):Void;

	/** For the Tab key. **/
	abstract function otherCards():CardScreen;

	function buildCards(o:ScreenOptions):Screen {
		final screen = this.screen = Screen.create(o);
		final center = screen.center;
		final pictures = new LitPictures(screen);
		final firstX = -(cards.length - 1) * (CARD_WIDTH + CARD_GAP) / 2;

		for (i => card in cards) {
			final x = firstX + i * (CARD_WIDTH + CARD_GAP);
			pictures.add(card.tag + "_card", card.tag, {
				texture: "bfm_card",
				x: x,
				y: CARD_MIDDLE,
				width: CARD_WIDTH,
				height: CARD_HEIGHT,
				depth: CARD_DEPTH,
			});
			pictures.add(card.tag + "_icon", card.tag, {
				texture: card.icon,
				x: x,
				y: -64,
				width: 72,
				height: 72,
				depth: ICON_DEPTH,
			});
			center.add(card.tag + "_desc", Text.create({
				text: card.description,
				x: x - CARD_WIDTH / 2 + BORDER,
				y: 22,
				width: CARD_WIDTH - 2 * BORDER,
				height: 60,
				align: Center,
				valign: Top,
				depth: TEXT_DEPTH,
				inGroup: true,
				animated: false,
			}));
			center.add(lastPlayedText(card), Text.create({
				text: "LAST PLAYED",
				x: x - CARD_WIDTH / 2 + BORDER,
				y: CARD_TOP + 8,
				width: CARD_WIDTH - 2 * BORDER,
				height: 14,
				align: Right,
				valign: Top,
				color: Accent.current.text,
				depth: TEXT_DEPTH,
				inGroup: true,
				animated: false,
			}));
			final button = Button.createPlain({
				tag: card.tag,
				key: card.nameKey,
				x: x,
				y: 0,
				width: CARD_WIDTH,
				height: CARD_HEIGHT,
			});
			button.label.fHotspotY = CARD_MIDDLE; // the name is not in the middle of the card
			if (i > 0) button.left = cards[i - 1].tag;
			if (i < cards.length - 1) button.right = cards[i + 1].tag;
			button.below = bar.tag;
			center.addButton(button);
		}

		pictures.add(bar.tag + "_card", bar.tag, {
			texture: "bfm_btn",
			x: firstX,
			y: BAR_Y,
			width: CARD_WIDTH,
			height: BAR_HEIGHT,
			depth: CARD_DEPTH,
		});
		final button = Button.createPlain({
			tag: bar.tag,
			key: bar.nameKey,
			x: firstX,
			y: BAR_Y,
			width: CARD_WIDTH,
			height: BAR_HEIGHT,
		});
		button.above = cards[0].tag;
		center.addButton(button);
		screen.currentButton = cards[0].tag;

		screen.onEnter((screen:Screen, _) -> {
			for (card in cards) screen.center.text(lastPlayedText(card)).visible = card.tag == lastPlayed;
		});
		screen.onClick(pick);
		// 1, 2 and 3 are the cards. (Nothing to type into here, so no need to check for that:
		// other screens can leave their text box in use.)
		screen.onKey((screen:Screen, key) -> {
			final card = cards[key - "1".code];
			if (card != null) return pick(screen, card.tag);
			if (key != Key.Tab) return false;
			MenuFunctions.ifelm_shellscreen_fnPlaySound(screen.acceptSound);
			otherCards().show();
			return true;
		});
		screen.add(name);
		return screen;
	}

	/** Opens what the button with this tag is for. False if it is not one of ours. **/
	function pick(screen:Screen, tag:Null<String>):Bool {
		final card = Lambda.find(cards, card -> card.tag == tag);
		if (card == null && tag != bar.tag) return false;
		if (card != null) lastPlayed = tag;
		MenuFunctions.ifelm_shellscreen_fnPlaySound(screen.acceptSound);
		clearPlaylist();
		open(card != null ? card.screen : bar.screen);
		return true;
	}

	static function clearPlaylist():Void
		PatchMenus.gPickedMapList = LuaList.from([]);

	static inline function lastPlayedText(card:Card):String
		return card.tag + "_last";
}

typedef Bar = {
	final tag:String;

	/** The text key of its name. **/
	final nameKey:String;

	/** What it opens. **/
	final screen:ScreenName;
}

typedef Card = Bar & {
	/** Its texture. **/
	final icon:String;

	final description:String;
}

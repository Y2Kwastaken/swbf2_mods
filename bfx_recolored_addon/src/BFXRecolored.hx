import bf2lib.Addon;
import bf2lib.Types;

/** Gives the converted maps that come with BFX eras their own color in the map list,
	instead of the orange of every addon map. **/
class BFXRecolored {
	static final MAP_COLOR:Color = {red: 120, green: 220, blue: 130};

	static final MAPS:Array<ConvertedMap> = [
		BespinCloudCity, BespinPlatforms, GeonosisSpire, KaminoTipocaCity, KashyyykDocks, KashyyykIslands, NabooPlains,
		NabooTheed, RhenVarCitadel, RhenVarHarbor, TatooineDuneSea, TatooineMosEisley, YavinArena,
	];

	static function main() {
		// Addons load in alphabetical order: the Z puts this one after the maps it colors
		final addon = new Addon("ZRC", {
			title: "BFX Recolored",
			version: "0.1",
			needs: [for (map in MAPS) map], // each map is an addon of its own, in a folder named after it
		});

		for (map in MAPS)
			addon.extendMap(map).color(MAP_COLOR);
	}
}

/** The maps, by their id in the map list. **/
enum abstract ConvertedMap(String) to String {
	var BespinCloudCity = "BCC";
	var BespinPlatforms = "BPF";
	var GeonosisSpire = "GNS";
	var KaminoTipocaCity = "KTC";
	var KashyyykDocks = "KSD";
	var KashyyykIslands = "KSI";
	var NabooPlains = "NBP";
	var NabooTheed = "NBT";
	var RhenVarCitadel = "RVC";
	var RhenVarHarbor = "RVH";
	var TatooineDuneSea = "TTD";
	var TatooineMosEisley = "TTM";
	var YavinArena = "Y4A";
}

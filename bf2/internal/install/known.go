package install

import "strings"

// What is ours, for every version we ever shipped. A reset has to find old installs that have no manifest, and it finds them by
// what is inside the files (the strings our loaders and DLLs carry) and by the names our files have always had.
//
// Nothing here is the payload's: an old version is found even when this pack does not carry that component any more.

type knownLoader struct {
	Component string
	Kind      string // custom_gc or user_script
	Marker    []string
}

var knownLoaders = []knownLoader{
	{"vpm", "custom_gc", []string{"vpm_LoaderSlot", "vpm_SaveSettings"}},
	{"msui", "custom_gc", []string{"bfm_LoaderSlot", "bfm_InGameLoaderSlot", "bfmenu_", "bfm_SaveSettings"}},
	{"msui", "user_script", []string{"bfm_LoaderSlot", "bfm_InGameLoaderSlot", "bfmenu_", "bfm_SaveSettings"}},
	{"cisplus", "user_script", []string{"bfx_cis_plus_LoaderSlot"}},
	{"laststand", "user_script", []string{"last_stand_LoaderSlot"}},
}

type knownDLL struct {
	Component string
	File      string
	Marker    []string
}

var knownDLLs = []knownDLL{
	{"vpm", "dinput8.dll", []string{"vpm_SaveSettings", "vpm_LoadSettings"}},
	{"msui", "dinput8.dll", []string{"bfm_SaveSettings", "bfm_LoadSettings", "bfmenu_"}},
	{"netfix", "dsound.dll", []string{"swbf2_netfix"}},
}

func isKnownDLL(file string) bool {
	for _, d := range knownDLLs {
		if strings.EqualFold(d.File, file) {
			return true
		}
	}
	return false
}

// Files in data/_lvl_pc that start with one of these are ours.
var knownPrefixes = []struct{ Component, Prefix string }{
	{"vpm", "vanilla_plus_menus"},
	{"msui", "modern_shell_ui"},
	{"cisplus", "bfx_cis_plus"},
	{"laststand", "last_stand"},
}

// Addons (folders in GameData/addon). Every one of ours has this string in its addme.script (bf2/internal/build/addme.lua).
// An empty marker: the folder's name is enough (BFX and Dark Times II are installed by their own installers, with other versions around).
// A mod outside of the pack need not be here: its own installer knows it (addonsOf).
type knownAddon struct{ Component, Folder, Marker string }

var knownAddons = []knownAddon{
	{"cvl", "CVL", "CVL: addon"},
	{"bdx", "BDX", "BDX: addon"},
	{"bfx", "BFX", ""},
	{"dt2", "BDT", ""},
}

// Folders under GameData (with /) that are ours.
var knownTrees = []struct{ Component, Path string }{
	{"bfx", "data/_lvl_pc/side/BFX"},
}

// Single files by name. Marker: strings that say it is the mod's (a slot file another mod may hold).
// Slot: the loader number, when the file is a menu loader (so removing it follows the loader rules).
var knownFiles = []struct {
	Component, Path string
	Marker          []string
	Kind            string
	Slot            int
}{
	{"bfx", "data/_lvl_pc/fpm/all/alltwilek.lvl", nil, "", 0},
	{"bfx", "data/_lvl_pc/fpm/cis/cisig88.lvl", nil, "", 0},
	{"bfx", "data/_lvl_pc/fpm/rep/repatrtdrv.lvl", nil, "", 0},
	{"bfx", "data/_lvl_pc/fpm/rep/repgree.lvl", nil, "", 0},
	{"bfx", "data/_lvl_pc/fpm/rep/repshadow.lvl", nil, "", 0},
	{"dt2", "data/_lvl_pc/custom_gc_11.lvl", []string{"Dark Times: The Rising Son"}, "custom_gc", 11},
}

// Settings and notes the player may want to keep: removed only when asked.
var knownSettings = []struct{ Component, File string }{
	{"vpm", "Vanilla_Plus_Menus.cfg"},
	{"msui", "Modern_Shell_UI.cfg"},
	{"msui", "Modern_Shell_UI.slots"},
}

// Names of components that only a reset knows (a mod we do not carry any more).
var legacyTitles = map[string]string{"msui": "Modern Shell UI (the old menu mod)"}

const (
	loaderMin = 11
	loaderMax = 20
	// loaders are tiny; a bigger file with our marker inside is something else
	loaderMaxSize = 8192
)

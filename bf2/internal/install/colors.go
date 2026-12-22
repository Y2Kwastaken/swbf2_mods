package install

import (
	"os"
	"path/filepath"
)

// The 1.3 patch draws every addon map orange, whatever color its mod gives it, while addon/AAA-v1.3patch/settings/noColors.txt exists.
// Conversion Lite tells its maps apart by color, so the file goes to mod_backups when it is installed or patched, and comes back when it
// is taken out. A player who switches the colors off again after that keeps them off: the copy in mod_backups says that it was done once.

const coloredMaps = "cvl" // the component

func (g Game) noColors() string       { return ci(g.addons(), "AAA-v1.3patch", "settings", "noColors.txt") }
func (g Game) noColorsBackup() string { return filepath.Join(g.backups(), "noColors.txt") }

// colorsOff says whether the map colors are off and we have not switched them on before.
func (x *run) colorsOff() bool {
	if !exists(x.g.noColors()) {
		return false
	}
	if exists(x.g.noColorsBackup()) {
		x.warn("The colors of the map list are switched off in the 1.3 patch: left as they are, because this pack has switched them on before.")
		return false
	}
	x.say("Switch the colors of the map list on again (they are off in the 1.3 patch, so every extra map is orange)")
	return true
}

func (x *run) colorsOn() {
	if x.colorsOff() {
		x.add("move "+x.rel(x.g.noColors())+" to mod_backups", func() error {
			// (in one step: a copy without the original gone would look like a player who wants them off)
			if err := os.MkdirAll(x.g.backups(), 0o755); err != nil {
				return err
			}
			return os.Rename(x.g.noColors(), x.g.noColorsBackup())
		})
	}
}

// restoreNoColors puts the player's own setting back.
func (x *run) restoreNoColors() {
	if !exists(x.g.noColorsBackup()) {
		return
	}
	x.add("put back the 1.3 patch's setting for the colors of the map list", func() error {
		if isDir(filepath.Dir(x.g.noColors())) && !exists(x.g.noColors()) {
			if err := copyFile(x.g.noColorsBackup(), x.g.noColors()); err != nil {
				return err
			}
		}
		if err := os.Remove(x.g.noColorsBackup()); err != nil {
			return err
		}
		os.Remove(x.g.backups()) // (when it is empty)
		return nil
	})
}

//go:build !windows

package gui

import "errors"

// pickFolder: off Windows the system's dialogs are asked for by apiBrowse (zenity, kdialog).
func pickFolder(title string) (string, error) { return "", errors.New("not on this system") }

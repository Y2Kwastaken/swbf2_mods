//go:build !windows

package gui

// notifyNoWindow: off Windows the program runs from a terminal that has printed the address.
func notifyNoWindow(url string) {}

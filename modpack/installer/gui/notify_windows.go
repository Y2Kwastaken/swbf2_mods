package gui

import (
	"syscall"
	"unsafe"
)

// notifyNoWindow tells the player where the page is when it did not open by itself: this program has no console to print the address in.
// It waits for the box to be closed, so it runs in a goroutine of its own.
func notifyNoWindow(url string) {
	text := "The window did not open by itself.\n\nOpen this address in your web browser (Ctrl+C copies this text):\n\n" + url +
		"\n\nWhat the program tried is in the file \"Battlefront Plus Pack - start log.txt\"."
	t, err1 := syscall.UTF16PtrFromString(text)
	c, err2 := syscall.UTF16PtrFromString("Battlefront Plus Pack")
	if err1 != nil || err2 != nil {
		return
	}
	const mbOK, mbIconInformation = 0x0, 0x40
	syscall.NewLazyDLL("user32.dll").NewProc("MessageBoxW").Call(0, uintptr(unsafe.Pointer(t)), uintptr(unsafe.Pointer(c)), mbOK|mbIconInformation)
}

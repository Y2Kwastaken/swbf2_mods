package gui

import (
	"errors"
	"runtime"
	"syscall"
	"unsafe"
)

// pickFolder shows the system's own folder dialog (shell32's SHBrowseForFolder, which Wine has too) and gives back the path, or "" when
// the player cancels. PowerShell is not needed for it, and Wine has none.
func pickFolder(title string) (string, error) {
	runtime.LockOSThread() // (the dialog and its COM state belong to one thread)
	defer runtime.UnlockOSThread()
	shell32 := syscall.NewLazyDLL("shell32.dll")
	ole32 := syscall.NewLazyDLL("ole32.dll")
	browse, toPath := shell32.NewProc("SHBrowseForFolderW"), shell32.NewProc("SHGetPathFromIDListW")
	free, init := ole32.NewProc("CoTaskMemFree"), ole32.NewProc("OleInitialize")
	if browse.Find() != nil || toPath.Find() != nil {
		return "", errors.New("no folder dialog in shell32")
	}
	init.Call(0)
	t, err := syscall.UTF16PtrFromString(title)
	if err != nil {
		return "", err
	}
	name := make([]uint16, 520)
	const (
		returnOnlyFSDirs = 0x1
		editBox          = 0x10
		newDialogStyle   = 0x40
	)
	info := struct {
		owner, root uintptr
		display     *uint16
		title       *uint16
		flags       uint32
		callback    uintptr
		param       uintptr
		image       int32
	}{display: &name[0], title: t, flags: returnOnlyFSDirs | editBox | newDialogStyle}
	pidl, _, _ := browse.Call(uintptr(unsafe.Pointer(&info)))
	if pidl == 0 {
		return "", nil // cancelled
	}
	defer free.Call(pidl)
	path := make([]uint16, 1040)
	if ok, _, _ := toPath.Call(pidl, uintptr(unsafe.Pointer(&path[0]))); ok == 0 {
		return "", errors.New("the dialog gave back something that is not a folder")
	}
	return syscall.UTF16ToString(path), nil
}

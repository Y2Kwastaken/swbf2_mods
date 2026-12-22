package install

import (
	"os/exec"
	"syscall"
)

// hidden keeps a console program from flashing a black box over the installer.
func hidden(c *exec.Cmd) *exec.Cmd {
	c.SysProcAttr = &syscall.SysProcAttr{HideWindow: true}
	return c
}

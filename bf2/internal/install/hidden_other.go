//go:build !windows

package install

import "os/exec"

func hidden(c *exec.Cmd) *exec.Cmd { return c }

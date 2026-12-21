package gui

import (
	"fmt"
	"os"
	"path/filepath"
	"sync"
	"time"
)

// The program is a window program on Windows (no console), so what it does while starting would be lost. It goes in a text file next to
// the program (the temp folder when that is not writable), made anew on each start.
var (
	logMu   sync.Mutex
	logPath string
)

func startLogPath() string {
	if exe, err := os.Executable(); err == nil {
		p := filepath.Join(filepath.Dir(exe), "Battlefront Plus Pack - start log.txt")
		if f, err := os.Create(p); err == nil {
			f.Close()
			return p
		}
	}
	p := filepath.Join(os.TempDir(), "Battlefront Plus Pack - start log.txt")
	if f, err := os.Create(p); err == nil {
		f.Close()
		return p
	}
	return ""
}

func logf(format string, a ...any) {
	logMu.Lock()
	defer logMu.Unlock()
	if logPath == "" {
		logPath = startLogPath()
	}
	if logPath == "" {
		return
	}
	if f, err := os.OpenFile(logPath, os.O_APPEND|os.O_WRONLY, 0o644); err == nil {
		fmt.Fprintf(f, "%s  %s\n", time.Now().Format("15:04:05"), fmt.Sprintf(format, a...))
		f.Close()
	}
}

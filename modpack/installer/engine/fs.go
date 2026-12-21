package engine

import (
	"bytes"
	"crypto/sha256"
	"encoding/hex"
	"io"
	"os"
	"path/filepath"
	"strings"
)

// ci finds a path under base whatever the capitals of its parts are (the game's folders are `_LVL_PC` on one PC and `_lvl_pc` on
// another). A part that is not there is written as given, so the result can be created.
func ci(base string, parts ...string) string {
	cur := base
	for _, p := range parts {
		for _, seg := range strings.Split(filepath.ToSlash(p), "/") {
			if seg == "" {
				continue
			}
			found := seg
			if entries, err := os.ReadDir(cur); err == nil {
				for _, e := range entries {
					if strings.EqualFold(e.Name(), seg) {
						found = e.Name()
						break
					}
				}
			}
			cur = filepath.Join(cur, found)
		}
	}
	return cur
}

func exists(p string) bool { _, err := os.Stat(p); return err == nil }

func isDir(p string) bool { st, err := os.Stat(p); return err == nil && st.IsDir() }

func sha256File(p string) (string, error) {
	f, err := os.Open(p)
	if err != nil {
		return "", err
	}
	defer f.Close()
	h := sha256.New()
	if _, err := io.Copy(h, f); err != nil {
		return "", err
	}
	return hex.EncodeToString(h.Sum(nil)), nil
}

// fileHas says whether the file (up to `limit` bytes of it) holds any of the strings.
func fileHas(p string, limit int64, any ...string) bool {
	f, err := os.Open(p)
	if err != nil {
		return false
	}
	defer f.Close()
	b, _ := io.ReadAll(io.LimitReader(f, limit))
	for _, s := range any {
		if bytes.Contains(b, []byte(s)) {
			return true
		}
	}
	return false
}

// copyFile writes to a temporary name and renames, so a stop in the middle never leaves half a file under the real name.
func copyFile(src, dst string) error {
	_, err := copyFileSum(src, dst, nil)
	return err
}

// copyFileSum is copyFile that also says the sha256 of what it wrote (no second read) and counts the bytes as they go.
func copyFileSum(src, dst string, progress func(n int64)) (string, error) {
	in, err := os.Open(src)
	if err != nil {
		return "", err
	}
	defer in.Close()
	if err := os.MkdirAll(filepath.Dir(dst), 0o755); err != nil {
		return "", err
	}
	tmp := dst + ".bfplus-tmp"
	out, err := os.Create(tmp)
	if err != nil {
		return "", err
	}
	h := sha256.New()
	var w io.Writer = io.MultiWriter(out, h)
	if progress != nil {
		w = io.MultiWriter(out, h, countWriter(progress))
	}
	if _, err := io.Copy(w, in); err != nil {
		out.Close()
		os.Remove(tmp)
		return "", err
	}
	if err := out.Close(); err != nil {
		os.Remove(tmp)
		return "", err
	}
	if err := os.Rename(tmp, dst); err != nil {
		return "", err
	}
	return hex.EncodeToString(h.Sum(nil)), nil
}

type countWriter func(n int64)

func (c countWriter) Write(b []byte) (int, error) { c(int64(len(b))); return len(b), nil }

// treeSize is the number of bytes in a folder.
func treeSize(dir string) int64 {
	var n int64
	filepath.Walk(dir, func(_ string, info os.FileInfo, err error) error {
		if err == nil && !info.IsDir() {
			n += info.Size()
		}
		return nil
	})
	return n
}

// copyTree copies a folder; it gives back path -> sha256 of what it wrote.
func copyTree(src, dst string, progress func(n int64)) (map[string]string, error) {
	written := map[string]string{}
	err := filepath.Walk(src, func(p string, info os.FileInfo, err error) error {
		if err != nil || info.IsDir() {
			return err
		}
		rel, _ := filepath.Rel(src, p)
		to := filepath.Join(dst, rel)
		sum, err := copyFileSum(p, to, progress)
		written[to] = sum
		return err
	})
	return written, err
}

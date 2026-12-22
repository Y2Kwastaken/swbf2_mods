package install

import (
	"encoding/json"
	"os"
	"path/filepath"
	"time"
)

const manifestName = "modpack_manifest.json"

// Manifest is what an install wrote down: so a repair and an uninstall know exactly what is ours, and a bug report says what was there.
type Manifest struct {
	Pack       string                       `json:"pack"`
	Version    string                       `json:"version"`
	Time       string                       `json:"time"`
	Components map[string]ManifestComponent `json:"components"`
}

type ManifestComponent struct {
	Version string            `json:"version"`
	Files   map[string]string `json:"files"` // path under GameData (with /) -> sha256
	Loaders []string          `json:"loaders,omitempty"`
	Patch   string            `json:"patch,omitempty"` // addon whose mission.lvl was replaced
}

func ReadManifest(g Game) (*Manifest, error) {
	b, err := os.ReadFile(filepath.Join(g.Root, manifestName))
	if err != nil {
		return nil, err
	}
	var m Manifest
	if err := json.Unmarshal(b, &m); err != nil {
		return nil, err
	}
	return &m, nil
}

func (m *Manifest) write(g Game) error {
	m.stamp()
	b, _ := json.MarshalIndent(m, "", "  ")
	return os.WriteFile(filepath.Join(g.Root, manifestName), b, 0o644)
}

func (m *Manifest) stamp() { m.Time = time.Now().Format(time.RFC3339) }

// ComponentVersion says what version of a component the manifest records ("" and false when it has none).
func (m *Manifest) ComponentVersion(id string) (string, bool) {
	if m == nil {
		return "", false
	}
	c, ok := m.Components[id]
	return c.Version, ok
}

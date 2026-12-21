// Package gui is the installer's window: a small web page served on this PC only (127.0.0.1, with a secret in the address), opened as
// an app window. Everything it does goes through the engine; the page only asks and shows.
package gui

import (
	"crypto/rand"
	"embed"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"net"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"strings"
	"sync"
	"time"

	"bfplus/engine"
)

// How long the program stays after the install has finished. The "All done" page says what happened and has a Close button: it is
// not needed for more than a read.
const afterDone = 90 * time.Second

//go:embed web/index.html
var web embed.FS

type server struct {
	payload    *engine.Payload
	payloadErr error
	token      string
	host       string
	quit       chan struct{}
	once       sync.Once

	mu       sync.Mutex
	lastPing time.Time
	pinged   bool
	doneAt   time.Time // when the install finished: the program does not wait for ever after that
	job      *job
}

type job struct {
	Lines   []string `json:"lines"`
	Total   int      `json:"total"`
	Percent int      `json:"percent"`
	Done    bool     `json:"done"`
	Error   string   `json:"error,omitempty"`
	Warn    []string `json:"warnings,omitempty"`
}

// Run opens the window and returns when it is closed.
func Run(payloadDir string, openWindow bool) error {
	s := &server{token: secret(), quit: make(chan struct{})}
	s.payload, s.payloadErr = engine.LoadPayload(payloadDir)
	ln, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		return err
	}
	s.host = ln.Addr().String()
	mux := http.NewServeMux()
	mux.HandleFunc("/", s.index)
	mux.HandleFunc("/api/init", s.guard(s.apiInit))
	mux.HandleFunc("/api/scan", s.guard(s.apiScan))
	mux.HandleFunc("/api/plan", s.guard(s.apiPlan))
	mux.HandleFunc("/api/apply", s.guard(s.apiApply))
	mux.HandleFunc("/api/progress", s.guard(s.apiProgress))
	mux.HandleFunc("/api/browse", s.guard(s.apiBrowse))
	mux.HandleFunc("/api/ping", s.guard(s.apiPing))
	mux.HandleFunc("/api/quit", s.guard(func(w http.ResponseWriter, r *http.Request) { s.stop(); reply(w, map[string]bool{"ok": true}) }))
	srv := &http.Server{Handler: mux}
	go srv.Serve(ln)
	url := fmt.Sprintf("http://%s/?t=%s", s.host, s.token)
	fmt.Println("Battlefront Plus Pack: " + url)
	logf("started on %s (%s/%s); the address is %s", s.host, runtime.GOOS, runtime.GOARCH, url)
	if s.payloadErr != nil {
		logf("the pack's files were not found: %v", s.payloadErr)
	}
	if openWindow {
		openApp(url)
		go func() { // no page asked for anything in a while: tell the player where it is
			time.Sleep(12 * time.Second)
			s.mu.Lock()
			pinged := s.pinged
			s.mu.Unlock()
			if !pinged {
				logf("no page has connected after 12 seconds")
				notifyNoWindow(url)
			}
		}()
	}
	go func() { // the page pings; when it stops (the window was closed) so does the program
		for {
			select {
			case <-s.quit:
				return
			case <-time.After(2 * time.Second):
				s.mu.Lock()
				gone := s.pinged && time.Since(s.lastPing) > 20*time.Second
				idle := !s.pinged && time.Since(s.lastPing) > 120*time.Second
				over := !s.doneAt.IsZero() && time.Since(s.doneAt) > afterDone // (a tab left open on "All done" must not keep this running)
				s.mu.Unlock()
				if gone || idle || over {
					logf("closing: window gone %v, nobody came %v, install finished a while ago %v", gone, idle, over)
					s.stop()
				}
			}
		}
	}()
	s.mu.Lock()
	s.lastPing = time.Now()
	s.mu.Unlock()
	<-s.quit
	time.Sleep(300 * time.Millisecond) // let the last answer out
	return srv.Close()
}

func (s *server) stop() { s.once.Do(func() { close(s.quit) }) }

func secret() string {
	b := make([]byte, 16)
	rand.Read(b)
	return hex.EncodeToString(b)
}

// guard: only this PC's own page may ask (the secret in the address, the host name checked against rebinding tricks).
func (s *server) guard(h http.HandlerFunc) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		if r.Host != s.host || r.Header.Get("X-Token") != s.token {
			http.Error(w, "no", http.StatusForbidden)
			return
		}
		h(w, r)
	}
}

func (s *server) index(w http.ResponseWriter, r *http.Request) {
	if r.Host != s.host || r.URL.Path != "/" || r.URL.Query().Get("t") != s.token {
		http.Error(w, "no", http.StatusForbidden)
		return
	}
	b, _ := web.ReadFile("web/index.html")
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	w.Header().Set("Cache-Control", "no-store")
	w.Write(b)
}

func reply(w http.ResponseWriter, v any) {
	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(v)
}

func fail(w http.ResponseWriter, err error) { reply(w, map[string]string{"error": err.Error()}) }

func (s *server) apiPing(w http.ResponseWriter, r *http.Request) {
	s.mu.Lock()
	s.pinged, s.lastPing = true, time.Now()
	s.mu.Unlock()
	reply(w, map[string]bool{"ok": true})
}

type compInfo struct {
	ID       string   `json:"id"`
	Title    string   `json:"title"`
	Version  string   `json:"version"`
	About    string   `json:"about"`
	Needs    []string `json:"needs"`
	Wants    []string `json:"wants"`
	Provides string   `json:"provides"`
	Size     int64    `json:"size"`
}

func (s *server) apiInit(w http.ResponseWriter, r *http.Request) {
	if s.payloadErr != nil {
		fail(w, fmt.Errorf("the pack's files were not found next to this program (the folder modpack_files). Unzip the whole download, then start it again. (%v)", s.payloadErr))
		return
	}
	var comps []compInfo
	for _, c := range s.payload.Components {
		comps = append(comps, compInfo{c.ID, c.Title, c.Version, c.About, orEmpty(c.Needs), orEmpty(c.Wants), c.Provides, c.Size})
	}
	names := map[string]string{}
	for _, n := range []string{engine.NeedPatch13, engine.NeedBFX, engine.NeedDT2} {
		names[n] = engine.NeedName(n)
	}
	reply(w, map[string]any{"needNames": names, "name": s.payload.Name, "version": s.payload.Version, "os": runtime.GOOS, "games": orEmpty(engine.FindGames()), "components": comps})
}

type req struct {
	Game           string   `json:"game"`
	Mode           string   `json:"mode"`
	Components     []string `json:"components"`
	DeleteSettings bool     `json:"deleteSettings"`
}

func decode(r *http.Request) (req, error) {
	var q req
	err := json.NewDecoder(http.MaxBytesReader(nil, r.Body, 1<<20)).Decode(&q)
	return q, err
}

func orEmpty(l []string) []string {
	if l == nil {
		return []string{}
	}
	return l
}

func (s *server) apiScan(w http.ResponseWriter, r *http.Request) {
	q, err := decode(r)
	if err != nil {
		fail(w, err)
		return
	}
	root, ok := engine.CheckFolder(q.Game)
	if !ok {
		fail(w, fmt.Errorf("That folder does not have BattlefrontII.exe in it. Pick the GameData folder of Star Wars Battlefront II (Classic), the one with BattlefrontII.exe."))
		return
	}
	rep, err := engine.Scan(engine.Game{Root: root}, s.payload)
	if err != nil {
		fail(w, err)
		return
	}
	type state struct {
		ID        string   `json:"id"`
		Installed string   `json:"installed"` // "" not there, "this pack 1.0", or "already in your game"
		Soft      []string `json:"soft"`      // what it can do without, and does with less (the page works out the rest)
	}
	var st []state
	for i := range s.payload.Components {
		c := &s.payload.Components[i]
		x := state{ID: c.ID, Soft: []string{}}
		if v, ok := rep.Manifest.ComponentVersion(c.ID); ok {
			x.Installed = "installed with this pack, version " + v
		} else if len(rep.Installed[c.ID]) > 0 {
			x.Installed = "already in your game"
		}
		st = append(st, x)
	}
	has := map[string]bool{}
	for _, n := range []string{engine.NeedPatch13, engine.NeedBFX, engine.NeedDT2} {
		has[n] = rep.Has(n)
	}
	reply(w, map[string]any{"game": root, "report": rep, "has": has, "states": st, "hasRecord": rep.Manifest != nil, "oldMenus": len(rep.Installed["msui"]) > 0})
}

func (s *server) options(q req) (engine.Game, engine.Options, error) {
	root, ok := engine.CheckFolder(q.Game)
	if !ok {
		return engine.Game{}, engine.Options{}, fmt.Errorf("that is not the game's folder")
	}
	return engine.Game{Root: root}, engine.Options{Mode: engine.Mode(q.Mode), Components: q.Components, DeleteSettings: q.DeleteSettings}, nil
}

func (s *server) apiPlan(w http.ResponseWriter, r *http.Request) {
	q, err := decode(r)
	if err != nil {
		fail(w, err)
		return
	}
	g, o, err := s.options(q)
	if err != nil {
		fail(w, err)
		return
	}
	o.DryRun = true
	plan, err := engine.Apply(g, s.payload, o)
	if err != nil {
		fail(w, err)
		return
	}
	reply(w, plan)
}

func (s *server) apiApply(w http.ResponseWriter, r *http.Request) {
	q, err := decode(r)
	if err != nil {
		fail(w, err)
		return
	}
	g, o, err := s.options(q)
	if err != nil {
		fail(w, err)
		return
	}
	s.mu.Lock()
	if s.job != nil && !s.job.Done {
		s.mu.Unlock()
		fail(w, fmt.Errorf("it is already working"))
		return
	}
	plan, _, perr := engine.MakePlan(g, s.payload, o)
	if perr != nil {
		s.mu.Unlock()
		fail(w, perr)
		return
	}
	j := &job{Total: len(plan.Steps)}
	s.job = j
	s.mu.Unlock()
	o.Progress = func(done, total int64) {
		s.mu.Lock()
		if total > 0 {
			j.Percent = int(100 * done / total)
		}
		s.mu.Unlock()
	}
	o.Log = func(line string) {
		s.mu.Lock()
		j.Lines = append(j.Lines, line)
		s.mu.Unlock()
	}
	go func() {
		p, err := engine.Apply(g, s.payload, o)
		s.mu.Lock()
		defer s.mu.Unlock()
		if p != nil {
			j.Warn = p.Warnings
		}
		if err != nil {
			j.Error = err.Error()
		}
		j.Done = true
		s.doneAt = time.Now()
		logf("the install finished (error: %v); the program closes itself in %d seconds", err, int(afterDone/time.Second))
	}()
	reply(w, map[string]bool{"ok": true})
}

func (s *server) apiProgress(w http.ResponseWriter, r *http.Request) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if s.job == nil {
		reply(w, job{})
		return
	}
	reply(w, s.job)
}

// apiBrowse asks the system for a folder.
func (s *server) apiBrowse(w http.ResponseWriter, r *http.Request) {
	var out []byte
	var err error
	switch runtime.GOOS {
	case "windows":
		var picked string
		picked, err = pickFolder("Pick the GameData folder of Star Wars Battlefront II (the one with BattlefrontII.exe)")
		out = []byte(picked)
		if err != nil { // no dialog in this system: PowerShell has one
			logf("the folder dialog did not open (%v), trying PowerShell", err)
			out, err = exec.Command("powershell", "-NoProfile", "-STA", "-Command",
				"Add-Type -AssemblyName System.Windows.Forms; $d = New-Object System.Windows.Forms.FolderBrowserDialog; "+
					"$d.Description = 'Pick the GameData folder of Star Wars Battlefront II (the one with BattlefrontII.exe)'; "+
					"if ($d.ShowDialog() -eq 'OK') { $d.SelectedPath }").Output()
		}
	default:
		if _, e := exec.LookPath("zenity"); e == nil {
			out, err = exec.Command("zenity", "--file-selection", "--directory", "--title=Pick the GameData folder (the one with BattlefrontII.exe)").Output()
		} else if _, e := exec.LookPath("kdialog"); e == nil {
			out, err = exec.Command("kdialog", "--getexistingdirectory", os.Getenv("HOME")).Output()
		} else {
			err = fmt.Errorf("no folder picker here")
		}
	}
	if err != nil {
		reply(w, map[string]string{"path": "", "error": "Type or paste the folder's path instead."})
		return
	}
	reply(w, map[string]string{"path": strings.TrimSpace(string(out))})
}

// openApp opens the page in a window of its own (a browser's app mode: no address bar, no tabs), or in the default browser.
func openApp(url string) {
	profile := filepath.Join(os.TempDir(), "bfplus-window")
	var cands [][]string
	app := []string{"--app=" + url, "--window-size=920,760", "--user-data-dir=" + profile, "--no-first-run", "--disable-extensions"}
	switch runtime.GOOS {
	case "windows":
		for _, p := range []string{`Microsoft\Edge\Application\msedge.exe`, `Google\Chrome\Application\chrome.exe`} {
			for _, env := range []string{"ProgramFiles(x86)", "ProgramFiles", "LocalAppData"} {
				if base := os.Getenv(env); base != "" {
					if _, err := os.Stat(filepath.Join(base, p)); err == nil {
						cands = append(cands, append([]string{filepath.Join(base, p)}, app...))
					}
				}
			}
		}
	default:
		for _, b := range []string{"chromium-browser", "chromium", "google-chrome", "google-chrome-stable", "microsoft-edge", "brave-browser"} {
			if p, err := exec.LookPath(b); err == nil {
				cands = append(cands, append([]string{p}, app...))
			}
		}
	}
	for _, c := range cands {
		cmd := exec.Command(c[0], c[1:]...)
		if err := cmd.Start(); err == nil {
			logf("opened the window with %s", c[0])
			go cmd.Wait()
			return
		} else {
			logf("could not start %s: %v", c[0], err)
		}
	}
	var cmd *exec.Cmd
	switch runtime.GOOS { // the default browser
	case "windows":
		cmd = exec.Command("rundll32", "url.dll,FileProtocolHandler", url)
	case "darwin":
		cmd = exec.Command("open", url)
	default:
		cmd = exec.Command("xdg-open", url)
	}
	if err := cmd.Start(); err != nil {
		logf("could not ask the system to open the page (%s): %v", filepath.Base(cmd.Path), err)
		return
	}
	logf("asked the system to open the page (%s)", filepath.Base(cmd.Path))
	go func() { // (a failure shows in what it says when it ends)
		if err := cmd.Wait(); err != nil {
			logf("%s ended with: %v", filepath.Base(cmd.Path), err)
		}
	}()
}

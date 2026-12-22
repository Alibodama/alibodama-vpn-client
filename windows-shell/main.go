// Alibodama is the small Windows shell of the Alibodama private connection app.
//
// It contains the Go core (web UI included) as an embedded executable,
// unpacks that core into a per-version runtime folder, starts it in app
// mode, and shows its local interface in a resizable Windows desktop
// WebView2 window with native minimize, maximize/restore, and fullscreen.
// The core and the UI are the same sources as the rest of this repository;
// there is no remote server and no update prompt.
package main

import (
	"crypto/sha256"
	_ "embed"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"strings"
	"sync/atomic"
	"syscall"
	"time"
	"unsafe"

	webview2 "github.com/jchv/go-webview2"
)

const (
	appName = "Alibodama"
	// CREATE_NO_WINDOW keeps the child core from ever flashing a console.
	createNoWindow = 0x08000000
)

// appVersion is set by the build scripts; the fallback keeps `go run` useful.
var appVersion = "1.0.0"

//go:embed assets/alibodma-vpn-core.exe
var coreEXE []byte

var logOut *os.File

func logf(format string, args ...any) {
	if logOut == nil {
		return
	}
	fmt.Fprintf(logOut, "%s "+format+"\n", append([]any{time.Now().Format(time.RFC3339)}, args...)...)
}

func main() {
	runtime.LockOSThread()
	opts := parseArgs(os.Args[1:])
	dataDir, err := chooseDataDir(opts)
	if err != nil {
		showError(appName, "Alibodama could not choose a writable data folder.\n\n"+err.Error())
		return
	}
	if err := os.MkdirAll(dataDir, 0o700); err != nil {
		showError(appName, "Alibodama could not create its data folder.\n\n"+err.Error())
		return
	}
	logOut, _ = os.OpenFile(filepath.Join(dataDir, "shell.log"), os.O_CREATE|os.O_APPEND|os.O_WRONLY, 0o600)
	if logOut != nil {
		defer logOut.Close()
	}
	logf("starting version=%s data=%s", appVersion, dataDir)

	if !claimInstance(dataDir) {
		focusExisting()
		return
	}

	corePath, err := extractCore()
	if err != nil {
		fatal("Alibodama could not unpack its engine.", err)
		return
	}
	base, err := prepareConfig(dataDir)
	if err != nil {
		fatal("Alibodama could not prepare its settings.", err)
		return
	}
	proc, err := startCore(corePath, dataDir)
	if err != nil {
		fatal("Alibodama could not start its engine.", err)
		return
	}
	var stopping atomic.Bool
	exitErr := make(chan error, 1)
	go func() { exitErr <- proc.wait() }()
	go func() {
		err := <-exitErr
		logf("core exited err=%v", err)
		if !stopping.Load() {
			showError(appName, "Alibodama's engine stopped unexpectedly. Please open the app again.\n\nDetails: "+filepath.Join(dataDir, "shell.log"))
		}
	}()

	if err := waitReady(base, 30*time.Second); err != nil {
		stopping.Store(true)
		proc.stop()
		fatal("Alibodama's engine did not become ready.", err)
		return
	}
	startURL, err := appLoginURL(base, dataDir)
	if err != nil {
		// A fresh copy has no dashboard password, so the page itself needs
		// no sign-in link; use it directly if link creation is unavailable.
		logf("login link unavailable, opening the app directly: %v", err)
		startURL = base + "/app/"
	}
	logf("opening %s", base+"/app/")

	w := webview2.NewWithOptions(webview2.WebViewOptions{
		AutoFocus: true,
		DataPath:  filepath.Join(dataDir, "WebView2"),
		WindowOptions: webview2.WindowOptions{
			Title:  appName,
			Width:  initialWindowWidth,
			Height: initialWindowHeight,
			IconId: 1,
			Center: false,
		},
	})
	if w == nil {
		stopping.Store(true)
		proc.stop()
		showError(appName, "Alibodama needs Microsoft Edge WebView2 Runtime.\n\nIt is included with Windows 10 and 11. If it is missing, install it from Microsoft's WebView2 page, then open Alibodama again.")
		return
	}
	defer w.Destroy()
	if err := configureWindow(w); err != nil {
		logf("desktop window setup failed: %v", err)
		w.SetSize(1280, 760, webview2.HintNone)
		w.SetSize(900, 600, webview2.HintMin)
	}
	// app.js uses this to hide browser-only controls and security notices.
	w.Init("window.__ALAM_APP__ = true;")
	w.Navigate(startURL)
	w.Run()

	stopping.Store(true)
	logf("window closed; stopping core")
	proc.stop()
	select {
	case <-proc.done:
	case <-time.After(6 * time.Second):
		logf("core did not stop in time")
	}
	logf("stopped")
}

type options struct {
	dataDir  string
	portable bool
}

func parseArgs(args []string) options {
	var o options
	for _, arg := range args {
		switch {
		case strings.HasPrefix(arg, "--data-dir="):
			o.dataDir = strings.TrimPrefix(arg, "--data-dir=")
		case arg == "--portable":
			o.portable = true
		}
	}
	return o
}

func chooseDataDir(o options) (string, error) {
	if strings.TrimSpace(o.dataDir) != "" {
		return filepath.Abs(o.dataDir)
	}
	if o.portable {
		exe, err := os.Executable()
		if err != nil {
			return "", err
		}
		return filepath.Join(filepath.Dir(exe), "user-data"), nil
	}
	dir, err := os.UserConfigDir()
	if err != nil {
		return "", err
	}
	return filepath.Join(dir, "Alibodama"), nil
}

func fatal(what string, err error) {
	logf("fatal: %s: %v", what, err)
	showError(appName, what+"\n\n"+err.Error()+"\n\nDetails: "+filepath.Join(logDirectory(), "shell.log"))
}

func logDirectory() string {
	if logOut != nil {
		return filepath.Dir(logOut.Name())
	}
	return "the Alibodama data folder"
}

// ------------------------------------------------------------- one copy

var (
	kernel32          = syscall.NewLazyDLL("kernel32.dll")
	user32            = syscall.NewLazyDLL("user32.dll")
	procCreateMutexW  = kernel32.NewProc("CreateMutexW")
	procFindWindowW   = user32.NewProc("FindWindowW")
	procShowWindow    = user32.NewProc("ShowWindow")
	procSetForeground = user32.NewProc("SetForegroundWindow")
	procMessageBoxW   = user32.NewProc("MessageBoxW")
)

func claimInstance(dataDir string) bool {
	sum := sha256.Sum256([]byte(strings.ToLower(dataDir)))
	name, _ := syscall.UTF16PtrFromString(`Local\Alibodama-` + hex.EncodeToString(sum[:8]))
	h, _, err := procCreateMutexW.Call(0, 1, uintptr(unsafePointer(name)))
	if h == 0 {
		logf("CreateMutex failed: %v", err)
		return true
	}
	// ERROR_ALREADY_EXISTS is reported by GetLastError, not the call's
	// third result, which may be nil on success.
	if errno, ok := err.(syscall.Errno); ok && errno == syscall.ERROR_ALREADY_EXISTS {
		return false
	}
	return true
}

func focusExisting() {
	title, _ := syscall.UTF16PtrFromString(appName)
	h, _, _ := procFindWindowW.Call(0, uintptr(unsafePointer(title)))
	if h != 0 {
		procShowWindow.Call(h, 9) // SW_RESTORE
		procSetForeground.Call(h)
	}
}

func showError(title, text string) {
	t, _ := syscall.UTF16PtrFromString(title)
	m, _ := syscall.UTF16PtrFromString(text)
	procMessageBoxW.Call(0, uintptr(unsafePointer(m)), uintptr(unsafePointer(t)), 0x10) // MB_ICONERROR
}

// unsafePointer is kept in one tiny helper so the syscall calls above stay
// readable; every pointer refers to a Go string that stays alive for the call.
func unsafePointer(p *uint16) unsafe.Pointer { return unsafe.Pointer(p) }

// --------------------------------------------------------------- engine

func extractCore() (string, error) {
	if len(coreEXE) < 1<<20 {
		return "", errors.New("the embedded engine is missing")
	}
	cache, err := os.UserCacheDir()
	if err != nil {
		cache = os.TempDir()
	}
	sum := sha256.Sum256(coreEXE)
	dir := filepath.Join(cache, "Alibodama", "runtime", hex.EncodeToString(sum[:8]))
	path := filepath.Join(dir, "alibodma-vpn-core.exe")
	if info, err := os.Stat(path); err == nil && info.Size() == int64(len(coreEXE)) {
		return path, nil
	}
	if err := os.MkdirAll(dir, 0o700); err != nil {
		return "", err
	}
	tmp, err := os.CreateTemp(dir, "core-*.tmp")
	if err != nil {
		return "", err
	}
	name := tmp.Name()
	defer os.Remove(name)
	if _, err := tmp.Write(coreEXE); err != nil {
		tmp.Close()
		return "", err
	}
	if err := tmp.Close(); err != nil {
		return "", err
	}
	_ = os.Remove(path)
	if err := os.Rename(name, path); err != nil {
		return "", err
	}
	return path, nil
}

type coreProcess struct {
	cmd   *exec.Cmd
	stdin io.WriteCloser
	log   *os.File
	done  chan struct{}
}

func startCore(corePath, dataDir string) (*coreProcess, error) {
	cmd := exec.Command(corePath, "-app", "-data-dir", dataDir)
	cmd.Dir = filepath.Dir(corePath)
	cmd.SysProcAttr = &syscall.SysProcAttr{HideWindow: true, CreationFlags: createNoWindow}
	stdin, err := cmd.StdinPipe()
	if err != nil {
		return nil, err
	}
	logPath := filepath.Join(dataDir, "core-process.log")
	log, err := os.OpenFile(logPath, os.O_CREATE|os.O_APPEND|os.O_WRONLY, 0o600)
	if err != nil {
		return nil, err
	}
	cmd.Stdout = log
	cmd.Stderr = log
	if err := cmd.Start(); err != nil {
		log.Close()
		return nil, err
	}
	return &coreProcess{cmd: cmd, stdin: stdin, log: log, done: make(chan struct{})}, nil
}

func (p *coreProcess) wait() error {
	err := p.cmd.Wait()
	p.log.Close()
	close(p.done)
	return err
}

func (p *coreProcess) stop() {
	// Closing the pipe asks the core to restore the system proxy and exit.
	_ = p.stdin.Close()
	select {
	case <-p.done:
	case <-time.After(6 * time.Second):
		_ = p.cmd.Process.Kill()
	}
}

// --------------------------------------------------------------- config

const systemProxyDefaultMarker = ".system-proxy-default-v1"

type fileConfig struct {
	Dashboard struct {
		Listen string `json:"listen"`
	} `json:"dashboard"`
}

// prepareConfig writes the private loopback listeners. The Windows app is a
// system-wide VPN by default: a successful in-app ping alone is not enough,
// because Windows browsers and other applications only use the tunnel when
// the system proxy points at its local HTTP/SOCKS port.
func prepareConfig(dataDir string) (string, error) {
	path := filepath.Join(dataDir, "config.json")
	marker := filepath.Join(dataDir, systemProxyDefaultMarker)
	listen := ""
	if data, err := os.ReadFile(path); err == nil {
		var cfg fileConfig
		if err := json.Unmarshal(data, &cfg); err != nil {
			return "", fmt.Errorf("reading %s: %w", path, err)
		}
		listen = cfg.Dashboard.Listen
		if err := enableSystemProxyOnce(path, marker, data); err != nil {
			return "", err
		}
	} else if !errors.Is(err, os.ErrNotExist) {
		return "", err
	} else {
		dashboard := freePort()
		proxy := freePort()
		cfg := map[string]any{
			"dashboard":    map[string]any{"enabled": true, "listen": fmt.Sprintf("127.0.0.1:%d", dashboard)},
			"proxy":        map[string]any{"listen": fmt.Sprintf("127.0.0.1:%d", proxy)},
			"system_proxy": map[string]any{"mode": "set"},
		}
		data, _ := json.MarshalIndent(cfg, "", "  ")
		if err := os.WriteFile(path, append(data, '\n'), 0o600); err != nil {
			return "", err
		}
		listen = fmt.Sprintf("127.0.0.1:%d", dashboard)
		if err := markSystemProxyDefault(marker); err != nil {
			return "", err
		}
	}
	if strings.TrimSpace(listen) == "" {
		listen = "127.0.0.1:10820"
	}
	return loopbackURL(listen)
}

// enableSystemProxyOnce upgrades a config made by the earlier Windows shell,
// which left system_proxy.mode at the core's server-oriented "clear" default.
// The marker makes this a one-time upgrade: a later deliberate choice of
// "Proxy only" or TUN is never overwritten on the next launch.
func enableSystemProxyOnce(path, marker string, data []byte) error {
	if _, err := os.Stat(marker); err == nil {
		return nil
	} else if !errors.Is(err, os.ErrNotExist) {
		return err
	}
	var doc map[string]any
	if err := json.Unmarshal(data, &doc); err != nil {
		return fmt.Errorf("reading %s: %w", path, err)
	}
	mode := ""
	if sp, ok := doc["system_proxy"].(map[string]any); ok {
		mode, _ = sp["mode"].(string)
	}
	if mode == "" || mode == "clear" {
		sp, ok := doc["system_proxy"].(map[string]any)
		if !ok {
			sp = map[string]any{}
		}
		sp["mode"] = "set"
		doc["system_proxy"] = sp
		out, err := json.MarshalIndent(doc, "", "  ")
		if err != nil {
			return err
		}
		if err := os.WriteFile(path, append(out, '\n'), 0o600); err != nil {
			return err
		}
	}
	return markSystemProxyDefault(marker)
}

func markSystemProxyDefault(marker string) error {
	return os.WriteFile(marker, []byte("Windows system-proxy default applied once.\n"), 0o600)
}

func freePort() int {
	ln, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		return 10820
	}
	defer ln.Close()
	return ln.Addr().(*net.TCPAddr).Port
}

func loopbackURL(listen string) (string, error) {
	host, port, err := net.SplitHostPort(listen)
	if err != nil {
		return "", fmt.Errorf("invalid dashboard address %q", listen)
	}
	ip := net.ParseIP(host)
	if host == "" || (ip != nil && ip.IsUnspecified()) || (ip == nil && !strings.EqualFold(host, "localhost")) {
		host = "127.0.0.1"
	}
	if strings.EqualFold(host, "localhost") {
		host = "127.0.0.1"
	}
	return "http://" + net.JoinHostPort(host, port), nil
}

func waitReady(base string, timeout time.Duration) error {
	client := &http.Client{Timeout: 800 * time.Millisecond}
	deadline := time.Now().Add(timeout)
	var last error
	for time.Now().Before(deadline) {
		resp, err := client.Get(base + "/api/session")
		if err == nil {
			resp.Body.Close()
			if resp.StatusCode == http.StatusOK {
				return nil
			}
			last = fmt.Errorf("dashboard answered HTTP %d", resp.StatusCode)
		} else {
			last = err
		}
		time.Sleep(200 * time.Millisecond)
	}
	if last == nil {
		last = errors.New("timed out")
	}
	return last
}

// appLoginURL uses the core's one-time local sign-in link. That link works
// with or without a dashboard password and keeps the app signed in even
// when the user has protected the web page with a login.
func appLoginURL(base, dataDir string) (string, error) {
	token, err := os.ReadFile(filepath.Join(dataDir, "local-api.token"))
	if err != nil {
		return "", err
	}
	req, err := http.NewRequest(http.MethodPost, base+"/api/session/link", strings.NewReader("{}"))
	if err != nil {
		return "", err
	}
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("X-Local-Token", strings.TrimSpace(string(token)))
	client := &http.Client{Timeout: 3 * time.Second}
	resp, err := client.Do(req)
	if err != nil {
		return "", err
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return "", fmt.Errorf("sign-in link answered HTTP %d", resp.StatusCode)
	}
	var body struct {
		Path string `json:"path"`
	}
	if err := json.NewDecoder(resp.Body).Decode(&body); err != nil {
		return "", err
	}
	if !strings.HasPrefix(body.Path, "/app/") {
		return "", errors.New("unexpected sign-in path")
	}
	return base + body.Path, nil
}

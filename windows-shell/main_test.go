package main

import (
	"encoding/json"
	"os"
	"path/filepath"
	"testing"
)

func readTestConfig(t *testing.T, dir string) map[string]any {
	t.Helper()
	data, err := os.ReadFile(filepath.Join(dir, "config.json"))
	if err != nil {
		t.Fatal(err)
	}
	var doc map[string]any
	if err := json.Unmarshal(data, &doc); err != nil {
		t.Fatal(err)
	}
	return doc
}

func modeOf(doc map[string]any) string {
	sp, _ := doc["system_proxy"].(map[string]any)
	mode, _ := sp["mode"].(string)
	return mode
}

// A new Windows profile must route the whole device through the tunnel:
// leaving the core's "clear" default makes ping work while Windows apps
// keep using the ordinary connection.
func TestPrepareConfigDefaultsToWholeDevice(t *testing.T) {
	dir := t.TempDir()
	if _, err := prepareConfig(dir); err != nil {
		t.Fatal(err)
	}
	if mode := modeOf(readTestConfig(t, dir)); mode != "set" {
		t.Fatalf("system_proxy.mode = %q, want set", mode)
	}
	if _, err := os.Stat(filepath.Join(dir, systemProxyDefaultMarker)); err != nil {
		t.Fatalf("migration marker: %v", err)
	}
}

// The profile made by the earlier Windows shell has no usable system-proxy
// choice, so it is upgraded once; later explicit choices are kept.
func TestPrepareConfigUpgradesEarlierProfileOnce(t *testing.T) {
	dir := t.TempDir()
	path := filepath.Join(dir, "config.json")
	old := []byte("{\"dashboard\":{\"enabled\":true,\"listen\":\"127.0.0.1:10820\"},\"proxy\":{\"listen\":\"127.0.0.1:10810\"}}\n")
	if err := os.WriteFile(path, old, 0o600); err != nil {
		t.Fatal(err)
	}
	if _, err := prepareConfig(dir); err != nil {
		t.Fatal(err)
	}
	if mode := modeOf(readTestConfig(t, dir)); mode != "set" {
		t.Fatalf("upgraded mode = %q, want set", mode)
	}

	// A later deliberate switch to manual proxy must survive a restart.
	doc := readTestConfig(t, dir)
	doc["system_proxy"] = map[string]any{"mode": "clear"}
	data, _ := json.Marshal(doc)
	if err := os.WriteFile(path, data, 0o600); err != nil {
		t.Fatal(err)
	}
	if _, err := prepareConfig(dir); err != nil {
		t.Fatal(err)
	}
	if mode := modeOf(readTestConfig(t, dir)); mode != "clear" {
		t.Fatalf("explicit mode = %q, want clear", mode)
	}
}

// A profile with an explicit earlier mode is still upgraded only once.
func TestPrepareConfigKeepsChosenNonClearMode(t *testing.T) {
	dir := t.TempDir()
	path := filepath.Join(dir, "config.json")
	if err := os.WriteFile(path, []byte(`{"system_proxy":{"mode":"tun"}}`), 0o600); err != nil {
		t.Fatal(err)
	}
	if _, err := prepareConfig(dir); err != nil {
		t.Fatal(err)
	}
	if mode := modeOf(readTestConfig(t, dir)); mode != "tun" {
		t.Fatalf("mode = %q, want tun", mode)
	}
}

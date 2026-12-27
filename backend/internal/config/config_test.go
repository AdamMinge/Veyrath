package config

import (
	"log/slog"
	"strings"
	"testing"
	"time"
)

func load(env map[string]string) (Config, error) {
	return Load(func(name string) string { return env[name] })
}

func TestLoadDefaults(t *testing.T) {
	cfg, err := load(map[string]string{
		"POSTGRES_USER": "u", "POSTGRES_PASSWORD": "p", "POSTGRES_DB": "d",
	})
	if err != nil {
		t.Fatal(err)
	}
	if cfg.ListenAddress != "127.0.0.1:8080" {
		t.Errorf("ListenAddress = %q, want a loopback address by default", cfg.ListenAddress)
	}
	if cfg.LogLevel != slog.LevelInfo || cfg.RequestTimeout != 5*time.Second || cfg.Database.Port != 5432 {
		t.Errorf("unexpected defaults: %+v", cfg)
	}
}

func TestLoadOverrides(t *testing.T) {
	cfg, err := load(map[string]string{
		"POSTGRES_USER": "u", "POSTGRES_PASSWORD": "p", "POSTGRES_DB": "d",
		"POSTGRES_HOST": "db", "POSTGRES_PORT": "6000",
		"VEYRATH_BACKEND_LISTEN_ADDRESS":  ":9000",
		"VEYRATH_BACKEND_LOG_LEVEL":       "debug",
		"VEYRATH_BACKEND_REQUEST_TIMEOUT": "250ms",
	})
	if err != nil {
		t.Fatal(err)
	}
	if cfg.ListenAddress != ":9000" || cfg.LogLevel != slog.LevelDebug ||
		cfg.RequestTimeout != 250*time.Millisecond ||
		cfg.Database.Host != "db" || cfg.Database.Port != 6000 {
		t.Errorf("overrides not applied: %+v", cfg)
	}
}

func TestLoadReportsEveryProblem(t *testing.T) {
	_, err := load(map[string]string{
		"POSTGRES_USER": "u", "POSTGRES_DB": "d",
		"POSTGRES_PORT":                    "0",
		"VEYRATH_BACKEND_LOG_LEVEL":        "loud",
		"VEYRATH_BACKEND_SHUTDOWN_TIMEOUT": "-1s",
	})
	if err == nil {
		t.Fatal("invalid configuration was accepted")
	}
	for _, name := range []string{
		"POSTGRES_PASSWORD", "POSTGRES_PORT",
		"VEYRATH_BACKEND_LOG_LEVEL", "VEYRATH_BACKEND_SHUTDOWN_TIMEOUT",
	} {
		if !strings.Contains(err.Error(), name) {
			t.Errorf("error does not mention %s: %v", name, err)
		}
	}
}

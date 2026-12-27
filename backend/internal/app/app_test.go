package app

import (
	"context"
	"log/slog"
	"net"
	"net/http"
	"testing"
	"time"

	"veyrath/backend/internal/config"
	"veyrath/backend/internal/testdb"
)

// start runs the backend on a free port and returns its URL and a function that
// stops it and returns the result of serve.
func start(t *testing.T, db config.Database) (string, func() error) {
	t.Helper()
	listener, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	cfg := config.Config{RequestTimeout: 2 * time.Second, ShutdownTimeout: 2 * time.Second, Database: db}
	ctx, cancel := context.WithCancel(t.Context())
	done := make(chan error, 1)
	go func() { done <- serve(ctx, listener, cfg, slog.New(slog.DiscardHandler)) }()
	return "http://" + listener.Addr().String(), func() error {
		cancel()
		select {
		case err := <-done:
			return err
		case <-time.After(5 * time.Second):
			t.Fatal("backend did not stop")
			return nil
		}
	}
}

// client opens one connection per request. The default client may leave a spare,
// unused connection behind, for which http.Server.Shutdown waits five seconds.
var client = http.Client{Transport: &http.Transport{DisableKeepAlives: true}}

func status(t *testing.T, url string) int {
	t.Helper()
	response, err := client.Get(url)
	if err != nil {
		t.Fatal(err)
	}
	defer response.Body.Close()
	return response.StatusCode
}

func TestServeIsReadyWithDatabaseAndStopsGracefully(t *testing.T) {
	url, stop := start(t, testdb.New(t))
	if got := status(t, url+"/healthz"); got != http.StatusOK {
		t.Errorf("/healthz = %d", got)
	}
	if got := status(t, url+"/readyz"); got != http.StatusOK {
		t.Errorf("/readyz = %d", got)
	}
	if err := stop(); err != nil {
		t.Errorf("shutdown: %v", err)
	}
	if _, err := client.Get(url + "/healthz"); err == nil {
		t.Error("still serving after shutdown")
	}
}

func TestServeStaysAliveWithoutDatabase(t *testing.T) {
	url, stop := start(t, config.Database{
		Host: "127.0.0.1", Port: 1, User: "u", Password: "p", Name: "d",
		SSLMode: "disable", MaxConnections: 1, ConnectTimeout: time.Second,
	})
	if got := status(t, url+"/healthz"); got != http.StatusOK {
		t.Errorf("/healthz = %d", got)
	}
	if got := status(t, url+"/readyz"); got != http.StatusServiceUnavailable {
		t.Errorf("/readyz = %d", got)
	}
	if err := stop(); err != nil {
		t.Errorf("shutdown: %v", err)
	}
}

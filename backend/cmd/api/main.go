// Command api runs the Veyrath backend.
//
//	api serve                      run the HTTP API (default)
//	api migrate up|down|status     manage the database schema
package main

import (
	"context"
	"fmt"
	"log/slog"
	"os"
	"os/signal"
	"syscall"

	"veyrath/backend/internal/app"
	"veyrath/backend/internal/config"
)

func main() {
	if err := run(os.Args[1:]); err != nil {
		slog.New(slog.NewJSONHandler(os.Stdout, nil)).Error("backend failed", "error", err)
		os.Exit(1)
	}
}

func run(args []string) error {
	cfg, err := config.Load(os.Getenv)
	if err != nil {
		return fmt.Errorf("invalid configuration: %w", err)
	}
	logger := slog.New(slog.NewJSONHandler(os.Stdout, &slog.HandlerOptions{Level: cfg.LogLevel}))
	ctx, stop := signal.NotifyContext(context.Background(), syscall.SIGINT, syscall.SIGTERM)
	defer stop()

	switch {
	case len(args) == 0, len(args) == 1 && args[0] == "serve":
		return app.Serve(ctx, cfg, logger)
	case len(args) == 2 && args[0] == "migrate":
		return app.Migrate(ctx, cfg, logger, args[1])
	default:
		return fmt.Errorf("unknown arguments %q, want: serve | migrate up|down|status", args)
	}
}

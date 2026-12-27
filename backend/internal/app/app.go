// Package app assembles the backend and controls its lifecycle.
package app

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"net"
	"net/http"
	"time"

	"veyrath/backend/internal/config"
	"veyrath/backend/internal/database"
	"veyrath/backend/internal/transport"
	"veyrath/backend/migrations"
)

// Serve runs the HTTP API until ctx is cancelled, then shuts down gracefully.
func Serve(ctx context.Context, cfg config.Config, logger *slog.Logger) error {
	listener, err := net.Listen("tcp", cfg.ListenAddress)
	if err != nil {
		return err
	}
	return serve(ctx, listener, cfg, logger)
}

func serve(ctx context.Context, listener net.Listener, cfg config.Config, logger *slog.Logger) error {
	pool, err := database.Open(ctx, cfg.Database)
	if err != nil {
		return errors.Join(err, listener.Close())
	}
	defer pool.Close()

	server := &http.Server{
		Handler:           transport.NewHandler(logger, cfg.RequestTimeout, pool.Ping),
		ReadHeaderTimeout: cfg.RequestTimeout,
		ReadTimeout:       cfg.RequestTimeout,
		// Leaves time to report that the request context has expired.
		WriteTimeout: 2 * cfg.RequestTimeout,
		IdleTimeout:  time.Minute,
		ErrorLog:     slog.NewLogLogger(logger.Handler(), slog.LevelWarn),
	}
	failed := make(chan error, 1)
	go func() { failed <- server.Serve(listener) }()
	logger.Info("backend listening", "address", listener.Addr().String())

	select {
	case err := <-failed:
		return err
	case <-ctx.Done():
	}

	logger.Info("backend shutting down")
	shutdownCtx, cancel := context.WithTimeout(context.WithoutCancel(ctx), cfg.ShutdownTimeout)
	defer cancel()
	if err := server.Shutdown(shutdownCtx); err != nil {
		return fmt.Errorf("graceful shutdown: %w", err)
	}
	logger.Info("backend stopped")
	return nil
}

// Migrate runs a migration command: up, down or status.
func Migrate(ctx context.Context, cfg config.Config, logger *slog.Logger, command string) error {
	pool, err := database.Open(ctx, cfg.Database)
	if err != nil {
		return err
	}
	defer pool.Close()
	migrator, err := database.NewMigrator(pool, migrations.FS, logger)
	if err != nil {
		return err
	}
	switch command {
	case "up":
		return migrator.Up(ctx)
	case "down":
		return migrator.Down(ctx)
	case "status":
		return migrator.Status(ctx)
	default:
		return fmt.Errorf("unknown migration command %q, want up, down or status", command)
	}
}

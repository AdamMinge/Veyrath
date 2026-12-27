package database

import (
	"context"
	"errors"
	"fmt"
	"io/fs"
	"log/slog"

	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/jackc/pgx/v5/stdlib"
	"github.com/pressly/goose/v3"
	"github.com/pressly/goose/v3/lock"
)

// Migrator applies the SQL migrations in a file system to a database.
type Migrator struct {
	provider *goose.Provider
	logger   *slog.Logger
}

// NewMigrator returns a Migrator that uses pool. Concurrent migrators are
// serialized by a PostgreSQL advisory lock.
func NewMigrator(pool *pgxpool.Pool, migrations fs.FS, logger *slog.Logger) (*Migrator, error) {
	// Retry every second, for up to five minutes, while another migrator runs.
	locker, err := lock.NewPostgresSessionLocker(lock.WithLockTimeout(1, 300))
	if err != nil {
		return nil, err
	}
	provider, err := goose.NewProvider(
		goose.DialectPostgres, stdlib.OpenDBFromPool(pool), migrations, goose.WithSessionLocker(locker),
	)
	if err != nil {
		return nil, fmt.Errorf("load migrations: %w", err)
	}
	return &Migrator{provider: provider, logger: logger}, nil
}

// Up applies all pending migrations.
func (m *Migrator) Up(ctx context.Context) error {
	results, err := m.provider.Up(ctx)
	for _, result := range results {
		m.logger.Info("migration applied", "file", result.Source.Path, "duration", result.Duration.String())
	}
	if err != nil {
		return fmt.Errorf("apply migrations: %w", err)
	}
	return m.logVersion(ctx)
}

// Down reverts the most recent migration, if there is one.
func (m *Migrator) Down(ctx context.Context) error {
	result, err := m.provider.Down(ctx)
	if errors.Is(err, goose.ErrNoNextVersion) {
		m.logger.Info("no migration to revert")
		return nil
	}
	if err != nil {
		return fmt.Errorf("revert migration: %w", err)
	}
	m.logger.Info("migration reverted", "file", result.Source.Path)
	return m.logVersion(ctx)
}

// Status logs the state of every migration.
func (m *Migrator) Status(ctx context.Context) error {
	statuses, err := m.provider.Status(ctx)
	if err != nil {
		return fmt.Errorf("read migration status: %w", err)
	}
	for _, status := range statuses {
		m.logger.Info("migration", "file", status.Source.Path, "state", string(status.State))
	}
	return m.logVersion(ctx)
}

func (m *Migrator) logVersion(ctx context.Context) error {
	version, err := m.provider.GetDBVersion(ctx)
	if err != nil {
		return fmt.Errorf("read database version: %w", err)
	}
	m.logger.Info("database version", "version", version)
	return nil
}

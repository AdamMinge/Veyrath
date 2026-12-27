package database_test

import (
	"context"
	"log/slog"
	"sync"
	"testing"
	"testing/fstest"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"

	"veyrath/backend/internal/config"
	"veyrath/backend/internal/database"
	"veyrath/backend/internal/testdb"
	"veyrath/backend/migrations"
)

func open(t *testing.T, cfg config.Database) *pgxpool.Pool {
	t.Helper()
	pool, err := database.Open(t.Context(), cfg)
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(pool.Close)
	return pool
}

func tableExists(t *testing.T, pool *pgxpool.Pool, name string) bool {
	t.Helper()
	var exists bool
	err := pool.QueryRow(t.Context(), "SELECT to_regclass($1) IS NOT NULL", name).Scan(&exists)
	if err != nil {
		t.Fatal(err)
	}
	return exists
}

func TestConnectivity(t *testing.T) {
	pool := open(t, testdb.New(t))
	if err := pool.Ping(t.Context()); err != nil {
		t.Fatal(err)
	}
}

func TestUnreachableDatabaseFailsOnPingOnly(t *testing.T) {
	pool := open(t, config.Database{
		// Reserved characters in credentials must not corrupt the address.
		Host: "127.0.0.1", Port: 1, User: "us@er", Password: "p@ss/w:rd?#%", Name: "d",
		SSLMode: "disable", MaxConnections: 1, ConnectTimeout: time.Second,
	})
	if got := pool.Config().ConnConfig.Password; got != "p@ss/w:rd?#%" {
		t.Errorf("password was altered: %q", got)
	}
	if err := pool.Ping(t.Context()); err == nil {
		t.Fatal("ping succeeded without a database")
	}
}

func TestProjectMigrationsApplyAndRevert(t *testing.T) {
	pool := open(t, testdb.New(t))
	migrator, err := database.NewMigrator(pool, migrations.FS, slog.New(slog.DiscardHandler))
	if err != nil {
		t.Fatal(err)
	}
	for _, step := range []struct {
		name string
		run  func(context.Context) error
	}{
		{"up", migrator.Up}, {"up again", migrator.Up}, {"status", migrator.Status},
		{"down", migrator.Down}, {"up after down", migrator.Up},
	} {
		if err := step.run(t.Context()); err != nil {
			t.Fatalf("%s: %v", step.name, err)
		}
	}
	if !tableExists(t, pool, "goose_db_version") {
		t.Error("migration tracking table is missing")
	}
}

func TestMigrationChangesSchema(t *testing.T) {
	pool := open(t, testdb.New(t))
	files := fstest.MapFS{"00001_example.sql": {Data: []byte(
		"-- +goose Up\nCREATE TABLE example (id int);\n-- +goose Down\nDROP TABLE example;\n",
	)}}
	migrator, err := database.NewMigrator(pool, files, slog.New(slog.DiscardHandler))
	if err != nil {
		t.Fatal(err)
	}
	if err := migrator.Up(t.Context()); err != nil {
		t.Fatal(err)
	}
	if !tableExists(t, pool, "example") {
		t.Error("table is missing after Up")
	}
	if err := migrator.Down(t.Context()); err != nil {
		t.Fatal(err)
	}
	if tableExists(t, pool, "example") {
		t.Error("table still exists after Down")
	}
	if err := migrator.Down(t.Context()); err != nil {
		t.Errorf("Down with nothing to revert: %v", err)
	}
}

func TestFailedMigrationIsRolledBack(t *testing.T) {
	pool := open(t, testdb.New(t))
	files := fstest.MapFS{"00001_broken.sql": {Data: []byte(
		"-- +goose Up\nCREATE TABLE example (id int);\nSELECT * FROM missing;\n",
	)}}
	migrator, err := database.NewMigrator(pool, files, slog.New(slog.DiscardHandler))
	if err != nil {
		t.Fatal(err)
	}
	if err := migrator.Up(t.Context()); err == nil {
		t.Fatal("a broken migration was reported as applied")
	}
	if tableExists(t, pool, "example") {
		t.Error("a failed migration left changes behind")
	}
}

func TestConcurrentMigratorsAreSerialized(t *testing.T) {
	cfg := testdb.New(t)
	files := fstest.MapFS{"00001_example.sql": {Data: []byte(
		"-- +goose Up\nSELECT pg_sleep(0.2);\nCREATE TABLE example (id int);\n",
	)}}
	var wg sync.WaitGroup
	for range 3 {
		migrator, err := database.NewMigrator(open(t, cfg), files, slog.New(slog.DiscardHandler))
		if err != nil {
			t.Fatal(err)
		}
		wg.Go(func() {
			if err := migrator.Up(t.Context()); err != nil {
				t.Error(err)
			}
		})
	}
	wg.Wait()
}

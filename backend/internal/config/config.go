// Package config loads the backend configuration from environment variables.
package config

import (
	"errors"
	"fmt"
	"log/slog"
	"strconv"
	"time"
)

// Config holds all backend settings. See docs/DEVELOPMENT.md for the reference.
type Config struct {
	ListenAddress   string
	LogLevel        slog.Level
	RequestTimeout  time.Duration
	ShutdownTimeout time.Duration
	Database        Database
}

// Database describes how to reach PostgreSQL.
type Database struct {
	Host           string
	Port           int
	User           string
	Password       string
	Name           string
	SSLMode        string
	MaxConnections int
	ConnectTimeout time.Duration
}

// Load reads the configuration through getenv, normally os.Getenv. The returned
// error lists every invalid or missing setting.
func Load(getenv func(string) string) (Config, error) {
	r := reader{getenv: getenv}
	cfg := Config{
		ListenAddress:   r.text("VEYRATH_BACKEND_LISTEN_ADDRESS", "127.0.0.1:8080"),
		LogLevel:        r.logLevel("VEYRATH_BACKEND_LOG_LEVEL", slog.LevelInfo),
		RequestTimeout:  r.duration("VEYRATH_BACKEND_REQUEST_TIMEOUT", 5*time.Second),
		ShutdownTimeout: r.duration("VEYRATH_BACKEND_SHUTDOWN_TIMEOUT", 10*time.Second),
		Database: Database{
			Host:           r.text("POSTGRES_HOST", "127.0.0.1"),
			Port:           r.integer("POSTGRES_PORT", 5432, 1, 65535),
			User:           r.required("POSTGRES_USER"),
			Password:       r.required("POSTGRES_PASSWORD"),
			Name:           r.required("POSTGRES_DB"),
			SSLMode:        r.text("POSTGRES_SSLMODE", "prefer"),
			MaxConnections: r.integer("VEYRATH_BACKEND_DB_MAX_CONNECTIONS", 10, 1, 1000),
			ConnectTimeout: r.duration("VEYRATH_BACKEND_DB_CONNECT_TIMEOUT", 3*time.Second),
		},
	}
	return cfg, errors.Join(r.errs...)
}

// reader collects problems so that all of them can be reported at once.
type reader struct {
	getenv func(string) string
	errs   []error
}

func (r *reader) reject(name, problem string) {
	r.errs = append(r.errs, fmt.Errorf("%s %s", name, problem))
}

func (r *reader) text(name, fallback string) string {
	if value := r.getenv(name); value != "" {
		return value
	}
	return fallback
}

func (r *reader) required(name string) string {
	value := r.getenv(name)
	if value == "" {
		r.reject(name, "is required")
	}
	return value
}

func (r *reader) integer(name string, fallback, minimum, maximum int) int {
	text := r.getenv(name)
	if text == "" {
		return fallback
	}
	value, err := strconv.Atoi(text)
	if err != nil || value < minimum || value > maximum {
		r.reject(name, fmt.Sprintf("must be an integer from %d to %d, got %q", minimum, maximum, text))
		return fallback
	}
	return value
}

func (r *reader) duration(name string, fallback time.Duration) time.Duration {
	text := r.getenv(name)
	if text == "" {
		return fallback
	}
	value, err := time.ParseDuration(text)
	if err != nil || value <= 0 {
		r.reject(name, fmt.Sprintf("must be a positive duration such as 5s, got %q", text))
		return fallback
	}
	return value
}

func (r *reader) logLevel(name string, fallback slog.Level) slog.Level {
	text := r.getenv(name)
	if text == "" {
		return fallback
	}
	var level slog.Level
	if err := level.UnmarshalText([]byte(text)); err != nil {
		r.reject(name, fmt.Sprintf("must be debug, info, warn or error, got %q", text))
		return fallback
	}
	return level
}

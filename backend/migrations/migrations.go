// Package migrations embeds the SQL migrations into the backend binary.
package migrations

import "embed"

// FS contains all migration files, named NNNNN_description.sql.
//
//go:embed *.sql
var FS embed.FS

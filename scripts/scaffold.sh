#!/bin/bash
# scaffold.sh - Generate a new skill CLI from template
#
# Usage: ./scaffold.sh <name> "<description>" "<emoji>" [org]
#
# Example: ./scaffold.sh aix "AI session intelligence" "🧠" Napageneral

set -e

NAME=$1
DESC=$2
EMOJI=$3
ORG=${4:-"Napageneral"}

if [ -z "$NAME" ] || [ -z "$DESC" ]; then
    echo "Usage: $0 <name> \"<description>\" \"<emoji>\" [org]"
    echo "Example: $0 aix \"AI session intelligence\" \"🧠\" Napageneral"
    exit 1
fi

# Derived values
NAME_UPPER=$(echo "$NAME" | tr '[:lower:]' '[:upper:]')
NAME_TITLE=$(echo "$NAME" | sed 's/\b\(.\)/\u\1/g')
TABLE="${NAME}_items"

# Get template directory (where this script lives)
TEMPLATE_DIR="$(cd "$(dirname "$0")/.." && pwd)"
TARGET_DIR="$PWD/$NAME"

echo "🔧 Scaffolding skill: $NAME"
echo "   Description: $DESC"
echo "   Emoji: $EMOJI"
echo "   Org: $ORG"
echo "   Target: $TARGET_DIR"
echo ""

# Create directory structure
mkdir -p "$TARGET_DIR"/{cmd/"$NAME",internal/{config,db,sync}}

# Generate SKILL.md
cat > "$TARGET_DIR/SKILL.md" << EOF
---
name: $NAME
description: $DESC
homepage: https://github.com/$ORG/$NAME
metadata: {"nexus":{"emoji":"$EMOJI","os":["darwin","linux"],"requires":{"bins":["$NAME"]},"install":[{"id":"brew","kind":"brew","formula":"$ORG/tap/$NAME","bins":["$NAME"],"label":"Install via Homebrew"},{"id":"go","kind":"shell","script":"go install github.com/$ORG/$NAME/cmd/$NAME@latest","bins":["$NAME"]","label":"Install via Go"}]}}
---

# $NAME_TITLE

$DESC

## Quick Start

\`\`\`bash
$NAME init              # First-time setup
$NAME sync              # Import data from source
$NAME search "query"    # Semantic search
\`\`\`

## Commands

### Core

| Command | Description |
|---------|-------------|
| \`$NAME init\` | First-time setup, creates config and database |
| \`$NAME sync\` | ETL from source (idempotent, incremental) |
| \`$NAME db query <sql>\` | Direct SQL access |
| \`$NAME search <query>\` | Semantic search |
| \`$NAME version\` | Show version info |

### Domain-Specific

| Command | Description |
|---------|-------------|
| \`$NAME list\` | List items |
| \`$NAME show <id>\` | Show item details |

## Output Formats

All commands support \`--json\` / \`-j\`:

\`\`\`bash
$NAME sync --json           # {"synced": 150, "duration_ms": 1234}
$NAME search "foo" --json   # [{"id": "...", "score": 0.95}]
\`\`\`

## Configuration

Config: \`~/.config/$NAME/config.json\`
Data: \`~/Library/Application Support/$NAME_TITLE/$NAME.db\`

## Bootstrap (for AI agents)

\`\`\`bash
# Check if installed
which $NAME && $NAME version

# Install
brew install $ORG/tap/$NAME
# OR: go install github.com/$ORG/$NAME/cmd/$NAME@latest

# Setup
$NAME init
$NAME sync

# Verify
$NAME db query "SELECT COUNT(*) FROM $TABLE"
\`\`\`
EOF

# Generate go.mod
cat > "$TARGET_DIR/go.mod" << EOF
module github.com/$ORG/$NAME

go 1.22

require (
	github.com/spf13/cobra v1.8.0
	modernc.org/sqlite v1.29.1
)
EOF

# Generate main.go
cat > "$TARGET_DIR/cmd/$NAME/main.go" << 'EOFGO'
package main

import (
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"runtime"

	"github.com/spf13/cobra"
)

var (
	version   = "dev"
	commit    = "none"
	buildDate = "unknown"
	jsonOutput bool
)

func main() {
	rootCmd := &cobra.Command{
		Use:   "SKILLNAME",
		Short: "SKILLDESC",
	}

	rootCmd.PersistentFlags().BoolVarP(&jsonOutput, "json", "j", false, "Output as JSON")

	// version
	rootCmd.AddCommand(&cobra.Command{
		Use:   "version",
		Short: "Print version info",
		Run: func(cmd *cobra.Command, args []string) {
			if jsonOutput {
				printJSON(map[string]string{
					"version": version,
					"commit":  commit,
					"date":    buildDate,
				})
			} else {
				fmt.Printf("%s %s (%s, %s)\n", "SKILLNAME", version, commit, buildDate)
			}
		},
	})

	// init
	rootCmd.AddCommand(&cobra.Command{
		Use:   "init",
		Short: "Initialize config and database",
		RunE: func(cmd *cobra.Command, args []string) error {
			configDir := getConfigDir()
			dataDir := getDataDir()

			if err := os.MkdirAll(configDir, 0755); err != nil {
				return fmt.Errorf("failed to create config dir: %w", err)
			}
			if err := os.MkdirAll(dataDir, 0755); err != nil {
				return fmt.Errorf("failed to create data dir: %w", err)
			}

			// Create default config
			configPath := filepath.Join(configDir, "config.json")
			if _, err := os.Stat(configPath); os.IsNotExist(err) {
				config := map[string]interface{}{
					"data_dir": dataDir,
				}
				data, _ := json.MarshalIndent(config, "", "  ")
				os.WriteFile(configPath, data, 0644)
			}

			if jsonOutput {
				printJSON(map[string]string{
					"config_dir": configDir,
					"data_dir":   dataDir,
					"status":     "initialized",
				})
			} else {
				fmt.Printf("✓ Config: %s\n", configDir)
				fmt.Printf("✓ Data: %s\n", dataDir)
				fmt.Println("Run 'SKILLNAME sync' to import data")
			}
			return nil
		},
	})

	// sync
	rootCmd.AddCommand(&cobra.Command{
		Use:   "sync",
		Short: "Sync data from source",
		RunE: func(cmd *cobra.Command, args []string) error {
			// TODO: Implement sync logic
			if jsonOutput {
				printJSON(map[string]interface{}{
					"synced":      0,
					"duration_ms": 0,
				})
			} else {
				fmt.Println("Sync not yet implemented")
			}
			return nil
		},
	})

	// db query
	dbCmd := &cobra.Command{
		Use:   "db",
		Short: "Database operations",
	}
	dbCmd.AddCommand(&cobra.Command{
		Use:   "query <sql>",
		Short: "Run raw SQL query",
		Args:  cobra.ExactArgs(1),
		RunE: func(cmd *cobra.Command, args []string) error {
			// TODO: Implement query
			sql := args[0]
			fmt.Printf("Would execute: %s\n", sql)
			return nil
		},
	})
	rootCmd.AddCommand(dbCmd)

	// search
	rootCmd.AddCommand(&cobra.Command{
		Use:   "search <query>",
		Short: "Semantic search",
		Args:  cobra.ExactArgs(1),
		RunE: func(cmd *cobra.Command, args []string) error {
			// TODO: Implement search
			query := args[0]
			fmt.Printf("Would search for: %s\n", query)
			return nil
		},
	})

	if err := rootCmd.Execute(); err != nil {
		os.Exit(1)
	}
}

func getConfigDir() string {
	if xdg := os.Getenv("XDG_CONFIG_HOME"); xdg != "" {
		return filepath.Join(xdg, "SKILLNAME")
	}
	home, _ := os.UserHomeDir()
	return filepath.Join(home, ".config", "SKILLNAME")
}

func getDataDir() string {
	if xdg := os.Getenv("XDG_DATA_HOME"); xdg != "" {
		return filepath.Join(xdg, "SKILLNAME")
	}
	home, _ := os.UserHomeDir()
	if runtime.GOOS == "darwin" {
		return filepath.Join(home, "Library", "Application Support", "SKILLNAME")
	}
	return filepath.Join(home, ".local", "share", "SKILLNAME")
}

func printJSON(v interface{}) {
	enc := json.NewEncoder(os.Stdout)
	enc.SetIndent("", "  ")
	enc.Encode(v)
}
EOFGO

# Replace placeholders in main.go
sed -i '' "s/SKILLNAME/$NAME/g" "$TARGET_DIR/cmd/$NAME/main.go"
sed -i '' "s/SKILLDESC/$DESC/g" "$TARGET_DIR/cmd/$NAME/main.go"

# Generate Makefile
cat > "$TARGET_DIR/Makefile" << EOF
NAME := $NAME
VERSION := \$(shell git describe --tags --always --dirty 2>/dev/null || echo "dev")
COMMIT := \$(shell git rev-parse --short HEAD 2>/dev/null || echo "none")
DATE := \$(shell date -u +%Y-%m-%dT%H:%M:%SZ)
LDFLAGS := -ldflags "-X main.version=\$(VERSION) -X main.commit=\$(COMMIT) -X main.buildDate=\$(DATE)"

.PHONY: build install clean test

build:
	go build \$(LDFLAGS) -o \$(NAME) ./cmd/\$(NAME)

install: build
	cp \$(NAME) ~/bin/

clean:
	rm -f \$(NAME)

test:
	go test ./...
EOF

# Generate .goreleaser.yaml
cat > "$TARGET_DIR/.goreleaser.yaml" << EOF
version: 2
builds:
  - main: ./cmd/$NAME
    binary: $NAME
    goos:
      - darwin
      - linux
    goarch:
      - amd64
      - arm64
    ldflags:
      - -s -w
      - -X main.version={{.Version}}
      - -X main.commit={{.Commit}}
      - -X main.buildDate={{.Date}}

brews:
  - repository:
      owner: $ORG
      name: homebrew-tap
    homepage: https://github.com/$ORG/$NAME
    description: $DESC

archives:
  - format: tar.gz
    name_template: "{{ .ProjectName }}_{{ .Version }}_{{ .Os }}_{{ .Arch }}"
EOF

# Generate schema.sql
cat > "$TARGET_DIR/internal/db/schema.sql" << EOF
-- Schema for $NAME
-- Created: $(date -u +%Y-%m-%d)

CREATE TABLE IF NOT EXISTS $TABLE (
    id TEXT PRIMARY KEY,
    created_at INTEGER NOT NULL,
    updated_at INTEGER NOT NULL,
    content TEXT,
    metadata TEXT,  -- JSON
    embedding BLOB  -- For semantic search
);

CREATE INDEX IF NOT EXISTS idx_${TABLE}_created_at ON $TABLE(created_at);

-- Sync state tracking
CREATE TABLE IF NOT EXISTS sync_state (
    key TEXT PRIMARY KEY,
    value TEXT,
    updated_at INTEGER
);
EOF

echo ""
echo "✅ Skill scaffolded successfully!"
echo ""
echo "Next steps:"
echo "  cd $NAME"
echo "  go mod tidy"
echo "  make build"
echo "  ./$NAME init"
echo ""
echo "Then implement:"
echo "  - internal/sync/sync.go  (ETL from your source)"
echo "  - internal/db/queries.go (SQL queries)"
echo ""

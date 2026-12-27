# Entry points for development. Run `make` to list them.
# Requires Docker with Compose v2, Bash and Git; see docs/DEVELOPMENT.md.

.DEFAULT_GOAL := help
.PHONY: help setup up down build test test-game test-backend smoke-test lint format logs migrate client server

help: ## List the available commands
	@awk -F ':.*## ' '/^[a-z-]+:.*## / { printf "  make %-14s %s\n", $$1, $$2 }' $(MAKEFILE_LIST)

setup: ## Check tools, create .env, install Godot if needed, import the project
	@tools/setup.sh

up: ## Build and start PostgreSQL, the backend and the game server
	docker compose up --build --detach --wait

down: ## Stop all services (the database volume is kept)
	docker compose down

build: ## Build the service images
	docker compose build

test: ## Run all Go and Godot tests
	@$(MAKE) --no-print-directory --jobs=2 --output-sync=target test-backend test-game

test-game: ## Run the headless Godot tests
	@tools/test-game.sh

test-backend: ## Run the Go tests against a disposable PostgreSQL
	@tools/test-backend.sh

smoke-test: ## Test the complete stack end to end in an isolated environment
	@tests/integration/smoke_test.sh

lint: ## Run all formatters, linters and configuration checks
	@tools/lint.sh

format: ## Reformat Go and GDScript code
	@tools/lint.sh --fix

logs: ## Follow the service logs
	docker compose logs --follow --tail 100

migrate: ## Migrate the database; ACTION=up (default), down or status
	docker compose run --rm --build backend migrate $(or $(ACTION),up)

client: ## Run the game client locally
	@tools/run-game.sh client

server: ## Run the game server locally, outside Docker
	@tools/run-game.sh server

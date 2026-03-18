.PHONY: help install sync test test-verbose test-coverage test-unit test-integration test-fast test-all test-report test-watch clean lint format check build publish pypirc

# Default target
help:
	@echo "Available commands:"
	@echo "  make install        - Install all dependencies (uv sync)"
	@echo "  make sync           - Sync dependencies (alias for install)"
	@echo "  make test           - Run unit tests with coverage"
	@echo "  make test-verbose   - Run tests with verbose output"
	@echo "  make test-coverage  - Run tests and generate HTML coverage report"
	@echo "  make test-unit      - Run only unit tests"
	@echo "  make test-integration - Run only integration tests"
	@echo "  make test-all       - Run ALL tests (unit + integration with real API)"
	@echo "  make test-fast      - Run tests without coverage (faster)"
	@echo "  make test-report    - Open coverage report in browser"
	@echo "  make test-watch     - Run tests in watch mode (auto-rerun on changes)"
	@echo "  make clean          - Remove test artifacts and cache"
	@echo "  make lint           - Run linting checks"
	@echo "  make format         - Auto-format code"
	@echo "  make check          - Run all checks (lint + test)"
	@echo "  make build          - Build package (sdist + wheel)"
	@echo "  make pypirc         - Generate ~/.pypirc from .env credentials"
	@echo "  make publish        - Build and publish to Nexus (auto-generates pypirc)"

# Install/sync dependencies
install: sync

sync:
	uv sync --all-extras

# Basic test run with coverage (unit tests only by default)
test:
	uv run pytest tests/unit --cov=. --cov-report=term-missing --cov-report=html --cov-config=.coveragerc -v

# Verbose test output
test-verbose:
	uv run pytest --cov=. --cov-report=term-missing --cov-report=html --cov-config=.coveragerc -vv

# Generate detailed coverage report
test-coverage:
	uv run pytest --cov=. --cov-report=term-missing --cov-report=html --cov-report=xml --cov-config=.coveragerc
	@echo "Coverage report generated in htmlcov/index.html"

# Run only unit tests
test-unit:
	uv run pytest tests/unit --cov=. --cov-report=term-missing --cov-config=.coveragerc -v

# Run only integration tests
test-integration:
	uv run pytest tests/integration --cov=. --cov-report=term-missing --cov-config=.coveragerc -v

# Run ALL tests (unit + integration with real API)
test-all:
	uv run pytest --cov=. --cov-report=term-missing --cov-report=html --cov-config=.coveragerc -v

# Fast test run without coverage
test-fast:
	uv run pytest -v

# Open coverage report in browser
test-report:
	@python3 -c "import webbrowser; webbrowser.open('htmlcov/index.html')" 2>/dev/null || echo "Open htmlcov/index.html in your browser"

# Watch mode for continuous testing
test-watch:
	uv run pytest-watch --clear --runner "uv run pytest --cov=. --cov-report=term-missing -v"

# Clean test artifacts
clean:
	rm -rf .pytest_cache htmlcov .coverage coverage.xml dist
	find . -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null || true
	find . -type f -name "*.pyc" -delete

# Linting
lint:
	uv run ruff check .
	uv run mypy .

# Format code
format:
	uv run black .
	uv run isort .

# Run all checks
check: lint test

# Build package
build: clean
	uv build

# Generate ~/.pypirc from .env (reads NEXUS_PYPI_USERNAME and NEXUS_PYPI_PASSWORD)
pypirc:
	@test -f .env || (echo "ERROR: .env file not found. Copy .env.example and fill in credentials." && exit 1)
	@NEXUS_USER=$$(grep '^NEXUS_USERNAME=' .env | cut -d= -f2- | tr -d '[:space:]"') && \
	NEXUS_PASS=$$(grep '^NEXUS_PASSWORD=' .env | cut -d= -f2- | tr -d '[:space:]"') && \
	test -n "$$NEXUS_USER" || (echo "ERROR: NEXUS_USERNAME not set in .env" && exit 1) && \
	test -n "$$NEXUS_PASS" || (echo "ERROR: NEXUS_PASSWORD not set in .env" && exit 1) && \
	printf '[distutils]\nindex-servers = nexus\n\n[nexus]\nrepository = https://nexus.datassential.com/repository/pypi-hosted/\nusername = %s\npassword = %s\n' "$$NEXUS_USER" "$$NEXUS_PASS" > ~/.pypirc && \
	chmod 600 ~/.pypirc && \
	echo "~/.pypirc created successfully (chmod 600)"

# Publish to Nexus (reads credentials from .env, builds and publishes)
publish: build
	@NEXUS_USER=$$(grep '^NEXUS_USERNAME=' .env | cut -d= -f2- | tr -d '[:space:]"') && \
	NEXUS_PASS=$$(grep '^NEXUS_PASSWORD=' .env | cut -d= -f2- | tr -d '[:space:]"') && \
	test -n "$$NEXUS_USER" || (echo "ERROR: NEXUS_USERNAME not set in .env" && exit 1) && \
	test -n "$$NEXUS_PASS" || (echo "ERROR: NEXUS_PASSWORD not set in .env" && exit 1) && \
	uv publish --native-tls --publish-url https://nexus.datassential.com/repository/pypi-hosted/ \
		--username "$$NEXUS_USER" --password "$$NEXUS_PASS"

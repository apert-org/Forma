.PHONY: help setup tools-setup docs-check format format-check analyze test catalog-check check run

PYTHON ?= $(if $(wildcard .venv/bin/python),.venv/bin/python,python3)

help:
	@echo "setup             Install locked Flutter and Python tools"
	@echo "tools-setup       Create .venv and install pinned Python dependencies"
	@echo "docs-check        Verify local Markdown links and heading anchors"
	@echo "format            Format Dart source files"
	@echo "format-check      Check Dart formatting without modifying files"
	@echo "analyze           Run Flutter static analysis"
	@echo "test              Run Flutter unit and widget tests"
	@echo "catalog-check     Verify exercise catalog sources, builder, and tests"
	@echo "check             Run full verification (docs, format, deps, analyze, tests, catalog)"
	@echo "run               Run the Flutter app on a selected device"

setup: tools-setup
	flutter pub get --enforce-lockfile

tools-setup:
	python3 -m venv .venv
	.venv/bin/python -m pip install -r tools/requirements.txt

docs-check:
	$(PYTHON) tools/check_docs.py

format:
	dart format lib test

format-check:
	dart format --output=none --set-exit-if-changed lib test

analyze:
	flutter analyze --no-pub

test:
	flutter test --no-pub --concurrency=1

catalog-check:
	$(PYTHON) tools/build_exercises.py --check
	$(PYTHON) -m unittest discover -s tools/catalog_tests -p 'test_*.py' -v

check: docs-check format-check
	flutter pub get --offline --enforce-lockfile
	flutter analyze --no-pub
	flutter test --no-pub --concurrency=1
	$(MAKE) catalog-check

run:
	flutter run

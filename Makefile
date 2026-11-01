.PHONY: help setup tools-setup toolchain-check mobile-deps-check docs-check format format-check analyze catalog-check mobile-test check mobile-run

PYTHON ?= $(if $(wildcard .venv/bin/python),.venv/bin/python,python3)

help:
	@echo "setup             Install locked Flutter and Python tools"
	@echo "tools-setup       Create .venv and install pinned Python dependencies"
	@echo "toolchain-check   Verify pinned Python, Flutter, Dart, and app versions"
	@echo "mobile-deps-check Verify locked Flutter packages offline"
	@echo "docs-check        Verify local Markdown links and heading anchors"
	@echo "format            Format Dart source files"
	@echo "format-check      Check Dart formatting without modifying files"
	@echo "analyze           Run Flutter static analysis"
	@echo "catalog-check     Verify exercise catalog sources, builder, and tests"
	@echo "mobile-test       Run Flutter unit and widget tests"
	@echo "check             Run full verification (toolchain, docs, format, analyze, tests, catalog)"
	@echo "mobile-run        Run the Flutter app on a selected device"

setup: toolchain-check tools-setup
	cd apps/mobile && flutter pub get --enforce-lockfile

tools-setup:
	python3 -m venv .venv
	.venv/bin/python -m pip install -r tools/requirements.txt

toolchain-check:
	$(PYTHON) tools/check_toolchain.py

mobile-deps-check: toolchain-check
	cd apps/mobile && flutter pub get --offline --enforce-lockfile

docs-check:
	$(PYTHON) tools/check_docs.py

format:
	dart format apps/mobile/lib apps/mobile/test apps/mobile/integration_test

format-check:
	dart format --output=none --set-exit-if-changed apps/mobile/lib apps/mobile/test apps/mobile/integration_test

analyze: mobile-deps-check
	cd apps/mobile && flutter analyze --no-pub

catalog-check:
	$(PYTHON) tools/prepare_exercise_catalog.py --verify
	$(PYTHON) tools/build_mobile_catalog.py --check
	$(PYTHON) -m unittest discover -s tools/catalog_tests -p 'test_*.py' -v

mobile-test: mobile-deps-check
	cd apps/mobile && flutter test --no-pub --concurrency=1

check: toolchain-check docs-check format-check analyze mobile-test catalog-check

mobile-run:
	cd apps/mobile && flutter run

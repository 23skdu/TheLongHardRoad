# The Long Hard Road - Godot 4.7.2 Project Makefile
# Build, test, lint, asset verification, security checks, and release automation.

SHELL := /bin/bash

HOMEBREW_PREFIX ?= $(shell command -v brew >/dev/null 2>&1 && brew --prefix || echo /opt/homebrew)
export PATH := $(HOMEBREW_PREFIX)/bin:$(HOMEBREW_PREFIX)/sbin:$(PATH)

GODOT        ?= $(shell command -v godot 2>/dev/null || command -v godot4 2>/dev/null || echo godot)
PYTHON       ?= $(shell if [ -x venv/bin/python3 ]; then echo venv/bin/python3; else command -v python3 2>/dev/null || echo python3; fi)
CURL         ?= $(shell command -v curl 2>/dev/null || echo curl)
UNZIP        ?= $(shell command -v unzip 2>/dev/null || echo unzip)
GDLINT       ?= $(shell command -v gdlint 2>/dev/null || true)
GDFORMAT     ?= $(shell command -v gdformat 2>/dev/null || true)
MARKDOWNLINT ?= $(shell command -v markdownlint 2>/dev/null || true)

GODOT_VERSION ?= 4.7.2
LSP_PORT      ?= 6005
GUT_VERSION   ?= 9.7.1
GUT_SHA256    ?= 14969aa46adc84aa08cdd21b9f6d1a64addd92ae60b36f02d0521ed305aa4086
GUT_URL       ?= https://github.com/bitwes/Gut/archive/refs/tags/v$(GUT_VERSION).zip
TEMPLATES_SHA512 ?= ca4d71c4d7b81dfc15d1a98baa07534aa95b03fdda78a0075b06672e1648d2e5f40980c9adc28d23e1b92e732ee7bf3461997aa804af74ec2fcd7a93ccb84079
TEMPLATES_URL ?= https://github.com/godotengine/godot/releases/download/$(GODOT_VERSION)-stable/Godot_v$(GODOT_VERSION)-stable_export_templates.tpz
COI_SW_SHA    ?= 7b1d2a092d0d2dd2b7270b6f12f13605de26f214
COI_SW_SHA256 ?= e97bbac6017322d48aa54a5bc7ce473c725a4b7376ff245002e0ba71c3dcdd7e
COI_SW_SRI    ?= sha256-6Xu6xgFzItSKpUpbx85HPHJaS3N2/yRQAuC6ccPc3X4=
COI_SW_URL    ?= https://raw.githubusercontent.com/gzuidhof/coi-serviceworker/$(COI_SW_SHA)/coi-serviceworker.js
GIT_SHA       ?= $(shell git rev-parse --short HEAD 2>/dev/null || echo unknown)
RELEASE_VERSION ?= $(shell grep -m1 '^config/version=' project.godot | cut -d'"' -f2)

UNAME_S := $(shell uname -s)
ifeq ($(UNAME_S),Darwin)
EXPORT_TEMPLATES_DIR ?= $(HOME)/Library/Application Support/Godot/export_templates/$(GODOT_VERSION).stable
else
DATA_HOME := $(if $(XDG_DATA_HOME),$(XDG_DATA_HOME),$(HOME)/.local/share)
EXPORT_TEMPLATES_DIR ?= $(DATA_HOME)/godot/export_templates/$(GODOT_VERSION).stable
endif

BUILD_DIR     ?= build
WEB_DIR       ?= $(BUILD_DIR)/web
LINUX_DIR     ?= $(BUILD_DIR)/linux
WINDOWS_DIR   ?= $(BUILD_DIR)/windows
MACOS_DIR     ?= $(BUILD_DIR)/macos
ANDROID_DIR   ?= $(BUILD_DIR)/android
IOS_DIR       ?= $(BUILD_DIR)/ios

PYTHON_SCRIPTS := scripts/check_bg.py scripts/check_coverage.py scripts/check_deadcode.py scripts/check_func_coverage.py scripts/check_fuzz_coverage.py scripts/check_gd_coverage.py scripts/check_parse.py scripts/check_security.py scripts/generate_sbom.py scripts/serve_web.py tests/python/test_scripts.py
GUT_ORPHAN_GUARD := res://scripts/testing/gut_orphan_guard.gd

.PHONY: all help ci check check-godot deps deps-python install-gut templates install-templates build-info prep-build import run editor lsp \
	test test-run test-unit test-integration test-fuzz test-regression test-runner test-scripts test-python test-python-cov \
	lint lint-gd lint-python lint-docs lint-workflows analyze brew-deps fmt fmt-check \
	check-assets check-coverage check-unit-coverage check-fuzz-coverage check-func-coverage check-gd-coverage check-gd-coverage-only gd-coverage check-parse check-parse-only check-orphans check-orphans-only check-layout check-secrets check-security deadcode install-hooks \
	build build-web build-linux build-windows build-macos build-android build-ios build-all sbom smoke-web serve-web \
	clean clean-all

all: check

help:
	@echo "The Long Hard Road (Godot $(GODOT_VERSION)) - Makefile Targets"
	@echo ""
	@echo "Setup & Dependencies:"
	@echo "  check-godot       Verify Godot binary is installed and print version"
	@echo "  deps              Install GUT ($(GUT_VERSION)) addon if missing"
	@echo "  install-gut       Force (re)install GUT v$(GUT_VERSION) into addons/gut/"
	@echo "  templates         Install Godot $(GODOT_VERSION) export templates if missing"
	@echo "  install-templates Force (re)install Godot $(GODOT_VERSION) export templates"
	@echo "  deps-python       Install Python script dependencies from scripts/requirements.txt"
	@echo "  import            Import project resources in headless Godot"
	@echo ""
	@echo "Run & Develop:"
	@echo "  run               Launch the game with Godot"
	@echo "  editor            Open the project in the Godot Editor"
	@echo "  lsp               Launch headless Godot as a GDScript LSP on port $(LSP_PORT)"
	@echo ""
	@echo "Testing:"
	@echo "  test              Run full GUT test suite (unit + integration + fuzz + regression)"
	@echo "  test-unit         Run GUT unit tests (tests/unit)"
	@echo "  test-integration  Run GUT integration tests (tests/integration)"
	@echo "  test-fuzz         Run GUT fuzz tests (tests/fuzz)"
	@echo "  test-regression   Run GUT regression tests (tests/regression)"
	@echo "  test-runner       Run custom headless SceneTree test runner (scripts/run_tests.gd)"
	@echo "  test-scripts      Run unified test script (scripts/run_tests.sh)"
	@echo "  test-python       Run Python utility unit tests (tests/python)"
	@echo "  test-python-cov   Run Python utility tests with 100% statement coverage gate"
	@echo "  check-orphans     Run the GUT suite with the post-run orphan guard (fails on any orphan)"
	@echo ""
	@echo "Linting & Verification:"
	@echo "  check             Run full local/CI verification gate (lint, secrets, deadcode, 100% coverage gates, parse gate, assets/favicon, Python 100% coverage, orphan-guarded GUT suite)"
	@echo "  ci                Alias for check (mirrors CI verification gate)"
	@echo "  deadcode          Scan for duplicate basenames, orphaned .import files, unwired scripts, and unused private helpers"
	@echo "  check-coverage    Verify core scripts referenced by GUT unit tests"
	@echo "  check-unit-coverage  Alias for check-coverage"
	@echo "  check-fuzz-coverage  Verify every core script is fuzz-tested"
	@echo "  check-func-coverage  Verify every function in scripts/ is called by a test"
	@echo "  check-gd-coverage    Run runtime GDScript line/branch coverage gate (>=85% line, >=65% branch)"
	@echo "  gd-coverage          Generate GDScript line/branch LCOV & JSON reports in build/"
	@echo "  check-parse       Parse every GDScript file (catches silently dropped test scripts)"
	@echo "  check-assets      Verify PNG alpha channels and high-res (>=256px) bloody skull favicon.ico"
	@echo "  check-layout      Ensure all non-test GDScript files live under scripts/"
	@echo "  check-secrets     Scan tracked files for accidental secrets or private keys"
	@echo "  check-security    Run static DevSecOps security checks (sinks, workflows, secrets)"
	@echo "  install-hooks     Install git pre-commit hook (.githooks/pre-commit)"
	@echo "  lint              Run Python syntax checks and optional gdlint/markdownlint/actionlint"
	@echo "  lint-gd           Run gdlint on scripts/ and tests/ (if installed)"
	@echo "  lint-python       Byte-compile Python utility scripts under scripts/"
	@echo "  lint-docs         Lint Markdown docs with markdownlint (if installed)"
	@echo "  lint-workflows    Lint GitHub Actions workflows with actionlint (if installed)"
	@echo "  fmt               Format GDScript files with gdformat (if installed)"
	@echo "  fmt-check         Check GDScript formatting with gdformat --check (if installed)"
	@echo ""
	@echo "Build & Export:"
	@echo "  build             Export Web build (default release artifact)"
	@echo "  build-web         Export Web build with high-res favicon.ico and pinned coi-serviceworker.js"
	@echo "  build-linux       Export Linux x86_64 release build"
	@echo "  build-windows     Export Windows x86_64 release build"
	@echo "  build-macos       Export macOS universal release build"
	@echo "  build-android     Export Android arm64 APK release build"
	@echo "  build-ios         Export iOS arm64 IPA release build"
	@echo "  build-all         Export Web and Linux builds"
	@echo "  sbom              Generate CycloneDX 1.5 JSON SBOM (build/sbom.cdx.json)"
	@echo "  smoke-web         Smoke-test exported Web artifacts and favicon.ico"
	@echo "  serve-web         Serve $(WEB_DIR) locally with COOP/COEP headers on :8080"
	@echo ""
	@echo "Cleanup:"
	@echo "  clean             Remove exported build artifacts ($(BUILD_DIR)/ and builds/)"
	@echo "  clean-all         Remove build artifacts, .godot/ cache, and addons/gut/"

check-godot:
	@command -v "$(GODOT)" >/dev/null 2>&1 || { \
		echo "Error: Godot binary '$(GODOT)' not found in PATH."; \
		exit 1; \
	}
	@"$(GODOT)" --version

deps:
	@if [ ! -f addons/gut/gut_cmdln.gd ]; then \
		$(MAKE) install-gut; \
	else \
		echo "GUT already installed in addons/gut/"; \
	fi

install-gut:
	@echo "Installing GUT v$(GUT_VERSION) into addons/gut/..."
	@mkdir -p addons/gut
	@set -euo pipefail; \
	TMP_DIR=$$(mktemp -d); \
	trap 'rm -rf "$$TMP_DIR"' EXIT; \
	$(CURL) -fsSL -o "$$TMP_DIR/gut.zip" "$(GUT_URL)"; \
	echo "$(GUT_SHA256)  $$TMP_DIR/gut.zip" | sha256sum -c -; \
	$(UNZIP) -q -o "$$TMP_DIR/gut.zip" -d "$$TMP_DIR"; \
	rm -rf addons/gut/*; \
	cp -r "$$TMP_DIR/Gut-$(GUT_VERSION)/addons/gut/"* addons/gut/
	@echo "GUT v$(GUT_VERSION) installed."

deps-python:
	@if "$(PYTHON)" -c 'import coverage, PIL' >/dev/null 2>&1; then \
		echo "Python dependencies already installed."; \
	elif [ -n "$$VIRTUAL_ENV" ]; then \
		"$(PYTHON)" -m pip install --no-cache-dir -r scripts/requirements.txt; \
	else \
		if [ ! -x venv/bin/python3 ]; then "$(PYTHON)" -m venv venv; fi; \
		touch venv/.gdignore; \
		venv/bin/python3 -m pip install --no-cache-dir -r scripts/requirements.txt; \
		echo "Python dependencies installed in venv/."; \
	fi

templates:
	@if [ ! -f "$(EXPORT_TEMPLATES_DIR)/web_release.zip" ] || [ ! -f "$(EXPORT_TEMPLATES_DIR)/linux_release.x86_64" ]; then \
		$(MAKE) install-templates; \
	else \
		echo "Godot $(GODOT_VERSION) export templates already installed in $(EXPORT_TEMPLATES_DIR)"; \
	fi

install-templates:
	@echo "Installing Godot $(GODOT_VERSION) export templates into $(EXPORT_TEMPLATES_DIR)..."
	@mkdir -p "$(EXPORT_TEMPLATES_DIR)"
	@set -euo pipefail; \
	TMP_DIR=$$(mktemp -d); \
	trap 'rm -rf "$$TMP_DIR"' EXIT; \
	$(CURL) -fsSL -o "$$TMP_DIR/export_templates.tpz" "$(TEMPLATES_URL)"; \
	echo "$(TEMPLATES_SHA512)  $$TMP_DIR/export_templates.tpz" | sha512sum -c -; \
	$(UNZIP) -q -j -o "$$TMP_DIR/export_templates.tpz" "templates/*" -d "$(EXPORT_TEMPLATES_DIR)/"
	@echo "Godot $(GODOT_VERSION) export templates installed."

build-info:
	@printf '{"version":"%s","commit_sha":"%s"}\n' "$(RELEASE_VERSION)" "$(GIT_SHA)" > build_info.json

prep-build: build-info
	@mkdir -p "$(BUILD_DIR)"
	@touch "$(BUILD_DIR)/.gdignore"

import: check-godot
	"$(GODOT)" --headless --import --quit

run: check-godot
	"$(GODOT)" --path .

editor: check-godot
	"$(GODOT)" --editor --path .

lsp: check-godot
	@echo "Starting GDScript LSP on 127.0.0.1:$(LSP_PORT) (Ctrl-C to stop)..."
	"$(GODOT)" --editor --headless --display-driver headless --audio-driver Dummy \
		--lsp-port $(LSP_PORT) --path .

test-run:
	"$(GODOT)" --headless -s addons/gut/gut_cmdln.gd \
		-gdir=res://tests/unit,res://tests/integration,res://tests/fuzz,res://tests/regression \
		-ginclude_subdirs -gexit -glog=1 -gpost_run_script=$(GUT_ORPHAN_GUARD)

test: check-godot deps import test-run

test-unit: check-godot deps import
	"$(GODOT)" --headless -s addons/gut/gut_cmdln.gd \
		-gdir=res://tests/unit -gexit -glog=1 -gpost_run_script=$(GUT_ORPHAN_GUARD)

test-integration: check-godot deps import
	"$(GODOT)" --headless -s addons/gut/gut_cmdln.gd \
		-gdir=res://tests/integration -gexit -glog=1 -gpost_run_script=$(GUT_ORPHAN_GUARD)

test-fuzz: check-godot deps import
	"$(GODOT)" --headless -s addons/gut/gut_cmdln.gd \
		-gdir=res://tests/fuzz -gexit -glog=1 -gpost_run_script=$(GUT_ORPHAN_GUARD)

test-regression: check-godot deps import
	"$(GODOT)" --headless -s addons/gut/gut_cmdln.gd \
		-gdir=res://tests/regression -gexit -glog=1 -gpost_run_script=$(GUT_ORPHAN_GUARD)

test-runner: check-godot deps import
	"$(GODOT)" --headless -s scripts/run_tests.gd

test-scripts: check-godot deps import
	GODOT="$(GODOT)" bash scripts/run_tests.sh

test-python:
	"$(PYTHON)" -m unittest discover -s tests/python -v

test-python-cov: deps-python
	"$(PYTHON)" -m coverage erase
	"$(PYTHON)" -m coverage run -m unittest discover -s tests/python -v
	"$(PYTHON)" -m coverage report --fail-under=100

lint: lint-python lint-gd lint-docs lint-workflows

analyze: lint-python lint-gd lint-docs lint-workflows
	@echo "Static analysis complete."

brew-deps:
	@if command -v brew >/dev/null 2>&1; then \
		brew install gdtoolkit markdownlint-cli actionlint python@3.12; \
	else \
		echo "Homebrew not found; skipping."; \
	fi

lint-python:
	@echo "Checking Python scripts..."
	$(PYTHON) -B -m py_compile $(PYTHON_SCRIPTS)

lint-gd:
	@if [ -n "$(GDLINT)" ]; then \
		echo "Running gdlint..."; \
		$(GDLINT) scripts tests; \
	else \
		echo "gdlint not found; skipping GDScript style lint (install gdtoolkit to enable)."; \
	fi

lint-docs:
	@if [ -n "$(MARKDOWNLINT)" ]; then \
		echo "Running markdownlint..."; \
		$(MARKDOWNLINT) README.md CHANGELOG.md CONTRIBUTING.md SECURITY.md docs/*.md; \
	else \
		echo "markdownlint not found; skipping Markdown lint."; \
	fi

lint-workflows:
	@if command -v actionlint >/dev/null 2>&1; then \
		echo "Running actionlint..."; \
		actionlint; \
	else \
		echo "actionlint not found; skipping workflow lint."; \
	fi

fmt:
	@if [ -n "$(GDFORMAT)" ]; then \
		$(GDFORMAT) scripts tests; \
	else \
		echo "gdformat not found; install gdtoolkit to format GDScript files."; \
		exit 1; \
	fi

fmt-check:
	@if [ -n "$(GDFORMAT)" ]; then \
		$(GDFORMAT) --check scripts tests; \
	else \
		echo "gdformat not found; skipping GDScript format check."; \
	fi

check-assets: deps-python
	$(PYTHON) scripts/check_bg.py

check-layout:
	@echo "Checking script layout..."
	@MISPLACED=$$(find . -type f -name '*.gd' \
		-not -path './scripts/*' \
		-not -path './tests/*' \
		-not -path './addons/*' \
		-not -path './.godot/*' \
		-not -path './build/*' \
		-not -path './venv/*' \
		-print); \
	if [ -n "$$MISPLACED" ]; then \
		echo "FAIL: non-test GDScript files must live under scripts/: $$MISPLACED"; \
		exit 1; \
	fi; \
	echo "PASS: all non-test GDScript files are under scripts/."

check-secrets:
	@echo "Scanning tracked files for accidental secrets or private keys..."
	@if git grep -nE 'BEGIN (RSA|EC|OPENSSH|DSA|PGP) PRIVATE KEY|gh[pousr]_[A-Za-z0-9]{36}|github_pat_[A-Za-z0-9_]{20,}|(AKIA|ASIA)[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{35}|xox[baprs]-[A-Za-z0-9-]{10,}|sk_live_[A-Za-z0-9]{16,}' -- ':!Makefile' ':!scripts/check_security.py' ':!tests/python/test_scripts.py' >/dev/null 2>&1; then \
		echo "FAIL: potential secret or private key pattern detected!"; \
		exit 1; \
	fi
	@echo "PASS: no secret patterns detected."

check-security:
	@echo "Running DevSecOps static security checks..."
	$(PYTHON) scripts/check_security.py

check-unit-coverage: check-coverage

check-coverage:
	@echo "Checking that every core script has a GUT unit test reference..."
	$(PYTHON) scripts/check_coverage.py

check-fuzz-coverage:
	@echo "Checking that every core script is exercised by fuzz tests..."
	$(PYTHON) scripts/check_fuzz_coverage.py

check-func-coverage:
	@echo "Checking that every function in scripts/ is called by a test..."
	$(PYTHON) scripts/check_func_coverage.py

check-gd-coverage-only:
	@echo "Measuring runtime GDScript line & branch coverage across all core scripts..."
	GODOT="$(GODOT)" $(PYTHON) scripts/check_gd_coverage.py

check-gd-coverage: check-godot deps import check-gd-coverage-only

gd-coverage: check-godot deps import
	@mkdir -p "$(BUILD_DIR)"
	GODOT="$(GODOT)" GDCOV_LCOV_OUT="$(BUILD_DIR)/gd_coverage.lcov" GDCOV_JSON_OUT="$(BUILD_DIR)/gd_coverage.json" $(PYTHON) scripts/check_gd_coverage.py

check-parse-only:
	@echo "Parsing every GDScript file in parallel (catches silently dropped test scripts)..."
	GODOT="$(GODOT)" $(PYTHON) scripts/check_parse.py

check-parse: check-godot deps import check-parse-only

check-orphans-only: test-run
	@echo "Orphan check passed: GUT post-run guard found 0 orphans."

check-orphans: test
	@echo "Orphan check passed: GUT post-run guard found 0 orphans."

deadcode:
	$(PYTHON) scripts/check_deadcode.py

install-hooks:
	@chmod +x .githooks/pre-commit scripts/check_coverage.py scripts/check_deadcode.py scripts/run_tests.sh
	@mkdir -p .git/hooks
	@cp .githooks/pre-commit .git/hooks/pre-commit
	@chmod +x .git/hooks/pre-commit
	@echo "Installed git pre-commit hook to .git/hooks/pre-commit"

check: check-godot deps deps-python import lint-python lint-gd lint-docs lint-workflows check-layout check-secrets check-security deadcode check-coverage check-fuzz-coverage check-func-coverage check-parse-only check-assets test-python-cov check-orphans-only check-gd-coverage-only
	@echo "=========================================================="
	@echo "  The Long Hard Road local verification passed!"
	@echo "=========================================================="

ci: check

build: build-web

build-web: check-godot templates prep-build import
	@mkdir -p "$(WEB_DIR)"
	"$(GODOT)" --headless --export-release "Web" "$(WEB_DIR)/index.html"
	@cp -f assets/favicon.ico "$(WEB_DIR)/favicon.ico"
	@touch "$(WEB_DIR)/.nojekyll"
	$(CURL) -fsSL -o "$(WEB_DIR)/coi-serviceworker.js" "$(COI_SW_URL)"
	@echo "$(COI_SW_SHA256)  $(WEB_DIR)/coi-serviceworker.js" | sha256sum -c -
	@if ! grep -q 'coi-serviceworker.js' "$(WEB_DIR)/index.html"; then \
		sed -i 's|<head>|<head><script src="coi-serviceworker.js" integrity="$(COI_SW_SRI)" crossorigin="anonymous"></script>|g' "$(WEB_DIR)/index.html"; \
	fi
	@if ! grep -q 'Content-Security-Policy' "$(WEB_DIR)/index.html"; then \
		sed -i "s|<head>|<head><meta http-equiv=\"Content-Security-Policy\" content=\"default-src 'self'; script-src 'self' 'unsafe-inline' 'wasm-unsafe-eval' blob:; worker-src 'self' blob:; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; connect-src 'self' blob:; media-src 'self' blob:; object-src 'none'; base-uri 'self'\" />|g" "$(WEB_DIR)/index.html"; \
	fi
	@if ! grep -q 'favicon.ico' "$(WEB_DIR)/index.html"; then \
		sed -i 's|<head>|<head><link rel="icon" type="image/x-icon" href="favicon.ico" />|g' "$(WEB_DIR)/index.html"; \
	fi
	@$(MAKE) sbom
	@echo "Web build exported to $(WEB_DIR)/"

sbom:
	@mkdir -p "$(BUILD_DIR)"
	@GIT_SHA="$(GIT_SHA)" WEB_DIR="$(WEB_DIR)" SBOM_OUT="$(BUILD_DIR)/sbom.cdx.json" "$(PYTHON)" scripts/generate_sbom.py

smoke-web: deps-python
	@test -f "$(WEB_DIR)/index.html" || { echo "FAIL: missing $(WEB_DIR)/index.html"; exit 1; }
	@test -f "$(WEB_DIR)/index.pck" || { echo "FAIL: missing $(WEB_DIR)/index.pck"; exit 1; }
	@test -f "$(WEB_DIR)/coi-serviceworker.js" || { echo "FAIL: missing coi-serviceworker.js"; exit 1; }
	@test -f "build_info.json" || { echo "FAIL: missing build_info.json"; exit 1; }
	@test -f "$(BUILD_DIR)/sbom.cdx.json" || { echo "FAIL: missing $(BUILD_DIR)/sbom.cdx.json"; exit 1; }
	@grep -q 'coi-serviceworker.js' "$(WEB_DIR)/index.html" || { echo "FAIL: coi-serviceworker.js not injected"; exit 1; }
	@grep -q 'integrity="$(COI_SW_SRI)"' "$(WEB_DIR)/index.html" || { echo "FAIL: coi-serviceworker.js SRI integrity missing"; exit 1; }
	@grep -q 'Content-Security-Policy' "$(WEB_DIR)/index.html" || { echo "FAIL: CSP meta header missing"; exit 1; }
	@grep -q 'favicon.ico' "$(WEB_DIR)/index.html" || { echo "FAIL: favicon.ico link missing"; exit 1; }
	@grep -aq 'build_info.json' "$(WEB_DIR)/index.pck" || { echo "FAIL: build_info.json not packed in index.pck"; exit 1; }
	@! grep -aq 'tests/unit/' "$(WEB_DIR)/index.pck" || { echo "FAIL: test files leaked into release index.pck"; exit 1; }
	@"$(PYTHON)" -c "import json; d=json.load(open('build_info.json')); assert d.get('version') and d.get('commit_sha') and d['commit_sha'] != 'unknown', d; print('PASS: build_info.json stamped:', d)"
	@"$(PYTHON)" -c "import sys; sys.path.insert(0, 'scripts'); import check_bg; from PIL import Image; errs = check_bg.check_favicon('$(WEB_DIR)', Image); assert not errs, errs; print('PASS: web build smoke check (including high-res favicon.ico)')"

build-linux: check-godot templates prep-build import
	@mkdir -p "$(LINUX_DIR)"
	"$(GODOT)" --headless --export-release "Linux" "$(LINUX_DIR)/TheLongHardRoad.x86_64"
	@echo "Linux build exported to $(LINUX_DIR)/"

build-windows: check-godot templates prep-build import
	@mkdir -p "$(WINDOWS_DIR)"
	"$(GODOT)" --headless --export-release "Windows Desktop" "$(WINDOWS_DIR)/TheLongHardRoad.exe"
	@echo "Windows build exported to $(WINDOWS_DIR)/"

build-macos: check-godot templates prep-build import
	@mkdir -p "$(MACOS_DIR)"
	"$(GODOT)" --headless --export-release "macOS" "$(MACOS_DIR)/TheLongHardRoad.zip"
	@echo "macOS build exported to $(MACOS_DIR)/"

build-android: check-godot templates prep-build import
	@mkdir -p "$(ANDROID_DIR)"
	"$(GODOT)" --headless --export-release "Android" "$(ANDROID_DIR)/TheLongHardRoad.apk"
	@echo "Android build exported to $(ANDROID_DIR)/"

build-ios: check-godot templates prep-build import
	@mkdir -p "$(IOS_DIR)"
	"$(GODOT)" --headless --export-release "iOS" "$(IOS_DIR)/TheLongHardRoad.ipa"
	@echo "iOS build exported to $(IOS_DIR)/"

build-all: build-web build-linux

serve-web:
	@test -f "$(WEB_DIR)/index.html" || { echo "Run 'make build-web' first."; exit 1; }
	@echo "Serving $(WEB_DIR) at http://127.0.0.1:8080 (with COOP/COEP headers)..."
	@WEB_DIR="$(WEB_DIR)" "$(PYTHON)" scripts/serve_web.py

clean:
	rm -rf "$(BUILD_DIR)" builds build_info.json .coverage
	find . -type d -name "__pycache__" -prune -exec rm -rf {} +

clean-all: clean
	rm -rf addons/gut .godot

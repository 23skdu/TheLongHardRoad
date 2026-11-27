"""Verify every core script is exercised by at least one fuzz test.

Mirrors check_coverage.py: if a script has a unit test but no fuzz test, the
"100% unit/fuzz coverage" claim in the roadmap is not met.
"""

import os
import sys


def core_scripts(root: str) -> list:
	scripts_dir = os.path.join(root, "scripts")
	scripts = []
	for dirpath, dirnames, files in os.walk(scripts_dir):
		# Test-only helpers and the standalone runner are not fuzz targets.
		if "testing" in dirpath.split(os.sep):
			continue
		dirnames[:] = [d for d in dirnames if d not in ("__pycache__", ".godot")]
		for name in sorted(files):
			if name.endswith(".gd") and name != "run_tests.gd":
				rel = os.path.relpath(os.path.join(dirpath, name), root)
				scripts.append(rel.replace(os.sep, "/"))
	return sorted(scripts)


def fuzz_text(root: str) -> str:
	fuzz_dir = os.path.join(root, "tests", "fuzz")
	text = ""
	if os.path.isdir(fuzz_dir):
		for name in sorted(os.listdir(fuzz_dir)):
			if name.endswith(".gd"):
				with open(os.path.join(fuzz_dir, name), encoding="utf-8") as fh:
					text += fh.read() + "\n"
	return text


def check_root(root: str) -> int:
	targets = core_scripts(root)
	text = fuzz_text(root)

	missing = [s for s in targets if os.path.basename(s) not in text and s not in text]
	if missing:
		print("FAIL: core scripts without a fuzz-test reference:")
		for m in missing:
			print("  ", m)
		return 1
	print("PASS: fuzz coverage present for all %d core scripts" % len(targets))
	return 0


def main() -> int:
	root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
	return check_root(root)


if __name__ == "__main__":
	sys.exit(main())

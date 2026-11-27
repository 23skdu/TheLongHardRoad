"""Verify every core script is referenced by at least one GUT unit test."""

import os
import sys


def check_root(root: str) -> int:
	scripts_dir = os.path.join(root, "scripts")
	tests_dir = os.path.join(root, "tests", "unit")

	core_scripts = []
	for dirpath, _, files in os.walk(scripts_dir):
		# Skip test-only helpers and non-core runners.
		if "testing" in dirpath.split(os.sep):
			continue
		for name in sorted(files):
			if name.endswith(".gd") and name != "run_tests.gd":
				rel = os.path.relpath(os.path.join(dirpath, name), root)
				core_scripts.append(rel.replace(os.sep, "/"))

	test_text = ""
	if os.path.isdir(tests_dir):
		for name in sorted(os.listdir(tests_dir)):
			if name.endswith(".gd"):
				with open(os.path.join(tests_dir, name), encoding="utf-8") as fh:
					test_text += fh.read() + "\n"

	missing = []
	for script in core_scripts:
		basename = os.path.basename(script)
		if basename not in test_text and script not in test_text:
			missing.append(script)

	if missing:
		print("FAIL: core scripts without a unit-test reference:")
		for m in missing:
			print("  ", m)
		return 1
	print("PASS: all core scripts referenced by unit tests")
	return 0


def main() -> int:
	root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
	return check_root(root)


if __name__ == "__main__":
	sys.exit(main())

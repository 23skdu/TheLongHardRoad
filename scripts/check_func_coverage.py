"""Verify every public function in scripts/ is called by a unit test.

Reference-based coverage gate for GDScript: this project has no line-coverage
tool, so "100% unit coverage" is enforced at the granularity that can be
measured honestly. For every script, each of its functions must appear in a
test file that also references that script -- engine lifecycle callbacks
(_init, _ready, ...) are excluded because fixtures trigger them implicitly.
"""

import os
import re
import sys

# Engine callbacks: invoked by the engine when an object is constructed or
# added to the tree, which the test fixtures do.
LIFECYCLE = {
	"_init",
	"_ready",
	"_process",
	"_physics_process",
	"_enter_tree",
	"_exit_tree",
	"_notification",
	"_input",
	"_unhandled_input",
}

FUNC_RE = re.compile(r"^\s*(?:static\s+)?func\s+([A-Za-z_]\w*)\s*\(")


def iter_script_functions(root):
	"""Yield (script_rel_path, function_name, line_number) for scripts/."""
	scripts_dir = os.path.join(root, "scripts")
	for dirpath, dirnames, files in os.walk(scripts_dir):
		dirnames[:] = [d for d in dirnames if d not in ("__pycache__", ".godot")]
		# Test-only helpers (orphan guard) are wired up by the Makefile, not
		# by test scripts.
		if "testing" in dirpath.split(os.sep):
			continue
		for name in sorted(files):
			if not name.endswith(".gd") or name == "run_tests.gd":
				continue
			path = os.path.join(dirpath, name)
			rel = os.path.relpath(path, root).replace(os.sep, "/")
			with open(path, encoding="utf-8") as fh:
				for lineno, line in enumerate(fh, 1):
					m = FUNC_RE.match(line)
					if m:
						yield rel, m.group(1), lineno


def test_files(root):
	"""Return [(test_rel_path, text)] for every GUT test script."""
	tests_dir = os.path.join(root, "tests")
	found = []
	for dirpath, _, files in os.walk(tests_dir):
		for name in sorted(files):
			if name.endswith(".gd"):
				path = os.path.join(dirpath, name)
				rel = os.path.relpath(path, root).replace(os.sep, "/")
				with open(path, encoding="utf-8") as fh:
					found.append((rel, fh.read()))
	return found


def main() -> int:
	root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
	tests = test_files(root)

	missing = []
	total = 0
	for rel, func, lineno in iter_script_functions(root):
		if func in LIFECYCLE:
			continue
		total += 1
		basename = os.path.basename(rel)
		# Tests that load this script (by full path or basename).
		relevant = [text for _, text in tests if basename in text or rel in text]
		if not relevant:
			missing.append("%s:%d  %s()  (no test references this script)" % (rel, lineno, func))
			continue
		corpus = "\n".join(relevant)
		if not re.search(r"\b%s\b" % re.escape(func), corpus):
			missing.append("%s:%d  %s()" % (rel, lineno, func))

	if missing:
		print("FAIL: %d function(s) never referenced by a test of their script:" % len(missing))
		for item in missing:
			print("  ", item)
		return 1
	print("PASS: all %d functions are referenced by unit tests" % total)
	return 0


if __name__ == "__main__":
	sys.exit(main())

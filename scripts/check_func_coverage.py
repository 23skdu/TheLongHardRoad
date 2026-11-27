"""Verify every function in scripts/ is called by a test of its script."""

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


def iter_script_functions(root: str):
	"""Yield (script_rel_path, function_name, line_number) for scripts/."""
	scripts_dir = os.path.join(root, "scripts")
	for dirpath, dirnames, files in os.walk(scripts_dir):
		dirnames[:] = [d for d in dirnames if d not in ("__pycache__", ".godot")]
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


def test_files(root: str) -> list:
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


def check_root(root: str) -> int:
	tests = test_files(root)

	missing = []
	total = 0
	for rel, func, lineno in iter_script_functions(root):
		if func in LIFECYCLE:
			continue
		total += 1
		basename = os.path.basename(rel)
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


def main() -> int:
	root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
	return check_root(root)


if __name__ == "__main__":
	sys.exit(main())

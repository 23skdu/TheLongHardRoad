"""Deep dead-code and wiring scanner for Godot project files.

Checks:
1. Duplicate GDScript basenames under scripts/.
2. Orphaned .import files whose source asset no longer exists.
3. Unwired production scripts (every production .gd under scripts/ must be
   referenced by project.godot, a scene under scenes/, or another production script).
4. Unused private helper functions (func _name not referenced anywhere else in its file).
"""

import os
import re
import sys

SKIP_DIRS = {"__pycache__", ".godot", "venv", "addons", "build", ".git"}
GODOT_VIRTUALS = {
	"_init",
	"_ready",
	"_process",
	"_physics_process",
	"_enter_tree",
	"_exit_tree",
	"_notification",
	"_input",
	"_unhandled_input",
	"_unhandled_key_input",
	"_draw",
	"_gui_input",
}
PRIVATE_FUNC_RE = re.compile(r"^\s*(?:static\s+)?func\s+(_[A-Za-z0-9_]+)\s*\(")


def find_duplicate_basenames(root: str) -> list:
	seen = {}
	dups = []
	for dirpath, dirnames, files in os.walk(os.path.join(root, "scripts")):
		dirnames[:] = sorted(d for d in dirnames if d not in SKIP_DIRS)
		for name in sorted(files):
			if not name.endswith(".gd"):
				continue
			full = os.path.join(dirpath, name)
			if name in seen:
				dups.append((name, seen[name], full))
			else:
				seen[name] = full
	return dups


def find_orphaned_imports(root: str) -> list:
	orphans = []
	for dirpath, dirnames, files in os.walk(root):
		dirnames[:] = sorted(d for d in dirnames if d not in SKIP_DIRS)
		for name in sorted(files):
			if not name.endswith(".import"):
				continue
			source = os.path.join(dirpath, name[: -len(".import")])
			if not os.path.exists(source):
				orphans.append(os.path.relpath(os.path.join(dirpath, name), root).replace(os.sep, "/"))
	return orphans


def find_unwired_scripts(root: str) -> list:
	scripts_dir = os.path.join(root, "scripts")
	prod_scripts = []
	corpus_by_file = {}

	for dirpath, dirnames, files in os.walk(scripts_dir):
		dirnames[:] = sorted(d for d in dirnames if d not in SKIP_DIRS)
		if "testing" in dirpath.split(os.sep):
			continue
		for name in sorted(files):
			if not name.endswith(".gd") or name == "run_tests.gd":
				continue
			full = os.path.join(dirpath, name)
			rel = os.path.relpath(full, root).replace(os.sep, "/")
			prod_scripts.append(rel)
			with open(full, encoding="utf-8") as fh:
				corpus_by_file[rel] = fh.read()

	external_corpus = []
	manifest = os.path.join(root, "project.godot")
	if os.path.isfile(manifest):
		with open(manifest, encoding="utf-8") as fh:
			external_corpus.append(fh.read())

	scenes_dir = os.path.join(root, "scenes")
	if os.path.isdir(scenes_dir):
		for dirpath, dirnames, files in os.walk(scenes_dir):
			dirnames[:] = sorted(d for d in dirnames if d not in SKIP_DIRS)
			for name in sorted(files):
				if name.endswith(".tscn") or name.endswith(".tres"):
					with open(os.path.join(dirpath, name), encoding="utf-8") as fh:
						external_corpus.append(fh.read())

	ext_blob = "\n".join(external_corpus)
	unwired = []
	for rel in prod_scripts:
		res_path = "res://" + rel
		other_blob = ext_blob + "\n" + "\n".join(
			text for other_rel, text in corpus_by_file.items() if other_rel != rel
		)
		if res_path not in other_blob:
			unwired.append(rel)
	return unwired


def find_unused_private_functions(root: str) -> list:
	unused = []
	scripts_dir = os.path.join(root, "scripts")
	for dirpath, dirnames, files in os.walk(scripts_dir):
		dirnames[:] = sorted(d for d in dirnames if d not in SKIP_DIRS)
		for name in sorted(files):
			if not name.endswith(".gd"):
				continue
			full = os.path.join(dirpath, name)
			rel = os.path.relpath(full, root).replace(os.sep, "/")
			with open(full, encoding="utf-8") as fh:
				text = fh.read()
			for lineno, line in enumerate(text.splitlines(), 1):
				m = PRIVATE_FUNC_RE.match(line)
				if not m:
					continue
				fn = m.group(1)
				if fn in GODOT_VIRTUALS:
					continue
				# Count word occurrences; definition itself is 1, so require >= 2.
				occurrences = len(re.findall(r"\b%s\b" % re.escape(fn), text))
				if occurrences < 2:
					unused.append("%s:%d %s()" % (rel, lineno, fn))
	return unused


def scan_repo(root: str) -> int:
	dups = find_duplicate_basenames(root)
	orphans = find_orphaned_imports(root)
	unwired = find_unwired_scripts(root)
	unused_priv = find_unused_private_functions(root)

	failed = False
	if dups:
		failed = True
		print("FAIL: duplicate script basenames:")
		for d in dups:
			print("  ", d)
	if orphans:
		failed = True
		print("FAIL: orphaned .import files without source asset:")
		for o in orphans:
			print("  ", o)
	if unwired:
		failed = True
		print("FAIL: unwired production scripts (never referenced by scenes, project.godot, or production code):")
		for u in unwired:
			print("  ", u)
	if unused_priv:
		failed = True
		print("FAIL: unused private helper functions:")
		for fn in unused_priv:
			print("  ", fn)
	if failed:
		return 1
	print("PASS: no duplicate basenames, orphaned imports, unwired scripts, or unused private helpers")
	return 0


def main() -> int:
	root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
	return scan_repo(root)


if __name__ == "__main__":
	sys.exit(main())

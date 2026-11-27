"""Fail if any project GDScript file fails to parse.

GUT silently drops test scripts that do not parse: the suite still reports
"all tests passed" while the tests inside those files never run. This gate
parses every script under scripts/ and tests/ with `godot --check-only` so a
broken test file can never pass the verification gate unnoticed.
"""

import os
import subprocess
import sys

SKIP_DIRS = {"__pycache__", ".godot", "venv", "addons", "build"}


def autoload_names(root: str) -> set:
	"""Return the autoload singleton names declared in project.godot.

	`godot --check-only` never boots the SceneTree, so autoload identifiers are
	out of scope for it; those compile errors are not parse errors.
	"""
	names = set()
	manifest = os.path.join(root, "project.godot")
	if not os.path.isfile(manifest):
		return names
	in_autoload = False
	with open(manifest, encoding="utf-8") as handle:
		for line in handle:
			stripped = line.strip()
			if stripped.startswith("[") and stripped.endswith("]"):
				in_autoload = stripped == "[autoload]"
				continue
			if in_autoload and "=" in stripped and not stripped.startswith(";"):
				names.add(stripped.split("=", 1)[0].strip())
	return names


def collect_targets(root: str) -> list:
	"""Return repo-relative res:// paths of every GDScript file under scripts/ and tests/."""
	targets = []
	for base in ("scripts", "tests"):
		base_dir = os.path.join(root, base)
		if not os.path.isdir(base_dir):
			continue
		for dirpath, dirnames, files in os.walk(base_dir):
			dirnames[:] = sorted(d for d in dirnames if d not in SKIP_DIRS)
			for name in sorted(files):
				if name.endswith(".gd"):
					rel = os.path.relpath(os.path.join(dirpath, name), root)
					targets.append(rel.replace(os.sep, "/"))
	return sorted(targets)


def check_file(godot: str, root: str, rel: str, autoloads: set) -> bool:
	"""Return True when the file parses cleanly.

	Compile errors caused solely by autoload singletons are tolerated: those
	identifiers only exist once the SceneTree boots, which `--check-only`
	does not do. Genuine parse errors always fail.
	"""
	result = subprocess.run(
		[godot, "--headless", "--check-only", "--script", "res://" + rel, "--path", root],
		capture_output=True,
		text=True,
	)
	output = result.stdout + result.stderr
	if result.returncode == 0:
		return True
	if "Parse Error" in output:
		return False
	for line in output.splitlines():
		if "Identifier not found:" not in line:
			continue
		identifier = line.rsplit("Identifier not found:", 1)[1].strip()
		if identifier not in autoloads:
			return False
	return True


def main() -> int:
	root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
	godot = os.environ.get("GODOT", "godot")
	targets = collect_targets(root)
	if not targets:
		print("FAIL: no GDScript files found to parse")
		return 1

	autoloads = autoload_names(root)
	failed = []
	for rel in targets:
		if not check_file(godot, root, rel, autoloads):
			failed.append(rel)

	if failed:
		print("FAIL: %d GDScript file(s) failed to parse:" % len(failed))
		for rel in failed:
			print("  ", rel)
		return 1
	print("PASS: all %d GDScript files parse cleanly" % len(targets))
	return 0


if __name__ == "__main__":
	sys.exit(main())

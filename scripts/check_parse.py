"""Fail if any project GDScript file fails to parse.

GUT silently drops test scripts that do not parse: the suite still reports
"all tests passed" while the tests inside those files never run. This gate
parses every script under scripts/ and tests/ with `godot --check-only` in
parallel so broken scripts can never pass the verification gate unnoticed.
"""

from concurrent.futures import ThreadPoolExecutor
import os
import subprocess
import sys

SKIP_DIRS = {"__pycache__", ".godot", "venv", "addons", "build"}


def autoload_names(root: str) -> set:
	"""Return the autoload singleton names declared in project.godot."""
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


def check_file(godot: str, root: str, rel: str, autoloads: set, runner=subprocess.run) -> bool:
	"""Return True when the file parses cleanly."""
	result = runner(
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


def check_root(root: str, godot: str, runner=subprocess.run, max_workers: int = 0) -> int:
	targets = collect_targets(root)
	if not targets:
		print("FAIL: no GDScript files found to parse")
		return 1

	autoloads = autoload_names(root)
	workers = max_workers if max_workers > 0 else max(1, min(os.cpu_count() or 4, len(targets)))
	failed = []
	with ThreadPoolExecutor(max_workers=workers) as pool:
		results = list(
			pool.map(lambda rel: (rel, check_file(godot, root, rel, autoloads, runner=runner)), targets)
		)
	for rel, ok in results:
		if not ok:
			failed.append(rel)

	if failed:
		print("FAIL: %d GDScript file(s) failed to parse:" % len(failed))
		for rel in failed:
			print("  ", rel)
		return 1
	print("PASS: all %d GDScript files parse cleanly" % len(targets))
	return 0


def main() -> int:
	root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
	godot = os.environ.get("GODOT", "godot")
	return check_root(root, godot)


if __name__ == "__main__":
	sys.exit(main())

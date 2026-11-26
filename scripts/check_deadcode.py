"""Scan scripts for obvious dead-code smells (duplicate basenames)."""

import os
import sys


def main() -> int:
	root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
	seen = {}
	dups = []
	for dirpath, _, files in os.walk(os.path.join(root, "scripts")):
		for name in files:
			if not name.endswith(".gd"):
				continue
			if name in seen:
				dups.append((name, seen[name], os.path.join(dirpath, name)))
			else:
				seen[name] = os.path.join(dirpath, name)
	if dups:
		print("FAIL: duplicate script basenames:")
		for d in dups:
			print("  ", d)
		return 1
	print("PASS: no duplicate script basenames")
	return 0


if __name__ == "__main__":
	sys.exit(main())
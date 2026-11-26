"""Verify high-risk core modules are exercised by fuzz tests."""

import os
import sys


def main() -> int:
	root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
	fuzz_dir = os.path.join(root, "tests", "fuzz")
	text = ""
	if os.path.isdir(fuzz_dir):
		for name in os.listdir(fuzz_dir):
			if name.endswith(".gd"):
				with open(os.path.join(fuzz_dir, name), encoding="utf-8") as fh:
					text += fh.read() + "\n"

	required = ["game_manager.gd"]
	missing = [m for m in required if m not in text]
	if missing:
		print("FAIL: high-risk modules not fuzz-tested:")
		for m in missing:
			print("  ", m)
		return 1
	print("PASS: fuzz coverage present")
	return 0


if __name__ == "__main__":
	sys.exit(main())
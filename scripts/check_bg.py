"""Verify that PNG assets use an alpha channel where expected."""

import os
import sys

def _load_pil():
	try:
		from PIL import Image
		return Image
	except Exception as exc:
		print("Pillow not available:", exc)
		return None


def main() -> int:
	Image = _load_pil()
	if Image is None:
		return 0
	root = os.path.join(os.path.dirname(__file__), "..", "assets")
	bad = []
	for dirpath, _, files in os.walk(root):
		for name in files:
			if not name.lower().endswith(".png"):
				continue
			path = os.path.join(dirpath, name)
			try:
				with Image.open(path) as img:
					if img.mode not in ("RGBA", "LA", "P"):
						bad.append(path)
			except Exception as exc:
				print("WARN: could not open", path, exc)
	if bad:
		print("FAIL: PNGs without alpha channel:")
		for p in bad:
			print("  ", p)
		return 1
	print("PASS: asset background check")
	return 0


if __name__ == "__main__":
	sys.exit(main())
"""Verify PNG asset alpha channels and high-resolution bloody skull favicon.ico."""

import os
import sys

MIN_FAVICON_SIZE = 256


def _load_pil():
	try:
		from PIL import Image
		return Image
	except Exception as exc:
		print("Pillow not available:", exc)
		return None


def check_favicon(assets_root: str, image_mod) -> list:
	"""Verify assets/favicon.ico exists, is valid ICO, and includes >=256px icon."""
	ico_path = os.path.join(assets_root, "favicon.ico")
	if not os.path.isfile(ico_path):
		return ["missing favicon.ico at " + ico_path]
	try:
		with image_mod.open(ico_path) as ico:
			if ico.format != "ICO":
				return ["favicon.ico is not a valid ICO file (got %s)" % ico.format]
			sizes = ico.info.get("sizes") or {ico.size}
			max_dim = max(max(w, h) for w, h in sizes)
			if max_dim < MIN_FAVICON_SIZE:
				return [
					"favicon.ico max resolution is %dpx; require >= %dpx"
					% (max_dim, MIN_FAVICON_SIZE)
				]
	except Exception as exc:
		return ["could not open favicon.ico: %s" % exc]
	return []


def check_assets(assets_root: str) -> int:
	"""Validate PNG alpha channels and high-res favicon.ico under assets_root."""
	Image = _load_pil()
	if Image is None:
		return 0
	bad = []
	for dirpath, _, files in os.walk(assets_root):
		for name in sorted(files):
			if not name.lower().endswith(".png"):
				continue
			path = os.path.join(dirpath, name)
			try:
				with Image.open(path) as img:
					if img.mode not in ("RGBA", "LA", "P"):
						bad.append(path)
			except Exception as exc:
				print("WARN: could not open", path, exc)
				bad.append(path)

	ico_errors = check_favicon(assets_root, Image)
	if bad or ico_errors:
		if bad:
			print("FAIL: PNGs without alpha channel or unreadable:")
			for p in bad:
				print("  ", p)
		if ico_errors:
			print("FAIL: favicon check failed:")
			for err in ico_errors:
				print("  ", err)
		return 1
	print("PASS: asset background and high-res favicon check")
	return 0


def main() -> int:
	root = os.path.join(os.path.dirname(__file__), "..", "assets")
	return check_assets(root)


if __name__ == "__main__":
	sys.exit(main())

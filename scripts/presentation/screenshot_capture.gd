extends RefCounted

## Captures viewport screenshots and saves PNG files safely under `user://`
## on Desktop or triggers a browser PNG download on Web builds.

const DEFAULT_DIR: String = "user://screenshots"


static func is_safe_screenshot_dir(dir_path: String) -> bool:
	var clean := dir_path.strip_edges()
	if not clean.begins_with("user://"):
		return false
	if clean.contains("..") or clean.contains("\\") or clean.contains("\n") or clean.contains("\r"):
		return false
	return clean.length() > "user://".length()


static func sanitize_prefix(prefix: String) -> String:
	var trimmed := prefix.strip_edges()
	var out := ""
	for i in range(trimmed.length()):
		if out.length() >= 32:
			break
		var ch := trimmed.substr(i, 1)
		var code := ch.unicode_at(0)
		var is_digit := code >= 48 and code <= 57
		var is_upper := code >= 65 and code <= 90
		var is_lower := code >= 97 and code <= 122
		if is_digit or is_upper or is_lower or ch == "_" or ch == "-":
			out += ch
	return out if out != "" else "tlhr"


static func build_filename(prefix: String = "tlhr", timestamp_ms: int = -1) -> String:
	var clean_prefix := sanitize_prefix(prefix)
	var dt := Time.get_datetime_dict_from_system()
	var ms := (Time.get_ticks_msec() % 1000) if timestamp_ms < 0 else (absi(timestamp_ms) % 1000)
	return "%s_%04d%02d%02d_%02d%02d%02d_%03d.png" % [
		clean_prefix,
		int(dt.get("year", 2026)),
		int(dt.get("month", 1)),
		int(dt.get("day", 1)),
		int(dt.get("hour", 0)),
		int(dt.get("minute", 0)),
		int(dt.get("second", 0)),
		ms,
	]


static func capture_image(viewport: Viewport) -> Image:
	if viewport == null or DisplayServer.get_name() == "headless":
		return null
	var tex := viewport.get_texture()
	if tex == null:
		return null
	var img := tex.get_image()
	if img == null or img.is_empty():
		return null
	return img


static func save_image(img: Image, dir_path: String = DEFAULT_DIR, prefix: String = "tlhr") -> Dictionary:
	var fail := {"ok": false, "path": "", "filename": "", "bytes": 0}
	if img == null or img.is_empty():
		return fail
	if not is_safe_screenshot_dir(dir_path):
		return fail
	var filename := build_filename(prefix)
	var png_bytes := img.save_png_to_buffer()
	if png_bytes.is_empty():
		return fail
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(png_bytes, filename, "image/png")
		return {"ok": true, "path": filename, "filename": filename, "bytes": png_bytes.size()}
	var abs_dir := ProjectSettings.globalize_path(dir_path)
	var mk_err := DirAccess.make_dir_recursive_absolute(abs_dir)
	if mk_err != OK and mk_err != ERR_ALREADY_EXISTS:
		return fail
	var res_path := dir_path.rstrip("/") + "/" + filename
	var abs_file := ProjectSettings.globalize_path(res_path)
	var fh := FileAccess.open(abs_file, FileAccess.WRITE)
	if fh == null:
		return fail
	fh.store_buffer(png_bytes)
	fh.close()
	return {"ok": true, "path": res_path, "filename": filename, "bytes": png_bytes.size()}


static func capture_viewport(viewport: Viewport, dir_path: String = DEFAULT_DIR, prefix: String = "tlhr") -> Dictionary:
	var img := capture_image(viewport)
	if img == null:
		return {"ok": false, "path": "", "filename": "", "bytes": 0}
	return save_image(img, dir_path, prefix)

extends RefCounted

## Settings storage for audio volumes and accessibility (colorblind mode, text scale),
## with strict `user://` path validation, bounded reads, and value sanitization.

const MAX_SETTINGS_BYTES: int = 16384

var settings: Dictionary = {
	"music_volume": 1.0,
	"sfx_volume": 1.0,
	"colorblind": false,
	"fullscreen": false,
	"text_scale": 1.0,
	"theme_song": "embers_of_the_nameless",
}


static func apply_fullscreen(enabled: bool) -> bool:
	if DisplayServer.get_name() == "headless":
		return enabled
	var target_mode := DisplayServer.WINDOW_MODE_FULLSCREEN if enabled else DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(target_mode)
	return enabled


static func is_safe_settings_path(path: String) -> bool:
	var clean := path.strip_edges()
	if not clean.begins_with("user://") or not clean.ends_with(".json"):
		return false
	if clean.contains("..") or clean.contains("\\") or clean.contains("\n") or clean.contains("\r"):
		return false
	return clean.length() > "user://.json".length()


func get_setting(key: String, default_value: Variant = null) -> Variant:
	if settings.has(key):
		return settings[key]
	return default_value


func set_setting(key: String, value: Variant) -> void:
	match key:
		"music_volume", "sfx_volume":
			if value is int or value is float:
				var f := float(value)
				if not is_nan(f) and not is_inf(f):
					settings[key] = clampf(f, 0.0, 1.5)
		"text_scale":
			if value is int or value is float:
				var f := float(value)
				if not is_nan(f) and not is_inf(f):
					settings[key] = clampf(f, 0.85, 1.5)
		"colorblind", "fullscreen":
			if value is bool:
				settings[key] = value
		"theme_song":
			if value is String:
				var clean := str(value).strip_edges().to_lower()
				if clean != "" and clean.length() <= 40 and not clean.contains("..") and not clean.contains("/"):
					settings[key] = clean
		_:
			settings[key] = value


func reset_defaults() -> void:
	settings = {
		"music_volume": 1.0,
		"sfx_volume": 1.0,
		"colorblind": false,
		"fullscreen": false,
		"text_scale": 1.0,
		"theme_song": "embers_of_the_nameless",
	}


func to_dict() -> Dictionary:
	return settings.duplicate(true)


## Pushes every setting onto a target that understands them (for example
## `AudioManager.apply_settings` or `HudOverlay.apply_settings`).
func apply_to(target: Object) -> void:
	if target != null and target.has_method("apply_settings"):
		target.apply_settings(settings)


func save_to_file(path: String = "user://settings.json") -> bool:
	if not is_safe_settings_path(path):
		return false
	var abs_path := ProjectSettings.globalize_path(path)
	var parent := abs_path.get_base_dir()
	var mk_err := DirAccess.make_dir_recursive_absolute(parent)
	if mk_err != OK and mk_err != ERR_ALREADY_EXISTS:
		return false
	var fh := FileAccess.open(abs_path, FileAccess.WRITE)
	if fh == null:
		return false
	fh.store_string(JSON.stringify(settings))
	fh.close()
	return true


func load_from_file(path: String = "user://settings.json") -> bool:
	if not is_safe_settings_path(path):
		return false
	var abs_path := ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(abs_path):
		return false
	var fh := FileAccess.open(abs_path, FileAccess.READ)
	if fh == null:
		return false
	var length := fh.get_length()
	if length <= 0 or length > MAX_SETTINGS_BYTES:
		fh.close()
		return false
	var raw := fh.get_as_text()
	fh.close()
	var parser := JSON.new()
	if parser.parse(raw) != OK:
		return false
	var parsed: Variant = parser.data
	if not (parsed is Dictionary):
		return false
	for key in ["music_volume", "sfx_volume", "colorblind", "fullscreen", "text_scale", "theme_song"]:
		if parsed.has(key):
			set_setting(key, parsed[key])
	return true

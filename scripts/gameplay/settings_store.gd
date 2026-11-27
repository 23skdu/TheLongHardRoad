extends RefCounted

## Settings storage for audio volumes and accessibility (colorblind mode, text scale).

var settings: Dictionary = {
	"music_volume": 1.0,
	"sfx_volume": 1.0,
	"colorblind": false,
	"text_scale": 1.0,
}


func get_setting(key: String, default_value: Variant = null) -> Variant:
	if settings.has(key):
		return settings[key]
	return default_value


func set_setting(key: String, value: Variant) -> void:
	if key == "text_scale" and (value is int or value is float):
		settings[key] = clampf(float(value), 0.85, 1.5)
	else:
		settings[key] = value


func reset_defaults() -> void:
	settings = {
		"music_volume": 1.0,
		"sfx_volume": 1.0,
		"colorblind": false,
		"text_scale": 1.0,
	}


func to_dict() -> Dictionary:
	return settings.duplicate(true)


## Pushes every setting onto a target that understands them (for example
## `AudioManager.apply_settings` or `HudOverlay.apply_settings`).
func apply_to(target: Object) -> void:
	if target != null and target.has_method("apply_settings"):
		target.apply_settings(settings)


func save_to_file(path: String = "user://settings.json") -> bool:
	var abs_path := ProjectSettings.globalize_path(path)
	var parent := abs_path.get_base_dir()
	DirAccess.make_dir_recursive_absolute(parent)
	var fh := FileAccess.open(abs_path, FileAccess.WRITE)
	if fh == null:
		return false
	fh.store_string(JSON.stringify(settings))
	fh.close()
	return true


func load_from_file(path: String = "user://settings.json") -> bool:
	var abs_path := ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(abs_path):
		return false
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(abs_path)) != OK:
		return false
	var parsed: Variant = parser.data
	if not (parsed is Dictionary):
		return false
	for key in ["music_volume", "sfx_volume", "colorblind", "text_scale"]:
		if parsed.has(key):
			set_setting(key, parsed[key])
	return true

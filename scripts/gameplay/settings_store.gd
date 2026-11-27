extends RefCounted

## Simple settings storage.

var settings: Dictionary = {
	"music_volume": 1.0,
	"sfx_volume": 1.0,
	"colorblind": false,
}


func get_setting(key: String, default_value: Variant = null) -> Variant:
	if settings.has(key):
		return settings[key]
	return default_value


func set_setting(key: String, value: Variant) -> void:
	settings[key] = value


func reset_defaults() -> void:
	settings = {
		"music_volume": 1.0,
		"sfx_volume": 1.0,
		"colorblind": false,
	}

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


func to_dict() -> Dictionary:
	return settings.duplicate(true)


## Pushes every setting onto a target that understands them (for example
## `AudioManager.apply_settings`).
func apply_to(target: Object) -> void:
	if target != null and target.has_method("apply_settings"):
		target.apply_settings(settings)

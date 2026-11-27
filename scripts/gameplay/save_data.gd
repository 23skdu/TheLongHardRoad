extends RefCounted

## Serialization helpers for game state.

var data: Dictionary = {}


func set_value(key: String, value: Variant) -> void:
	data[key] = value


func get_value(key: String, default_value: Variant = null) -> Variant:
	if data.has(key):
		return data[key]
	return default_value


func to_dict() -> Dictionary:
	return data.duplicate(true)


func from_dict(d: Dictionary) -> void:
	data = d.duplicate(true)


func has_key(key: String) -> bool:
	return data.has(key)

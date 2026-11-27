extends Node

## Scene loading helper with strict res://scenes/ path allowlisting.


static func is_allowed_scene_path(scene_path: String) -> bool:
	var clean := scene_path.strip_edges()
	if clean == "":
		return false
	if not clean.begins_with("res://scenes/") or not clean.ends_with(".tscn"):
		return false
	if clean.contains("..") or clean.contains("\\") or clean.contains("\n") or clean.contains("\r"):
		return false
	return true


func go_to(scene_path: String) -> void:
	var clean := scene_path.strip_edges()
	if clean == "":
		return
	if not is_allowed_scene_path(clean):
		push_error("Rejected unsafe scene path: %s" % clean)
		return
	var err := get_tree().change_scene_to_file(clean)
	if err != OK:
		push_error("Failed to change scene to %s (err=%d)" % [clean, err])

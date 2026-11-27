extends Node

## Scene loading helper.

func go_to(scene_path: String) -> void:
	if scene_path.strip_edges() == "":
		return
	var err := get_tree().change_scene_to_file(scene_path)
	if err != OK:
		push_error("Failed to change scene to %s (err=%d)" % [scene_path, err])
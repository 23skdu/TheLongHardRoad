extends RefCounted

## Collects unique clues about the player's identity.

var clues: Array[String] = []


func add_clue(text: String) -> bool:
	var t := text.strip_edges()
	if t == "":
		return false
	if t in clues:
		return false
	clues.append(t)
	return true


func has_clue(text: String) -> bool:
	return text in clues


func count() -> int:
	return clues.size()


func clear() -> void:
	clues.clear()

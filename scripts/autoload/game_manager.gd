extends Node

## High-level game state for The Long Hard Road.
## Tracks which body parts the player (a ghost spirit) has reclaimed.
##
## Campaign progression and clue storage are delegated to the shared
## `LevelProgression` and `ClueJournal` models so there is exactly one
## implementation of each rule.

const ClueJournal := preload("res://scripts/gameplay/clue_journal.gd")
const LevelProgression := preload("res://scripts/gameplay/level_progression.gd")

enum BodyPart {
	LEG_LEFT,
	LEG_RIGHT,
	ARM_LEFT,
	ARM_RIGHT,
	TORSO,
	HEAD,
}

const BODY_PART_ORDER: Array[int] = [
	BodyPart.LEG_LEFT,
	BodyPart.LEG_RIGHT,
	BodyPart.ARM_LEFT,
	BodyPart.ARM_RIGHT,
	BodyPart.TORSO,
	BodyPart.HEAD,
]

# Campaign shape, owned by LevelProgression.
const LEVELS_PER_SET: int = LevelProgression.LEVELS_PER_SET
const NUM_SETS: int = LevelProgression.NUM_SETS

# Coin economy (collected from defeated ghosts in Set 1).
enum Coin {
	COPPER = 1,
	SILVER = 5,
	GOLD = 25,
}

var progression := LevelProgression.new()
var journal := ClueJournal.new()
var reclaimed_parts: Array[int] = []
var coins: int = 0

var current_set: int:
	get:
		return progression.current_set

var current_level: int:
	get:
		return progression.current_level

var clues: Array[String]:
	get:
		return journal.clues


func _ready() -> void:
	reset()


func reset() -> void:
	reclaimed_parts.clear()
	progression.reset()
	journal.clear()
	coins = 0


func add_coin(denomination: Coin) -> void:
	coins += int(denomination)


func coin_count() -> int:
	return coins


func reclaim_part(part: BodyPart) -> void:
	if part in reclaimed_parts:
		return
	reclaimed_parts.append(part)


func has_part(part: BodyPart) -> bool:
	return part in reclaimed_parts


func all_parts_reclaimed() -> bool:
	for part in BODY_PART_ORDER:
		if part not in reclaimed_parts:
			return false
	return true


func advance_level() -> void:
	progression.advance()


func add_clue(text: String) -> void:
	journal.add_clue(text)


func has_clue(text: String) -> bool:
	return journal.has_clue(text)


func campaign_complete() -> bool:
	return progression.is_finished()


## Snapshot of everything the save system needs to restore this state.
func to_dict() -> Dictionary:
	return {
		"reclaimed_parts": reclaimed_parts.duplicate(),
		"clues": journal.clues.duplicate(),
		"coins": coins,
		"set": progression.current_set,
		"level": progression.current_level,
		"finished": progression.is_finished(),
	}


## Restore a snapshot produced by to_dict(); malformed entries are ignored.
func from_dict(data: Dictionary) -> void:
	reset()
	var parts: Variant = data.get("reclaimed_parts", [])
	if parts is Array:
		for part in parts:
			if part is int and int(part) not in reclaimed_parts:
				reclaimed_parts.append(int(part))
	var clue_list: Variant = data.get("clues", [])
	if clue_list is Array:
		for clue in clue_list:
			journal.add_clue(str(clue))
	var stash: Variant = data.get("coins", 0)
	if stash is int:
		coins = maxi(0, int(stash))
	var loaded_set: Variant = data.get("set", 1)
	var loaded_level: Variant = data.get("level", 1)
	progression.current_set = clampi(int(loaded_set), 1, NUM_SETS)
	progression.current_level = clampi(int(loaded_level), 1, LEVELS_PER_SET)
	progression.finished = bool(data.get("finished", false))

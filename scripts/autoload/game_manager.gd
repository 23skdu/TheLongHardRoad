extends Node

## High-level game state for The Long Hard Road.
## Tracks which body parts the player (a ghost spirit) has reclaimed.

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

# Number of levels per "set" of the campaign.
const LEVELS_PER_SET: int = 6
const NUM_SETS: int = 3

var reclaimed_parts: Array[int] = []
var current_set: int = 1
var current_level: int = 1
var clues: Array[String] = []

# Coin economy (collected from defeated ghosts in Set 1).
enum Coin {
	COPPER = 1,
	SILVER = 5,
	GOLD = 25,
}
var coins: int = 0


func _ready() -> void:
	reset()


func reset() -> void:
	reclaimed_parts.clear()
	current_set = 1
	current_level = 1
	clues.clear()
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
	current_level += 1
	if current_level > LEVELS_PER_SET:
		current_level = 1
		current_set += 1


func add_clue(text: String) -> void:
	if text.strip_edges() != "" and text not in clues:
		clues.append(text)


func campaign_complete() -> bool:
	return current_set > NUM_SETS
extends RefCounted

## A ghost enemy encountered in Set 1. Drops a coin from under its tongue.

enum Rarity {
	COMMON,
	UNCOMMON,
	RARE,
}

var coin_value: int = 1  # copper by default


func _init(rarity: Rarity = Rarity.COMMON) -> void:
	match rarity:
		Rarity.COMMON:
			coin_value = 1  # copper
		Rarity.UNCOMMON:
			coin_value = 5  # silver
		Rarity.RARE:
			coin_value = 25  # gold


func on_defeat() -> int:
	return coin_value


static func roll_rarity(rng: RandomNumberGenerator) -> Rarity:
	var roll := rng.randf()
	if roll < 0.05:
		return Rarity.RARE
	elif roll < 0.25:
		return Rarity.UNCOMMON
	return Rarity.COMMON

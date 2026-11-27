extends RefCounted

## A ghost enemy encountered in Set 1. Drops a coin hidden under its tongue:
## copper (common = 1), silver (uncommon = 5), or gold (rare = 25).

enum Rarity {
	COMMON,
	UNCOMMON,
	RARE,
}

var rarity: Rarity = Rarity.COMMON
var coin_value: int = 1  # copper by default


func _init(r: Rarity = Rarity.COMMON) -> void:
	rarity = r
	match rarity:
		Rarity.COMMON:
			coin_value = 1  # copper
		Rarity.UNCOMMON:
			coin_value = 5  # silver
		Rarity.RARE:
			coin_value = 25  # gold


func on_defeat() -> int:
	return coin_value


func denomination_name() -> String:
	match rarity:
		Rarity.RARE:
			return "gold"
		Rarity.UNCOMMON:
			return "silver"
		_:
			return "copper"


static func roll_rarity(rng: RandomNumberGenerator) -> Rarity:
	var roll := rng.randf()
	if roll < 0.05:
		return Rarity.RARE
	elif roll < 0.25:
		return Rarity.UNCOMMON
	return Rarity.COMMON

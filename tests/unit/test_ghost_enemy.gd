extends GutTest


func test_common_coin() -> void:
	var ge = load("res://scripts/gameplay/ghost_enemy.gd").new()
	assert_eq(ge.on_defeat(), 1)
	assert_eq(ge.denomination_name(), "copper")


func test_uncommon_coin() -> void:
	var cls = load("res://scripts/gameplay/ghost_enemy.gd")
	var ge = cls.new(cls.Rarity.UNCOMMON)
	assert_eq(ge.on_defeat(), 5)
	assert_eq(ge.denomination_name(), "silver")


func test_rare_coin() -> void:
	var cls = load("res://scripts/gameplay/ghost_enemy.gd")
	var ge = cls.new(cls.Rarity.RARE)
	assert_eq(ge.on_defeat(), 25)
	assert_eq(ge.denomination_name(), "gold")


func test_roll_rarity_returns_valid() -> void:
	var cls = load("res://scripts/gameplay/ghost_enemy.gd")
	var rng = RandomNumberGenerator.new()
	rng.seed = 42
	for i in range(100):
		var r = cls.roll_rarity(rng)
		assert_true(r == cls.Rarity.COMMON or r == cls.Rarity.UNCOMMON or r == cls.Rarity.RARE)

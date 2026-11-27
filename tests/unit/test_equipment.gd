extends GutTest

var eq

func before_each() -> void:
	eq = load("res://scripts/gameplay/equipment.gd").new()

func test_none_equipped_initially() -> void:
	assert_false(eq.all_equipped())
	assert_eq(eq.armor_bonus(), 0.0)

func test_equip_and_has() -> void:
	eq.equip(eq.Slot.WEAPON, "gladius")
	assert_true(eq.has_item(eq.Slot.WEAPON))
	assert_eq(eq.item_in(eq.Slot.WEAPON), "gladius")

func test_unequip() -> void:
	eq.equip(eq.Slot.SHIELD, "shield")
	eq.unequip(eq.Slot.SHIELD)
	assert_false(eq.has_item(eq.Slot.SHIELD))

func test_armor_bonus() -> void:
	eq.equip(eq.Slot.HELMET, "helmet")
	eq.equip(eq.Slot.BREASTPLATE, "breastplate")
	assert_eq(eq.armor_bonus(), 20.0)

func test_damage_bonus() -> void:
	assert_eq(eq.damage_bonus(), 0.0)
	eq.equip(eq.Slot.WEAPON, "gladius")
	assert_eq(eq.damage_bonus(), 10.0)

func test_all_equipped() -> void:
	for s in eq.Slot.values():
		eq.equip(s, "x")
	assert_true(eq.all_equipped())
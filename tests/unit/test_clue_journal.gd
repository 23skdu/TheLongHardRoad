extends GutTest

var cj

func before_each() -> void:
	cj = load("res://scripts/gameplay/clue_journal.gd").new()

func test_add_unique() -> void:
	assert_true(cj.add_clue("hello"))
	assert_false(cj.add_clue("hello"))
	assert_eq(cj.count(), 1)

func test_empty_ignored() -> void:
	assert_false(cj.add_clue("  "))
	assert_eq(cj.count(), 0)

func test_has() -> void:
	cj.add_clue("abc")
	assert_true(cj.has_clue("abc"))
	assert_false(cj.has_clue("xyz"))

func test_clear() -> void:
	cj.add_clue("x")
	cj.clear()
	assert_eq(cj.count(), 0)
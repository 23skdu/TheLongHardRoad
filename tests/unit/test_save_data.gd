extends GutTest

var sd

func before_each() -> void:
	sd = load("res://scripts/gameplay/save_data.gd").new()

func test_set_get() -> void:
	sd.set_value("hp", 42)
	assert_eq(sd.get_value("hp"), 42)

func test_default() -> void:
	assert_eq(sd.get_value("missing", 7), 7)

func test_has_key() -> void:
	sd.set_value("k", 1)
	assert_true(sd.has_key("k"))
	assert_false(sd.has_key("nope"))

func test_roundtrip() -> void:
	sd.set_value("a", "b")
	var d = sd.to_dict()
	var sd2 = load("res://scripts/gameplay/save_data.gd").new()
	sd2.from_dict(d)
	assert_eq(sd2.get_value("a"), "b")
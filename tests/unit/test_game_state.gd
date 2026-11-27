extends GutTest

var gs

func before_each() -> void:
	gs = load("res://scripts/gameplay/game_state.gd").new()

func test_initial_menu() -> void:
	assert_eq(gs.state, gs.State.MENU)

func test_menu_to_playing() -> void:
	assert_true(gs.transition(gs.State.PLAYING))
	assert_true(gs.is_playing())

func test_playing_to_paused() -> void:
	gs.transition(gs.State.PLAYING)
	assert_true(gs.transition(gs.State.PAUSED))
	assert_false(gs.is_playing())

func test_invalid_transition() -> void:
	assert_false(gs.transition(gs.State.PAUSED))

func test_dead_to_menu() -> void:
	gs.transition(gs.State.PLAYING)
	gs.transition(gs.State.DEAD)
	assert_true(gs.transition(gs.State.MENU))
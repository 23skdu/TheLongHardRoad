extends RefCounted

## Simple game state machine.

enum State {
	MENU,
	PLAYING,
	PAUSED,
	DEAD,
	VICTORY,
}

var state: State = State.MENU


func transition(to: State) -> bool:
	# Allowed transitions
	match state:
		State.MENU:
			if to == State.PLAYING:
				state = to
				return true
		State.PLAYING:
			if to == State.PAUSED or to == State.DEAD or to == State.VICTORY:
				state = to
				return true
		State.PAUSED:
			if to == State.PLAYING or to == State.MENU:
				state = to
				return true
		State.DEAD:
			if to == State.MENU:
				state = to
				return true
		State.VICTORY:
			if to == State.MENU:
				state = to
				return true
	return false


func is_playing() -> bool:
	return state == State.PLAYING

extends RefCounted

## Boss with phases.

enum Phase {
	PHASE_1,
	PHASE_2,
	DEFEATED,
}

var health: float = 100.0
var max_health: float = 100.0
var phase: Phase = Phase.PHASE_1
var defeated: bool = false


func take_damage(amount: float) -> void:
	if defeated:
		return
	health -= amount
	if health <= 0.0:
		health = 0.0
		defeated = true
		phase = Phase.DEFEATED
	elif health <= max_health * 0.5 and phase == Phase.PHASE_1:
		phase = Phase.PHASE_2


func is_defeated() -> bool:
	return defeated


func current_phase() -> Phase:
	return phase

extends RefCounted

## Multi-phase boss state machine supporting all 18 campaign bosses,
## phase-specific attack patterns, and boss-defeat reward granting.

enum Phase {
	PHASE_1,
	PHASE_2,
	DEFEATED,
}

var boss_name: String = "Hell Warden"
var boss_title: String = "Keeper of the Maze"
var intro_line: String = ""
var defeat_line: String = ""
var health: float = 100.0
var max_health: float = 100.0
var damage: float = 12.0
var move_speed: float = 3.8
var set_number: int = 1
var level_number: int = 1
var phase: Phase = Phase.PHASE_1
var defeated: bool = false
var reward_claimed: bool = false
var attack_cycle: int = 0


func configure(spec: Dictionary, set_num: int = 1, level_num: int = 1) -> void:
	set_number = clampi(set_num, 1, 3)
	level_number = clampi(level_num, 1, 6)
	boss_name = str(spec.get("name", boss_name))
	boss_title = str(spec.get("title", boss_title))
	intro_line = str(spec.get("intro", ""))
	defeat_line = str(spec.get("defeat", ""))
	max_health = maxf(10.0, float(spec.get("health", max_health)))
	health = max_health
	damage = maxf(1.0, float(spec.get("damage", damage)))
	move_speed = maxf(1.0, float(spec.get("speed", move_speed)))
	phase = Phase.PHASE_1
	defeated = false
	reward_claimed = false
	attack_cycle = 0


func take_damage(amount: float) -> void:
	if defeated:
		return
	health -= maxf(0.0, amount)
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


## Selects the next attack pattern based on phase and distance to the player.
func next_attack(distance_to_player: float) -> Dictionary:
	if defeated:
		return {"kind": "none", "damage": 0.0, "range": 0.0}
	attack_cycle += 1
	var enrage_mult := 1.35 if phase == Phase.PHASE_2 else 1.0
	if distance_to_player <= 3.2:
		if phase == Phase.PHASE_2 and attack_cycle % 2 == 0:
			return {"kind": "flame_nova", "damage": damage * enrage_mult * 1.15, "range": 5.5}
		return {"kind": "slam", "damage": damage * enrage_mult, "range": 3.4}
	if phase == Phase.PHASE_2 and attack_cycle % 3 == 0:
		return {"kind": "hell_charge", "damage": damage * enrage_mult * 1.25, "range": 10.0}
	return {"kind": "fireball", "damage": damage * enrage_mult * 0.9, "range": 18.0}


## Applies this boss's campaign reward to GameManager exactly once on defeat.
func claim_reward(gm: Object) -> Dictionary:
	if not defeated or reward_claimed or gm == null:
		return {}
	if not gm.has_method("apply_boss_reward"):
		return {}
	reward_claimed = true
	return gm.apply_boss_reward(set_number, level_number)

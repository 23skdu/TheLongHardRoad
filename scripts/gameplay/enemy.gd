extends RefCounted

## Enemy combat model and AI state machine supporting Set 1 Ghosts and
## 6+ distinct demonic enemy archetypes across Sets 2 and 3.

const GhostEnemy := preload("res://scripts/gameplay/ghost_enemy.gd")

enum EnemyType {
	GHOST,
	FLAME_IMP,
	BONE_STALKER,
	HELLHOUND,
	CACODEMON,
	OBSIDIAN_GOLEM,
	ARCH_FIEND,
}

enum AIState {
	IDLE,
	PATROL,
	CHASE,
	ATTACK,
	STAGGER,
	DEAD,
}

const ARCHETYPES: Dictionary = {
	"ghost": {"type": EnemyType.GHOST, "name": "Lost Ghost", "health": 24.0, "damage": 3.0, "speed": 2.4, "range": 1.8, "sight": 10.0, "ranged": false, "cooldown": 1.5},
	"flame_imp": {"type": EnemyType.FLAME_IMP, "name": "Flame Imp", "health": 40.0, "damage": 9.0, "speed": 3.6, "range": 10.0, "sight": 16.0, "ranged": true, "cooldown": 1.3},
	"bone_stalker": {"type": EnemyType.BONE_STALKER, "name": "Bone Stalker", "health": 55.0, "damage": 13.0, "speed": 4.4, "range": 2.2, "sight": 15.0, "ranged": false, "cooldown": 0.9},
	"hellhound": {"type": EnemyType.HELLHOUND, "name": "Hellhound", "health": 45.0, "damage": 12.0, "speed": 5.5, "range": 2.4, "sight": 17.0, "ranged": false, "cooldown": 0.8},
	"cacodemon": {"type": EnemyType.CACODEMON, "name": "Cacodemon", "health": 85.0, "damage": 16.0, "speed": 3.2, "range": 13.0, "sight": 18.0, "ranged": true, "cooldown": 1.5},
	"obsidian_golem": {"type": EnemyType.OBSIDIAN_GOLEM, "name": "Obsidian Golem", "health": 130.0, "damage": 22.0, "speed": 2.4, "range": 2.8, "sight": 14.0, "ranged": false, "cooldown": 1.6},
	"arch_fiend": {"type": EnemyType.ARCH_FIEND, "name": "Arch-Fiend", "health": 115.0, "damage": 24.0, "speed": 4.2, "range": 14.0, "sight": 20.0, "ranged": true, "cooldown": 1.1},
}

var enemy_type: EnemyType = EnemyType.GHOST
var type_id: String = "ghost"
var display_name: String = "Lost Ghost"
var max_health: float = 30.0
var health: float = 30.0
var damage: float = 5.0
var move_speed: float = 3.2
var attack_range: float = 2.2
var sight_range: float = 14.0
var is_ranged: bool = false
var attack_cooldown: float = 1.0
var attack_timer: float = 0.0
var stagger_timer: float = 0.0
var ai_state: AIState = AIState.IDLE
var is_alive: bool = true
var ghost_profile: RefCounted = null


static func create_type(archetype_id: String, rng: RandomNumberGenerator = null) -> RefCounted:
	var key := archetype_id.strip_edges().to_lower()
	if not ARCHETYPES.has(key):
		key = "ghost"
	var cfg: Dictionary = ARCHETYPES[key]
	var inst: RefCounted = load("res://scripts/gameplay/enemy.gd").new()
	inst.type_id = key
	inst.enemy_type = cfg["type"]
	inst.display_name = cfg["name"]
	inst.max_health = float(cfg["health"])
	inst.health = inst.max_health
	inst.damage = float(cfg["damage"])
	inst.move_speed = float(cfg["speed"])
	inst.attack_range = float(cfg["range"])
	inst.sight_range = float(cfg["sight"])
	inst.is_ranged = bool(cfg["ranged"])
	inst.attack_cooldown = float(cfg["cooldown"])
	if key == "ghost":
		var rarity := GhostEnemy.Rarity.COMMON
		if rng != null:
			rarity = GhostEnemy.roll_rarity(rng)
		inst.ghost_profile = GhostEnemy.new(rarity)
	return inst


static func available_types() -> Array[String]:
	var out: Array[String] = []
	for k in ARCHETYPES.keys():
		out.append(str(k))
	out.sort()
	return out


func take_damage(amount: float) -> void:
	if not is_alive:
		return
	var dmg := maxf(0.0, amount)
	health -= dmg
	if health <= 0.0:
		health = 0.0
		is_alive = false
		ai_state = AIState.DEAD
	elif dmg >= max_health * 0.25:
		stagger_timer = 0.25
		ai_state = AIState.STAGGER


func attack() -> float:
	if not is_alive:
		return 0.0
	return damage


func step_ai(distance_to_player: float, delta: float) -> String:
	if not is_alive:
		ai_state = AIState.DEAD
		return "dead"
	var dt := maxf(0.0, delta)
	if attack_timer > 0.0:
		attack_timer = maxf(0.0, attack_timer - dt)
	if stagger_timer > 0.0:
		stagger_timer = maxf(0.0, stagger_timer - dt)
		ai_state = AIState.STAGGER
		return "stagger"
	var dist := maxf(0.0, distance_to_player)
	if dist <= attack_range:
		ai_state = AIState.ATTACK
		if attack_timer <= 0.0:
			attack_timer = attack_cooldown
			return "attack"
		return "chase"
	if dist <= sight_range:
		ai_state = AIState.CHASE
		return "chase"
	ai_state = AIState.PATROL
	return "patrol"


func coin_drop_value(rng: RandomNumberGenerator = null) -> int:
	if ghost_profile != null:
		return ghost_profile.on_defeat()
	if enemy_type == EnemyType.ARCH_FIEND or enemy_type == EnemyType.OBSIDIAN_GOLEM:
		return 25
	if rng != null:
		var r := GhostEnemy.roll_rarity(rng)
		var g := GhostEnemy.new(r)
		return g.on_defeat()
	return 5

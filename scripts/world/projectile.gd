extends Area3D

## 3D projectile used by Rocket Launcher (splash), Plasma Rifle, Magic Spear
## (piercing), and ranged demon / boss fireball attacks.

const HellMaterials := preload("res://scripts/world/hell_materials.gd")

signal impacted(hit_position: Vector3, hit_targets: Array)

var direction: Vector3 = Vector3.FORWARD
var speed: float = 22.0
var damage: float = 25.0
var splash_radius: float = 0.0
var is_player_owned: bool = true
var piercing: bool = false
var lifetime: float = 3.5
var age: float = 0.0
var expired: bool = false


func configure(
	dir: Vector3,
	spd: float,
	dmg: float,
	splash: float = 0.0,
	player_owned: bool = true,
	tint: Color = Color(1.0, 0.45, 0.1),
	is_piercing: bool = false
) -> void:
	direction = dir.normalized() if dir.length_squared() > 0.0001 else Vector3.FORWARD
	speed = maxf(1.0, spd)
	damage = maxf(0.0, dmg)
	splash_radius = maxf(0.0, splash)
	is_player_owned = player_owned
	piercing = is_piercing
	age = 0.0
	expired = false

	if get_node_or_null("Visual") == null:
		var visual := MeshInstance3D.new()
		visual.name = "Visual"
		var sphere := SphereMesh.new()
		sphere.radius = 0.18 if not is_piercing else 0.24
		sphere.height = sphere.radius * 2.0
		sphere.material = HellMaterials.create_emissive_material(tint, tint, 3.0)
		visual.mesh = sphere
		add_child(visual)

		var col := CollisionShape3D.new()
		col.name = "Shape"
		var shape := SphereShape3D.new()
		shape.radius = 0.25
		col.shape = shape
		add_child(col)


func step_flight(delta: float) -> bool:
	if expired:
		return false
	var dt := maxf(0.0, delta)
	age += dt
	global_position += direction * speed * dt
	if age >= lifetime:
		expired = true
		return false
	return true


## Evaluates direct and splash impact against candidate target nodes.
func resolve_impact(hit_pos: Vector3, candidates: Array, gm: Object = null) -> Array:
	var affected: Array = []
	var hit_radius := maxf(1.0, splash_radius)
	for candidate in candidates:
		if candidate == null or not is_instance_valid(candidate):
			continue
		if not (candidate is Node3D):
			continue
		var dist: float = (candidate as Node3D).global_position.distance_to(hit_pos)
		if dist > hit_radius:
			continue
		var falloff := 1.0
		if splash_radius > 0.0:
			falloff = clampf(1.0 - (dist / splash_radius) * 0.6, 0.35, 1.0)
		var dealt := damage * falloff
		if is_player_owned and candidate.has_method("receive_damage"):
			candidate.receive_damage(dealt, gm)
			affected.append(candidate)
		elif not is_player_owned and candidate.has_method("apply_incoming_damage"):
			candidate.apply_incoming_damage(dealt)
			affected.append(candidate)
	impacted.emit(hit_pos, affected)
	if not piercing:
		expired = true
	return affected


func _physics_process(delta: float) -> void:
	if not step_flight(delta):
		queue_free()

extends Area3D

## 3D projectile used by Rocket Launcher (splash), Plasma Rifle, Magic Spear
## (piercing), and ranged demon / boss fireball attacks. Supports pooling
## (deactivate/reuse with zero runtime allocations) and real wall/actor flight
## collision detection.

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
var pooled: bool = false
var _visual: MeshInstance3D = null


func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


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
	visible = true
	monitoring = true

	if _visual == null:
		_visual = get_node_or_null("Visual") as MeshInstance3D
	if _visual == null:
		_visual = MeshInstance3D.new()
		_visual.name = "Visual"
		add_child(_visual)

		var col := CollisionShape3D.new()
		col.name = "Shape"
		var shape := SphereShape3D.new()
		shape.radius = 0.25
		col.shape = shape
		add_child(col)

	var radius := 0.24 if is_piercing else 0.18
	_visual.mesh = HellMaterials.get_cached_sphere_mesh(radius)
	_visual.material_override = HellMaterials.create_emissive_material(tint, tint, 3.0)


func deactivate() -> void:
	expired = true
	visible = false
	monitoring = false


func step_flight(delta: float) -> bool:
	if expired:
		return false
	var dt := maxf(0.0, delta)
	age += dt
	global_position += direction * speed * dt
	if age >= lifetime:
		deactivate()
		return false
	return true


## Advances projectile flight and tests both wall occlusion (optional callable
## returning true if a world point is inside a wall) and candidate actor hits.
func step_with_collision(
	delta: float,
	candidates: Array,
	gm: Object = null,
	is_wall_fn: Callable = Callable()
) -> Array:
	if expired:
		return []
	var prev_pos := global_position
	if not step_flight(delta):
		return []
	if is_wall_fn.is_valid() and bool(is_wall_fn.call(global_position)):
		var splash_hits := resolve_impact(prev_pos, candidates, gm) if splash_radius > 0.0 else []
		deactivate()
		return splash_hits
	var hit_dist_sq := 1.0
	for candidate in candidates:
		if candidate == null or not is_instance_valid(candidate) or not (candidate is Node3D):
			continue
		if candidate.has_method("is_alive") and not candidate.is_alive():
			continue
		var cpos := (candidate as Node3D).global_position + Vector3(0.0, 1.0, 0.0)
		if global_position.distance_squared_to(cpos) <= hit_dist_sq:
			return resolve_impact(global_position, candidates, gm)
	return []


## Evaluates direct and splash impact against candidate target nodes using
## squared distances to avoid unnecessary square roots.
func resolve_impact(hit_pos: Vector3, candidates: Array, gm: Object = null) -> Array:
	var affected: Array = []
	var hit_radius := maxf(1.0, splash_radius)
	var hit_radius_sq := hit_radius * hit_radius
	for candidate in candidates:
		if candidate == null or not is_instance_valid(candidate):
			continue
		if not (candidate is Node3D):
			continue
		var cpos: Vector3 = (candidate as Node3D).global_position
		var dist_sq := cpos.distance_squared_to(hit_pos)
		if dist_sq > hit_radius_sq:
			continue
		var falloff := 1.0
		if splash_radius > 0.0:
			falloff = clampf(1.0 - (sqrt(dist_sq) / splash_radius) * 0.6, 0.35, 1.0)
		var dealt := damage * falloff
		if is_player_owned and candidate.has_method("receive_damage"):
			candidate.receive_damage(dealt, gm)
			affected.append(candidate)
		elif not is_player_owned and candidate.has_method("apply_incoming_damage"):
			candidate.apply_incoming_damage(dealt)
			affected.append(candidate)
	impacted.emit(hit_pos, affected)
	if not piercing:
		deactivate()
	return affected


func _on_body_entered(body: Node) -> void:
	if expired or body == null:
		return
	if body is StaticBody3D:
		deactivate()


func _physics_process(delta: float) -> void:
	if pooled:
		return
	if not step_flight(delta):
		queue_free()

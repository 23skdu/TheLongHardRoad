extends RefCounted

## Fixed-size reusable pool of 3D Projectile Area3D instances to eliminate
## per-shot Node instantiation and queue_free() GC churn during rapid fire.

const Projectile := preload("res://scripts/world/projectile.gd")

const DEFAULT_POOL_SIZE: int = 24

var _pool: Array = []
var _cursor: int = 0


func initialize(parent: Node, pool_size: int = DEFAULT_POOL_SIZE) -> void:
	clear()
	if parent == null:
		return
	var count := clampi(pool_size, 1, 64)
	for i in range(count):
		var proj := Projectile.new()
		proj.name = "PooledProjectile_%d" % i
		proj.pooled = true
		proj.deactivate()
		parent.add_child(proj)
		_pool.append(proj)


func acquire(
	origin: Vector3,
	dir: Vector3,
	spd: float,
	dmg: float,
	splash: float = 0.0,
	player_owned: bool = true,
	tint: Color = Color(1.0, 0.45, 0.1),
	is_piercing: bool = false
) -> Area3D:
	if _pool.is_empty():
		return null
	var chosen: Area3D = null
	for i in range(_pool.size()):
		var idx := (_cursor + i) % _pool.size()
		var candidate = _pool[idx]
		if is_instance_valid(candidate) and candidate.expired:
			_cursor = (idx + 1) % _pool.size()
			chosen = candidate
			break
	if chosen == null:
		chosen = _pool[_cursor % _pool.size()]
		_cursor = (_cursor + 1) % _pool.size()
	if not is_instance_valid(chosen):
		return null
	chosen.position = origin
	chosen.configure(dir, spd, dmg, splash, player_owned, tint, is_piercing)
	return chosen


func step_all(
	delta: float,
	candidates: Array,
	gm: Object = null,
	is_wall_fn: Callable = Callable()
) -> int:
	var total_hits := 0
	for p in _pool:
		if is_instance_valid(p) and not p.expired:
			var hits: Array = p.step_with_collision(delta, candidates, gm, is_wall_fn)
			total_hits += hits.size()
	return total_hits


func active_count() -> int:
	var n := 0
	for p in _pool:
		if is_instance_valid(p) and not p.expired:
			n += 1
	return n


func release_all() -> void:
	for p in _pool:
		if is_instance_valid(p):
			p.deactivate()


func clear() -> void:
	for p in _pool:
		if is_instance_valid(p):
			var par: Node = p.get_parent()
			if par != null:
				par.remove_child(p)
			p.free()
	_pool.clear()
	_cursor = 0

extends Area2D
## 直接查询当前物理步的刀锋位置，首帧即可命中，不等下一帧的进入信号。

const Attack = preload("res://data/attack.gd")
const Hurtbox = preload("res://combat/hurtbox.gd")

signal swung(heavy: bool)
signal hit(at: Vector2, direction: int, damage: int)

var _touched: Dictionary[int, bool] = {}
var _query := PhysicsShapeQueryParameters2D.new()
var _blade := RectangleShape2D.new()
var _move: Attack
var _direction := 1


func _ready() -> void:
	var collider := CollisionShape2D.new()
	collider.shape = _blade
	add_child(collider)
	_query.shape = _blade
	_query.collision_mask = collision_mask
	_query.collide_with_bodies = false
	_query.collide_with_areas = true


func begin(move: Attack, direction: int) -> void:
	_move = move
	_direction = direction
	_touched.clear()
	_blade.size = Vector2(move.reach, 40)
	position = Vector2(direction * move.reach * 0.5, -24)
	swung.emit(move.heavy)


func scan(source: Hurtbox, reach := -1.0) -> int:
	if reach == 0.0:
		return 0
	if reach > 0.0:
		_blade.size.x = reach
		position.x = _direction * reach * 0.5
	_query.transform = global_transform
	var dealt := 0
	var space := get_world_2d().direct_space_state
	for contact in space.intersect_shape(_query):
		var target := contact.collider as Hurtbox
		if not target or target.side == source.side or target.hp == 0:
			continue
		var id := target.get_instance_id()
		if _touched.has(id):
			continue
		# 石阶挡刀，木台可穿过。闪避过的刀在同一次挥击内不会重新命中。
		var line := PhysicsRayQueryParameters2D.create(source.global_position, target.global_position, 1)
		if not space.intersect_ray(line).is_empty():
			continue
		_touched[id] = true
		var loss := target.receive(_move.damage, _direction, _move.heavy)
		if loss > 0:
			# 受击区的原点已在胸腹。取靠近刀锋的一侧，别再减半个身高。
			var gap := absf(target.global_position.x - source.global_position.x)
			var inset := clampf(gap - 30.0, 1.0, 8.0)
			hit.emit(target.global_position - Vector2(_direction * inset, 0), _direction, loss)
			dealt += loss
			source.stop_frames = maxi(source.stop_frames, target.stop_frames)
	return dealt


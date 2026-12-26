extends Camera2D
## A horizontal room keeps its horizon fixed, even when the player drops a level.

const LEAD := 52.0
const CENTER := 320.0
var _lead := LEAD
var _left := 0.0
var _strength := 1.0
var _kick := Vector2.ZERO
var _tick := 0
const PULSE := [1.0, 0.62, -0.62, -0.40, 0.32, 0.23, -0.20, -0.09, 0.0]
const FORCE := [Vector2(3, 2), Vector2(2, 0.5), Vector2(1, 2.5), Vector2(4, -3), Vector2(0.78, 0)]


func set_strength(value: float) -> void:
	_strength = clampf(value, 0.0, 1.0)
	if _strength == 0:
		_kick = Vector2.ZERO
		offset = Vector2.ZERO


func kick(direction: int, strike: int) -> void:
	# 镜头沿出刀方向冲一下，再衰减回中。HUD 在独立画布，跟随目标不变。
	var push: Vector2 = FORCE[strike] * Vector2(direction, 1)
	if push.length_squared() >= _kick.length_squared() * absf(PULSE[_tick]):
		_kick = push
		_tick = 0


func follow(subject_x: float, facing: int, room_width: float, delta: float) -> void:
	_lead = lerpf(_lead, facing * LEAD, 1.0 - exp(-5.0 * delta))
	var goal := clampf(subject_x + _lead - CENTER, 0.0, room_width - CENTER * 2.0)
	_left = lerpf(_left, goal, 1.0 - exp(-11.0 * delta))
	position.x = roundf(_left)
	offset = (_kick * PULSE[_tick] * _strength).round()
	_tick = mini(_tick + 1, PULSE.size() - 1)

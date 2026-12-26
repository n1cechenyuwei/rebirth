extends Node2D
## 高台哨兵。虚线跟踪，实线锁定，开火时只沿预告方向结算一次。
const Hurtbox = preload("res://combat/hurtbox.gd")
const Ballistics = preload("res://combat/ballistics.gd")
const Visual = preload("res://actors/enemies/sentry_visual.gd")
const SIGHT := 276.0
const TRACK := 31
const WINDUP := 51
const RECOVER := 72
const STUN := 18
const FADE := 32

signal fired(shot: Ballistics.Shot)

@onready var health: Hurtbox = $Hurtbox
@onready var _visual: Visual = $Visual

var target: Hurtbox
var state := &"idle"
var frame := 0
var axis := Vector2.LEFT
var _hurt := 0.0


func _ready() -> void:
	process_physics_priority = 2
	health.damaged.connect(_on_damaged)


func set_reduced_fx(enabled: bool) -> void:
	_visual.set_reduced_fx(enabled)


func _change(next: StringName) -> void:
	state = next
	frame = 0


func _physics_process(delta: float) -> void:
	if not target or target.hp == 0 or health.stopped():
		return
	frame += 1
	_hurt = maxf(0.0, _hurt - delta * 9.0)
	var origin := global_position + Ballistics.SHOULDER
	var space := get_world_2d().direct_space_state
	match state:
		&"idle":
			var gap := target.global_position - origin
			if gap.length() < SIGHT and absf(gap.y) < absf(gap.x) * 0.8 \
					and Ballistics.terrain_end(space, origin, target.global_position).is_equal_approx(target.global_position):
				axis = gap.normalized()
				_change(&"windup")
		&"windup":
			var gap := target.global_position - origin
			if frame < TRACK:
				# 走出视野、绕到身后或躲到石阶后，哨兵不会瞬间掉头瞄准。
				if gap.x * axis.x <= 0.0 or gap.length() > Ballistics.RANGE \
						or absf(gap.y) > absf(gap.x) * 0.9 \
						or not Ballistics.terrain_end(space, origin, target.global_position).is_equal_approx(target.global_position):
					_change(&"idle")
				else:
					axis = gap.normalized()
			elif frame >= WINDUP:
				_change(&"recover")
				fired.emit(Ballistics.fire(health, origin, axis, 16))
		&"recover":
			if frame >= RECOVER:
				_change(&"idle")
		&"stunned":
			if frame >= STUN:
				_change(&"idle")
		&"dead":
			if frame >= FADE:
				set_physics_process(false)
	_present(delta)


func _on_damaged(_amount: int, direction: int, heavy: bool, bullet: bool) -> void:
	_hurt = 1.0
	_visual.react(direction, heavy)
	if health.hp <= 0:
		_change(&"dead")
	elif not bullet:
		_change(&"stunned")
	_present(0.0)


func _present(delta: float) -> void:
	var duration := WINDUP
	var reach := Ballistics.RANGE
	match state:
		&"windup":
			var origin := global_position + Ballistics.SHOULDER
			var edge := Ballistics.terrain_end(get_world_2d().direct_space_state, origin, origin + axis * reach)
			reach = origin.distance_to(edge)
		&"recover": duration = RECOVER
		&"stunned": duration = STUN
		&"dead": duration = FADE
	_visual.locked = frame >= TRACK
	_visual.aim = atan2(axis.y, absf(axis.x))
	_visual.present(1 if axis.x > 0 else -1, state, float(frame) / duration, delta,
			float(health.hp) / health.maximum, reach, _hurt)

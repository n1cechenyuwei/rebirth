extends Node2D
## 锈甲卫只沿出生石台移动。预警开始就锁定方向，直到收刀才重新观察目标。
const Player = preload("res://actors/player/player.gd")
const Hurtbox = preload("res://combat/hurtbox.gd")
const Melee = preload("res://combat/melee.gd")
const GuardVisual = preload("res://actors/enemies/guard_visual.gd")
const Attack = preload("res://data/attack.gd")
const STUN_FRAMES := 14
const FADE_FRAMES := 32

signal raised_weapon

@export var cleave: Attack
@export var speed := 48.0
@export var sight := 180.0
@onready var health: Hurtbox = $Hurtbox
@onready var blade: Melee = $Melee
@onready var _visual: GuardVisual = $Visual

var state: StringName = &"idle"
var facing := -1
var frame := 0
var _target: Player
var _left: float
var _right: float
var _recoil := 0.0
var _hurt := 0.0


func _ready() -> void:
	process_physics_priority = 2
	health.damaged.connect(_on_damaged)


func set_reduced_fx(enabled: bool) -> void:
	_visual.set_reduced_fx(enabled)


func watch(player: Player, platform: Rect2i) -> void:
	_target = player
	_left = platform.position.x + 14.0
	_right = platform.end.x - 14.0


func _physics_process(delta: float) -> void:
	if not _target or health.stopped() or _target.health.hp == 0:
		return
	frame += 1
	_hurt = maxf(0.0, _hurt - delta * 8.0)
	match state:
		&"idle", &"walk":
			_observe(delta)
		&"windup":
			if frame >= cleave.windup:
				_change(&"swing")
				blade.begin(cleave, facing)
		&"swing":
			if frame >= cleave.active:
				_change(&"recover")
		&"recover":
			if frame >= cleave.recovery:
				_change(&"idle")
		&"stunned":
			_shift(_recoil * delta)
			_recoil = move_toward(_recoil, 0, 900 * delta)
			if frame >= STUN_FRAMES:
				_change(&"idle")
		&"dead":
			# 致命一击仍把锈甲卫向后推，石台边沿照常挡住位移。
			_shift(_recoil * delta)
			_recoil = move_toward(_recoil, 0, 960 * delta)
			if frame >= FADE_FRAMES:
				set_physics_process(false)
	if state == &"swing":
		blade.scan(health)
	_present(delta)


func _observe(delta: float) -> void:
	var gap := _target.global_position - global_position
	if absf(gap.x) > sight or absf(gap.y) > 30 or not _target.is_on_floor():
		_change(&"idle")
		return
	facing = 1 if gap.x > 0 else -1
	if absf(gap.x) <= cleave.reach - 10.0:
		_change(&"windup")
		raised_weapon.emit()
		return
	_change(&"walk")
	_shift(facing * speed * delta)


func _shift(distance: float) -> void:
	position.x = clampf(position.x + distance, _left, _right)


func _change(next: StringName) -> void:
	if state != next:
		state = next
		frame = 0


func _on_damaged(_amount: int, direction: int, heavy: bool, bullet: bool) -> void:
	_hurt = 1.0
	_visual.react(direction, heavy)
	if health.hp <= 0:
		_change(&"dead")
		_recoil = direction * (235.0 if heavy else 126.0)
	elif bullet:
		# 肩甲受冲击并短暂停顿。连续射击不会让锈甲卫永远无法近身或举刀。
		_shift(direction * 1.0)
	elif heavy or state not in [&"windup", &"swing"]:
		# 举刀后能扛住轻刀，第三刀可打断。这段时间适合翻到身后。
		_change(&"stunned")
		frame = 0
		_recoil = direction * (175.0 if heavy else 88.0)
	_present(0.0)


func _present(delta: float) -> void:
	var duration := 1
	match state:
		&"windup": duration = cleave.windup
		&"swing": duration = cleave.active
		&"recover": duration = cleave.recovery
		&"stunned": duration = STUN_FRAMES
		&"dead": duration = FADE_FRAMES
	_visual.present(facing, state, float(frame) / duration, delta,
			float(health.hp) / health.maximum, cleave.reach, _hurt)

extends Area2D
## 受击区中心在躯干。生命和停顿只属于这个实例，格挡与硬直由角色决定。

signal damaged(amount: int, direction: int, heavy: bool, bullet: bool)
signal died

enum Side { HUNTER, GUARD }

@export var side: Side
@export_range(1, 1000) var maximum: int = 100
@onready var hp: int = maximum

var invulnerable := false
var stop_frames := 0
var _contact_tick := -1


func receive(damage: int, direction: int, heavy: bool, bullet := false) -> int:
	if invulnerable or hp <= 0 or damage <= 0:
		return 0
	var loss := mini(hp, damage)
	hp -= loss
	# 两方的物理处理顺序不同，命中当步不提前消耗防守方的一帧。
	_contact_tick = Engine.get_physics_frames()
	stop_frames = maxi(stop_frames, 1 if bullet else (6 if heavy else 3))
	damaged.emit(loss, direction, heavy, bullet)
	if hp == 0:
		died.emit()
	return loss


func stopped() -> bool:
	if stop_frames == 0:
		return false
	if Engine.get_physics_frames() != _contact_tick:
		stop_frames -= 1
	return true

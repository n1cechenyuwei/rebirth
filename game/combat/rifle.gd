extends RefCounted
## 每次重开创建一把新枪。切走只中断手上的动作，不赠送子弹或刷新射速。
const CAPACITY := 12
const INTERVAL := 9
const RELOAD := 54
const MAG_OUT_FRAME := 9
const MAG_IN_FRAME := 39
const DAMAGE := 14
const RECOIL_FRAMES := 6

signal magazine_out
signal magazine_in

var ammo := CAPACITY
var aim := 0.0
var _cooldown := 0
var _reload := -1
var _tap := 0
var _manual := false


func request_fire() -> void:
	_tap = INTERVAL + 1


func request_reload() -> void:
	if ammo < CAPACITY and _reload < 0:
		_manual = true


func interrupt() -> void:
	_reload = -1
	_manual = false
	_tap = 0


func reload_progress() -> float:
	return -1.0 if _reload < 0 else float(_reload) / RELOAD


func recoil() -> float:
	var age := INTERVAL - _cooldown
	return 1.0 - smoothstep(0.0, float(RECOIL_FRAMES), float(age))


# 返回 true 只代表本物理步确实消耗了一发，射线、音效和抛壳在同一时刻触发。
func advance(ready: bool, held: bool) -> bool:
	_cooldown = maxi(0, _cooldown - 1)
	_tap = maxi(0, _tap - 1)
	if not ready:
		return false
	if _reload >= 0:
		_reload += 1
		if _reload == MAG_OUT_FRAME:
			magazine_out.emit()
		elif _reload == MAG_IN_FRAME:
			magazine_in.emit()
		elif _reload == RELOAD:
			ammo = CAPACITY
			_reload = -1
		if _reload >= 0:
			return false
	if _manual or ammo == 0:
		if _cooldown <= INTERVAL - RECOIL_FRAMES:
			_manual = false
			_reload = 0
			_tap = 0
		return false
	if _cooldown > 0 or not (held or _tap > 0):
		return false
	_tap = 0
	ammo -= 1
	_cooldown = INTERVAL
	return true

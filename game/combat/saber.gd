extends RefCounted
## 光剑：连招只在刀锋进入判定段时记一段。取消前摇不消耗当前段数。
const Attack = preload("res://data/attack.gd")
const Forms = preload("res://actors/player/saber_forms.gd")
const CUTS: Array[Attack] = [
	preload("res://data/blade_1.tres"),
	preload("res://data/blade_2.tres"),
	preload("res://data/blade_3.tres"),
]
const LINK_FRAMES := 32
const BUFFER_FRAMES := 11

var combo := 0
var strike := 0
var frame := 0
var move: Attack
var _pending := 0
var _link := 0


func request() -> void:
	_pending = BUFFER_FRAMES


func advance() -> void:
	if move:
		frame += 1
		if frame == move.length():
			move = null
			strike = 0
	elif _link > 0:
		_link -= 1
		if _link == 0:
			combo = 0


func try_start(allowed: bool) -> void:
	if _pending == 0:
		return
	_pending -= 1
	if not allowed or move:
		return
	_pending = 0
	strike = 1 + combo % CUTS.size()
	move = CUTS[strike - 1]
	frame = 0


func commit() -> void:
	combo = strike
	_link = LINK_FRAMES


func cancel(keep_combo: bool) -> void:
	move = null
	strike = 0
	_pending = 0
	if not keep_combo:
		combo = 0
		_link = 0


func locked() -> bool:
	return move != null and move.is_active(frame)


func linking() -> bool:
	return _pending > 0 and move != null and strike < CUTS.size() and frame >= move.windup + move.active


func swept_reach() -> float:
	# 保留一物理步扫过的最远点。回剑已经绕到背后时，不再隔空命中新进入前方的敌人。
	var from := move.progress(maxi(move.windup, frame - 1)) * 3.0
	var to := move.progress(frame) * 3.0
	var x := maxf(Forms.tip_at(strike, from).x, Forms.tip_at(strike, to).x)
	return clampf(x, 0.0, move.reach)



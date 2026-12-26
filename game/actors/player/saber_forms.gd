extends RefCounted
## 光剑动画。0..1 引剑，1 是第一帧接触，1..2 贯穿，2..3 收势。
## 画面中的剑是立体挥剑的侧投影，近乎朝向镜头时能看见缩短的剑身。
## 每帧依次记录 髋/胸、后踝/前踝、持剑肘/握点、剑尖/肩部转位/巾尾高度、空手肘/拳。
## 出剑时剑尖和刃光共同采样弧线，其余时间跟随姿势关键帧。
const READY := [0.0, Vector4(0,-22, 1,-34), Vector4(-9,-3, 6,-3), Vector4(-5,-26, -6,-18),
		Vector4(16,-40, -4,7), Vector4(7,-26, 10,-19)]
const REST := [3.0, READY[1], READY[2], READY[3], READY[4], READY[5]]
const KEYS := [
	# 受击后仰
	[
		[0.0, Vector4(-4,-18, -12,-28), Vector4(-12,-3, 9,-3), Vector4(-19,-20, -14,-13), Vector4(6,-38, -4,8), Vector4(-1,-23, 6,-27)],
		[0.5, Vector4(-3,-16, -7,-28), Vector4(-12,-3, 9,-3), Vector4(-16,-23, -10,-16), Vector4(15,-36, -4,0), Vector4(2,-23, 8,-18)],
		[1.0, READY[1], READY[2], READY[3], READY[4], READY[5]],
	],
	# 横斩。远侧半圈掠过背后，蹬地转肩，近侧半圈从腰前收回。
	[
		READY,
		[0.25, Vector4(-3,-20, -4,-32), Vector4(-9,-3, 9,-6), Vector4(-15,-29, -11,-22), Vector4(-24,-40, -5,8), Vector4(8,-27, 13,-32)],
		[0.53, Vector4(-5,-17, -8,-29), Vector4(-9,-3, 14,-6), Vector4(-19,-29, -21,-22), Vector4(-53,-24, -4,10), Vector4(2,-24, 10,-29)],
		[0.75, Vector4(-2,-17, 1,-29), Vector4(-9,-3, 18,-4), Vector4(-9,-22, 0,-24), Vector4(0,-36, -3,4), Vector4(8,-21, 14,-26)],
		[0.92, Vector4(2,-17, 9,-27), Vector4(-11,-4, 18,-3), Vector4(10,-22, 18,-24), Vector4(47,-31, -4,-2), Vector4(8,-18, 1,-23)],
		[1.00, Vector4(4,-16, 13,-25), Vector4(-12,-4, 17,-3), Vector4(15,-23, 22,-22), Vector4(54,-24, -4,-5), Vector4(7,-19, -1,-22)],
		[1.25, Vector4(6,-15, 16,-22), Vector4(-15,-5, 15,-3), Vector4(22,-18, 19,-14), Vector4(42,-11, 2,-11), Vector4(5,-20, -4,-25)],
		[1.52, Vector4(6,-16, 13,-25), Vector4(-16,-6, 14,-3), Vector4(14,-16, 6,-17), Vector4(-5,-9, 4,-13), Vector4(0,-23, -7,-30)],
		[1.83, Vector4(4,-17, 7,-29), Vector4(-16,-6, 13,-3), Vector4(5,-21, -4,-20), Vector4(-35,-16, 4,-10), Vector4(-4,-24, -9,-30)],
		[2.12, Vector4(2,-18, 2,-30), Vector4(-13,-6, 13,-3), Vector4(-2,-23, -10,-23), Vector4(-42,-24, 2,-5), Vector4(-5,-22, 2,-18)],
		[2.48, Vector4(0,-20, 0,-32), Vector4(-8,-4, 10,-3), Vector4(-11,-28, -11,-24), Vector4(-37,-31, -2,2), Vector4(7,-23, 11,-17)],
		REST,
	],
	# 竖劈。举过后脑，两手合柄，前脚踩实，胸口越过前膝。
	[
		READY,
		[0.25, Vector4(-2,-21, -4,-33), Vector4(-9,-3, 9,-5), Vector4(-16,-33, -10,-38), Vector4(-41,-32, -5,5), Vector4(6,-35, 0,-38)],
		[0.55, Vector4(-4,-23, -9,-35), Vector4(-9,-3, 12,-7), Vector4(-17,-44, -9,-49), Vector4(-37,-65, -4,12), Vector4(-1,-42, -6,-47)],
		[0.77, Vector4(-1,-23, 0,-36), Vector4(-9,-3, 18,-4), Vector4(-2,-44, 7,-49), Vector4(15,-80, -4,10), Vector4(12,-40, 7,-45)],
		[0.90, Vector4(2,-20, 8,-31), Vector4(-11,-4, 18,-3), Vector4(11,-38, 18,-38), Vector4(46,-56, -4,2), Vector4(17,-32, 15,-36)],
		[1.00, Vector4(5,-16, 14,-25), Vector4(-12,-4, 17,-3), Vector4(16,-26, 24,-24), Vector4(56,-22, -4,-10), Vector4(20,-19, 20,-24)],
		[1.25, Vector4(6,-13, 17,-19), Vector4(-15,-5, 15,-3), Vector4(20,-13, 26,-9), Vector4(57,-1, -3,-19), Vector4(24,-12, 22,-10)],
		[1.57, Vector4(5,-12, 17,-16), Vector4(-16,-6, 14,-3), Vector4(18,-10, 25,-6), Vector4(56,-1, -3,-21), Vector4(24,-11, 21,-7)],
		[2.05, Vector4(4,-14, 15,-20), Vector4(-15,-5, 14,-3), Vector4(14,-13, 22,-8), Vector4(53,-3, -4,-12), Vector4(23,-14, 18,-9)],
		[2.48, Vector4(1,-18, 7,-29), Vector4(-11,-4, 10,-3), Vector4(3,-20, 8,-14), Vector4(39,-7, -4,1), Vector4(17,-23, 13,-17)],
		REST,
	],
	# 回旋暴击。低位蓄力，贴地抄起，重心连续上提，越过肩头甩到背后。
	[
		READY,
		[0.20, Vector4(-1,-18, 4,-29), Vector4(-10,-3, 10,-3), Vector4(-6,-22, 0,-15), Vector4(27,-8, -4,3), Vector4(13,-22, 16,-28)],
		[0.47, Vector4(-6,-14, -4,-26), Vector4(-12,-3, 12,-3), Vector4(-15,-22, -19,-15), Vector4(-49,-6, -6,0), Vector4(7,-22, 13,-28)],
		[0.68, Vector4(-7,-12, -9,-24), Vector4(-12,-3, 15,-4), Vector4(-21,-22, -25,-15), Vector4(-56,-10, -5,6), Vector4(3,-21, 10,-27)],
		[0.84, Vector4(-2,-12, 6,-22), Vector4(-12,-4, 21,-4), Vector4(-5,-16, 0,-10), Vector4(-7,-2, -4,4), Vector4(15,-15, 21,-20)],
		[0.93, Vector4(2,-13, 13,-20), Vector4(-14,-4, 21,-3), Vector4(13,-12, 21,-12), Vector4(47,-5, -4,1), Vector4(7,-14, 1,-17)],
		[1.00, Vector4(6,-16, 16,-24), Vector4(-16,-5, 18,-3), Vector4(23,-20, 32,-19), Vector4(64,-24, -1,-3), Vector4(5,-20, -3,-24)],
		[1.20, Vector4(8,-19, 15,-30), Vector4(-16,-7, 14,-3), Vector4(24,-32, 31,-39), Vector4(57,-58, 2,4), Vector4(4,-25, -5,-27)],
		[1.42, Vector4(7,-22, 6,-35), Vector4(-11,-8, 11,-3), Vector4(16,-41, 15,-49), Vector4(20,-81, 4,12), Vector4(-4,-30, -10,-25)],
		[1.65, Vector4(4,-23, -2,-34), Vector4(-5,-9, 9,-3), Vector4(0,-43, -9,-44), Vector4(-36,-61, 4,19), Vector4(-7,-26, -1,-21)],
		[1.94, Vector4(1,-19, -3,-31), Vector4(-8,-6, 10,-3), Vector4(-5,-36, -14,-32), Vector4(-45,-35, 3,18), Vector4(4,-23, 12,-27)],
		[2.20, Vector4(-1,-16, 3,-28), Vector4(-12,-3, 12,-3), Vector4(-5,-27, -13,-22), Vector4(-44,-16, -1,9), Vector4(14,-24, 18,-31)],
		[2.59, Vector4(-1,-19, 3,-31), Vector4(-10,-3, 10,-3), Vector4(-10,-27, -11,-20), Vector4(-23,-19, -4,0), Vector4(11,-24, 15,-20)],
		REST,
	],
]

# 每段由起止关键帧、两枚贝塞尔控制点与速率偏置定义。接头两侧的控制柄共线，
# 握剑手可随身体迅速换向，剑尖过弯仍然圆顺。接触点直接取第 1 个判定帧的位置。
const SWEEPS := [
	[],
	[
		[2, 5, Vector2(-53,-45), Vector2(54,-45), 0.0],
		[5, 9, Vector2(54,-4), Vector2(-42,-4), 0.40],
	],
	[
		[2, 3, Vector2(-23,-78), Vector2(-3,-84), 0.0],
		[3, 5, Vector2(42,-74), Vector2(50,-49), 0.0],
		[5, 6, Vector2(58,-13), Vector2(58,-5), 0.0],
	],
	[
		[3, 4, Vector2(-42,-6), Vector2(-24,-2), 0.0],
		[4, 6, Vector2(37,-2), Vector2(58,-5), 0.0],
		[6, 8, Vector2(73,-52.5), Vector2(56,-76), 0.0],
		[8, 10, Vector2(-16,-86), Vector2(-45,-65), 0.62],
		[10, 11, Vector2(-45,-29), Vector2(-45,-22), 0.0],
	],
]

var spine: Vector4
var boots: Vector4
var arm: Vector4
var edge: Vector4
var free_arm: Vector4


static func _segment(keys: Array, t: float) -> int:
	var i := 1
	while i < keys.size() - 1 and t > keys[i][0]:
		i += 1
	return i


static func _column(keys: Array, i: int, column: int, t: float) -> Vector4:
	var a: Vector4 = keys[i - 1][column]
	var b: Vector4 = keys[i][column]
	var u := clampf(inverse_lerp(keys[i - 1][0], keys[i][0], t), 0.0, 1.0)
	return a.cubic_interpolate(b, keys[maxi(0, i - 2)][column],
			keys[mini(keys.size() - 1, i + 1)][column], u)


static func tip_at(form: int, time: float) -> Vector2:
	var keys: Array = KEYS[form]
	for span: Array in SWEEPS[form]:
		var a: Array = keys[span[0]]
		var b: Array = keys[span[1]]
		if time < a[0] or time > b[0]:
			continue
		var u := inverse_lerp(a[0], b[0], time)
		# 横斩在接触后才加速带回，保留首个跟进帧的伸展幅度。
		var bias := float(span[4])
		if form == 1:
			bias *= smoothstep(0.22, 0.45, u)
		u += bias * u * (1.0 - u)
		var start := Vector2(a[4].x, a[4].y)
		var end := Vector2(b[4].x, b[4].y)
		return start.bezier_interpolate(span[2], span[3], end, u)
	var point := _column(keys, _segment(keys, time), 4, time)
	return Vector2(point.x, minf(point.y, -1.0))


func sample(form: int, time: float) -> void:
	var keys: Array = KEYS[form]
	var i := _segment(keys, time)
	spine = _column(keys, i, 1, time).round()
	boots = _column(keys, i, 2, time).round()
	arm = _column(keys, i, 3, time).round()
	edge = _column(keys, i, 4, time).round()
	var tip := tip_at(form, time).round()
	edge.x = tip.x
	edge.y = tip.y
	free_arm = _column(keys, i, 5, time).round()

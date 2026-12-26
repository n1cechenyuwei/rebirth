extends Node2D
## 锈甲卫以脚底为原点。攻击进度和刀锋覆盖长度均由控制器提供。

const Art = preload("res://actors/enemies/guard_art.gd")
const FX = preload("res://combat/slash_fx.gd")
const INK := Art.INK
const FLAME := Art.FLAME
const GILT := Art.GILT
const HOT := Art.HOT

var _art := Art.new()
var _state: StringName = &"idle"
var _t := 0.0
var _time := 0.0
var _step := 0.0
var _health := 1.0
var _reach := 62.0
var _hurt := 0.0
var _hit_direction := 1
var _heavy := false
var _reduced_fx := false
var _body := Node2D.new()
var _flash := ShaderMaterial.new()
var _flash_tween: Tween


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# 只有甲胄和武器参与闪白、压缩和腾空，阴影、血条与地面预警留在原位。
	_flash.shader = preload("res://actors/enemies/guard_flash.gdshader")
	_body.material = _flash
	_body.draw.connect(_draw_body)
	add_child(_body)


func set_reduced_fx(enabled: bool) -> void:
	_reduced_fx = enabled
	if enabled:
		_clear_flash()


func _clear_flash() -> void:
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash.set_shader_parameter(&"flash", 0.0)


func react(direction: int, heavy: bool) -> void:
	_hit_direction = direction
	_heavy = heavy
	_clear_flash()
	if _reduced_fx:
		return
	# 顿帧中仍淡出，暂停时跟随场景一起冻结。
	_flash.set_shader_parameter(&"flash", 1.0 if heavy else 0.9)
	_flash_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_flash_tween.tween_interval(1.0 / 60.0)
	_flash_tween.tween_property(_flash, "shader_parameter/flash", 0.0, 0.08 if heavy else 0.05)


func present(facing: int, state: StringName, progress: float, delta: float,
		health_ratio: float, reach: float, hurt: float) -> void:
	scale.x = float(facing)
	_state = state
	_t = clampf(progress, 0.0, 1.0)
	_health = clampf(health_ratio, 0.0, 1.0)
	_reach = reach
	_hurt = hurt
	_time += delta
	if state == &"walk":
		_step = fmod(_step + delta * TAU, TAU)
	else:
		_step = 0.0
	var fade := smoothstep(0.52, 1.0, _t) if state == &"dead" else 0.0
	modulate.a = 1.0 - fade
	var squash := hurt * cos((1.0 - hurt) * 5.0) * (0.17 if _heavy else 0.12)
	if state in [&"windup", &"swing"]:
		squash *= 0.4
	var air := clampf(_t / 0.5, 0.0, 1.0) if state == &"dead" else 0.0
	_body.position.y = -roundf(4.0 * air * (1.0 - air) * (11.0 if _heavy else 5.0))
	_body.scale = Vector2(1.0 + squash * 0.6, 1.0 - squash)
	queue_redraw()
	_body.queue_redraw()


func _draw() -> void:
	if _state == &"dead" and _t >= 1.0:
		return
	draw_rect(Rect2(-18, -1, 38, 2), Color("17132796"))
	if _state != &"dead":
		_health_bar()
	if _state == &"windup":
		_draw_warning()


func _draw_body() -> void:
	if _state == &"dead" and _t >= 1.0:
		return
	var push := _hit_direction * scale.x
	var walking := _state == &"walk"
	var bob := -absf(sin(_step)) * 2.0 if walking else sin(_time * 2.6)
	var hip := Vector2(0, -21 + roundf(bob * 0.6))
	var shoulder := hip + Vector2(3 if walking else 2, -14)
	var grip := shoulder + Vector2(15, 12 + bob)
	var angle := -17.0 + bob * 2
	var elbow := shoulder + Vector2(-5, 11)
	var lunge := 0.0
	var charge := 0.0
	var collapse := 0.0
	var swing := lerpf(0.78, 1.0, smoothstep(0.0, 0.75, _t)) if _state == &"swing" else 1.0
	match _state:
		&"windup":
			# 先提刃过面，短暂停在头顶，最后两三帧压低肩膀出刀。
			charge = smoothstep(0.0, 0.85, _t)
			var lift := smoothstep(0.0, 0.62, _t)
			var drop := smoothstep(0.88, 1.0, _t)
			hip = hip.lerp(Vector2(-3, -20), lift)
			shoulder = shoulder.lerp(Vector2(-2, -35), lift) + Vector2(6, 2) * drop
			grip = grip.lerp(Vector2(-2, -55), lift)
			grip += Vector2(15 * sin(lift * PI) + 10 * drop, 2 * drop)
			elbow = elbow.lerp(Vector2(-12, -46), lift) + Vector2(14, -2) * drop
			angle = lerpf(angle, -179, lift) + 88 * drop
		&"swing", &"recover":
			# 判定首帧已斩到胸口。顿帧留住接触姿势，随后刀尖继续压低。
			lunge = 1.0 if _state == &"swing" else 1.0 - smoothstep(0.16, 0.97, _t)
			hip = hip.lerp(Vector2(4, -18), lunge)
			shoulder = shoulder.lerp(Vector2(12, -30 + swing * 3), lunge)
			elbow = elbow.lerp(Vector2(9, -23 + swing * 5), lunge)
			grip = grip.lerp(Vector2(18, -40).lerp(Vector2(24, -22), swing), lunge)
			angle = lerpf(lerpf(-91.0, 25.0, swing), angle, 1.0 - lunge)
			charge = lunge
		&"stunned":
			var flinch := (1.0 - smoothstep(0.17, 1.0, _t)) * (1.22 if _heavy else 1.0)
			hip += Vector2(2 * push, 3) * flinch
			shoulder += Vector2(10 * push, 4) * flinch
			grip += Vector2(7 * push, 5) * flinch
			elbow += Vector2(9 * push, 5) * flinch
			angle += 32 * flinch
		&"dead":
			collapse = smoothstep(0.19, 0.57, _t)
			hip = Vector2(2 * push, -19).lerp(Vector2(0, -8), collapse)
			shoulder = Vector2(2 + 11 * push, -30).lerp(Vector2(13 * push, -10), collapse)
			grip = Vector2(16 + 6 * push, -20).lerp(Vector2(14 + 8 * push, -6), collapse)
			elbow = Vector2(-4 + 8 * push, -21).lerp(Vector2(6 * push, -7), collapse)
			angle = lerpf(16, 2, collapse)

	if _state in [&"windup", &"swing"]:
		# 轻击只撼动肩甲，预警位置与刀锋继续由原本的挥砍进度驱动。
		shoulder += Vector2(4 * push, 2) * _hurt
		elbow.x += 3 * push * _hurt

	hip = hip.round()
	shoulder = shoulder.round()
	grip = grip.round()
	var tilt := Vector2.UP.angle_to(shoulder - hip)
	var head := (shoulder + Vector2(3 + 4 * lunge, -9).rotated(tilt)).round()
	var arm := shoulder + Vector2(6, 0)
	var joint := arm.lerp(grip, 0.5).round() + Vector2(6, 4)
	_limb(arm, joint, grip, true)
	_leg(hip, _step, true, walking, lunge, collapse)
	_leg(hip, _step + PI, false, walking, lunge, collapse)
	_body.draw_set_transform(shoulder, tilt)
	_body.draw_texture(_art.chest, Vector2(-10, -2))
	_body.draw_set_transform(Vector2.ZERO)
	_body.draw_texture(_art.skirt, hip + Vector2(-10, -3))
	_body.draw_texture(_art.helm, head - Vector2(10, 8))
	if charge > 0.0:
		var eye := head + Vector2(5, 1)
		_body.draw_rect(Rect2(eye - Vector2(4, 2), Vector2(10, 5)), Color(FLAME, 0.42 * charge))
		_body.draw_rect(Rect2(eye - Vector2(2, 0), Vector2(4 + 8 * charge, 1)), Color(HOT, charge))

	var axis := Vector2.RIGHT.rotated(deg_to_rad(angle))
	var rear_hand := (grip - axis * 8).round()
	_limb(shoulder + Vector2(-6, 0), elbow.round(), rear_hand, false)
	_body.draw_texture(_art.shoulder, shoulder + Vector2(-14, -5))
	if _state == &"swing":
		_draw_wake(swing)
	_weapon(grip, axis, charge)
	_body.draw_texture(_art.fist, grip - Vector2(4, 3))
	_body.draw_texture(_art.fist, rear_hand - Vector2(4, 3))
	if _state == &"dead":
		_embers()


func _leg(hip: Vector2, phase: float, far: bool, walking: bool, lunge: float, fall: float) -> void:
	var side := 1 if far else -1
	var toe := Vector2(side * (10 + lunge * 4 + fall * 3), -4)
	if walking:
		toe = Vector2(12 * cos(phase), -4 - maxf(0.0, -sin(phase)) * 6).round()
	elif _state == &"dead":
		var lift := -_body.position.y
		toe += Vector2(-0.55 * _hit_direction * scale.x, -0.5 if far else -0.1) * lift
		toe = toe.round()
	var knee := hip.lerp(toe, 0.5) + Vector2(5, -1)
	knee.y += fall * 4
	knee = knee.round()
	_body.draw_line(hip, knee, INK, 12)
	_body.draw_line(knee, toe, INK, 9)
	_body.draw_line(hip, knee, Art.MID if far else Art.IRON, 9)
	_body.draw_line(knee, toe, Art.MID, 7)
	_body.draw_line(knee - Vector2(1, 0), toe - Vector2(1, 0), Art.IRON, 2)
	_body.draw_rect(Rect2(knee - Vector2(4, 3), Vector2(9, 6)), INK)
	_body.draw_rect(Rect2(knee - Vector2(3, 2), Vector2(7, 4)), Art.COPPER)
	_body.draw_rect(Rect2(knee - Vector2(1, 2), Vector2(4, 1)), GILT)
	_body.draw_texture(_art.boot, toe - Vector2(4, 3))


func _limb(start: Vector2, joint: Vector2, hand: Vector2, far: bool) -> void:
	_body.draw_line(start, joint, INK, 10)
	_body.draw_line(joint, hand, INK, 9)
	_body.draw_line(start, joint, Art.MID, 7)
	_body.draw_line(joint, hand, Art.IRON if not far else Art.MID, 6)
	var cuff := joint.lerp(hand, 0.3).round()
	_body.draw_line(cuff, hand, Art.COPPER, 6)
	_body.draw_line(cuff - Vector2(0, 1), hand - Vector2(0, 1), GILT, 1)


func _weapon(grip: Vector2, axis: Vector2, heat: float) -> void:
	var length := _reach - 28.0
	_body.draw_set_transform(grip, axis.angle())
	_body.draw_rect(Rect2(-16, -2, 22, 4), INK)
	_body.draw_rect(Rect2(-16, -1, 22, 2), Art.COPPER)
	_body.draw_rect(Rect2(-16, -2, 3, 4), GILT)
	_body.draw_texture_rect(_art.blade, Rect2(5, -5, length, 10), false)
	_body.draw_rect(Rect2(2, -7, 4, 14), INK)
	_body.draw_rect(Rect2(3, -6, 2, 12), GILT)
	if heat > 0.0:
		var edge := PackedVector2Array([
			Vector2(6, 4), Vector2(5 + length * 0.4, 3),
			Vector2(5 + length * 0.8, 1), Vector2(5 + length, -4)
		])
		_body.draw_polyline(edge, Color(FLAME, heat * 0.7), 5)
		_body.draw_polyline(edge, Color(HOT, heat), 1)
		if _state == &"windup" and _t > 0.55:
			# 刃口在落刀前闪出一个十字亮点。
			var flash := sin(PI * (_t - 0.55) / 0.45)
			var core := Vector2(5 + length * (_t - 0.05), 1)
			_body.draw_rect(Rect2(core - Vector2(4, 3), Vector2(8, 6)), Color(FLAME, flash * 0.47))
			_body.draw_line(core - Vector2(0, 7) * flash, core + Vector2(0, 7) * flash, HOT, 1)
			_body.draw_line(core - Vector2(10, 0) * flash, core + Vector2(10, 0) * flash, HOT, 1)
	_body.draw_set_transform(Vector2.ZERO)


func _draw_warning() -> void:
	# 边界从蓄力开始就可见，亮线到达端点即出刀。
	draw_rect(Rect2(0, -8, _reach, 10), Color(FLAME, 0.14 + 0.45 * _t))
	draw_rect(Rect2(0, -5, _reach, 6), Color("671c28"))
	draw_rect(Rect2(0, -4, _reach, 3), Color("f7431e"))
	draw_rect(Rect2(0, -4, roundf(_reach * _t), 2), GILT.lerp(HOT, _t))
	draw_colored_polygon(PackedVector2Array([
		Vector2(_reach - 7, 0), Vector2(_reach, -13), Vector2(_reach, 0)
	]), Color("bc2918"))
	draw_rect(Rect2(_reach - 2, -11, 2, 11), FLAME)
	draw_rect(Rect2(_reach - 1, -10, 1, 8), HOT)
	for i in 5:
		var u := fposmod(_t * 1.6 + i * 0.37, 1.0)
		var p := Vector2(_reach * (0.25 + 0.16 * i), -6 - u * 11).round()
		draw_rect(Rect2(p, Vector2(2, 3)), Color(HOT, (1.0 - u) * _t))


func _draw_wake(swing: float) -> void:
	# 硬边斩击取自刀尖自上而下的真实轨迹，外缘与 62 像素命中距离一致。
	var length := _reach - 23.0
	var points := PackedVector2Array()
	for i in 11:
		var u := lerpf(maxf(0.0, _t - 0.1), swing, float(i) / 10.0)
		var grip := Vector2(18, -40).lerp(Vector2(24, -22), u)
		var axis := Vector2.RIGHT.rotated(deg_to_rad(lerpf(-91.0, 25.0, u)))
		points.append(grip + axis * length)
	FX.ribbon(_body, points, 5.0, Color("f45522"), Color("ffe6a8"), INK)
	FX.speed_lines(_body, points, Color("ffe6a8"), 0.65)
	var past := swing - 0.22
	if past >= _t:
		var g := Vector2(18, -40).lerp(Vector2(24, -22), past)
		var tip := g + Vector2.RIGHT.rotated(deg_to_rad(lerpf(-91.0, 25.0, past))) * length
		_body.draw_line(g.round(), tip.round(), Color(INK.r, INK.g, INK.b, 0.3), 4.0)
		_body.draw_line(g.round(), tip.round(), Color(1.0, 0.55, 0.25, 0.3), 2.0)


func _health_bar() -> void:
	# 面向左侧时连同人物翻转，血量始终从屏幕右侧扣除。
	draw_set_transform(Vector2(0, -67), 0.0, Vector2(scale.x, 1))
	draw_rect(Rect2(-18, -3, 36, 6), INK)
	draw_rect(Rect2(-16, -2, 32, 4), Color("4a2432"))
	var length := ceili(_health * 32)
	draw_rect(Rect2(-16, -2, length, 3), Color("df4332"))
	draw_rect(Rect2(-16, -2, length, 1), Color("ff9760"))
	for side in [-1, 1]:
		draw_rect(Rect2(side * 18 - 2, -2, 4, 4), INK)
		draw_rect(Rect2(side * 18 - 1, -1, 2, 2), GILT)
	draw_set_transform(Vector2.ZERO)


func _embers() -> void:
	for i in 18:
		var u := clampf(_t * 1.65 - i * 0.045, 0.0, 1.0)
		var x := sin(i * 2.4) * (8.0 + 21.0 * u)
		var y := -10.0 - (i % 5) * 5.0 - u * 22.0
		_body.draw_rect(Rect2(roundf(x), roundf(y), 2, 3), Color(GILT if i % 2 else FLAME, sin(PI * u)))



extends "res://actors/enemies/guard_visual.gd"
## 与锈甲卫共用甲片、腿部和受击材质。哨兵通过长枪、单目镜和后掠的红缨辨认。

var aim := 0.0
var locked := false


func _draw_warning() -> void:
	if _reach < 36.0:
		return
	draw_set_transform(Vector2(0, -31), aim)
	var color := Color("ff4d44") if locked else Color("ff9c6a")
	if locked:
		draw_line(Vector2(36, 0), Vector2(_reach, 0), Color("661f28", 0.8), 3)
		draw_line(Vector2(36, 0), Vector2(_reach, 0), color, 1)
		draw_line(Vector2(36, 0), Vector2(36 + (_reach - 36) * _t, 0), Color(HOT, 0.7), 1)
	else:
		for i in range(36, floori(_reach), 10):
			draw_line(Vector2(i, 0), Vector2(minf(i + 6, _reach), 0), color, 1)
	draw_set_transform(Vector2.ZERO)


func _draw_body() -> void:
	if _state == &"dead" and _t >= 1.0:
		return
	var collapsed := smoothstep(0.0, 0.65, _t) if _state == &"dead" else 0.0
	var recoil := 1.0 - smoothstep(0.0, 0.15, _t) if _state == &"recover" else 0.0
	var pose := 1.0 if _state == &"windup" else recoil
	var push := _hit_direction * scale.x * _hurt
	var hip := Vector2(-1, -21 + collapsed * 13.0 + _hurt * 2.0)
	var chest := Vector2(2 + 5 * push - 4 * recoil, -34 + sin(_time * 2.6) + _hurt * 3.0)
	chest = chest.lerp(Vector2(12, -9), collapsed).round()
	var head := chest + Vector2(3, -9 + pose * 2)
	var pivot := Vector2(-1 - 4 * recoil + push * 4.0, -31).lerp(Vector2(6, -6), collapsed)
	var angle := lerpf(0.36, aim, pose) - 0.12 * recoil
	var hand := pivot + Vector2(18, 3).rotated(angle)
	var grip := pivot + Vector2(7, 5).rotated(angle)
	_limb(chest + Vector2(4, 0), chest + Vector2(12, 12), hand, true)
	_leg(hip, 0.0, true, false, 0.17, collapsed)
	_leg(hip, PI, false, false, 0.17, collapsed)
	_body.draw_set_transform(chest, Vector2.UP.angle_to(chest - hip))
	_body.draw_texture(_art.chest, Vector2(-10, -2))
	_body.draw_set_transform(Vector2.ZERO)
	_body.draw_texture(_art.skirt, hip + Vector2(-10, -3))
	var tail := head + Vector2(-26, -6 + 2 * sin(_time * 3))
	_body.draw_line(head - Vector2(1, 5), tail, Color("791e35"), 5)
	_body.draw_line(head - Vector2(1, 6), tail, Color("f14438"), 2)
	_body.draw_texture(_art.helm, head - Vector2(10, 8))
	_body.draw_rect(Rect2(head + Vector2(4, -2), Vector2(7, 6)), INK)
	_body.draw_rect(Rect2(head + Vector2(5, -1), Vector2(5, 4)), Color("d92c30"))
	_body.draw_rect(Rect2(head + Vector2(7, -1), Vector2(2, 3)), HOT)
	_body.draw_set_transform(pivot, angle)
	_body.draw_rect(Rect2(-4, -4, 28, 8), INK)
	_body.draw_rect(Rect2(-3, -3, 26, 4), Art.COPPER)
	_body.draw_rect(Rect2(3, -3, 17, 1), GILT)
	_body.draw_rect(Rect2(8, -8, 11, 5), INK)
	_body.draw_rect(Rect2(9, -7, 8, 2), Art.IRON)
	_body.draw_rect(Rect2(17, -7, 2, 3), FLAME)
	_body.draw_rect(Rect2(21, -2, 17, 4), INK)
	_body.draw_rect(Rect2(22, -1, 15, 1), Color("e08256"))
	_body.draw_rect(Rect2(33, -3, 5, 6), INK)
	_body.draw_rect(Rect2(34, -2, 3, 4), FLAME if locked and pose > 0 else Art.COPPER)
	_body.draw_rect(Rect2(11, 1, 5, 8), INK)
	if _state == &"windup":
		var size := (3.0 + 5.0 * _t) * (0.5 if _reduced_fx else 1.0)
		_body.draw_line(Vector2(36, -size), Vector2(36, size), HOT, 1)
		_body.draw_line(Vector2(36 - size, 0), Vector2(36 + size, 0), HOT, 1)
	_body.draw_set_transform(Vector2.ZERO)
	_limb(chest - Vector2(5, 1), chest + Vector2(-5, 11), grip, false)
	_body.draw_texture(_art.shoulder, chest - Vector2(14, 4))
	_body.draw_texture(_art.fist, grip - Vector2(4, 3))
	_body.draw_texture(_art.fist, hand - Vector2(4, 3))
	if _state == &"dead":
		_embers()

extends Node2D
## Goal and flame share a single anchor on the landing surface.

var _time := 0.0
var _lit := false


func reached(feet: Vector2) -> bool:
	return absf(feet.x - position.x) < 33.0 and absf(feet.y - position.y) < 3.0


func ignite() -> void:
	_lit = true
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var dark := Color("201f2b")
	for i in 4:
		var radius := 31 - i * 6
		draw_circle(Vector2(0, -52), radius, Color(1.0, 0.53, 0.18, 0.06))
	for side in [-1, 1]:
		draw_line(Vector2(10 * side, -34), Vector2(5 * side, -12), dark, 4)
		draw_line(Vector2(13 * side, -37), Vector2(10 * side, -31), dark, 3)
	draw_rect(Rect2(-6, -32, 12, 32), dark)
	draw_rect(Rect2(-3, -26, 4, 20), Color("784337"))
	for y in [-34, -29, -7, -3]:
		var w := 13 if y < -30 or y > -6 else 9
		draw_rect(Rect2(-w, y, w * 2, 4), dark)
		draw_rect(Rect2(-w, y, w * 2, 1), Color("e4a35a"))
	for i in range(-9, 10, 2):
		var h := 16 - absi(i) + int(sin(_time * 9 + i * 0.7) * 4) + (10 if _lit else 0)
		draw_rect(Rect2(i, -34 - h, 2, h), Color("f86a2a"))
		draw_rect(Rect2(i, -34 - h * 0.6, 2, h * 0.6), Color("ffdb71"))
	var tip := -67 + int(sin(_time * 3.0) * 3.0)
	for i in range(-6, 7):
		var w := 6 - absi(i)
		draw_rect(Rect2(-w, tip + i, 2 * w + 1, 1), dark)
		if w >= 2:
			draw_rect(Rect2(2 - w, tip + i, 2 * w - 3, 1), Color("ffedaa"))

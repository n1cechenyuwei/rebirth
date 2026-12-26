extends Node2D
## 弹痕、枪焰和抛壳都留在开枪时的世界坐标。转身和切枪不会把它们带走。
const Ballistics = preload("res://combat/ballistics.gd")
const BRASS := Color("ffbf4a")
const WHITE := Color("fffbd2")
const RED := Color("ff473d")
const INK := Color("291a2b")

class Trail:
	var shot: Ballistics.Shot
	var age := 0
	var spin := 0.0

var reduced := false
var _trails: Array[Trail] = []


func _ready() -> void:
	process_physics_priority = -1
	set_physics_process(false)


func fire(shot: Ballistics.Shot) -> void:
	var trail := Trail.new()
	trail.shot = shot
	trail.spin = sin(float(Engine.get_physics_frames()) * 1.31)
	_trails.append(trail)
	set_physics_process(true)
	queue_redraw()


func _physics_process(_delta: float) -> void:
	for i in range(_trails.size() - 1, -1, -1):
		_trails[i].age += 1
		if _trails[i].age >= 25:
			_trails.remove_at(i)
	set_physics_process(not _trails.is_empty())
	queue_redraw()


func _draw() -> void:
	for trail in _trails:
		var shot := trail.shot
		var distance := shot.origin.distance_to(shot.end)
		var muzzle := shot.origin + shot.axis * minf(distance, 36.0)
		var t := float(trail.age)
		var light := RED if shot.enemy else BRASS
		if trail.age < 5 and distance > 36.0:
			var start := muzzle.lerp(shot.end, pow(t / 5.0, 1.65))
			var brightness := (1.0 - t / 5.0) * (0.50 if reduced else 1.0)
			draw_line(start, shot.end, Color(light, brightness * 0.32), 3)
			draw_line(start, shot.end, Color(WHITE if t < 1 and not shot.enemy else light, brightness), 1)
		if trail.age < 3 and distance > 33.0:
			draw_set_transform(muzzle.round(), shot.axis.angle())
			var power := (1.0 - t / 3.0) * (0.46 if reduced else 1.0)
			var extent := minf(26.0 + trail.spin * 5.0, distance - 34.0)
			var tip := Vector2(maxf(2.0, extent * power), 0)
			var up := Vector2(6.0, -8.0) * power
			var down := Vector2(4.0, 7.0) * power
			draw_colored_polygon(PackedVector2Array([Vector2(-2, 0), up, tip, down]), Color(light, 0.8))
			draw_colored_polygon(PackedVector2Array([Vector2(-2, 0), up * 0.5, tip * 0.8, down * 0.5]), WHITE)
			draw_set_transform(Vector2.ZERO)
		if shot.stone and trail.age < 9:
			for i in (2 if reduced else 5):
				var speed := Vector2(-signf(shot.axis.x) * (i % 3 + 0.56), -2.6 + i * 1.0)
				var edge := (shot.end + speed * t + Vector2(0, 0.12 * t * t)).round()
				draw_line(edge, edge - speed, Color(light if i % 2 else WHITE, 1.0 - t / 9.0), 1)
		if not shot.enemy and t < 24:
			var arc := Vector2(-signf(shot.axis.x) * t * (1.25 + 0.4 * trail.spin),
					-(3.4 + trail.spin * 0.6) * t + 0.20 * t * t)
			var center := (shot.origin + shot.axis * 10.0 + arc).round()
			var half := Vector2.from_angle(0.61 * t + trail.spin) * 1.7
			var fade := 1.0 - smoothstep(18.0, 24.0, t)
			draw_line(center - half, center + half, Color(INK, fade), 3)
			draw_line(center - half, center + half, Color(BRASS, fade), 1)

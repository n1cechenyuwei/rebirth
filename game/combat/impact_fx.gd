extends Node2D
## 接触点留在世界中。角色顿帧时碎甲仍在飞，暂停时和场景一起停下。

const INK := Color("181328")
const AMBER := Color("ff8426")
const GOLD := Color("ffcf52")
const HOT := Color("fff9d6")
# 锈甲卫、横斩、竖劈、斜上回旋、枪弹。只在绘制时镜像，不翻转数字。
const AXES := [0.73, -0.15, 1.24, -0.69, 0.0]
const GLYPHS := {
	"0": [14, 17, 17, 17, 17, 17, 14], "1": [4, 12, 4, 4, 4, 4, 14],
	"2": [14, 17, 1, 2, 4, 8, 31], "3": [30, 1, 1, 14, 1, 1, 30],
	"4": [2, 6, 10, 18, 31, 2, 2], "5": [31, 16, 16, 30, 1, 1, 30],
	"6": [14, 16, 16, 30, 17, 17, 14], "7": [31, 1, 2, 4, 8, 8, 8],
	"8": [14, 17, 17, 14, 17, 17, 14], "9": [14, 17, 17, 15, 1, 1, 14],
	"!": [24, 24, 24, 24, 16, 0, 24],
}

class Impact:
	var at: Vector2
	var facing: int
	var strike: int
	var age := 0
	var sparks := PackedVector3Array() # 初速 x/y、寿命（物理帧）
	var label: Texture2D
	var lane: float

var reduced := false:
	set(value):
		reduced = value
		queue_redraw()
var _hits: Array[Impact] = []
var _labels: Dictionary[Vector2i, Texture2D] = {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	# 先推进旧特效，再让角色本帧的新命中从第 0 帧开始。
	process_physics_priority = -1
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_physics_process(false)


func spawn(at: Vector2, direction: int, damage: int, strike: int) -> void:
	if damage <= 0:
		return
	var hit := Impact.new()
	hit.at = to_local(at).round()
	hit.facing = direction
	hit.strike = strike
	hit.label = _number(damage, strike)
	# 两刀离得很近时才往外错一列。翻滚绕背后数字随出手方向换边。
	hit.lane = 16.0
	for previous in _hits:
		if previous.age < 13 and absf(previous.at.y - hit.at.y) < 24.0:
			var other_x := previous.at.x + previous.facing * (previous.lane + previous.age * 0.48)
			if absf(other_x - hit.at.x - direction * hit.lane) < 36.0:
				hit.lane = (other_x - hit.at.x) * direction + 38.0
	var heavy := strike == 3
	for i in (21 if heavy else (7 if strike == 4 else 12)):
		var angle: float = AXES[strike] + _rng.randf_range(-0.88, 0.88)
		if i % 4 == 1:
			angle += PI
		elif i % 4 == 2:
			angle -= PI * 0.5
		var v := Vector2.from_angle(angle) * _rng.randf_range(3.5, 8.5 if heavy else 7.5)
		var life := _rng.randi_range(9, 17) if heavy else _rng.randi_range(6, 13)
		hit.sparks.append(Vector3(v.x, v.y, life))
	_hits.append(hit)
	set_physics_process(true)
	queue_redraw()


func _physics_process(_delta: float) -> void:
	for i in range(_hits.size() - 1, -1, -1):
		var hit := _hits[i]
		hit.age += 1
		if hit.age >= (35 if hit.strike == 3 else (20 if hit.strike == 4 else 29)):
			_hits.remove_at(i)
	set_physics_process(not _hits.is_empty())
	queue_redraw()


func _draw() -> void:
	for hit in _hits:
		if hit.age < 17:
			draw_set_transform(hit.at, 0.0, Vector2(hit.facing, 1))
			_debris(hit)
			if not reduced:
				_flash(hit)
	draw_set_transform(Vector2.ZERO)
	for hit in _hits:
		_popup(hit)


func _flash(hit: Impact) -> void:
	var heavy := hit.strike == 3
	if heavy and hit.age < 9:
		var t := float(hit.age) / 9.0
		var radius := 10.0 + 29.0 * (1.0 - (1.0 - t) * (1.0 - t))
		for i in 5:
			var start := 1.26 * i - 0.5 + t * 0.3
			var end := start + (0.95 - 0.12 * (i % 3)) * (1.0 - t * 0.8)
			draw_arc(Vector2.ZERO, radius, start, end, 9, Color(GOLD, 0.82 * (1.0 - t)), 1.0)
	var power := 1.0 - float(hit.age) / (5.0 if heavy else 3.0)
	if power <= 0.0:
		return
	var axis := Vector2.from_angle(AXES[hit.strike])
	var size := (29.0 if heavy else (11.0 if hit.strike == 4 else 18.0)) * power
	var rim := Color("ff482f") if hit.strike == 0 else AMBER
	for arm in [axis, axis.orthogonal() * 0.62]:
		var tip: Vector2 = arm * size
		var side: Vector2 = arm.orthogonal() * (3.0 if heavy else 2.0) * power
		draw_colored_polygon(PackedVector2Array([tip, side * 2, -tip * 0.72, -side * 2]), rim)
		draw_colored_polygon(PackedVector2Array([tip, side, -tip * 0.72, -side]), HOT)


func _debris(hit: Impact) -> void:
	var t := float(hit.age + 1)
	var travel := t / (1.0 + 0.065 * t)
	for i in hit.sparks.size():
		var spark := hit.sparks[i]
		if hit.age >= spark.z or (reduced and i % 2):
			continue
		var v := Vector2(spark.x, spark.y)
		var point := (v * travel + Vector2(0, 0.11 * t * t)).round()
		if point.y > 23.0:
			continue
		var fade := 1.0 - smoothstep(spark.z * 0.3, spark.z, float(hit.age))
		var tint := AMBER if i % 3 else GOLD
		if i % 5 == 0 and hit.strike != 0:
			var chip := Vector2.from_angle(i + t * 0.62) * 2.0
			draw_line(point - chip, point + chip, Color(INK, fade), 3)
			draw_line(point - chip, point + chip, Color(tint, fade), 1)
		else:
			var tail := point - (v * fade * minf(1.65, travel)).round()
			draw_line(tail, point, Color(tint, fade), 1)
			draw_rect(Rect2(point, Vector2(2, 2)), Color(tint if reduced else HOT, fade))


func _popup(hit: Impact) -> void:
	var t := float(hit.age)
	var heavy := hit.strike == 3
	var fade := smoothstep(25.0, 35.0, t) if heavy else smoothstep(19.0, 29.0, t)
	var pop := smoothstep(0.0, 3.0, t) - smoothstep(3.0, 8.0, t)
	var scale_factor := (1.28 if heavy else 0.88) + (0.0 if reduced else 0.22 * pop)
	if hit.strike == 4:
		scale_factor *= 0.75
		fade = smoothstep(13.0, 20.0, t)
	var size := (hit.label.get_size() * scale_factor).round()
	var center := hit.at + Vector2(hit.facing * (hit.lane + t * 0.48),
			-62.0 - t * 1.96 + t * t * 0.016)
	draw_texture_rect(hit.label, Rect2((center - size * 0.5).round(), size),
			false, Color(Color.WHITE, 1.0 - fade))


## 5×7 斜体像素字。统一描边与下阴影，不依赖系统字体或每帧重排。
func _number(damage: int, strike: int) -> Texture2D:
	var kind := 1 if strike == 2 else strike
	var key := Vector2i(kind, damage)
	if _labels.has(key):
		return _labels[key]
	var caption := str(damage) + ("!" if kind == 3 else "")
	var top := Color("ffb29c") if kind == 0 else Color.WHITE
	var bottom := Color("ff3843") if kind == 0 else Color("92eaff")
	if kind == 4:
		bottom = Color("ffc071")
	if kind == 3:
		top = Color("fffbc4")
		bottom = Color("ff9c18")
	var width := caption.length() * 14 + 2 - (6 if kind == 3 else 0)
	var image := Image.create_empty(width, 18, false, Image.FORMAT_RGBA8)
	for outline in [true, false]:
		for digit in caption.length():
			var rows: Array = GLYPHS[caption[digit]]
			for y in 7:
				var color := top.lerp(bottom, float(y) / 6.0)
				for x in 5:
					if rows[y] & (16 >> x):
						var p := Vector2i(digit * 14 + x * 2 + 1 + ((6 - y) >> 1), y * 2 + 1)
						if outline:
							image.fill_rect(Rect2i(p - Vector2i.ONE, Vector2i(5, 6)), INK)
						else:
							image.fill_rect(Rect2i(p, Vector2i(3, 3)), color)
	_labels[key] = ImageTexture.create_from_image(image)
	return _labels[key]

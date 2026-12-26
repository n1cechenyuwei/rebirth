extends RefCounted
## 冷青刃光与金色回旋。以剑尖扫过的弧长调整光带宽度，前后两层共用同一截面。
const INK := Color("121222")
const Forms = preload("res://actors/player/saber_forms.gd")

# 起弧、止弧、开始收尾、消失。末两项只控制余光，不改出招时序。
const SPAN := [
	Vector4.ZERO, Vector4(0.53, 2.12, 1.34, 2.06),
	Vector4(0.55, 1.25, 1.12, 1.83), Vector4(0.68, 2.20, 1.51, 2.14),
]
const PIVOT := [Vector2.ZERO, Vector2(3,-24), Vector2(0,-22), Vector2(9,-36)]
const WIDTH := [Vector2.ZERO, Vector2(0.17,0.42), Vector2(0.19,0.19), Vector2(0.23,0.27)]
const STEPS := 100
# 从外缘淡光经白热刃线到内侧散开的颜色。每个截面共享顶点，避免逐段描边留下接缝。
const OFFSETS := [-0.38, -0.10, 0.0, 0.22, 0.38, 0.71, 0.92, 1.32]
const ICE := ["60cdff00", "6be9ff77", "ffffff", "fbffff", "abfaff", "35eaff", "149deeaa", "247ae000"]
const FIRE := ["ff910000", "ffc75377", "ffffff", "fffce5", "fff2a2", "ffbc34", "ff740eaa", "ff450000"]
static var _indices := PackedInt32Array()
static var _paths: Dictionary[int, PackedVector3Array] = {}


static func _path(form: int, span: Vector4) -> PackedVector3Array:
	if _paths.has(form):
		return _paths[form]
	# xy 为剑尖坐标，z 为累计弧长。只预计算一次，不按挥刀速度拉伸亮芯。
	var path := PackedVector3Array()
	var last := Forms.tip_at(form, span.x)
	var distance := 0.0
	for i in roundi((span.y - span.x) * STEPS) + 1:
		var p := Forms.tip_at(form, span.x + float(i) / STEPS)
		distance += p.distance_to(last)
		path.append(Vector3(p.x, p.y, distance))
		last = p
	_paths[form] = path
	return path


static func _point(path: PackedVector3Array, index: float) -> Vector3:
	var i := clampi(floori(index), 0, path.size() - 2)
	return path[i].lerp(path[i + 1], clampf(index - i, 0.0, 1.0))


# 所有弧带拓扑一致。只在遇到更长的弧时扩展索引表，不在每帧逐个分配三角形。
static func _strip_indices(rows: int) -> PackedInt32Array:
	var columns := OFFSETS.size()
	var per_row := 6 * (columns - 1)
	for i in range(1 + floori(float(_indices.size()) / per_row), rows + 1):
		for j in range(1, columns):
			var k := i * columns + j
			_indices.append_array(PackedInt32Array([k - columns - 1, k - columns, k, k - columns - 1, k, k - 1]))
	return _indices.slice(0, rows * per_row)


static func sweep(canvas: Node2D, form: int, phase: float, front: bool, reduced: bool) -> void:
	var span: Vector4 = SPAN[form]
	if form == 0 or phase <= span.x or phase >= span.w:
		return
	var tail := lerpf(span.x, span.y, smoothstep(span.z, span.w + 0.32, phase))
	var head := minf(phase, span.y)
	var split := 1.0 if form != 2 else span.x
	var a := maxf(tail, split) if front else tail
	var b := head if front else minf(split, head)
	if b - a < 0.002:
		return
	var path := _path(form, span)
	var start := _point(path, (tail - span.x) * STEPS).z
	var end := _point(path, (head - span.x) * STEPS).z
	if end - start < 0.6:
		return
	var alpha := smoothstep(span.x, span.x + 0.17, phase) * (1.0 - smoothstep(span.w - 0.46, span.w, phase))
	# 刚起手和收势时，短弧也随长度变细，避免冒出厚重的光点。
	var width: Vector2 = WIDTH[form] * smoothstep(0.0, 55.0, end - start)
	var palette := PackedColorArray()
	for hex: String in (FIRE if form == 3 else ICE):
		var color := Color(hex)
		color.a *= alpha * (0.62 if reduced else 1.0)
		palette.append(color)
	var rows := maxi(2, ceili((b - a) * STEPS))
	var columns := OFFSETS.size()
	var vertices := PackedVector2Array()
	var colors := PackedColorArray()
	vertices.resize((rows + 1) * columns)
	colors.resize((rows + 1) * columns)
	for i in rows + 1:
		var t := lerpf(a, b, float(i) / rows)
		var sample := _point(path, (t - span.x) * STEPS)
		var p := Vector2(sample.x, sample.y)
		var u := clampf(inverse_lerp(start, end, sample.z), 0.0, 1.0)
		var taper := pow(maxf(0.0, sin(PI * u)), 0.72) * lerpf(0.65, 1.25, u)
		var band: Vector2 = (PIVOT[form] - p) * width * taper
		for j in columns:
			vertices[i * columns + j] = p + band * OFFSETS[j]
			colors[i * columns + j] = palette[j]
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), _strip_indices(rows), vertices, colors)


## 沿刀尖轨迹画由尾向尖端渐粗的硬边斩击（敌人招式复用）。
static func ribbon(canvas: Node2D, points: PackedVector2Array, max_width: float,
		body: Color, edge: Color, ink: Color = INK, tail_fade: float = 0.0,
		alpha: float = 1.0) -> void:
	var count := points.size()
	if count < 2 or alpha <= 0.01:
		return
	for i in count - 1:
		var u := float(i) / float(count - 1)
		var a := points[i].round()
		var b := points[i + 1].round()
		var dir := b - a
		if dir.length_squared() < 0.01:
			continue
		var width := max_width * pow(u, 0.7) * (1.0 - 0.28 * pow(u, 6.0))
		if tail_fade > 0.0:
			width *= lerpf(1.0 - tail_fade, 1.0, u)
		if width < 0.7:
			continue
		canvas.draw_line(a, b, Color(ink.r, ink.g, ink.b, ink.a * alpha), width + 2.0)
		canvas.draw_line(a, b, Color(body.r, body.g, body.b, body.a * alpha), width)
		if i >= count / 2:
			canvas.draw_line(a, b, Color(edge.r, edge.g, edge.b, edge.a * alpha), maxf(1.0, width * 0.3))


## 刀锋外侧的两道短促速度线。
static func speed_lines(canvas: Node2D, points: PackedVector2Array, color: Color, alpha: float) -> void:
	var count := points.size()
	if count < 4 or alpha <= 0.01:
		return
	for offset in [-1.0, 1.0]:
		var side := float(offset)
		var from := maxi(1, count - 5)
		var to := count - 2
		var a := points[from]
		var b := points[to]
		var dir := (b - a).normalized()
		var perp := Vector2(-dir.y, dir.x)
		var shift := perp * (6.0 * side)
		canvas.draw_line((a + shift).round(), (b + shift * 0.4).round(),
				Color(color.r, color.g, color.b, alpha), 1.0)

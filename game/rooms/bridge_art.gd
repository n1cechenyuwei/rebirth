extends Node2D
## Static foreground for the practice map. Surface edges always match the colliders.

const INK := Color("181a25")
const WOOD := Color("492f2d")
const RUST := Color("99533a")
const LIGHT := Color("ffc47a")
const BRICKS := [Color("31303a"), Color("383842"), Color("423a40"), Color("30303a"), Color("272b36")]
var _stone: Array[Rect2i]
var _wood: Array[Rect2i]
var _rng := RandomNumberGenerator.new()


func build(stone: Array[Rect2i], wood: Array[Rect2i]) -> void:
	_stone = stone
	_wood = wood
	queue_redraw()


func _draw() -> void:
	_rng.seed = 572
	_wires(Vector2(24, 31), Vector2(581, 96))
	_wires(Vector2(581, 96), Vector2(1148, 53))
	_wires(Vector2(1148, 53), Vector2(1550, 76))
	_gate()
	_post(581, 96, 280)
	_post(1148, 53, 224)
	for x in [314, 901, 1320]:
		_flag(x, 224)
	for rect in _wood:
		_platform(rect)
	for rect in _stone:
		_masonry(rect)
	for point in [Vector2i(12, 280), Vector2i(253, 224), Vector2i(627, 280),
			Vector2i(858, 224), Vector2i(1109, 280), Vector2i(1522, 168)]:
		_grass(point.x, point.y)


func _box(x: int, y: int, w: int, h: int, tone: Color) -> void:
	draw_rect(Rect2(x, y, w, h), tone)


func _masonry(r: Rect2i) -> void:
	var l := r.position.x
	var y := r.position.y
	var w := r.size.x
	_box(l, y, w, r.size.y, INK)
	for row in range(y + 12, 360, 12):
		var x := l
		while x < r.end.x:
			var width := mini(_rng.randi_range(16, 33), r.end.x - x)
			var brick: Color = BRICKS[_rng.randi_range(0, BRICKS.size() - 1)]
			if width > 2:
				_box(x, row, width - 1, 11, brick)
				_box(x, row, width - 1, 1, brick.lightened(0.08))
				_box(x + 1, row + 2, width / 2, 2, brick.darkened(0.07))
				_box(x, row + 9, width - 1, 2, brick.darkened(0.17))
			x += width
	if w > 115:
		_arch(l + w / 2, y + 71, mini(48, w / 2 - 12))
	# High contrast wet lip, capstones, seams and broken reflections.
	_box(l, y, w, 10, Color("695151"))
	_box(l, y, w, 2, LIGHT)
	_box(l, y + 4, w, 2, Color("967168"))
	_box(l, y + 10, w, 5, Color("101321"))
	for i in range(w / 2):
		var x := _rng.randi_range(l, r.end.x - 6)
		var dy := _rng.randi_range(0, 9)
		var shade := Color("e38751") if dy < 4 else Color("423846")
		_box(x, y + dy, _rng.randi_range(2, 7), 1, shade)
	for x in range(l + 9, r.end.x - 2, 28):
		_box(x, y, 1, 10, INK)
		_box(x + 1, y + 1, 1, 6, Color("dd9466"))
	for x in [l, r.end.x - 6]:
		_box(x, y + 11, 6, 48, INK)
		_box(x + 1, y + 11, 2, 43, Color("604344"))
		_box(x, y + 15, 5, 1, RUST)
	for i in 12:
		_box(l, y + 14 + i * 10, w, 10, Color(0.04, 0.06, 0.10, minf(0.82, i * 0.1)))


func _arch(x: int, y: int, radius: int) -> void:
	for dx in range(-radius, radius + 1):
		var at := y - roundi(sqrt(radius * radius - dx * dx))
		_box(x + dx, at, 1, maxi(1, 360 - at), INK)
		_box(x + dx, at, 1, 8, Color("282531"))
	for i in range(19):
		var angle := PI * i / 18
		var point := Vector2(-cos(angle), -sin(angle))
		draw_line(Vector2(x, y) + point * radius, Vector2(x, y) + point * (radius + 7), INK, 2)


func _platform(r: Rect2i) -> void:
	var y := r.position.y
	var x := r.position.x
	for side in [0, 1]:
		var pole := x + 12 if side == 0 else r.end.x - 15
		var end := pole + (23 if side == 0 else -23)
		_box(pole, y, 5, 112, Color("39323a"))
		_box(pole, y, 2, 112, Color("73514b"))
		draw_line(Vector2(pole + 2, y + 34), Vector2(end, y + 5), WOOD, 5)
		for dy in [11, 14, 33, 37, 61]:
			_box(pole - 1, y + dy, 7, 2, Color("a87350"))
	_box(x, y, r.size.x, 10, INK)
	_box(x, y + 1, r.size.x, 6, RUST)
	_box(x, y, r.size.x, 2, Color("ffcd82"))
	for px in range(x + 2, r.end.x - 7, 11):
		_box(px, y + 4, 7, 2, WOOD)
		_box(px + 7, y, 1, 8, INK)
		_box(px + 2, y + 3, 1, 1, LIGHT)
	for edge in [x, r.end.x - 7]:
		_box(edge, y - 1, 7, 11, WOOD)
		for dx in [1, 3, 5]:
			_box(edge + dx, y, 1, 9, LIGHT)


func _post(x: int, y: int, base: int) -> void:
	_box(x - 4, y - 16, 7, base - y + 16, Color("282732"))
	_box(x - 3, y - 13, 1, base - y + 13, Color("905747"))
	for dy in [0, 14]:
		_box(x - 23, y + dy, 48, 4, INK)
		for dx in [-19, -10, 12, 20]:
			_box(x + dx, y + dy - 5, 3, 5, Color("47414a"))
	_box(x - 8, y + 24, 15, 21, Color("393340"))
	_box(x - 7, y + 25, 12, 14, Color("725251"))
	for i in 4:
		_box(x - 5, y + 27 + i * 3, 7, 1, INK)
	_lantern(x + 18, y + 30)


func _wires(a: Vector2, b: Vector2) -> void:
	for sag in [27, 38]:
		var previous := a
		for i in range(1, 57):
			var t := i / 56.0
			var p := a.lerp(b, t) + Vector2(0, roundf(4 * sag * t * (1.0 - t)))
			draw_line(previous, p, Color("2a2531"), 1)
			if i % 16 == 3:
				_box(int(p.x), int(p.y) - 1, 3, 4, Color("332733"))
			previous = p


func _gate() -> void:
	_box(-4, 0, 30, 90, INK)
	_box(0, 86, 51, 194, Color("2c2530"))
	for x in range(0, 46, 6):
		_box(x, 92, 3, 83, Color("ad663c"))
		_box(x, 188, 4, 89, Color("322531"))
	for y in range(94, 183, 12):
		_box(0, y, 48, 2, INK)
	for x in [4, 15, 28, 42]:
		_box(x, 35, 10, 245, WOOD)
		_box(x + 8, 35, 2, 245, RUST)
		_box(x, 186, 10, 82, INK)
	for y in [122, 182, 232, 262]:
		_box(0, y, 54, 6, INK)
		_box(0, y, 54, 1, RUST)
	for x in range(0, 100, 4):
		var roof := roundi(65 - pow((x - 46) / 13.0, 2))
		_box(x, roof - 20, 4, 26, INK)
		_box(x, roof - 20, 4, 3, Color("64484a"))
		_box(x + 1, roof - 16, 1, 16, Color("43404b"))
		_box(x, roof + 6, 4, 2, RUST)
	_box(0, 75, 85, 10, INK)
	_box(0, 74, 85, 2, RUST)
	draw_line(Vector2(43, 111), Vector2(72, 81), INK, 8)
	_lantern(77, 114)
	_lantern(26, 144)


func _lantern(x: int, y: int) -> void:
	_box(x, y - 36, 1, 62, INK)
	for i in 5:
		draw_circle(Vector2(x, y), 30 - 4 * i, Color(1.0, 0.34, 0.06, 0.06))
	_box(x - 5, y - 13, 10, 26, INK)
	_box(x - 8, y - 9, 16, 18, Color("ad2b1d"))
	_box(x - 6, y - 10, 12, 20, Color("f85423"))
	_box(x - 4, y - 8, 8, 16, Color("ff992c"))
	_box(x - 3, y - 4, 6, 8, Color("ffe994"))
	for dy in [-8, -5, 0, 5, 8]:
		_box(x - 8, y + dy, 16, 1, Color(0.55, 0.1, 0.08, 0.32))
	_box(x - 1, y + 13, 3, 9, Color("c0351c"))
	_box(x - 2, y + 13, 5, 2, LIGHT)


func _flag(x: int, y: int) -> void:
	_box(x, y - 82, 3, 82, WOOD)
	_box(x - 18, y - 79, 24, 2, INK)
	for i in 15:
		var len_y := 39 + _rng.randi_range(-5, 5)
		var tone := Color("872b29") if i % 7 < 4 else Color("a33628")
		_box(x - 16 + i, y - 77, 1, len_y, tone)
		_box(x - 16 + i, y - 74, 1, 1, RUST)
		var d := absi(i - 7)
		if d < 6:
			_box(x - 16 + i, y - 58 + d, 1, 2, Color("dc9354"))
			_box(x - 16 + i, y - 48 - d, 1, 2, Color("dc9354"))


func _grass(x: int, y: int) -> void:
	for i in 18:
		var dx := _rng.randi_range(-12, 12)
		var h := _rng.randi_range(2, 10)
		var shade := Color("9b7840") if i % 3 == 0 else Color("635331")
		draw_line(Vector2(x + dx, y), Vector2(x + dx + h / 3, y - h), shade, 2)

extends RefCounted
## 生成一次图层纹理。画笔只使用自己的种子，不消耗掉落或战斗的随机序列。

const WATER := 208
const SUN := Vector2(238, 66)
const MIST := Color("bdc6c5")
const TILE := Color("405464")
const RED := Color("bf725c")
const GOLD := Color("ffbe77")

var canvas: Image
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()


func paint() -> Array[Texture2D]:
	rng.seed = 733
	noise.seed = 318
	noise.frequency = 0.075
	var layers: Array[Texture2D] = []
	# 宽度为 640 的可见区域加上各层向左移动的余量。
	for width in [640, 704, 800, 1024]:
		canvas = Image.create(width, 396, false, Image.FORMAT_RGBA8)
		match width:
			640: _sky()
			704: _highlands()
			800: _valley()
			1024: _near_bank()
		layers.append(ImageTexture.create_from_image(canvas))
	return layers


func _box(x: int, y: int, w: int, h: int, color: Color) -> void:
	canvas.fill_rect(Rect2i(x, y, w, h), color)


func _sky() -> void:
	canvas.fill(MIST)
	for y in 168:
		var sky := Color("927582").lerp(Color("ffb285"), minf(1, y / 105.0))
		for x in 640:
			var radius := Vector2(x, y).distance_to(SUN)
			var tone := sky.lerp(Color("ffab77"), clampf(1.0 - radius / 180.0, 0.0, 1.0))
			var cloud := noise.get_noise_2d(x * 0.18, y * 1.17)
			if cloud > 0.23:
				tone = tone.lerp(Color("ffb087"), 0.43 if cloud > 0.32 else 0.58)
			if radius < 36:
				tone = Color("ffe6a2").lerp(Color("ffb581"), (y - 30) / 72.0)
			if y > 52 and noise.get_noise_2d(x * 0.14, 86 + y * 2.8) > 0.34:
				tone = tone.lerp(Color("e59782"), 0.47)
			canvas.set_pixel(x, y, tone)
	_ridge([56,65,84,66,79,98,93,119,124,91,72,86,63,80,74,60,93,84,50,59,61], 168, Color("a78488"), 2)
	_haze(68, 160, Color("ffd2ab"), 168)
	for bird in [Vector2i(142, 65), Vector2i(154, 57), Vector2i(163, 63), Vector2i(186, 53)]:
		_box(bird.x, bird.y, 3, 1, Color("855f60"))
		_box(bird.x - 1, bird.y - 1, 1, 1, Color("855f60"))
		_box(bird.x + 3, bird.y - 1, 1, 1, Color("855f60"))


func _highlands() -> void:
	_ridge([65,72,94,83,99,112,139,145,120,105,73,55,34,48,42,19,43,59,60,41,57,51,73], 172, Color("546e7b"), 3)
	_haze(44, 156, Color("e4cbbf"), 172)
	_ridge([143,125,124,145,151,143,128,116,122,134,144,157,179,164,151,140,126,126,113,89,80,86,73], 210, Color("4a6974"), 5)
	for i in 4:
		_house(239, 120 - i * 13, 25 - i * 3, 10, TILE, i > 0)
	_box(238, 49, 2, 16, TILE)
	_box(237, 56, 4, 3, TILE)
	_box(237, 51, 4, 2, TILE)
	_house(202, 128, 16, 6, TILE)
	_house(274, 128, 15, 6, TILE)
	_factory(494, 135)
	_haze(98, 182, MIST, 210)


func _valley() -> void:
	_ridge([125,113,135,150,145,163,171,161,182,195,222,230,230,218,191,183,181,165,148,151,141,125,149,140,135,126], WATER, Color("506e74"), 6)
	_bridge(277, 187)
	_house(190, 174, 27, 8, TILE)
	_house(225, 167, 34, 10, TILE)
	_house(264, 188, 31, 8, TILE)
	_house(439, 191, 28, 8, TILE)
	_house(487, 183, 41, 12, TILE)
	_house(552, 170, 23, 8, TILE)
	_haze(156, 231, MIST, WATER)
	_river()


func _near_bank() -> void:
	_ridge([160,175,184,199,217,225,237,251,260,294,294,273,263,259,240,238,238,236,215,181,173,187,209,211,219,211,205,182,177,152,138,130,148], 396, Color("41606a"), 7)
	_house(26, 182, 59, 20, Color("344956"))
	_house(643, 192, 52, 18, Color("344956"))
	_house(705, 212, 38, 13, TILE)
	# 视差最深处露出旧城城墙。
	for i in 16:
		var y := 189 - mini(35, i * 4)
		_box(833 + i * 12, y, 12, 41, Color("405664"))
		_box(833 + i * 12, y - 5, 6, 6, Color("405664"))
		_box(833 + i * 12, y + 3, 12, 2, Color("536471"))
	_house(944, 150, 42, 16, Color("344956"))
	_haze(188, 292, Color("95aaae"), 396)


## 每隔 32 像素给出一个关键高度，叠加岩石起伏和树冠。
func _ridge(heights: Array[int], base: int, rock: Color, brush: int) -> void:
	var hue := rng.randf_range(0, 1000)
	for x in canvas.get_width():
		var i := x >> 5
		var crest := lerpf(heights[i], heights[i + 1], (x % 32) / 32.0)
		var y := roundi(crest + noise.get_noise_2d(x * 0.64, hue) * 13 + rng.randf_range(-1, 1))
		if y >= base:
			continue
		_box(x, y, 1, base - y, rock.lightened(0.12 * noise.get_noise_2d(x * 0.77, hue * 2.3)))
		if rng.randf() > 0.67:
			var light := rock.lightened(rng.randf_range(0.01, 0.08))
			_box(x, y + 6, rng.randi_range(1, 4), rng.randi_range(3, 24), light)
		if x % 3 == 0:
			for j in 3:
				var r := rng.randi_range(2, brush)
				var top := y - r + j * 7
				var leaf := rock.lightened(rng.randf_range(-0.035, 0.09))
				_box(x - r, top, r + 1, r + 2, leaf)
				_box(x - r + 1, top - 1, maxi(1, r - 1), r, leaf)
				_box(x - r, top + 1, 1, 1, leaf.lightened(0.11))
				if r > 3:
					_box(x - 2, top - 3, 2, 3, leaf)
					_box(x - 3, top - 1, 4, 2, leaf)
					_box(x - r + 1, top, 1, 2, leaf.lightened(0.1))


func _haze(start: int, end: int, color: Color, bottom: int) -> void:
	for y in range(start, bottom):
		var depth := inverse_lerp(start, end, y)
		for x in canvas.get_width():
			var pixel := canvas.get_pixel(x, y)
			if pixel.a == 0:
				continue
			var mist := noise.get_noise_2d(x * 0.33, y * 0.8 + start)
			var strength := smoothstep(0, 1, depth + snappedf(mist, 0.11) * 0.22)
			canvas.set_pixel(x, y, pixel.lerp(color, strength * 0.93))


func _house(x: int, y: int, span: int, h: int, ink: Color, upper_floor := false) -> void:
	var half := roundi(span * 0.68)
	var roof := y - h
	_box(x - half, roof, half * 2, h if upper_floor else h + 9, ink)
	_box(x - half, roof + 2, half * 2, h - 2, ink.lightened(0.09))
	for i in range(-half + 1, half - 2, 4):
		var light := RED.lerp(GOLD, rng.randf())
		_box(x + i, roof + 3, 2, h - 5, light if rng.randf() > 0.32 else ink)
		if i % 12 == 0:
			_box(x + i, roof + 2, 1, h - 2, ink.darkened(0.13))
	if h > 10:
		_box(x - half, roof + (h >> 1), half * 2, 2, ink)
	_box(x - half - 2, y, half * 2 + 5, 2, ink)
	# 两端上挑的瓦檐与脊线。
	for i in range(-span, span + 1):
		var d := absf(float(i) / span)
		var eave := roundi(roof - 4 * pow(d, 11.0))
		var ridge := mini(eave - 2, roof - roundi(h * (0.21 + 0.68 * (1 - smoothstep(0.26, 0.83, d)))))
		_box(x + i, ridge, 1, eave - ridge, ink.lightened(0.06 if i % 3 != 0 else 0.14))
		_box(x + i, eave - 1, 1, 2, ink.darkened(0.1))
	_box(x - (span >> 1), roof - h, span, 2, ink)
	for direction in [-1, 1]:
		_box(x + direction * (span >> 1), roof - h - 1, 1, 3, ink)
		_box(x + direction * span, roof - 7, 1, 3, ink)


func _factory(x: int, y: int) -> void:
	for chimney in 2:
		var sx := x + chimney * 16
		var sy := y - 53 - chimney * 13
		for i in 88:
			var h := rng.randi_range(0, 36)
			var size := 3 + (h >> 3)
			var mist := MIST.lightened(rng.randf_range(-0.09, 0.16))
			var px := sx + roundi(h * 1.26 + 3 * sin(h * 0.4)) + rng.randi_range(-2, 3)
			_box(px, sy - h - rng.randi_range(0, size * 2), size, size, mist)
		_box(sx, sy, 6, y - sy, TILE)
		_box(sx, sy, 2, y - sy, TILE.lightened(0.15))
		_box(sx - 1, sy, 8, 3, TILE)
		for i in 3:
			_box(sx, sy + 7 + i * 9, 6, 3, RED.darkened(0.27))
	for i in 6:
		var roof := y - rng.randi_range(10, 23)
		_box(x - 45 + i * 14, roof, 16, y - roof + 14, TILE)
		for j in 3:
			_box(x - 44 + i * 14 + j * 4, roof + 5, 2, 3, GOLD if rng.randf() > 0.4 else TILE)
	_box(x - 34, y - 28, 23, 3, TILE)
	for dx in [-34, -14]:
		_box(x + dx, y - 28, 3, 14, TILE)


func _bridge(x: int, y: int) -> void:
	_box(x, y - 4, 161, 1, TILE)
	for i in 21:
		_box(x + i * 8, y - 5, 2, 6, TILE)
	for i in 160:
		var u := (float(i % 32) - 16) / 13.0
		var h := WATER - y if absf(u) >= 1 else roundi(19 - 14 * sqrt(1 - u * u))
		_box(x + i, y, 1, h, TILE)
		_box(x + i, y, 1, 2, TILE.darkened(0.24))


func _river() -> void:
	for y in range(WATER, 302):
		var d := y - WATER
		var tint := Color("a6b5b7").lerp(Color("838f9c"), d / 95.0)
		_box(0, y, canvas.get_width(), 1, tint)
		for i in 103:
			var x := rng.randi_range(142, 520)
			var echo := canvas.get_pixel(x, WATER - 1 - d)
			if echo.a > 0:
				_box(x, y, rng.randi_range(1, 10), 1, tint.lerp(echo, 0.5))
		for i in 9:
			var x := roundi(rng.randfn(325 - d * 0.84, 24))
			var gold := Color("ffdc9d").lerp(Color("fda281"), rng.randf())
			_box(x, y, rng.randi_range(1, 12), 1, tint.lerp(gold, rng.randf_range(0.17, 1.0)))

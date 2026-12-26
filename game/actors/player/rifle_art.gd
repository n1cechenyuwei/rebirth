extends RefCounted
## 枪托抵肩。枪身、弹匣与双手都按局部枪轴定位，左向由 PlayerVisual 统一镜像。

const Hunter = preload("res://actors/player/hunter_art.gd")
const Ballistics = preload("res://combat/ballistics.gd")
const Rifle = preload("res://combat/rifle.gd")
const MAG_OUT := float(Rifle.MAG_OUT_FRAME) / Rifle.RELOAD
const MAG_IN := float(Rifle.MAG_IN_FRAME) / Rifle.RELOAD
# 原点在枪托中轴，枪口在 (36, 0)。瞄具、机匣、散热孔、护木和制退器。
const BODY := [
	"..............######....................",
	".............#hhdbT#....................",
	"............##dhdd##.......#...#........",
	".........####pppppt#########..#A#..#####",
	".########twwWWwwwwwaAAAAAwhh#######pwaA#",
	"#httphhh#dhhtttdwwwuhhddhddhT#thhhh#hdd#",
	"#dhaAhdd#dh#bTTTdwwa#dh#dh#dh#ddddd#aAu#",
	"#dud######dhddddhtauaaauaauh##.....#####",
	"##uh#...#dda###ddddd########............",
	"#du#....#hdd#..###u##...................",
	"###....#hdd##.....##....................",
	".......#dd#.............................",
	".......###..............................",
]
const MAGAZINE := [
	".######..",
	".#htah#..",
	".#hhdd#..",
	".#hddd#..",
	".#dhdhd#.",
	"..#hdhd#.",
	"..#dhha#.",
	"...#aAAa#",
	"...#####.",
]
const GRIP := Vector2(6, 5)
const SUPPORT := Vector2(20, 3)
const WELL := Vector2(13, 2)

var body := Hunter._sprite(BODY)
var magazine := Hunter._sprite(MAGAZINE)
var hip: Vector2
var chest: Vector2
var grip: Vector2
var support: Vector2
var kick: float
var pitch: float
var _axis: Transform2D
var _reload := -1.0


func pose(height: float, lean: float, breath: float, hurt: float, aim: float,
		recoil: float, reload_progress: float, draw_progress: float) -> void:
	_reload = reload_progress
	# 弹丸离膛时枪口仍在射线上，肩膀先受力，下一帧枪口上跳后回落。
	kick = sin(PI * pow(recoil, 2.8))
	var pull := 1.0 - smoothstep(0.0, 0.94, draw_progress) if draw_progress >= 0.0 else 0.0
	var lift := smoothstep(0.01, 0.20, _reload) - smoothstep(0.78, 0.99, _reload)
	var reach := smoothstep(MAG_OUT, 0.36, _reload) - smoothstep(0.42, MAG_IN, _reload)
	var seat := _pulse(MAG_IN, 0.055)
	var bolt := _pulse(0.86, 0.055)
	var drop := sin(hurt * PI)
	hip = Vector2(-1.5 * kick - 3.0 * hurt, height + 1.0 + 2.0 * reach + pull + 3.0 * drop).round()
	chest = Vector2(3.0 + 2.0 * lean - 4.0 * kick - 8.0 * hurt - 2.0 * lift + 3.0 * reach,
			hip.y - 12.0 + breath + reach + kick - recoil - seat).round()
	var raise := Vector2(-3.0 * kick + 1.5 * lift - 2.0 * bolt + 5.0 * pull - 8.0 * hurt,
			(height + 22.0 + breath) * (1.0 - recoil) + 2.0 * lift + 3.0 * reach + 6.0 * pull
			- 1.5 * seat + 5.0 * drop)
	pitch = aim * (1.0 - lift) - 0.15 * kick - 0.58 * lift + 0.22 * reach - 0.12 * seat
	pitch += 0.10 * bolt - 0.95 * pull - 0.62 * hurt
	_axis = Transform2D(pitch, Ballistics.SHOULDER + raise.round())
	grip = (_axis * GRIP).round()
	# 松开护木，取出腰侧备用匣，推入后拉栓，重新托枪。
	var feed := smoothstep(0.05, MAG_OUT, _reload) - smoothstep(0.88, 1.0, _reload)
	var rack := smoothstep(MAG_IN, 0.80, _reload) - smoothstep(0.87, 0.95, _reload)
	var palm := (_axis * (WELL + Vector2(0, 5))).lerp(hip + Vector2(7, 6), reach)
	palm = palm.lerp(_axis * Vector2(13 - 5 * bolt, -1), rack)
	support = (_axis * SUPPORT).lerp(palm, feed).round()


func _pulse(center: float, radius: float) -> float:
	return 1.0 - smoothstep(0, radius, absf(_reload - center))


func draw(canvas: Node2D) -> void:
	if _reload >= MAG_OUT and _reload < 0.40:
		# 旧匣脱离插口后沿抛物线落下，弹匣边缘不穿过地面。
		var t := inverse_lerp(MAG_OUT, 0.40, _reload)
		var falling := Vector2(14 + t * 12, -34 + 6 * t + 23 * t * t)
		canvas.draw_set_transform(falling.round(), -0.58 + 2.1 * t)
		canvas.draw_texture(magazine, Vector2(-4, 0), Color(1, 1, 1, 1.0 - smoothstep(0.78, 1.0, t)))
	if _reload >= 0.34 and _reload < MAG_IN:
		var angle := lerpf(0.48, pitch, smoothstep(0.38, MAG_IN - 0.08, _reload))
		var top := support - Vector2(0, 5).rotated(angle)
		canvas.draw_set_transform(top.round(), angle)
		canvas.draw_texture(magazine, Vector2(-4, 0))
	canvas.draw_set_transform_matrix(_axis)
	if _reload < MAG_OUT or _reload >= MAG_IN:
		canvas.draw_texture(magazine, WELL - Vector2(4, 0))
	canvas.draw_texture(body, Vector2(-4, -5))
	canvas.draw_set_transform(Vector2.ZERO)


func tucked(canvas: Node2D, palm: Vector2, angle: float, depth: float) -> void:
	# 枪身沿视线方向收拢，手仍压在握把上。
	canvas.draw_set_transform(palm, angle, Vector2(depth, 1.0))
	canvas.draw_texture(magazine, WELL - GRIP - Vector2(4, 0))
	canvas.draw_texture(body, Vector2(-4, -5) - GRIP)
	canvas.draw_set_transform(Vector2.ZERO)

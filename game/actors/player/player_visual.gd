extends Node2D
## 角色脚底为原点。控制器只传入运动状态，动作表现不写回物理数据。

const Roll = preload("res://actors/player/forward_roll.gd")
const Hunter = preload("res://actors/player/hunter_art.gd")
const Saber = preload("res://actors/player/saber_forms.gd")
const Rifle = preload("res://actors/player/rifle_art.gd")
const FX = preload("res://combat/slash_fx.gd")
const INK := Hunter.INK
const INDIGO := Hunter.INDIGO
const STEEL := Hunter.STEEL
const BRONZE := Hunter.BRONZE
const GOLD := Hunter.GOLD

# 膝、踝关键点。着地段每 8 像素后移一格，近腿与远腿错开半个周期。
const STRIDE := [
	Vector4(11, -13, 13, -3), Vector4(8, -11, 5, -3),
	Vector4(3, -11, -3, -3), Vector4(-5, -12, -11, -5),
	Vector4(-10, -13, -18, -6), Vector4(-5, -12, -14, -12),
	Vector4(5, -12, -6, -11), Vector4(11, -16, 5, -6),
]
const FOOT_ANGLE := [0.0, 0.0, 0.0, 20.0, 55.0, 78.0, 50.0, 16.0]
const STRIDE_LENGTH := 64.0

var _art := Hunter.new()
var _pose := Saber.new()
var _rifle := Rifle.new()
var _ranged := false
var _aim := 0.0
var _recoil := 0.0
var _reload := -1.0
var _draw_progress := -1.0
var _strike := 0
var _phase := 0.0
var _entry_phase := 0.0
var _hurt := 0.0
var _dead := false
var _velocity := Vector2.ZERO
var _grounded := true
var _roll := -1.0
var _time := 0.0
var _stride := 0.0
var _landing := 0.0
var _run := 0.0
var _carry := 0.0
var reduced_fx := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func present_weapon(ranged: bool, aim: float, recoil: float,
		reload_progress: float, draw_progress: float) -> void:
	_ranged = ranged
	_aim = aim
	_recoil = recoil
	_reload = reload_progress
	_draw_progress = draw_progress


func present(velocity: Vector2, grounded: bool, facing: int, roll_progress: float, delta: float,
		strike: int = 0, progress: float = 0.0, hurt: float = 0.0,
		dead: bool = false, invincible: bool = false, linking: bool = false) -> void:
	if grounded and not _grounded and _velocity.y > 110.0:
		_landing = 0.18
	_landing = maxf(0.0, _landing - delta)
	_grounded = grounded
	_velocity = velocity
	_roll = roll_progress
	_time += delta
	# 连按时，横斩的收剑直接变成竖劈的引剑，竖劈的低位直接接第三刀。
	# 单击、翻滚或转身后起手保持独立，不能沿用另一侧的握点。
	var linked := strike > 1 and _strike == strike - 1 and scale.x == facing and progress == 0.0
	_entry_phase = _phase if linked else 0.0
	var last_phase := _phase
	_strike = strike
	_phase = progress * 3.0
	if linking:
		_phase = maxf(last_phase, 2.0 + (_phase - 2.0) * 0.52)
	_hurt = hurt
	_dead = dead
	self_modulate = Color.WHITE
	if not dead:
		if hurt > 0.0:
			self_modulate = Color.WHITE.lerp(Color(1.0 if reduced_fx else 1.6, 0.67, 0.57), hurt)
		elif invincible:
			self_modulate.a = 0.78 + 0.16 * sin(_time * 14.0)
	scale.x = float(facing)
	if _roll >= 0.0 or strike > 0:
		_run = 0.0
		_carry = 0.0
	else:
		var speed := clampf(absf(velocity.x) / 200.0, 0.0, 1.0)
		_run = move_toward(_run, speed, 13.0 * delta)
		# 收刀比脚步略迟，空中保持刀锋在身后，避免扫过落点。
		var target := 1.0 if not grounded or speed > 0.4 else 0.0
		_carry = move_toward(_carry, target, delta * (8.5 if target > 0.0 else 6.5))
		if grounded:
			_stride = fmod(_stride + absf(velocity.x) * delta / STRIDE_LENGTH, 1.0)
	queue_redraw()


func _draw() -> void:
	if _grounded:
		draw_rect(Rect2(-14, -1, 28, 2), Color("17132780"))
		if _landing > 0.0 or _roll >= 0.0:
			_draw_dust()
	if _dead:
		_draw_fallen()
		return
	if _roll >= 0.0:
		_draw_roll()
		return
	if not _ranged and (_strike > 0 or _hurt > 0.0):
		_draw_combat()
		return

	var cycle := _stride * TAU
	var swing := cos(cycle) if _grounded else 0.0
	var breath := sin(_time * 3.2) * (1.0 - _run)
	var landing := 3.0 * maxf(_landing - 0.08, 0.0) / 0.1
	var height := -22.0 + landing
	if _grounded:
		height += (1.0 + 1.45 * sin(cycle * 2.0)) * _run
	var lean := _run if _grounded else 0.6
	if _ranged:
		_draw_rifle(height, lean, breath)
		return
	if _draw_progress >= 0.0:
		var dip := sin(PI * _draw_progress)
		height += 2.0 * dip
		lean += 0.22 * dip
	var hip := Vector2(0, roundf(height))
	var chest := hip + Vector2(1 + 6 * lean, -12 + 3 * lean + breath).round()
	var near_shoulder := chest + Vector2(-4, 0)
	var far_shoulder := chest + Vector2(3, 0)
	_scarf(chest + Vector2(-3, -3))
	_free_arm(far_shoulder, swing)
	_stride_leg(hip, _stride + 0.5, true)
	_stride_leg(hip, _stride, false)
	draw_set_transform(chest, deg_to_rad(lean * 32.0))
	draw_texture(_art.jacket, Vector2(-7, -1))
	draw_set_transform(Vector2.ZERO)
	draw_texture(_art.belt, hip + Vector2(-9, -2))
	var head := chest + Vector2(2 + 4 * lean, -8 + 2 * lean).round()
	draw_texture(_art.head, head - Vector2(8, 6))
	draw_texture(_art.collar, chest + Vector2(-7, -5))
	_weapon_arm(near_shoulder, swing)


func _draw_rifle(height: float, lean: float, breath: float) -> void:
	_rifle.pose(height, lean, breath, _hurt, _aim, _recoil, _reload, _draw_progress)
	var hip := _rifle.hip
	var chest := _rifle.chest
	var tilt := Vector2.UP.angle_to(chest - hip)
	var near := chest + Vector2(-4, 1)
	var far := chest + Vector2(3, 0)
	_scarf(chest + Vector2(-3, -3), -1.0, _rifle.kick * 0.32 + _hurt * 0.56)
	_stride_leg(hip, _stride + 0.5, true)
	_stride_leg(hip, _stride, false)
	var support := _rifle.support
	var bend := maxf(3.0, 10.0 - 0.34 * far.distance_to(support))
	var elbow := far.lerp(support, 0.5) + Vector2(-1, bend)
	_sleeve(far, elbow.round(), support)
	draw_set_transform(chest, tilt)
	draw_texture(_art.jacket, Vector2(-7, -1))
	draw_set_transform(Vector2.ZERO)
	draw_texture(_art.belt, hip + Vector2(-9, -2))
	var head := chest + Vector2(1 + 3 * sin(tilt), -8 + 0.8 * lean).round()
	draw_set_transform(head, 0.36 * _rifle.pitch + 0.17 * tilt)
	draw_texture(_art.head, Vector2(-8, -6))
	draw_set_transform(Vector2.ZERO)
	draw_texture(_art.collar, chest + Vector2(-7, -5))
	_rifle.draw(self)
	draw_texture(_art.glove, support - Vector2(3, 3))
	var wrist := _rifle.grip
	var rear := near + Vector2(-3 - _rifle.kick * 2, 8)
	_gauntlet(near, rear.lerp(wrist + Vector2(-8, 3), 0.47).round(), wrist)
	draw_texture(_art.glove, wrist - Vector2(3, 3))


func _stride_leg(hip: Vector2, phase: float, far: bool) -> void:
	if not _grounded:
		var falling := smoothstep(-160.0, 220.0, _velocity.y)
		var rear := Vector4(-5, -13, -15, -13).lerp(Vector4(-4, -11, -11, -6), falling)
		var lead := Vector4(11, -17, 7, -8).lerp(Vector4(8, -12, 9, -4), falling)
		_leg(hip, rear if far else lead, far, 50.0 if far else 8.0)
		return
	var f := fposmod(phase, 1.0) * STRIDE.size()
	var i := floori(f)
	var j := (i + 1) % STRIDE.size()
	var idle := Vector4(7, -13, 6, -3) if far else Vector4(-5, -12, -9, -3)
	if _ranged:
		idle = Vector4(11, -13, 10, -3) if far else Vector4(-6, -12, -12, -3)
	var pose: Vector4 = STRIDE[i].lerp(STRIDE[j], f - i)
	var pitch := lerpf(FOOT_ANGLE[i], FOOT_ANGLE[j], f - i)
	_leg(hip, idle.lerp(pose, _run).round(), far, pitch * _run)


func _free_arm(shoulder: Vector2, swing: float) -> void:
	var drive := _run * (0.65 + 0.35 * swing)
	var elbow := shoulder + Vector2(3 + drive * 4, 8 - drive * 3).round()
	var fist := elbow + Vector2(3 + 3 * _run, 7 - drive * 13).round()
	if not _grounded:
		elbow = shoulder + Vector2(7, 5)
		fist = elbow + Vector2(6, -4)
	_sleeve(shoulder, elbow, fist)


func _sleeve(shoulder: Vector2, elbow: Vector2, fist: Vector2) -> void:
	draw_line(shoulder, elbow, INK, 7)
	draw_line(shoulder, elbow, INDIGO, 5)
	draw_line(elbow, fist, INK, 5)
	draw_line(elbow, fist, BRONZE, 3)
	draw_line(elbow.lerp(fist, 0.45), fist, INDIGO, 3)
	draw_texture(_art.glove, fist - Vector2(3, 3))


func _weapon_arm(shoulder: Vector2, swing: float) -> void:
	var pull := smoothstep(0.0, 1.0, _carry)
	var elbow := shoulder + Vector2(-2 - 6 * pull, 8 - 4 * pull + swing * _run).round()
	var grip := elbow + Vector2(-1 - 6 * pull, 8 - 5 * pull).round()
	var extension := 1.0
	if _draw_progress >= 0.0:
		var lift := 1.0 - smoothstep(0.0, 1.0, _draw_progress)
		elbow = elbow.lerp(shoulder + Vector2(-2, 9), lift)
		grip = grip.lerp(shoulder + Vector2(9, 6), lift)
		extension = 1.0 - 0.94 * lift
	_gauntlet(shoulder, elbow, grip)
	_saber(grip, pull, extension)


func _gauntlet(shoulder: Vector2, elbow: Vector2, grip: Vector2) -> void:
	draw_line(shoulder, elbow, INK, 8)
	draw_line(shoulder, elbow, INDIGO, 6)
	draw_line(shoulder + Vector2(-1, 0), elbow + Vector2(-1, 0), STEEL, 2)
	draw_line(elbow, grip, INK, 6)
	draw_line(elbow, grip, Color("df925c"), 4)
	draw_line(elbow.lerp(grip, 0.25), grip, INDIGO, 5)
	draw_texture(_art.shoulder, shoulder + Vector2(-5, -3))
	var core := elbow.lerp(grip, 0.48).round()
	draw_rect(Rect2(core - Vector2(1, 1), Vector2(2, 3)), Color("16718b"))
	draw_rect(Rect2(core - Vector2(1, 1), Vector2(1, 2)), Hunter.SKY)


# 以握点为轴将光剑转向身体外侧，再向后带出。待机时剑尖朝右上，和死亡细胞持剑姿一致。
func _saber(grip: Vector2, pull: float, extension := 1.0) -> void:
	var along := lerpf(22.0, -28.0, pull)
	var drop := lerpf(-22.0, 6.0, pull)
	drop = minf(drop, -grip.y - 3.0)
	_blade(grip, Vector2(along, drop), extension)


func _blade(grip: Vector2, reach: Vector2, extension := 1.0) -> void:
	if reach.length() < 7.0:
		draw_texture(_art.glove, grip - Vector2(3, 3))
		draw_rect(Rect2(grip + reach - Vector2(2, 2), Vector2(4, 4)), Hunter.SKY)
		draw_rect(Rect2(grip + reach - Vector2(1, 1), Vector2(2, 2)), Color.WHITE)
		return
	var axis := reach.normalized()
	var edge := Vector2(-axis.y, axis.x)
	var guard := grip + (axis * 4.0).round()
	var tip := guard.lerp(grip + reach, extension).round()
	var gold := _strike == 3 and _phase > 0.38 and _phase < 2.45
	# 光剑：细直亮白光刃，淡青硬边光晕与白热芯，无血槽与宽钢身。
	var normal := edge if edge.y >= 0 else -edge
	var taper := guard.lerp(tip, 0.84)
	var outer := PackedVector2Array([
		guard - normal * 4.2, taper - normal * 3.4, tip + axis,
		taper + normal * 3.4, guard + normal * 4.2
	])
	draw_colored_polygon(outer, Color("ff9f3c" if gold else "2a9ec7", 0.65))
	draw_colored_polygon(PackedVector2Array([
		guard - normal * 2.7, taper - normal * 2.2, tip + axis,
		taper + normal * 2.2, guard + normal * 2.7
	]), INK)
	draw_colored_polygon(PackedVector2Array([
		guard - normal * 1.7, taper - normal * 1.35, tip,
		taper + normal * 1.35, guard + normal * 1.7
	]), Color("ffed95" if gold else "d8f7ff"))
	draw_line(guard, taper, Color("ffffff"), 1)
	if not reduced_fx and _strike > 0 and _phase >= 0.96 and _phase <= 1.5:
		var glint := tip.round()
		draw_rect(Rect2(glint - Vector2(1, 1), Vector2(3, 3)), Color("ffffff"))
		draw_line(glint - Vector2(3, 0), glint + Vector2(3, 0), Color("eaffff"), 1)
	draw_line(grip - axis * 5, guard, INK, 4)
	draw_line(grip - axis * 5, guard, BRONZE, 2)
	draw_line(guard - edge * 3, guard + edge * 3, INK, 3)
	draw_line(guard - edge * 2, guard + edge * 2, GOLD, 2)
	draw_texture(_art.glove, grip - Vector2(3, 3))


func _draw_combat() -> void:
	if _entry_phase > 0.0:
		_pose.sample(_strike - 1, minf(_entry_phase + 0.08, 3.0))
	else:
		_pose.sample(_strike, 1.0 - _hurt if _hurt > 0 else _phase)
	var hip := Vector2(_pose.spine.x, _pose.spine.y)
	var chest := Vector2(_pose.spine.z, _pose.spine.w)
	var tilt := Vector2.UP.angle_to(chest - hip)
	var twist := _pose.edge.z
	var shoulder := chest + Vector2(twist, -1)
	var grip := Vector2(_pose.arm.z, _pose.arm.w)
	var tip := Vector2(_pose.edge.x, _pose.edge.y)
	var drive := sin(PI * (1.0 - _hurt)) if _hurt > 0.0 else sin(PI * _phase / 3.0)

	FX.sweep(self, _strike, _phase, false, reduced_fx)
	_scarf(chest + Vector2(-3, -3), _pose.edge.w, drive)
	var arm := _pose.free_arm
	_sleeve(chest - Vector2(twist, 0), Vector2(arm.x, arm.y), Vector2(arm.z, arm.w))
	if _grounded:
		var boots := _pose.boots
		_planted_leg(hip, Vector2(boots.z, boots.w), true)
		_planted_leg(hip, Vector2(boots.x, boots.y), false)
		if _phase >= 1.0 and _phase < 2.10:
			_kick_dust(boots.x, (_phase - 1.0) / 1.10)
	else:
		_stride_leg(hip, 0, true)
		_stride_leg(hip, 0, false)

	# 脚跟撑住，髋比肩先转。外套随胸腹连线倾斜，视线仍锁定前方。
	var width := 0.76 + 0.06 * absf(twist)
	draw_set_transform(chest, tilt, Vector2(width, chest.distance_to(hip) / 12.0))
	draw_texture(_art.jacket, Vector2(-7, -1))
	draw_set_transform(hip, tilt * 0.32)
	draw_texture(_art.belt, Vector2(-9, -2))
	draw_set_transform(Vector2.ZERO)
	var head := chest + Vector2(2 + 5 * sin(tilt), -8 + 4 * absf(sin(tilt))).round()
	draw_set_transform(head, 0.32 * tilt)
	draw_texture(_art.head, Vector2(-8, -6))
	draw_set_transform(Vector2.ZERO)
	draw_texture(_art.collar, chest + Vector2(-7, -5))
	_gauntlet(shoulder, Vector2(_pose.arm.x, _pose.arm.y), grip)
	FX.sweep(self, _strike, _phase, true, reduced_fx)
	_blade(grip, tip - grip)


func _planted_leg(hip: Vector2, ankle: Vector2, front: bool) -> void:
	# 固定落脚点，屈膝幅度取决于髋踝间距，避免沉腰时腿也跟着缩短。
	var span := ankle - hip
	var bend := sqrt(maxf(0.0, 115.0 - span.length_squared() * 0.25))
	var knee := (hip.lerp(ankle, 0.5) + span.orthogonal().normalized() * bend).round()
	var heel := clampf((-ankle.y - 3.0) * 13.0, 0.0, 57.0)
	_leg(hip, Vector4(knee.x, knee.y, ankle.x, ankle.y), front, 0.0 if front else heel)


func _kick_dust(foot: float, t: float) -> void:
	var count := 7 if _strike == 3 else 4
	for i in count:
		var p := Vector2(foot - 3 - (10 + i * 4) * t, -1.0 - sin(PI * t) * (2 + i % 4 * 3))
		draw_rect(Rect2(p.round(), Vector2(3 if i % 2 else 1, 1)), Color("ffd8a0", 0.8 - t * 0.8))


func _draw_fallen() -> void:
	var hip := Vector2(-1, -6)
	var chest := Vector2(-13, -8)
	_scarf(chest, 3.0, 0.55)
	_leg(hip, Vector4(8,-11, 16,-3), true)
	_leg(hip, Vector4(10,-5, 21,-4), false, 8)
	draw_set_transform(chest, deg_to_rad(-80))
	draw_texture(_art.jacket, Vector2(-7, -1))
	draw_set_transform(Vector2.ZERO)
	_roll_head(Vector3(-22, -7, -75))
	draw_texture(_art.collar, chest + Vector2(-4, -4))
	_gauntlet(chest, Vector2(-7,-3), Vector2(1,-3))
	if _ranged:
		_rifle.tucked(self, Vector2(5,-5), -0.07, 1.0)
		draw_texture(_art.glove, Vector2(-2,-6))
	else:
		_blade(Vector2(1,-3), Vector2(31,0))


func _leg(hip: Vector2, pose: Vector4, back: bool, boot_angle := 0.0) -> void:
	var knee := Vector2(pose.x, pose.y)
	var ankle := Vector2(pose.z, pose.w)
	var fabric := Color("222034") if back else INDIGO
	draw_line(hip, knee, INK, 10)
	draw_line(knee, ankle, INK, 7)
	draw_line(hip, knee, fabric, 8)
	draw_line(knee, ankle, fabric, 5)
	draw_rect(Rect2(knee - Vector2(3, 3), Vector2(6, 6)), fabric)
	draw_line(hip + Vector2(1, -2), knee + Vector2(1, -2), INDIGO if back else STEEL, 2)
	var wrap := knee.lerp(ankle, 0.5).round()
	draw_line(wrap - Vector2(2, 0), wrap + Vector2(2, -1), BRONZE, 2)
	if not back:
		draw_rect(Rect2(wrap + Vector2(1, -1), Vector2(1, 1)), GOLD)
	draw_set_transform(ankle, deg_to_rad(boot_angle))
	draw_texture(_art.boot, Vector2(-3, -3))
	draw_set_transform(Vector2.ZERO)


func _scarf(origin: Vector2, trail := 0.0, flare := 0.0) -> void:
	var rolling := _roll >= 0.0
	var length := 38 if rolling else roundi(19 + _run * 20)
	var lift := 7.0 - _run * 7.0 - clampf(_velocity.y * 0.022, -6.0, 9.0)
	if rolling:
		lift = trail
	elif flare > 0.0:
		length = roundi(lerpf(length, 48.0, flare))
		lift = lerpf(lift, trail, flare)
	for x in length:
		var t := float(x) / length
		var wave := sin(t * 7.0 - _time * (5.0 + _run * 4.0)) * (0.6 + t * 2.7) * (1.0 + flare * 1.15)
		wave -= (4.0 if rolling else 2.3) * sin(t * PI)
		var tail_y := wave + lift * t
		if _strike:
			tail_y -= flare * sin(PI * t) * (4.0 + 5.0 * sin(_phase * PI))
		var p := origin + Vector2(-x, roundf(tail_y))
		var width := ceili((1.0 - t) * 4.0)
		if t < 0.89:
			var tail := p + Vector2(0, roundf(t * 8.0))
			draw_rect(Rect2(tail, Vector2(1, width + 1)), Hunter.CRIMSON)
			draw_rect(Rect2(tail, Vector2(1, width)), Hunter.RED)
		draw_rect(Rect2(p, Vector2(1, width + 1)), Hunter.CRIMSON)
		draw_rect(Rect2(p, Vector2(1, width)), Hunter.RED)
		draw_rect(Rect2(p, Vector2(1, 1)), Hunter.FIRE)


func _draw_roll() -> void:
	var i := clampi(floori(_roll * Roll.SPINE.size() + 0.001), 0, Roll.SPINE.size() - 1)
	var spine: Vector4 = Roll.SPINE[i]
	var hip := Vector2(spine.x, spine.y)
	var shoulder := Vector2(spine.z, spine.w)
	var tilt := Vector2.UP.angle_to(shoulder - hip)
	var head: Vector3 = Roll.HEAD[i]
	var feet: Vector2 = Roll.BOOTS[i]
	var arm: Vector4 = Roll.NEAR_ARM[i]

	_scarf(shoulder + Vector2(0, -2), Roll.TRAIL[i])
	_roll_arm(shoulder, Roll.FAR_ARM[i], true)
	_leg(hip, Roll.FAR_LEG[i], true, feet.x)
	# 人物侧肩滚过，头部收在肩后，由衣袖和肩胛接地。
	var tucked := i >= 4 and i <= 7
	if tucked:
		_roll_head(head)
	draw_set_transform(shoulder, tilt)
	draw_texture(_art.tucked_coat, Vector2(-7, -2))
	draw_set_transform(Vector2.ZERO)
	if tucked:
		draw_rect(Rect2(shoulder - Vector2(4, 2), Vector2(9, 7)), INK)
		draw_rect(Rect2(shoulder - Vector2(3, 2), Vector2(7, 6)), Color("bc8461"))
		draw_rect(Rect2(shoulder - Vector2(3, 1), Vector2(6, 3)), Color("f6dcad"))
	else:
		_roll_head(head)
	_leg(hip, Roll.NEAR_LEG[i], false, feet.y)
	_roll_arm(shoulder, arm, false)
	if i <= 1 or i >= 12:
		var extension := 1.0 if i == 0 or i == 14 else (0.27 if i == 12 else 0.6)
		var grip := Vector2(arm.z, arm.w)
		if _ranged:
			_rifle.tucked(self, grip, -0.35, extension * 0.78)
			draw_texture(_art.glove, grip - Vector2(3, 3))
		else:
			_saber(grip, 0.0, extension)


func _roll_head(head: Vector3) -> void:
	draw_set_transform(Vector2(head.x, head.y), deg_to_rad(head.z))
	draw_texture(_art.head, Vector2(-8, -6))
	draw_set_transform(Vector2.ZERO)


func _roll_arm(shoulder: Vector2, pose: Vector4, far: bool) -> void:
	var elbow := Vector2(pose.x, pose.y)
	var palm := Vector2(pose.z, pose.w)
	draw_line(shoulder, elbow, INK, 8)
	draw_line(elbow, palm, INK, 6)
	draw_line(shoulder, elbow, INDIGO if far else STEEL, 6)
	if not far:
		draw_line(shoulder + Vector2(0, -1), elbow + Vector2(0, -1), Color("d4c3a9"), 2)
	draw_line(elbow, palm, INDIGO if far else STEEL, 4)
	draw_line(elbow, elbow.lerp(palm, 0.5), INDIGO, 3)
	draw_rect(Rect2(elbow - Vector2(2, 2), Vector2(4, 4)), BRONZE)
	draw_rect(Rect2(elbow - Vector2(2, 2), Vector2(3, 1)), GOLD)
	draw_rect(Rect2(palm - Vector2(3, 3), Vector2(6, 5)), INK)
	draw_rect(Rect2(palm - Vector2(2, 2), Vector2(4, 3)), Color("f3ab6b"))


func _draw_dust() -> void:
	var t := _roll if _roll >= 0.0 else 1.0 - _landing / 0.18
	for i in 6:
		var side := -1 if _roll >= 0.0 or i % 2 == 0 else 1
		var x := side * roundi(8 + t * (10 + i * 4))
		var y := -roundi(sin(t * PI) * (3 + i % 3 * 3))
		draw_rect(Rect2(x, y, 3, 1), Color(1.0, 0.85, 0.64, 1.0 - t))

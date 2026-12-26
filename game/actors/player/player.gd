extends CharacterBody2D
## 坐标原点是脚底。主场景负责重开、暂停和关卡目标。

const Movement = preload("res://data/movement.gd")
const PlayerVisual = preload("res://actors/player/player_visual.gd")
const Hurtbox = preload("res://combat/hurtbox.gd")
const Melee = preload("res://combat/melee.gd")
const Saber = preload("res://combat/saber.gd")
const Rifle = preload("res://combat/rifle.gd")
const Ballistics = preload("res://combat/ballistics.gd")
const DRAW_FRAMES := 6
# 0 是步枪首发，1～3 是光剑各段。每次腾空，每种动作只享受一次滞空。
const AIR_HOLD_FRAMES := [5, 6, 6, 8]
const PLATFORM_LAYER := 3
const STUN_FRAMES := 12
const PROTECTION_FRAMES := 60
const RALLY_FRAMES := 120

signal fired(shot: Ballistics.Shot)
signal weapon_changed
signal rallied(amount: int)
signal winding_up(strike: int)

@export var movement: Movement
@onready var _visual: PlayerVisual = $Visual
@onready var health: Hurtbox = $Hurtbox
@onready var blade: Melee = $Melee

var facing: int = 1
var saber := Saber.new()
var rifle := Rifle.new()
var ranged := false
var _wanted_rifle := false
var _trigger := false
var _draw_left := 0
var opponents: Array[Hurtbox] = []
var recoverable := 0.0
var _loss_rate := 0.0
var _stun := 0
var _protection := 0
var _roll_request := 0
var _grace_left := 0.0
var _buffer_left := 0.0
var _roll_left := 0.0
var _cooldown_left := 0.0
var _drop_until_y := -INF
var _air_used: Array[int] = []
var _air_left := 0
var _air_speed := 0.0


func _ready() -> void:
	health.damaged.connect(_on_damaged)


func _unhandled_input(event: InputEvent) -> void:
	if health.hp <= 0 or _stun:
		return
	if event.is_action_pressed(&"switch_weapon"):
		_wanted_rifle = not _wanted_rifle
		_trigger = false
		if not _wanted_rifle:
			rifle.interrupt()
		elif ranged:
			saber.cancel(false)
	elif event.is_action_pressed(&"reload") and _wanted_rifle:
		rifle.request_reload()
	elif event.is_action_pressed(&"attack"):
		if _wanted_rifle:
			_trigger = true
			rifle.request_fire()
		else:
			saber.request()


func release_trigger() -> void:
	# 只从未被菜单消费过的按下事件开始连射。
	_trigger = false


func draw_progress() -> float:
	return 1.0 - float(_draw_left) / DRAW_FRAMES if _draw_left else -1.0


func _switch_weapon() -> void:
	_draw_left = maxi(0, _draw_left - 1)
	if ranged == _wanted_rifle or saber.locked():
		return
	if not ranged:
		saber.cancel(false)
	ranged = _wanted_rifle
	_draw_left = DRAW_FRAMES
	weapon_changed.emit()


func is_rolling() -> bool:
	return _roll_left > 0.0


func set_reduced_fx(enabled: bool) -> void:
	_visual.reduced_fx = enabled
	_visual.queue_redraw()


func is_invulnerable() -> bool:
	return _protection > 0 or (is_rolling() and movement.roll_duration - _roll_left < movement.invulnerability)


func roll_readiness() -> float:
	return 1.0 - _cooldown_left / movement.roll_cooldown


func _physics_process(delta: float) -> void:
	if health.hp <= 0:
		return
	if Input.is_action_just_pressed(&"roll") and _stun == 0:
		_roll_request = 7
	if health.stopped():
		return
	_protection = maxi(0, _protection - 1)
	_stun = maxi(0, _stun - 1)
	recoverable = maxf(0, recoverable - _loss_rate)
	saber.advance()
	_switch_weapon()
	_roll_left = _tick(_roll_left, delta)
	_cooldown_left = _tick(_cooldown_left, delta)
	_buffer_left = _tick(_buffer_left, delta)
	_grace_left = movement.coyote_time if is_on_floor() else _tick(_grace_left, delta)

	if _drop_until_y != -INF and (global_position.y >= _drop_until_y or is_on_floor()):
		set_collision_mask_value(PLATFORM_LAYER, true)
		_drop_until_y = -INF

	var direction := Input.get_axis(&"move_left", &"move_right")
	if not is_rolling() and not _stun:
		var can_roll := _roll_request > 0 and is_on_floor() and _cooldown_left == 0.0 and not saber.locked()
		if (not saber.move or can_roll) and not is_zero_approx(direction):
			facing = int(signf(direction))
		if can_roll:
			saber.cancel(true)
			rifle.interrupt()
			_roll_request = 0
			_roll_left = movement.roll_duration
			_cooldown_left = movement.roll_cooldown
			_buffer_left = 0.0
	_roll_request = maxi(0, _roll_request - 1)
	health.invulnerable = is_invulnerable()
	saber.try_start(not ranged and not _draw_left and not is_rolling() and _stun == 0)
	if saber.move and saber.frame == saber.move.windup - 3:
		winding_up.emit(saber.strike)

	# 先确认这帧是否开火，再移动到实际射击位置。换弹和空按不会触发滞空。
	var shoot := _advance_rifle()
	_update_horizontal(direction, delta)
	_update_jump(delta, shoot)
	_limit_approach(delta)
	move_and_slide()
	if ranged:
		_aim_rifle(shoot)
	_attack()
	_present(delta)


func _advance_rifle() -> bool:
	var ready := ranged and not is_rolling() and _stun == 0 and _draw_left == 0
	_trigger = _trigger and Input.is_action_pressed(&"attack")
	if _wanted_rifle and not ranged:
		# 光剑判定段暂缓切换，保留玩家紧跟 Q 点下的第一枪。
		return false
	return rifle.advance(ready, _trigger)


func _aim_rifle(shoot: bool) -> void:
	var origin := global_position + Ballistics.SHOULDER
	rifle.aim = Ballistics.assist(get_world_2d().direct_space_state, origin, facing, opponents)
	if shoot:
		var axis := Vector2(facing * cos(rifle.aim), sin(rifle.aim))
		var shot := Ballistics.fire(health, origin, axis, Rifle.DAMAGE)
		if shot.damage > 0:
			_rally(3)
		fired.emit(shot)


func _attack() -> void:
	if not saber.locked():
		return
	if saber.frame == saber.move.windup:
		saber.commit()
		blade.begin(saber.move, facing)
	if blade.scan(health, saber.swept_reach()) > 0:
		_rally(8)


func _rally(limit: int) -> void:
	if recoverable >= 1.0:
		var gain := mini(limit, floori(recoverable))
		health.hp += gain
		recoverable -= gain
		rallied.emit(gain)


func _on_damaged(amount: int, direction: int, _heavy: bool, _bullet: bool) -> void:
	saber.cancel(false)
	rifle.interrupt()
	_wanted_rifle = ranged
	_draw_left = 0
	_roll_left = 0.0
	_buffer_left = 0.0
	_roll_request = 0
	_protection = PROTECTION_FRAMES
	health.invulnerable = true
	_stun = STUN_FRAMES
	velocity.x = direction * 165.0
	recoverable = amount * 0.6 if health.hp > 0 else 0.0
	_loss_rate = recoverable / RALLY_FRAMES
	_present(0.0)


func _present(delta: float) -> void:
	var roll_progress := 1.0 - _roll_left / movement.roll_duration if is_rolling() else -1.0
	var progress := saber.move.progress(saber.frame) if saber.move else 0.0
	var hurt := float(_stun) / STUN_FRAMES if health.hp > 0 else 0.0
	_visual.present_weapon(ranged, rifle.aim, rifle.recoil(), rifle.reload_progress(), draw_progress())
	_visual.present(velocity, is_on_floor(), facing, roll_progress, delta,
			saber.strike, progress, hurt, health.hp == 0, _protection > 0, saber.linking())


func _limit_approach(delta: float) -> void:
	# 同层对手挡住步行和进刀。只限制迎面位移，不让角色踩在敌人头上。
	if is_rolling() or not is_on_floor() or velocity.y < 0:
		return
	for other in opponents:
		if other.hp == 0:
			continue
		var gap := other.global_position - health.global_position
		if absf(gap.y) < 20.0 and gap.x * velocity.x > 0:
			var room := maxf(0.0, absf(gap.x) - 20.0)
			velocity.x = signf(velocity.x) * minf(absf(velocity.x), room / delta)


func _update_horizontal(direction: float, delta: float) -> void:
	if _stun:
		velocity.x = move_toward(velocity.x, 0, 800.0 * delta)
		return
	if is_rolling():
		velocity.x = facing * movement.roll_speed
		return
	if saber.move and is_on_floor():
		# 蹬地的冲量集中在劈中前后，收势时脚下刹住。总进刀距离不变。
		velocity.x = 0.0
		if saber.locked():
			var u := float(saber.frame - saber.move.windup) / saber.move.active
			var remaining := 1.0 - u
			var next := maxf(0.0, remaining - 1.0 / saber.move.active)
			velocity.x = facing * saber.move.advance * (remaining * remaining - next * next) / delta
		return
	var braking := is_zero_approx(direction) or direction * velocity.x < 0.0
	var rate := movement.braking if braking else movement.acceleration
	velocity.x = clampf(velocity.x, -movement.speed, movement.speed)
	velocity.x = move_toward(velocity.x, direction * movement.speed, rate * delta)


func _air_hold(shoot: bool) -> bool:
	if _air_left > 0:
		_air_left -= 1
		if _air_left > 0 and not _draw_left and not _stun:
			return true
		# 只暂停竖直位移。恢复原速度，出手不会吞掉起跳高度，也不能重置下落速度。
		velocity.y = _air_speed
		_air_left = 0
	if _drop_until_y != -INF or not (shoot or (saber.move and saber.frame == 0)):
		return false
	var action := 0 if shoot else saber.strike
	if action in _air_used:
		return false
	_air_used.append(action)
	_air_left = AIR_HOLD_FRAMES[action]
	_air_speed = velocity.y
	velocity.y = 0.0
	return true


func _update_jump(delta: float, shoot: bool) -> void:
	if is_on_floor():
		_air_used.clear()
		_air_left = 0
	var pressed := Input.is_action_just_pressed(&"jump") and not _stun
	if pressed:
		_buffer_left = movement.jump_buffer
	var free := not is_rolling() and not _stun and not saber.move
	if free and (pressed or _buffer_left > 0.0) and (is_on_floor() or _grace_left > 0.0):
		_buffer_left = 0.0
		_grace_left = 0.0
		_air_left = 0
		if Input.is_action_pressed(&"move_down") and _on_platform():
			# 只忽略木台，实地和侧墙始终阻挡玩家。
			set_collision_mask_value(PLATFORM_LAYER, false)
			_drop_until_y = global_position.y + 10.0
			velocity.y = 80.0
		else:
			velocity.y = -movement.jump_speed
	elif not is_on_floor() and _air_hold(shoot):
		return

	if not Input.is_action_pressed(&"jump"):
		velocity.y = maxf(velocity.y, -movement.short_jump_speed)
	velocity.y = minf(velocity.y + movement.gravity * delta, movement.max_fall_speed)


func _on_platform() -> bool:
	if not is_on_floor():
		return false
	for index in get_slide_collision_count():
		var contact := get_slide_collision(index)
		if contact.get_normal().dot(Vector2.UP) > 0.7:
			var body := contact.get_collider() as CollisionObject2D
			return body != null and body.get_collision_layer_value(PLATFORM_LAYER)
	return false


func _tick(remaining: float, delta: float) -> float:
	# 容忍定长步长的浮点余数，避免 0.25 秒翻滚偶尔多走一帧。
	return 0.0 if remaining <= delta + 0.000001 else remaining - delta

extends SceneTree
## Godot --headless --path game --script res://tests/combat_test.gd
## 验证近战的基础规则：单段挥击只扣一次血、正常/霸体/无敌三种受击状态、翻滚穿敌与可重复命中。

const Player = preload("res://actors/player/player.gd")
const Guard = preload("res://actors/enemies/guard.gd")
const PLAYER_SCENE := preload("res://actors/player/player.tscn")
const GUARD_SCENE := preload("res://actors/enemies/guard.tscn")

const FLOOR_Y := 280.0

var _checks := 0
var _failures := 0
var _player: Player
var _guard: Guard


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_surface()
	await _test_single_swing_and_combo()
	await _test_hyper_armor_and_heavy_interrupt()
	await _test_invulnerability_and_roll_through()
	await _test_guard_hit_and_repeat()
	print("Combat checks: %d, failures: %d" % [_checks, _failures])
	quit(1 if _failures else 0)


func _surface() -> void:
	var body := StaticBody2D.new()
	body.position = Vector2(400, 330)
	body.collision_layer = 1
	var shape := RectangleShape2D.new()
	shape.size = Vector2(1600, 100)
	var collider := CollisionShape2D.new()
	collider.shape = shape
	body.add_child(collider)
	root.add_child(body)


func _spawn(player_x: float, guard_x: float, guard_active := true) -> void:
	if is_instance_valid(_player):
		_player.free()
	if is_instance_valid(_guard):
		_guard.free()
	_player = PLAYER_SCENE.instantiate()
	_player.position = Vector2(player_x, FLOOR_Y)
	root.add_child(_player)
	_guard = GUARD_SCENE.instantiate()
	_guard.position = Vector2(guard_x, FLOOR_Y)
	root.add_child(_guard)
	_guard.watch(_player, Rect2i(-400, 280, 1600, 100))
	_guard.set_physics_process(guard_active)
	_player.opponents.append(_guard.health)
	await _steps(2)


func _steps(count: int) -> void:
	for step in count:
		await physics_frame


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(code: Key) -> void:
	_key(code, true)
	await _steps(2)
	_key(code, false)
	await _steps(2)


func _check(ok: bool, message: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		push_error(message)


func _await_active() -> void:
	for step in 40:
		await physics_frame
		if _player.saber.locked():
			return


func _test_single_swing_and_combo() -> void:
	await _spawn(500, 544, false)
	_check(_guard.health.hp == 100, "Guard starts at full health")

	await _tap(KEY_J)
	await _await_active()
	_check(_player.saber.strike == 1, "First cut is strike 1")
	var first := _guard.health.hp
	_check(first == 76, "First cut deals 24 damage, got %d" % first)
	_check(_guard.state == &"stunned", "Normal hit stuns the guard")
	await _steps(12)
	_check(_guard.health.hp == first, "Same swing must not damage twice")

	for expected in [26, 50]:
		for step in 70:
			await physics_frame
			if _player.saber.move == null:
				break
		await _tap(KEY_J)
		await _await_active()
		var loss := first - _guard.health.hp
		_check(loss == expected, "Combo deal %d damage, got %d" % [expected, loss])
		first = _guard.health.hp
	_check(_guard.health.hp == 0 and _guard.state == &"dead", "Third cut defeats the guard")


func _test_hyper_armor_and_heavy_interrupt() -> void:
	await _spawn(500, 544, false)
	_guard.state = &"windup"
	_guard.frame = 0
	var left := _guard.position.x

	await _tap(KEY_J)
	await _await_active()
	_check(_guard.health.hp == 76, "Light cut still damages hyper armor")
	_check(_guard.state == &"windup", "Light cut cannot stagger windup")
	_check(_guard.position.x == left, "Light cut cannot recoil hyper armor")

	await _steps(45)
	_player.saber.combo = 2
	await _tap(KEY_J)
	await _await_active()
	_check(_player.saber.strike == 3, "Combo slot 3 is the heavy cut")
	_check(_guard.health.hp == 26, "Heavy cut deals 50 damage")
	_check(_guard.state == &"stunned", "Heavy cut interrupts windup")
	_check(_guard._recoil > 0.0, "Heavy cut recoils the guard")


func _test_invulnerability_and_roll_through() -> void:
	await _spawn(500, 545)
	# 直接查询无敌受击区，排除位置误差。
	_player.health.invulnerable = true
	_check(_player.health.receive(25, -1, true) == 0 and _player.health.hp == 100,
			"Invulnerable hurtbox ignores damage")
	_player.health.invulnerable = false

	for step in 90:
		await physics_frame
		if _guard.state == &"windup" and _guard.frame >= _guard.cleave.windup - 4:
			break
	_check(_guard.state == &"windup", "Guard must telegraph before swinging")

	_key(KEY_D, true)
	_key(KEY_SHIFT, true)
	await _steps(3)
	_key(KEY_SHIFT, false)
	_check(_player.is_rolling() and _player.is_invulnerable(), "Roll grants invulnerability")
	await _steps(10)
	_check(_guard.state == &"swing" or _guard.state == &"recover", "Guard swing should have fired")
	_check(_player.health.hp == 100, "Roll invulnerability avoids the guard swing")
	_check(_player.position.x > _guard.position.x, "Roll passes through the guard")
	_key(KEY_D, false)
	await _steps(15)
	_check(not _player.is_rolling(), "Roll ends after 0.25 seconds")


func _test_guard_hit_and_repeat() -> void:
	await _spawn(500, 545)
	for step in 120:
		await physics_frame
		if _player.health.hp < 100:
			break
	_check(_player.health.hp == 75, "Guard swing deals 25 damage, got %d" % _player.health.hp)
	_check(_player.is_invulnerable(), "Damage grants brief protection")
	_check(_player._stun > 0, "Damage stuns the player")
	var hit := _player.health.hp
	await _steps(8)
	_check(_player.health.hp == hit, "Same guard swing must not damage twice")

	await _steps(80)
	_check(not _player.is_invulnerable() and _player._stun == 0, "Protection and stun expire")
	_player.position = Vector2(500, FLOOR_Y)
	_player.velocity = Vector2.ZERO
	_guard.position = Vector2(545, FLOOR_Y)
	_guard.state = &"windup"
	_guard.frame = 0
	for step in 90:
		await physics_frame
		if _player.health.hp < hit:
			break
	_check(_player.health.hp == 50, "A new swing can hit after protection, got %d" % _player.health.hp)






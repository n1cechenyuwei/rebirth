extends SceneTree
## Godot --headless --path game --script res://tests/movement_test.gd

const Player = preload("res://actors/player/player.gd")
const PLAYER_SCENE := preload("res://actors/player/player.tscn")

var _player: Player
var _checks := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_surface(Vector2(0, 10), Vector2(640, 20))
	_surface(Vector2(-270, -100), Vector2(20, 200))
	_surface(Vector2(128, -52), Vector2(100, 8), true)
	await _test_turn_and_stop()
	await _test_jump_height()
	await _test_jump_windows()
	await _test_platform()
	await _test_roll()
	await _test_air_slashes()
	await _test_air_rifle()
	await _test_air_interrupts()
	print("Movement checks: ", _checks, ", failures: ", _failures)
	quit(1 if _failures else 0)


func _surface(center: Vector2, dimensions: Vector2, platform := false) -> void:
	var body := StaticBody2D.new()
	body.position = center
	body.collision_layer = 4 if platform else 1
	var shape := RectangleShape2D.new()
	shape.size = dimensions
	var collider := CollisionShape2D.new()
	collider.shape = shape
	collider.one_way_collision = platform
	body.add_child(collider)
	root.add_child(body)


func _spawn(at: Vector2) -> void:
	if is_instance_valid(_player):
		_player.free()
	_player = PLAYER_SCENE.instantiate()
	_player.position = at
	root.add_child(_player)
	await _steps(2)


func _steps(count: int) -> void:
	for step in count:
		await physics_frame


func _tap(action: StringName) -> void:
	# 在 physics_frame 回调中模拟按键，下一物理步才产生 just_pressed。
	Input.action_press(action)
	await _steps(2)
	Input.action_release(action)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		push_error(message)


func _test_turn_and_stop() -> void:
	await _spawn(Vector2.ZERO)
	Input.action_press(&"move_right")
	await _steps(10)
	_check(_player.velocity.x == _player.movement.speed, "Reach run speed")
	Input.action_release(&"move_right")
	Input.action_press(&"move_left")
	await _steps(10)
	_check(_player.facing == -1 and _player.velocity.x < 0, "Turn left from a run")
	Input.action_release(&"move_left")
	var release_x := _player.position.x
	await _steps(5)
	_check(_player.velocity.x == 0 and release_x - _player.position.x <= 6, "Stop in 6 px")


func _test_jump_height() -> void:
	await _spawn(Vector2.ZERO)
	Input.action_press(&"jump")
	await _steps(19)
	_check(absf(_player.position.y + 84.0) < 1.0, "Full jump height")
	Input.action_release(&"jump")
	Input.action_press(&"jump")
	await _steps(2)
	_check(_player.velocity.y > 0.0, "Air jump must not fire")
	Input.action_release(&"jump")
	await _steps(21)
	_check(_player.is_on_floor(), "Expired buffer fired on landing")
	await _tap(&"jump")
	await _steps(10)
	_check(_player.position.y < -20 and _player.position.y > -45, "Short jump height")


func _test_jump_windows() -> void:
	await _spawn(Vector2(304, 0))
	Input.action_press(&"move_right")
	for step in 16:
		await physics_frame
		if not _player.is_on_floor():
			break
	Input.action_release(&"move_right")
	await _steps(2)
	_check(not _player.is_on_floor(), "Edge fixture must be airborne")
	await _tap(&"jump")
	_check(_player.velocity.y < 0, "Edge grace missed the jump")

	await _spawn(Vector2(0, -88))
	for step in 25:
		await physics_frame
		if _player.position.y >= -17:
			break
	_check(not _player.is_on_floor(), "Buffer fixture must still be falling")
	Input.action_press(&"jump")
	await _steps(5)
	_check(_player.velocity.y < 0, "Buffered jump missed landing")
	Input.action_release(&"jump")


func _test_platform() -> void:
	await _spawn(Vector2(128, 0))
	Input.action_press(&"jump")
	await _steps(36)
	Input.action_release(&"jump")
	_check(_player.is_on_floor() and absf(_player.position.y + 56) < 1, "Land on platform")
	Input.action_press(&"move_down")
	await _tap(&"jump")
	Input.action_release(&"move_down")
	await _steps(20)
	_check(_player.is_on_floor() and absf(_player.position.y) < 1, "Drop to solid floor")
	_check(_player.collision_mask == 5, "Restore platform collision after dropping")


func _test_roll() -> void:
	await _spawn(Vector2(-150, 0))
	await _tap(&"roll")
	_check(_player.is_invulnerable(), "Roll start should grant invulnerability")
	await _steps(14)
	_check(_player.is_rolling() and not _player.is_invulnerable(), "Vulnerable roll recovery")
	_check(absf(_player.position.x + 60) < 1, "Travel 90 pixels in 15 ticks")
	await _tap(&"roll")
	_check(not _player.is_rolling() and _player.roll_readiness() < 1, "Respect cooldown")
	await _steps(24)
	_check(_player.roll_readiness() == 1, "Cooldown should expire")

	await _spawn(Vector2(-210, 0))
	Input.action_press(&"move_left")
	Input.action_press(&"roll")
	await _steps(12)
	Input.action_release(&"roll")
	Input.action_release(&"move_left")
	_check(_player.is_on_wall() and _player.position.x > -252, "Roll cannot pass a wall")

	await _spawn(Vector2.ZERO)
	_check(not _player.is_rolling() and _player.roll_readiness() == 1, "Fresh player cooldown")
	_check(_player.facing == 1 and _player.velocity == Vector2.ZERO, "Fresh player movement")


# 攻击和切枪通过未被界面消耗的真实按下事件触发，移动仍由 InputMap 读取。
func _input_action(action: StringName, down: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _press_once(action: StringName) -> void:
	_input_action(action, true)
	_input_action(action, false)


func _test_air_slashes() -> void:
	await _spawn(Vector2(-120, 0))
	Input.action_press(&"jump")
	await _steps(10)
	var rising := _player.velocity.y
	var at := _player.position
	Input.action_press(&"move_right")
	_press_once(&"attack")
	await _steps(6)
	Input.action_release(&"move_right")
	_check(_player.position.y == at.y and _player.velocity.y == 0, "Rising slash suspends vertical movement")
	_check(_player.position.x > at.x and _player.saber.locked(), "Horizontal steering and sword frames keep advancing")
	await _steps(1)
	var next := rising + _player.movement.gravity / 60.0
	_check(is_equal_approx(_player.velocity.y, next), "Release preserves upward momentum")
	await _steps(7)
	_press_once(&"attack")
	var high := _player.position.y
	await _steps(6)
	_check(_player.saber.strike == 2 and _player.position.y == high, "Second cut has its own hold")
	await _steps(8)
	Input.action_release(&"jump")
	var fall := _player.position.y
	_check(_player.velocity.y > 0, "Last strike starts during descent")
	_press_once(&"attack")
	await _steps(8)
	_check(_player.position.y == fall and _player.saber.strike == 3, "Eight-frame airborne finisher")
	await _steps(1)
	_check(_player.position.y > fall, "Finisher releases into descent")
	await _steps(24)
	_check(_player.is_on_floor(), "Combo cannot prevent landing")


func _test_air_rifle() -> void:
	await _spawn(Vector2.ZERO)
	_press_once(&"switch_weapon")
	await _steps(8)
	Input.action_press(&"jump")
	await _steps(12)
	var y := _player.position.y
	_input_action(&"attack", true)
	await _steps(5)
	_check(_player.position.y == y and _player.rifle.ammo == 11, "First shot holds for five frames")
	await _steps(5)
	_check(_player.position.y < y and _player.velocity.y < 0 and _player.rifle.ammo == 10,
			"Second shot keeps its cadence without another hold")
	Input.action_release(&"jump")
	await _steps(26)
	_input_action(&"attack", false)
	_check(_player.is_on_floor(), "Sustained fire cannot keep the player airborne")
	Input.action_press(&"jump")
	await _steps(11)
	Input.action_release(&"jump")
	y = _player.position.y
	_press_once(&"attack")
	await _steps(3)
	_check(_player.position.y == y, "Landing restores the first-shot hold")
	_press_once(&"switch_weapon")
	await _steps(1)
	_check(not _player.ranged and _player.position.y < y, "Switching clears active suspension")
	await _steps(7)
	_press_once(&"switch_weapon")
	await _steps(7)
	y = _player.position.y
	_press_once(&"attack")
	await _steps(1)
	_check(_player.ranged and _player.position.y > y and _player.velocity.y > 0,
			"Swapping back does not refresh hold until landing")


func _test_air_interrupts() -> void:
	await _spawn(Vector2(0, -88))
	await _steps(5)
	_press_once(&"attack")
	await _steps(1)
	var held := _player.position.y
	_player.health.receive(16, 1, false, true)
	await _steps(3)
	_check(not _player.saber.move and _player.position.y > held, "Damage releases the falling player")
	await _spawn(Vector2(128, -56))
	Input.action_press(&"move_down")
	await _tap(&"jump")
	Input.action_release(&"move_down")
	_press_once(&"attack")
	var dropped := _player.position.y
	await _steps(3)
	_check(_player.position.y > dropped, "Swing cannot trap the player inside a one-way platform")
	await _steps(20)
	_check(_player.is_on_floor() and _player.collision_mask == 5, "Drop restores one-way collisions")
	await _spawn(Vector2.ZERO)
	_press_once(&"switch_weapon")
	await _steps(9)
	_press_once(&"attack")
	await _steps(10)
	_press_once(&"reload")
	Input.action_press(&"jump")
	await _steps(10)
	Input.action_release(&"jump")
	var rising := _player.position.y
	_press_once(&"attack")
	await _steps(3)
	_check(_player.rifle.reload_progress() > 0 and _player.position.y < rising and _player.rifle.ammo == 11,
			"Pressing fire during a reload cannot cause an air hold")

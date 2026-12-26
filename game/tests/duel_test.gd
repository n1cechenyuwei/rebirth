extends SceneTree
## Godot --headless --path game --script res://tests/duel_test.gd
## 用真实按键走一遍「两刀 → 翻滚绕背 → 第三刀」，再验证重开不残留战斗状态。

const Practice = preload("res://main/main.gd")
const MAIN := "res://main/main.tscn"

var _game: Practice
var _checks := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		push_error(message)


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _mouse(down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = Vector2(32, 52)
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _steps(count: int) -> void:
	for step in count:
		await physics_frame


func _tap(code: Key) -> void:
	_key(code, true)
	await _steps(2)
	_key(code, false)
	await _steps(2)


func _run() -> void:
	change_scene_to_file(MAIN)
	await scene_changed
	_game = current_scene
	var p := _game.player
	var e := _game.guards[0]
	var spawn := p.position
	var start := -1
	for i in 310:
		await physics_frame
		if i == 6:
			_key(KEY_D, true)
		if i == 42:
			_key(KEY_SPACE, true)
		if i == 65:
			_key(KEY_SPACE, false)
		if start == -1 and e.state == &"windup":
			start = i
			_key(KEY_D, false)
			_mouse(true)
		if start != -1:
			match i - start:
				2: _mouse(false)
				16: _key(KEY_J, true)
				17: _key(KEY_J, false)
				34: _key(KEY_SHIFT, true)
				36: _key(KEY_SHIFT, false)
				48:
					_key(KEY_A, true)
					_key(KEY_J, true)
				51: _key(KEY_J, false)
				65: _key(KEY_A, false)
		if start != -1 and i - start == 100:
			break
	_key(KEY_D, false)
	_key(KEY_A, false)
	_key(KEY_SPACE, false)
	_key(KEY_SHIFT, false)

	_check(start != -1, "Guard should raise its weapon when approached")
	_check(e.health.hp == 0 and _game.defeated == 1, "Two cuts, roll through and third cut must win the duel")
	_check(p.health.hp == 100, "Roll must avoid the guard swing, hp %d" % p.health.hp)
	_check(p.position.x > e.position.x, "Player must end behind the guard")
	_check(p.saber.combo == 3, "Combo must survive the roll")

	await _tap(KEY_F2)
	await _steps(3)
	_game = current_scene
	_check(_game.player.position.is_equal_approx(spawn), "Retry returns to spawn")
	_check(_game.player.health.hp == 100, "Retry restores player health")
	_check(_game.player.saber.combo == 0 and not _game.player.is_rolling(), "Retry clears player combat state")
	_check(_game.defeated == 0 and _game.guards.size() == 2, "Retry restores both guards")
	for guard in _game.guards:
		_check(guard.health.hp == guard.health.maximum and guard.state == &"idle",
				"Retry clears guard health and state")
	_check(not paused and _game.phase == Practice.Phase.PLAYING, "Retry resumes play")
	print("Duel checks: %d, failures: %d" % [_checks, _failures])
	quit(1 if _failures else 0)

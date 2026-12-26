extends SceneTree
## Drive the real InputMap through the full room without teleporting the player.

const Practice = preload("res://main/main.gd")
const MAIN := "res://main/main.tscn"
var _checks := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		push_error(message)


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _steps(count: int) -> void:
	for i in count:
		await physics_frame


func _tap(code: Key) -> void:
	_key(code, true)
	await _steps(2)
	_key(code, false)
	await _steps(2)


func _run() -> void:
	change_scene_to_file(MAIN)
	await scene_changed
	await _steps(3)
	var game: Practice = current_scene
	_check(game.player.is_on_floor(), "Player did not spawn on the bridge")
	var spawn := game.player.position
	await _tap(KEY_ESCAPE)
	_check(paused and game.phase == Practice.Phase.PAUSED, "Esc must pause")
	_key(KEY_D, true)
	await _steps(10)
	_key(KEY_D, false)
	_check(game.player.position == spawn, "Movement leaked through pause")
	await _tap(KEY_ESCAPE)
	_check(not paused and game.phase == Practice.Phase.PLAYING, "Esc must resume")
	await _tap(KEY_SHIFT)
	_check(game.player.is_rolling(), "Shift must roll")
	# Restart in the middle of a roll, from pause, and from normal play.
	for i in 3:
		if i == 1:
			await _tap(KEY_ESCAPE)
		var old_player: WeakRef = weakref(game.player)
		await _tap(KEY_F2)
		await _steps(2)
		game = current_scene
		_check(old_player.get_ref() == null, "Old player persisted after restart")
		_check(not paused and game.player.position.is_equal_approx(spawn), "Retry at spawn")
		_check(not game.player.is_rolling() and game.player.roll_readiness() == 1.0, "Retry cooldown")
		_check(game.camera.position == Vector2.ZERO, "Retry camera")
	await _cross_room(game)
	if game.phase == Practice.Phase.FINISHED:
		await _tap(KEY_ENTER)
		_check(current_scene != null and not paused and current_scene.player.position.is_equal_approx(spawn),
				"Confirming the result must create a fresh room")
	print("Practice checks: %d, failures: %d" % [_checks, _failures])
	quit(1 if _failures else 0)


func _cross_room(game: Practice) -> void:
	var takeoffs := [190, 350, 584, 718, 910, 1050, 1200, 1350]
	var jump_at := 0
	var held := 0
	var landed_high := false
	_key(KEY_D, true)
	for i in 600:
		await physics_frame
		if game.phase == Practice.Phase.FINISHED:
			break
		var feet := game.player.position
		if held > 0:
			held -= 1
			if held == 0:
				_key(KEY_SPACE, false)
		if game.player.is_on_floor():
			if feet.y < 169 and feet.x < 600:
				landed_high = true
			if jump_at < takeoffs.size() and feet.x >= takeoffs[jump_at] and held == 0:
				_key(KEY_SPACE, true)
				held = 21
				jump_at += 1
	_key(KEY_SPACE, false)
	_key(KEY_D, false)
	_check(landed_high, "Could not reach the first upper platform")
	_check(paused and game.phase == Practice.Phase.FINISHED,
			"Could not finish by keyboard. Last position %s, jumps %d" % [game.player.position, jump_at])
	_check(game.camera.position.x == game.bridge.width - 640, "Camera must stop at east edge")

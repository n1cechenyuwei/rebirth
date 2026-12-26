extends SceneTree
## 用真实场景、输入和物理碰撞验证双武器，不用鼠标位置给枪指定目标。
const Practice = preload("res://main/main.gd")
const Player = preload("res://actors/player/player.gd")
const Rifle = preload("res://combat/rifle.gd")
const Ballistics = preload("res://combat/ballistics.gd")
const MAIN := "res://main/main.tscn"

var game: Practice
var player: Player
var shots: Array[Ballistics.Shot] = []
var times: Array[int] = []
var _checks := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		push_error(message)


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


func _mouse(down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = Vector2(4, 30)
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(code: Key, steps := 3) -> void:
	_key(code, true)
	await _steps(1)
	_key(code, false)
	await _steps(steps - 1)


func _watch() -> void:
	game = current_scene
	player = game.player
	shots.clear()
	times.clear()
	player.fired.connect(func(shot: Ballistics.Shot) -> void:
		shots.append(shot)
		times.append(Engine.get_physics_frames())
	)


func _scene(at: Vector2) -> void:
	change_scene_to_file(MAIN)
	await scene_changed
	_watch()
	player.position = at
	await _steps(3)


func _run() -> void:
	await _fire_and_reload()
	await _interruptions()
	await _switch_combo()
	await _high_ground()
	await _enemy_and_retry()
	await _held_through_empty()
	await _mobile_and_melee()
	print("Ranged checks: %d, failures: %d" % [_checks, _failures])
	quit(1 if _failures else 0)


func _fire_and_reload() -> void:
	await _scene(Vector2(96, 280))
	var gun := player.rifle
	_check(not player.ranged and gun.ammo == Rifle.CAPACITY, "Start with blade and loaded rifle")
	await _tap(KEY_R)
	_check(gun.reload_progress() < 0, "R with sword has no effect")
	_key(KEY_Q, true)
	_mouse(true)
	await _steps(1)
	_key(KEY_Q, false)
	_mouse(false)
	_check(player.ranged and shots.is_empty() and player.draw_progress() >= 0, "Draw before firing")
	await _steps(9)
	_check(shots.size() == 1 and gun.ammo == 11, "Quick tap during draw must fire exactly once")
	if not shots.is_empty():
		_check(shots[0].axis == Vector2.RIGHT, "Mouse at left cannot reverse the shot")
		_check(shots[0].stone and absf(shots[0].end.x - 244.0) < 0.1, "Stone step stops the ray")
	await _steps(8)
	_key(KEY_J, true)
	await _steps((Rifle.CAPACITY - 1) * Rifle.INTERVAL + 1)
	_key(KEY_J, false)
	_check(shots.size() == 12 and gun.ammo == 0, "Empty magazine cannot fire a thirteenth shot")
	var even := true
	for i in range(2, times.size()):
		even = even and times[i] - times[i-1] == Rifle.INTERVAL
	_check(even, "Sustained fire has a fixed cadence")
	await _steps(12)
	_check(gun.reload_progress() > 0.0 and gun.ammo == 0, "Empty magazine auto reloads")
	await _tap(KEY_ESCAPE)
	var frozen := gun.reload_progress()
	await _steps(25)
	_check(paused and gun.reload_progress() == frozen and gun.ammo == 0, "Pause freezes reload")
	await _tap(KEY_ESCAPE)
	await _steps(Rifle.RELOAD)
	_check(gun.reload_progress() < 0 and gun.ammo == Rifle.CAPACITY, "Auto reload completes")
	await _tap(KEY_R)
	_check(gun.reload_progress() < 0, "R cannot reload a full rifle")
	_key(KEY_A, true)
	await _steps(3)
	_mouse(true)
	await _steps(2)
	_mouse(false)
	_key(KEY_A, false)
	_check(shots.size() == 13 and shots.back().axis.x < 0, "Facing left fires left while moving")
	_check(game.guards[0].health.hp == 100, "Stone cover prevents damage")


func _interruptions() -> void:
	await _scene(Vector2(96, 280))
	var gun := player.rifle
	await _tap(KEY_Q, 9)
	await _tap(KEY_J, 9)
	await _tap(KEY_R, 22)
	_check(gun.reload_progress() > 0.3 and gun.ammo == 11, "Manual reload is not instant")
	await _tap(KEY_SHIFT)
	_check(player.is_rolling() and gun.reload_progress() < 0, "Rolling interrupts reload")
	await _steps(Rifle.RELOAD)
	_check(gun.ammo == 11, "Interrupted magazine stays partial")
	await _tap(KEY_R, 42)
	await _tap(KEY_Q, 10)
	_check(not player.ranged and gun.reload_progress() < 0, "Switch interrupts even late in reload")
	await _steps(Rifle.RELOAD)
	await _tap(KEY_Q, 9)
	_check(gun.ammo == 11, "Holstered gun cannot gain rounds")
	await _tap(KEY_R, Rifle.RELOAD - 1)
	_check(gun.ammo == 11 and gun.reload_progress() > 0.9, "Wait for the last frame to grant ammo")
	await _steps(3)
	_check(gun.ammo == 12 and gun.reload_progress() < 0, "Manual reload completes")
	_key(KEY_J, true)
	await _steps(12)
	var before := gun.ammo
	await _tap(KEY_SHIFT, 11)
	_check(player.is_rolling() and gun.ammo == before, "No shots during roll even when held")
	await _steps(10)
	_check(gun.ammo < before, "Held fire resumes on leaving roll")
	await _tap(KEY_Q, 9)
	_key(KEY_J, false)
	_check(not player.ranged and not player.saber.move, "Holding trigger cannot leak into a sword swing")
	await _tap(KEY_Q, 9)
	await _tap(KEY_R, 24)
	player.health.receive(16, 1, false, true)
	var remaining := gun.ammo
	await _steps(Rifle.RELOAD)
	_check(gun.ammo == remaining and remaining < 12 and gun.reload_progress() < 0, "Damage interrupts reload")


func _switch_combo() -> void:
	await _scene(Vector2(477, 280))
	var guard := game.guards[0]
	await _tap(KEY_J)
	for i in 12:
		if player.saber.locked():
			break
		await _steps(1)
	_check(player.saber.locked() and guard.health.hp == 76, "First slash connected")
	_key(KEY_Q, true)
	_mouse(true)
	await _steps(1)
	_key(KEY_Q, false)
	_mouse(false)
	_check(not player.ranged and player.saber.locked(), "No cancelling active sword damage")
	await _steps(17)
	_check(player.ranged and shots.size() == 1 and guard.health.hp == 62, "Buffered close range gunshot")
	_check(player.saber.combo == 0 and not player.saber.move, "Switch clears old sword link")
	await _tap(KEY_Q, 2)
	await _tap(KEY_J, 10)
	_check(not player.ranged and player.saber.strike == 1, "Switch back starts a new combo")
	_check(player.rifle.ammo == 11 and guard.health.hp == 38, "Shooting and slashing each apply once")


func _high_ground() -> void:
	await _scene(Vector2(300, 224))
	var guard := game.guards[0]
	await _tap(KEY_Q, 10)
	_check(player.rifle.aim > 0 and player.rifle.aim <= Ballistics.ASSIST, "Small downward correction")
	_mouse(true)
	await _steps(7 * Rifle.INTERVAL + 3)
	_mouse(false)
	_check(shots.size() == 8 and guard.health.hp == 0 and game.defeated == 1, "Eight impacts defeat a guard")
	_check(not shots.is_empty() and shots.back().damage == 2, "Overkill reports actual HP")
	_check(player.rifle.aim == 0.0 and player.health.hp == 100, "Dead guard no longer attracts aim")
	await _scene(Vector2(862, 224))
	await _tap(KEY_Q, 10)
	_check(player.rifle.aim < 0 and player.rifle.aim >= -Ballistics.ASSIST, "Aim up towards sentry")
	_key(KEY_J, true)
	await _steps(4 * Rifle.INTERVAL + 3)
	_key(KEY_J, false)
	_check(shots.size() == 5 and game.sentry.health.hp == 0, "Shots cross one-way wood")
	await _steps(60)
	_check(game.defeated == 1 and player.health.hp == 100, "Dead sentry cannot finish a shot")
	await _scene(Vector2(1014, 280))
	await _tap(KEY_Q, 10)
	await _tap(KEY_J)
	_check(player.rifle.aim == 0.0 and game.sentry.health.hp == 70, "No steep vertical aim assist")
	_check(shots.size() == 1 and shots[0].stone and shots[0].damage == 0, "Cannot shoot through raised platform")


func _enemy_and_retry() -> void:
	await _scene(Vector2(862, 224))
	await _steps(34)
	_check(game.sentry.state == &"windup" and game.sentry.frame >= game.sentry.TRACK, "Visible locked warning")
	var locked := game.sentry.axis
	_key(KEY_SPACE, true)
	await _steps(18)
	_key(KEY_SPACE, false)
	_check(game.sentry.state == &"recover" and locked == game.sentry.axis, "Aim cannot track after lock")
	_check(player.health.hp == 100, "Jumping off the line dodges a locked shot")
	await _scene(Vector2(862, 224))
	await _steps(41)
	await _tap(KEY_SHIFT, 9)
	_check(game.sentry.state == &"recover" and player.health.hp == 100, "Rolling through the shot prevents damage")
	await _scene(Vector2(862, 224))
	await _steps(56)
	_check(player.health.hp == 84 and player.recoverable > 0.0, "Standing in the line takes damage")
	await _steps(15)
	await _tap(KEY_Q, 10)
	await _tap(KEY_J, 4)
	_check(player.health.hp > 84 and game.sentry.health.hp == 56, "Shooting back can rally")
	await _tap(KEY_R, 14)
	_check(player.rifle.reload_progress() > 0.0, "Reload in progress before restart")
	await _tap(KEY_F2, 6)
	_watch()
	_check(not player.ranged and player.rifle.ammo == Rifle.CAPACITY and player.rifle.reload_progress() < 0,
			"Retry restores both slots")
	_check(game.shots._trails.is_empty() and game.sentry.health.hp == 70 and game.defeated == 0,
			"Retry clears bullets and replaces sentry")


func _held_through_empty() -> void:
	await _scene(Vector2(96, 280))
	await _tap(KEY_Q, 8)
	_key(KEY_J, true)
	await _steps((Rifle.CAPACITY - 1) * Rifle.INTERVAL + Rifle.RECOIL_FRAMES + 20)
	_check(player.rifle.ammo == 0 and player.rifle.reload_progress() > 0.2, "Held fire runs dry")
	await _tap(KEY_SHIFT, 10)
	_check(player.rifle.ammo == 0 and player.rifle.reload_progress() < 0, "Roll cancels automatic reload too")
	await _steps(18)
	_check(player.rifle.ammo == 0 and player.rifle.reload_progress() < 0.4, "Automatic reload starts over")
	await _steps(45)
	_check(shots.size() >= 13 and player.rifle.ammo < Rifle.CAPACITY, "Held trigger resumes after automatic reload")
	await _tap(KEY_ESCAPE)
	_key(KEY_J, false)
	var count := shots.size()
	await _tap(KEY_ESCAPE)
	await _steps(12)
	_check(shots.size() == count, "Paused trigger cannot stick on resume")


func _mobile_and_melee() -> void:
	await _scene(Vector2(96, 280))
	await _tap(KEY_Q, 8)
	_key(KEY_D, true)
	_key(KEY_SPACE, true)
	_key(KEY_J, true)
	await _steps(2 * Rifle.INTERVAL + 1)
	_key(KEY_SPACE, false)
	_key(KEY_D, false)
	_check(not player.is_on_floor() and player.position.x > 128 and shots.size() == 3,
			"Rifle can keep firing while running and jumping")
	var before := player.rifle.ammo
	player.health.receive(16, 1, false, true)
	await _steps(9)
	_check(player.rifle.ammo == before, "Stagger suspends the trigger")
	await _steps(9)
	_key(KEY_J, false)
	_check(player.rifle.ammo == before - 1, "Still holding after recovery resumes fire")

	await _scene(Vector2(1030, 168))
	await _tap(KEY_J, 15)
	_check(game.sentry.health.hp == 46 and game.sentry.state == &"stunned", "Melee interrupts tracking")
	await _tap(KEY_J, 18)
	await _tap(KEY_J, 25)
	_check(game.sentry.health.hp == 0 and game.defeated == 1, "Sword can clear the high post")

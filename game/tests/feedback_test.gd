extends SceneTree
## 姿势采样和整房真实按键各测一次，避免只有数值正确、命中帧却还在举剑。
const Practice = preload("res://main/main.gd")
const Forms = preload("res://actors/player/saber_forms.gd")
const Saber = preload("res://combat/saber.gd")
const MAIN := "res://main/main.tscn"
var _checks := 0
var _failures := 0
var _hits: Array[int] = []
var _swings: Array[int] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		push_error(message)


func _run() -> void:
	_test_poses()
	change_scene_to_file(MAIN)
	await scene_changed
	var game: Practice = current_scene
	await _steps(3)
	game.player.winding_up.connect(func(strike: int) -> void: _swings.append(strike))
	game.player.blade.hit.connect(func(_at: Vector2, _direction: int, damage: int) -> void: _hits.append(damage))
	_tap(KEY_J)
	await _steps(8)
	_check(_swings == [1] and _hits.is_empty(), "A miss has wind but no impact")
	_check(game.camera.offset == Vector2.ZERO and game.impacts._hits.is_empty(), "A miss cannot shake or pop damage")
	await _steps(45)
	_check(game.player.saber.combo == 0, "Expired whiff should start a fresh combo")
	await _test_contact(game)
	await _test_settings_and_retry(game)
	print("Feedback checks: %d, failures: %d" % [_checks, _failures])
	quit(1 if _failures else 0)


func _test_poses() -> void:
	var pose := Forms.new()
	var saber := Saber.new()
	for i in Saber.CUTS.size():
		var cut := Saber.CUTS[i]
		var form := i + 1
		var matches := true
		for frame in cut.length():
			var phase := cut.progress(frame) * 3.0
			pose.sample(form, phase)
			var tip := Forms.tip_at(form, phase).round()
			matches = matches and tip == Vector2(pose.edge.x, pose.edge.y) and tip.y < 0
		_check(matches, "Blade and trail must use the same point on cut %d" % form)
		var contact := Forms.tip_at(form, cut.progress(cut.windup) * 3.0)
		_check(is_equal_approx(contact.x, cut.reach) and absf(contact.y + 24) <= 3,
				"First active frame must already reach the torso on cut %d" % form)
		saber.move = cut
		saber.strike = form
		saber.frame = cut.windup + cut.active - 1
		if form != 2:
			_check(saber.swept_reach() < 5, "A returning blade must not hit a distant target")
	_check(Forms.tip_at(1, 0.53).x < -45 and Forms.tip_at(1, 1.83).x < -30,
			"Horizontal sweep begins and ends behind the body")
	_check(Forms.tip_at(1, 0.75).y < -30 and Forms.tip_at(1, 1.52).y > -15,
			"Far and near halves must visibly separate")
	_check(Forms.tip_at(2, 0.77).y < -75 and Forms.tip_at(2, 1.25).y > -3, "Overhead cleave reaches the ground")
	pose.sample(2, 0.55)
	var raised := pose.spine
	pose.sample(2, 1.57)
	_check(pose.spine.y - raised.y >= 10 and pose.spine.z - raised.z >= 20, "Cleave needs a full-body drop")
	_check(Forms.tip_at(3, 0.68).x < -50 and Forms.tip_at(3, 1.42).y < -75
			and Forms.tip_at(3, 1.94).x < -40, "Critical cut must sweep up and over the shoulder")


func _test_contact(game: Practice) -> void:
	var p := game.player
	var e := game.guards[0]
	p.position.x = e.position.x - 50
	await _steps(2)
	_tap(KEY_J)
	for strike in [1, 2, 3]:
		for i in 35:
			await physics_frame
			if _hits.size() >= strike:
				break
		_check(_hits.size() == strike and p.saber.strike == strike, "Expected buffered cut %d" % strike)
		if _hits.size() != strike:
			return
		var hold := 6 if strike == 3 else 3
		_check(p.health.stop_frames == hold and e.health.stop_frames == hold, "Stop starts together")
		_check(p.saber.frame == p.saber.move.windup and game.camera.offset != Vector2.ZERO,
				"Shake and stop must coincide with contact")
		var fx := game.impacts._hits.back() as Practice.ImpactFX.Impact
		_check(fx.strike == strike and absf(fx.at.y - e.health.global_position.y) < 1, "Impact belongs on chest")
		var point := fx.at
		var held := p.saber.frame
		if strike < 3:
			_tap(KEY_J)
		await _steps(hold)
		_check(p.saber.frame == held and p.health.stop_frames == 0 and e.health.stop_frames == 0,
				"Actors hold the contact pose for the configured frames")
		_check(fx.age == hold and fx.at == point, "Sparks move in world coordinates during hit-stop")
	_check(_hits == [24, 26, 50] and e.state == &"dead", "Only one actual loss per strike")
	await _steps(45)
	_check(game.camera.offset == Vector2.ZERO and game.impacts._hits.is_empty(), "Transient effects must clear")


func _test_settings_and_retry(game: Practice) -> void:
	_tap(KEY_ESCAPE)
	await _steps(2)
	for index in [0, 0, 1, 2]:
		game.hud._settings[index].pressed.emit()
	_check(paused and game.sounds.is_muted() and game.impacts.reduced and game.guards[0]._visual._reduced_fx,
			"Pause menu must mute and reduce flashes")
	_tap(KEY_ESCAPE)
	await _steps(2)
	game.camera.kick(-1, 3)
	await _steps(1)
	_check(game.camera.offset == Vector2.ZERO, "Shake off must suppress a critical kick")
	_tap(KEY_F2)
	await _steps(4)
	var retry: Practice = current_scene
	_check(retry.sounds.is_muted() and retry.impacts.reduced and retry.hud._shake_level == 0,
			"Feedback preferences survive retry")
	_check(retry.impacts._hits.is_empty() and retry.camera.offset == Vector2.ZERO, "Retry clears old effects")


func _tap(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()


func _steps(count: int) -> void:
	for i in count:
		await physics_frame

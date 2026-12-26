extends Node

const Bridge = preload("res://rooms/old_bridge.gd")
const Player = preload("res://actors/player/player.gd")
const LookAhead = preload("res://main/look_ahead.gd")
const PracticeHUD = preload("res://ui/practice_hud.gd")
const Guard = preload("res://actors/enemies/guard.gd")
const CombatAudio = preload("res://combat/combat_audio.gd")
const ImpactFX = preload("res://combat/impact_fx.gd")
const Ballistics = preload("res://combat/ballistics.gd")
const ShotFX = preload("res://combat/shot_fx.gd")
const Sentry = preload("res://actors/enemies/sentry.gd")
const SENTRY_SCENE = preload("res://actors/enemies/sentry.tscn")
const GUARD_SCENE = preload("res://actors/enemies/guard.tscn")

enum Phase { PLAYING, PAUSED, FINISHED, DEFEATED, RESTARTING }

@onready var bridge: Bridge = $World/Bridge
@onready var player: Player = $World/Player
@onready var camera: LookAhead = $World/Camera
@onready var hud: PracticeHUD = $UI/HUD

var phase := Phase.PLAYING
var guards: Array[Guard] = []
var sentry: Sentry
var shots := ShotFX.new()
var defeated := 0
var impacts := ImpactFX.new()
var sounds := CombatAudio.new()
static var _reduced_fx := false
static var _shake_level := 2


func _ready() -> void:
	get_window().title = "万兵冢 · 旧城石桥  v%s" % ProjectSettings.get_setting("application/config/version")
	player.position = bridge.spawn.position
	$World.add_child(shots)
	$World.add_child(impacts)
	$World.add_child(sounds)
	player.fired.connect(_on_shot)
	player.weapon_changed.connect(sounds.weapon_swap)
	player.rifle.magazine_out.connect(sounds.reload_start)
	player.rifle.magazine_in.connect(sounds.reload_end)
	player.winding_up.connect(sounds.swing)
	player.blade.hit.connect(_player_hit)
	for spawn in bridge.guard_spawns:
		_spawn_guard(spawn)
	sentry = SENTRY_SCENE.instantiate()
	sentry.position = bridge.sentry_post.position
	bridge.add_child(sentry)
	sentry.target = player.health
	sentry.fired.connect(_on_shot)
	sentry.health.died.connect(_guard_defeated)
	player.opponents.append(sentry.health)
	_apply_feedback_settings(_shake_level, _reduced_fx, sounds.is_muted())
	hud.feedback_changed.connect(_apply_feedback_settings)
	hud.resume_requested.connect(_resume)
	hud.retry_requested.connect(_restart)
	hud.quit_requested.connect(get_tree().quit)
	# Follow after the character has moved in the same tick.
	process_physics_priority = 10


func _spawn_guard(spawn: Vector2i) -> void:
	for stone in bridge.stone:
		if not stone.has_point(spawn) or stone.position.y != spawn.y:
			continue
		var guard: Guard = GUARD_SCENE.instantiate()
		guard.position = spawn
		bridge.add_child(guard)
		guard.watch(player, stone)
		guard.health.died.connect(_guard_defeated)
		guard.blade.swung.connect(func(_heavy: bool) -> void: sounds.swing(0))
		guard.blade.hit.connect(_impact.bind(0))
		player.opponents.append(guard.health)
		guards.append(guard)
		return
	push_error("锈甲卫出生点必须放在石台表面 %s" % spawn)


func _guard_defeated() -> void:
	defeated += 1


func _on_shot(shot: Ballistics.Shot) -> void:
	shots.fire(shot)
	sounds.gunshot(shot.enemy)
	var direction := 1 if shot.axis.x >= 0 else -1
	if not shot.enemy:
		camera.kick(-direction, 4)
	if shot.damage > 0:
		impacts.spawn(shot.end, direction, shot.damage, 0 if shot.enemy else 4)
		sounds.bullet_hit()
		if shot.enemy:
			camera.kick(direction, 0)


func _player_hit(at: Vector2, direction: int, damage: int) -> void:
	_impact(at, direction, damage, player.saber.strike)


func _impact(at: Vector2, direction: int, damage: int, strike: int) -> void:
	impacts.spawn(at, direction, damage, strike)
	sounds.impact(strike)
	camera.kick(direction, strike)


func _apply_feedback_settings(level: int, reduced: bool, muted: bool) -> void:
	_shake_level = level
	_reduced_fx = reduced
	camera.set_strength(float(level) * 0.5)
	impacts.reduced = reduced
	shots.reduced = reduced
	sentry.set_reduced_fx(reduced)
	player.set_reduced_fx(reduced)
	for guard in guards:
		guard.set_reduced_fx(reduced)
	sounds.set_muted(muted)
	hud.set_feedback(level, reduced, muted)


func _physics_process(delta: float) -> void:
	if phase != Phase.PLAYING:
		return
	camera.follow(player.position.x, player.facing, bridge.width, delta)
	bridge.city.set_scroll(camera.position)
	hud.update_roll(player.roll_readiness())
	hud.update_combat(player.health.hp, player.health.maximum, player.recoverable,
			player.saber.combo, defeated, guards.size() + 1)
	hud.update_weapons(player.ranged, player.rifle.ammo, Player.Rifle.CAPACITY,
			player.rifle.reload_progress(), player.draw_progress())
	if player.health.hp == 0:
		phase = Phase.DEFEATED
		get_tree().paused = true
		hud.show_menu(false, true)
	elif player.is_on_floor() and bridge.beacon.reached(player.position):
		phase = Phase.FINISHED
		bridge.beacon.ignite()
		get_tree().paused = true
		hud.show_menu(true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"retry"):
		# reload_current_scene detaches this node immediately.
		get_viewport().set_input_as_handled()
		_restart()
		return
	elif event.is_action_pressed(&"toggle_pause"):
		if phase == Phase.PLAYING:
			_pause()
		elif phase == Phase.PAUSED:
			_resume()
	elif event.is_action_pressed(&"fullscreen"):
		var window := get_window()
		window.mode = Window.MODE_WINDOWED if window.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	else:
		return
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and phase == Phase.PLAYING:
		_pause()


func _pause() -> void:
	player.release_trigger()
	phase = Phase.PAUSED
	get_tree().paused = true
	hud.show_menu(false)


func _resume() -> void:
	if phase == Phase.PAUSED:
		get_tree().paused = false
		phase = Phase.PLAYING
		hud.hide_menu()


func _restart() -> void:
	if phase == Phase.RESTARTING:
		return
	phase = Phase.RESTARTING
	get_tree().paused = false
	get_tree().reload_current_scene()

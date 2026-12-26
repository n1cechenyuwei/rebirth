extends Node
## 0 为锈甲卫，1～3 为光剑三段。风声与命中分轨，挥空时不会播放撞击声。

const BUS := &"Combat"
const CRITICAL_HIT := preload("res://audio/hit_spin.wav")
const SWINGS: Array[AudioStreamWAV] = [
	preload("res://audio/swing_guard.wav"),
	preload("res://audio/swing_cross.wav"),
	preload("res://audio/swing_chop.wav"),
	preload("res://audio/swing_spin.wav"),
]
const HITS: Array[AudioStreamWAV] = [
	preload("res://audio/hit_guard.wav"),
	preload("res://audio/hit_cross.wav"),
	preload("res://audio/hit_chop.wav"),
	CRITICAL_HIT,
]

const SHOT_A := preload("res://audio/rifle_shot_1.wav")
const SHOT_B := preload("res://audio/rifle_shot_2.wav")
const ARMOR_HIT := preload("res://audio/rifle_hit.wav")
const MAG_OUT := preload("res://audio/mag_out.wav")
const MAG_IN := preload("res://audio/mag_in.wav")
const SWAP := preload("res://audio/weapon_swap.wav")

static var _muted := false
var _shots := AudioStreamRandomizer.new()
var _voices: Dictionary[AudioStream, AudioStreamPlayer] = {}
var _variation := RandomNumberGenerator.new()
var _last_frame: Dictionary[AudioStream, int] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	if AudioServer.get_bus_index(BUS) == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, BUS)
	# 连射交替播放两种枪响，允许前一枪的短回声自然消退。
	_shots.add_stream(-1, SHOT_A)
	_shots.add_stream(-1, SHOT_B)
	_shots.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
	for clip in SWINGS + HITS:
		_register(clip)
	_register(_shots)
	_voices[_shots].max_polyphony = 3
	# 哨兵用较低沉的单发，独立播放以免截断玩家的连射。
	_register(SHOT_A)
	_voices[SHOT_A].volume_db = -3.5
	for clip in [ARMOR_HIT, MAG_OUT, MAG_IN, SWAP]:
		_register(clip)


func _register(clip: AudioStream) -> void:
	var voice := AudioStreamPlayer.new()
	voice.stream = clip
	voice.bus = BUS
	add_child(voice)
	_voices[clip] = voice


func _exit_tree() -> void:
	for voice in _voices.values():
		voice.stop()


func swing(strike: int) -> void:
	_play(SWINGS[strike])


func impact(strike: int) -> void:
	_play(HITS[strike])


func gunshot(enemy := false) -> void:
	if enemy:
		_play(SHOT_A, 0.83)
	else:
		_play(_shots)


func bullet_hit() -> void:
	_play(ARMOR_HIT)


func reload_start() -> void:
	_play(MAG_OUT)


func reload_end() -> void:
	_play(MAG_IN)


func weapon_swap() -> void:
	_play(SWAP)


func is_muted() -> bool:
	return _muted


func set_muted(value: bool) -> void:
	_muted = value
	if value:
		for voice in _voices.values():
			voice.stop()


func _play(clip: AudioStream, pitch := 1.0) -> void:
	if _muted or not can_process():
		return
	# 无设备且没有录制目标时无需排队。Dummy 按真实时间混音，
	# 快速模拟可能在它回收播放实例之前就已退出。
	if AudioServer.get_driver_name() == "Dummy" and Engine.get_write_movie_path().is_empty() \
			and AudioServer.get_bus_effect_count(0) == 0 \
			and AudioServer.get_bus_effect_count(AudioServer.get_bus_index(BUS)) == 0:
		return
	# 一刀同时击中多个目标时，只播放一次同样的撞击。
	var frame := Engine.get_physics_frames()
	if _last_frame.get(clip, -1) == frame:
		return
	_last_frame[clip] = frame
	var voice := _voices[clip]
	# 暴击只响一次，固定音高，让第三段命中与普通刀声区分开。
	voice.pitch_scale = 1.0 if clip == CRITICAL_HIT else pitch * _variation.randf_range(0.975, 1.025)
	voice.play()

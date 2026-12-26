extends Control
## 固定 640 × 360 逻辑画布。战斗状态由主场景传入，界面只负责展示和菜单请求。

signal resume_requested
signal retry_requested
signal quit_requested
signal feedback_changed(shake_level: int, reduced: bool, muted: bool)

const CREAM := Color("ffefd8")
const GOLD := Color("ffc47a")
const BRASS := Color("9b7553")
const DARK := Color("151923")
const SKY := Color("83ecff")
const MUTED := Color("a6a8b7")
const LOW := Color("ff8867")
const BAR_X := 123
const BAR_WIDTH := 166
const CUT_NAMES := ["", "横斩", "竖劈", "回旋暴击"]

var _font := SystemFont.new()
var _charge := 1.0
var _hp := 100
var _maximum := 100
var _recoverable := 0.0
var _combo := 0
var _ranged := false
var _ammo := 0
var _capacity := 0
var _reload := -1.0
var _draw_progress := -1.0
var _defeated := 0
var _total := 0
var _panel: Control
var _finished := false
var _dead := false
var _shake_level := 2
var _reduced := false
var _muted := false
var _settings: Array[Button] = []


func _ready() -> void:
	_font.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "SimHei", "Noto Sans CJK SC"])
	_font.font_weight = 600
	_font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	_font.hinting = TextServer.HINTING_LIGHT
	theme = Theme.new()
	theme.default_font = _font
	theme.default_font_size = 13
	theme.set_color("font_color", "Button", CREAM)
	theme.set_color("font_focus_color", "Button", GOLD)
	for state in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("30303b") if state == "normal" else Color("794432")
		if state == "focus":
			style.draw_center = false
			style.set_border_width_all(1)
			style.border_color = GOLD
		theme.set_stylebox(state, "Button", style)
	_panel = Control.new()
	add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.hide()


func update_roll(value: float) -> void:
	if not is_equal_approx(value, _charge):
		_charge = value
		queue_redraw()


func update_combat(hp: int, maximum: int, recoverable: float, combo: int, defeated: int, total: int) -> void:
	if hp == _hp and maximum == _maximum and is_equal_approx(recoverable, _recoverable) \
			and combo == _combo and defeated == _defeated and total == _total:
		return
	_hp = hp
	_maximum = maximum
	_recoverable = recoverable
	_combo = combo
	_defeated = defeated
	_total = total
	queue_redraw()


func update_weapons(ranged: bool, ammo: int, capacity: int, reload_progress: float, draw_progress: float) -> void:
	if ranged == _ranged and ammo == _ammo and capacity == _capacity \
			and is_equal_approx(reload_progress, _reload) and is_equal_approx(draw_progress, _draw_progress):
		return
	_ranged = ranged
	_ammo = ammo
	_capacity = capacity
	_reload = reload_progress
	_draw_progress = draw_progress
	queue_redraw()


func show_menu(finished: bool, dead: bool = false) -> void:
	if _panel.visible:
		hide_menu()
	_finished = finished
	_dead = dead
	_panel.show()
	if finished or dead:
		_button("再战一次" if dead else "再走一次", Vector2(247, 183), retry_requested.emit)
		_button("退出游戏", Vector2(247, 217), quit_requested.emit)
	else:
		_button("继续", Vector2(104, 158), resume_requested.emit)
		_button("从头重试", Vector2(104, 192), retry_requested.emit)
		_button("退出游戏", Vector2(104, 226), quit_requested.emit)
		for i in 3:
			_settings.append(_button("", Vector2(301 + 82 * i, 226), _cycle_setting.bind(i), 78))
		set_feedback(_shake_level, _reduced, _muted)
	_panel.get_child(0).grab_focus()
	queue_redraw()


func hide_menu() -> void:
	_panel.hide()
	_settings.clear()
	for button in _panel.get_children():
		_panel.remove_child(button)
		button.queue_free()
	queue_redraw()


func set_feedback(level: int, reduced: bool, muted: bool) -> void:
	_shake_level = level
	_reduced = reduced
	_muted = muted
	if not _settings.is_empty():
		_settings[0].text = ["震屏  关", "震屏  轻", "震屏  标准"][level]
		_settings[1].text = "闪光  弱" if reduced else "闪光  标准"
		_settings[2].text = "音效  关" if muted else "音效  开"


func _cycle_setting(which: int) -> void:
	match which:
		0: _shake_level = (_shake_level + 2) % 3
		1: _reduced = not _reduced
		2: _muted = not _muted
	feedback_changed.emit(_shake_level, _reduced, _muted)


func _button(caption: String, at: Vector2, action: Callable, width := 146) -> Button:
	var button := Button.new()
	button.text = caption
	button.position = at
	button.size = Vector2(width, 27)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_panel.add_child(button)
	button.pressed.connect(action)
	return button


func _text(at: Vector2, caption: String, px: int, color: Color, width := -1) -> void:
	var align := HORIZONTAL_ALIGNMENT_CENTER if width > 0 else HORIZONTAL_ALIGNMENT_LEFT
	draw_string(_font, at, caption, align, width, px, color)


func _draw() -> void:
	# 最低一层桥面在 y = 280，战斗信息放在桥面下方。
	for i in 19:
		draw_rect(Rect2(0, 284 + i * 4, 640, 4), Color(0.034, 0.045, 0.082, minf(i * 0.105, 0.92)))
	_draw_objective()
	_draw_weapon()
	_draw_weapon_status()
	_draw_health()
	_draw_keys()
	if _panel.visible:
		draw_rect(Rect2(0, 0, 640, 360), Color(0.025, 0.04, 0.07, 0.62))
		if _finished or _dead:
			_draw_result()
		else:
			_draw_pause()


func _draw_objective() -> void:
	draw_colored_polygon(PackedVector2Array([
		Vector2(14, 14), Vector2(179, 14), Vector2(166, 42), Vector2(14, 42)
	]), Color("141822df"))
	draw_rect(Rect2(14, 14, 3, 28), Color("e04a34"))
	_text(Vector2(25, 33), "旧城石桥", 14, CREAM)
	draw_rect(Rect2(89, 22, 1, 13), BRASS)
	_text(Vector2(99, 32), "东侧烽台", 11, GOLD)
	draw_rect(Rect2(148, 27, 11, 2), GOLD)
	for i in 4:
		draw_rect(Rect2(154 + i, 23 + i, 2, 1), GOLD)
		draw_rect(Rect2(154 + i, 32 - i, 2, 1), GOLD)


func _draw_weapon() -> void:
	# 两个槽位始终固定，切回光剑也能看到步枪余弹。
	for i in 2:
		var firearm := i == 1
		var selected := _ranged == firearm
		var accent := GOLD if firearm else SKY
		var origin := Vector2(15 + 51 * i, 301)
		draw_set_transform(origin)
		draw_rect(Rect2(-1, -1, 47, 49), DARK)
		var surface := Color("43312b") if firearm else Color("1b3852")
		draw_rect(Rect2(0, 0, 45, 47), surface if selected else Color("242536"))
		draw_rect(Rect2(1, 32, 43, 14), Color("171927"))
		draw_rect(Rect2(0, 0, 45, 47), accent if selected else Color("74635e"), false)
		if selected:
			# 顶部指针和短边框使当前武器在低饱和显示器上也能辨认。
			draw_rect(Rect2(0, 0, 45, 2), accent)
			for j in 3:
				draw_rect(Rect2(17 + 2 * j, -6 + 2 * j, 11 - 4 * j, 2), accent)
			if _draw_progress >= 0.0:
				draw_rect(Rect2(1, 1, roundi(43 * _draw_progress), 2), CREAM)
		if firearm:
			_rifle_icon()
		else:
			_saber_icon()
		draw_set_transform(Vector2.ZERO)


func _saber_icon() -> void:
	draw_line(Vector2(17, 21), Vector2(34, 5), Color("45bfe885"), 6)
	draw_line(Vector2(17, 21), Vector2(34, 5), DARK, 4)
	draw_line(Vector2(17, 21), Vector2(34, 5), Color("bcf5ff"), 2)
	draw_line(Vector2(18, 19), Vector2(33, 5), Color.WHITE, 1)
	draw_line(Vector2(10, 28), Vector2(18, 20), DARK, 4)
	draw_line(Vector2(10, 28), Vector2(18, 20), BRASS, 2)
	draw_line(Vector2(13, 16), Vector2(21, 24), GOLD, 2)
	draw_rect(Rect2(8, 27, 4, 3), Color("ee4738"))
	for i in 3:
		var from := Vector2(10 + i * 10, 43)
		var to := from + Vector2(4, -8)
		var active := GOLD if i == 2 else SKY
		draw_line(from, to, Color("7c899b"), 7)
		draw_line(from, to, active if i < _combo else Color("232c3e"), 5)


func _rifle_icon() -> void:
	# 枪托、照门、握把、弹匣与制退器。
	draw_rect(Rect2(3, 10, 10, 8), DARK)
	draw_rect(Rect2(4, 11, 8, 5), Color("a9613b"))
	draw_rect(Rect2(5, 11, 7, 2), GOLD)
	draw_rect(Rect2(4, 14, 3, 3), Color("c47540"))
	draw_rect(Rect2(14, 6, 8, 5), DARK)
	draw_rect(Rect2(15, 7, 5, 2), Color("8ba3ae"))
	draw_rect(Rect2(20, 7, 1, 2), SKY)
	draw_line(Vector2(16, 16), Vector2(13, 24), DARK, 6)
	draw_line(Vector2(16, 16), Vector2(13, 24), Color("a9613b"), 4)
	draw_line(Vector2(22, 17), Vector2(25, 25), DARK, 8)
	draw_line(Vector2(22, 17), Vector2(25, 25), Color("788aa4"), 6)
	draw_line(Vector2(21, 18), Vector2(23, 24), CREAM, 1)
	draw_rect(Rect2(11, 9, 14, 10), DARK)
	draw_rect(Rect2(12, 10, 13, 6), Color("8893a9"))
	draw_rect(Rect2(12, 10, 13, 2), CREAM)
	draw_rect(Rect2(16, 13, 6, 2), DARK)
	draw_rect(Rect2(19, 13, 3, 1), GOLD)
	draw_rect(Rect2(24, 10, 10, 8), DARK)
	draw_rect(Rect2(24, 11, 9, 5), Color("c47540"))
	draw_rect(Rect2(24, 11, 9, 2), GOLD)
	for x in [25, 28, 31]:
		draw_rect(Rect2(x, 14, 1, 2), DARK)
	draw_rect(Rect2(34, 12, 8, 3), Color("8ba3ae"))
	draw_rect(Rect2(38, 11, 4, 5), Color("566682"))
	draw_rect(Rect2(38, 11, 4, 2), CREAM)
	var label := "%d / %d" % [_ammo, _capacity]
	_text(Vector2(0, 43), label, 11, LOW if _ammo == 0 else CREAM, 45)


func _draw_weapon_status() -> void:
	if not _ranged:
		_text(Vector2(BAR_X, 319), "光剑", 13, SKY)
		_text(Vector2(157, 319), CUT_NAMES[clampi(_combo, 0, 3)], 12, GOLD if _combo == 3 else CREAM)
		return
	var loading := _reload >= 0.0
	_text(Vector2(BAR_X, 319), "装填中" if loading else "突击步枪", 12, GOLD)
	var width := 35
	if loading:
		draw_rect(Rect2(181, 310, width, 8), Color("5e493d"))
		draw_rect(Rect2(181, 310, roundi(_reload * width), 8), GOLD)
		return
	# 弹匣刻度。换弹进度和余弹数分开显示，避免看起来像在逐发补弹。
	var step := float(width + 1) / maxi(1, _capacity)
	var bar := LOW if _ammo * 4 <= _capacity else GOLD
	for i in _capacity:
		var x := 181 + roundi(i * step)
		draw_rect(Rect2(x, 310, maxi(1, floori(step) - 1), 9), bar if i < _ammo else Color("514858"))


func _draw_health() -> void:
	# 心形标记将生命数字和左侧的弹匣刻度分开。
	draw_rect(Rect2(225, 310, 3, 1), LOW)
	draw_rect(Rect2(230, 310, 3, 1), LOW)
	draw_rect(Rect2(224, 311, 10, 4), Color("ff544b"))
	for i in 4:
		draw_rect(Rect2(225 + i, 315 + i, 8 - 2 * i, 1), Color("e03541"))
	draw_rect(Rect2(225, 312, 2, 1), Color("ffb592"))
	var points := "%d/%d" % [_hp, _maximum]
	draw_string(_font, Vector2(BAR_X, 319), points, HORIZONTAL_ALIGNMENT_RIGHT, BAR_WIDTH, 12, CREAM)
	var unit := float(BAR_WIDTH) / maxi(1, _maximum)
	var hp_end := clampi(roundi(_hp * unit), 0, BAR_WIDTH)
	var recover_end := clampi(roundi((_hp + _recoverable) * unit), hp_end, BAR_WIDTH)
	draw_rect(Rect2(BAR_X - 2, 327, BAR_WIDTH + 4, 15), DARK)
	draw_rect(Rect2(BAR_X - 2, 327, BAR_WIDTH + 4, 15), BRASS, false)
	draw_rect(Rect2(BAR_X, 329, BAR_WIDTH, 11), Color("442735"))
	draw_rect(Rect2(BAR_X, 329, hp_end, 11), Color("bb263b"))
	draw_rect(Rect2(BAR_X, 330, hp_end, 6), Color("ec443c"))
	draw_rect(Rect2(BAR_X, 329, hp_end, 1), Color("ff9871"))
	if recover_end > hp_end:
		draw_rect(Rect2(BAR_X + hp_end, 329, recover_end - hp_end, 11), Color("f89932"))
		for i in range(hp_end, recover_end - 4, 5):
			draw_line(Vector2(BAR_X + i, 340), Vector2(BAR_X + i + 4, 329), Color("ffd078"))


func _draw_keys() -> void:
	draw_rect(Rect2(303, 302, 1, 45), Color("544953"))
	_hint(317, 302, "A D", 33, "移动")
	_hint(393, 302, "空格", 35, "跳跃")
	_hint(471, 302, "Shift", 39, "翻滚")
	_hint(556, 302, "Esc", 33, "暂停")
	draw_rect(Rect2(471, 322, 39, 2), Color("443840"))
	draw_rect(Rect2(471, 322, roundi(39 * _charge), 2), GOLD)
	_hint(317, 328, "左键 / J", 51, "按住连射" if _ranged else "连按挥剑")
	_hint(447, 328, "Q", 22, "切换光剑" if _ranged else "切换步枪")
	var ready := _ranged and _ammo < _capacity and _reload < 0.0
	_hint(567, 328, "R", 22, "换弹", GOLD if ready else MUTED)


func _hint(x: int, y: int, key: String, w: int, action: String, color := CREAM) -> void:
	_keycap(Vector2(x, y), key, w)
	_text(Vector2(x + w + 6, y + 14), action, 12, color)


func _keycap(at: Vector2, key: String, w: int) -> void:
	var frame := Rect2(at, Vector2(w, 19))
	draw_rect(frame, Color("32303a"))
	draw_rect(frame, BRASS, false)
	_text(at + Vector2(0, 13), key, 11, CREAM, w)


func _frame(bounds: Rect2) -> void:
	draw_rect(bounds, DARK)
	draw_rect(bounds.grow(-3), BRASS, false)
	draw_rect(Rect2(bounds.position.x + 14, bounds.position.y + 2, 36, 3), GOLD)


func _tally() -> String:
	return "击败敌人   %d / %d" % [_defeated, _total]


func _draw_result() -> void:
	_frame(Rect2(184, 88, 272, 184))
	_text(Vector2(184, 115), "万  兵  冢    /    旧 城 石 桥", 11, GOLD, 272)
	_text(Vector2(184, 144), "倒在石桥" if _dead else "已抵达烽台", 21, CREAM, 272)
	_text(Vector2(184, 166), _tally(), 12, GOLD, 272)


func _draw_pause() -> void:
	_frame(Rect2(76, 80, 488, 200))
	_text(Vector2(104, 116), "暂停", 21, CREAM, 146)
	_text(Vector2(104, 139), _tally(), 12, GOLD, 146)
	draw_rect(Rect2(276, 106, 1, 148), Color("564646"))
	_text(Vector2(301, 103), "Q 切换武器       左键 / J 攻击", 13, GOLD)
	_text(Vector2(301, 122), "连按挥剑，第三刀可打断敌人举刀。", 12, CREAM)
	_text(Vector2(301, 138), "步枪按住连射，R 换弹，打空自动装填。", 12, CREAM)
	_text(Vector2(301, 154), "翻滚可续剑招。换弹时翻滚或换剑会中断。", 12, CREAM)
	_text(Vector2(301, 170), "橙色血段消退前，反击命中可回血。", 12, CREAM)
	_keycap(Vector2(301, 180), "S + 空格", 56)
	_text(Vector2(362, 194), "下穿", 12, CREAM)
	_keycap(Vector2(397, 180), "F2", 28)
	_text(Vector2(430, 194), "重试", 12, CREAM)
	_keycap(Vector2(465, 180), "F11", 34)
	_text(Vector2(505, 194), "全屏", 12, CREAM)
	draw_rect(Rect2(301, 210, 242, 1), Color("564646"))

class_name TouchControls
extends Control

signal action_triggered(action_name: String)
signal double_tap_dir(dir_x: int)

var controls_enabled: bool = true
var dir_vec: Vector2 = Vector2.ZERO
var move_axis: float = 0.0
var holding_block: bool = false

var _touches: Dictionary[int, String] = {}
var _stick_finger: int = -999
var _stick_knob: Vector2 = Vector2.ZERO
var _last_tap_dir: int = 0
var _last_tap_time: float = 0.0

# SF2-inspired clean layout: 8-way stick LEFT + 2 big buttons (WPN / KICK) RIGHT!
const STICK_CENTER: Vector2 = Vector2(68.0, 218.0)
const STICK_RADIUS: float = 36.0
const STICK_HIT_RADIUS: float = 54.0

var _buttons: Array[Dictionary] = [
	{"id": "weapon", "label": "WPN", "center": Vector2(436.0, 228.0), "r": 22.0, "color": Color(1.0, 0.72, 0.28)},
	{"id": "kick", "label": "KICK", "center": Vector2(382.0, 236.0), "r": 20.0, "color": Color(0.45, 0.90, 1.0)},
	{"id": "parry", "label": "PRY", "center": Vector2(404.0, 188.0), "r": 14.0, "color": Color(1.0, 0.90, 0.32)},
	{"id": "swap", "label": "SWP", "center": Vector2(452.0, 182.0), "r": 13.0, "color": Color(0.86, 0.68, 0.98)},
	{"id": "ex", "label": "EX", "center": Vector2(360.0, 194.0), "r": 13.0, "color": Color(1.0, 0.56, 0.16)},
]

var _ex_ready: bool = false
var _swap_unlocked: bool = false
var _time: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func set_controls_visible(enabled: bool) -> void:
	controls_enabled = enabled
	visible = enabled
	if not enabled:
		dir_vec = Vector2.ZERO
		move_axis = 0.0
		holding_block = false
		_stick_knob = Vector2.ZERO
		_touches.clear()
		_stick_finger = -999
	queue_redraw()

func update_state(ex_ready: bool, swap_unlocked: bool) -> void:
	_ex_ready = ex_ready
	_swap_unlocked = swap_unlocked

func _process(delta: float) -> void:
	_time += delta
	if _last_tap_time > 0.0:
		_last_tap_time = maxf(0.0, _last_tap_time - delta)
	if visible:
		queue_redraw()

func _input(event: InputEvent) -> void:
	if not controls_enabled or not visible:
		return
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		_handle_pointer(st.index, st.position, st.pressed)
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		_handle_drag(sd.index, sd.position)
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_handle_pointer(-1, mb.position, mb.pressed)
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if mm.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_handle_drag(-1, mm.position)

func _handle_pointer(finger: int, pos: Vector2, pressed: bool) -> void:
	if pressed:
		if pos.distance_to(STICK_CENTER) <= STICK_HIT_RADIUS:
			_stick_finger = finger
			_touches[finger] = "stick"
			_update_stick(pos)
			if absf(dir_vec.x) > 0.5 and absf(dir_vec.y) < 0.5:
				var dx: int = 1 if dir_vec.x > 0.0 else -1
				if _last_tap_dir == dx and _last_tap_time > 0.0:
					double_tap_dir.emit(dx)
					_last_tap_dir = 0
				else:
					_last_tap_dir = dx
					_last_tap_time = 0.25
			return
		var hit_id: String = _find_button(pos)
		if hit_id != "":
			_touches[finger] = hit_id
			action_triggered.emit(hit_id)
	else:
		if _touches.has(finger):
			var prev: String = _touches[finger]
			_touches.erase(finger)
			if finger == _stick_finger or prev == "stick":
				_stick_finger = -999
				_stick_knob = Vector2.ZERO
				dir_vec = Vector2.ZERO
				move_axis = 0.0

func _handle_drag(finger: int, pos: Vector2) -> void:
	if finger == _stick_finger:
		_update_stick(pos)

func _update_stick(pos: Vector2) -> void:
	var delta: Vector2 = pos - STICK_CENTER
	var dist: float = delta.length()
	if dist > STICK_RADIUS:
		_stick_knob = delta.normalized() * STICK_RADIUS
	else:
		_stick_knob = delta
	if dist < 9.0:
		dir_vec = Vector2.ZERO
		move_axis = 0.0
		return
	var ang: float = delta.angle() # -PI..PI
	var sector: int = int(roundf(ang / (PI * 0.25)))
	var sx: float = 0.0
	var sy: float = 0.0
	match sector:
		0:
			sx = 1.0; sy = 0.0
		1:
			sx = 1.0; sy = 1.0
		2:
			sx = 0.0; sy = 1.0
		3:
			sx = -1.0; sy = 1.0
		4, -4:
			sx = -1.0; sy = 0.0
		-3:
			sx = -1.0; sy = -1.0
		-2:
			sx = 0.0; sy = -1.0
		-1:
			sx = 1.0; sy = -1.0
	dir_vec = Vector2(sx, sy)
	move_axis = sx

func _find_button(pos: Vector2) -> String:
	for b: Dictionary in _buttons:
		var id: String = String(b["id"])
		if id == "ex" and not GameState.has_move("shatter_finisher"):
			continue
		if id == "swap" and not _swap_unlocked:
			continue
		var c: Vector2 = b["center"]
		var r: float = float(b["r"]) + 5.0
		if pos.distance_to(c) <= r:
			return id
	return ""

func _is_btn_pressed(btn_id: String) -> bool:
	for v: String in _touches.values():
		if v == btn_id:
			return true
	return false

func _draw() -> void:
	if not controls_enabled:
		return
	var font: Font = ThemeDB.fallback_font
	if font == null:
		return

	# --- 8-WAY SF2 VIRTUAL STICK (bottom-left) ---
	draw_circle(STICK_CENTER, STICK_RADIUS, Color(0.08, 0.06, 0.10, 0.44))
	draw_arc(STICK_CENTER, STICK_RADIUS, 0.0, TAU, 28, Color(0.86, 0.70, 0.44, 0.56), 1.5)
	draw_arc(STICK_CENTER, STICK_RADIUS * 0.52, 0.0, TAU, 20, Color(0.86, 0.70, 0.44, 0.22), 1.0)
	# 8 subtle direction pips around ring
	for i: int in range(8):
		var a: float = float(i) * (PI * 0.25)
		var d: Vector2 = Vector2(cos(a), sin(a))
		var active_dir: bool = dir_vec.length_squared() > 0.1 and dir_vec.normalized().dot(d) > 0.88
		var pip_c: Color = Color(1.0, 0.86, 0.30, 0.95) if active_dir else Color(0.86, 0.74, 0.56, 0.38)
		draw_circle(STICK_CENTER + d * (STICK_RADIUS - 5.5), 3.0 if active_dir else 1.8, pip_c)
	# Live thumb puck
	var knob_pos: Vector2 = STICK_CENTER + _stick_knob
	draw_circle(knob_pos, 11.5, Color(0.95, 0.76, 0.36, 0.38 if _stick_finger != -999 else 0.22))
	draw_arc(knob_pos, 11.5, 0.0, TAU, 18, Color(1.0, 0.86, 0.42, 0.88 if _stick_finger != -999 else 0.58), 1.6)

	# --- RIGHT THUMB: 2 BIG SF2 BUTTONS (WPN / KICK) + COMPACT PILLS ---
	for b: Dictionary in _buttons:
		var id: String = String(b["id"])
		if id == "ex" and not GameState.has_move("shatter_finisher"):
			continue
		if id == "swap" and not _swap_unlocked:
			continue
		var c: Vector2 = b["center"]
		var r: float = float(b["r"])
		var base_col: Color = b["color"]
		var down: bool = _is_btn_pressed(id)
		var bg_alpha: float = 0.72 if down else 0.42
		var ring_alpha: float = 0.98 if down else 0.68

		if id == "ex" and _ex_ready:
			var pulse: float = 0.7 + 0.3 * sin(_time * 14.0)
			draw_circle(c, r + 3.5, Color(1.0, 0.68, 0.14, 0.34 * pulse))
			ring_alpha = 1.0

		draw_circle(c, r, Color(0.08, 0.06, 0.10, bg_alpha))
		draw_arc(c, r, 0.0, TAU, 24, Color(base_col.r, base_col.g, base_col.b, ring_alpha), 2.2 if down else 1.5)
		draw_string(font, c + Vector2(-r, 2.8), String(b["label"]), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 8 if r >= 18.0 else 7, Color(base_col.r, base_col.g, base_col.b, 0.96 if (id != "ex" or _ex_ready) else 0.45))

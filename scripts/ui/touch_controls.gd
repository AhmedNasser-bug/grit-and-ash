class_name TouchControls
extends Control

signal action_triggered(action_name: String)

var controls_enabled: bool = true
var move_axis: float = 0.0
var holding_block: bool = false

# Active pointer ID -> control name
var _touches: Dictionary[int, String] = {}
var _move_finger: int = -999
var _block_finger: int = -999

# Layout tuned for 480x270 landscape mobile thumbs
const MOVE_PAD_RECT: Rect2 = Rect2(10.0, 200.0, 114.0, 62.0)

var _buttons: Array[Dictionary] = [
	{"id": "light", "label": "HIT", "center": Vector2(400.0, 240.0), "r": 19.0, "color": Color(0.88, 0.84, 0.78)},
	{"id": "heavy", "label": "HVY", "center": Vector2(448.0, 224.0), "r": 18.0, "color": Color(1.0, 0.56, 0.24)},
	{"id": "parry", "label": "PRY", "center": Vector2(364.0, 206.0), "r": 16.0, "color": Color(1.0, 0.86, 0.30)},
	{"id": "roll", "label": "ROL", "center": Vector2(354.0, 246.0), "r": 15.0, "color": Color(0.38, 0.88, 1.0)},
	{"id": "jump", "label": "JMP", "center": Vector2(414.0, 188.0), "r": 15.0, "color": Color(0.70, 0.90, 0.62)},
	{"id": "swap", "label": "SWP", "center": Vector2(456.0, 178.0), "r": 13.0, "color": Color(0.85, 0.70, 0.96)},
	{"id": "ex", "label": "EX", "center": Vector2(376.0, 166.0), "r": 13.0, "color": Color(1.0, 0.72, 0.16)},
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
		move_axis = 0.0
		holding_block = false
		_touches.clear()
		_move_finger = -999
		_block_finger = -999
	queue_redraw()

func update_state(ex_ready: bool, swap_unlocked: bool) -> void:
	_ex_ready = ex_ready
	_swap_unlocked = swap_unlocked

func _process(delta: float) -> void:
	_time += delta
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
		if MOVE_PAD_RECT.has_point(pos):
			_move_finger = finger
			_touches[finger] = "move"
			_update_move_axis(pos)
			return
		var hit_id: String = _find_button(pos)
		if hit_id != "":
			_touches[finger] = hit_id
			if hit_id == "parry":
				_block_finger = finger
				holding_block = true
			action_triggered.emit(hit_id)
	else:
		if _touches.has(finger):
			var prev: String = _touches[finger]
			_touches.erase(finger)
			if finger == _move_finger or prev == "move":
				_move_finger = -999
				move_axis = 0.0
			if finger == _block_finger or prev == "parry":
				_block_finger = -999
				holding_block = false

func _handle_drag(finger: int, pos: Vector2) -> void:
	if finger == _move_finger:
		_update_move_axis(pos)

func _update_move_axis(pos: Vector2) -> void:
	var mid_x: float = MOVE_PAD_RECT.position.x + MOVE_PAD_RECT.size.x * 0.5
	var dx: float = pos.x - mid_x
	if dx < -8.0:
		move_axis = -1.0
	elif dx > 8.0:
		move_axis = 1.0
	else:
		move_axis = 0.0

func _find_button(pos: Vector2) -> String:
	for b: Dictionary in _buttons:
		var c: Vector2 = b["center"]
		var r: float = float(b["r"]) + 4.0 # generous thumb padding
		if pos.distance_to(c) <= r:
			return String(b["id"])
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

	# Left/Right continuous slide pad
	draw_rect(MOVE_PAD_RECT, Color(0.08, 0.06, 0.10, 0.42))
	draw_rect(MOVE_PAD_RECT, Color(0.75, 0.62, 0.44, 0.45), false, 1.0)
	var mid_x: float = MOVE_PAD_RECT.position.x + MOVE_PAD_RECT.size.x * 0.5
	draw_line(Vector2(mid_x, MOVE_PAD_RECT.position.y + 8.0), Vector2(mid_x, MOVE_PAD_RECT.end.y - 8.0), Color(0.75, 0.62, 0.44, 0.28), 1.0)

	var left_col: Color = Color(1.0, 0.85, 0.35, 0.92) if move_axis < -0.5 else Color(0.85, 0.78, 0.68, 0.50)
	var right_col: Color = Color(1.0, 0.85, 0.35, 0.92) if move_axis > 0.5 else Color(0.85, 0.78, 0.68, 0.50)
	draw_colored_polygon(PackedVector2Array([Vector2(24.0, 231.0), Vector2(42.0, 219.0), Vector2(42.0, 243.0)]), left_col)
	draw_colored_polygon(PackedVector2Array([Vector2(110.0, 231.0), Vector2(92.0, 219.0), Vector2(92.0, 243.0)]), right_col)

	# Right thumb arc action buttons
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
		var bg_alpha: float = 0.68 if down else 0.38
		var ring_alpha: float = 0.98 if down else 0.62

		if id == "ex" and _ex_ready:
			var pulse: float = 0.7 + 0.3 * sin(_time * 14.0)
			draw_circle(c, r + 3.0, Color(1.0, 0.68, 0.14, 0.32 * pulse))
			ring_alpha = 1.0

		draw_circle(c, r, Color(0.08, 0.06, 0.10, bg_alpha))
		draw_arc(c, r, 0.0, TAU, 22, Color(base_col.r, base_col.g, base_col.b, ring_alpha), 2.0 if down else 1.4)
		var lbl: String = String(b["label"])
		draw_string(font, c + Vector2(-r, 3.0), lbl, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 7, Color(base_col.r, base_col.g, base_col.b, 0.95 if (id != "ex" or _ex_ready) else 0.45))

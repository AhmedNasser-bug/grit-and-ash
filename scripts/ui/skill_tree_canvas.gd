class_name SkillTreeCanvas
extends Control

signal node_selected(node_id: String, node_kind: String)
signal node_buy_requested(node_id: String, node_kind: String)

const NODE_ICONS: Dictionary = {
	"sand_yield": preload("res://assets/ui_icons/sand_yield.png"),
	"attack_power": preload("res://assets/ui_icons/attack_power.png"),
	"attack_speed": preload("res://assets/ui_icons/stamina.png"),
	"cancel_chains": preload("res://assets/ui_icons/cancel_chains.png"),
	"shatter_finisher": preload("res://assets/ui_icons/attack_speed.png"),
	"poise_break": preload("res://assets/ui_icons/poise_break.png"),
	"dash_strike": preload("res://assets/ui_icons/dash_strike.png"),
	"parry_mastery": preload("res://assets/ui_icons/parry_mastery.png"),
	"max_hp": preload("res://assets/ui_icons/max_hp.png"),
	"stamina": preload("res://assets/ui_icons/air_dash.png"),
	"air_dash": preload("res://assets/ui_icons/shatter_finisher.png"),
}

var selected_id: String = "attack_power"
var _time: float = 0.0
var _sparks: Array[Dictionary] = []
var _last_tap_ms: int = -1000

# Normalized positions inside the SkillTreeCanvas rect (scaled smoothly to actual size!)
var _nodes: Array[Dictionary] = [
	{"id": "sand_yield", "kind": "stat", "nx": 0.10, "ny": 0.50, "r": 14.0, "color": Color(1.0, 0.78, 0.28), "label": "VESSEL", "parents": []},

	# Top Branch — Blade & Speed (Crimson/Gold)
	{"id": "attack_power", "kind": "stat", "nx": 0.31, "ny": 0.20, "r": 12.5, "color": Color(1.0, 0.42, 0.26), "label": "EDGE", "parents": ["sand_yield"]},
	{"id": "attack_speed", "kind": "stat", "nx": 0.52, "ny": 0.18, "r": 12.5, "color": Color(1.0, 0.66, 0.22), "label": "HASTE", "parents": ["attack_power"]},
	{"id": "cancel_chains", "kind": "move", "nx": 0.72, "ny": 0.18, "r": 12.0, "color": Color(1.0, 0.52, 0.36), "label": "CANCEL", "parents": ["attack_speed"]},
	{"id": "shatter_finisher", "kind": "move", "nx": 0.90, "ny": 0.20, "r": 14.0, "color": Color(1.0, 0.86, 0.24), "label": "EX", "parents": ["cancel_chains"], "capstone": true},

	# Middle Branch — Titan Breaker (Amber/Steel)
	{"id": "poise_break", "kind": "stat", "nx": 0.35, "ny": 0.50, "r": 12.5, "color": Color(0.95, 0.72, 0.32), "label": "SUNDER", "parents": ["sand_yield"]},
	{"id": "dash_strike", "kind": "move", "nx": 0.58, "ny": 0.50, "r": 12.0, "color": Color(0.96, 0.82, 0.44), "label": "LUNGE", "parents": ["poise_break"]},
	{"id": "parry_mastery", "kind": "move", "nx": 0.82, "ny": 0.50, "r": 14.0, "color": Color(1.0, 0.90, 0.32), "label": "PARRY", "parents": ["dash_strike"], "capstone": true},

	# Bottom Branch — Ashen Body (Emerald/Cyan)
	{"id": "max_hp", "kind": "stat", "nx": 0.31, "ny": 0.80, "r": 12.5, "color": Color(0.56, 0.88, 0.42), "label": "HIDE", "parents": ["sand_yield"]},
	{"id": "stamina", "kind": "stat", "nx": 0.54, "ny": 0.82, "r": 12.5, "color": Color(0.42, 0.88, 0.68), "label": "LUNGS", "parents": ["max_hp"]},
	{"id": "air_dash", "kind": "move", "nx": 0.80, "ny": 0.80, "r": 14.0, "color": Color(0.36, 0.90, 1.0), "label": "AIRDASH", "parents": ["stamina"], "capstone": true},
]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(200.0, 118.0)

func _node_pos(n: Dictionary) -> Vector2:
	return Vector2(float(n["nx"]) * size.x, float(n["ny"]) * size.y)

func get_node_def(node_id: String) -> Dictionary:
	for n: Dictionary in _nodes:
		if String(n["id"]) == node_id:
			return n
	return {}

func spawn_upgrade_burst(node_id: String) -> void:
	var n: Dictionary = get_node_def(node_id)
	if n.is_empty():
		return
	var c: Vector2 = _node_pos(n)
	var col: Color = n["color"]
	for i: int in range(18):
		var a: float = TAU * float(i) / 18.0 + randf_range(-0.15, 0.15)
		var spd: float = randf_range(28.0, 88.0)
		_sparks.append({
			"pos": c,
			"vel": Vector2(cos(a) * spd, sin(a) * spd),
			"life": 0.45,
			"max_life": 0.45,
			"color": col.lerp(Color.WHITE, 0.4),
		})

func _is_node_owned(n: Dictionary) -> bool:
	var id: String = String(n["id"])
	if String(n["kind"]) == "stat":
		return GameState.get_stat_level(id) > 0
	return GameState.has_move(id)

func _is_node_affordable(n: Dictionary) -> bool:
	var id: String = String(n["id"])
	if String(n["kind"]) == "stat":
		return GameState.get_stat_level(id) < GameState.get_stat_boss_cap(id) and GameState.sand >= GameState.get_stat_cost(id)
	return (not GameState.has_move(id)) and (not GameState.is_move_boss_locked(id)) and GameState.sand >= GameState.get_move_cost(id)

func _process(delta: float) -> void:
	_time += delta
	for i: int in range(_sparks.size() - 1, -1, -1):
		var sp: Dictionary = _sparks[i]
		var life: float = float(sp["life"]) - delta
		if life <= 0.0:
			_sparks.remove_at(i)
		else:
			sp["life"] = life
			sp["pos"] = (sp["pos"] as Vector2) + (sp["vel"] as Vector2) * delta
	if visible:
		queue_redraw()

func select_node(nid: String) -> void:
	var n: Dictionary = get_node_def(nid)
	if n.is_empty():
		return
	selected_id = nid
	AudioSynth.play_sfx("ui_click", -4.0, 1.08)
	node_selected.emit(nid, String(n["kind"]))
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	var hit_pos: Vector2 = Vector2(-999.0, -999.0)
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			hit_pos = mb.position
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			hit_pos = st.position
	if hit_pos.x < -500.0:
		return
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _last_tap_ms < 140:
		accept_event()
		return
	_last_tap_ms = now_ms
	for n: Dictionary in _nodes:
		var p: Vector2 = _node_pos(n)
		var r: float = float(n["r"]) + 6.0
		if hit_pos.distance_to(p) <= r:
			var nid: String = String(n["id"])
			var nkind: String = String(n["kind"])
			selected_id = nid
			AudioSynth.play_sfx("ui_click", -4.0, 1.08)
			node_selected.emit(nid, nkind)
			accept_event()
			return

func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	if font == null:
		return

	# Subtle dark obsidian constellation backdrop
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.045, 0.08, 0.92))
	for gx: int in range(16, int(size.x), 32):
		draw_line(Vector2(float(gx), 0.0), Vector2(float(gx), size.y), Color(0.18, 0.13, 0.20, 0.22), 1.0)
	for gy: int in range(16, int(size.y), 28):
		draw_line(Vector2(0.0, float(gy)), Vector2(size.x, float(gy)), Color(0.18, 0.13, 0.20, 0.22), 1.0)

	# 1. Connecting Energy Conduits with animated flow pulses
	for n: Dictionary in _nodes:
		var to_p: Vector2 = _node_pos(n)
		var parents: Array = n["parents"] as Array
		for pid_v: Variant in parents:
			var pn: Dictionary = get_node_def(String(pid_v))
			if pn.is_empty():
				continue
			var from_p: Vector2 = _node_pos(pn)
			var lit: bool = _is_node_owned(n) or _is_node_owned(pn)
			var line_col: Color = (n["color"] as Color) * Color(1, 1, 1, 0.72) if _is_node_owned(n) else (Color(0.62, 0.50, 0.36, 0.52) if lit else Color(0.28, 0.22, 0.30, 0.65))
			draw_line(from_p, to_p, Color(0.02, 0.01, 0.03, 0.8), 4.5)
			draw_line(from_p, to_p, line_col, 2.2 if _is_node_owned(n) else 1.4)
			if lit:
				var flow_t: float = fmod(_time * 0.65 + float(n["nx"]), 1.0)
				var pulse_p: Vector2 = from_p.lerp(to_p, flow_t)
				draw_circle(pulse_p, 2.3, (n["color"] as Color).lerp(Color.WHITE, 0.55))

	# 2. Nodes
	for n: Dictionary in _nodes:
		var id: String = String(n["id"])
		var kind: String = String(n["kind"])
		var p: Vector2 = _node_pos(n)
		var r: float = float(n["r"])
		var col: Color = n["color"]
		var owned: bool = _is_node_owned(n)
		var aff: bool = _is_node_affordable(n)
		var sel: bool = (id == selected_id)
		var cap: bool = bool(n.get("capstone", false))

		# Pulsing halo if affordable
		if aff:
			var pulse: float = 0.65 + 0.35 * sin(_time * 6.5 + float(n["nx"]) * 5.0)
			draw_circle(p, r + 4.5, Color(col.r, col.g, col.b, 0.22 * pulse))

		# Selection ring
		if sel:
			if cap:
				_draw_diamond_outline(p, r + 4.5, Color(1.0, 0.94, 0.66), 2.0)
			else:
				draw_arc(p, r + 4.0, 0.0, TAU, 24, Color(1.0, 0.94, 0.66), 2.0)

		var fill_c: Color = Color(col.r * 0.28, col.g * 0.28, col.b * 0.28) if owned else Color(0.11, 0.09, 0.14)
		var border_c: Color = col if (owned or aff) else Color(0.38, 0.32, 0.40)
		var stat_capped: bool = (kind == "stat") and GameState.is_stat_boss_capped(id)
		var move_locked: bool = (kind == "move") and GameState.is_move_boss_locked(id)
		if move_locked:
			fill_c = Color(0.08, 0.065, 0.095)
			border_c = Color(0.46, 0.26, 0.24)
		elif stat_capped:
			border_c = Color(1.0, 0.62, 0.24)

		if cap:
			_draw_diamond(p, r + 1.0, fill_c)
			_draw_diamond_outline(p, r + 1.0, border_c, 2.0 if (owned or stat_capped) else 1.5)
		else:
			draw_circle(p, r, fill_c)
			draw_arc(p, r, 0.0, TAU, 22, border_c, 2.0 if (owned or stat_capped) else 1.3)

		var icon_col: Color = Color(0.28, 0.24, 0.30) if move_locked else (col if (owned or aff) else Color(0.55, 0.50, 0.56))
		_draw_node_icon(id, p, r * 0.56, icon_col)

		if stat_capped:
			_draw_padlock(p + Vector2(r * 0.72, -r * 0.72), 4.0, Color(1.0, 0.62, 0.24))
		elif move_locked:
			_draw_padlock(p + Vector2(r * 0.72, -r * 0.72), 4.2, Color(0.98, 0.44, 0.34))

		# Crisp level/cap or locked pill beneath node
		var tag: String = ""
		var tag_col: Color = col if owned else (Color(0.95, 0.88, 0.72) if aff else Color(0.58, 0.54, 0.58))
		if kind == "stat":
			var lv: int = GameState.get_stat_level(id)
			var bcap: int = GameState.get_stat_boss_cap(id)
			tag = "%s %d/%d" % [String(n["label"]), lv, bcap]
			if stat_capped:
				tag_col = Color(1.0, 0.66, 0.30)
		else:
			if move_locked:
				tag = "BOSS %d" % GameState.get_move_req_tier(id)
				tag_col = Color(0.92, 0.48, 0.40)
			else:
				tag = String(n["label"]) + (" ✓" if owned else "")
		draw_string(font, Vector2(p.x - 32.0, p.y + r + 8.5), tag, HORIZONTAL_ALIGNMENT_CENTER, 64.0, 6, tag_col)

	# 3. Forge upgrade burst sparks
	for sp: Dictionary in _sparks:
		var a: float = clampf(float(sp["life"]) / float(sp["max_life"]), 0.0, 1.0)
		var sc: Color = sp["color"]
		sc.a = a
		draw_circle(sp["pos"] as Vector2, 2.5 * a + 0.8, sc)

func _draw_diamond(c: Vector2, r: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(0.0, -r),
		c + Vector2(r, 0.0),
		c + Vector2(0.0, r),
		c + Vector2(-r, 0.0),
	]), col)

func _draw_diamond_outline(c: Vector2, r: float, col: Color, w: float) -> void:
	var pts: PackedVector2Array = PackedVector2Array([
		c + Vector2(0.0, -r),
		c + Vector2(r, 0.0),
		c + Vector2(0.0, r),
		c + Vector2(-r, 0.0),
		c + Vector2(0.0, -r),
	])
	draw_polyline(pts, col, w)

func _draw_padlock(c: Vector2, s: float, col: Color) -> void:
	draw_circle(c, s + 2.2, Color(0.06, 0.04, 0.08, 0.94))
	draw_arc(c + Vector2(0.0, -s * 0.25), s * 0.46, PI, TAU, 10, col, 1.3)
	draw_rect(Rect2(c.x - s * 0.65, c.y - s * 0.22, s * 1.3, s * 1.05), col)
	draw_circle(c + Vector2(0.0, s * 0.26), 1.0, Color(0.08, 0.05, 0.08))

func _draw_node_icon(id: String, p: Vector2, s: float, col: Color) -> void:
	if NODE_ICONS.has(id):
		var t: Texture2D = NODE_ICONS[id] as Texture2D
		var sz: float = s * 2.1
		var tint: Color = Color.WHITE if col.a > 0.8 and col.r + col.g + col.b > 1.7 else Color(0.68, 0.64, 0.72, 0.72)
		draw_texture_rect(t, Rect2(p.x - sz * 0.5, p.y - sz * 0.5, sz, sz), false, tint)
		return
	draw_circle(p, s * 0.5, col)

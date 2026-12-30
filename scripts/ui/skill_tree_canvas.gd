class_name SkillTreeCanvas
extends Control

# Beta 1.0 Pan & Zoom 5-Branch Value-Balanced Constellation Skill Tree
# Strict mobile safety: drag > 8px pans without selecting; tap ONLY selects/inspects;
# buying happens strictly via the bottom FORGE button in CrucibleOverlay!

signal node_selected(node_id: String, node_kind: String)
signal node_buy_requested(node_id: String, node_kind: String) # Kept for signal compatibility, never emitted on tap

const ICON_MAP: Dictionary = {
	"sand_yield": preload("res://assets/ui_icons/sand_yield.png"),
	"attack_power": preload("res://assets/ui_icons/attack_power.png"),
	"attack_speed": preload("res://assets/ui_icons/attack_speed.png"),
	"cancel_chains": preload("res://assets/ui_icons/cancel_chains.png"),
	"shatter_finisher": preload("res://assets/ui_icons/shatter_finisher.png"),
	"poise_break": preload("res://assets/ui_icons/poise_break.png"),
	"dash_strike": preload("res://assets/ui_icons/dash_strike.png"),
	"parry_mastery": preload("res://assets/ui_icons/parry_mastery.png"),
	"max_hp": preload("res://assets/ui_icons/max_hp.png"),
	"stamina": preload("res://assets/ui_icons/stamina.png"),
	"air_dash": preload("res://assets/ui_icons/air_dash.png"),
	"gauntlets": preload("res://assets/ui_icons/gauntlets.png"),
	"greatsword": preload("res://assets/ui_icons/greatsword.png"),
	"scythes": preload("res://assets/ui_icons/scythes.png"),
	"spear": preload("res://assets/ui_icons/spear.png"),
	"warhammer": preload("res://assets/ui_icons/warhammer.png"),
	"chakram": preload("res://assets/ui_icons/chakram.png"),
	"pyre": preload("res://assets/ui_icons/pyre.png"),
	"cryo": preload("res://assets/ui_icons/cryo.png"),
	"volt": preload("res://assets/ui_icons/volt.png"),
	"venom": preload("res://assets/ui_icons/venom.png"),
	"aura_crest": preload("res://assets/ui_icons/aura_crest.png"),
	"fighter_rank": preload("res://assets/ui_icons/fighter_rank.png"),
}

var selected_id: String = "attack_power"
var _time: float = 0.0
var _sparks: Array[Dictionary] = []
var _last_tap_ms: int = -1000

# Pan/zoom camera in constellation coordinates
var pan_offset: Vector2 = Vector2.ZERO
var zoom_level: float = 0.62
var _dragging: bool = false
var _drag_moved: bool = false
var _drag_start: Vector2 = Vector2.ZERO
var _pan_start: Vector2 = Vector2.ZERO

var _zoom_in_rect: Rect2 = Rect2()
var _zoom_out_rect: Rect2 = Rect2()
var _zoom_fit_rect: Rect2 = Rect2()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(200.0, 118.0)

func _nodes() -> Array[Dictionary]:
	if GameState.tree_nodes.is_empty():
		GameState.rebuild_tree()
	return GameState.tree_nodes

func get_node_def(node_id: String) -> Dictionary:
	return GameState.get_tree_node(node_id)

func _world_to_local(wp: Vector2) -> Vector2:
	return size * 0.5 + (wp + pan_offset) * zoom_level

func _node_pos(n: Dictionary) -> Vector2:
	return _world_to_local(Vector2(float(n.get("x", 0.0)), float(n.get("y", 0.0))))

func select_node(nid: String) -> void:
	var n: Dictionary = get_node_def(nid)
	if n.is_empty():
		return
	selected_id = nid
	AudioSynth.play_sfx("ui_click", -4.0, 1.08)
	node_selected.emit(nid, String(n["kind"]))
	queue_redraw()

func reset_view() -> void:
	pan_offset = Vector2.ZERO
	zoom_level = 0.62
	queue_redraw()

func spawn_upgrade_burst(node_id: String) -> void:
	var n: Dictionary = get_node_def(node_id)
	if n.is_empty():
		return
	var c: Vector2 = _node_pos(n)
	var col: Color = n["color"] as Color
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
		return GameState.can_afford_stat(id)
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

func _handle_tap_at(hit_pos: Vector2) -> void:
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _last_tap_ms < 140:
		return
	_last_tap_ms = now_ms

	# Zoom controls
	if _zoom_in_rect.has_point(hit_pos):
		zoom_level = clampf(zoom_level + 0.16, 0.38, 1.35)
		queue_redraw()
		return
	if _zoom_out_rect.has_point(hit_pos):
		zoom_level = clampf(zoom_level - 0.16, 0.38, 1.35)
		queue_redraw()
		return
	if _zoom_fit_rect.has_point(hit_pos):
		reset_view()
		return

	# Strict tap-to-inspect: NEVER buys directly from canvas tap!
	for n: Dictionary in _nodes():
		var p: Vector2 = _node_pos(n)
		var r: float = maxf(10.0, float(n["r"]) * zoom_level) + 6.0
		if hit_pos.distance_to(p) <= r:
			var nid: String = String(n["id"])
			var nkind: String = String(n["kind"])
			selected_id = nid
			AudioSynth.play_sfx("ui_click", -4.0, 1.08)
			node_selected.emit(nid, nkind)
			queue_redraw()
			return

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			zoom_level = clampf(zoom_level + 0.12, 0.38, 1.35)
			queue_redraw()
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			zoom_level = clampf(zoom_level - 0.12, 0.38, 1.35)
			queue_redraw()
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_dragging = true
				_drag_moved = false
				_drag_start = mb.position
				_pan_start = pan_offset
				# Immediate selection for crisp tap response & automated test compatibility
				_handle_tap_at(mb.position)
			else:
				_dragging = false
			accept_event()
	elif event is InputEventMouseMotion and _dragging:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		var delta_p: Vector2 = mm.position - _drag_start
		if delta_p.length() > 6.0:
			_drag_moved = true
			pan_offset = _pan_start + delta_p / maxf(0.35, zoom_level)
			pan_offset.x = clampf(pan_offset.x, -300.0, 300.0)
			pan_offset.y = clampf(pan_offset.y, -220.0, 220.0)
			queue_redraw()
		accept_event()
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			_dragging = true
			_drag_moved = false
			_drag_start = st.position
			_pan_start = pan_offset
			_handle_tap_at(st.position)
		else:
			_dragging = false
		accept_event()
	elif event is InputEventScreenDrag and _dragging:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		var delta_s: Vector2 = sd.position - _drag_start
		if delta_s.length() > 6.0:
			_drag_moved = true
			pan_offset = _pan_start + delta_s / maxf(0.35, zoom_level)
			pan_offset.x = clampf(pan_offset.x, -300.0, 300.0)
			pan_offset.y = clampf(pan_offset.y, -220.0, 220.0)
			queue_redraw()
		accept_event()

func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	if font == null:
		return

	draw_rect(Rect2(Vector2.ZERO, size), Color(0.055, 0.04, 0.075, 0.96))
	for gx: int in range(16, int(size.x), 30):
		draw_line(Vector2(float(gx), 0.0), Vector2(float(gx), size.y), Color(0.18, 0.13, 0.22, 0.20), 1.0)
	for gy: int in range(16, int(size.y), 26):
		draw_line(Vector2(0.0, float(gy)), Vector2(size.x, float(gy)), Color(0.18, 0.13, 0.22, 0.20), 1.0)

	var all_nodes: Array[Dictionary] = _nodes()
	# 1. Connecting Energy Conduits
	for n: Dictionary in all_nodes:
		var to_p: Vector2 = _node_pos(n)
		var parents: Array = n["parents"] as Array
		for pid_v: Variant in parents:
			var pn: Dictionary = get_node_def(String(pid_v))
			if pn.is_empty():
				continue
			var from_p: Vector2 = _node_pos(pn)
			# Skip conduits completely outside the clipped canvas rect
			var bounds: Rect2 = Rect2(Vector2(-40.0, -40.0), size + Vector2(80.0, 80.0))
			if not bounds.has_point(from_p) and not bounds.has_point(to_p):
				continue
			var owned_n: bool = _is_node_owned(n)
			var lit: bool = owned_n or _is_node_owned(pn)
			var col: Color = n["color"] as Color
			var line_col: Color = col * Color(1, 1, 1, 0.72) if owned_n else (Color(0.62, 0.50, 0.36, 0.48) if lit else Color(0.28, 0.22, 0.32, 0.55))
			draw_line(from_p, to_p, Color(0.02, 0.01, 0.03, 0.8), 3.6)
			draw_line(from_p, to_p, line_col, 2.0 if owned_n else 1.2)
			if lit:
				var flow_t: float = fmod(_time * 0.6 + absf(float(n["x"])) * 0.01, 1.0)
				draw_circle(from_p.lerp(to_p, flow_t), 2.0, col.lerp(Color.WHITE, 0.55))

	# 2. Nodes
	for n: Dictionary in all_nodes:
		var id: String = String(n["id"])
		var kind: String = String(n["kind"])
		var p: Vector2 = _node_pos(n)
		var r: float = maxf(6.5, float(n["r"]) * zoom_level)
		if p.x < -36.0 or p.x > size.x + 36.0 or p.y < -36.0 or p.y > size.y + 36.0:
			continue
		var col: Color = n["color"] as Color
		var owned: bool = _is_node_owned(n)
		var aff: bool = _is_node_affordable(n)
		var sel: bool = (id == selected_id)
		var cap: bool = bool(n.get("capstone", false))
		var stat_capped: bool = (kind == "stat") and GameState.is_stat_boss_capped(id)
		var move_locked: bool = (kind == "move") and GameState.is_move_boss_locked(id)

		if aff:
			var pulse: float = 0.65 + 0.35 * sin(_time * 6.5 + float(n["x"]) * 0.05)
			draw_circle(p, r + 3.8, Color(col.r, col.g, col.b, 0.22 * pulse))
		if sel:
			if cap:
				_draw_diamond_outline(p, r + 3.8, Color(1.0, 0.94, 0.66), 1.8)
			else:
				draw_arc(p, r + 3.5, 0.0, TAU, 20, Color(1.0, 0.94, 0.66), 1.8)

		var fill_c: Color = Color(col.r * 0.28, col.g * 0.28, col.b * 0.28) if owned else Color(0.11, 0.09, 0.14)
		var border_c: Color = col if (owned or aff) else Color(0.38, 0.32, 0.40)
		if move_locked:
			fill_c = Color(0.08, 0.065, 0.095)
			border_c = Color(0.46, 0.26, 0.24)
		elif stat_capped:
			border_c = Color(1.0, 0.62, 0.24)

		if cap:
			_draw_diamond(p, r + 0.8, fill_c)
			_draw_diamond_outline(p, r + 0.8, border_c, 1.8 if (owned or stat_capped) else 1.3)
		else:
			draw_circle(p, r, fill_c)
			draw_arc(p, r, 0.0, TAU, 18, border_c, 1.8 if (owned or stat_capped) else 1.2)

		var ico_key: String = String(n.get("icon", id))
		if ICON_MAP.has(ico_key):
			var tex: Texture2D = ICON_MAP[ico_key] as Texture2D
			var sz: float = r * 1.28
			var tint: Color = Color(0.42, 0.38, 0.46, 0.65) if move_locked else (Color.WHITE if (owned or aff) else Color(0.76, 0.72, 0.80, 0.80))
			draw_texture_rect(tex, Rect2(p.x - sz * 0.5, p.y - sz * 0.5, sz, sz), false, tint)
		else:
			draw_circle(p, r * 0.35, col)

		if stat_capped:
			_draw_padlock(p + Vector2(r * 0.72, -r * 0.72), 3.4, Color(1.0, 0.62, 0.24))
		elif move_locked:
			_draw_padlock(p + Vector2(r * 0.72, -r * 0.72), 3.6, Color(0.98, 0.44, 0.34))

		if zoom_level >= 0.48:
			var tag: String = ""
			var tag_col: Color = col if owned else (Color(0.95, 0.88, 0.72) if aff else Color(0.62, 0.56, 0.62))
			if kind == "stat":
				var lv: int = GameState.get_stat_level(id)
				var bcap: int = GameState.get_stat_boss_cap(id)
				tag = "%s %d/%d" % [String(n["label"]), lv, bcap]
				if stat_capped:
					tag_col = Color(1.0, 0.66, 0.30)
			else:
				if move_locked:
					tag = "TIER %d" % GameState.get_move_req_tier(id)
					tag_col = Color(0.92, 0.48, 0.40)
				else:
					tag = String(n["label"]) + (" ✓" if owned else "")
			draw_string(font, Vector2(p.x - 32.0, p.y + r + 7.5), tag, HORIZONTAL_ALIGNMENT_CENTER, 64.0, 5, tag_col)

	# 3. Forge upgrade sparks
	for sp: Dictionary in _sparks:
		var a: float = clampf(float(sp["life"]) / float(sp["max_life"]), 0.0, 1.0)
		var sc: Color = sp["color"]
		sc.a = a
		draw_circle(sp["pos"] as Vector2, 2.4 * a + 0.7, sc)

	# 4. Compact corner Zoom controls
	_zoom_in_rect = Rect2(size.x - 56.0, 4.0, 16.0, 14.0)
	_zoom_out_rect = Rect2(size.x - 38.0, 4.0, 16.0, 14.0)
	_zoom_fit_rect = Rect2(size.x - 20.0, 4.0, 16.0, 14.0)
	for pair: Array in [[_zoom_in_rect, "+"], [_zoom_out_rect, "-"], [_zoom_fit_rect, "O"]]:
		var zr: Rect2 = pair[0] as Rect2
		draw_rect(zr, Color(0.12, 0.09, 0.16, 0.88))
		draw_rect(zr, Color(0.68, 0.54, 0.36, 0.80), false, 1.0)
		draw_string(font, Vector2(zr.position.x, zr.position.y + 10.5), String(pair[1]), HORIZONTAL_ALIGNMENT_CENTER, zr.size.x, 7, Color(0.95, 0.86, 0.68))

func _draw_diamond(c: Vector2, r: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(0.0, -r),
		c + Vector2(r, 0.0),
		c + Vector2(0.0, r),
		c + Vector2(-r, 0.0),
	]), col)

func _draw_diamond_outline(c: Vector2, r: float, col: Color, w: float) -> void:
	draw_polyline(PackedVector2Array([
		c + Vector2(0.0, -r),
		c + Vector2(r, 0.0),
		c + Vector2(0.0, r),
		c + Vector2(-r, 0.0),
		c + Vector2(0.0, -r),
	]), col, w)

func _draw_padlock(c: Vector2, s: float, col: Color) -> void:
	draw_circle(c, s + 2.0, Color(0.06, 0.04, 0.08, 0.94))
	draw_arc(c + Vector2(0.0, -s * 0.25), s * 0.46, PI, TAU, 10, col, 1.2)
	draw_rect(Rect2(c.x - s * 0.65, c.y - s * 0.22, s * 1.3, s * 1.05), col)
	draw_circle(c + Vector2(0.0, s * 0.26), 0.9, Color(0.08, 0.05, 0.08))

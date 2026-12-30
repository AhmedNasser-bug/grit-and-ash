class_name ArenaHUD
extends Control

signal touch_toggle_requested()
signal surrender_requested()

const BOSS_PORTRAITS: Array[Texture2D] = [
	preload("res://assets/bosses/portrait_varek.png"),
	preload("res://assets/bosses/portrait_sera.png"),
	preload("res://assets/bosses/portrait_bram.png"),
	preload("res://assets/bosses/portrait_kaelen.png"),
	preload("res://assets/bosses/portrait_malakor.png"),
]

var player_hp: float = 100.0
var player_hp_trail: float = 100.0
var player_max_hp: float = 100.0
var player_stamina: float = 100.0
var player_max_stamina: float = 100.0
var player_ex: float = 0.0
var weapon_label: String = "GAUNTLETS"
var enchant_id: String = "none"

var boss_index: int = 0
var boss_name: String = "VAREK, THE RUST GATEKEEPER"
var boss_hp: float = 420.0
var boss_hp_trail: float = 420.0
var boss_max_hp: float = 420.0
var boss_poise: float = 100.0
var boss_max_poise: float = 100.0
var boss_phase: int = 1
var boss_chilled: bool = false
var boss_burning: bool = false
var boss_mutator_label: String = ""

var vessel_sand_display: float = 0.0
var vessel_aura_display: float = 0.0
var vessel_pulse: float = 0.0
var run_sand_harvested: float = 0.0
var aura_rank_label: String = "D"
var aura_rank_color: Color = Color(0.75, 0.72, 0.68)
var mode_tag: String = "BOSS 1/5"

var combo_count: int = 0
var combo_timer: float = 0.0

var banner_text: String = ""
var banner_color: Color = Color(1.0, 0.85, 0.35)
var banner_timer: float = 0.0

var clash_lines: Array[String] = []
var clash_timer: float = 0.0

var interlude_lines: Array[String] = []
var interlude_boss_idx: int = 0
var interlude_timer: float = 0.0

var popups: Array[Dictionary] = []
var _time: float = 0.0
var _touch_btn_rect: Rect2 = Rect2(448.0, 22.0, 24.0, 14.0)
var _surrender_rect: Rect2 = Rect2(414.0, 38.0, 58.0, 14.0)
var _surrender_confirm: float = 0.0
var _touch_enabled: bool = true

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	set_anchors_preset(Control.PRESET_FULL_RECT)

func set_touch_enabled_visual(enabled: bool) -> void:
	_touch_enabled = enabled
	queue_redraw()

func get_vessel_world_pos() -> Vector2:
	return Vector2(442.0, 13.0)

func show_clash(lines: Array[String], duration: float = 2.0) -> void:
	clash_lines = lines
	clash_timer = duration

func skip_clash() -> void:
	clash_timer = 0.0

func show_interlude(lines: Array[String], next_boss_idx: int, duration: float = 2.1) -> void:
	interlude_lines = lines
	interlude_boss_idx = clampi(next_boss_idx, 0, BOSS_PORTRAITS.size() - 1)
	interlude_timer = duration

func show_banner(text: String, col: Color, duration: float = 1.45) -> void:
	banner_text = text
	banner_color = col
	banner_timer = duration

func pulse_vessel() -> void:
	vessel_pulse = 1.0

func add_popup(world_pos: Vector2, text: String, col: Color, scale_mult: float = 1.0) -> void:
	popups.append({
		"pos": world_pos + Vector2(randf_range(-8.0, 8.0), -10.0),
		"vel": Vector2(randf_range(-16.0, 16.0), -34.0 - scale_mult * 10.0),
		"text": text,
		"color": col,
		"life": 0.68,
		"max_life": 0.68,
		"scale": scale_mult,
	})
	if popups.size() > 26:
		popups.remove_at(0)

func set_boss_meta(b_idx: int, b_name: String, m_tag: String, mut_lbl: String = "") -> void:
	boss_index = clampi(b_idx, 0, BOSS_PORTRAITS.size() - 1)
	boss_name = b_name
	mode_tag = m_tag
	boss_mutator_label = mut_lbl

func set_aura_meta(aura_val: float, rank_lbl: String, rank_col: Color) -> void:
	vessel_aura_display = aura_val
	aura_rank_label = rank_lbl
	aura_rank_color = rank_col

func update_stats(
	p_hp: float, p_max_hp: float, p_stam: float, p_max_stam: float, p_ex: float,
	w_id: String, e_id: String,
	b_hp: float, b_max_hp: float, b_poise: float, b_max_poise: float,
	b_phase: int, b_chill: bool, b_burn: bool,
	sand_val: float, run_sand: float, combo: int
) -> void:
	player_hp = p_hp
	player_max_hp = maxf(1.0, p_max_hp)
	player_stamina = p_stam
	player_max_stamina = maxf(1.0, p_max_stam)
	player_ex = p_ex
	weapon_label = String(GameState.get_weapon_def(w_id).get("short_name", w_id.to_upper()))
	enchant_id = e_id
	boss_hp = b_hp
	boss_max_hp = maxf(1.0, b_max_hp)
	boss_poise = b_poise
	boss_max_poise = maxf(1.0, b_max_poise)
	boss_phase = b_phase
	boss_chilled = b_chill
	boss_burning = b_burn
	vessel_sand_display = sand_val
	run_sand_harvested = run_sand
	if combo != combo_count and combo > 0:
		combo_timer = 2.0
	combo_count = combo

func _process(delta: float) -> void:
	_time += delta
	player_hp_trail = lerpf(player_hp_trail, player_hp, clampf(delta * 4.5, 0.0, 1.0))
	if player_hp_trail < player_hp:
		player_hp_trail = player_hp
	boss_hp_trail = lerpf(boss_hp_trail, boss_hp, clampf(delta * 3.8, 0.0, 1.0))
	if boss_hp_trail < boss_hp:
		boss_hp_trail = boss_hp
	vessel_pulse = maxf(0.0, vessel_pulse - delta * 4.5)
	if combo_timer > 0.0:
		combo_timer = maxf(0.0, combo_timer - delta)
	if banner_timer > 0.0:
		banner_timer = maxf(0.0, banner_timer - delta)
	if clash_timer > 0.0:
		clash_timer = maxf(0.0, clash_timer - delta)
	if interlude_timer > 0.0:
		interlude_timer = maxf(0.0, interlude_timer - delta)
	if _surrender_confirm > 0.0:
		_surrender_confirm = maxf(0.0, _surrender_confirm - delta)
	for i: int in range(popups.size() - 1, -1, -1):
		var pop: Dictionary = popups[i]
		pop["life"] = float(pop["life"]) - delta
		if float(pop["life"]) <= 0.0:
			popups.remove_at(i)
		else:
			pop["pos"] = (pop["pos"] as Vector2) + (pop["vel"] as Vector2) * delta
			pop["vel"] = (pop["vel"] as Vector2) * 0.94
	if visible:
		queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if _touch_btn_rect.has_point(mb.position):
				touch_toggle_requested.emit()
				get_viewport().set_input_as_handled()
			elif _surrender_rect.has_point(mb.position):
				_handle_surrender_tap()
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			if _touch_btn_rect.has_point(st.position):
				touch_toggle_requested.emit()
				get_viewport().set_input_as_handled()
			elif _surrender_rect.has_point(st.position):
				_handle_surrender_tap()
				get_viewport().set_input_as_handled()

func _handle_surrender_tap() -> void:
	if _surrender_confirm > 0.0:
		_surrender_confirm = 0.0
		surrender_requested.emit()
	else:
		_surrender_confirm = 2.5
		queue_redraw()

func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	if font == null:
		return

	# --- TOP-LEFT: Player Vital Bars ---
	_draw_bar(Rect2(10.0, 8.0, 108.0, 8.0), player_hp / player_max_hp, player_hp_trail / player_max_hp, Color(0.84, 0.18, 0.22), Color(0.95, 0.90, 0.80))
	_draw_bar(Rect2(10.0, 18.0, 88.0, 4.5), player_stamina / player_max_stamina, 0.0, Color(0.56, 0.82, 0.34), Color.TRANSPARENT)
	var ex_col: Color = Color(1.0, 0.72 + 0.24 * sin(_time * 16.0), 0.18) if player_ex >= 100.0 else Color(0.92, 0.56, 0.16)
	_draw_bar(Rect2(10.0, 24.5, 68.0, 4.0), player_ex / 100.0, 0.0, ex_col, Color.TRANSPARENT)
	if player_ex >= 100.0 and GameState.has_move("shatter_finisher"):
		draw_string(font, Vector2(82.0, 29.0), "EX!", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(1.0, 0.90, 0.30))

	# Weapon & Enchant badge
	var e_col: Color = Color(0.76, 0.74, 0.70)
	if enchant_id == "pyre": e_col = Color(1.0, 0.48, 0.16)
	elif enchant_id == "cryo": e_col = Color(0.32, 0.90, 1.0)
	elif enchant_id == "volt": e_col = Color(0.72, 0.48, 1.0)
	elif enchant_id == "venom": e_col = Color(0.36, 0.92, 0.48)
	var badge: String = weapon_label + (" [" + enchant_id.to_upper() + "]" if enchant_id != "none" else "")
	draw_rect(Rect2(10.0, 31.0, 114.0, 11.0), Color(0.08, 0.06, 0.09, 0.78))
	draw_rect(Rect2(10.0, 31.0, 114.0, 11.0), e_col * Color(1, 1, 1, 0.65), false, 1.0)
	draw_string(font, Vector2(14.0, 39.5), badge, HORIZONTAL_ALIGNMENT_LEFT, 108.0, 7, e_col)

	# --- TOP-CENTER: Boss Portrait Medallion + Bar ---
	var p_rect: Rect2 = Rect2(130.0, 4.0, 22.0, 22.0)
	draw_rect(p_rect, Color(0.08, 0.05, 0.10))
	draw_texture_rect(BOSS_PORTRAITS[boss_index], p_rect, false, Color.WHITE)
	draw_rect(p_rect, Color(1.0, 0.68, 0.24) if boss_phase == 2 else Color(0.68, 0.50, 0.32), false, 1.2)

	var b_rect: Rect2 = Rect2(156.0, 12.0, 198.0, 10.0)
	var title_txt: String = boss_name + (" · P2" if boss_phase == 2 else "")
	if boss_mutator_label != "" and boss_mutator_label != "STANDARD":
		title_txt += " [" + boss_mutator_label + "]"
	draw_string(font, Vector2(156.0, 10.0), title_txt, HORIZONTAL_ALIGNMENT_CENTER, 198.0, 7, Color(0.95, 0.86, 0.74))
	var b_fill: Color = Color(0.76, 0.22, 0.16) if boss_phase == 1 else Color(0.96, 0.36, 0.10)
	_draw_bar(b_rect, boss_hp / boss_max_hp, boss_hp_trail / boss_max_hp, b_fill, Color(1.0, 0.92, 0.78))
	draw_line(Vector2(255.0, 11.0), Vector2(255.0, 23.0), Color(1.0, 0.85, 0.35, 0.9), 1.5)
	_draw_bar(Rect2(180.0, 24.0, 148.0, 3.5), boss_poise / boss_max_poise, 0.0, Color(1.0, 0.82, 0.26), Color.TRANSPARENT)
	if boss_burning:
		draw_string(font, Vector2(156.0, 34.0), "BURN", HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(1.0, 0.48, 0.14))
	if boss_chilled:
		draw_string(font, Vector2(328.0, 34.0), "CHILL", HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(0.35, 0.92, 1.0))

	# --- TOP-RIGHT: Sand Vessel + Aura + Gauntlet/Endless Mode Tag ---
	var pulse_s: float = 1.0 + vessel_pulse * 0.28
	var v_rect: Rect2 = Rect2(368.0, 7.0, 104.0, 13.0)
	draw_rect(v_rect, Color(0.08, 0.06, 0.09, 0.82))
	draw_rect(v_rect, Color(0.92, 0.68, 0.28, 0.85), false, 1.0)
	var hx: float = 376.0
	var hy: float = 13.5
	var hr: float = 3.5 * pulse_s
	draw_colored_polygon(PackedVector2Array([Vector2(hx - hr * 0.8, hy - hr), Vector2(hx + hr * 0.8, hy - hr), Vector2(hx, hy)]), Color(0.92, 0.42, 0.22))
	draw_colored_polygon(PackedVector2Array([Vector2(hx, hy), Vector2(hx - hr * 0.8, hy + hr), Vector2(hx + hr * 0.8, hy + hr)]), Color(1.0, 0.72, 0.32))
	draw_string(font, Vector2(384.0, 16.8), GameState.format_num(vessel_sand_display), HORIZONTAL_ALIGNMENT_RIGHT, 84.0, 8, Color(1.0, 0.88, 0.56))

	# Aura pill + Mode tag
	draw_rect(Rect2(368.0, 22.0, 76.0, 12.0), Color(0.08, 0.06, 0.09, 0.76))
	draw_string(font, Vector2(368.0, 31.0), "%s | AURA %s" % [mode_tag, GameState.format_num(vessel_aura_display)], HORIZONTAL_ALIGNMENT_CENTER, 76.0, 6, Color(0.96, 0.86, 0.58))

	draw_rect(_touch_btn_rect, Color(0.14, 0.11, 0.16, 0.80))
	draw_rect(_touch_btn_rect, Color(0.85, 0.70, 0.42, 0.75) if _touch_enabled else Color(0.45, 0.42, 0.46), false, 1.0)
	draw_string(font, Vector2(_touch_btn_rect.position.x, _touch_btn_rect.position.y + 10.0), "PAD" if _touch_enabled else "KEY", HORIZONTAL_ALIGNMENT_CENTER, _touch_btn_rect.size.x, 6, Color(0.95, 0.88, 0.72))

	# 2-Tap Surrender / Cash-Out button
	var s_arm: bool = _surrender_confirm > 0.0
	draw_rect(_surrender_rect, Color(0.44, 0.12, 0.14, 0.90) if s_arm else Color(0.14, 0.09, 0.12, 0.78))
	draw_rect(_surrender_rect, Color(1.0, 0.36, 0.28) if s_arm else Color(0.68, 0.34, 0.30, 0.75), false, 1.0)
	draw_string(font, Vector2(_surrender_rect.position.x, _surrender_rect.position.y + 10.0), "QUIT?" if s_arm else "SURRENDER", HORIZONTAL_ALIGNMENT_CENTER, _surrender_rect.size.x, 6, Color(1.0, 0.90, 0.84) if s_arm else Color(0.92, 0.62, 0.56))

	# --- DYNAMIC AURA RANK & COMBO ---
	if combo_count >= 2 and combo_timer > 0.0:
		var ca: float = clampf(combo_timer / 0.6, 0.0, 1.0)
		draw_string(font, Vector2(12.0, 58.0), "%d HITS" % combo_count, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.84, 0.28, ca))
	if combo_count >= 2 or aura_rank_label != "D":
		draw_rect(Rect2(12.0, 63.0, 38.0, 13.0), Color(0.08, 0.05, 0.10, 0.72))
		draw_rect(Rect2(12.0, 63.0, 38.0, 13.0), aura_rank_color * Color(1, 1, 1, 0.8), false, 1.0)
		draw_string(font, Vector2(12.0, 73.0), "AURA " + aura_rank_label, HORIZONTAL_ALIGNMENT_CENTER, 38.0, 6, aura_rank_color)

	# --- DYNAMIC CALLOUT BANNER ---
	if banner_timer > 0.0 and banner_text != "":
		var ba: float = clampf(banner_timer * 2.0, 0.0, 1.0)
		draw_rect(Rect2(105.0, 48.0, 270.0, 20.0), Color(0.05, 0.03, 0.06, 0.76 * ba))
		draw_line(Vector2(105.0, 48.0), Vector2(375.0, 48.0), Color(banner_color.r, banner_color.g, banner_color.b, ba), 1.5)
		draw_line(Vector2(105.0, 68.0), Vector2(375.0, 68.0), Color(banner_color.r, banner_color.g, banner_color.b, ba), 1.5)
		draw_string(font, Vector2(105.0, 62.0), banner_text, HORIZONTAL_ALIGNMENT_CENTER, 270.0, 9, Color(banner_color.r, banner_color.g, banner_color.b, ba))

	# --- LORE INTERLUDE BANNER (Boss N -> N+1 transition) ---
	if interlude_timer > 0.0 and interlude_lines.size() >= 2:
		var ia: float = clampf(interlude_timer * 1.8, 0.0, 1.0)
		draw_rect(Rect2(48.0, 88.0, 384.0, 46.0), Color(0.04, 0.025, 0.06, 0.90 * ia))
		draw_rect(Rect2(48.0, 88.0, 384.0, 46.0), Color(0.95, 0.72, 0.30, 0.85 * ia), false, 1.4)
		draw_texture_rect(BOSS_PORTRAITS[interlude_boss_idx], Rect2(56.0, 95.0, 32.0, 32.0), false, Color(1, 1, 1, ia))
		draw_string(font, Vector2(96.0, 108.0), interlude_lines[0], HORIZONTAL_ALIGNMENT_LEFT, 324.0, 7, Color(1.0, 0.88, 0.56, ia))
		draw_string(font, Vector2(96.0, 122.0), interlude_lines[1], HORIZONTAL_ALIGNMENT_LEFT, 324.0, 7, Color(0.84, 0.90, 1.0, ia))

	# --- SKIPPABLE 2-LINE CLASH INTRO ---
	if clash_timer > 0.0 and clash_lines.size() >= 2 and interlude_timer <= 0.0:
		var qa: float = clampf(clash_timer * 2.5, 0.0, 1.0)
		draw_rect(Rect2(54.0, 44.0, 372.0, 31.0), Color(0.05, 0.03, 0.05, 0.82 * qa))
		draw_rect(Rect2(54.0, 44.0, 372.0, 31.0), Color(0.86, 0.56, 0.24, 0.75 * qa), false, 1.0)
		draw_string(font, Vector2(62.0, 57.0), clash_lines[0], HORIZONTAL_ALIGNMENT_LEFT, 356.0, 7, Color(1.0, 0.62, 0.42, qa))
		draw_string(font, Vector2(62.0, 69.0), clash_lines[1], HORIZONTAL_ALIGNMENT_LEFT, 356.0, 7, Color(0.95, 0.90, 0.78, qa))

	# --- FLOATING POPUPS ---
	for pop: Dictionary in popups:
		var p_alpha: float = clampf(float(pop["life"]) / float(pop["max_life"]), 0.0, 1.0)
		var pc: Color = pop["color"]
		pc.a = p_alpha
		var p_pos: Vector2 = pop["pos"] - Vector2(30.0, 0.0)
		var fs: int = maxi(7, int(roundf(8.0 * float(pop["scale"]))))
		draw_string(font, p_pos + Vector2(1.0, 1.0), String(pop["text"]), HORIZONTAL_ALIGNMENT_CENTER, 60.0, fs, Color(0.0, 0.0, 0.0, p_alpha * 0.85))
		draw_string(font, p_pos, String(pop["text"]), HORIZONTAL_ALIGNMENT_CENTER, 60.0, fs, pc)

func _draw_bar(rect: Rect2, fill_ratio: float, trail_ratio: float, fill_col: Color, trail_col: Color) -> void:
	draw_rect(rect, Color(0.07, 0.05, 0.08, 0.88))
	if trail_ratio > 0.001:
		draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(trail_ratio, 0.0, 1.0), rect.size.y)), trail_col)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(fill_ratio, 0.0, 1.0), rect.size.y)), fill_col)
	draw_rect(rect, Color(0.56, 0.46, 0.34, 0.9), false, 1.0)

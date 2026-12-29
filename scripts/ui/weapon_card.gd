class_name WeaponCard
extends Control

signal action_clicked(weapon_id: String)
signal enchant_clicked(weapon_id: String, enchant_id: String)

const TEX_GAUNTLETS: Texture2D = preload("res://assets/ui_icons/gauntlets.png")
const TEX_GREATSWORD: Texture2D = preload("res://assets/ui_icons/greatsword.png")
const TEX_PYRE: Texture2D = preload("res://assets/ui_icons/pyre.png")
const TEX_CRYO: Texture2D = preload("res://assets/ui_icons/cryo.png")

var weapon_id: String = "gauntlets"
var _time: float = 0.0
var _last_tap_ms: int = -1000

var _buy_rect: Rect2 = Rect2()
var _pyre_rect: Rect2 = Rect2()
var _cryo_rect: Rect2 = Rect2()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(140.0, 108.0)

func setup(w_id: String) -> void:
	weapon_id = w_id
	queue_redraw()

func _process(delta: float) -> void:
	_time += delta
	if visible:
		queue_redraw()

func _gui_input(event: InputEvent) -> void:
	var pos: Vector2 = Vector2(-999.0, -999.0)
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			pos = mb.position
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			pos = st.position
	if pos.x < -500.0:
		return
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _last_tap_ms < 140:
		accept_event()
		return
	_last_tap_ms = now_ms

	if GameState.has_weapon(weapon_id):
		if _pyre_rect.has_point(pos) and GameState.has_enchant("pyre"):
			enchant_clicked.emit(weapon_id, "pyre")
			accept_event()
			return
		if _cryo_rect.has_point(pos) and GameState.has_enchant("cryo"):
			enchant_clicked.emit(weapon_id, "cryo")
			accept_event()
			return
	if _buy_rect.has_point(pos):
		action_clicked.emit(weapon_id)
		accept_event()

func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	if font == null:
		return

	var owned: bool = GameState.has_weapon(weapon_id)
	var eq_slot: int = GameState.equipped_weapons.find(weapon_id)
	var enchant_id: String = GameState.get_weapon_enchant(weapon_id)
	var accent: Color = Color(1.0, 0.48, 0.14) if enchant_id == "pyre" else (Color(0.32, 0.90, 1.0) if enchant_id == "cryo" else (Color(0.95, 0.72, 0.30) if weapon_id == "greatsword" else Color(0.76, 0.78, 0.86)))
	var cost: float = GameState.get_weapon_cost(weapon_id)
	var can_buy: bool = (not owned) and GameState.sand >= cost

	# Card frame
	var rect: Rect2 = Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.08, 0.06, 0.10, 0.96))
	draw_rect(rect, accent if (owned or can_buy) else Color(0.34, 0.28, 0.34), false, 1.6)
	# Corner bevel rivets
	for cp: Vector2 in [Vector2(3, 3), Vector2(size.x - 3, 3), Vector2(3, size.y - 3), Vector2(size.x - 3, size.y - 3)]:
		draw_circle(cp, 1.4, accent * Color(1, 1, 1, 0.75))

	# Artwork showcase panel
	var art_rect: Rect2 = Rect2(6.0, 17.0, size.x - 12.0, size.y * 0.42)
	draw_rect(art_rect, Color(0.045, 0.035, 0.06))
	var art_c: Vector2 = art_rect.position + art_rect.size * 0.5
	# Forge radial backlight (stays neatly inside the art frame!)
	draw_circle(art_c, art_rect.size.y * 0.43, Color(accent.r, accent.g, accent.b, 0.16 + 0.04 * sin(_time * 4.0)))
	draw_rect(art_rect, accent * Color(1, 1, 1, 0.35), false, 1.0)

	# Title + Slot ribbon
	var w_name: String = "IRON GAUNTLETS" if weapon_id == "gauntlets" else "EXECUTIONER BLADE"
	draw_string(font, Vector2(6.0, 12.5), w_name, HORIZONTAL_ALIGNMENT_LEFT, size.x - 42.0, 7, Color(0.98, 0.92, 0.80))
	if eq_slot >= 0:
		var rib: Rect2 = Rect2(size.x - 36.0, 3.5, 31.0, 10.0)
		draw_rect(rib, Color(0.28, 0.19, 0.10))
		draw_rect(rib, Color(1.0, 0.82, 0.30), false, 1.0)
		draw_string(font, Vector2(rib.position.x, rib.position.y + 8.0), "S%d" % (eq_slot + 1), HORIZONTAL_ALIGNMENT_CENTER, rib.size.x, 6, Color(1.0, 0.90, 0.48))

	# --- REAL CC0 PIXEL-ART WEAPON SPRITE ---
	var bob: float = sin(_time * 3.0) * 1.8
	var w_tex: Texture2D = TEX_GAUNTLETS if weapon_id == "gauntlets" else TEX_GREATSWORD
	var ico_sz: float = minf(art_rect.size.y * 0.86, 52.0)
	draw_texture_rect(w_tex, Rect2(art_c.x - ico_sz * 0.5, art_c.y - ico_sz * 0.5 + bob, ico_sz, ico_sz), false, Color.WHITE)
	if enchant_id == "pyre":
		draw_texture_rect(TEX_PYRE, Rect2(art_c.x + ico_sz * 0.25, art_c.y - ico_sz * 0.52 + bob * 0.5, 16.0, 16.0), false, Color(1.0, 1.0, 1.0, 0.88))
	elif enchant_id == "cryo":
		draw_texture_rect(TEX_CRYO, Rect2(art_c.x + ico_sz * 0.25, art_c.y - ico_sz * 0.52 + bob * 0.5, 16.0, 16.0), false, Color(1.0, 1.0, 1.0, 0.88))
	if enchant_id != "none":
		_draw_card_enchant_fx(art_c, enchant_id, 1.0)

	# --- 3 VISUAL STAT BARS (SPD, RNG, SAND) ---
	var sy: float = art_rect.end.y + 7.0
	var spd_v: float = 0.92 if weapon_id == "gauntlets" else 0.46
	var rng_v: float = 0.38 if weapon_id == "gauntlets" else 0.94
	var snd_v: float = 0.68 if weapon_id == "gauntlets" else 0.92
	_draw_stat_bar("SPD", spd_v, Vector2(6.0, sy), size.x - 12.0, Color(0.45, 0.92, 0.62), font)
	_draw_stat_bar("RNG", rng_v, Vector2(6.0, sy + 9.0), size.x - 12.0, Color(0.42, 0.84, 1.0), font)
	_draw_stat_bar("SND", snd_v, Vector2(6.0, sy + 18.0), size.x - 12.0, Color(1.0, 0.72, 0.28), font)

	# --- BOTTOM CONTROLS: Enchant Sockets + Action Button ---
	var bot_y: float = size.y - 20.0
	if owned:
		_pyre_rect = Rect2(6.0, bot_y, 34.0, 15.0)
		_cryo_rect = Rect2(43.0, bot_y, 34.0, 15.0)
		_draw_socket(_pyre_rect, "PYRE", Color(1.0, 0.48, 0.14), GameState.has_enchant("pyre"), enchant_id == "pyre", font)
		_draw_socket(_cryo_rect, "CRYO", Color(0.32, 0.90, 1.0), GameState.has_enchant("cryo"), enchant_id == "cryo", font)
		_buy_rect = Rect2(81.0, bot_y, size.x - 87.0, 15.0)
		var b_lbl: String = "ACTIVE" if eq_slot >= 0 else "EQUIP"
		draw_rect(_buy_rect, Color(0.20, 0.16, 0.22) if eq_slot >= 0 else Color(0.36, 0.24, 0.10))
		draw_rect(_buy_rect, accent if eq_slot < 0 else Color(0.55, 0.50, 0.45), false, 1.0)
		draw_string(font, Vector2(_buy_rect.position.x, _buy_rect.position.y + 10.5), b_lbl, HORIZONTAL_ALIGNMENT_CENTER, _buy_rect.size.x, 6, Color(0.95, 0.88, 0.72) if eq_slot >= 0 else Color(1.0, 0.92, 0.54))
	else:
		_pyre_rect = Rect2()
		_cryo_rect = Rect2()
		_buy_rect = Rect2(6.0, bot_y, size.x - 12.0, 15.0)
		draw_rect(_buy_rect, Color(0.42, 0.24, 0.10) if can_buy else Color(0.15, 0.12, 0.18))
		draw_rect(_buy_rect, Color(1.0, 0.78, 0.28) if can_buy else Color(0.36, 0.30, 0.34), false, 1.2)
		draw_string(font, Vector2(_buy_rect.position.x, _buy_rect.position.y + 10.5), "FORGE · %s SAND" % GameState.format_num(cost), HORIZONTAL_ALIGNMENT_CENTER, _buy_rect.size.x, 7, Color(1.0, 0.92, 0.58) if can_buy else Color(0.60, 0.54, 0.56))

func _draw_stat_bar(lbl: String, val: float, pos: Vector2, width: float, col: Color, font: Font) -> void:
	draw_string(font, pos + Vector2(0.0, 5.5), lbl, HORIZONTAL_ALIGNMENT_LEFT, 24.0, 6, Color(0.76, 0.72, 0.68))
	var bx: float = pos.x + 24.0
	var bw: float = maxf(20.0, width - 24.0)
	draw_rect(Rect2(bx, pos.y + 1.0, bw, 4.5), Color(0.14, 0.11, 0.17))
	draw_rect(Rect2(bx, pos.y + 1.0, bw * clampf(val, 0.0, 1.0), 4.5), col)

func _draw_socket(r: Rect2, lbl: String, col: Color, unlocked: bool, slotted: bool, font: Font) -> void:
	var bg: Color = col * Color(0.35, 0.35, 0.35, 1.0) if slotted else (Color(0.14, 0.11, 0.16) if unlocked else Color(0.09, 0.08, 0.10))
	var bd: Color = col if (slotted or unlocked) else Color(0.30, 0.26, 0.30)
	draw_rect(r, bg)
	draw_rect(r, bd, false, 1.4 if slotted else 1.0)
	draw_string(font, Vector2(r.position.x, r.position.y + 10.5), lbl + ("*" if slotted else ""), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 6, col if unlocked else Color(0.42, 0.38, 0.42))

func _draw_gauntlets_art(c: Vector2, accent: Color, enchant_id: String) -> void:
	var bob: float = sin(_time * 3.4) * 1.6
	for side: float in [-1.0, 1.0]:
		var gc: Vector2 = c + Vector2(side * 19.0, bob * side)
		# Wrist cuff
		draw_rect(Rect2(gc.x - 8.0, gc.y + 5.0, 16.0, 7.0), Color(0.36, 0.24, 0.18))
		# Plated fist
		draw_rect(Rect2(gc.x - 10.0, gc.y - 9.0, 20.0, 15.0), Color(0.56, 0.58, 0.66))
		draw_rect(Rect2(gc.x - 10.0, gc.y - 9.0, 20.0, 15.0), Color(0.82, 0.84, 0.90), false, 1.0)
		# Knuckle spikes
		for kx: float in [-6.5, -2.0, 2.5, 7.0]:
			draw_colored_polygon(PackedVector2Array([
				gc + Vector2(kx - 2.0, -9.0),
				gc + Vector2(kx + 2.0, -9.0),
				gc + Vector2(kx, -14.5),
			]), accent if enchant_id != "none" else Color(0.82, 0.82, 0.88))
		_draw_card_enchant_fx(gc + Vector2(0.0, -6.0), enchant_id, side)

func _draw_greatsword_art(c: Vector2, accent: Color, enchant_id: String) -> void:
	var tilt: float = sin(_time * 2.5) * 0.04
	var dir: Vector2 = Vector2(cos(-0.22 + tilt), sin(-0.22 + tilt))
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	var hilt: Vector2 = c - dir * 32.0
	var tip: Vector2 = c + dir * 42.0
	# Grip & pommel
	draw_line(hilt - dir * 12.0, hilt, Color(0.34, 0.22, 0.16), 3.6)
	draw_circle(hilt - dir * 14.0, 3.2, Color(0.86, 0.66, 0.28))
	# Broad notched blade
	draw_colored_polygon(PackedVector2Array([
		hilt + perp * 5.0,
		tip + perp * 3.8,
		tip + dir * 10.0,
		tip - perp * 3.8,
		hilt - perp * 5.0,
	]), Color(0.48, 0.50, 0.58))
	# Fuller edge highlight
	draw_line(hilt + dir * 4.0, tip, Color(0.86, 0.88, 0.94), 1.6)
	# Heavy horned crossguard
	draw_line(hilt + perp * 11.0, hilt - perp * 11.0, Color(0.76, 0.62, 0.34), 3.8)
	if enchant_id != "none":
		draw_line(hilt + dir * 3.0, tip + dir * 4.0, accent, 2.2)
		_draw_card_enchant_fx(c + dir * 10.0, enchant_id, 1.0)

func _draw_card_enchant_fx(center: Vector2, enchant_id: String, seed_v: float) -> void:
	if enchant_id == "pyre":
		for i: int in range(5):
			var phase_t: float = fmod(_time * 2.4 + float(i) * 0.21 + seed_v, 1.0)
			var ep: Vector2 = center + Vector2(sin(_time * 6.0 + float(i) * 2.1) * 9.0, -phase_t * 18.0)
			draw_circle(ep, (1.0 - phase_t) * 3.2 + 0.8, Color(1.0, 0.52 + phase_t * 0.36, 0.12, 1.0 - phase_t))
	elif enchant_id == "cryo":
		for i: int in range(4):
			var a: float = _time * 1.4 + float(i) * (TAU * 0.25) + seed_v
			var cp: Vector2 = center + Vector2(cos(a) * 12.0, sin(a) * 6.0)
			draw_colored_polygon(PackedVector2Array([
				cp + Vector2(0.0, -4.0),
				cp + Vector2(2.5, 0.0),
				cp + Vector2(0.0, 4.0),
				cp + Vector2(-2.5, 0.0),
			]), Color(0.65, 0.96, 1.0, 0.88))

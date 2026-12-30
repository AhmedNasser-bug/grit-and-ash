class_name WeaponCard
extends Control

signal action_clicked(weapon_id: String)
signal enchant_clicked(weapon_id: String, enchant_id: String)

const W_ICONS: Dictionary = {
	"gauntlets": preload("res://assets/ui_icons/gauntlets.png"),
	"greatsword": preload("res://assets/ui_icons/greatsword.png"),
	"scythes": preload("res://assets/ui_icons/scythes.png"),
	"spear": preload("res://assets/ui_icons/spear.png"),
	"warhammer": preload("res://assets/ui_icons/warhammer.png"),
	"chakram": preload("res://assets/ui_icons/chakram.png"),
}

const E_ICONS: Dictionary = {
	"pyre": preload("res://assets/ui_icons/pyre.png"),
	"cryo": preload("res://assets/ui_icons/cryo.png"),
	"volt": preload("res://assets/ui_icons/volt.png"),
	"venom": preload("res://assets/ui_icons/venom.png"),
}

var weapon_id: String = "gauntlets"
var _time: float = 0.0
var _last_tap_ms: int = -1000

var _buy_rect: Rect2 = Rect2()
var _rune_rects: Dictionary = {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(118.0, 64.0)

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
		for eid: String in ["pyre", "cryo", "volt", "venom"]:
			if _rune_rects.has(eid):
				var rr: Rect2 = _rune_rects[eid] as Rect2
				if rr.has_point(pos) and GameState.has_enchant(eid):
					enchant_clicked.emit(weapon_id, eid)
					accept_event()
					return
	if _buy_rect.has_point(pos):
		action_clicked.emit(weapon_id)
		accept_event()

func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	if font == null:
		return

	var def: Dictionary = GameState.get_weapon_def(weapon_id)
	var owned: bool = GameState.has_weapon(weapon_id)
	var eq_slot: int = GameState.equipped_weapons.find(weapon_id)
	var enchant_id: String = GameState.get_weapon_enchant(weapon_id)
	var accent: Color = def.get("color", Color(0.85, 0.72, 0.36)) as Color
	if enchant_id != "none":
		accent = GameState.get_enchant_def(enchant_id).get("color", accent) as Color
	var cost: float = float(def.get("cost", 0.0))
	var can_buy: bool = (not owned) and GameState.sand >= cost

	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.06, 0.11, 0.96))
	draw_rect(Rect2(Vector2.ZERO, size), accent if (owned or can_buy) else Color(0.32, 0.27, 0.34), false, 1.4)

	# Title + Slot ribbon
	draw_string(font, Vector2(5.0, 10.5), String(def.get("short_name", weapon_id.to_upper())), HORIZONTAL_ALIGNMENT_LEFT, size.x - 32.0, 6, Color(0.98, 0.92, 0.80))
	if eq_slot >= 0:
		var rib: Rect2 = Rect2(size.x - 24.0, 2.5, 20.0, 9.5)
		draw_rect(rib, Color(0.28, 0.19, 0.10))
		draw_rect(rib, Color(1.0, 0.82, 0.30), false, 1.0)
		draw_string(font, Vector2(rib.position.x, rib.position.y + 7.5), "S%d" % (eq_slot + 1), HORIZONTAL_ALIGNMENT_CENTER, rib.size.x, 5, Color(1.0, 0.90, 0.48))

	# Artwork panel + real pixel icon
	var art_rect: Rect2 = Rect2(5.0, 13.5, size.x - 10.0, size.y * 0.40)
	draw_rect(art_rect, Color(0.045, 0.032, 0.065))
	var art_c: Vector2 = art_rect.position + art_rect.size * 0.5
	draw_circle(art_c, art_rect.size.y * 0.44, Color(accent.r, accent.g, accent.b, 0.16 + 0.04 * sin(_time * 4.0)))
	draw_rect(art_rect, accent * Color(1, 1, 1, 0.32), false, 1.0)
	if W_ICONS.has(weapon_id):
		var ico_sz: float = minf(art_rect.size.y * 0.88, 38.0)
		var bob: float = sin(_time * 3.0 + float(weapon_id.length())) * 1.4
		draw_texture_rect(W_ICONS[weapon_id] as Texture2D, Rect2(art_c.x - ico_sz * 0.5, art_c.y - ico_sz * 0.5 + bob, ico_sz, ico_sz), false, Color.WHITE if owned else Color(0.76, 0.72, 0.78, 0.86))
	if enchant_id != "none" and E_ICONS.has(enchant_id):
		draw_texture_rect(E_ICONS[enchant_id] as Texture2D, Rect2(art_rect.end.x - 16.0, art_rect.position.y + 2.0, 13.0, 13.0), false, Color.WHITE)

	# 3 compact stat bars
	var sy: float = art_rect.end.y + 4.0
	_draw_stat_bar("SPD", float(def.get("spd", 0.5)), Vector2(5.0, sy), size.x - 10.0, Color(0.45, 0.92, 0.62), font)
	_draw_stat_bar("RNG", float(def.get("rng", 0.5)), Vector2(5.0, sy + 7.5), size.x - 10.0, Color(0.42, 0.84, 1.0), font)
	_draw_stat_bar("SND", float(def.get("snd", 0.5)), Vector2(5.0, sy + 15.0), size.x - 10.0, Color(1.0, 0.72, 0.28), font)

	# Bottom controls: 4 tiny rune sockets + explicit FORGE/EQUIP button
	var bot_y: float = size.y - 16.5
	_rune_rects.clear()
	if owned:
		var rx: float = 5.0
		var r_w: float = 16.0
		var labels: Array[Array] = [
			["pyre", "P", Color(1.0, 0.48, 0.14)],
			["cryo", "C", Color(0.32, 0.90, 1.0)],
			["volt", "V", Color(0.72, 0.48, 1.0)],
			["venom", "A", Color(0.36, 0.92, 0.48)],
		]
		for row: Array in labels:
			var eid: String = String(row[0])
			var rr: Rect2 = Rect2(rx, bot_y, r_w, 12.5)
			_rune_rects[eid] = rr
			var unlocked: bool = GameState.has_enchant(eid)
			var slotted: bool = (enchant_id == eid)
			var rc: Color = row[2] as Color
			draw_rect(rr, rc * Color(0.35, 0.35, 0.35, 1.0) if slotted else (Color(0.14, 0.11, 0.16) if unlocked else Color(0.09, 0.08, 0.10)))
			draw_rect(rr, rc if (slotted or unlocked) else Color(0.30, 0.26, 0.30), false, 1.2 if slotted else 0.8)
			draw_string(font, Vector2(rr.position.x, rr.position.y + 9.2), String(row[1]), HORIZONTAL_ALIGNMENT_CENTER, rr.size.x, 5, rc if unlocked else Color(0.42, 0.38, 0.42))
			rx += r_w + 2.0

		_buy_rect = Rect2(rx + 2.0, bot_y, maxf(28.0, size.x - rx - 7.0), 12.5)
		var b_lbl: String = "ON" if eq_slot >= 0 else "EQUIP"
		draw_rect(_buy_rect, Color(0.20, 0.16, 0.22) if eq_slot >= 0 else Color(0.36, 0.24, 0.10))
		draw_rect(_buy_rect, accent if eq_slot < 0 else Color(0.55, 0.50, 0.45), false, 1.0)
		draw_string(font, Vector2(_buy_rect.position.x, _buy_rect.position.y + 9.2), b_lbl, HORIZONTAL_ALIGNMENT_CENTER, _buy_rect.size.x, 5, Color(0.95, 0.88, 0.72) if eq_slot >= 0 else Color(1.0, 0.92, 0.54))
	else:
		_buy_rect = Rect2(5.0, bot_y, size.x - 10.0, 12.5)
		draw_rect(_buy_rect, Color(0.42, 0.24, 0.10) if can_buy else Color(0.15, 0.12, 0.18))
		draw_rect(_buy_rect, Color(1.0, 0.78, 0.28) if can_buy else Color(0.36, 0.30, 0.34), false, 1.0)
		draw_string(font, Vector2(_buy_rect.position.x, _buy_rect.position.y + 9.2), "FORGE · %s" % GameState.format_num(cost), HORIZONTAL_ALIGNMENT_CENTER, _buy_rect.size.x, 6, Color(1.0, 0.92, 0.58) if can_buy else Color(0.60, 0.54, 0.56))

func _draw_stat_bar(lbl: String, val: float, pos: Vector2, width: float, col: Color, font: Font) -> void:
	draw_string(font, pos + Vector2(0.0, 4.8), lbl, HORIZONTAL_ALIGNMENT_LEFT, 20.0, 5, Color(0.76, 0.72, 0.68))
	var bx: float = pos.x + 20.0
	var bw: float = maxf(16.0, width - 20.0)
	draw_rect(Rect2(bx, pos.y + 0.8, bw, 3.8), Color(0.14, 0.11, 0.17))
	draw_rect(Rect2(bx, pos.y + 0.8, bw * clampf(val, 0.0, 1.0), 3.8), col)

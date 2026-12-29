class_name CrucibleOverlay
extends Control

signal rematch_requested()

var active_tab: String = "stats"
var is_victory: bool = false
var run_summary: Dictionary = {}

var _root_panel: PanelContainer
var _title_lbl: Label
var _sand_lbl: Label
var _summary_lbl: Label
var _tab_buttons: Dictionary[String, Button] = {}
var _items_box: VBoxContainer
var _cycle_lbl: Label
var _cycle_prev_btn: Button
var _cycle_next_btn: Button
var _reset_btn: Button
var _reset_confirm: bool = false
var _rematch_btn: Button

func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	GameState.sand_changed.connect(_on_sand_changed)
	GameState.progression_changed.connect(_refresh_all)

func open_overlay(victory: bool, summary: Dictionary) -> void:
	is_victory = victory
	run_summary = summary
	_reset_confirm = false
	_reset_btn.text = "RESET"
	visible = true
	_refresh_all()

func close_overlay() -> void:
	visible = false

func _make_style(bg: Color, border: Color, border_w: int = 1, radius: int = 3) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb

func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.04, 0.84)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	add_child(margin)

	_root_panel = PanelContainer.new()
	_root_panel.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.07, 0.11, 0.96), Color(0.84, 0.56, 0.24, 0.9), 2, 4))
	margin.add_child(_root_panel)

	var main_vbox: VBoxContainer = VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 5)
	_root_panel.add_child(main_vbox)

	# --- HEADER ---
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	main_vbox.add_child(header)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 11)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.42))
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title_lbl)

	_sand_lbl = Label.new()
	_sand_lbl.add_theme_font_size_override("font_size", 10)
	_sand_lbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.30))
	header.add_child(_sand_lbl)

	# --- RUN SUMMARY CHIPS ---
	_summary_lbl = Label.new()
	_summary_lbl.add_theme_font_size_override("font_size", 7)
	_summary_lbl.add_theme_color_override("font_color", Color(0.84, 0.78, 0.72))
	main_vbox.add_child(_summary_lbl)

	# --- TABS ---
	var tab_row: HBoxContainer = HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 4)
	main_vbox.add_child(tab_row)

	var tab_names: Array[Array] = [
		["stats", "STATS"],
		["moves", "MOVES"],
		["forge", "FORGE"],
		["mastery", "MASTERY"],
	]
	for t: Array in tab_names:
		var tid: String = String(t[0])
		var tlabel: String = String(t[1])
		var btn: Button = Button.new()
		btn.text = tlabel
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 8)
		btn.pressed.connect(func() -> void:
			active_tab = tid
			AudioSynth.play_sfx("ui_click", -4.0, 1.0)
			_refresh_all()
		)
		tab_row.add_child(btn)
		_tab_buttons[tid] = btn

	# --- SCROLLABLE CARDS ---
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main_vbox.add_child(scroll)

	_items_box = VBoxContainer.new()
	_items_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_items_box.add_theme_constant_override("separation", 3)
	scroll.add_child(_items_box)

	# --- FOOTER ---
	var footer: HBoxContainer = HBoxContainer.new()
	footer.add_theme_constant_override("separation", 6)
	main_vbox.add_child(footer)

	_cycle_prev_btn = Button.new()
	_cycle_prev_btn.text = "<"
	_cycle_prev_btn.add_theme_font_size_override("font_size", 8)
	_cycle_prev_btn.add_theme_stylebox_override("normal", _make_style(Color(0.16, 0.12, 0.18), Color(0.55, 0.44, 0.34)))
	_cycle_prev_btn.pressed.connect(func() -> void:
		GameState.select_cycle(GameState.selected_cycle - 1)
		AudioSynth.play_sfx("ui_click", -3.0, 0.92)
	)
	footer.add_child(_cycle_prev_btn)

	_cycle_lbl = Label.new()
	_cycle_lbl.add_theme_font_size_override("font_size", 8)
	_cycle_lbl.add_theme_color_override("font_color", Color(0.95, 0.84, 0.62))
	_cycle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_child(_cycle_lbl)

	_cycle_next_btn = Button.new()
	_cycle_next_btn.text = ">"
	_cycle_next_btn.add_theme_font_size_override("font_size", 8)
	_cycle_next_btn.add_theme_stylebox_override("normal", _make_style(Color(0.16, 0.12, 0.18), Color(0.55, 0.44, 0.34)))
	_cycle_next_btn.pressed.connect(func() -> void:
		GameState.select_cycle(GameState.selected_cycle + 1)
		AudioSynth.play_sfx("ui_click", -3.0, 1.12)
	)
	footer.add_child(_cycle_next_btn)

	_reset_btn = Button.new()
	_reset_btn.text = "RESET"
	_reset_btn.add_theme_font_size_override("font_size", 7)
	_reset_btn.add_theme_stylebox_override("normal", _make_style(Color(0.20, 0.10, 0.12), Color(0.60, 0.28, 0.28)))
	_reset_btn.pressed.connect(_on_reset_pressed)
	footer.add_child(_reset_btn)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)

	_rematch_btn = Button.new()
	_rematch_btn.text = "  REMATCH  "
	_rematch_btn.add_theme_font_size_override("font_size", 10)
	_rematch_btn.add_theme_color_override("font_color", Color(0.08, 0.05, 0.04))
	_rematch_btn.add_theme_stylebox_override("normal", _make_style(Color(0.98, 0.68, 0.20), Color(1.0, 0.90, 0.56), 2, 3))
	_rematch_btn.add_theme_stylebox_override("hover", _make_style(Color(1.0, 0.78, 0.32), Color(1.0, 0.96, 0.75), 2, 3))
	_rematch_btn.add_theme_stylebox_override("pressed", _make_style(Color(0.84, 0.50, 0.14), Color(1.0, 0.85, 0.45), 2, 3))
	_rematch_btn.pressed.connect(func() -> void:
		AudioSynth.play_sfx("weapon_swap", 0.0, 1.0)
		rematch_requested.emit()
	)
	footer.add_child(_rematch_btn)

func _on_reset_pressed() -> void:
	if not _reset_confirm:
		_reset_confirm = true
		_reset_btn.text = "SURE?"
		return
	_reset_confirm = false
	_reset_btn.text = "RESET"
	GameState.reset_save()
	AudioSynth.play_sfx("player_shatter", -4.0, 1.1)

func _on_sand_changed(_val: float) -> void:
	if visible:
		_sand_lbl.text = "SAND: %s (%s)" % [GameState.format_num(GameState.sand), GameState.get_cycle_sand_name()]

func _refresh_all() -> void:
	if not visible:
		return
	if is_victory:
		_title_lbl.text = "VAREK SHATTERED! · CYCLE %s" % GameState.get_cycle_roman()
		_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.32))
	else:
		_title_lbl.text = "VESSEL FILLED · ATTEMPT #%d" % maxi(1, GameState.attempts)
		_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.56, 0.34))

	_sand_lbl.text = "SAND: %s" % GameState.format_num(GameState.sand)

	var harvest: float = float(run_summary.get("harvested", 0.0))
	var parries: int = int(run_summary.get("parries", 0))
	var combo: int = int(run_summary.get("best_combo", 0))
	var hp_left: float = float(run_summary.get("boss_hp_pct", 100.0))
	_summary_lbl.text = "+%s Sand Harvested  ·  %d Parries  ·  Peak %d-Hit  ·  Boss HP: %d%%" % [
		GameState.format_num(harvest), parries, combo, int(roundf(hp_left))
	]

	for tid: String in _tab_buttons.keys():
		var btn: Button = _tab_buttons[tid]
		var is_active: bool = tid == active_tab
		var dot: String = " •" if GameState.has_affordable_in_tab(tid) else ""
		btn.text = tid.to_upper() + dot
		if is_active:
			btn.add_theme_stylebox_override("normal", _make_style(Color(0.30, 0.19, 0.12), Color(1.0, 0.76, 0.30), 2, 3))
			btn.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
		else:
			btn.add_theme_stylebox_override("normal", _make_style(Color(0.13, 0.10, 0.15), Color(0.42, 0.34, 0.28), 1, 3))
			btn.add_theme_color_override("font_color", Color(0.84, 0.78, 0.72) if dot != "" else Color(0.64, 0.58, 0.54))

	_cycle_lbl.text = "CYCLE %s" % GameState.get_cycle_roman()
	_cycle_prev_btn.disabled = GameState.selected_cycle <= 1
	_cycle_next_btn.disabled = GameState.selected_cycle >= GameState.highest_cycle_unlocked

	_rebuild_items()

func _clear_items() -> void:
	for c: Node in _items_box.get_children():
		c.queue_free()

func _rebuild_items() -> void:
	_clear_items()
	match active_tab:
		"stats":
			_build_stats_tab()
		"moves":
			_build_moves_tab()
		"forge":
			_build_forge_tab()
		"mastery":
			_build_mastery_tab()

func _add_card(title: String, desc: String, btn_text: String, affordable: bool, accent: Color, on_press: Callable, btn_disabled: bool = false) -> void:
	var card: PanelContainer = PanelContainer.new()
	var border_col: Color = accent if affordable else Color(0.32, 0.26, 0.28)
	card.add_theme_stylebox_override("panel", _make_style(Color(0.13, 0.10, 0.16, 0.95), border_col, 1, 3))
	_items_box.add_child(card)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	card.add_child(row)

	var text_col: VBoxContainer = VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.add_theme_constant_override("separation", 0)
	row.add_child(text_col)

	var tl: Label = Label.new()
	tl.text = title
	tl.add_theme_font_size_override("font_size", 8)
	tl.add_theme_color_override("font_color", Color(0.98, 0.92, 0.80))
	text_col.add_child(tl)

	var dl: Label = Label.new()
	dl.text = desc
	dl.add_theme_font_size_override("font_size", 7)
	dl.add_theme_color_override("font_color", Color(0.74, 0.68, 0.64))
	text_col.add_child(dl)

	var btn: Button = Button.new()
	btn.text = btn_text
	btn.disabled = btn_disabled or not affordable
	btn.custom_minimum_size = Vector2(78.0, 20.0)
	btn.add_theme_font_size_override("font_size", 7)
	if affordable and not btn_disabled:
		btn.add_theme_stylebox_override("normal", _make_style(Color(0.38, 0.22, 0.10), accent, 1, 2))
		btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.62))
	else:
		btn.add_theme_stylebox_override("normal", _make_style(Color(0.14, 0.12, 0.16), Color(0.30, 0.26, 0.28), 1, 2))
		btn.add_theme_color_override("font_color", Color(0.56, 0.52, 0.50))
	btn.pressed.connect(on_press)
	row.add_child(btn)

func _build_stats_tab() -> void:
	for def: Dictionary in GameState.STAT_DEFS:
		var id: String = String(def["id"])
		var lvl: int = GameState.get_stat_level(id)
		var max_l: int = int(def["max_level"])
		var cost: float = GameState.get_stat_cost(id)
		var title: String = "%s  Lv.%d" % [String(def["name"]), lvl]
		var maxed: bool = lvl >= max_l
		var btxt: String = "MAX" if maxed else "%s Sand" % GameState.format_num(cost)
		var can_buy: bool = not maxed and GameState.sand >= cost
		_add_card(title, String(def["desc"]), btxt, can_buy, Color(0.95, 0.72, 0.28), func() -> void:
			if GameState.buy_stat(id):
				AudioSynth.play_sfx("ui_upgrade", -2.0, 1.0)
		, maxed)

func _build_moves_tab() -> void:
	for def: Dictionary in GameState.MOVE_DEFS:
		var id: String = String(def["id"])
		var owned: bool = GameState.has_move(id)
		var cost: float = float(def["cost"])
		var btxt: String = "OWNED" if owned else "%s Sand" % GameState.format_num(cost)
		var can_buy: bool = not owned and GameState.sand >= cost
		_add_card(String(def["name"]), String(def["desc"]), btxt, can_buy, Color(0.45, 0.88, 1.0), func() -> void:
			if GameState.buy_move(id):
				AudioSynth.play_sfx("ui_upgrade", 0.0, 1.18)
		, owned)

func _build_forge_tab() -> void:
	var wh: Label = Label.new()
	wh.text = "— WEAPONS (Equip 2, Swap Mid-Combo) —"
	wh.add_theme_font_size_override("font_size", 7)
	wh.add_theme_color_override("font_color", Color(0.92, 0.74, 0.42))
	_items_box.add_child(wh)

	for def: Dictionary in GameState.WEAPON_DEFS:
		var wid: String = String(def["id"])
		var owned: bool = GameState.has_weapon(wid)
		var cost: float = float(def["cost"])
		var eq_slot: int = GameState.equipped_weapons.find(wid)
		var desc: String = String(def["desc"])
		if owned:
			var slot_tag: String = "SLOT %d" % (eq_slot + 1) if eq_slot >= 0 else "STOWED"
			var en: String = GameState.get_weapon_enchant(wid).to_upper()
			desc = "%s  ·  %s  ·  Enchant: %s" % [String(def["desc"]), slot_tag, en]
			_add_card(String(def["name"]), desc, "EQUIPPED" if eq_slot >= 0 else "EQUIP", eq_slot < 0, Color(0.92, 0.68, 0.96), func() -> void:
				GameState.equip_weapon_slot(1 if eq_slot == -1 else 0, wid)
				AudioSynth.play_sfx("weapon_swap", -2.0, 1.0)
			, eq_slot >= 0)
		else:
			_add_card(String(def["name"]), desc, "%s Sand" % GameState.format_num(cost), GameState.sand >= cost, Color(1.0, 0.76, 0.28), func() -> void:
				if GameState.buy_weapon(wid):
					AudioSynth.play_sfx("ui_upgrade", 0.0, 0.92)
			)

	var eh: Label = Label.new()
	eh.text = "— ELEMENTAL ENCHANTMENTS —"
	eh.add_theme_font_size_override("font_size", 7)
	eh.add_theme_color_override("font_color", Color(1.0, 0.62, 0.30))
	_items_box.add_child(eh)

	for def: Dictionary in GameState.ENCHANT_DEFS:
		var eid: String = String(def["id"])
		if eid == "none":
			continue
		var owned: bool = GameState.has_enchant(eid)
		var cost: float = float(def["cost"])
		var col: Color = def["color"]
		if not owned:
			_add_card(String(def["name"]), String(def["desc"]), "%s Sand" % GameState.format_num(cost), GameState.sand >= cost, col, func() -> void:
				if GameState.buy_enchant(eid):
					AudioSynth.play_sfx("pyre_ignite" if eid == "pyre" else "cryo_shatter", 0.0, 1.0)
			)
		else:
			# Let player bind this enchantment directly to Gauntlets or Greatsword!
			var card: PanelContainer = PanelContainer.new()
			card.add_theme_stylebox_override("panel", _make_style(Color(0.13, 0.10, 0.16, 0.95), col, 1, 3))
			_items_box.add_child(card)
			var row: HBoxContainer = HBoxContainer.new()
			row.add_theme_constant_override("separation", 4)
			card.add_child(row)
			var info: Label = Label.new()
			info.text = "%s — %s" % [String(def["name"]), String(def["desc"])]
			info.add_theme_font_size_override("font_size", 7)
			info.add_theme_color_override("font_color", col)
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(info)

			var g_on: bool = GameState.get_weapon_enchant("gauntlets") == eid
			var gb: Button = Button.new()
			gb.text = "GNT ✓" if g_on else "→ GNT"
			gb.add_theme_font_size_override("font_size", 7)
			gb.add_theme_stylebox_override("normal", _make_style(col * Color(0.35, 0.35, 0.35) if g_on else Color(0.16, 0.13, 0.18), col))
			gb.pressed.connect(func() -> void:
				GameState.set_weapon_enchant("gauntlets", "none" if g_on else eid)
				AudioSynth.play_sfx("ui_click", -2.0, 1.1)
			)
			row.add_child(gb)

			if GameState.has_weapon("greatsword"):
				var s_on: bool = GameState.get_weapon_enchant("greatsword") == eid
				var sb: Button = Button.new()
				sb.text = "GSW ✓" if s_on else "→ GSW"
				sb.add_theme_font_size_override("font_size", 7)
				sb.add_theme_stylebox_override("normal", _make_style(col * Color(0.35, 0.35, 0.35) if s_on else Color(0.16, 0.13, 0.18), col))
				sb.pressed.connect(func() -> void:
					GameState.set_weapon_enchant("greatsword", "none" if s_on else eid)
					AudioSynth.play_sfx("ui_click", -2.0, 1.1)
				)
				row.add_child(sb)

func _build_mastery_tab() -> void:
	for def: Dictionary in GameState.MASTERY_DEFS:
		var mid: String = String(def["id"])
		var target: float = float(def["target"])
		var prog: float = minf(target, GameState.get_mastery_progress(mid))
		var claimed: bool = GameState.is_mastery_claimed(mid)
		var claimable: bool = GameState.is_mastery_claimable(mid)
		var title: String = "%s  (%d/%d)" % [String(def["name"]), int(floorf(prog)), int(roundf(target))]
		var desc: String = "%s  ·  Reward: %s" % [String(def["desc"]), String(def["reward"])]
		var btxt: String = "ACTIVE" if claimed else ("CLAIM!" if claimable else "LOCKED")
		_add_card(title, desc, btxt, claimable, Color(1.0, 0.86, 0.28), func() -> void:
			if GameState.claim_mastery(mid):
				AudioSynth.play_sfx("parry_clang", -2.0, 1.05)
		, not claimable)

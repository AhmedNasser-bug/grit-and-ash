class_name CrucibleOverlay
extends Control

signal rematch_requested()

var active_tab: String = "tree"
var is_victory: bool = false
var run_summary: Dictionary = {}

var _title_lbl: Label
var _sand_lbl: Label
var _summary_lbl: Label
var _tab_buttons: Dictionary[String, Button] = {}

var _tree_page: VBoxContainer
var _skill_tree: SkillTreeCanvas
var _node_title_lbl: Label
var _node_desc_lbl: Label
var _node_buy_btn: Button

var _armory_page: VBoxContainer
var _card_gauntlets: WeaponCard
var _card_sword: WeaponCard
var _rune_pyre_btn: Button
var _rune_cryo_btn: Button

var _mastery_page: GridContainer

var _cycle_lbl: Label
var _cycle_prev_btn: Button
var _cycle_next_btn: Button
var _reset_btn: Button
var _reset_confirm: bool = false
var _rematch_btn: Button

var _selected_node_id: String = "attack_power"
var _selected_node_kind: String = "stat"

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

func show_tab(tab_id: String) -> void:
	active_tab = tab_id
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
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	return sb

func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.04, 0.86)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	add_child(margin)

	var root_panel: PanelContainer = PanelContainer.new()
	root_panel.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.07, 0.11, 0.96), Color(0.86, 0.58, 0.24, 0.9), 2, 4))
	margin.add_child(root_panel)

	var main_vbox: VBoxContainer = VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 4)
	root_panel.add_child(main_vbox)

	# HEADER
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	main_vbox.add_child(header)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 11)
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title_lbl)

	_sand_lbl = Label.new()
	_sand_lbl.add_theme_font_size_override("font_size", 10)
	_sand_lbl.add_theme_color_override("font_color", Color(1.0, 0.74, 0.30))
	header.add_child(_sand_lbl)

	_summary_lbl = Label.new()
	_summary_lbl.add_theme_font_size_override("font_size", 7)
	_summary_lbl.add_theme_color_override("font_color", Color(0.84, 0.78, 0.72))
	main_vbox.add_child(_summary_lbl)

	# 3 VISUAL TABS
	var tab_row: HBoxContainer = HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 4)
	main_vbox.add_child(tab_row)

	for t: Array in [["tree", "SKILL TREE"], ["armory", "ARMORY"], ["mastery", "MASTERY"]]:
		var tid: String = String(t[0])
		var btn: Button = Button.new()
		btn.text = String(t[1])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 8)
		btn.pressed.connect(func() -> void:
			active_tab = tid
			AudioSynth.play_sfx("ui_click", -4.0, 1.0)
			_refresh_all()
		)
		tab_row.add_child(btn)
		_tab_buttons[tid] = btn

	# CONTENT STACK
	var content_holder: Control = Control.new()
	content_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_vbox.add_child(content_holder)

	# --- TAB 1: INTERACTIVE SKILL TREE ---
	_tree_page = VBoxContainer.new()
	_tree_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tree_page.add_theme_constant_override("separation", 3)
	content_holder.add_child(_tree_page)

	_skill_tree = SkillTreeCanvas.new()
	_skill_tree.node_selected.connect(func(nid: String, nkind: String) -> void:
		_selected_node_id = nid
		_selected_node_kind = nkind
		_refresh_node_inspector()
	)
	_tree_page.add_child(_skill_tree)

	var inspector: PanelContainer = PanelContainer.new()
	inspector.add_theme_stylebox_override("panel", _make_style(Color(0.12, 0.09, 0.15), Color(0.62, 0.48, 0.30), 1, 3))
	_tree_page.add_child(inspector)

	var insp_row: HBoxContainer = HBoxContainer.new()
	insp_row.add_theme_constant_override("separation", 6)
	inspector.add_child(insp_row)

	var insp_txt: VBoxContainer = VBoxContainer.new()
	insp_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	insp_txt.add_theme_constant_override("separation", 0)
	insp_row.add_child(insp_txt)

	_node_title_lbl = Label.new()
	_node_title_lbl.add_theme_font_size_override("font_size", 8)
	_node_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	insp_txt.add_child(_node_title_lbl)

	_node_desc_lbl = Label.new()
	_node_desc_lbl.add_theme_font_size_override("font_size", 7)
	_node_desc_lbl.add_theme_color_override("font_color", Color(0.80, 0.75, 0.70))
	insp_txt.add_child(_node_desc_lbl)

	_node_buy_btn = Button.new()
	_node_buy_btn.custom_minimum_size = Vector2(92.0, 22.0)
	_node_buy_btn.add_theme_font_size_override("font_size", 8)
	_node_buy_btn.pressed.connect(_buy_selected_node)
	insp_row.add_child(_node_buy_btn)

	# --- TAB 2: ARMORY (VISUAL WEAPON CARDS + ELEMENTAL RUNE ALTAR) ---
	_armory_page = VBoxContainer.new()
	_armory_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_armory_page.add_theme_constant_override("separation", 4)
	content_holder.add_child(_armory_page)

	var cards_row: HBoxContainer = HBoxContainer.new()
	cards_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards_row.add_theme_constant_override("separation", 8)
	_armory_page.add_child(cards_row)

	_card_gauntlets = WeaponCard.new()
	_card_gauntlets.setup("gauntlets")
	_card_gauntlets.action_clicked.connect(_on_weapon_card_action)
	_card_gauntlets.enchant_clicked.connect(_on_weapon_card_enchant)
	cards_row.add_child(_card_gauntlets)

	_card_sword = WeaponCard.new()
	_card_sword.setup("greatsword")
	_card_sword.action_clicked.connect(_on_weapon_card_action)
	_card_sword.enchant_clicked.connect(_on_weapon_card_enchant)
	cards_row.add_child(_card_sword)

	var rune_bar: HBoxContainer = HBoxContainer.new()
	rune_bar.add_theme_constant_override("separation", 8)
	_armory_page.add_child(rune_bar)

	_rune_pyre_btn = Button.new()
	_rune_pyre_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rune_pyre_btn.add_theme_font_size_override("font_size", 7)
	_rune_pyre_btn.pressed.connect(func() -> void:
		if not GameState.has_enchant("pyre") and GameState.buy_enchant("pyre"):
			AudioSynth.play_sfx("pyre_ignite", 0.0, 1.0)
	)
	rune_bar.add_child(_rune_pyre_btn)

	_rune_cryo_btn = Button.new()
	_rune_cryo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rune_cryo_btn.add_theme_font_size_override("font_size", 7)
	_rune_cryo_btn.pressed.connect(func() -> void:
		if not GameState.has_enchant("cryo") and GameState.buy_enchant("cryo"):
			AudioSynth.play_sfx("cryo_shatter", 0.0, 1.0)
	)
	rune_bar.add_child(_rune_cryo_btn)

	# --- TAB 3: 3x2 TROPHY MEDALLIONS ---
	_mastery_page = GridContainer.new()
	_mastery_page.columns = 3
	_mastery_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mastery_page.add_theme_constant_override("h_separation", 6)
	_mastery_page.add_theme_constant_override("v_separation", 6)
	content_holder.add_child(_mastery_page)

	# FOOTER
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
	_rematch_btn.pressed.connect(func() -> void:
		AudioSynth.play_sfx("weapon_swap", 0.0, 1.0)
		rematch_requested.emit()
	)
	footer.add_child(_rematch_btn)

func demo_select_node(nid: String) -> void:
	if _skill_tree != null:
		_skill_tree.select_node(nid)

func demo_buy_selected() -> void:
	_buy_selected_node()

func _buy_selected_node() -> void:
	var ok: bool = false
	if _selected_node_kind == "stat":
		ok = GameState.buy_stat(_selected_node_id)
	else:
		ok = GameState.buy_move(_selected_node_id)
	if ok:
		_skill_tree.spawn_upgrade_burst(_selected_node_id)
		AudioSynth.play_sfx("ui_upgrade", 0.0, 1.08)

func _on_weapon_card_action(w_id: String) -> void:
	if not GameState.has_weapon(w_id):
		if GameState.buy_weapon(w_id):
			AudioSynth.play_sfx("ui_upgrade", 0.0, 0.92)
	else:
		var slot: int = GameState.equipped_weapons.find(w_id)
		if slot < 0:
			GameState.equip_weapon_slot(1, w_id)
			AudioSynth.play_sfx("weapon_swap", -2.0, 1.0)

func _on_weapon_card_enchant(w_id: String, e_id: String) -> void:
	var cur: String = GameState.get_weapon_enchant(w_id)
	GameState.set_weapon_enchant(w_id, "none" if cur == e_id else e_id)
	AudioSynth.play_sfx("pyre_ignite" if e_id == "pyre" else "cryo_shatter", -2.0, 1.0)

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
		_sand_lbl.text = "SAND: %s" % GameState.format_num(GameState.sand)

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
	_summary_lbl.text = "+%s Sand Harvested  ·  %d Parries  ·  Peak %d-Hit  ·  Boss HP: %d%%" % [
		GameState.format_num(float(run_summary.get("harvested", 0.0))),
		int(run_summary.get("parries", 0)),
		int(run_summary.get("best_combo", 0)),
		int(roundf(float(run_summary.get("boss_hp_pct", 100.0)))),
	]

	for tid: String in _tab_buttons.keys():
		var btn: Button = _tab_buttons[tid]
		var dot_on: bool = false
		if tid == "tree":
			dot_on = GameState.has_affordable_in_tab("stats") or GameState.has_affordable_in_tab("moves")
		elif tid == "armory":
			dot_on = GameState.has_affordable_in_tab("forge")
		else:
			dot_on = GameState.has_affordable_in_tab("mastery")
		var label: String = "SKILL TREE" if tid == "tree" else ("ARMORY" if tid == "armory" else "MASTERY")
		btn.text = label + (" •" if dot_on else "")
		if tid == active_tab:
			btn.add_theme_stylebox_override("normal", _make_style(Color(0.30, 0.19, 0.12), Color(1.0, 0.76, 0.30), 2, 3))
			btn.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
		else:
			btn.add_theme_stylebox_override("normal", _make_style(Color(0.13, 0.10, 0.15), Color(0.42, 0.34, 0.28), 1, 3))
			btn.add_theme_color_override("font_color", Color(0.86, 0.80, 0.72) if dot_on else Color(0.64, 0.58, 0.54))

	_tree_page.visible = (active_tab == "tree")
	_armory_page.visible = (active_tab == "armory")
	_mastery_page.visible = (active_tab == "mastery")

	_refresh_node_inspector()
	_refresh_armory()
	_refresh_mastery()

	_cycle_lbl.text = "CYCLE %s" % GameState.get_cycle_roman()
	_cycle_prev_btn.disabled = GameState.selected_cycle <= 1
	_cycle_next_btn.disabled = GameState.selected_cycle >= GameState.highest_cycle_unlocked

func _refresh_node_inspector() -> void:
	if _selected_node_kind == "stat":
		var lvl: int = GameState.get_stat_level(_selected_node_id)
		var max_l: int = GameState.get_stat_max_level(_selected_node_id)
		var bcap: int = GameState.get_stat_boss_cap(_selected_node_id)
		var boss_capped: bool = GameState.is_stat_boss_capped(_selected_node_id)
		var cost: float = GameState.get_stat_cost(_selected_node_id)
		var name_s: String = _selected_node_id.to_upper()
		var desc_s: String = ""
		for def: Dictionary in GameState.STAT_DEFS:
			if String(def["id"]) == _selected_node_id:
				name_s = String(def["name"])
				desc_s = String(def["desc"])
				break
		_node_title_lbl.text = "%s  Lv.%d / %d" % [name_s, lvl, bcap]
		var maxed: bool = lvl >= max_l
		var aff: bool = (not maxed) and (not boss_capped) and GameState.sand >= cost
		if boss_capped:
			_node_desc_lbl.text = "Boss cap reached! Defeat Boss %d to expand cap" % GameState.highest_cycle_unlocked
			_node_buy_btn.text = "BEAT BOSS %d" % GameState.highest_cycle_unlocked
			_node_buy_btn.disabled = true
			_node_buy_btn.add_theme_stylebox_override("normal", _make_style(Color(0.24, 0.12, 0.10), Color(0.76, 0.36, 0.24)))
		else:
			_node_desc_lbl.text = desc_s
			_node_buy_btn.text = "MAX" if maxed else "FORGE · %s" % GameState.format_num(cost)
			_node_buy_btn.disabled = not aff
			_node_buy_btn.add_theme_stylebox_override("normal", _make_style(Color(0.42, 0.24, 0.10) if aff else Color(0.15, 0.12, 0.18), Color(1.0, 0.80, 0.30) if aff else Color(0.32, 0.28, 0.32)))
	else:
		var owned: bool = GameState.has_move(_selected_node_id)
		var locked: bool = GameState.is_move_boss_locked(_selected_node_id)
		var req_t: int = GameState.get_move_req_tier(_selected_node_id)
		var cost_m: float = GameState.get_move_cost(_selected_node_id)
		var name_m: String = _selected_node_id.to_upper()
		var desc_m: String = ""
		for def: Dictionary in GameState.MOVE_DEFS:
			if String(def["id"]) == _selected_node_id:
				name_m = String(def["name"])
				desc_m = String(def["desc"])
				break
		if locked:
			_node_title_lbl.text = "%s  [BOSS %d LOCKED]" % [name_m, req_t]
			_node_desc_lbl.text = "Defeat Boss %d to unlock this technique" % (req_t - 1)
			_node_buy_btn.text = "BEAT BOSS %d" % (req_t - 1)
			_node_buy_btn.disabled = true
			_node_buy_btn.add_theme_stylebox_override("normal", _make_style(Color(0.24, 0.12, 0.10), Color(0.76, 0.36, 0.24)))
		else:
			_node_title_lbl.text = name_m + ("  [UNLOCKED]" if owned else "")
			_node_desc_lbl.text = desc_m
			var aff_m: bool = (not owned) and GameState.sand >= cost_m
			_node_buy_btn.text = "OWNED ✓" if owned else "UNLOCK · %s" % GameState.format_num(cost_m)
			_node_buy_btn.disabled = not aff_m
			_node_buy_btn.add_theme_stylebox_override("normal", _make_style(Color(0.14, 0.34, 0.42) if aff_m else Color(0.15, 0.12, 0.18), Color(0.38, 0.90, 1.0) if aff_m else Color(0.32, 0.28, 0.32)))

func _refresh_armory() -> void:
	_card_gauntlets.queue_redraw()
	_card_sword.queue_redraw()

	var pyre_on: bool = GameState.has_enchant("pyre")
	var pyre_c: float = GameState.get_enchant_cost("pyre")
	_rune_pyre_btn.text = "PYRE RUNE ✓ (Click card to socket)" if pyre_on else "UNLOCK PYRE RUNE · %s Sand (Burning Dunes)" % GameState.format_num(pyre_c)
	_rune_pyre_btn.disabled = pyre_on or GameState.sand < pyre_c
	_rune_pyre_btn.add_theme_stylebox_override("normal", _make_style(Color(0.32, 0.14, 0.08) if (pyre_on or GameState.sand >= pyre_c) else Color(0.13, 0.10, 0.14), Color(1.0, 0.48, 0.14)))
	_rune_pyre_btn.add_theme_color_override("font_color", Color(1.0, 0.68, 0.36))

	var cryo_on: bool = GameState.has_enchant("cryo")
	var cryo_c: float = GameState.get_enchant_cost("cryo")
	_rune_cryo_btn.text = "CRYO RUNE ✓ (Click card to socket)" if cryo_on else "UNLOCK CRYO RUNE · %s Sand (x2.5 Shatter)" % GameState.format_num(cryo_c)
	_rune_cryo_btn.disabled = cryo_on or GameState.sand < cryo_c
	_rune_cryo_btn.add_theme_stylebox_override("normal", _make_style(Color(0.08, 0.24, 0.30) if (cryo_on or GameState.sand >= cryo_c) else Color(0.13, 0.10, 0.14), Color(0.32, 0.90, 1.0)))
	_rune_cryo_btn.add_theme_color_override("font_color", Color(0.56, 0.94, 1.0))

func _refresh_mastery() -> void:
	for c: Node in _mastery_page.get_children():
		c.queue_free()
	for def: Dictionary in GameState.MASTERY_DEFS:
		var mid: String = String(def["id"])
		var target: float = float(def["target"])
		var prog: float = minf(target, GameState.get_mastery_progress(mid))
		var claimed: bool = GameState.is_mastery_claimed(mid)
		var claimable: bool = GameState.is_mastery_claimable(mid)
		var accent: Color = Color(1.0, 0.86, 0.28) if (claimed or claimable) else Color(0.36, 0.30, 0.38)

		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _make_style(Color(0.14, 0.10, 0.16) if not claimed else Color(0.20, 0.16, 0.10), accent, 1, 3))
		_mastery_page.add_child(card)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 2)
		card.add_child(vb)

		var tl: Label = Label.new()
		tl.text = String(def["name"])
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tl.add_theme_font_size_override("font_size", 7)
		tl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56) if (claimed or claimable) else Color(0.86, 0.80, 0.74))
		vb.add_child(tl)

		var dl: Label = Label.new()
		dl.text = "%s\n%s" % [String(def["desc"]), String(def["reward"])]
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dl.add_theme_font_size_override("font_size", 6)
		dl.add_theme_color_override("font_color", Color(0.72, 0.68, 0.64))
		dl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.add_child(dl)

		var btn: Button = Button.new()
		btn.text = "ACTIVE ✓" if claimed else ("CLAIM!" if claimable else "%d / %d" % [int(floorf(prog)), int(roundf(target))])
		btn.disabled = not claimable
		btn.add_theme_font_size_override("font_size", 7)
		btn.add_theme_stylebox_override("normal", _make_style(Color(0.44, 0.28, 0.10) if claimable else Color(0.16, 0.13, 0.18), accent))
		btn.pressed.connect(func() -> void:
			if GameState.claim_mastery(mid):
				AudioSynth.play_sfx("parry_clang", -2.0, 1.08)
		)
		vb.add_child(btn)

class_name CrucibleOverlay
extends Control

signal rematch_requested()

const BOSS_PORTRAITS: Array[Texture2D] = [
	preload("res://assets/bosses/portrait_varek.png"),
	preload("res://assets/bosses/portrait_sera.png"),
	preload("res://assets/bosses/portrait_bram.png"),
	preload("res://assets/bosses/portrait_kaelen.png"),
	preload("res://assets/bosses/portrait_malakor.png"),
]

var is_victory: bool = false
var active_tab: String = "tree"  # "tree" | "armory" | "chronicle" | "mastery"
var run_summary: Dictionary = {}

var _selected_node_id: String = "attack_power"
var _selected_node_kind: String = "stat"
var _selected_boss_lore: int = 0
var _reset_confirm: bool = false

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
var _weapon_cards: Dictionary = {}
var _rune_btns: Dictionary = {}

var _chronicle_page: VBoxContainer
var _lore_portrait: TextureRect
var _lore_title_lbl: Label
var _lore_body_lbl: Label
var _lore_select_btn: Button
var _boss_chip_btns: Array[Button] = []

var _mastery_page: GridContainer
var _mode_btn: Button
var _rebirth_btn: Button
var _rebirth_confirm: bool = false
var _cycle_lbl: Label
var _cycle_prev_btn: Button
var _cycle_next_btn: Button
var _reset_btn: Button
var _rematch_btn: Button

func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	GameState.progression_changed.connect(_refresh_all)
	GameState.sand_changed.connect(_on_sand_changed)
	GameState.aura_changed.connect(_on_sand_changed)

func open_overlay(victory: bool, summary: Dictionary) -> void:
	is_victory = victory
	run_summary = summary
	_reset_confirm = false
	_reset_btn.text = "RESET"
	_rebirth_confirm = false
	_selected_boss_lore = clampi(GameState.current_boss_index, 0, BossRoster.count() - 1)
	visible = true
	_refresh_all()

func close_overlay() -> void:
	visible = false

func show_tab(tab_id: String) -> void:
	active_tab = tab_id
	_refresh_all()

func demo_select_node(nid: String) -> void:
	if _skill_tree != null:
		_skill_tree.select_node(nid)

func demo_buy_selected() -> void:
	_buy_selected_node()

func _make_style(bg: Color, border: Color, border_w: int = 1, radius: int = 2) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	return sb

func _build_ui() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = Color(0.03, 0.02, 0.045, 0.90)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var frame: PanelContainer = PanelContainer.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 10
	frame.offset_right = -10
	frame.offset_top = 6
	frame.offset_bottom = -6
	frame.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.065, 0.11, 0.97), Color(0.84, 0.56, 0.24), 2, 4))
	add_child(frame)

	var main_vbox: VBoxContainer = VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 3)
	frame.add_child(main_vbox)

	# HEADER
	var hdr: HBoxContainer = HBoxContainer.new()
	main_vbox.add_child(hdr)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 10)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.80, 0.34))
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(_title_lbl)

	_sand_lbl = Label.new()
	_sand_lbl.add_theme_font_size_override("font_size", 8)
	_sand_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.52))
	hdr.add_child(_sand_lbl)

	_summary_lbl = Label.new()
	_summary_lbl.add_theme_font_size_override("font_size", 6)
	_summary_lbl.add_theme_color_override("font_color", Color(0.80, 0.74, 0.68))
	main_vbox.add_child(_summary_lbl)

	# 4 VISUAL TABS
	var tab_row: HBoxContainer = HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 4)
	main_vbox.add_child(tab_row)
	for pair: Array in [
		["tree", "SKILL TREE"],
		["armory", "ARMORY (6)"],
		["chronicle", "CHRONICLE"],
		["mastery", "MASTERY"],
	]:
		var tid: String = String(pair[0])
		var btn: Button = Button.new()
		btn.text = String(pair[1])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 7)
		btn.pressed.connect(func() -> void:
			active_tab = tid
			AudioSynth.play_sfx("ui_click", -3.0, 1.05)
			_refresh_all()
		)
		tab_row.add_child(btn)
		_tab_buttons[tid] = btn

	var content_holder: Control = Control.new()
	content_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_vbox.add_child(content_holder)

	# --- TAB 1: PAN/ZOOM 5-BRANCH SKILL TREE ---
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
	_node_desc_lbl.add_theme_font_size_override("font_size", 6)
	_node_desc_lbl.add_theme_color_override("font_color", Color(0.80, 0.75, 0.70))
	insp_txt.add_child(_node_desc_lbl)

	_node_buy_btn = Button.new()
	_node_buy_btn.custom_minimum_size = Vector2(96.0, 22.0)
	_node_buy_btn.add_theme_font_size_override("font_size", 7)
	_node_buy_btn.pressed.connect(_buy_selected_node)
	insp_row.add_child(_node_buy_btn)

	# --- TAB 2: 6-WEAPON ARMORY + 4 RUNE ALTAR ---
	_armory_page = VBoxContainer.new()
	_armory_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_armory_page.add_theme_constant_override("separation", 3)
	content_holder.add_child(_armory_page)

	var cards_grid: GridContainer = GridContainer.new()
	cards_grid.columns = 3
	cards_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards_grid.add_theme_constant_override("h_separation", 4)
	cards_grid.add_theme_constant_override("v_separation", 3)
	_armory_page.add_child(cards_grid)

	for wdef: Dictionary in GameState.WEAPON_DEFS:
		var wid: String = String(wdef["id"])
		var wc: WeaponCard = WeaponCard.new()
		wc.setup(wid)
		wc.action_clicked.connect(_on_weapon_card_action)
		wc.enchant_clicked.connect(_on_weapon_card_enchant)
		cards_grid.add_child(wc)
		_weapon_cards[wid] = wc
		if wid == "gauntlets":
			_card_gauntlets = wc
		elif wid == "greatsword":
			_card_sword = wc

	var rune_bar: HBoxContainer = HBoxContainer.new()
	rune_bar.add_theme_constant_override("separation", 4)
	_armory_page.add_child(rune_bar)
	for edef: Dictionary in GameState.ENCHANT_DEFS:
		var eid: String = String(edef["id"])
		if eid == "none":
			continue
		var rb: Button = Button.new()
		rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rb.add_theme_font_size_override("font_size", 6)
		rb.pressed.connect(func() -> void:
			if not GameState.has_enchant(eid) and GameState.buy_enchant(eid):
				AudioSynth.play_sfx("pyre_ignite" if eid == "pyre" else ("volt_arc" if eid == "volt" else "cryo_shatter"), 0.0, 1.0)
		)
		rune_bar.add_child(rb)
		_rune_btns[eid] = rb

	# --- TAB 3: 5-BOSS CHRONICLE & LORE CODEX ---
	_chronicle_page = VBoxContainer.new()
	_chronicle_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_chronicle_page.add_theme_constant_override("separation", 4)
	content_holder.add_child(_chronicle_page)

	var chips_row: HBoxContainer = HBoxContainer.new()
	chips_row.add_theme_constant_override("separation", 4)
	_chronicle_page.add_child(chips_row)
	_boss_chip_btns.clear()
	for i: int in range(BossRoster.count()):
		var b: Dictionary = BossRoster.get_boss(i)
		var cb: Button = Button.new()
		cb.text = String(b["short_name"])
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.add_theme_font_size_override("font_size", 7)
		var cap_i: int = i
		cb.pressed.connect(func() -> void:
			_selected_boss_lore = cap_i
			AudioSynth.play_sfx("ui_click", -3.0, 1.06)
			_refresh_chronicle()
		)
		chips_row.add_child(cb)
		_boss_chip_btns.append(cb)

	var lore_panel: PanelContainer = PanelContainer.new()
	lore_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lore_panel.add_theme_stylebox_override("panel", _make_style(Color(0.11, 0.08, 0.14), Color(0.72, 0.54, 0.34), 1, 3))
	_chronicle_page.add_child(lore_panel)

	var lore_row: HBoxContainer = HBoxContainer.new()
	lore_row.add_theme_constant_override("separation", 8)
	lore_panel.add_child(lore_row)

	_lore_portrait = TextureRect.new()
	_lore_portrait.custom_minimum_size = Vector2(72.0, 72.0)
	_lore_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lore_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lore_row.add_child(_lore_portrait)

	var lore_txt_vb: VBoxContainer = VBoxContainer.new()
	lore_txt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lore_txt_vb.add_theme_constant_override("separation", 3)
	lore_row.add_child(lore_txt_vb)

	_lore_title_lbl = Label.new()
	_lore_title_lbl.add_theme_font_size_override("font_size", 9)
	_lore_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.44))
	lore_txt_vb.add_child(_lore_title_lbl)

	_lore_body_lbl = Label.new()
	_lore_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lore_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lore_body_lbl.add_theme_font_size_override("font_size", 7)
	_lore_body_lbl.add_theme_color_override("font_color", Color(0.86, 0.82, 0.78))
	lore_txt_vb.add_child(_lore_body_lbl)

	_lore_select_btn = Button.new()
	_lore_select_btn.add_theme_font_size_override("font_size", 7)
	_lore_select_btn.pressed.connect(func() -> void:
		GameState.select_boss_checkpoint(_selected_boss_lore)
		AudioSynth.play_sfx("weapon_swap", -2.0, 1.0)
		_refresh_chronicle()
	)
	lore_txt_vb.add_child(_lore_select_btn)

	# --- TAB 4: 3x2 MASTERY MEDALLIONS ---
	_mastery_page = GridContainer.new()
	_mastery_page.columns = 3
	_mastery_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mastery_page.add_theme_constant_override("h_separation", 6)
	_mastery_page.add_theme_constant_override("v_separation", 6)
	content_holder.add_child(_mastery_page)

	# FOOTER
	var footer: HBoxContainer = HBoxContainer.new()
	footer.add_theme_constant_override("separation", 5)
	main_vbox.add_child(footer)

	_mode_btn = Button.new()
	_mode_btn.add_theme_font_size_override("font_size", 7)
	_mode_btn.pressed.connect(func() -> void:
		var next_m: String = "endless" if GameState.game_mode == "story" else "story"
		GameState.set_game_mode(next_m)
		AudioSynth.play_sfx("aura_rank_up" if next_m == "endless" else "ui_click", -2.0, 1.0)
	)
	footer.add_child(_mode_btn)

	_rebirth_btn = Button.new()
	_rebirth_btn.add_theme_font_size_override("font_size", 6)
	_rebirth_btn.pressed.connect(_on_rebirth_pressed)
	footer.add_child(_rebirth_btn)

	_cycle_prev_btn = Button.new()
	_cycle_prev_btn.text = "<"
	_cycle_prev_btn.add_theme_font_size_override("font_size", 7)
	_cycle_prev_btn.pressed.connect(func() -> void:
		GameState.select_cycle(GameState.selected_cycle - 1)
		AudioSynth.play_sfx("ui_click", -3.0, 0.92)
	)
	footer.add_child(_cycle_prev_btn)

	_cycle_lbl = Label.new()
	_cycle_lbl.add_theme_font_size_override("font_size", 7)
	_cycle_lbl.add_theme_color_override("font_color", Color(0.95, 0.84, 0.62))
	footer.add_child(_cycle_lbl)

	_cycle_next_btn = Button.new()
	_cycle_next_btn.text = ">"
	_cycle_next_btn.add_theme_font_size_override("font_size", 7)
	_cycle_next_btn.pressed.connect(func() -> void:
		GameState.select_cycle(GameState.selected_cycle + 1)
		AudioSynth.play_sfx("ui_click", -3.0, 1.12)
	)
	footer.add_child(_cycle_next_btn)

	_reset_btn = Button.new()
	_reset_btn.text = "RESET"
	_reset_btn.add_theme_font_size_override("font_size", 6)
	_reset_btn.add_theme_stylebox_override("normal", _make_style(Color(0.20, 0.10, 0.12), Color(0.60, 0.28, 0.28)))
	_reset_btn.pressed.connect(_on_reset_pressed)
	footer.add_child(_reset_btn)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)

	_rematch_btn = Button.new()
	_rematch_btn.text = "  REMATCH  "
	_rematch_btn.add_theme_font_size_override("font_size", 9)
	_rematch_btn.add_theme_color_override("font_color", Color(0.08, 0.05, 0.04))
	_rematch_btn.add_theme_stylebox_override("normal", _make_style(Color(0.98, 0.68, 0.20), Color(1.0, 0.90, 0.56), 2, 3))
	_rematch_btn.pressed.connect(func() -> void:
		AudioSynth.play_sfx("weapon_swap", 0.0, 1.0)
		rematch_requested.emit()
	)
	footer.add_child(_rematch_btn)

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
	AudioSynth.play_sfx("pyre_ignite" if e_id == "pyre" else ("volt_arc" if e_id == "volt" else "cryo_shatter"), -2.0, 1.0)

func _on_rebirth_pressed() -> void:
	var rew: float = GameState.get_rebirth_soul_reward()
	if rew <= 0.0:
		return
	if not _rebirth_confirm:
		_rebirth_confirm = true
		_rebirth_btn.text = "ASCEND +%s?" % GameState.format_num(rew)
		return
	_rebirth_confirm = false
	if GameState.perform_rebirth():
		AudioSynth.play_sfx("aura_rank_up", 2.0, 1.15)
		_refresh_all()

func _on_reset_pressed() -> void:
	if not _reset_confirm:
		_reset_confirm = true
		_reset_btn.text = "SURE?"
		return
	_reset_confirm = false
	_reset_btn.text = "RESET"
	_rebirth_confirm = false
	GameState.reset_save()
	AudioSynth.play_sfx("player_shatter", -4.0, 1.1)

func _on_sand_changed(_val: float) -> void:
	if visible:
		_sand_lbl.text = "SAND: %s  |  AURA: %s  |  SOULS: %s" % [GameState.format_num(GameState.sand), GameState.format_num(GameState.aura), GameState.format_num(GameState.ascension_souls)]

func _refresh_all() -> void:
	if not visible:
		return
	var cur_b: Dictionary = BossRoster.get_boss(GameState.current_boss_index)
	if is_victory:
		_title_lbl.text = "%s SHATTERED! · CYCLE %s" % [String(cur_b["short_name"]), GameState.get_cycle_roman()]
		_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.32))
	else:
		_title_lbl.text = "VESSEL FILLED · ATTEMPT #%d" % maxi(1, GameState.attempts)
		_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.56, 0.34))

	_sand_lbl.text = "SAND: %s  |  AURA: %s  |  SOULS: %s" % [GameState.format_num(GameState.sand), GameState.format_num(GameState.aura), GameState.format_num(GameState.ascension_souls)]
	_summary_lbl.text = "+%s Sand · %d Parries · Peak %d-Hit · Evo T%d · Rebirth #%d (x%.2f) · Endless W%d" % [
		GameState.format_num(float(run_summary.get("harvested", 0.0))),
		int(run_summary.get("parries", 0)),
		int(run_summary.get("best_combo", 0)),
		GameState.get_fighter_evolution_tier(),
		GameState.rebirth_count,
		GameState.get_rebirth_mult(),
		GameState.endless_best_wave,
	]

	for tid: String in _tab_buttons.keys():
		var btn: Button = _tab_buttons[tid]
		var dot_on: bool = false
		if tid == "tree": dot_on = GameState.has_affordable_in_tab("stats") or GameState.has_affordable_in_tab("moves")
		elif tid == "armory": dot_on = GameState.has_affordable_in_tab("forge")
		elif tid == "mastery": dot_on = GameState.has_affordable_in_tab("mastery")
		var label: String = "SKILL TREE" if tid == "tree" else ("ARMORY (6)" if tid == "armory" else ("CHRONICLE" if tid == "chronicle" else "MASTERY"))
		btn.text = label + (" •" if dot_on else "")
		if tid == active_tab:
			btn.add_theme_stylebox_override("normal", _make_style(Color(0.30, 0.19, 0.12), Color(1.0, 0.76, 0.30), 2, 3))
			btn.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
		else:
			btn.add_theme_stylebox_override("normal", _make_style(Color(0.13, 0.10, 0.15), Color(0.42, 0.34, 0.28), 1, 3))
			btn.add_theme_color_override("font_color", Color(0.86, 0.80, 0.72) if dot_on else Color(0.64, 0.58, 0.54))

	_tree_page.visible = (active_tab == "tree")
	_armory_page.visible = (active_tab == "armory")
	_chronicle_page.visible = (active_tab == "chronicle")
	_mastery_page.visible = (active_tab == "mastery")

	_refresh_node_inspector()
	_refresh_armory()
	_refresh_chronicle()
	_refresh_mastery()

	var is_endless: bool = GameState.game_mode == "endless"
	_mode_btn.text = "MODE: ENDLESS" if is_endless else "MODE: STORY"
	_mode_btn.add_theme_stylebox_override("normal", _make_style(Color(0.28, 0.14, 0.38) if is_endless else Color(0.16, 0.12, 0.18), Color(0.76, 0.48, 1.0) if is_endless else Color(0.56, 0.44, 0.34)))
	_mode_btn.add_theme_color_override("font_color", Color(0.92, 0.82, 1.0) if is_endless else Color(0.94, 0.84, 0.64))

	var rew: float = GameState.get_rebirth_soul_reward()
	_rebirth_btn.disabled = rew <= 0.0
	if not _rebirth_confirm:
		_rebirth_btn.text = ("REBIRTH +%s" % GameState.format_num(rew)) if rew > 0.0 else "REBIRTH (LOCKED)"
	_rebirth_btn.add_theme_stylebox_override("normal", _make_style(Color(0.36, 0.16, 0.44) if rew > 0.0 else Color(0.14, 0.10, 0.16), Color(0.92, 0.62, 1.0) if rew > 0.0 else Color(0.36, 0.30, 0.38)))
	_rebirth_btn.add_theme_color_override("font_color", Color(1.0, 0.88, 1.0) if rew > 0.0 else Color(0.56, 0.50, 0.58))

	_cycle_lbl.text = "CYC %s" % GameState.get_cycle_roman()
	_cycle_prev_btn.disabled = GameState.selected_cycle <= 1
	_cycle_next_btn.disabled = GameState.selected_cycle >= GameState.highest_cycle_unlocked

func _refresh_node_inspector() -> void:
	if _selected_node_kind == "stat":
		var lvl: int = GameState.get_stat_level(_selected_node_id)
		var max_l: int = GameState.get_stat_max_level(_selected_node_id)
		var bcap: int = GameState.get_stat_boss_cap(_selected_node_id)
		var boss_capped: bool = GameState.is_stat_boss_capped(_selected_node_id)
		var cost: float = GameState.get_stat_cost(_selected_node_id)
		var cur_type: String = GameState.get_node_currency(_selected_node_id)
		var cur_lbl: String = "AURA" if cur_type == "aura" else "SAND"
		var n: Dictionary = GameState.get_tree_node(_selected_node_id)
		var name_s: String = String(n.get("name", _selected_node_id.to_upper()))
		var desc_s: String = String(n.get("desc", ""))
		_node_title_lbl.text = "%s  Lv.%d / %d" % [name_s, lvl, bcap]
		var maxed: bool = lvl >= max_l
		var aff: bool = GameState.can_afford_stat(_selected_node_id)
		if boss_capped:
			_node_desc_lbl.text = "Tier cap reached! Defeat the next boss to expand cap"
			_node_buy_btn.text = "BEAT BOSS %d" % GameState.get_effective_boss_tier()
			_node_buy_btn.disabled = true
			_node_buy_btn.add_theme_stylebox_override("normal", _make_style(Color(0.24, 0.12, 0.10), Color(0.76, 0.36, 0.24)))
		else:
			_node_desc_lbl.text = desc_s
			_node_buy_btn.text = "MAX" if maxed else ("FORGE %s · %s" % [cur_lbl, GameState.format_num(cost)])
			_node_buy_btn.disabled = not aff
			_node_buy_btn.add_theme_stylebox_override("normal", _make_style(Color(0.32, 0.16, 0.42) if (aff and cur_type == "aura") else (Color(0.42, 0.24, 0.10) if aff else Color(0.15, 0.12, 0.18)), Color(0.84, 0.56, 1.0) if (aff and cur_type == "aura") else (Color(1.0, 0.80, 0.30) if aff else Color(0.32, 0.28, 0.32))))
	else:
		var owned: bool = GameState.has_move(_selected_node_id)
		var locked: bool = GameState.is_move_boss_locked(_selected_node_id)
		var req_t: int = GameState.get_move_req_tier(_selected_node_id)
		var cost_m: float = GameState.get_move_cost(_selected_node_id)
		var nm: Dictionary = GameState.get_tree_node(_selected_node_id)
		var name_m: String = String(nm.get("name", _selected_node_id.to_upper()))
		var desc_m: String = String(nm.get("desc", ""))
		if locked:
			_node_title_lbl.text = "%s  [TIER %d LOCKED]" % [name_m, req_t]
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
	for wid: String in _weapon_cards.keys():
		(_weapon_cards[wid] as WeaponCard).queue_redraw()
	for eid: String in _rune_btns.keys():
		var rb: Button = _rune_btns[eid] as Button
		var ed: Dictionary = GameState.get_enchant_def(eid)
		var ec: Color = ed.get("color", Color.WHITE) as Color
		var on: bool = GameState.has_enchant(eid)
		var cost: float = float(ed.get("cost", 0.0))
		rb.text = ("%s ✓" % String(ed["name"])) if on else ("%s · %s" % [String(ed["name"]), GameState.format_num(cost)])
		rb.disabled = on or GameState.sand < cost
		rb.add_theme_stylebox_override("normal", _make_style(ec * Color(0.22, 0.22, 0.22, 1.0) if (on or GameState.sand >= cost) else Color(0.13, 0.10, 0.14), ec))
		rb.add_theme_color_override("font_color", ec)

func _refresh_chronicle() -> void:
	var b: Dictionary = BossRoster.get_boss(_selected_boss_lore)
	var unlocked: bool = _selected_boss_lore <= GameState.highest_boss_unlocked
	var kills: int = int(GameState.boss_defeats.get(String(b["id"]), 0))
	for i: int in range(_boss_chip_btns.size()):
		var cb: Button = _boss_chip_btns[i]
		var bi: Dictionary = BossRoster.get_boss(i)
		var u_i: bool = i <= GameState.highest_boss_unlocked
		cb.text = String(bi["short_name"]) + (" *" if int(GameState.boss_defeats.get(String(bi["id"]), 0)) > 0 else ("" if u_i else " [L]"))
		cb.add_theme_stylebox_override("normal", _make_style(Color(0.28, 0.18, 0.12) if i == _selected_boss_lore else Color(0.12, 0.09, 0.15), Color(1.0, 0.78, 0.30) if i == _selected_boss_lore else Color(0.42, 0.34, 0.32)))

	_lore_portrait.texture = BOSS_PORTRAITS[_selected_boss_lore]
	_lore_portrait.modulate = Color.WHITE if unlocked else Color(0.32, 0.28, 0.36)
	_lore_title_lbl.text = "%s  —  %s  (%d Defeats)" % [String(b["name"]), String(b["sand_name"]), kills]
	_lore_body_lbl.text = "%s\n\n%s" % [String(b["lore_summary"]), String(b["lore_chronicle"])]
	if _selected_boss_lore == GameState.current_boss_index:
		_lore_select_btn.text = "ACTIVE STARTING BOSS ✓"
		_lore_select_btn.disabled = true
	elif unlocked:
		_lore_select_btn.text = "START RUN AT %s" % String(b["short_name"])
		_lore_select_btn.disabled = false
	else:
		_lore_select_btn.text = "DEFEAT BOSS %d TO UNLOCK" % _selected_boss_lore
		_lore_select_btn.disabled = true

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

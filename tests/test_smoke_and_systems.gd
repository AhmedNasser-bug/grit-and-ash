extends SceneTree

var _failures: Array[String] = []
var _passed: int = 0
var _ran: bool = false

func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)
		push_error("TEST FAIL: " + msg)

func _process(_delta: float) -> bool:
	if not _ran:
		_ran = true
		_run_tests()
	return false

func _run_tests() -> void:
	print("=== GRIT & ASH SF2 Overhaul Verification Suite ===")
	var gs: Node = root.get_node_or_null("GameState")
	_assert(gs != null, "GameState autoload missing")
	if gs == null:
		quit(1)
		return

	gs.call("reset_save")

	# 1. GameState progression & upgrades (balanced for 10-20 fights on Boss #1)
	gs.call("add_sand", 1200.0)
	_assert(float(gs.get("sand")) >= 1200.0, "add_sand should credit 1200")
	var dmg_before: float = float(gs.call("get_player_base_damage"))
	_assert(dmg_before <= 14.0, "Run 1 base damage tuned for 10-20 fight curve (got %.1f)" % dmg_before)
	_assert(bool(gs.call("buy_stat", "attack_power")), "buy_stat attack_power should succeed")
	_assert(float(gs.call("get_player_base_damage")) > dmg_before, "attack_power should raise damage")
	_assert(bool(gs.call("buy_weapon", "greatsword")), "buy_weapon greatsword should succeed")
	var eq: Array = gs.get("equipped_weapons")
	_assert(eq.size() >= 2 and String(eq[1]) == "greatsword", "greatsword auto-equips to slot 2")
	_assert(bool(gs.call("buy_enchant", "pyre")), "buy_enchant pyre should succeed")
	_assert(String(gs.call("get_weapon_enchant", "gauntlets")) == "pyre", "pyre auto-applies to gauntlets")

	# 1b. Boss-tier Skill Tree caps & capstone move locks
	gs.call("reset_save")
	gs.call("add_sand", 100000.0)
	for i: int in range(5):
		_assert(bool(gs.call("buy_stat", "attack_power")), "buy_stat attack_power #%d within Boss 1 cap" % (i + 1))
	_assert(int(gs.call("get_stat_level", "attack_power")) == 5 and bool(gs.call("is_stat_boss_capped", "attack_power")), "attack_power hits Boss 1 cap at Lv.5")
	_assert(not bool(gs.call("buy_stat", "attack_power")) and int(gs.call("get_stat_level", "attack_power")) == 5, "6th attack_power blocked by Boss 1 cap")
	_assert(bool(gs.call("is_move_boss_locked", "shatter_finisher")) and not bool(gs.call("buy_move", "shatter_finisher")), "shatter_finisher locked until Boss 1 defeated")
	gs.call("record_victory")
	_assert(int(gs.call("get_effective_boss_tier")) == 2 and int(gs.call("get_stat_boss_cap", "attack_power")) == 10, "beating Boss 1 raises effective boss tier to 2 and attack_power cap to 10")
	_assert(bool(gs.call("buy_stat", "attack_power")) and int(gs.call("get_stat_level", "attack_power")) == 6, "6th attack_power succeeds after Boss 1 defeat")
	_assert(bool(gs.call("buy_move", "shatter_finisher")), "shatter_finisher unlocks after Boss 1 defeat")
	# Restore state for save/load round-trip test below
	gs.call("reset_save")
	gs.call("add_sand", 1200.0)
	gs.call("buy_stat", "attack_power")
	gs.call("buy_weapon", "greatsword")
	gs.call("buy_enchant", "pyre")

	# 2. Save/Load round-trip
	gs.call("save_game")
	var expected_sand: float = float(gs.get("sand"))
	gs.set("sand", 0.0)
	gs.call("load_game")
	_assert(absf(float(gs.get("sand")) - expected_sand) < 0.01, "load_game restores exact sand balance")

	# 3. SkeletonRig 12-joint evaluation, 3-zone hurtboxes & swept collision
	var rig: Script = load("res://scripts/combat/skeleton_rig.gd") as Script
	var p_stand: Object = rig.get_script_constant_map()["Pose"].call("make", 0, 0, 174, 178, 34, 128, 48, 134, -22, 6, 26, 24, 136)
	var p_crouch: Object = rig.get_script_constant_map()["Pose"].call("make", -1, 9.5, 148, 164, 52, 138, 66, 146, -42, 48, 52, 42, 102)
	var j_stand: Dictionary = rig.call("evaluate", p_stand, 1.0, 1, 34.0, 0.0, "")
	var j_crouch: Dictionary = rig.call("evaluate", p_crouch, 1.0, 1, 34.0, 0.0, "")
	var hb_stand: Dictionary = rig.call("get_hurtboxes", j_stand, Vector2(200.0, 236.0), 1.0)
	var hb_crouch: Dictionary = rig.call("get_hurtboxes", j_crouch, Vector2(200.0, 236.0), 1.0)
	var head_s: Rect2 = hb_stand["head"] as Rect2
	var torso_s: Rect2 = hb_stand["torso"] as Rect2
	var legs_s: Rect2 = hb_stand["legs"] as Rect2
	var head_c: Rect2 = hb_crouch["head"] as Rect2
	_assert(head_s.position.y < torso_s.position.y and torso_s.position.y < legs_s.position.y, "3-zone hurtboxes stacked HEAD < TORSO < LEGS")
	_assert(head_c.position.y > head_s.position.y + 6.0, "crouching drops player HEAD hurtbox beneath high swings")
	var zone_hit: String = String(rig.call("test_strike_vs_hurtboxes", head_s.get_center() - Vector2(30, 0), head_s.get_center() + Vector2(10, 0), 4.0, hb_stand))
	_assert(zone_hit == "head", "swept segment through head reports 'head' zone")

	# 4. FrameData SF2 moves & speed scaling
	var fd_script: Script = load("res://scripts/combat/frame_data.gd") as Script
	var slow_h: Object = fd_script.call("get_attack", "sword_h", 1.0)
	var fast_h: Object = fd_script.call("get_attack", "sword_h", 1.45)
	_assert(int(fast_h.get("startup")) < int(slow_h.get("startup")), "attack speed shaves startup frames")
	_assert(bool(fd_script.call("get_attack", "kick_down", 1.0).get("knockdown")), "kick_down triggers knockdown")
	_assert(bool(fd_script.call("get_attack", "throw_slam", 1.0).get("is_throw")), "throw_slam flagged as throw")

	# 5. SandWorld 160x90 + settling + rolling 2-3 hit wallet siphon!
	var sw_script: Script = load("res://scripts/engine/sand_world.gd") as Script
	var sw: Node2D = sw_script.new() as Node2D
	root.add_child(sw)
	sw.call("clear_world")
	sw.call("spawn_sand_burst", Vector2(430.0, 180.0), 42, Vector2(0.0, -1.0), 25.0, 75.0, 1)
	_assert(int(sw.get("active_grain_count")) == 42, "spawn_sand_burst spawns 42 heavy low-clutter grains")
	for i: int in range(60):
		sw.call("step_simulation", 1.0 / 60.0)
	var settled_before: int = int(sw.get("settled_grain_count"))
	_assert(settled_before > 18, "heavy sand settles rapidly onto floor dunes (got %d)" % settled_before)
	var swept: int = int(sw.call("trigger_rolling_siphon", Vector2(442.0, 13.0), 0.80))
	_assert(swept > 0 and int(sw.get("settled_grain_count")) <= int(ceilf(float(settled_before) * 0.25)) + 1, "rolling siphon sweeps >=75%% of floor sand mid-fight")
	sw.call("start_siphon", Vector2(442.0, 13.0))
	for i: int in range(100):
		sw.call("step_simulation", 1.0 / 60.0)
	_assert(int(sw.get("settled_grain_count")) == 0 and int(sw.get("active_grain_count")) == 0, "full siphon drains cleanly to 0")
	sw.queue_free()

	# 6. Titan-scale VarekBoss (>100px, EXACT 1:1 pixel carving from knee & head, Kneel, Shock, Phase 2, Defeat)
	gs.set("selected_cycle", 1)
	var vb_script: Script = load("res://scripts/bosses/varek_boss.gd") as Script
	var vb: Node2D = vb_script.new() as Node2D
	root.add_child(vb)
	vb.call("reset_for_fight")
	var pb: Object = vb.get("pixel_body") as Object
	var init_px: int = int(pb.get("initial_total_pixels"))
	_assert(init_px >= 600, "BossPixelBody has rich pixel count (got %d)" % init_px)
	_assert(int(pb.get("remaining_pixels")) == init_px, "BossPixelBody starts at 100%% intact pixels")
	var carved_holder: Array = []
	vb.connect("boss_pixels_carved", func(pts: Array, _dir: Vector2) -> void:
		carved_holder.clear()
		for p: Variant in pts:
			carved_holder.append(p)
	)
	var hp_c1: float = float(vb.get("max_hp"))
	var vb_joints: Dictionary = vb.get("_joints") as Dictionary
	var knee_world: Vector2 = vb.position + (vb_joints["r_knee"] as Vector2)
	# EXACT 1% HP hit to KNEE -> removes EXACTLY 1% of body pixels from the knee area!
	vb.call("apply_damage", hp_c1 * 0.01, 0.0, 0.0, "legs", knee_world)
	var expected_after_1: int = int(roundf(float(init_px) * 0.99))
	_assert(absi(int(pb.get("remaining_pixels")) - expected_after_1) <= 1, "1%% HP hit carves 1%% of pixels (got %d vs %d)" % [int(pb.get("remaining_pixels")), expected_after_1])
	# Verify carved pixels leave translucent GHOST pixels (alpha > 0 and < 140) for visual cue!
	var ghost_found: bool = false
	var pb_parts: Array = pb.get("parts") as Array
	for pt_v: Variant in pb_parts:
		var alive_arr: PackedByteArray = (pt_v as Object).get("alive") as PackedByteArray
		var rgba_arr: PackedByteArray = (pt_v as Object).get("rgba") as PackedByteArray
		for pi: int in range(alive_arr.size()):
			var ba: PackedByteArray = (pt_v as Object).get("base_alive") as PackedByteArray
			if ba[pi] == 1 and alive_arr[pi] == 0:
				var a_val: int = rgba_arr[pi * 4 + 3]
				if a_val > 0 and a_val < 140:
					ghost_found = true
					break
		if ghost_found:
			break
	_assert(ghost_found, "carved boss pixels remain as translucent ghost pixels")
	var avg_knee_y: float = 0.0
	for cp_v: Variant in carved_holder:
		avg_knee_y += ((cp_v as Dictionary)["pos"] as Vector2).y
	if not carved_holder.is_empty():
		avg_knee_y /= float(carved_holder.size())
	_assert(avg_knee_y > vb.position.y - 62.0, "carved pixels come from knee/lower leg (avg_y=%.1f, floor=%.1f)" % [avg_knee_y, vb.position.y])
	# EXACT 10% HP hit to HEAD -> remaining is 89% of initial pixels, carved from head!
	var head_world: Vector2 = vb.position + (vb_joints["head"] as Vector2)
	vb.call("apply_damage", hp_c1 * 0.10, 0.0, 0.0, "head", head_world)
	var expected_after_11: int = int(roundf(float(init_px) * 0.89))
	_assert(absi(int(pb.get("remaining_pixels")) - expected_after_11) <= 1, "10%% HP hit carves exact cumulative 11%% (got %d vs %d)" % [int(pb.get("remaining_pixels")), expected_after_11])
	var avg_head_y: float = 0.0
	for cp_v: Variant in carved_holder:
		avg_head_y += ((cp_v as Dictionary)["pos"] as Vector2).y
	if not carved_holder.is_empty():
		avg_head_y /= float(carved_holder.size())
	_assert(avg_head_y < vb.position.y - 78.0, "head hit carves pixels from head/upper helm (avg_y=%.1f)" % avg_head_y)

	var v_hb_stand: Dictionary = vb.call("get_hurtboxes")
	var v_head_y: float = (v_hb_stand["head"] as Rect2).position.y
	var v_total_h: float = 236.0 - v_head_y
	_assert(v_total_h >= 100.0, "Titan-scale Varek towers >=100px tall (got %.1f)" % v_total_h)
	# Head hits trigger SHOCK + kneel (5 hits at +20 shock_buildup in Beta 1.1)
	var shocked_any: bool = false
	for h_i: int in range(5):
		var sr: Dictionary = vb.call("apply_damage", 10.0, 10.0, 0.0, "head")
		if bool(sr["shocked"]):
			shocked_any = true
	_assert(shocked_any, "repeated Head Hits trigger SHOCK")
	for i: int in range(25):
		vb.call("step_tick", 1.0 / 60.0, Vector2(132.0, 236.0))
	var v_head_kneel_y: float = ((vb.call("get_hurtboxes") as Dictionary)["head"] as Rect2).position.y
	_assert(v_head_kneel_y > v_head_y + 20.0, "Staggered Kneel drops Varek HEAD hurtbox down for execution")
	var res2: Dictionary = vb.call("apply_damage", hp_c1 * 0.55, 0.0, 0.0, "torso")
	_assert(bool(res2["phase2_now"]) and int(vb.get("phase")) == 2, "crossing 50%% HP triggers Phase 2")
	for i: int in range(60):
		vb.call("step_tick", 1.0 / 60.0, Vector2(132.0, 236.0))
	# Crossing 80% total damage (hp <= 20%) triggers structural COLLAPSE!
	var res_col: Dictionary = vb.call("apply_damage", float(vb.get("hp")) - hp_c1 * 0.16, 0.0, 0.0, "torso")
	_assert(bool(res_col["collapsed_now"]) and bool(vb.get("collapsed_triggered")), "80%% HP loss triggers structural collapse")
	var res3: Dictionary = vb.call("apply_damage", hp_c1, 0.0, 0.0, "torso")
	_assert(bool(res3["defeated"]) and int(pb.get("remaining_pixels")) == 0, "lethal dmg defeats Varek and carves to 0 pixels")
	vb.call("reset_for_fight")
	_assert(int(pb.get("remaining_pixels")) == init_px, "Rematch restores 100%% of boss body pixels")
	vb.queue_free()

	# 7. MainArena + SkillTree + Armory instantiation & 30-frame loop
	var main_packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	_assert(main_packed != null, "res://scenes/main.tscn loads cleanly")
	if main_packed != null:
		var arena: Node2D = main_packed.instantiate() as Node2D
		root.add_child(arena)
		for i: int in range(30):
			arena.call("_physics_process", 1.0 / 60.0)
		crucible_check(arena)
		arena.queue_free()

	# 8. Beta 1.0 Systems Verification (6 weapons, 4 enchants, SkillTreeGenerator, 5 bosses, TacticalAI, Endless)
	gs.call("reset_save")
	var stg: Script = load("res://scripts/progression/skill_tree_generator.gd") as Script
	var t1_nodes: Array = stg.call("build_tree", 1) as Array
	var t7_nodes: Array = stg.call("build_tree", 7) as Array
	_assert(t1_nodes.size() >= 28, "SkillTreeGenerator builds >=28 core nodes (got %d)" % t1_nodes.size())
	_assert(t7_nodes.size() > t1_nodes.size(), "SkillTreeGenerator dynamically expands Ascension outer ring for Tier 7")
	var w_defs: Array = gs.get("WEAPON_DEFS") as Array
	var e_defs: Array = gs.get("ENCHANT_DEFS") as Array
	_assert(w_defs.size() == 6, "All 6 weapons registered in GameState")
	_assert(e_defs.size() >= 5, "All 4 elemental enchantments (+none) registered")
	_assert(int(gs.call("get_combo_max_hits")) == 3, "Base combo max hits is 3")
	gs.call("add_sand", 50000.0)
	gs.call("buy_stat", "combo_depth")
	_assert(int(gs.call("get_combo_max_hits")) == 4, "combo_depth extends max combo chain")
	var fd_scythe: Object = fd_script.call("get_attack", "scythe_l4", 1.25)
	_assert(String(fd_scythe.get("weapon")) == "scythes", "FrameData supports Twin Scythes 4th combo hit")
	var fd_hammer: Object = fd_script.call("get_attack", "hammer_ex", 1.0)
	_assert(bool(fd_hammer.get("is_ex")), "FrameData supports Warhammer EX")
	var br_script: Script = load("res://scripts/bosses/boss_roster.gd") as Script
	_assert(int(br_script.call("count")) == 5, "BossRoster has all 5 dark-fantasy bosses")
	var ai_script: Script = load("res://scripts/bosses/tactical_ai.gd") as Script
	var tai: Object = ai_script.new()
	for k: int in range(10):
		tai.call("record_player_action", "roll")
	var hab: Dictionary = tai.call("get_habits") as Dictionary
	_assert(float(hab["roll"]) >= 0.9, "TacticalAI detects roll spam habit")

	# 9. Beta 1.1 Regression Tests (Exponential bosses, Poise DR, Fast-weapon poise, Dedicated ROLL, Rebirth)
	var b2: Dictionary = br_script.call("get_boss", 1) as Dictionary
	var b5: Dictionary = br_script.call("get_boss", 4) as Dictionary
	_assert(float(b2["hp_mult"]) >= 2.4 and float(b5["hp_mult"]) >= 40.0, "Boss HP scales exponentially (Sera >= 2.4x, Malakor >= 40x)")
	var fd_gaunt: Object = fd_script.call("get_attack", "gauntlet_l1", 1.0)
	var fd_ham_l1: Object = fd_script.call("get_attack", "hammer_l1", 1.0)
	_assert(float(fd_gaunt.get("poise_dmg")) < float(fd_ham_l1.get("poise_dmg")) * 0.25, "Fast gauntlets deal far less poise than heavy warhammer")
	# Poise diminishing returns & post-stagger hyper-armor
	var pb_boss: Node2D = vb_script.new() as Node2D
	root.add_child(pb_boss)
	pb_boss.call("reset_for_fight")
	var base_mp: float = float(pb_boss.get("max_poise"))
	pb_boss.call("apply_damage", 10.0, base_mp + 20.0, 0.0, "torso")
	_assert(int(pb_boss.get("poise_breaks_count")) == 1, "Poise break increments poise_breaks_count")
	for f_i: int in range(120):
		pb_boss.call("step_tick", 1.0 / 60.0, Vector2(300.0, 236.0))
	_assert(float(pb_boss.get("max_poise")) > base_mp * 1.4, "Waking from stagger scales max_poise up by >=40%")
	_assert(int(pb_boss.get("poise_armor_frames")) > 0, "Waking from stagger grants hyper-armor frames")
	pb_boss.queue_free()
	# Stick diagonal-down MUST crouch, never roll!
	var fp_script: Script = load("res://scripts/combat/fighter_player.gd") as Script
	var fp: Node2D = fp_script.new() as Node2D
	root.add_child(fp)
	fp.call("reset_for_fight")
	fp.set("touch_dir_vec", Vector2(1.0, 1.0))
	fp.call("step_tick", 1.0 / 60.0, 560.0, false)
	_assert(int(fp.get("state")) == 2, "Stick down-forward crouches (no accidental diagonal roll)")
	fp.queue_free()
	# Rebirth / Ascend prestige loop
	gs.call("reset_save")
	gs.call("add_sand", 4000.0)
	gs.call("buy_stat", "attack_power")
	gs.call("buy_weapon", "scythes")
	gs.call("record_boss_kill", 0)
	var rew_s: float = float(gs.call("get_rebirth_soul_reward"))
	_assert(rew_s >= 2.0, "Rebirth unlocks after clearing Boss 1 with >=2 Souls")
	_assert(bool(gs.call("perform_rebirth")), "perform_rebirth succeeds")
	_assert(not bool(gs.call("perform_rebirth")), "Rebirth CANNOT be spammed back-to-back without fresh progress")
	_assert(int(gs.get("rebirth_count")) == 1 and float(gs.get("ascension_souls")) >= 2.0, "Rebirth grants Ascension Souls and increments count")
	_assert(int(gs.call("get_stat_level", "attack_power")) == 0 and bool(gs.call("has_weapon", "scythes")), "Rebirth resets basic stats while keeping unlocked weapons")
	gs.call("reset_save")

	print("Passed: %d | Failed: %d" % [_passed, _failures.size()])
	if _failures.is_empty():
		print("ALL TESTS PASSED")
		quit(0)
	else:
		print("TESTS FAILED:")
		for f: String in _failures:
			print("  - " + f)
		quit(1)

func crucible_check(arena: Node2D) -> void:
	var cruc: Control = arena.get("crucible") as Control
	var tc: Control = arena.get("touch") as Control
	var hud_n: Control = arena.get("hud") as Control
	_assert(tc.visible and bool(tc.get("controls_enabled")), "Touch HUD visible on Fight 1")
	cruc.call("open_overlay", false, {"harvested": 120.0, "parries": 2, "best_combo": 5, "boss_hp_pct": 60.0})
	tc.call("set_controls_visible", false)
	cruc.call("show_tab", "tree")
	cruc.call("show_tab", "armory")
	cruc.call("show_tab", "mastery")
	_assert(cruc.visible and not tc.visible, "Crucible opens cleanly and hides touch HUD")
	# Regression test: SkillTreeCanvas tap+emulated-mouse double-fire MUST only select, never buy!
	var gs: Node = root.get_node("GameState")
	gs.call("reset_save")
	gs.call("add_sand", 500.0)
	var sand_before: float = float(gs.get("sand"))
	cruc.call("show_tab", "tree")
	var st_canvas: Control = cruc.get("_skill_tree") as Control
	st_canvas.size = Vector2(360.0, 140.0)
	st_canvas.set("_last_tap_ms", -1000)
	var hp_def: Dictionary = st_canvas.call("get_node_def", "max_hp") as Dictionary
	var hp_pos: Vector2 = st_canvas.call("_node_pos", hp_def) as Vector2
	var ev_touch: InputEventScreenTouch = InputEventScreenTouch.new()
	ev_touch.pressed = true
	ev_touch.position = hp_pos
	var ev_mouse: InputEventMouseButton = InputEventMouseButton.new()
	ev_mouse.pressed = true
	ev_mouse.button_index = MOUSE_BUTTON_LEFT
	ev_mouse.position = hp_pos
	st_canvas.call("_gui_input", ev_touch)
	st_canvas.call("_gui_input", ev_mouse)
	_assert(String(st_canvas.get("selected_id")) == "max_hp", "SkillTreeCanvas selects node on tap")
	_assert(int(gs.call("get_stat_level", "max_hp")) == 0 and is_equal_approx(float(gs.get("sand")), sand_before), "SkillTreeCanvas touch+mouse double-fire NEVER auto-buys")
	# Also verify a second separate tap (after debounce window) still ONLY selects, never buys
	st_canvas.set("_last_tap_ms", -1000)
	st_canvas.call("_gui_input", ev_mouse)
	_assert(int(gs.call("get_stat_level", "max_hp")) == 0 and is_equal_approx(float(gs.get("sand")), sand_before), "Repeated tap on selected SkillTreeCanvas node NEVER buys")
	# Explicit bottom Forge button DOES buy cleanly
	cruc.call("_buy_selected_node")
	_assert(int(gs.call("get_stat_level", "max_hp")) == 1 and float(gs.get("sand")) < sand_before, "Explicit Forge button buys selected node cleanly")
	# Regression test: WeaponCard artwork tap must NOT buy unowned weapon
	cruc.call("show_tab", "armory")
	var wc_sword: Control = cruc.get("_card_sword") as Control
	wc_sword.size = Vector2(180.0, 120.0)
	wc_sword.set("_last_tap_ms", -1000)
	var art_tap: InputEventMouseButton = InputEventMouseButton.new()
	art_tap.pressed = true
	art_tap.button_index = MOUSE_BUTTON_LEFT
	art_tap.position = Vector2(60.0, 40.0)
	wc_sword.call("_gui_input", art_tap)
	_assert(not bool(gs.call("has_weapon", "greatsword")), "WeaponCard artwork tap NEVER buys unowned weapon")
	# Regression test: REMATCH must restore touch fighting HUD after first fight!
	arena.call("start_new_run")
	_assert(tc.visible and bool(tc.get("controls_enabled")) and hud_n.visible, "Touch HUD & ArenaHUD restored on REMATCH after first fight")

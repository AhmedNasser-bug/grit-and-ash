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
	print("=== GRIT & ASH Headless Verification Suite ===")
	var gs: Node = root.get_node_or_null("GameState")
	_assert(gs != null, "GameState autoload missing")
	if gs == null:
		quit(1)
		return

	# Clean slate for deterministic tests
	gs.call("reset_save")

	# 1. Test GameState progression & upgrades
	gs.call("add_sand", 500.0)
	_assert(float(gs.get("sand")) >= 500.0, "add_sand should credit 500")
	var dmg_before: float = float(gs.call("get_player_base_damage"))
	var bought_atk: bool = bool(gs.call("buy_stat", "attack_power"))
	_assert(bought_atk, "buy_stat attack_power should succeed")
	_assert(float(gs.call("get_player_base_damage")) > dmg_before, "attack_power should raise damage")
	_assert(bool(gs.call("buy_weapon", "greatsword")), "buy_weapon greatsword should succeed")
	var eq: Array = gs.get("equipped_weapons")
	_assert(eq.size() >= 2 and String(eq[1]) == "greatsword", "greatsword auto-equips to slot 2")
	_assert(bool(gs.call("buy_enchant", "pyre")), "buy_enchant pyre should succeed")
	_assert(String(gs.call("get_weapon_enchant", "gauntlets")) == "pyre", "pyre auto-applies to gauntlets")

	# 2. Test Save / Load round-trip
	gs.call("save_game")
	var expected_sand: float = float(gs.get("sand"))
	gs.set("sand", 0.0)
	gs.call("load_game")
	_assert(absf(float(gs.get("sand")) - expected_sand) < 0.01, "load_game restores exact sand balance")

	# 3. Test Evolving Clash Quips
	gs.set("attempts", 1)
	var q1: Array = gs.call("get_varek_clash_lines")
	_assert(q1.size() == 2, "clash lines should have 2 lines")
	gs.set("attempts", 4)
	gs.set("last_death_cause", "delayed_overhead")
	var q2: Array = gs.call("get_varek_clash_lines")
	_assert(q2[0] != q1[0], "clash lines should evolve on death cause")

	# 4. Test FrameData speed scaling
	var fd_script: Script = load("res://scripts/combat/frame_data.gd") as Script
	var slow_h: Object = fd_script.call("get_attack", "sword_h", 1.0)
	var fast_h: Object = fd_script.call("get_attack", "sword_h", 1.45)
	_assert(int(fast_h.get("startup")) < int(slow_h.get("startup")), "attack speed should shave startup frames")
	_assert(int(fast_h.get("recovery")) < int(slow_h.get("recovery")), "attack speed should shave recovery frames")

	# 5. Test SandWorld ballistic + CA settling + ignition + siphon
	var sw_script: Script = load("res://scripts/engine/sand_world.gd") as Script
	var sw: Node2D = sw_script.new() as Node2D
	root.add_child(sw)
	sw.call("clear_world")
	sw.call("spawn_sand_burst", Vector2(240.0, 180.0), 120, Vector2(0.0, -1.0), 30.0, 110.0, 1)
	_assert(int(sw.get("active_grain_count")) == 120, "spawn_sand_burst should spawn 120 airborne grains")
	for i: int in range(90):
		sw.call("step_simulation", 1.0 / 60.0)
	var settled: int = int(sw.get("settled_grain_count"))
	_assert(settled > 40, "airborne sand should settle into dunes on floor (got %d)" % settled)
	var ignited: int = int(sw.call("ignite_area", 240.0, 80.0))
	_assert(ignited > 0, "ignite_area should convert settled sand into PYRE_SAND")
	var hz: Dictionary = sw.call("sample_hazard_at", 240.0, 80.0)
	_assert(int(hz["pyre_count"]) > 0, "sample_hazard_at should detect burning dunes")
	sw.call("start_siphon", Vector2(442.0, 13.0))
	for i: int in range(100):
		sw.call("step_simulation", 1.0 / 60.0)
	_assert(int(sw.get("settled_grain_count")) == 0 and int(sw.get("active_grain_count")) == 0, "vessel siphon should drain all sand cleanly")
	sw.queue_free()

	# 6. Test VarekBoss poise break, phase 2 transition, defeat, cycle scaling
	gs.set("selected_cycle", 1)
	var vb_script: Script = load("res://scripts/bosses/varek_boss.gd") as Script
	var vb: Node2D = vb_script.new() as Node2D
	root.add_child(vb)
	vb.call("reset_for_fight")
	var hp_c1: float = float(vb.get("max_hp"))
	var res1: Dictionary = vb.call("apply_damage", 10.0, 120.0, 40.0)
	_assert(bool(res1["poise_broken"]) and int(vb.get("state")) == 10, "heavy poise dmg should stagger Varek")
	var res2: Dictionary = vb.call("apply_damage", hp_c1 * 0.55, 0.0, 0.0)
	_assert(bool(res2["phase2_now"]) and int(vb.get("phase")) == 2, "crossing 50% HP should trigger Phase 2")
	# Varek is invincible during Phase 2 roar transition (55f)
	var roar_res: Dictionary = vb.call("apply_damage", hp_c1, 0.0, 0.0)
	_assert(not bool(roar_res["defeated"]), "Varek should be protected during Phase 2 roar")
	for i: int in range(60):
		vb.call("step_tick", 1.0 / 60.0, Vector2(140.0, 232.0))
	var res3: Dictionary = vb.call("apply_damage", hp_c1, 0.0, 0.0)
	_assert(bool(res3["defeated"]) and int(vb.get("state")) == 12, "lethal dmg after roar should defeat Varek")
	gs.call("record_victory")
	_assert(int(gs.get("highest_cycle_unlocked")) >= 2, "victory unlocks Cycle II")
	gs.call("select_cycle", 2)
	vb.call("reset_for_fight")
	_assert(float(vb.get("max_hp")) > hp_c1, "Cycle II should scale boss HP higher")
	vb.queue_free()

	# 7. Test MainArena instantiation & 25 frames combat loop
	var main_packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	_assert(main_packed != null, "res://scenes/main.tscn should load")
	if main_packed != null:
		var arena: Node2D = main_packed.instantiate() as Node2D
		root.add_child(arena)
		for i: int in range(25):
			arena.call("_physics_process", 1.0 / 60.0)
		var p: Node2D = arena.get("player") as Node2D
		var v: Node2D = arena.get("varek") as Node2D
		var sw2: Node2D = arena.get("sand_world") as Node2D
		_assert(p != null and v != null and sw2 != null, "MainArena children wired properly")
		p.call("swap_weapon")
		_assert(String(p.get("current_weapon")) == "greatsword", "player should swap to greatsword mid-run")
		arena.queue_free()

	# Leave clean save after tests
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

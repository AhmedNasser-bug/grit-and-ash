extends Node

signal sand_changed(new_sand: float)
signal aura_changed(new_aura: float)
signal progression_changed()

const SAVE_PATH: String = "user://grit_and_ash_save.json"

var sand: float = 0.0
var total_sand_earned: float = 0.0
var aura: float = 0.0
var total_aura_earned: float = 0.0
var rebirth_count: int = 0
var ascension_souls: float = 0.0
var rebirth_sand_earned: float = 0.0
var rebirth_boss_clears: int = 0

var attempts: int = 0
var victories: int = 0
var highest_cycle_unlocked: int = 1
var selected_cycle: int = 1

# Beta 1.0: 5-Boss Gauntlet & Endless Aura Mode
var game_mode: String = "story"   # "story" | "endless"
var current_boss_index: int = 0   # 0..4
var highest_boss_unlocked: int = 0
var highest_boss_cleared: int = 0 # 0..5 (increments each unique boss beaten in Cycle I)
var endless_best_wave: int = 0
var boss_defeats: Dictionary[String, int] = {
	"varek": 0,
	"sera": 0,
	"bram": 0,
	"kaelen": 0,
	"malakor": 0,
}

var last_death_cause: String = ""
var best_boss_hp_pct: float = 100.0
var total_parries: int = 0
var total_poise_breaks: int = 0
var reached_phase_2: bool = false
var best_combo: int = 0
var best_no_hit_seconds: float = 0.0

var tree_nodes: Array[Dictionary] = []

var stat_levels: Dictionary[String, int] = {
	"sand_yield": 0,
	"attack_power": 0,
	"attack_speed": 0,
	"combo_depth": 0,
	"crit_edge": 0,
	"blade_reach": 0,
	"poise_break": 0,
	"armor_shear": 0,
	"shock_force": 0,
	"throw_mastery": 0,
	"dodge_flow": 0,
	"max_hp": 0,
	"stamina": 0,
	"blood_siphon": 0,
	"iron_will": 0,
	"fighter_rank": 0,
	"aura_gain": 0,
	"elemental_power": 0,
	"magnet_siphon": 0,
	"trophy_resonance": 0,
	"endless_greed": 0,
}

var unlocked_moves: Dictionary[String, bool] = {
	"cancel_chains": false,
	"dash_strike": false,
	"parry_mastery": false,
	"air_dash": false,
	"shatter_finisher": false,
	"overdrive_finisher": false,
	"quake_slam": false,
	"titan_execution": false,
	"shadow_riposte": false,
	"second_wind": false,
}

var unlocked_weapons: Dictionary[String, bool] = {
	"gauntlets": true,
	"greatsword": false,
	"scythes": false,
	"spear": false,
	"warhammer": false,
	"chakram": false,
}

var equipped_weapons: Array[String] = ["gauntlets", ""]

var unlocked_enchants: Dictionary[String, bool] = {
	"none": true,
	"pyre": false,
	"cryo": false,
	"volt": false,
	"venom": false,
}

var weapon_enchants: Dictionary[String, String] = {
	"gauntlets": "none",
	"greatsword": "none",
	"scythes": "none",
	"spear": "none",
	"warhammer": "none",
	"chakram": "none",
}

var mastery_claimed: Dictionary[String, bool] = {
	"parry_5": false,
	"reach_p2": false,
	"poise_break_1": false,
	"carve_1000": false,
	"no_hit_20": false,
	"defeat_varek": false,
}

# Backwards-compatible legacy metadata populated from SkillTreeGenerator
var STAT_DEFS: Array[Dictionary] = []
var MOVE_DEFS: Array[Dictionary] = []

const WEAPON_DEFS: Array[Dictionary] = [
	{
		"id": "gauntlets",
		"name": "IRON GAUNTLETS",
		"short_name": "GAUNTLETS",
		"desc": "Rapid rushdown fists & tight parry cancels",
		"cost": 0.0,
		"spd": 0.94, "rng": 0.36, "snd": 0.66, "poise": 0.56,
		"icon": "res://assets/ui_icons/gauntlets.png",
		"color": Color(0.76, 0.78, 0.88),
	},
	{
		"id": "greatsword",
		"name": "EXECUTIONER BLADE",
		"short_name": "GREATSWORD",
		"desc": "Massive hitstop cleaves & deep armor shear",
		"cost": 340.0,
		"spd": 0.48, "rng": 0.90, "snd": 0.92, "poise": 0.88,
		"icon": "res://assets/ui_icons/greatsword.png",
		"color": Color(0.95, 0.72, 0.30),
	},
	{
		"id": "scythes",
		"name": "TWIN BLOOD-SCYTHES",
		"short_name": "SCYTHES",
		"desc": "Blistering 6-hit arcs & aerial shredder",
		"cost": 620.0,
		"spd": 0.98, "rng": 0.68, "snd": 0.88, "poise": 0.60,
		"icon": "res://assets/ui_icons/scythes.png",
		"color": Color(1.0, 0.34, 0.36),
	},
	{
		"id": "spear",
		"name": "SUN-SPEAR HALBERD",
		"short_name": "SPEAR",
		"desc": "Longest whiff-punish reach & crit thrusts",
		"cost": 980.0,
		"spd": 0.72, "rng": 1.00, "snd": 0.78, "poise": 0.72,
		"icon": "res://assets/ui_icons/spear.png",
		"color": Color(1.0, 0.86, 0.36),
	},
	{
		"id": "warhammer",
		"name": "SIEGE WARHAMMER",
		"short_name": "WARHAMMER",
		"desc": "Cataclysmic poise shredder & shockwaves",
		"cost": 1450.0,
		"spd": 0.36, "rng": 0.76, "snd": 1.00, "poise": 1.00,
		"icon": "res://assets/ui_icons/warhammer.png",
		"color": Color(0.96, 0.64, 0.24),
	},
	{
		"id": "chakram",
		"name": "SOLAR CHAKRAM",
		"short_name": "CHAKRAM",
		"desc": "Whirling golden rings & huge sand yield",
		"cost": 2100.0,
		"spd": 0.86, "rng": 0.84, "snd": 0.96, "poise": 0.66,
		"icon": "res://assets/ui_icons/chakram.png",
		"color": Color(1.0, 0.78, 0.28),
	},
]

const ENCHANT_DEFS: Array[Dictionary] = [
	{
		"id": "none",
		"name": "RAW IRON",
		"desc": "Pure raw iron impact",
		"cost": 0.0,
		"color": Color(0.75, 0.72, 0.68),
		"icon": "",
	},
	{
		"id": "pyre",
		"name": "PYRE",
		"desc": "Ignites sand dunes into burning ember DoT",
		"cost": 480.0,
		"color": Color(1.0, 0.46, 0.14),
		"icon": "res://assets/ui_icons/pyre.png",
	},
	{
		"id": "cryo",
		"name": "CRYO",
		"desc": "Freezes dunes; slows boss & x2.5 Heavy SHATTER",
		"cost": 620.0,
		"color": Color(0.32, 0.88, 1.0),
		"icon": "res://assets/ui_icons/cryo.png",
	},
	{
		"id": "volt",
		"name": "VOLT",
		"desc": "Lightning arcs through sand clouds (+chain dmg)",
		"cost": 920.0,
		"color": Color(0.68, 0.44, 1.0),
		"icon": "res://assets/ui_icons/volt.png",
	},
	{
		"id": "venom",
		"name": "VENOM",
		"desc": "Acid corrodes boss armor (+30% carved DoT)",
		"cost": 1250.0,
		"color": Color(0.34, 0.92, 0.48),
		"icon": "res://assets/ui_icons/venom.png",
	},
]

const MASTERY_DEFS: Array[Dictionary] = [
	{
		"id": "parry_5",
		"name": "IRON TIMING",
		"desc": "Parry 5 attacks",
		"reward": "+15% Damage",
		"target": 5.0,
	},
	{
		"id": "reach_p2",
		"name": "CRACK THE SHELL",
		"desc": "Push a boss to Phase 2",
		"reward": "+20% Sand Yield",
		"target": 1.0,
	},
	{
		"id": "poise_break_1",
		"name": "KNEELED TITAN",
		"desc": "Break a boss's Poise once",
		"reward": "+25% Poise Dmg",
		"target": 1.0,
	},
	{
		"id": "carve_1000",
		"name": "DUST HARVESTER",
		"desc": "Earn 1,000 total Sand",
		"reward": "+15% Swiftness",
		"target": 1000.0,
	},
	{
		"id": "no_hit_20",
		"name": "UNTOUCHABLE",
		"desc": "No-hit 20s in one fight",
		"reward": "+25 Max HP",
		"target": 20.0,
	},
	{
		"id": "defeat_varek",
		"name": "GATE BREAKER",
		"desc": "Defeat Varek once",
		"reward": "+50% Sand & Aura",
		"target": 1.0,
	},
]

func _ready() -> void:
	rebuild_tree()
	load_game()

func get_effective_boss_tier() -> int:
	# Boss Tier starts at 1, increases with each unique boss cleared (1..6) AND Ascension cycles!
	var from_bosses: int = 1 + highest_boss_cleared
	var from_cycles: int = highest_cycle_unlocked
	return maxi(from_bosses, from_cycles)

func rebuild_tree() -> void:
	tree_nodes = SkillTreeGenerator.build_tree(get_effective_boss_tier())
	STAT_DEFS.clear()
	MOVE_DEFS.clear()
	for n: Dictionary in tree_nodes:
		if String(n["kind"]) == "stat":
			STAT_DEFS.append(n)
		else:
			MOVE_DEFS.append(n)
		var nid: String = String(n["id"])
		if String(n["kind"]) == "stat" and not stat_levels.has(nid):
			stat_levels[nid] = 0
		elif String(n["kind"]) == "move" and not unlocked_moves.has(nid):
			unlocked_moves[nid] = false

func get_tree_node(node_id: String) -> Dictionary:
	if tree_nodes.is_empty():
		rebuild_tree()
	return SkillTreeGenerator.get_node_by_id(tree_nodes, node_id)

func format_num(val: float) -> String:
	var n: float = maxf(0.0, val)
	if n >= 1000000000.0:
		return "%.2fB" % (n / 1000000000.0)
	if n >= 1000000.0:
		return "%.2fM" % (n / 1000000.0)
	if n >= 10000.0:
		return "%.1fK" % (n / 1000.0)
	var i_val: int = int(roundf(n))
	var s: String = str(i_val)
	if s.length() > 3:
		return s.insert(s.length() - 3, ",")
	return s

func add_sand(amount: float) -> void:
	if amount <= 0.0:
		return
	sand += amount
	total_sand_earned += amount
	rebirth_sand_earned += amount
	sand_changed.emit(sand)

func spend_sand(amount: float) -> bool:
	if sand + 0.001 < amount:
		return false
	sand = maxf(0.0, sand - amount)
	sand_changed.emit(sand)
	return true

func add_aura(amount: float) -> void:
	if amount <= 0.0:
		return
	aura += amount
	total_aura_earned += amount
	aura_changed.emit(aura)

func spend_aura(amount: float) -> bool:
	if aura + 0.001 < amount:
		return false
	aura = maxf(0.0, aura - amount)
	aura_changed.emit(aura)
	return true

func get_stat_level(stat_id: String) -> int:
	return int(stat_levels.get(stat_id, 0))

func get_node_currency(node_id: String) -> String:
	var n: Dictionary = get_tree_node(node_id)
	return String(n.get("currency", "sand"))

func get_stat_cost(stat_id: String) -> float:
	var n: Dictionary = get_tree_node(stat_id)
	if n.is_empty():
		return 999999.0
	return SkillTreeGenerator.compute_level_cost(n, get_stat_level(stat_id))

func get_stat_max_level(stat_id: String) -> int:
	var n: Dictionary = get_tree_node(stat_id)
	if n.is_empty():
		return 1
	return int(n.get("max_level", 1))

func get_stat_boss_cap(stat_id: String) -> int:
	var n: Dictionary = get_tree_node(stat_id)
	if n.is_empty():
		return 1
	var max_l: int = int(n.get("max_level", 1))
	var per_boss: int = int(n.get("cap_per_boss", 5))
	return mini(max_l, per_boss * maxi(1, get_effective_boss_tier()))

func is_stat_boss_capped(stat_id: String) -> bool:
	var lvl: int = get_stat_level(stat_id)
	return lvl >= get_stat_boss_cap(stat_id) and lvl < get_stat_max_level(stat_id)

func can_afford_stat(stat_id: String) -> bool:
	var lvl: int = get_stat_level(stat_id)
	if lvl >= get_stat_boss_cap(stat_id):
		return false
	var cost: float = get_stat_cost(stat_id)
	if get_node_currency(stat_id) == "aura":
		return aura + 0.001 >= cost
	return sand + 0.001 >= cost

func buy_stat(stat_id: String) -> bool:
	var lvl: int = get_stat_level(stat_id)
	if lvl >= get_stat_boss_cap(stat_id):
		return false
	var cost: float = get_stat_cost(stat_id)
	var ok: bool = spend_aura(cost) if get_node_currency(stat_id) == "aura" else spend_sand(cost)
	if not ok:
		return false
	stat_levels[stat_id] = lvl + 1
	save_game()
	progression_changed.emit()
	return true

func has_move(move_id: String) -> bool:
	return bool(unlocked_moves.get(move_id, false))

func get_move_cost(move_id: String) -> float:
	var n: Dictionary = get_tree_node(move_id)
	if n.is_empty():
		return 999999.0
	return float(n.get("cost", n.get("base_cost", 999999.0)))

func get_move_req_tier(move_id: String) -> int:
	var n: Dictionary = get_tree_node(move_id)
	if n.is_empty():
		return 1
	return int(n.get("req_tier", 1))

func is_move_boss_locked(move_id: String) -> bool:
	return get_effective_boss_tier() < get_move_req_tier(move_id)

func buy_move(move_id: String) -> bool:
	if has_move(move_id) or is_move_boss_locked(move_id):
		return false
	var cost: float = get_move_cost(move_id)
	if not spend_sand(cost):
		return false
	unlocked_moves[move_id] = true
	save_game()
	progression_changed.emit()
	return true

func get_weapon_def(weapon_id: String) -> Dictionary:
	for def: Dictionary in WEAPON_DEFS:
		if String(def["id"]) == weapon_id:
			return def
	return WEAPON_DEFS[0]

func has_weapon(weapon_id: String) -> bool:
	return bool(unlocked_weapons.get(weapon_id, false))

func get_weapon_cost(weapon_id: String) -> float:
	return float(get_weapon_def(weapon_id).get("cost", 999999.0))

func get_owned_weapon_count() -> int:
	var c: int = 0
	for k: String in unlocked_weapons.keys():
		if bool(unlocked_weapons[k]):
			c += 1
	return maxi(1, c)

func buy_weapon(weapon_id: String) -> bool:
	if has_weapon(weapon_id):
		return false
	var cost: float = get_weapon_cost(weapon_id)
	if not spend_sand(cost):
		return false
	unlocked_weapons[weapon_id] = true
	if equipped_weapons.size() < 2:
		equipped_weapons = ["gauntlets", weapon_id]
	elif equipped_weapons[1] == "":
		equipped_weapons[1] = weapon_id
	else:
		equipped_weapons[1] = weapon_id
	save_game()
	progression_changed.emit()
	return true

func equip_weapon_slot(slot_idx: int, weapon_id: String) -> void:
	if slot_idx < 0 or slot_idx > 1 or not has_weapon(weapon_id):
		return
	var other_idx: int = 1 - slot_idx
	if equipped_weapons.size() < 2:
		equipped_weapons.resize(2)
	if equipped_weapons[other_idx] == weapon_id:
		var prev: String = equipped_weapons[slot_idx]
		equipped_weapons[slot_idx] = weapon_id
		equipped_weapons[other_idx] = prev
	else:
		equipped_weapons[slot_idx] = weapon_id
	save_game()
	progression_changed.emit()

func get_enchant_def(enchant_id: String) -> Dictionary:
	for def: Dictionary in ENCHANT_DEFS:
		if String(def["id"]) == enchant_id:
			return def
	return ENCHANT_DEFS[0]

func has_enchant(enchant_id: String) -> bool:
	return bool(unlocked_enchants.get(enchant_id, false))

func get_enchant_cost(enchant_id: String) -> float:
	return float(get_enchant_def(enchant_id).get("cost", 999999.0))

func buy_enchant(enchant_id: String) -> bool:
	if has_enchant(enchant_id):
		return false
	var cost: float = get_enchant_cost(enchant_id)
	if not spend_sand(cost):
		return false
	unlocked_enchants[enchant_id] = true
	if get_weapon_enchant("gauntlets") == "none":
		weapon_enchants["gauntlets"] = enchant_id
	elif has_weapon("greatsword") and get_weapon_enchant("greatsword") == "none":
		weapon_enchants["greatsword"] = enchant_id
	save_game()
	progression_changed.emit()
	return true

func get_weapon_enchant(weapon_id: String) -> String:
	return String(weapon_enchants.get(weapon_id, "none"))

func set_weapon_enchant(weapon_id: String, enchant_id: String) -> void:
	if not has_weapon(weapon_id) or not has_enchant(enchant_id):
		return
	weapon_enchants[weapon_id] = enchant_id
	save_game()
	progression_changed.emit()

func get_mastery_progress(mastery_id: String) -> float:
	match mastery_id:
		"parry_5":
			return float(total_parries)
		"reach_p2":
			return 1.0 if reached_phase_2 else 0.0
		"poise_break_1":
			return 1.0 if total_poise_breaks >= 1 else 0.0
		"carve_1000":
			return total_sand_earned
		"no_hit_20":
			return best_no_hit_seconds
		"defeat_varek":
			return 1.0 if victories >= 1 else 0.0
	return 0.0

func is_mastery_claimed(mastery_id: String) -> bool:
	return bool(mastery_claimed.get(mastery_id, false))

func is_mastery_claimable(mastery_id: String) -> bool:
	if is_mastery_claimed(mastery_id):
		return false
	for def: Dictionary in MASTERY_DEFS:
		if String(def["id"]) == mastery_id:
			return get_mastery_progress(mastery_id) >= float(def["target"])
	return false

func claim_mastery(mastery_id: String) -> bool:
	if not is_mastery_claimable(mastery_id):
		return false
	mastery_claimed[mastery_id] = true
	save_game()
	progression_changed.emit()
	return true

func has_affordable_in_tab(tab_name: String) -> bool:
	if tree_nodes.is_empty():
		rebuild_tree()
	match tab_name:
		"stats":
			for def: Dictionary in STAT_DEFS:
				if can_afford_stat(String(def["id"])):
					return true
		"moves":
			for def: Dictionary in MOVE_DEFS:
				var id: String = String(def["id"])
				if not has_move(id) and not is_move_boss_locked(id) and sand >= float(def.get("cost", 999999.0)):
					return true
		"forge":
			for def: Dictionary in WEAPON_DEFS:
				var id: String = String(def["id"])
				if not has_weapon(id) and sand >= float(def["cost"]):
					return true
			for def: Dictionary in ENCHANT_DEFS:
				var id: String = String(def["id"])
				if not has_enchant(id) and sand >= float(def["cost"]):
					return true
		"mastery":
			for def: Dictionary in MASTERY_DEFS:
				if is_mastery_claimable(String(def["id"])):
					return true
	return false

# --- Derived Player Stats (including Beta 1.0 Swiftness, Combo Depth, Crit, Leech & Evolution!) ---

func _get_ascension_bonus(prefix: String) -> int:
	var total: int = 0
	for k: String in stat_levels.keys():
		if k.begins_with(prefix):
			total += int(stat_levels[k])
	return total

func get_fighter_evolution_tier() -> int:
	return clampi(get_stat_level("fighter_rank"), 0, 3)

func get_combo_max_hits() -> int:
	return clampi(3 + get_stat_level("combo_depth"), 3, 6)

func get_rebirth_soul_reward() -> float:
	# Requires fresh progress inside the CURRENT Rebirth so it cannot be spammed!
	var req_sand: float = 2500.0 * pow(1.55, float(rebirth_count))
	if rebirth_boss_clears < 1 and rebirth_sand_earned < req_sand:
		return 0.0
	var from_boss: float = float(rebirth_boss_clears) * 2.0
	var from_sand: float = floorf(sqrt(maxf(0.0, rebirth_sand_earned) / 600.0))
	return maxf(1.0, floorf(from_boss + from_sand))

func get_rebirth_mult() -> float:
	return 1.0 + ascension_souls * 0.25

func perform_rebirth() -> bool:
	var reward: float = get_rebirth_soul_reward()
	if reward <= 0.0:
		return false
	ascension_souls += reward
	rebirth_count += 1
	rebirth_sand_earned = 0.0
	rebirth_boss_clears = 0
	if rebirth_count >= highest_cycle_unlocked:
		highest_cycle_unlocked = mini(highest_cycle_unlocked + 1, 10)
	sand = 0.0
	for k: String in stat_levels.keys():
		# Keep visual Fighter Evolution rank across Rebirths!
		if k != "fighter_rank":
			stat_levels[k] = 0
	current_boss_index = 0
	rebuild_tree()
	save_game()
	sand_changed.emit(sand)
	aura_changed.emit(aura)
	progression_changed.emit()
	return true

func get_player_base_damage() -> float:
	# Flattened additive curve prevents runaway 5-way multiplication while Rebirth Souls reward prestige!
	var lvl: int = get_stat_level("attack_power")
	var asc_b: int = _get_ascension_bonus("asc_blade_")
	var evo_b: float = float(get_fighter_evolution_tier()) * 0.10
	var relic_b: float = float(get_stat_level("trophy_resonance")) * 0.08 * float(get_owned_weapon_count() - 1)
	var mastery_b: float = 0.15 if is_mastery_claimed("parry_5") else 0.0
	var dmg: float = 10.0 * (1.0 + float(lvl) * 0.14 + float(asc_b) * 0.10 + evo_b + relic_b + mastery_b) * get_rebirth_mult()
	return dmg

func get_player_swiftness_mult() -> float:
	var lvl: int = get_stat_level("attack_speed")
	var asc_b: int = _get_ascension_bonus("asc_blade_")
	var evo_b: float = float(get_fighter_evolution_tier()) * 0.05
	var mult: float = 1.0 + float(lvl) * 0.055 + float(asc_b) * 0.03 + evo_b
	if is_mastery_claimed("carve_1000"):
		mult += 0.15
	return clampf(mult, 0.90, 1.90)

func get_player_speed_mult() -> float:
	return get_player_swiftness_mult()

func get_player_reach_mult() -> float:
	return 1.0 + float(get_stat_level("blade_reach")) * 0.08

func get_crit_chance() -> float:
	return clampf(0.05 + float(get_stat_level("crit_edge")) * 0.07, 0.05, 0.72)

func get_armor_shear_mult() -> float:
	return 1.0 + float(get_stat_level("armor_shear")) * 0.14

func get_shock_mult() -> float:
	return 1.0 + float(get_stat_level("shock_force")) * 0.20

func get_throw_mult() -> float:
	return 1.0 + float(get_stat_level("throw_mastery")) * 0.28

func get_blood_siphon_pct() -> float:
	var asc_v: int = _get_ascension_bonus("asc_vessel_")
	return float(get_stat_level("blood_siphon")) * 0.015 + float(asc_v) * 0.04

func get_damage_reduction_mult() -> float:
	var red: float = clampf(float(get_stat_level("iron_will")) * 0.06, 0.0, 0.55)
	return 1.0 - red

func get_roll_iframe_bonus() -> int:
	return get_stat_level("dodge_flow") * 2

func get_elemental_mult() -> float:
	return 1.0 + float(get_stat_level("elemental_power")) * 0.20

func get_player_max_hp() -> float:
	var lvl: int = get_stat_level("max_hp")
	var asc_v: int = _get_ascension_bonus("asc_vessel_")
	var evo_mult: float = 1.0 + float(get_fighter_evolution_tier()) * 0.08
	var hp: float = (90.0 + float(lvl) * 18.0 + float(asc_v) * 25.0) * evo_mult
	if is_mastery_claimed("no_hit_20"):
		hp += 25.0
	return hp

func get_player_max_stamina() -> float:
	var lvl: int = get_stat_level("stamina")
	return 100.0 + float(lvl) * 14.0

func get_player_stamina_regen() -> float:
	var lvl: int = get_stat_level("stamina")
	return 42.0 * (1.0 + float(lvl) * 0.15)

func get_player_poise_mult() -> float:
	var lvl: int = get_stat_level("poise_break")
	var mult: float = 1.0 + float(lvl) * 0.22
	if is_mastery_claimed("poise_break_1"):
		mult *= 1.25
	return mult

func get_sand_yield_mult() -> float:
	var lvl: int = get_stat_level("sand_yield")
	var asc_a: int = _get_ascension_bonus("asc_aura_")
	var mult: float = 1.0 + float(lvl) * 0.28 + float(asc_a) * 0.40
	if game_mode == "endless":
		mult *= 1.0 + float(get_stat_level("endless_greed")) * 0.30
	if is_mastery_claimed("reach_p2"):
		mult *= 1.20
	if is_mastery_claimed("defeat_varek"):
		mult *= 1.50
	return mult

func get_aura_mult() -> float:
	var asc_a: int = _get_ascension_bonus("asc_aura_")
	var mult: float = 1.0 + float(get_stat_level("aura_gain")) * 0.25 + float(asc_a) * 0.40
	if game_mode == "endless":
		mult *= 1.0 + float(get_stat_level("endless_greed")) * 0.30
	if is_mastery_claimed("defeat_varek"):
		mult *= 1.50
	return mult

func get_parry_window_frames() -> int:
	return 11 if has_move("parry_mastery") else 7

# --- Ascension Cycle & Boss Scaling ---

func get_cycle_hp_mult() -> float:
	return pow(1.85, float(selected_cycle - 1))

func get_cycle_dmg_mult() -> float:
	return pow(1.28, float(selected_cycle - 1))

func get_cycle_speed_mult() -> float:
	return minf(1.42, 1.0 + float(selected_cycle - 1) * 0.08)

func get_cycle_sand_mult() -> float:
	return pow(2.45, float(selected_cycle - 1))

func get_cycle_sand_name() -> String:
	var b: Dictionary = BossRoster.get_boss(current_boss_index)
	return String(b.get("sand_name", "Iron Filings"))

func get_cycle_roman() -> String:
	match selected_cycle:
		1: return "I"
		2: return "II"
		3: return "III"
		4: return "IV"
		5: return "V"
		6: return "VI"
		7: return "VII"
		8: return "VIII"
		9: return "IX"
		10: return "X"
	return str(selected_cycle)

func get_varek_clash_lines() -> Array[String]:
	return BossRoster.get_clash_lines(current_boss_index, attempts)

func set_game_mode(mode: String) -> void:
	game_mode = "endless" if mode == "endless" else "story"
	save_game()
	progression_changed.emit()

func select_boss_checkpoint(idx: int) -> void:
	current_boss_index = clampi(idx, 0, highest_boss_unlocked)
	save_game()
	progression_changed.emit()

func select_cycle(cycle: int) -> void:
	selected_cycle = clampi(cycle, 1, highest_cycle_unlocked)
	save_game()
	progression_changed.emit()

func record_boss_kill(boss_idx: int) -> void:
	victories += 1
	rebirth_boss_clears += 1
	best_boss_hp_pct = 0.0
	var b: Dictionary = BossRoster.get_boss(boss_idx)
	var bid: String = String(b["id"])
	boss_defeats[bid] = int(boss_defeats.get(bid, 0)) + 1
	if boss_idx + 1 > highest_boss_cleared:
		highest_boss_cleared = mini(BossRoster.count(), boss_idx + 1)
	if boss_idx + 1 < BossRoster.count() and boss_idx + 1 > highest_boss_unlocked:
		highest_boss_unlocked = boss_idx + 1
	if boss_idx >= BossRoster.count() - 1:
		if selected_cycle >= highest_cycle_unlocked:
			highest_cycle_unlocked = selected_cycle + 1
	add_aura(roundf(float(b.get("aura_reward", 60.0)) * get_aura_mult() * pow(1.35, float(selected_cycle - 1))))
	rebuild_tree()
	save_game()
	progression_changed.emit()

func record_victory() -> void:
	record_boss_kill(current_boss_index)

func record_death(cause: String, boss_hp_pct: float) -> void:
	last_death_cause = cause
	best_boss_hp_pct = minf(best_boss_hp_pct, boss_hp_pct)
	save_game()
	progression_changed.emit()

func save_game() -> void:
	var data: Dictionary = {
		"sand": sand,
		"total_sand_earned": total_sand_earned,
		"aura": aura,
		"total_aura_earned": total_aura_earned,
		"rebirth_count": rebirth_count,
		"ascension_souls": ascension_souls,
		"rebirth_sand_earned": rebirth_sand_earned,
		"rebirth_boss_clears": rebirth_boss_clears,
		"attempts": attempts,
		"victories": victories,
		"highest_cycle_unlocked": highest_cycle_unlocked,
		"selected_cycle": selected_cycle,
		"game_mode": game_mode,
		"current_boss_index": current_boss_index,
		"highest_boss_unlocked": highest_boss_unlocked,
		"highest_boss_cleared": highest_boss_cleared,
		"endless_best_wave": endless_best_wave,
		"boss_defeats": boss_defeats,
		"last_death_cause": last_death_cause,
		"best_boss_hp_pct": best_boss_hp_pct,
		"total_parries": total_parries,
		"total_poise_breaks": total_poise_breaks,
		"reached_phase_2": reached_phase_2,
		"best_combo": best_combo,
		"best_no_hit_seconds": best_no_hit_seconds,
		"stat_levels": stat_levels,
		"unlocked_moves": unlocked_moves,
		"unlocked_weapons": unlocked_weapons,
		"equipped_weapons": equipped_weapons,
		"unlocked_enchants": unlocked_enchants,
		"weapon_enchants": weapon_enchants,
		"mastery_claimed": mastery_claimed,
	}
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))
		f.close()

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return
	var d: Dictionary = parsed as Dictionary
	sand = float(d.get("sand", 0.0))
	total_sand_earned = float(d.get("total_sand_earned", 0.0))
	aura = float(d.get("aura", 0.0))
	total_aura_earned = float(d.get("total_aura_earned", 0.0))
	rebirth_count = int(d.get("rebirth_count", 0))
	ascension_souls = float(d.get("ascension_souls", 0.0))
	rebirth_sand_earned = float(d.get("rebirth_sand_earned", 0.0))
	rebirth_boss_clears = int(d.get("rebirth_boss_clears", 0))
	attempts = int(d.get("attempts", 0))
	victories = int(d.get("victories", 0))
	highest_cycle_unlocked = maxi(1, int(d.get("highest_cycle_unlocked", 1)))
	selected_cycle = clampi(int(d.get("selected_cycle", 1)), 1, highest_cycle_unlocked)
	game_mode = String(d.get("game_mode", "story"))
	highest_boss_unlocked = clampi(int(d.get("highest_boss_unlocked", 0)), 0, BossRoster.count() - 1)
	highest_boss_cleared = clampi(int(d.get("highest_boss_cleared", 0)), 0, BossRoster.count())
	current_boss_index = clampi(int(d.get("current_boss_index", 0)), 0, highest_boss_unlocked)
	endless_best_wave = int(d.get("endless_best_wave", 0))
	last_death_cause = String(d.get("last_death_cause", ""))
	best_boss_hp_pct = float(d.get("best_boss_hp_pct", 100.0))
	total_parries = int(d.get("total_parries", 0))
	total_poise_breaks = int(d.get("total_poise_breaks", 0))
	reached_phase_2 = bool(d.get("reached_phase_2", false))
	best_combo = int(d.get("best_combo", 0))
	best_no_hit_seconds = float(d.get("best_no_hit_seconds", 0.0))
	if d.get("stat_levels") is Dictionary:
		var sl: Dictionary = d["stat_levels"]
		for k: Variant in sl.keys():
			stat_levels[String(k)] = int(sl[k])
	if d.get("unlocked_moves") is Dictionary:
		var um: Dictionary = d["unlocked_moves"]
		for k: Variant in um.keys():
			unlocked_moves[String(k)] = bool(um[k])
	if d.get("unlocked_weapons") is Dictionary:
		var uw: Dictionary = d["unlocked_weapons"]
		for k: Variant in uw.keys():
			unlocked_weapons[String(k)] = bool(uw[k])
	if d.get("equipped_weapons") is Array:
		var eq: Array = d["equipped_weapons"]
		var tmp: Array[String] = ["gauntlets", ""]
		if eq.size() >= 1: tmp[0] = String(eq[0])
		if eq.size() >= 2: tmp[1] = String(eq[1])
		equipped_weapons = tmp
	if d.get("unlocked_enchants") is Dictionary:
		var ue: Dictionary = d["unlocked_enchants"]
		for k: Variant in ue.keys():
			unlocked_enchants[String(k)] = bool(ue[k])
	if d.get("weapon_enchants") is Dictionary:
		var we: Dictionary = d["weapon_enchants"]
		for k: Variant in we.keys():
			weapon_enchants[String(k)] = String(we[k])
	if d.get("boss_defeats") is Dictionary:
		var bd: Dictionary = d["boss_defeats"]
		for k: Variant in bd.keys():
			boss_defeats[String(k)] = int(bd[k])
	if d.get("mastery_claimed") is Dictionary:
		var mc: Dictionary = d["mastery_claimed"]
		for k: Variant in mc.keys():
			mastery_claimed[String(k)] = bool(mc[k])
	rebuild_tree()

func reset_save() -> void:
	sand = 0.0
	total_sand_earned = 0.0
	aura = 0.0
	total_aura_earned = 0.0
	rebirth_count = 0
	ascension_souls = 0.0
	rebirth_sand_earned = 0.0
	rebirth_boss_clears = 0
	attempts = 0
	victories = 0
	highest_cycle_unlocked = 1
	selected_cycle = 1
	game_mode = "story"
	current_boss_index = 0
	highest_boss_unlocked = 0
	highest_boss_cleared = 0
	endless_best_wave = 0
	for k: String in boss_defeats.keys():
		boss_defeats[k] = 0
	last_death_cause = ""
	best_boss_hp_pct = 100.0
	total_parries = 0
	total_poise_breaks = 0
	reached_phase_2 = false
	best_combo = 0
	best_no_hit_seconds = 0.0
	for k: String in stat_levels.keys():
		stat_levels[k] = 0
	for k: String in unlocked_moves.keys():
		unlocked_moves[k] = false
	for k: String in unlocked_weapons.keys():
		unlocked_weapons[k] = (k == "gauntlets")
	equipped_weapons = ["gauntlets", ""]
	for k: String in unlocked_enchants.keys():
		unlocked_enchants[k] = (k == "none")
	for k: String in weapon_enchants.keys():
		weapon_enchants[k] = "none"
	for k: String in mastery_claimed.keys():
		mastery_claimed[k] = false
	rebuild_tree()
	save_game()
	sand_changed.emit(sand)
	aura_changed.emit(aura)
	progression_changed.emit()

extends Node

signal sand_changed(new_sand: float)
signal progression_changed()

const SAVE_PATH: String = "user://grit_and_ash_save.json"

var sand: float = 0.0
var total_sand_earned: float = 0.0
var attempts: int = 0
var victories: int = 0
var highest_cycle_unlocked: int = 1
var selected_cycle: int = 1

var last_death_cause: String = ""
var best_boss_hp_pct: float = 100.0
var total_parries: int = 0
var total_poise_breaks: int = 0
var reached_phase_2: bool = false
var best_combo: int = 0
var best_no_hit_seconds: float = 0.0

var stat_levels: Dictionary[String, int] = {
	"attack_power": 0,
	"attack_speed": 0,
	"max_hp": 0,
	"stamina": 0,
	"poise_break": 0,
	"sand_yield": 0,
}

var unlocked_moves: Dictionary[String, bool] = {
	"cancel_chains": false,
	"dash_strike": false,
	"parry_mastery": false,
	"air_dash": false,
	"shatter_finisher": false,
}

var unlocked_weapons: Dictionary[String, bool] = {
	"gauntlets": true,
	"greatsword": false,
}

var equipped_weapons: Array[String] = ["gauntlets", ""]

var unlocked_enchants: Dictionary[String, bool] = {
	"none": true,
	"pyre": false,
	"cryo": false,
}

var weapon_enchants: Dictionary[String, String] = {
	"gauntlets": "none",
	"greatsword": "none",
}

var mastery_claimed: Dictionary[String, bool] = {
	"parry_5": false,
	"reach_p2": false,
	"poise_break_1": false,
	"carve_1000": false,
	"no_hit_20": false,
	"defeat_varek": false,
}

const STAT_DEFS: Array[Dictionary] = [
	{
		"id": "attack_power",
		"name": "IRON EDGE",
		"desc": "+16% attack damage per level",
		"base_cost": 40.0,
		"cost_mult": 1.48,
		"max_level": 50,
		"cap_per_boss": 5,
	},
	{
		"id": "attack_speed",
		"name": "QUICKSILVER",
		"desc": "Shaves startup & recovery frames",
		"base_cost": 65.0,
		"cost_mult": 1.58,
		"max_level": 12,
		"cap_per_boss": 3,
	},
	{
		"id": "max_hp",
		"name": "ASHEN HIDE",
		"desc": "+18 max HP per level",
		"base_cost": 35.0,
		"cost_mult": 1.44,
		"max_level": 50,
		"cap_per_boss": 5,
	},
	{
		"id": "stamina",
		"name": "IRON LUNGS",
		"desc": "+14 stamina & +15% regen/lvl",
		"base_cost": 45.0,
		"cost_mult": 1.48,
		"max_level": 25,
		"cap_per_boss": 4,
	},
	{
		"id": "poise_break",
		"name": "SUNDER WEIGHT",
		"desc": "+22% poise damage per level",
		"base_cost": 55.0,
		"cost_mult": 1.52,
		"max_level": 30,
		"cap_per_boss": 4,
	},
	{
		"id": "sand_yield",
		"name": "SIPHON VESSEL",
		"desc": "+28% sand carved & harvested",
		"base_cost": 45.0,
		"cost_mult": 1.50,
		"max_level": 50,
		"cap_per_boss": 5,
	},
]

const MOVE_DEFS: Array[Dictionary] = [
	{
		"id": "cancel_chains",
		"name": "CANCEL CHAINS",
		"desc": "Cancel Light hits straight into Heavy & EX",
		"cost": 160.0,
		"req_tier": 1,
	},
	{
		"id": "dash_strike",
		"name": "DASH STRIKE",
		"desc": "Attack during Roll for a lunging punish",
		"cost": 240.0,
		"req_tier": 1,
	},
	{
		"id": "parry_mastery",
		"name": "PARRY MASTERY",
		"desc": "+4f Perfect Parry window & x4 sand burst",
		"cost": 320.0,
		"req_tier": 1,
	},
	{
		"id": "air_dash",
		"name": "AIR DASH",
		"desc": "Press Roll mid-air for an i-frame burst dash",
		"cost": 420.0,
		"req_tier": 2,
	},
	{
		"id": "shatter_finisher",
		"name": "EX SHATTER",
		"desc": "Unlocks invincible EX Finisher at 100 EX",
		"cost": 650.0,
		"req_tier": 2,
	},
]

const WEAPON_DEFS: Array[Dictionary] = [
	{
		"id": "gauntlets",
		"name": "IRON GAUNTLETS",
		"desc": "Fast rushdown combos & dense sand hose",
		"cost": 0.0,
	},
	{
		"id": "greatsword",
		"name": "EXECUTIONER GREATSWORD",
		"desc": "Massive hitstop cleaves, reach & armor shear",
		"cost": 340.0,
	},
]

const ENCHANT_DEFS: Array[Dictionary] = [
	{
		"id": "none",
		"name": "NONE",
		"desc": "Pure raw iron impact",
		"cost": 0.0,
		"color": Color(0.75, 0.72, 0.68),
	},
	{
		"id": "pyre",
		"name": "PYRE",
		"desc": "Ignites sand dunes into burning ember DoT",
		"cost": 480.0,
		"color": Color(1.0, 0.46, 0.14),
	},
	{
		"id": "cryo",
		"name": "CRYO",
		"desc": "Freezes dunes; slows boss & x2.5 Heavy SHATTER",
		"cost": 620.0,
		"color": Color(0.32, 0.88, 1.0),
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
		"desc": "Push Varek to Phase 2",
		"reward": "+20% Sand Yield",
		"target": 1.0,
	},
	{
		"id": "poise_break_1",
		"name": "KNEELED TITAN",
		"desc": "Break Varek's Poise once",
		"reward": "+25% Poise Dmg",
		"target": 1.0,
	},
	{
		"id": "carve_1000",
		"name": "DUST HARVESTER",
		"desc": "Earn 1,000 total Sand",
		"reward": "+15% Attack Speed",
		"target": 1000.0,
	},
	{
		"id": "no_hit_20",
		"name": "UNTOUCHED ASH",
		"desc": "Survive 20s without taking damage",
		"reward": "+25 Max HP",
		"target": 20.0,
	},
	{
		"id": "defeat_varek",
		"name": "GATE BREAKER",
		"desc": "Shatter Varek in combat",
		"reward": "+50% Sand & Cycle II+",
		"target": 1.0,
	},
]

func _ready() -> void:
	load_game()

func add_sand(amount: float) -> void:
	if amount <= 0.0:
		return
	sand += amount
	total_sand_earned += amount
	sand_changed.emit(sand)

func spend_sand(amount: float) -> bool:
	if sand + 0.001 < amount:
		return false
	sand = maxf(0.0, sand - amount)
	sand_changed.emit(sand)
	return true

func get_stat_level(stat_id: String) -> int:
	var lvl: int = stat_levels.get(stat_id, 0)
	return lvl

func get_stat_cost(stat_id: String) -> float:
	for def: Dictionary in STAT_DEFS:
		if String(def["id"]) == stat_id:
			var base_cost: float = float(def["base_cost"])
			var mult: float = float(def["cost_mult"])
			var lvl: int = get_stat_level(stat_id)
			return floorf(base_cost * pow(mult, float(lvl)))
	return 999999.0

func get_stat_max_level(stat_id: String) -> int:
	for def: Dictionary in STAT_DEFS:
		if String(def["id"]) == stat_id:
			return int(def["max_level"])
	return 1

func get_stat_boss_cap(stat_id: String) -> int:
	for def: Dictionary in STAT_DEFS:
		if String(def["id"]) == stat_id:
			var max_l: int = int(def["max_level"])
			var per_boss: int = int(def.get("cap_per_boss", 5))
			return mini(max_l, per_boss * maxi(1, highest_cycle_unlocked))
	return 1

func is_stat_boss_capped(stat_id: String) -> bool:
	var lvl: int = get_stat_level(stat_id)
	return lvl >= get_stat_boss_cap(stat_id) and lvl < get_stat_max_level(stat_id)

func get_move_req_tier(move_id: String) -> int:
	for def: Dictionary in MOVE_DEFS:
		if String(def["id"]) == move_id:
			return int(def.get("req_tier", 1))
	return 1

func is_move_boss_locked(move_id: String) -> bool:
	return highest_cycle_unlocked < get_move_req_tier(move_id)

func buy_stat(stat_id: String) -> bool:
	var lvl: int = get_stat_level(stat_id)
	if lvl >= get_stat_boss_cap(stat_id):
		return false
	var cost: float = get_stat_cost(stat_id)
	if not spend_sand(cost):
		return false
	stat_levels[stat_id] = lvl + 1
	save_game()
	progression_changed.emit()
	return true

func has_move(move_id: String) -> bool:
	var val: bool = unlocked_moves.get(move_id, false)
	return val

func get_move_cost(move_id: String) -> float:
	for def: Dictionary in MOVE_DEFS:
		if String(def["id"]) == move_id:
			return float(def["cost"])
	return 999999.0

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

func has_weapon(weapon_id: String) -> bool:
	var val: bool = unlocked_weapons.get(weapon_id, false)
	return val

func get_weapon_cost(weapon_id: String) -> float:
	for def: Dictionary in WEAPON_DEFS:
		if String(def["id"]) == weapon_id:
			return float(def["cost"])
	return 999999.0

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
	save_game()
	progression_changed.emit()
	return true

func equip_weapon_slot(slot_idx: int, weapon_id: String) -> void:
	if slot_idx < 0 or slot_idx > 1:
		return
	if not has_weapon(weapon_id):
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

func has_enchant(enchant_id: String) -> bool:
	var val: bool = unlocked_enchants.get(enchant_id, false)
	return val

func get_enchant_cost(enchant_id: String) -> float:
	for def: Dictionary in ENCHANT_DEFS:
		if String(def["id"]) == enchant_id:
			return float(def["cost"])
	return 999999.0

func buy_enchant(enchant_id: String) -> bool:
	if has_enchant(enchant_id):
		return false
	var cost: float = get_enchant_cost(enchant_id)
	if not spend_sand(cost):
		return false
	unlocked_enchants[enchant_id] = true
	# Auto-apply to first un-enchanted unlocked weapon for immediate joy!
	if get_weapon_enchant("gauntlets") == "none":
		weapon_enchants["gauntlets"] = enchant_id
	elif has_weapon("greatsword") and get_weapon_enchant("greatsword") == "none":
		weapon_enchants["greatsword"] = enchant_id
	save_game()
	progression_changed.emit()
	return true

func get_weapon_enchant(weapon_id: String) -> String:
	var e: String = weapon_enchants.get(weapon_id, "none")
	return e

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
	var val: bool = mastery_claimed.get(mastery_id, false)
	return val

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
	match tab_name:
		"stats":
			for def: Dictionary in STAT_DEFS:
				var id: String = String(def["id"])
				if get_stat_level(id) < get_stat_boss_cap(id) and sand >= get_stat_cost(id):
					return true
		"moves":
			for def: Dictionary in MOVE_DEFS:
				var id: String = String(def["id"])
				if not has_move(id) and not is_move_boss_locked(id) and sand >= float(def["cost"]):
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

# --- Derived Player Stats ---

func get_player_base_damage() -> float:
	var lvl: int = get_stat_level("attack_power")
	var dmg: float = 10.0 * (1.0 + float(lvl) * 0.16)
	if is_mastery_claimed("parry_5"):
		dmg *= 1.15
	return dmg

func get_player_speed_mult() -> float:
	var lvl: int = get_stat_level("attack_speed")
	var mult: float = 1.0 + float(lvl) * 0.045
	if is_mastery_claimed("carve_1000"):
		mult += 0.15
	return clampf(mult, 1.0, 1.58)

func get_player_max_hp() -> float:
	var lvl: int = get_stat_level("max_hp")
	var hp: float = 90.0 + float(lvl) * 18.0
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
	var mult: float = 1.0 + float(lvl) * 0.28
	if is_mastery_claimed("reach_p2"):
		mult *= 1.20
	if is_mastery_claimed("defeat_varek"):
		mult *= 1.50
	return mult

func get_parry_window_frames() -> int:
	return 11 if has_move("parry_mastery") else 7

# --- Ascension Cycle Scaling ---

func get_cycle_hp_mult() -> float:
	return pow(1.85, float(selected_cycle - 1))

func get_cycle_dmg_mult() -> float:
	return pow(1.28, float(selected_cycle - 1))

func get_cycle_speed_mult() -> float:
	return minf(1.42, 1.0 + float(selected_cycle - 1) * 0.08)

func get_cycle_sand_mult() -> float:
	return pow(2.45, float(selected_cycle - 1))

func get_cycle_sand_name() -> String:
	if selected_cycle == 1:
		return "Iron Filings"
	if selected_cycle == 2:
		return "Tempered Slag"
	if selected_cycle == 3:
		return "Molten Cinder"
	return "Star-Iron Grit"

func get_cycle_roman() -> String:
	match selected_cycle:
		1:
			return "I"
		2:
			return "II"
		3:
			return "III"
		4:
			return "IV"
		5:
			return "V"
		6:
			return "VI"
		7:
			return "VII"
		8:
			return "VIII"
		9:
			return "IX"
		10:
			return "X"
	return str(selected_cycle)

func select_cycle(cycle: int) -> void:
	selected_cycle = clampi(cycle, 1, highest_cycle_unlocked)
	save_game()
	progression_changed.emit()

func record_victory() -> void:
	victories += 1
	best_boss_hp_pct = 0.0
	if selected_cycle >= highest_cycle_unlocked:
		highest_cycle_unlocked = selected_cycle + 1
	save_game()
	progression_changed.emit()

func record_death(cause: String, boss_hp_pct: float) -> void:
	last_death_cause = cause
	best_boss_hp_pct = minf(best_boss_hp_pct, boss_hp_pct)
	save_game()
	progression_changed.emit()

# --- Dynamic 2-Line Mortal Kombat Clash Intros ---

func get_varek_clash_lines() -> Array[String]:
	if selected_cycle >= 2:
		return [
			"VAREK: You come back wearing the heat of Cycle %s." % get_cycle_roman(),
			"ASHBORN: Still made of rust. Still mine to grind.",
		]
	if victories >= 1:
		return [
			"VAREK: The gate fell once. Not again.",
			"ASHBORN: Just farming your armor for the next one.",
		]
	if attempts <= 1:
		return [
			"VAREK: Another hollow blade at my threshold?",
			"ASHBORN: I only need what breaks off you.",
		]
	if last_death_cause == "delayed_overhead":
		return [
			"VAREK: You still panic-roll before the third swing drops.",
			"ASHBORN: Then I'll wait a heartbeat longer.",
		]
	if last_death_cause == "low_sweep":
		return [
			"VAREK: Keep staring at my helm and lose your ankles.",
			"ASHBORN: Saw the cyan gleam. Jumping next.",
		]
	if last_death_cause == "leap_slam":
		return [
			"VAREK: Nowhere on this stone escapes my furnace.",
			"ASHBORN: Good. Heat makes the sand burn brighter.",
		]
	if reached_phase_2 and total_parries >= 4:
		return [
			"VAREK: You read the gold gleam well, little vessel.",
			"ASHBORN: Your furnace core is right behind it.",
		]
	if reached_phase_2:
		return [
			"VAREK: You cracked my rust. Now choke on the ember.",
			"ASHBORN: Means I'm halfway through you.",
		]
	if attempts >= 8:
		return [
			"VAREK: Eight graves? Or just one long lesson?",
			"ASHBORN: One lesson. Every grain sticks.",
		]
	if last_death_cause == "thrust":
		return [
			"VAREK: Step back, chime rings—and you still flinch.",
			"ASHBORN: Next chime feeds my parry.",
		]
	return [
		"VAREK: Dust returns to dust, ashborn.",
		"ASHBORN: Not until I fill this vessel.",
	]

# --- Number Formatting ---

static func format_num(val: float) -> String:
	var n: float = maxf(0.0, val)
	if n >= 1000000.0:
		return "%.2fM" % (n / 1000000.0)
	if n >= 10000.0:
		return "%.1fK" % (n / 1000.0)
	if n >= 1000.0:
		var k: int = int(floorf(n))
		var s: String = str(k)
		var out: String = ""
		var count: int = 0
		for i in range(s.length() - 1, -1, -1):
			if count > 0 and count % 3 == 0:
				out = "," + out
			out = s[i] + out
			count += 1
		return out
	return str(int(floorf(n)))

# --- Save / Load ---

func save_game() -> void:
	var data: Dictionary = {
		"sand": sand,
		"total_sand_earned": total_sand_earned,
		"attempts": attempts,
		"victories": victories,
		"highest_cycle_unlocked": highest_cycle_unlocked,
		"selected_cycle": selected_cycle,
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
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data, "\t"))
		file.close()

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed as Dictionary
	sand = float(d.get("sand", 0.0))
	total_sand_earned = float(d.get("total_sand_earned", 0.0))
	attempts = int(d.get("attempts", 0))
	victories = int(d.get("victories", 0))
	highest_cycle_unlocked = maxi(1, int(d.get("highest_cycle_unlocked", 1)))
	selected_cycle = clampi(int(d.get("selected_cycle", 1)), 1, highest_cycle_unlocked)
	last_death_cause = String(d.get("last_death_cause", ""))
	best_boss_hp_pct = float(d.get("best_boss_hp_pct", 100.0))
	total_parries = int(d.get("total_parries", 0))
	total_poise_breaks = int(d.get("total_poise_breaks", 0))
	reached_phase_2 = bool(d.get("reached_phase_2", false))
	best_combo = int(d.get("best_combo", 0))
	best_no_hit_seconds = float(d.get("best_no_hit_seconds", 0.0))

	if d.has("stat_levels") and typeof(d["stat_levels"]) == TYPE_DICTIONARY:
		var sl: Dictionary = d["stat_levels"] as Dictionary
		for key: Variant in sl.keys():
			var ks: String = String(key)
			if stat_levels.has(ks):
				stat_levels[ks] = int(sl[key])

	if d.has("unlocked_moves") and typeof(d["unlocked_moves"]) == TYPE_DICTIONARY:
		var um: Dictionary = d["unlocked_moves"] as Dictionary
		for key: Variant in um.keys():
			var ks: String = String(key)
			if unlocked_moves.has(ks):
				unlocked_moves[ks] = bool(um[key])

	if d.has("unlocked_weapons") and typeof(d["unlocked_weapons"]) == TYPE_DICTIONARY:
		var uw: Dictionary = d["unlocked_weapons"] as Dictionary
		for key: Variant in uw.keys():
			var ks: String = String(key)
			if unlocked_weapons.has(ks):
				unlocked_weapons[ks] = bool(uw[key])
	unlocked_weapons["gauntlets"] = true

	if d.has("equipped_weapons") and typeof(d["equipped_weapons"]) == TYPE_ARRAY:
		var eq: Array = d["equipped_weapons"] as Array
		if eq.size() >= 1:
			equipped_weapons[0] = String(eq[0]) if has_weapon(String(eq[0])) else "gauntlets"
		if eq.size() >= 2:
			var w2: String = String(eq[1])
			equipped_weapons[1] = w2 if (w2 != "" and has_weapon(w2)) else ""

	if d.has("unlocked_enchants") and typeof(d["unlocked_enchants"]) == TYPE_DICTIONARY:
		var ue: Dictionary = d["unlocked_enchants"] as Dictionary
		for key: Variant in ue.keys():
			var ks: String = String(key)
			if unlocked_enchants.has(ks):
				unlocked_enchants[ks] = bool(ue[key])
	unlocked_enchants["none"] = true

	if d.has("weapon_enchants") and typeof(d["weapon_enchants"]) == TYPE_DICTIONARY:
		var we: Dictionary = d["weapon_enchants"] as Dictionary
		for key: Variant in we.keys():
			var ks: String = String(key)
			if weapon_enchants.has(ks):
				var eid: String = String(we[key])
				weapon_enchants[ks] = eid if has_enchant(eid) else "none"

	if d.has("mastery_claimed") and typeof(d["mastery_claimed"]) == TYPE_DICTIONARY:
		var mc: Dictionary = d["mastery_claimed"] as Dictionary
		for key: Variant in mc.keys():
			var ks: String = String(key)
			if mastery_claimed.has(ks):
				mastery_claimed[ks] = bool(mc[key])

func reset_save() -> void:
	sand = 0.0
	total_sand_earned = 0.0
	attempts = 0
	victories = 0
	highest_cycle_unlocked = 1
	selected_cycle = 1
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
	unlocked_weapons = {"gauntlets": true, "greatsword": false}
	equipped_weapons = ["gauntlets", ""]
	unlocked_enchants = {"none": true, "pyre": false, "cryo": false}
	weapon_enchants = {"gauntlets": "none", "greatsword": "none"}
	for k: String in mastery_claimed.keys():
		mastery_claimed[k] = false
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	sand_changed.emit(sand)
	progression_changed.emit()

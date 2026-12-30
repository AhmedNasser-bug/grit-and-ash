class_name SkillTreeGenerator
extends RefCounted

# Value-Balanced Radial Constellation Skill Tree Generator
# Computes node costs deterministically from utility-per-cost weights:
#   base_cost = round(32 * (power_value ^ 1.18) * (1.40 ^ depth) * (1.95 ^ (req_tier - 1)))
# Dynamically expands an outer Ascension Star-Ring for every boss tier beyond Boss 5!

const BRANCH_META: Dictionary = {
	"core":      {"name": "CORE",      "color": Color(1.0, 0.78, 0.28), "angle": 0.0},
	"blade":     {"name": "BLADE",     "color": Color(1.0, 0.44, 0.26), "angle": -PI * 0.78},
	"breaker":   {"name": "BREAKER",   "color": Color(0.96, 0.70, 0.28), "angle": -PI * 0.22},
	"shadow":    {"name": "SHADOW",    "color": Color(0.36, 0.90, 1.0), "angle": PI * 0.08},
	"vessel":    {"name": "VESSEL",    "color": Color(0.48, 0.88, 0.46), "angle": PI * 0.56},
	"elemental": {"name": "ELEMENTAL", "color": Color(0.76, 0.48, 1.0), "angle": PI * 0.94},
}

static func compute_base_cost(power_value: float, depth: int, req_tier: int) -> float:
	var tier_exp: float = float(maxi(0, req_tier - 1))
	var raw: float = 32.0 * pow(maxf(0.5, power_value), 1.18) * pow(1.40, float(maxi(0, depth))) * pow(1.88, tier_exp)
	return maxf(25.0, roundf(raw / 5.0) * 5.0)

static func compute_level_cost(node: Dictionary, level: int) -> float:
	var base_c: float = float(node.get("base_cost", 40.0))
	var mult: float = float(node.get("cost_mult", 1.48))
	return floorf(base_c * pow(mult, float(maxi(0, level))))

static func _make_stat(
	id: String, name_s: String, short_lbl: String, desc_s: String, branch: String,
	nx: float, ny: float, depth: int, req_tier: int, power_value: float,
	cost_mult: float, max_lvl: int, cap_per_boss: int, parents: Array,
	icon_id: String = "", capstone: bool = false, currency: String = "sand"
) -> Dictionary:
	var bm: Dictionary = BRANCH_META[branch] as Dictionary
	var bc: float = compute_base_cost(power_value, depth, req_tier)
	if currency == "aura":
		bc = maxf(20.0, roundf(bc * 0.35 / 5.0) * 5.0)
	return {
		"id": id,
		"kind": "stat",
		"name": name_s,
		"label": short_lbl,
		"desc": desc_s,
		"branch": branch,
		"color": bm["color"] as Color,
		"x": nx,
		"y": ny,
		"r": 14.5 if capstone else 12.0,
		"depth": depth,
		"req_tier": req_tier,
		"power_value": power_value,
		"base_cost": bc,
		"cost_mult": cost_mult,
		"max_level": max_lvl,
		"cap_per_boss": cap_per_boss,
		"parents": parents,
		"icon": icon_id if icon_id != "" else id,
		"capstone": capstone,
		"currency": currency,
	}

static func _make_move(
	id: String, name_s: String, short_lbl: String, desc_s: String, branch: String,
	nx: float, ny: float, depth: int, req_tier: int, power_value: float,
	parents: Array, icon_id: String = "", capstone: bool = false
) -> Dictionary:
	var bm: Dictionary = BRANCH_META[branch] as Dictionary
	var bc: float = compute_base_cost(power_value, depth, req_tier)
	return {
		"id": id,
		"kind": "move",
		"name": name_s,
		"label": short_lbl,
		"desc": desc_s,
		"branch": branch,
		"color": bm["color"] as Color,
		"x": nx,
		"y": ny,
		"r": 14.5 if capstone else 11.8,
		"depth": depth,
		"req_tier": req_tier,
		"power_value": power_value,
		"base_cost": bc,
		"cost": bc,
		"cost_mult": 1.0,
		"max_level": 1,
		"cap_per_boss": 1,
		"parents": parents,
		"icon": icon_id if icon_id != "" else id,
		"capstone": capstone,
		"currency": "sand",
	}

# Returns the complete 30+ node radial constellation expanded dynamically for boss_tier >= 6
static func build_tree(unlocked_boss_tier: int = 1) -> Array[Dictionary]:
	var nodes: Array[Dictionary] = []

	# --- CENTER CORE ---
	var core_node: Dictionary = _make_stat(
		"sand_yield", "SIPHON VESSEL", "VESSEL", "+28% Sand carved & harvested per level",
		"core", 0.0, 0.0, 0, 1, 1.15, 1.48, 50, 5, [], "sand_yield", true
	)
	core_node["base_cost"] = 45.0
	nodes.append(core_node)

	# --- BRANCH 1: BLADE & SWIFTNESS (Upper-Left Sector) ---
	var atk: Dictionary = _make_stat(
		"attack_power", "IRON EDGE", "EDGE", "+16% attack damage per level",
		"blade", -76.0, -48.0, 1, 1, 1.00, 1.46, 50, 5, ["sand_yield"], "attack_power"
	)
	atk["base_cost"] = 40.0
	nodes.append(atk)

	var spd: Dictionary = _make_stat(
		"attack_speed", "SWIFTNESS", "SWIFT", "Faster weapon swing speed & frames",
		"blade", -146.0, -86.0, 2, 1, 1.10, 1.54, 18, 3, ["attack_power"], "attack_speed"
	)
	spd["base_cost"] = 65.0
	nodes.append(spd)

	nodes.append(_make_stat(
		"combo_depth", "CHAIN ARTS", "COMBO", "+1 max hit per combo chain (up to 6!)",
		"blade", -176.0, -142.0, 3, 1, 1.55, 2.05, 3, 1, ["attack_speed"], "cancel_chains", true
	))
	nodes.append(_make_stat(
		"crit_edge", "RAZOR CRIT", "CRIT", "+7% critical slash chance (x1.9 dmg)",
		"blade", -114.0, -128.0, 2, 2, 1.25, 1.55, 12, 3, ["attack_power"], "greatsword"
	))
	nodes.append(_make_stat(
		"blade_reach", "LONG ARC", "REACH", "+8% slash arc & strike reach",
		"blade", -216.0, -54.0, 3, 2, 1.18, 1.56, 8, 2, ["attack_speed"], "spear"
	))
	nodes.append(_make_move(
		"overdrive_finisher", "BLADE STORM", "STORM", "6-hit finisher unleashes twin shockwave",
		"blade", -242.0, -118.0, 4, 3, 2.10, ["combo_depth", "blade_reach"], "shatter_finisher", true
	))

	# --- BRANCH 2: TITAN BREAKER (Upper-Right Sector) ---
	var pb: Dictionary = _make_stat(
		"poise_break", "SUNDER WEIGHT", "SUNDER", "+22% poise damage per level",
		"breaker", 76.0, -48.0, 1, 1, 1.05, 1.48, 30, 4, ["sand_yield"], "poise_break"
	)
	pb["base_cost"] = 55.0
	nodes.append(pb)

	nodes.append(_make_stat(
		"armor_shear", "ARMOR SHEAR", "SHEAR", "+14% extra sand chunks carved per hit",
		"breaker", 142.0, -84.0, 2, 1, 1.08, 1.52, 20, 4, ["poise_break"], "warhammer"
	))
	nodes.append(_make_stat(
		"shock_force", "CONCUSSION", "SHOCK", "+20% Head Hit shock buildup",
		"breaker", 118.0, -132.0, 2, 2, 1.12, 1.50, 12, 3, ["poise_break"], "poise_break"
	))
	nodes.append(_make_stat(
		"throw_mastery", "IRON GRAPPLE", "GRAPPLE", "+28% Throw slam damage & poise",
		"breaker", 204.0, -54.0, 3, 2, 1.22, 1.54, 10, 2, ["armor_shear"], "gauntlets"
	))
	nodes.append(_make_move(
		"quake_slam", "EARTHSHAKER", "QUAKE", "Heavy finishers erupt floor sand waves",
		"breaker", 204.0, -126.0, 4, 3, 1.95, ["armor_shear", "shock_force"], "warhammer", true
	))
	nodes.append(_make_move(
		"titan_execution", "GODSLAYER", "SLAYER", "+35% damage vs Staggered & Collapsed bosses",
		"breaker", 268.0, -88.0, 4, 4, 2.25, ["quake_slam", "throw_mastery"], "greatsword", true
	))

	# --- BRANCH 3: SHADOW & PARRY (Right Sector) ---
	var cc: Dictionary = _make_move(
		"cancel_chains", "CANCEL CHAINS", "CANCEL", "Cancel hits straight into Heavy, Swap & EX",
		"shadow", 96.0, 18.0, 1, 1, 1.35, ["sand_yield"], "cancel_chains"
	)
	cc["base_cost"] = 160.0
	cc["cost"] = 160.0
	nodes.append(cc)

	var ds: Dictionary = _make_move(
		"dash_strike", "DASH STRIKE", "LUNGE", "Attack during Roll for a lunging punish",
		"shadow", 162.0, 24.0, 2, 1, 1.65, ["cancel_chains"], "dash_strike"
	)
	ds["base_cost"] = 240.0
	ds["cost"] = 240.0
	nodes.append(ds)

	var pm: Dictionary = _make_move(
		"parry_mastery", "PARRY MASTERY", "PARRY", "+4f Perfect Parry window & x4 sand burst",
		"shadow", 224.0, 8.0, 3, 1, 2.00, ["dash_strike"], "parry_mastery", true
	)
	pm["base_cost"] = 320.0
	pm["cost"] = 320.0
	nodes.append(pm)

	nodes.append(_make_stat(
		"dodge_flow", "PHANTOM STEP", "FLOW", "+2 roll i-frames & cheaper rolls/lvl",
		"shadow", 150.0, 82.0, 2, 2, 1.18, 1.56, 8, 2, ["cancel_chains"], "air_dash"
	))
	var ad: Dictionary = _make_move(
		"air_dash", "AIR DASH", "AIRDASH", "Press Roll mid-air for an i-frame burst",
		"shadow", 220.0, 74.0, 3, 2, 1.85, ["dodge_flow"], "air_dash", true
	)
	ad["base_cost"] = 420.0
	ad["cost"] = 420.0
	nodes.append(ad)

	var sf: Dictionary = _make_move(
		"shatter_finisher", "EX SHATTER", "EX", "Unlocks invincible EX Finisher at 100 EX",
		"shadow", 280.0, 42.0, 4, 2, 2.40, ["parry_mastery", "air_dash"], "shatter_finisher", true
	)
	sf["base_cost"] = 650.0
	sf["cost"] = 650.0
	nodes.append(sf)

	nodes.append(_make_move(
		"shadow_riposte", "SHADOW RIPOSTE", "RIPOSTE", "Perfect Parry triggers instant counter slash",
		"shadow", 274.0, 112.0, 4, 3, 2.15, ["air_dash"], "scythes", true
	))

	# --- BRANCH 4: VESSEL & EVOLUTION (Bottom Sector) ---
	var hp_n: Dictionary = _make_stat(
		"max_hp", "ASHEN HIDE", "HIDE", "+18 max HP per level",
		"vessel", 0.0, 72.0, 1, 1, 0.92, 1.44, 50, 5, ["sand_yield"], "max_hp"
	)
	hp_n["base_cost"] = 35.0
	nodes.append(hp_n)

	var st_n: Dictionary = _make_stat(
		"stamina", "IRON LUNGS", "LUNGS", "+14 stamina & +15% regen per level",
		"vessel", -66.0, 108.0, 2, 1, 0.98, 1.46, 25, 4, ["max_hp"], "stamina"
	)
	st_n["base_cost"] = 45.0
	nodes.append(st_n)

	nodes.append(_make_stat(
		"blood_siphon", "BLOOD SIPHON", "LEECH", "Heal +1.5% damage dealt as HP on hit",
		"vessel", 66.0, 108.0, 2, 2, 1.32, 1.62, 10, 2, ["max_hp"], "pyre"
	))
	nodes.append(_make_stat(
		"iron_will", "IRON WILL", "GUARD", "-6% incoming damage taken per level",
		"vessel", -22.0, 154.0, 3, 2, 1.30, 1.60, 10, 2, ["stamina"], "max_hp"
	))
	nodes.append(_make_move(
		"second_wind", "SECOND WIND", "REVIVE", "Survive 1 lethal hit per boss at 35% HP",
		"vessel", 52.0, 162.0, 3, 3, 2.00, ["blood_siphon", "iron_will"], "aura_crest", true
	))
	nodes.append(_make_stat(
		"fighter_rank", "FIGHTER SOUL", "EVOLVE", "Evolve SF2 Ronin visual form (Tiers I-III) +8% all stats",
		"vessel", 14.0, 214.0, 4, 1, 1.40, 2.10, 3, 1, ["max_hp"], "fighter_rank", true, "aura"
	))

	# --- BRANCH 5: ELEMENTAL & AURA (Left Sector) ---
	nodes.append(_make_stat(
		"aura_gain", "AURA VESSEL", "AURA+", "+25% Aura earned in Combat & Endless",
		"elemental", -98.0, 18.0, 1, 1, 1.05, 1.50, 25, 5, ["sand_yield"], "aura_crest"
	))
	nodes.append(_make_stat(
		"elemental_power", "ARCANE TEMPER", "ELEM+", "+20% Pyre/Cryo/Volt/Venom effect power",
		"elemental", -166.0, 34.0, 2, 2, 1.25, 1.54, 20, 4, ["aura_gain"], "volt"
	))
	nodes.append(_make_stat(
		"magnet_siphon", "GREED SIPHON", "MAGNET", "+15% bonus Sand on 5+ hit combos",
		"elemental", -148.0, 92.0, 2, 2, 1.15, 1.48, 15, 3, ["aura_gain"], "sand_yield"
	))
	nodes.append(_make_stat(
		"trophy_resonance", "RELIC ECHO", "RELIC", "+12% damage per unique weapon owned",
		"elemental", -228.0, 66.0, 3, 3, 1.45, 1.65, 10, 2, ["elemental_power", "magnet_siphon"], "chakram"
	))
	nodes.append(_make_stat(
		"endless_greed", "ENDLESS ASCENT", "ASCEND", "+30% Sand & Aura inside Endless Mode",
		"elemental", -276.0, 16.0, 4, 3, 1.40, 1.62, 15, 3, ["elemental_power"], "venom", true
	))

	# --- PROCEDURAL OUTER ASCENSION STAR-RING (Expands infinitely as player beats Bosses 5+) ---
	var extra_rings: int = maxi(0, unlocked_boss_tier - 5)
	for ring: int in range(extra_rings):
		var tier_n: int = 6 + ring
		var rad: float = 310.0 + float(ring) * 58.0
		var ring_specs: Array[Dictionary] = [
			{"id": "asc_blade_t%d" % tier_n, "name": "ASCEND EDGE %d" % tier_n, "lbl": "A-EDGE %d" % tier_n, "branch": "blade", "ang": -PI * 0.72, "parent": "overdrive_finisher", "icon": "attack_power", "desc": "+12% damage & +3% swiftness (Ascension)"},
			{"id": "asc_vessel_t%d" % tier_n, "name": "ASCEND SOUL %d" % tier_n, "lbl": "A-SOUL %d" % tier_n, "branch": "vessel", "ang": PI * 0.52, "parent": "second_wind", "icon": "fighter_rank", "desc": "+25 max HP & +4% leech (Ascension)"},
			{"id": "asc_aura_t%d" % tier_n, "name": "ASCEND AURA %d" % tier_n, "lbl": "A-AURA %d" % tier_n, "branch": "elemental", "ang": PI * 0.96, "parent": "endless_greed", "icon": "aura_crest", "desc": "+40% Aura & Sand yield (Ascension)"},
		]
		for rs: Dictionary in ring_specs:
			var ang: float = float(rs["ang"]) + float(ring) * 0.08
			nodes.append(_make_stat(
				String(rs["id"]), String(rs["name"]), String(rs["lbl"]), String(rs["desc"]),
				String(rs["branch"]), cos(ang) * rad, sin(ang) * (rad * 0.72),
				5 + ring, tier_n, 1.50 + float(ring) * 0.30, 1.65, 10, 10,
				[String(rs["parent"])], String(rs["icon"]), true, "aura"
			))

	return nodes

static func get_node_by_id(nodes: Array[Dictionary], node_id: String) -> Dictionary:
	for n: Dictionary in nodes:
		if String(n["id"]) == node_id:
			return n
	return {}

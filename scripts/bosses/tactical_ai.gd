class_name TacticalAI
extends RefCounted

# Real-Time Adaptive Boss Tactical Brain
# Tracks the player's last 16 combat actions (roll, jump, parry, light, heavy, retreat)
# and dynamically adapts boss choices with roll-catch delays, parry-bait feints,
# anti-air punishes, shard volleys, and mirror-guard ripostes!

const WINDOW_SIZE: int = 16

var history: Array[String] = []
var adapt_cooldown: int = 0

func reset() -> void:
	history.clear()
	adapt_cooldown = 0

func record_player_action(act: String) -> void:
	if act == "":
		return
	history.append(act)
	if history.size() > WINDOW_SIZE:
		history.remove_at(0)

func _habit_ratio(tag: String) -> float:
	if history.is_empty():
		return 0.0
	var c: int = 0
	for h: String in history:
		if h == tag:
			c += 1
	return float(c) / float(history.size())

func get_habits() -> Dictionary:
	return {
		"roll": _habit_ratio("roll"),
		"jump": _habit_ratio("jump"),
		"parry": _habit_ratio("parry"),
		"light": _habit_ratio("light"),
		"heavy": _habit_ratio("heavy"),
	}

func choose_decision(
	archetype: String,
	abs_dx: float,
	phase: int,
	player_airborne: bool,
	last_was_high: bool,
	is_endless: bool,
	endless_wave: int
) -> Dictionary:
	if adapt_cooldown > 0:
		adapt_cooldown -= 1

	var h: Dictionary = get_habits()
	var roll_h: float = float(h["roll"])
	var jump_h: float = float(h["jump"])
	var parry_h: float = float(h["parry"])
	var light_h: float = float(h["light"])

	var smart_level: float = 0.28
	if archetype == "assassin":
		smart_level = 0.56
	elif archetype == "juggernaut":
		smart_level = 0.45
	elif archetype == "duelist":
		smart_level = 0.78
	elif archetype == "sovereign":
		smart_level = 0.90
	if is_endless:
		smart_level = minf(0.96, smart_level + float(endless_wave) * 0.04)

	# 1. Anti-Air punish when player jumps in
	if player_airborne and abs_dx < 145.0 and randf() < smart_level * (0.45 + jump_h * 0.8):
		adapt_cooldown = 90
		return {"action": "anti_air", "delay_bonus": 0, "feint": false, "tag": "ANTI-AIR READ!"}

	# 2. Mirror Guard against light-combo spam (Kaelen, Malakor & Endless waves)
	if (archetype == "duelist" or archetype == "sovereign" or (is_endless and endless_wave >= 2)) and abs_dx < 96.0 and light_h >= 0.36 and adapt_cooldown <= 0 and randf() < smart_level * 0.62:
		adapt_cooldown = 150
		return {"action": "guard", "delay_bonus": 0, "feint": false, "tag": "GUARDING SPAM!"}

	# 3. Parry-Bait Feint (flashes Gold, swaps to unblockable Crimson!)
	if parry_h >= 0.22 and abs_dx < 130.0 and adapt_cooldown <= 0 and randf() < smart_level * 0.65:
		adapt_cooldown = 160
		return {"action": "feint_grab", "delay_bonus": 4, "feint": true, "tag": "PARRY BAIT!"}

	# 4. Roll-Catch Delay (adds delayed windup on overhead slam)
	var delay_b: int = 0
	var tag_s: String = ""
	if roll_h >= 0.28 and adapt_cooldown <= 0 and randf() < smart_level * 0.72:
		delay_b = 10
		adapt_cooldown = 130
		tag_s = "ROLL-CATCH!"

	# 5. Archetype range & rhythm decisions
	if abs_dx > 180.0:
		if (archetype == "assassin" or archetype == "sovereign" or phase == 2) and randf() < 0.45:
			return {"action": "shard_volley", "delay_bonus": 0, "feint": false, "tag": ""}
		if phase == 2 and randf() < 0.50:
			return {"action": "leap_slam", "delay_bonus": 0, "feint": false, "tag": ""}
		return {"action": "charge", "delay_bonus": delay_b, "feint": false, "tag": tag_s}

	if abs_dx > 125.0:
		if phase == 2 and randf() < 0.35:
			return {"action": "leap_slam", "delay_bonus": 0, "feint": false, "tag": ""}
		if (archetype == "assassin" or archetype == "sovereign") and randf() < 0.32:
			return {"action": "shard_volley", "delay_bonus": 0, "feint": false, "tag": ""}
		return {"action": "charge", "delay_bonus": delay_b, "feint": false, "tag": tag_s}

	# Close melee mixup
	var r: float = randf()
	if last_was_high and r < 0.50:
		return {"action": "sweep", "delay_bonus": 0, "feint": false, "tag": ""}
	if r < 0.32:
		return {"action": "overhead", "delay_bonus": delay_b, "feint": false, "tag": tag_s}
	if r < 0.60:
		return {"action": "high_cleave", "delay_bonus": 0, "feint": false, "tag": ""}
	if r < 0.80:
		return {"action": "sweep", "delay_bonus": 0, "feint": false, "tag": ""}
	return {"action": "charge", "delay_bonus": delay_b, "feint": false, "tag": tag_s}

class_name FrameData
extends RefCounted

# Beta 1.0 SF2 Directional Frame Data — 6 Weapons × Extended 6-Hit Combos + Slash Ribbon Metadata

class AttackSpec extends RefCounted:
	var id: String = ""
	var weapon: String = "gauntlets"
	var limb: String = "weapon"         # "weapon", "r_hand", "l_hand", "r_foot", "l_foot"
	var hit_zone_bias: String = "mid"   # "high", "mid", "low"
	var startup: int = 5
	var active: int = 4
	var recovery: int = 9
	var hitstop: int = 3
	var damage_mult: float = 1.0
	var poise_dmg: float = 10.0
	var sand_burst: int = 22
	var stamina_cost: float = 9.0
	var ex_gain: float = 7.0
	var knockback: Vector2 = Vector2(55.0, -25.0)
	var lunge_x: float = 48.0
	var is_heavy: bool = false
	var is_kick: bool = false
	var is_air: bool = false
	var is_super: bool = false
	var is_ex: bool = false
	var is_throw: bool = false
	var is_finisher: bool = false
	var knockdown: bool = false
	var pose_windup: String = "punch_wind"
	var pose_strike: String = "jab_hit"
	var pose_follow: String = "idle"
	var arc_style: String = "jab"
	var ribbon_width: float = 9.0
	var ribbon_arc_deg: float = 115.0
	var slash_color: Color = Color(1.0, 0.88, 0.56)
	var cancel_into: Array[String] = []

	func total_frames() -> int:
		return startup + active + recovery

static func get_attack(attack_id: String, swiftness_mult: float = 1.0) -> AttackSpec:
	var s: AttackSpec = AttackSpec.new()
	s.id = attack_id
	match attack_id:
		# --- 1. IRON GAUNTLETS (Rapid Rushdown, up to 6-hit chain) ---
		"gauntlet_l1":
			s.weapon = "gauntlets"; s.limb = "r_hand"; s.hit_zone_bias = "mid"
			s.startup = 4; s.active = 3; s.recovery = 7; s.hitstop = 3
			s.damage_mult = 0.88; s.poise_dmg = 8.0; s.sand_burst = 18; s.stamina_cost = 6.5; s.ex_gain = 6.0
			s.knockback = Vector2(40.0, -20.0); s.lunge_x = 58.0
			s.pose_windup = "punch_wind"; s.pose_strike = "jab_hit"; s.pose_follow = "guard_mid"
			s.arc_style = "jab"; s.ribbon_width = 7.0; s.ribbon_arc_deg = 85.0
		"gauntlet_l2":
			s.weapon = "gauntlets"; s.limb = "l_hand"; s.hit_zone_bias = "high"
			s.startup = 5; s.active = 3; s.recovery = 8; s.hitstop = 3
			s.damage_mult = 1.08; s.poise_dmg = 11.0; s.sand_burst = 24; s.stamina_cost = 7.5; s.ex_gain = 7.0
			s.knockback = Vector2(54.0, -32.0); s.lunge_x = 76.0
			s.pose_windup = "cross_wind"; s.pose_strike = "cross_hit"; s.pose_follow = "guard_mid"
			s.arc_style = "cross"; s.ribbon_width = 8.5; s.ribbon_arc_deg = 110.0
		"gauntlet_l3", "gauntlet_up":
			s.weapon = "gauntlets"; s.limb = "r_hand"; s.hit_zone_bias = "high"
			s.startup = 6; s.active = 5; s.recovery = 11; s.hitstop = 5
			s.damage_mult = 1.48; s.poise_dmg = 18.0; s.sand_burst = 32; s.stamina_cost = 11.0; s.ex_gain = 9.0
			s.knockback = Vector2(72.0, -105.0); s.lunge_x = 92.0; s.is_heavy = true
			s.pose_windup = "upper_wind"; s.pose_strike = "upper_hit"; s.pose_follow = "idle"
			s.arc_style = "uppercut"; s.ribbon_width = 11.0; s.ribbon_arc_deg = 140.0
		"gauntlet_l4":
			s.weapon = "gauntlets"; s.limb = "l_hand"; s.hit_zone_bias = "mid"
			s.startup = 5; s.active = 4; s.recovery = 9; s.hitstop = 4
			s.damage_mult = 1.38; s.poise_dmg = 16.0; s.sand_burst = 30; s.stamina_cost = 9.5; s.ex_gain = 9.0
			s.knockback = Vector2(68.0, -38.0); s.lunge_x = 104.0
			s.pose_windup = "haymaker_wind"; s.pose_strike = "cross_hit"; s.pose_follow = "guard_mid"
			s.arc_style = "cross"; s.ribbon_width = 10.5; s.ribbon_arc_deg = 135.0
		"gauntlet_l5":
			s.weapon = "gauntlets"; s.limb = "r_hand"; s.hit_zone_bias = "high"
			s.startup = 6; s.active = 5; s.recovery = 10; s.hitstop = 5
			s.damage_mult = 1.72; s.poise_dmg = 22.0; s.sand_burst = 36; s.stamina_cost = 11.5; s.ex_gain = 11.0
			s.knockback = Vector2(92.0, -68.0); s.lunge_x = 132.0; s.is_heavy = true
			s.pose_windup = "upper_wind"; s.pose_strike = "haymaker_hit"; s.pose_follow = "guard_mid"
			s.arc_style = "haymaker"; s.ribbon_width = 12.5; s.ribbon_arc_deg = 155.0
		"gauntlet_l6":
			s.weapon = "gauntlets"; s.limb = "r_hand"; s.hit_zone_bias = "high"
			s.startup = 8; s.active = 6; s.recovery = 12; s.hitstop = 7
			s.damage_mult = 2.45; s.poise_dmg = 32.0; s.sand_burst = 50; s.stamina_cost = 14.0; s.ex_gain = 15.0
			s.knockback = Vector2(160.0, -108.0); s.lunge_x = 185.0; s.is_heavy = true; s.is_finisher = true; s.knockdown = true
			s.pose_windup = "haymaker_wind"; s.pose_strike = "ex_punch"; s.pose_follow = "guard_mid"
			s.arc_style = "ex_barrage"; s.ribbon_width = 16.0; s.ribbon_arc_deg = 185.0
		"gauntlet_fwd", "gauntlet_dash", "gauntlet_h":
			s.weapon = "gauntlets"; s.limb = "r_hand"; s.hit_zone_bias = "high"
			s.startup = 9; s.active = 5; s.recovery = 13; s.hitstop = 6
			s.damage_mult = 2.05; s.poise_dmg = 25.0; s.sand_burst = 42; s.stamina_cost = 15.0; s.ex_gain = 13.0
			s.knockback = Vector2(140.0, -75.0); s.lunge_x = 170.0; s.is_heavy = true; s.knockdown = true
			s.pose_windup = "haymaker_wind"; s.pose_strike = "haymaker_hit"; s.pose_follow = "guard_mid"
			s.arc_style = "haymaker"; s.ribbon_width = 13.0; s.ribbon_arc_deg = 160.0
		"gauntlet_back":
			s.weapon = "gauntlets"; s.limb = "r_hand"; s.hit_zone_bias = "high"
			s.startup = 7; s.active = 4; s.recovery = 11; s.hitstop = 5
			s.damage_mult = 1.48; s.poise_dmg = 17.0; s.sand_burst = 30; s.stamina_cost = 11.0; s.ex_gain = 9.0
			s.knockback = Vector2(96.0, -45.0); s.lunge_x = -65.0
			s.pose_windup = "upper_wind"; s.pose_strike = "cross_hit"; s.pose_follow = "idle"
			s.arc_style = "cross"; s.ribbon_width = 9.0
		"gauntlet_down":
			s.weapon = "gauntlets"; s.limb = "r_hand"; s.hit_zone_bias = "low"
			s.startup = 6; s.active = 4; s.recovery = 10; s.hitstop = 4
			s.damage_mult = 1.25; s.poise_dmg = 14.0; s.sand_burst = 26; s.stamina_cost = 10.0; s.ex_gain = 8.0
			s.knockback = Vector2(75.0, -30.0); s.lunge_x = 70.0
			s.pose_windup = "crouch"; s.pose_strike = "low_punch"; s.pose_follow = "crouch"
			s.arc_style = "low"; s.ribbon_width = 9.0
		"gauntlet_air":
			s.weapon = "gauntlets"; s.limb = "r_hand"; s.hit_zone_bias = "high"
			s.startup = 4; s.active = 6; s.recovery = 9; s.hitstop = 5
			s.damage_mult = 1.45; s.poise_dmg = 16.0; s.sand_burst = 30; s.stamina_cost = 9.0; s.ex_gain = 9.0
			s.knockback = Vector2(75.0, 50.0); s.lunge_x = 95.0; s.is_air = true
			s.pose_windup = "jump"; s.pose_strike = "haymaker_hit"; s.pose_follow = "jump"
			s.arc_style = "meteor"; s.ribbon_width = 11.0
		"gauntlet_super":
			s.weapon = "gauntlets"; s.limb = "r_hand"; s.hit_zone_bias = "high"
			s.startup = 8; s.active = 7; s.recovery = 13; s.hitstop = 7
			s.damage_mult = 2.65; s.poise_dmg = 34.0; s.sand_burst = 56; s.stamina_cost = 19.0; s.ex_gain = 18.0
			s.knockback = Vector2(165.0, -95.0); s.lunge_x = 240.0; s.is_heavy = true; s.is_super = true; s.is_finisher = true; s.knockdown = true
			s.pose_windup = "haymaker_wind"; s.pose_strike = "upper_hit"; s.pose_follow = "guard_mid"
			s.arc_style = "ex_barrage"; s.ribbon_width = 15.0; s.ribbon_arc_deg = 175.0
		"gauntlet_ex":
			s.weapon = "gauntlets"; s.limb = "r_hand"; s.hit_zone_bias = "high"
			s.startup = 5; s.active = 9; s.recovery = 12; s.hitstop = 8
			s.damage_mult = 4.40; s.poise_dmg = 52.0; s.sand_burst = 80; s.stamina_cost = 0.0; s.ex_gain = 0.0
			s.knockback = Vector2(190.0, -125.0); s.lunge_x = 220.0; s.is_heavy = true; s.is_ex = true; s.is_finisher = true; s.knockdown = true
			s.pose_windup = "upper_wind"; s.pose_strike = "ex_punch"; s.pose_follow = "guard_mid"
			s.arc_style = "ex_barrage"; s.ribbon_width = 20.0; s.ribbon_arc_deg = 210.0

		# --- 2. EXECUTIONER GREATSWORD (Heavy Cleaves) ---
		"sword_l1":
			s.weapon = "greatsword"; s.limb = "weapon"; s.hit_zone_bias = "mid"
			s.startup = 7; s.active = 5; s.recovery = 11; s.hitstop = 5
			s.damage_mult = 1.62; s.poise_dmg = 19.0; s.sand_burst = 36; s.stamina_cost = 12.0; s.ex_gain = 10.0
			s.knockback = Vector2(82.0, -40.0); s.lunge_x = 90.0
			s.pose_windup = "sword_wind_hi"; s.pose_strike = "sword_slash_mid"; s.pose_follow = "sword_follow"
			s.arc_style = "slash_down"; s.ribbon_width = 13.0; s.ribbon_arc_deg = 155.0; s.slash_color = Color(1.0, 0.78, 0.34)
		"sword_l2":
			s.weapon = "greatsword"; s.limb = "weapon"; s.hit_zone_bias = "high"
			s.startup = 8; s.active = 5; s.recovery = 12; s.hitstop = 5
			s.damage_mult = 1.92; s.poise_dmg = 24.0; s.sand_burst = 44; s.stamina_cost = 14.0; s.ex_gain = 12.0
			s.knockback = Vector2(96.0, -72.0); s.lunge_x = 108.0; s.is_heavy = true
			s.pose_windup = "sword_wind_lo"; s.pose_strike = "sword_slash_up"; s.pose_follow = "sword_wind_hi"
			s.arc_style = "slash_up"; s.ribbon_width = 14.5; s.ribbon_arc_deg = 165.0; s.slash_color = Color(1.0, 0.72, 0.28)
		"sword_l3", "sword_up":
			s.weapon = "greatsword"; s.limb = "weapon"; s.hit_zone_bias = "high"
			s.startup = 8; s.active = 6; s.recovery = 13; s.hitstop = 6
			s.damage_mult = 2.15; s.poise_dmg = 28.0; s.sand_burst = 48; s.stamina_cost = 16.0; s.ex_gain = 13.0
			s.knockback = Vector2(92.0, -115.0); s.lunge_x = 112.0; s.is_heavy = true
			s.pose_windup = "sword_wind_lo"; s.pose_strike = "sword_slash_up"; s.pose_follow = "sword_wind_hi"
			s.arc_style = "slash_up"; s.ribbon_width = 15.0; s.ribbon_arc_deg = 175.0; s.slash_color = Color(1.0, 0.80, 0.36)
		"sword_l4":
			s.weapon = "greatsword"; s.limb = "weapon"; s.hit_zone_bias = "mid"
			s.startup = 8; s.active = 5; s.recovery = 11; s.hitstop = 6
			s.damage_mult = 2.28; s.poise_dmg = 30.0; s.sand_burst = 50; s.stamina_cost = 15.0; s.ex_gain = 13.0
			s.knockback = Vector2(115.0, -45.0); s.lunge_x = 132.0; s.is_heavy = true
			s.pose_windup = "sword_wind_hi"; s.pose_strike = "sword_cleave"; s.pose_follow = "sword_follow"
			s.arc_style = "cleave"; s.ribbon_width = 16.0; s.ribbon_arc_deg = 180.0; s.slash_color = Color(1.0, 0.66, 0.24)
		"sword_l5":
			s.weapon = "greatsword"; s.limb = "weapon"; s.hit_zone_bias = "low"
			s.startup = 8; s.active = 5; s.recovery = 11; s.hitstop = 6
			s.damage_mult = 2.48; s.poise_dmg = 34.0; s.sand_burst = 54; s.stamina_cost = 16.0; s.ex_gain = 14.0
			s.knockback = Vector2(128.0, -78.0); s.lunge_x = 148.0; s.is_heavy = true
			s.pose_windup = "crouch"; s.pose_strike = "sword_sweep_lo"; s.pose_follow = "sword_wind_hi"
			s.arc_style = "low"; s.ribbon_width = 16.0; s.ribbon_arc_deg = 180.0; s.slash_color = Color(1.0, 0.62, 0.22)
		"sword_l6", "sword_fwd", "sword_dash", "sword_h":
			s.weapon = "greatsword"; s.limb = "weapon"; s.hit_zone_bias = "high"
			s.startup = 11; s.active = 6; s.recovery = 15; s.hitstop = 7
			s.damage_mult = 3.05; s.poise_dmg = 42.0; s.sand_burst = 64; s.stamina_cost = 19.0; s.ex_gain = 17.0
			s.knockback = Vector2(175.0, -92.0); s.lunge_x = 190.0; s.is_heavy = true; s.is_finisher = true; s.knockdown = true
			s.pose_windup = "sword_wind_hi"; s.pose_strike = "sword_cleave"; s.pose_follow = "sword_follow"
			s.arc_style = "cleave"; s.ribbon_width = 20.0; s.ribbon_arc_deg = 205.0; s.slash_color = Color(1.0, 0.72, 0.24)
		"sword_back":
			s.weapon = "greatsword"; s.limb = "weapon"; s.hit_zone_bias = "mid"
			s.startup = 9; s.active = 5; s.recovery = 13; s.hitstop = 6
			s.damage_mult = 2.05; s.poise_dmg = 26.0; s.sand_burst = 46; s.stamina_cost = 15.0; s.ex_gain = 11.0
			s.knockback = Vector2(118.0, -55.0); s.lunge_x = -62.0; s.is_heavy = true
			s.pose_windup = "sword_wind_hi"; s.pose_strike = "sword_slash_mid"; s.pose_follow = "idle"
			s.arc_style = "slash_down"; s.ribbon_width = 14.0
		"sword_down":
			s.weapon = "greatsword"; s.limb = "weapon"; s.hit_zone_bias = "low"
			s.startup = 8; s.active = 5; s.recovery = 12; s.hitstop = 5
			s.damage_mult = 1.88; s.poise_dmg = 22.0; s.sand_burst = 40; s.stamina_cost = 14.0; s.ex_gain = 11.0
			s.knockback = Vector2(90.0, -35.0); s.lunge_x = 85.0; s.knockdown = true
			s.pose_windup = "crouch"; s.pose_strike = "sword_sweep_lo"; s.pose_follow = "crouch"
			s.arc_style = "low"; s.ribbon_width = 13.5
		"sword_air":
			s.weapon = "greatsword"; s.limb = "weapon"; s.hit_zone_bias = "high"
			s.startup = 6; s.active = 7; s.recovery = 10; s.hitstop = 6
			s.damage_mult = 2.35; s.poise_dmg = 28.0; s.sand_burst = 48; s.stamina_cost = 13.0; s.ex_gain = 13.0
			s.knockback = Vector2(90.0, 65.0); s.lunge_x = 120.0; s.is_heavy = true; s.is_air = true
			s.pose_windup = "sword_wind_hi"; s.pose_strike = "sword_cleave"; s.pose_follow = "jump"
			s.arc_style = "meteor"; s.ribbon_width = 15.0
		"sword_super":
			s.weapon = "greatsword"; s.limb = "weapon"; s.hit_zone_bias = "high"
			s.startup = 10; s.active = 8; s.recovery = 15; s.hitstop = 8
			s.damage_mult = 3.55; s.poise_dmg = 46.0; s.sand_burst = 72; s.stamina_cost = 22.0; s.ex_gain = 20.0
			s.knockback = Vector2(185.0, -105.0); s.lunge_x = 265.0; s.is_heavy = true; s.is_super = true; s.is_finisher = true; s.knockdown = true
			s.pose_windup = "sword_wind_hi"; s.pose_strike = "sword_cleave"; s.pose_follow = "sword_follow"
			s.arc_style = "ex_cleave"; s.ribbon_width = 20.0; s.ribbon_arc_deg = 210.0
		"sword_ex":
			s.weapon = "greatsword"; s.limb = "weapon"; s.hit_zone_bias = "high"
			s.startup = 6; s.active = 9; s.recovery = 13; s.hitstop = 9
			s.damage_mult = 5.40; s.poise_dmg = 64.0; s.sand_burst = 95; s.stamina_cost = 0.0; s.ex_gain = 0.0
			s.knockback = Vector2(210.0, -140.0); s.lunge_x = 235.0; s.is_heavy = true; s.is_ex = true; s.is_finisher = true; s.knockdown = true
			s.pose_windup = "sword_wind_hi"; s.pose_strike = "sword_cleave"; s.pose_follow = "sword_follow"
			s.arc_style = "ex_cleave"; s.ribbon_width = 24.0; s.ribbon_arc_deg = 230.0

		# --- 3. TWIN BLOOD-SCYTHES (Blistering crimson multi-hit arcs) ---
		"scythe_l1", "scythe_l2", "scythe_l3", "scythe_l4", "scythe_l5", "scythe_l6", "scythe_fwd", "scythe_up", "scythe_down", "scythe_back", "scythe_air", "scythe_super", "scythe_ex":
			var step_s: int = 1
			if attack_id.ends_with("l2"): step_s = 2
			elif attack_id.ends_with("l3") or attack_id.ends_with("up"): step_s = 3
			elif attack_id.ends_with("l4"): step_s = 4
			elif attack_id.ends_with("l5"): step_s = 5
			elif attack_id.ends_with("l6") or attack_id.ends_with("fwd"): step_s = 6
			var is_ex_s: bool = attack_id.ends_with("ex")
			var is_sup_s: bool = attack_id.ends_with("super")
			s.weapon = "scythes"; s.limb = "weapon"
			s.hit_zone_bias = "low" if attack_id.ends_with("down") else ("high" if (step_s >= 3 or is_ex_s) else "mid")
			s.startup = 4 if (not is_sup_s and step_s < 6) else 6
			s.active = 6 if is_ex_s else 4
			s.recovery = 7 if step_s < 6 else 11
			s.hitstop = 7 if is_ex_s else (5 if step_s >= 5 else 3)
			s.damage_mult = 4.9 if is_ex_s else (3.1 if is_sup_s else (1.05 + float(step_s) * 0.24))
			s.poise_dmg = 50.0 if is_ex_s else (10.0 + float(step_s) * 3.8)
			s.sand_burst = 80 if is_ex_s else (28 + step_s * 5)
			s.stamina_cost = 0.0 if is_ex_s else (7.5 + float(step_s) * 1.1)
			s.ex_gain = 0.0 if is_ex_s else (8.0 + float(step_s) * 1.2)
			s.lunge_x = -60.0 if attack_id.ends_with("back") else (210.0 if is_ex_s else (88.0 + float(step_s) * 18.0))
			s.knockback = Vector2(180.0 if (is_ex_s or step_s == 6) else 62.0, -90.0 if step_s >= 5 else -32.0)
			s.is_heavy = (step_s >= 5 or is_sup_s or is_ex_s)
			s.is_air = attack_id.ends_with("air")
			s.is_super = is_sup_s; s.is_ex = is_ex_s
			s.is_finisher = (step_s == 6 or is_sup_s or is_ex_s)
			s.knockdown = (step_s == 6 or is_sup_s or is_ex_s)
			s.pose_windup = "sword_wind_hi" if step_s % 2 == 1 else "sword_wind_lo"
			s.pose_strike = "sword_slash_mid" if step_s % 2 == 1 else "sword_slash_up"
			s.pose_follow = "guard_mid"
			s.arc_style = "slash_down" if step_s % 2 == 1 else "slash_up"
			s.ribbon_width = 20.0 if is_ex_s else (11.0 + float(step_s) * 1.3)
			s.ribbon_arc_deg = 225.0 if is_ex_s else (145.0 + float(step_s) * 12.0)
			s.slash_color = Color(1.0, 0.24, 0.34)

		# --- 4. SUN-SPEAR HALBERD (Longest reach, golden crit thrusts) ---
		"spear_l1", "spear_l2", "spear_l3", "spear_l4", "spear_l5", "spear_l6", "spear_fwd", "spear_up", "spear_down", "spear_back", "spear_air", "spear_super", "spear_ex":
			var step_p: int = 1
			if attack_id.ends_with("l2"): step_p = 2
			elif attack_id.ends_with("l3") or attack_id.ends_with("up"): step_p = 3
			elif attack_id.ends_with("l4"): step_p = 4
			elif attack_id.ends_with("l5"): step_p = 5
			elif attack_id.ends_with("l6") or attack_id.ends_with("fwd"): step_p = 6
			var is_ex_p: bool = attack_id.ends_with("ex")
			var is_sup_p: bool = attack_id.ends_with("super")
			s.weapon = "spear"; s.limb = "weapon"
			s.hit_zone_bias = "high" if (step_p == 3 or is_ex_p) else ("low" if attack_id.ends_with("down") else "mid")
			s.startup = 5 if not is_sup_p else 7
			s.active = 7 if is_ex_p else 4
			s.recovery = 9 if step_p < 6 else 12
			s.hitstop = 8 if is_ex_p else (6 if step_p >= 5 else 4)
			s.damage_mult = 5.1 if is_ex_p else (3.3 if is_sup_p else (1.28 + float(step_p) * 0.28))
			s.poise_dmg = 54.0 if is_ex_p else (14.0 + float(step_p) * 4.5)
			s.sand_burst = 82 if is_ex_p else (30 + step_p * 5)
			s.stamina_cost = 0.0 if is_ex_p else (9.0 + float(step_p) * 1.2)
			s.ex_gain = 0.0 if is_ex_p else (9.0 + float(step_p) * 1.4)
			s.lunge_x = -65.0 if attack_id.ends_with("back") else (240.0 if is_ex_p else (110.0 + float(step_p) * 18.0))
			s.knockback = Vector2(185.0 if (is_ex_p or step_p == 6) else 76.0, -78.0 if step_p >= 5 else -32.0)
			s.is_heavy = (step_p >= 4 or is_sup_p or is_ex_p)
			s.is_air = attack_id.ends_with("air")
			s.is_super = is_sup_p; s.is_ex = is_ex_p
			s.is_finisher = (step_p == 6 or is_sup_p or is_ex_p)
			s.knockdown = (step_p == 6 or is_sup_p or is_ex_p)
			s.pose_windup = "cross_wind"
			s.pose_strike = "sword_slash_mid" if step_p != 3 else "sword_slash_up"
			s.pose_follow = "guard_mid"
			s.arc_style = "jab" if step_p % 2 == 1 else "slash_up"
			s.ribbon_width = 18.0 if is_ex_p else (10.0 + float(step_p) * 1.2)
			s.ribbon_arc_deg = 190.0 if is_ex_p else 130.0
			s.slash_color = Color(1.0, 0.90, 0.36)

		# --- 5. SIEGE WARHAMMER (Cataclysmic poise & shockwaves) ---
		"hammer_l1", "hammer_l2", "hammer_l3", "hammer_l4", "hammer_l5", "hammer_l6", "hammer_fwd", "hammer_up", "hammer_down", "hammer_back", "hammer_air", "hammer_super", "hammer_ex":
			var step_h: int = 1
			if attack_id.ends_with("l2"): step_h = 2
			elif attack_id.ends_with("l3") or attack_id.ends_with("up"): step_h = 3
			elif attack_id.ends_with("l4"): step_h = 4
			elif attack_id.ends_with("l5"): step_h = 5
			elif attack_id.ends_with("l6") or attack_id.ends_with("fwd"): step_h = 6
			var is_ex_h: bool = attack_id.ends_with("ex")
			var is_sup_h: bool = attack_id.ends_with("super")
			s.weapon = "warhammer"; s.limb = "weapon"
			s.hit_zone_bias = "low" if attack_id.ends_with("down") else "high"
			s.startup = 7 if is_ex_h else (9 + (1 if step_h >= 5 else 0))
			s.active = 8 if is_ex_h else 6
			s.recovery = 13 if step_h < 6 else 16
			s.hitstop = 10 if is_ex_h else (8 if step_h >= 5 else 6)
			s.damage_mult = 6.2 if is_ex_h else (4.1 if is_sup_h else (1.95 + float(step_h) * 0.36))
			s.poise_dmg = 82.0 if is_ex_h else (28.0 + float(step_h) * 8.0)
			s.sand_burst = 105 if is_ex_h else (44 + step_h * 8)
			s.stamina_cost = 0.0 if is_ex_h else (14.0 + float(step_h) * 1.5)
			s.ex_gain = 0.0 if is_ex_s_dummy(is_ex_h) else (12.0 + float(step_h) * 1.5)
			s.lunge_x = -50.0 if attack_id.ends_with("back") else (200.0 if is_ex_h else (85.0 + float(step_h) * 18.0))
			s.knockback = Vector2(210.0 if (is_ex_h or step_h == 6) else 108.0, -110.0 if step_h >= 5 else -48.0)
			s.is_heavy = true
			s.is_air = attack_id.ends_with("air")
			s.is_super = is_sup_h; s.is_ex = is_ex_h
			s.is_finisher = (step_h == 6 or is_sup_h or is_ex_h)
			s.knockdown = (step_h >= 4 or is_sup_h or is_ex_h)
			s.pose_windup = "sword_wind_hi"
			s.pose_strike = "sword_cleave"
			s.pose_follow = "sword_follow"
			s.arc_style = "cleave"
			s.ribbon_width = 25.0 if is_ex_h else (15.0 + float(step_h) * 1.5)
			s.ribbon_arc_deg = 235.0 if is_ex_h else 190.0
			s.slash_color = Color(1.0, 0.56, 0.22)

		# --- 6. SOLAR CHAKRAM (Whirling golden arcs & massive sand harvest) ---
		"chakram_l1", "chakram_l2", "chakram_l3", "chakram_l4", "chakram_l5", "chakram_l6", "chakram_fwd", "chakram_up", "chakram_down", "chakram_back", "chakram_air", "chakram_super", "chakram_ex":
			var step_c: int = 1
			if attack_id.ends_with("l2"): step_c = 2
			elif attack_id.ends_with("l3") or attack_id.ends_with("up"): step_c = 3
			elif attack_id.ends_with("l4"): step_c = 4
			elif attack_id.ends_with("l5"): step_c = 5
			elif attack_id.ends_with("l6") or attack_id.ends_with("fwd"): step_c = 6
			var is_ex_c: bool = attack_id.ends_with("ex")
			var is_sup_c: bool = attack_id.ends_with("super")
			s.weapon = "chakram"; s.limb = "weapon"
			s.hit_zone_bias = "high" if (step_c >= 3 or is_ex_c) else "mid"
			s.startup = 4 if not is_sup_c else 6
			s.active = 8 if is_ex_c else 5
			s.recovery = 8 if step_c < 6 else 11
			s.hitstop = 8 if is_ex_c else (6 if step_c >= 5 else 4)
			s.damage_mult = 5.5 if is_ex_c else (3.6 if is_sup_c else (1.35 + float(step_c) * 0.30))
			s.poise_dmg = 58.0 if is_ex_c else (15.0 + float(step_c) * 4.5)
			s.sand_burst = 110 if is_ex_c else (42 + step_c * 7)
			s.stamina_cost = 0.0 if is_ex_c else (8.5 + float(step_c) * 1.1)
			s.ex_gain = 0.0 if is_ex_c else (10.0 + float(step_c) * 1.5)
			s.lunge_x = -65.0 if attack_id.ends_with("back") else (225.0 if is_ex_c else (115.0 + float(step_c) * 16.0))
			s.knockback = Vector2(180.0 if (is_ex_c or step_c == 6) else 72.0, -82.0 if step_c >= 5 else -28.0)
			s.is_heavy = (step_c >= 4 or is_sup_c or is_ex_c)
			s.is_air = attack_id.ends_with("air")
			s.is_super = is_sup_c; s.is_ex = is_ex_c
			s.is_finisher = (step_c == 6 or is_sup_c or is_ex_c)
			s.knockdown = (step_c == 6 or is_sup_c or is_ex_c)
			s.pose_windup = "sword_wind_hi" if step_c % 2 == 1 else "upper_wind"
			s.pose_strike = "sword_slash_mid" if step_c % 2 == 1 else "sword_slash_up"
			s.pose_follow = "guard_mid"
			s.arc_style = "ex_cleave" if is_ex_c else "slash_down"
			s.ribbon_width = 22.0 if is_ex_c else (13.0 + float(step_c) * 1.4)
			s.ribbon_arc_deg = 250.0 if is_ex_c else 210.0
			s.slash_color = Color(1.0, 0.84, 0.28)

		# --- SF2 MARTIAL ARTS KICKS (All weapons!) ---
		"kick_n":
			s.weapon = "kick"; s.limb = "r_foot"; s.hit_zone_bias = "mid"
			s.startup = 5; s.active = 4; s.recovery = 9; s.hitstop = 4
			s.damage_mult = 1.15; s.poise_dmg = 12.0; s.sand_burst = 22; s.stamina_cost = 8.0; s.ex_gain = 7.0
			s.knockback = Vector2(72.0, -28.0); s.lunge_x = 64.0; s.is_kick = true
			s.pose_windup = "kick_wind"; s.pose_strike = "kick_mid"; s.pose_follow = "guard_mid"
			s.arc_style = "kick_mid"; s.ribbon_width = 9.0; s.slash_color = Color(0.92, 0.94, 1.0)
		"kick_fwd":
			s.weapon = "kick"; s.limb = "r_foot"; s.hit_zone_bias = "mid"
			s.startup = 7; s.active = 4; s.recovery = 11; s.hitstop = 5
			s.damage_mult = 1.42; s.poise_dmg = 18.0; s.sand_burst = 28; s.stamina_cost = 10.0; s.ex_gain = 8.0
			s.knockback = Vector2(145.0, -40.0); s.lunge_x = 120.0; s.is_kick = true; s.is_heavy = true
			s.pose_windup = "kick_wind"; s.pose_strike = "kick_fwd"; s.pose_follow = "idle"
			s.arc_style = "kick_fwd"; s.ribbon_width = 11.0; s.slash_color = Color(0.95, 0.90, 0.72)
		"kick_up":
			s.weapon = "kick"; s.limb = "r_foot"; s.hit_zone_bias = "high"
			s.startup = 7; s.active = 5; s.recovery = 12; s.hitstop = 6
			s.damage_mult = 1.72; s.poise_dmg = 22.0; s.sand_burst = 34; s.stamina_cost = 12.0; s.ex_gain = 10.0
			s.knockback = Vector2(82.0, -115.0); s.lunge_x = 92.0; s.is_kick = true; s.is_heavy = true
			s.pose_windup = "kick_wind"; s.pose_strike = "kick_high"; s.pose_follow = "idle"
			s.arc_style = "kick_high"; s.ribbon_width = 12.5; s.ribbon_arc_deg = 160.0; s.slash_color = Color(1.0, 0.88, 0.42)
		"kick_down":
			s.weapon = "kick"; s.limb = "r_foot"; s.hit_zone_bias = "low"
			s.startup = 7; s.active = 5; s.recovery = 13; s.hitstop = 5
			s.damage_mult = 1.38; s.poise_dmg = 24.0; s.sand_burst = 30; s.stamina_cost = 11.0; s.ex_gain = 9.0
			s.knockback = Vector2(68.0, -90.0); s.lunge_x = 115.0; s.is_kick = true; s.knockdown = true
			s.pose_windup = "crouch"; s.pose_strike = "kick_sweep"; s.pose_follow = "crouch"
			s.arc_style = "low"; s.ribbon_width = 11.0; s.slash_color = Color(0.86, 0.90, 0.98)
		"kick_back":
			s.weapon = "kick"; s.limb = "r_foot"; s.hit_zone_bias = "high"
			s.startup = 6; s.active = 4; s.recovery = 10; s.hitstop = 5
			s.damage_mult = 1.48; s.poise_dmg = 19.0; s.sand_burst = 28; s.stamina_cost = 10.0; s.ex_gain = 9.0
			s.knockback = Vector2(108.0, -45.0); s.lunge_x = -85.0; s.is_kick = true
			s.pose_windup = "kick_wind"; s.pose_strike = "kick_high"; s.pose_follow = "idle"
			s.arc_style = "kick_high"; s.ribbon_width = 10.5
		"kick_air":
			s.weapon = "kick"; s.limb = "r_foot"; s.hit_zone_bias = "high"
			s.startup = 5; s.active = 6; s.recovery = 9; s.hitstop = 5
			s.damage_mult = 1.52; s.poise_dmg = 17.0; s.sand_burst = 30; s.stamina_cost = 9.0; s.ex_gain = 9.0
			s.knockback = Vector2(88.0, 48.0); s.lunge_x = 128.0; s.is_kick = true; s.is_air = true
			s.pose_windup = "jump"; s.pose_strike = "kick_air"; s.pose_follow = "jump"
			s.arc_style = "meteor"; s.ribbon_width = 12.0

		"throw_slam":
			s.weapon = "throw"; s.limb = "r_hand"; s.hit_zone_bias = "mid"
			s.startup = 4; s.active = 8; s.recovery = 12; s.hitstop = 8
			s.damage_mult = 2.40; s.poise_dmg = 38.0; s.sand_burst = 50; s.stamina_cost = 14.0; s.ex_gain = 18.0
			s.knockback = Vector2(180.0, -90.0); s.lunge_x = 30.0; s.is_throw = true; s.is_heavy = true; s.knockdown = true
			s.pose_windup = "guard_mid"; s.pose_strike = "ex_punch"; s.pose_follow = "idle"
			s.arc_style = "throw"; s.ribbon_width = 14.0

		_:
			s.weapon = "gauntlets"; s.limb = "r_hand"
			s.startup = 5; s.active = 3; s.recovery = 8; s.hitstop = 3
			s.damage_mult = 1.0; s.poise_dmg = 10.0; s.sand_burst = 20

	# Weapon Poise Identity: fast weapons shred HP/Sand; heavy weapons break poise!
	match s.weapon:
		"gauntlets":
			s.poise_dmg *= 0.48
		"scythes":
			s.poise_dmg *= 0.42
		"chakram":
			s.poise_dmg *= 0.55
		"warhammer":
			s.poise_dmg *= 1.45

	# True Swiftness Physics: higher swiftness shaves startup & recovery frames sharply!
	var spd: float = clampf(swiftness_mult, 0.85, 1.95)
	s.startup = maxi(2, int(roundf(float(s.startup) / spd)))
	s.recovery = maxi(3, int(roundf(float(s.recovery) / spd)))
	return s

static func is_ex_s_dummy(v: bool) -> bool:
	return v

static func weapon_prefix(w_id: String) -> String:
	match w_id:
		"greatsword": return "sword"
		"scythes": return "scythe"
		"spear": return "spear"
		"warhammer": return "hammer"
		"chakram": return "chakram"
		_: return "gauntlet"

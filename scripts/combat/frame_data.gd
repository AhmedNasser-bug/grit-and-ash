class_name FrameData
extends RefCounted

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
	var knockdown: bool = false
	var pose_windup: String = "jab_wind"
	var pose_strike: String = "jab_hit"
	var pose_follow: String = "idle"
	var arc_style: String = "jab"
	var cancel_into: Array[String] = []

	func total_frames() -> int:
		return startup + active + recovery

static func get_attack(attack_id: String, speed_mult: float = 1.0) -> AttackSpec:
	var s: AttackSpec = AttackSpec.new()
	s.id = attack_id
	match attack_id:
		# --- IRON GAUNTLETS (SF2 Directional Matrix) ---
		"gauntlet_l1":
			s.weapon = "gauntlets"; s.limb = "r_hand"; s.hit_zone_bias = "mid"
			s.startup = 4; s.active = 3; s.recovery = 7; s.hitstop = 3
			s.damage_mult = 0.88; s.poise_dmg = 8.0; s.sand_burst = 18; s.stamina_cost = 7.0; s.ex_gain = 6.0
			s.knockback = Vector2(40.0, -20.0); s.lunge_x = 58.0
			s.pose_windup = "punch_wind"; s.pose_strike = "jab_hit"; s.pose_follow = "guard_mid"
			s.arc_style = "jab"; s.cancel_into = ["gauntlet_l2", "gauntlet_ex"]
		"gauntlet_l2":
			s.weapon = "gauntlets"; s.limb = "l_hand"; s.hit_zone_bias = "high"
			s.startup = 5; s.active = 3; s.recovery = 8; s.hitstop = 3
			s.damage_mult = 1.08; s.poise_dmg = 11.0; s.sand_burst = 24; s.stamina_cost = 8.0; s.ex_gain = 7.0
			s.knockback = Vector2(54.0, -32.0); s.lunge_x = 76.0
			s.pose_windup = "cross_wind"; s.pose_strike = "cross_hit"; s.pose_follow = "guard_mid"
			s.arc_style = "cross"; s.cancel_into = ["gauntlet_l3", "gauntlet_ex"]
		"gauntlet_l3", "gauntlet_up":
			s.weapon = "gauntlets"; s.limb = "r_hand"; s.hit_zone_bias = "high"
			s.startup = 6; s.active = 5; s.recovery = 12; s.hitstop = 5
			s.damage_mult = 1.55; s.poise_dmg = 19.0; s.sand_burst = 34; s.stamina_cost = 12.0; s.ex_gain = 10.0
			s.knockback = Vector2(72.0, -110.0); s.lunge_x = 92.0; s.is_heavy = true
			s.pose_windup = "upper_wind"; s.pose_strike = "upper_hit"; s.pose_follow = "idle"
			s.arc_style = "uppercut"; s.cancel_into = ["gauntlet_ex"]
		"gauntlet_fwd", "gauntlet_dash", "gauntlet_h":
			s.weapon = "gauntlets"; s.limb = "r_hand"; s.hit_zone_bias = "high"
			s.startup = 9; s.active = 5; s.recovery = 13; s.hitstop = 6
			s.damage_mult = 2.05; s.poise_dmg = 25.0; s.sand_burst = 42; s.stamina_cost = 16.0; s.ex_gain = 13.0
			s.knockback = Vector2(140.0, -75.0); s.lunge_x = 170.0; s.is_heavy = true; s.knockdown = true
			s.pose_windup = "haymaker_wind"; s.pose_strike = "haymaker_hit"; s.pose_follow = "guard_mid"
			s.arc_style = "haymaker"; s.cancel_into = ["gauntlet_ex"]
		"gauntlet_back":
			s.weapon = "gauntlets"; s.limb = "r_hand"; s.hit_zone_bias = "high"
			s.startup = 7; s.active = 4; s.recovery = 11; s.hitstop = 5
			s.damage_mult = 1.48; s.poise_dmg = 17.0; s.sand_burst = 30; s.stamina_cost = 11.0; s.ex_gain = 9.0
			s.knockback = Vector2(96.0, -45.0); s.lunge_x = -65.0
			s.pose_windup = "upper_wind"; s.pose_strike = "cross_hit"; s.pose_follow = "idle"
			s.arc_style = "cross"
		"gauntlet_down":
			s.weapon = "gauntlets"; s.limb = "r_hand"; s.hit_zone_bias = "low"
			s.startup = 6; s.active = 4; s.recovery = 10; s.hitstop = 4
			s.damage_mult = 1.25; s.poise_dmg = 14.0; s.sand_burst = 26; s.stamina_cost = 10.0; s.ex_gain = 8.0
			s.knockback = Vector2(75.0, -30.0); s.lunge_x = 70.0
			s.pose_windup = "crouch"; s.pose_strike = "low_punch"; s.pose_follow = "crouch"
			s.arc_style = "low"
		"gauntlet_air":
			s.weapon = "gauntlets"; s.limb = "r_hand"; s.hit_zone_bias = "high"
			s.startup = 4; s.active = 6; s.recovery = 9; s.hitstop = 5
			s.damage_mult = 1.45; s.poise_dmg = 16.0; s.sand_burst = 30; s.stamina_cost = 9.0; s.ex_gain = 9.0
			s.knockback = Vector2(75.0, 50.0); s.lunge_x = 95.0; s.is_air = true
			s.pose_windup = "jump"; s.pose_strike = "haymaker_hit"; s.pose_follow = "jump"
			s.arc_style = "meteor"
		"gauntlet_super":
			s.weapon = "gauntlets"; s.limb = "r_hand"; s.hit_zone_bias = "high"
			s.startup = 8; s.active = 7; s.recovery = 13; s.hitstop = 7
			s.damage_mult = 2.65; s.poise_dmg = 34.0; s.sand_burst = 56; s.stamina_cost = 20.0; s.ex_gain = 18.0
			s.knockback = Vector2(165.0, -95.0); s.lunge_x = 240.0; s.is_heavy = true; s.is_super = true; s.knockdown = true
			s.pose_windup = "haymaker_wind"; s.pose_strike = "upper_hit"; s.pose_follow = "guard_mid"
			s.arc_style = "ex_barrage"
		"gauntlet_ex":
			s.weapon = "gauntlets"; s.limb = "r_hand"; s.hit_zone_bias = "high"
			s.startup = 5; s.active = 9; s.recovery = 12; s.hitstop = 8
			s.damage_mult = 4.40; s.poise_dmg = 52.0; s.sand_burst = 80; s.stamina_cost = 0.0; s.ex_gain = 0.0
			s.knockback = Vector2(190.0, -125.0); s.lunge_x = 220.0; s.is_heavy = true; s.is_ex = true; s.knockdown = true
			s.pose_windup = "upper_wind"; s.pose_strike = "ex_punch"; s.pose_follow = "guard_mid"
			s.arc_style = "ex_barrage"

		# --- EXECUTIONER GREATSWORD (SF2 Heavy Weapon Matrix) ---
		"sword_l1":
			s.weapon = "greatsword"; s.limb = "weapon"; s.hit_zone_bias = "mid"
			s.startup = 7; s.active = 5; s.recovery = 11; s.hitstop = 5
			s.damage_mult = 1.62; s.poise_dmg = 19.0; s.sand_burst = 36; s.stamina_cost = 13.0; s.ex_gain = 10.0
			s.knockback = Vector2(82.0, -40.0); s.lunge_x = 90.0
			s.pose_windup = "sword_wind_hi"; s.pose_strike = "sword_slash_mid"; s.pose_follow = "sword_follow"
			s.arc_style = "slash_down"; s.cancel_into = ["sword_l2", "sword_ex"]
		"sword_l2":
			s.weapon = "greatsword"; s.limb = "weapon"; s.hit_zone_bias = "high"
			s.startup = 8; s.active = 5; s.recovery = 12; s.hitstop = 5
			s.damage_mult = 1.92; s.poise_dmg = 24.0; s.sand_burst = 44; s.stamina_cost = 15.0; s.ex_gain = 12.0
			s.knockback = Vector2(96.0, -72.0); s.lunge_x = 108.0; s.is_heavy = true
			s.pose_windup = "sword_wind_lo"; s.pose_strike = "sword_slash_up"; s.pose_follow = "sword_wind_hi"
			s.arc_style = "slash_up"; s.cancel_into = ["sword_ex"]
		"sword_fwd", "sword_dash", "sword_h":
			s.weapon = "greatsword"; s.limb = "weapon"; s.hit_zone_bias = "high"
			s.startup = 12; s.active = 6; s.recovery = 16; s.hitstop = 7
			s.damage_mult = 3.25; s.poise_dmg = 44.0; s.sand_burst = 64; s.stamina_cost = 22.0; s.ex_gain = 18.0
			s.knockback = Vector2(160.0, -90.0); s.lunge_x = 175.0; s.is_heavy = true; s.knockdown = true
			s.pose_windup = "sword_wind_hi"; s.pose_strike = "sword_cleave"; s.pose_follow = "sword_follow"
			s.arc_style = "cleave"; s.cancel_into = ["sword_ex"]
		"sword_up":
			s.weapon = "greatsword"; s.limb = "weapon"; s.hit_zone_bias = "high"
			s.startup = 10; s.active = 5; s.recovery = 14; s.hitstop = 6
			s.damage_mult = 2.45; s.poise_dmg = 32.0; s.sand_burst = 50; s.stamina_cost = 18.0; s.ex_gain = 14.0
			s.knockback = Vector2(92.0, -120.0); s.lunge_x = 80.0; s.is_heavy = true
			s.pose_windup = "sword_wind_lo"; s.pose_strike = "sword_slash_up"; s.pose_follow = "sword_wind_hi"
			s.arc_style = "slash_up"
		"sword_back":
			s.weapon = "greatsword"; s.limb = "weapon"; s.hit_zone_bias = "mid"
			s.startup = 10; s.active = 5; s.recovery = 14; s.hitstop = 6
			s.damage_mult = 2.25; s.poise_dmg = 28.0; s.sand_burst = 46; s.stamina_cost = 17.0; s.ex_gain = 14.0
			s.knockback = Vector2(120.0, -55.0); s.lunge_x = -80.0; s.is_heavy = true
			s.pose_windup = "sword_wind_hi"; s.pose_strike = "sword_slash_mid"; s.pose_follow = "idle"
			s.arc_style = "slash_down"
		"sword_down":
			s.weapon = "greatsword"; s.limb = "weapon"; s.hit_zone_bias = "low"
			s.startup = 8; s.active = 5; s.recovery = 12; s.hitstop = 5
			s.damage_mult = 1.80; s.poise_dmg = 22.0; s.sand_burst = 38; s.stamina_cost = 14.0; s.ex_gain = 11.0
			s.knockback = Vector2(95.0, -40.0); s.lunge_x = 92.0; s.knockdown = true
			s.pose_windup = "crouch"; s.pose_strike = "sword_sweep_lo"; s.pose_follow = "crouch"
			s.arc_style = "low"
		"sword_air":
			s.weapon = "greatsword"; s.limb = "weapon"; s.hit_zone_bias = "high"
			s.startup = 6; s.active = 6; s.recovery = 10; s.hitstop = 6
			s.damage_mult = 2.08; s.poise_dmg = 26.0; s.sand_burst = 44; s.stamina_cost = 13.0; s.ex_gain = 12.0
			s.knockback = Vector2(90.0, -20.0); s.lunge_x = 85.0; s.is_air = true; s.is_heavy = true
			s.pose_windup = "sword_wind_hi"; s.pose_strike = "sword_cleave"; s.pose_follow = "jump"
			s.arc_style = "air_crescent"
		"sword_super":
			s.weapon = "greatsword"; s.limb = "weapon"; s.hit_zone_bias = "high"
			s.startup = 11; s.active = 7; s.recovery = 16; s.hitstop = 8
			s.damage_mult = 3.85; s.poise_dmg = 50.0; s.sand_burst = 72; s.stamina_cost = 24.0; s.ex_gain = 20.0
			s.knockback = Vector2(175.0, -110.0); s.lunge_x = 245.0; s.is_heavy = true; s.is_super = true; s.knockdown = true
			s.pose_windup = "sword_wind_hi"; s.pose_strike = "sword_cleave"; s.pose_follow = "sword_follow"
			s.arc_style = "ex_guillotine"
		"sword_ex":
			s.weapon = "greatsword"; s.limb = "weapon"; s.hit_zone_bias = "high"
			s.startup = 7; s.active = 7; s.recovery = 14; s.hitstop = 9
			s.damage_mult = 5.60; s.poise_dmg = 68.0; s.sand_burst = 95; s.stamina_cost = 0.0; s.ex_gain = 0.0
			s.knockback = Vector2(200.0, -135.0); s.lunge_x = 195.0; s.is_heavy = true; s.is_ex = true; s.knockdown = true
			s.pose_windup = "sword_wind_hi"; s.pose_strike = "sword_cleave"; s.pose_follow = "sword_follow"
			s.arc_style = "ex_guillotine"

		# --- SF2 KICK MATRIX (Universal Interrupts, Sweeps & Head Hunters!) ---
		"kick_n":
			s.weapon = "kick"; s.limb = "r_foot"; s.hit_zone_bias = "mid"; s.is_kick = true
			s.startup = 5; s.active = 4; s.recovery = 8; s.hitstop = 4
			s.damage_mult = 0.92; s.poise_dmg = 12.0; s.sand_burst = 16; s.stamina_cost = 7.0; s.ex_gain = 6.0
			s.knockback = Vector2(95.0, -25.0); s.lunge_x = 55.0
			s.pose_windup = "kick_wind"; s.pose_strike = "kick_mid"; s.pose_follow = "idle"
			s.arc_style = "kick"
		"kick_fwd":
			s.weapon = "kick"; s.limb = "r_foot"; s.hit_zone_bias = "mid"; s.is_kick = true
			s.startup = 7; s.active = 5; s.recovery = 10; s.hitstop = 5
			s.damage_mult = 1.25; s.poise_dmg = 18.0; s.sand_burst = 22; s.stamina_cost = 10.0; s.ex_gain = 8.0
			s.knockback = Vector2(130.0, -45.0); s.lunge_x = 145.0
			s.pose_windup = "kick_wind"; s.pose_strike = "kick_fwd"; s.pose_follow = "idle"
			s.arc_style = "kick"
		"kick_back":
			s.weapon = "kick"; s.limb = "r_foot"; s.hit_zone_bias = "high"; s.is_kick = true
			s.startup = 6; s.active = 5; s.recovery = 10; s.hitstop = 5
			s.damage_mult = 1.38; s.poise_dmg = 20.0; s.sand_burst = 24; s.stamina_cost = 10.0; s.ex_gain = 9.0
			s.knockback = Vector2(145.0, -65.0); s.lunge_x = -65.0
			s.pose_windup = "kick_wind"; s.pose_strike = "kick_high"; s.pose_follow = "idle"
			s.arc_style = "kick_high"
		"kick_up":
			s.weapon = "kick"; s.limb = "r_foot"; s.hit_zone_bias = "high"; s.is_kick = true
			s.startup = 7; s.active = 6; s.recovery = 11; s.hitstop = 6
			s.damage_mult = 1.62; s.poise_dmg = 24.0; s.sand_burst = 28; s.stamina_cost = 12.0; s.ex_gain = 11.0
			s.knockback = Vector2(90.0, -105.0); s.lunge_x = 85.0; s.is_heavy = true
			s.pose_windup = "kick_wind"; s.pose_strike = "kick_high"; s.pose_follow = "idle"
			s.arc_style = "kick_high"
		"kick_down":
			s.weapon = "kick"; s.limb = "r_foot"; s.hit_zone_bias = "low"; s.is_kick = true; s.knockdown = true
			s.startup = 6; s.active = 5; s.recovery = 10; s.hitstop = 5
			s.damage_mult = 1.15; s.poise_dmg = 19.0; s.sand_burst = 22; s.stamina_cost = 9.0; s.ex_gain = 8.0
			s.knockback = Vector2(78.0, -80.0); s.lunge_x = 125.0
			s.pose_windup = "crouch"; s.pose_strike = "kick_sweep"; s.pose_follow = "crouch"
			s.arc_style = "low"
		"kick_air":
			s.weapon = "kick"; s.limb = "r_foot"; s.hit_zone_bias = "high"; s.is_kick = true; s.is_air = true
			s.startup = 5; s.active = 7; s.recovery = 9; s.hitstop = 6
			s.damage_mult = 1.55; s.poise_dmg = 22.0; s.sand_burst = 28; s.stamina_cost = 10.0; s.ex_gain = 11.0
			s.knockback = Vector2(115.0, -45.0); s.lunge_x = 155.0; s.is_heavy = true
			s.pose_windup = "jump"; s.pose_strike = "kick_air"; s.pose_follow = "jump"
			s.arc_style = "kick_high"

		# --- SF2 POINT-BLANK THROW ---
		"throw_slam":
			s.weapon = "throw"; s.limb = "r_hand"; s.hit_zone_bias = "mid"; s.is_throw = true; s.knockdown = true
			s.startup = 5; s.active = 6; s.recovery = 12; s.hitstop = 7
			s.damage_mult = 2.40; s.poise_dmg = 42.0; s.sand_burst = 55; s.stamina_cost = 12.0; s.ex_gain = 16.0
			s.knockback = Vector2(180.0, -130.0); s.lunge_x = 40.0; s.is_heavy = true
			s.pose_windup = "throw_grab"; s.pose_strike = "upper_hit"; s.pose_follow = "idle"
			s.arc_style = "uppercut"

	if speed_mult > 1.001 and not s.is_ex:
		var scale_t: float = 1.0 / speed_mult
		s.startup = maxi(2, int(roundf(float(s.startup) * scale_t)))
		s.recovery = maxi(4, int(roundf(float(s.recovery) * scale_t)))

	return s

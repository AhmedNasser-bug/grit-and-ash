class_name FrameData
extends RefCounted

class AttackSpec extends RefCounted:
	var id: String = ""
	var weapon: String = "gauntlets"
	var startup: int = 4
	var active: int = 3
	var recovery: int = 8
	var hitstop: int = 3
	var damage_mult: float = 1.0
	var poise_dmg: float = 10.0
	var sand_burst: int = 28
	var stamina_cost: float = 10.0
	var ex_gain: float = 7.0
	var knockback: Vector2 = Vector2(50.0, -25.0)
	var lunge_x: float = 40.0
	var hitbox_offset: Vector2 = Vector2(22.0, -18.0)
	var hitbox_size: Vector2 = Vector2(28.0, 20.0)
	var is_heavy: bool = false
	var is_air: bool = false
	var is_ex: bool = false
	var arc_style: String = "jab"
	var cancel_into: Array[String] = []

	func total_frames() -> int:
		return startup + active + recovery

static func get_attack(attack_id: String, speed_mult: float = 1.0) -> AttackSpec:
	var s: AttackSpec = AttackSpec.new()
	s.id = attack_id
	match attack_id:
		# --- IRON GAUNTLETS ---
		"gauntlet_l1":
			s.weapon = "gauntlets"
			s.startup = 3
			s.active = 3
			s.recovery = 7
			s.hitstop = 2
			s.damage_mult = 0.85
			s.poise_dmg = 7.0
			s.sand_burst = 26
			s.stamina_cost = 8.0
			s.ex_gain = 6.0
			s.knockback = Vector2(36.0, -18.0)
			s.lunge_x = 46.0
			s.hitbox_offset = Vector2(20.0, -18.0)
			s.hitbox_size = Vector2(28.0, 18.0)
			s.arc_style = "jab"
			s.cancel_into = ["gauntlet_l2", "gauntlet_h", "gauntlet_ex"]
		"gauntlet_l2":
			s.weapon = "gauntlets"
			s.startup = 4
			s.active = 3
			s.recovery = 8
			s.hitstop = 3
			s.damage_mult = 1.05
			s.poise_dmg = 9.0
			s.sand_burst = 36
			s.stamina_cost = 9.0
			s.ex_gain = 7.0
			s.knockback = Vector2(46.0, -24.0)
			s.lunge_x = 62.0
			s.hitbox_offset = Vector2(22.0, -19.0)
			s.hitbox_size = Vector2(32.0, 20.0)
			s.arc_style = "cross"
			s.cancel_into = ["gauntlet_l3", "gauntlet_h", "gauntlet_ex"]
		"gauntlet_l3":
			s.weapon = "gauntlets"
			s.startup = 5
			s.active = 4
			s.recovery = 12
			s.hitstop = 4
			s.damage_mult = 1.45
			s.poise_dmg = 16.0
			s.sand_burst = 56
			s.stamina_cost = 13.0
			s.ex_gain = 10.0
			s.knockback = Vector2(68.0, -90.0)
			s.lunge_x = 78.0
			s.hitbox_offset = Vector2(22.0, -28.0)
			s.hitbox_size = Vector2(32.0, 34.0)
			s.arc_style = "uppercut"
			s.cancel_into = ["gauntlet_h", "gauntlet_ex"]
		"gauntlet_h":
			s.weapon = "gauntlets"
			s.startup = 9
			s.active = 4
			s.recovery = 14
			s.hitstop = 5
			s.damage_mult = 2.05
			s.poise_dmg = 24.0
			s.sand_burst = 78
			s.stamina_cost = 18.0
			s.ex_gain = 13.0
			s.knockback = Vector2(125.0, -65.0)
			s.lunge_x = 120.0
			s.hitbox_offset = Vector2(28.0, -20.0)
			s.hitbox_size = Vector2(40.0, 26.0)
			s.is_heavy = true
			s.arc_style = "haymaker"
			s.cancel_into = ["gauntlet_ex"]
		"gauntlet_air":
			s.weapon = "gauntlets"
			s.startup = 4
			s.active = 5
			s.recovery = 10
			s.hitstop = 4
			s.damage_mult = 1.35
			s.poise_dmg = 14.0
			s.sand_burst = 48
			s.stamina_cost = 10.0
			s.ex_gain = 9.0
			s.knockback = Vector2(60.0, 55.0)
			s.lunge_x = 70.0
			s.hitbox_offset = Vector2(18.0, -10.0)
			s.hitbox_size = Vector2(34.0, 28.0)
			s.is_air = true
			s.arc_style = "meteor"
		"gauntlet_dash":
			s.weapon = "gauntlets"
			s.startup = 4
			s.active = 4
			s.recovery = 10
			s.hitstop = 4
			s.damage_mult = 1.50
			s.poise_dmg = 17.0
			s.sand_burst = 54
			s.stamina_cost = 11.0
			s.ex_gain = 10.0
			s.knockback = Vector2(105.0, -45.0)
			s.lunge_x = 205.0
			s.hitbox_offset = Vector2(24.0, -18.0)
			s.hitbox_size = Vector2(36.0, 22.0)
			s.arc_style = "palm"
			s.cancel_into = ["gauntlet_l2", "gauntlet_h", "gauntlet_ex"]
		"gauntlet_ex":
			s.weapon = "gauntlets"
			s.startup = 5
			s.active = 8
			s.recovery = 12
			s.hitstop = 7
			s.damage_mult = 4.20
			s.poise_dmg = 48.0
			s.sand_burst = 160
			s.stamina_cost = 0.0
			s.ex_gain = 0.0
			s.knockback = Vector2(170.0, -110.0)
			s.lunge_x = 190.0
			s.hitbox_offset = Vector2(32.0, -24.0)
			s.hitbox_size = Vector2(56.0, 42.0)
			s.is_heavy = true
			s.is_ex = true
			s.arc_style = "ex_barrage"

		# --- EXECUTIONER GREATSWORD ---
		"sword_l1":
			s.weapon = "greatsword"
			s.startup = 6
			s.active = 4
			s.recovery = 11
			s.hitstop = 4
			s.damage_mult = 1.55
			s.poise_dmg = 17.0
			s.sand_burst = 54
			s.stamina_cost = 14.0
			s.ex_gain = 10.0
			s.knockback = Vector2(72.0, -35.0)
			s.lunge_x = 76.0
			s.hitbox_offset = Vector2(34.0, -24.0)
			s.hitbox_size = Vector2(56.0, 34.0)
			s.arc_style = "slash_down"
			s.cancel_into = ["sword_l2", "sword_h", "sword_ex"]
		"sword_l2":
			s.weapon = "greatsword"
			s.startup = 7
			s.active = 4
			s.recovery = 12
			s.hitstop = 4
			s.damage_mult = 1.85
			s.poise_dmg = 21.0
			s.sand_burst = 68
			s.stamina_cost = 16.0
			s.ex_gain = 11.0
			s.knockback = Vector2(88.0, -68.0)
			s.lunge_x = 92.0
			s.hitbox_offset = Vector2(36.0, -26.0)
			s.hitbox_size = Vector2(58.0, 38.0)
			s.arc_style = "slash_up"
			s.cancel_into = ["sword_h", "sword_ex"]
		"sword_h":
			s.weapon = "greatsword"
			s.startup = 13
			s.active = 5
			s.recovery = 17
			s.hitstop = 6
			s.damage_mult = 3.25
			s.poise_dmg = 42.0
			s.sand_burst = 125
			s.stamina_cost = 25.0
			s.ex_gain = 18.0
			s.knockback = Vector2(150.0, -85.0)
			s.lunge_x = 135.0
			s.hitbox_offset = Vector2(40.0, -28.0)
			s.hitbox_size = Vector2(68.0, 48.0)
			s.is_heavy = true
			s.arc_style = "cleave"
			s.cancel_into = ["sword_ex"]
		"sword_air":
			s.weapon = "greatsword"
			s.startup = 5
			s.active = 5
			s.recovery = 11
			s.hitstop = 5
			s.damage_mult = 1.95
			s.poise_dmg = 22.0
			s.sand_burst = 68
			s.stamina_cost = 14.0
			s.ex_gain = 12.0
			s.knockback = Vector2(85.0, -20.0)
			s.lunge_x = 60.0
			s.hitbox_offset = Vector2(28.0, -18.0)
			s.hitbox_size = Vector2(56.0, 42.0)
			s.is_air = true
			s.arc_style = "air_crescent"
		"sword_dash":
			s.weapon = "greatsword"
			s.startup = 6
			s.active = 5
			s.recovery = 13
			s.hitstop = 5
			s.damage_mult = 2.25
			s.poise_dmg = 26.0
			s.sand_burst = 82
			s.stamina_cost = 16.0
			s.ex_gain = 13.0
			s.knockback = Vector2(130.0, -50.0)
			s.lunge_x = 220.0
			s.hitbox_offset = Vector2(42.0, -20.0)
			s.hitbox_size = Vector2(64.0, 22.0)
			s.arc_style = "skewer"
			s.cancel_into = ["sword_l2", "sword_h", "sword_ex"]
		"sword_ex":
			s.weapon = "greatsword"
			s.startup = 7
			s.active = 6
			s.recovery = 14
			s.hitstop = 9
			s.damage_mult = 5.40
			s.poise_dmg = 64.0
			s.sand_burst = 190
			s.stamina_cost = 0.0
			s.ex_gain = 0.0
			s.knockback = Vector2(185.0, -120.0)
			s.lunge_x = 170.0
			s.hitbox_offset = Vector2(44.0, -34.0)
			s.hitbox_size = Vector2(84.0, 62.0)
			s.is_heavy = true
			s.is_ex = true
			s.arc_style = "ex_guillotine"

	if speed_mult > 1.001 and not s.is_ex:
		var scale_t: float = 1.0 / speed_mult
		s.startup = maxi(2, int(roundf(float(s.startup) * scale_t)))
		s.recovery = maxi(4, int(roundf(float(s.recovery) * scale_t)))

	return s

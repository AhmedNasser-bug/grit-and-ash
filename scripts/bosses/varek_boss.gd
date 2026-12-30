class_name VarekBoss
extends Node2D

signal boss_strike_segment(a: Vector2, b: Vector2, radius: float, damage: float, telegraph: String, zone_type: String, cause_id: String, knock_vec: Vector2, knockdown: bool)
signal boss_telegraph(telegraph_type: String, world_pos: Vector2)
signal boss_floor_slam(world_x: float, radius: float, impulse: float, spread_vx: float, is_fire_wave: bool, wave_dir: int)
signal boss_footstep(world_x: float)
signal boss_phase2_started()
signal boss_poise_broken()
signal boss_shocked()
signal boss_collapsed()
signal boss_pixels_carved(carved_points: Array, hit_dir: Vector2)
signal boss_sand_shed(world_pos: Vector2, count: int, dir: Vector2, speed_min: float, speed_max: float)
signal boss_defeated()
signal boss_ai_adapted(tag: String)
signal boss_shard_fired(origin: Vector2, dir: float, speed: float, dmg: float, col: Color)

const FLOOR_Y: float = 236.0
const LEFT_X: float = 76.0
const RIGHT_X: float = 784.0
const GRAVITY: float = 920.0
const SCALE_H: float = 2.72
const WEAPON_LEN: float = 104.0

enum State {
	INTRO,
	IDLE,
	APPROACH,
	COMBO_1_HIGH,
	COMBO_2_MID,
	COMBO_3_DELAYED,
	TITAN_CHARGE,
	LOW_SWEEP,
	LEAP_SLAM,
	GUARD,
	FEINT_GRAB,
	ANTI_AIR,
	SHARD_VOLLEY,
	CLOSE_STOMP,
	BACKSTEP,
	RECOVER,
	STAGGERED,
	PHASE2_ROAR,
	COLLAPSED,
	DEAD,
}

var boss_index: int = 0
var boss_profile: Dictionary = {}
var boss_scale_h: float = SCALE_H
var boss_weapon_len: float = WEAPON_LEN
var ai_archetype: String = "knight"
var is_endless: bool = false
var endless_wave: int = 0
var mutator_id: String = "none"
var _delay_bonus: int = 0
var _last_attack_high: bool = false
var _player_airborne_hint: bool = false
var ai: TacticalAI = TacticalAI.new()

var state: State = State.INTRO
var facing: int = -1
var velocity: Vector2 = Vector2.ZERO
var state_frame: int = 0
var recover_frames: int = 26
var intro_frames: int = 40

var max_hp: float = 440.0
var hp: float = 440.0
var base_damage: float = 17.0
var speed_mult: float = 1.0
var phase: int = 1
var phase2_triggered: bool = false
var collapsed_triggered: bool = false

var max_poise: float = 100.0
var poise: float = 100.0
var poise_regen_delay: int = 0
var poise_breaks_count: int = 0
var poise_armor_frames: int = 0
var _hug_frames: int = 0
var shock_buildup: float = 0.0

var chill_timer: float = 0.0
var burn_visual_timer: float = 0.0
var hit_flash_frames: int = 0
var hit_recoil: float = 0.0
var recoil_zone: String = "torso"
var active_telegraph: String = "" # "gold", "crimson", "cyan", ""
var _attack_emitted: bool = false
var _leap_target_x: float = 200.0
var _pattern_index: int = 0
var _step_tick: int = 0
var _anim_time: float = 0.0
var _swing_smear_timer: float = 0.0
var _swing_smear_type: String = ""

var _poses: Dictionary[String, SkeletonRig.Pose] = {}
var _current_pose: SkeletonRig.Pose
var _joints: Dictionary = {}
var pixel_body: BossPixelBody = BossPixelBody.new()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 1337
	_init_poses()
	reset_for_fight()

func _init_poses() -> void:
	_poses["idle"] = SkeletonRig.Pose.make(0, 0, 174, 178, 28, 118, 42, 126, -20, 6, 22, 18, 134)
	_poses["walk_a"] = SkeletonRig.Pose.make(0, 0.8, 170, 174, 22, 112, 48, 120, -28, 10, 26, 8, 124)
	_poses["walk_b"] = SkeletonRig.Pose.make(0, -0.5, 176, 178, 38, 124, 28, 112, 22, 8, -24, 12, 138)

	# High horizontal cleave (sweeps at y ~ 196..206 so player can DUCK or ROLL cleanly under!)
	_poses["hi_wind"] = SkeletonRig.Pose.make(-2, 0, 186, 180, -14, 128, -28, 132, -24, 8, 24, 20, 208)
	_poses["hi_strike"] = SkeletonRig.Pose.make(3, 0, 166, 174, 34, 118, 92, 102, -28, 6, 32, 18, 94)

	# Mid backswing
	_poses["mid_wind"] = SkeletonRig.Pose.make(-2, 1, 180, 176, 20, 110, 10, 48, -26, 8, 26, 20, 32)
	_poses["mid_strike"] = SkeletonRig.Pose.make(4, 1, 160, 170, 24, 112, 86, 82, -28, 8, 34, 20, 74)

	# Delayed crimson colossal overhead
	_poses["ov_wind"] = SkeletonRig.Pose.make(-2, -1, 192, 184, -18, 166, -12, 176, -24, 6, 26, 22, 212)
	_poses["ov_slam"] = SkeletonRig.Pose.make(5, 3, 146, 158, 16, 84, 72, 66, -34, 10, 40, 28, 46)

	# SF2 Titan Shoulder / Headbutt Rush
	_poses["charge_wind"] = SkeletonRig.Pose.make(-3, 4.5, 148, 160, 42, 132, 48, 138, -32, 22, 34, 26, 220)
	_poses["charge_hit"] = SkeletonRig.Pose.make(6, 3.5, 132, 142, 26, 88, 68, 118, -38, 16, 42, 28, 232)

	# Colossal Low Ankle Sweep (jump over!)
	_poses["lo_wind"] = SkeletonRig.Pose.make(-2, 6.0, 148, 164, 18, 92, 16, 62, -36, 26, 40, 28, 18)
	_poses["lo_strike"] = SkeletonRig.Pose.make(4, 6.5, 140, 156, 20, 96, 68, 72, -38, 30, 44, 28, 76)

	# Staggered / SHOCK KNEEL — drops horned head RIGHT INTO STANDING EXECUTION RANGE!
	_poses["kneel"] = SkeletonRig.Pose.make(2, 10.5, 138, 154, 18, 74, 34, 48, -46, 74, 52, 44, 88)
	# 80% Structural Collapse — slumped low onto knees & forearms, sword resting along flagstones!
	_poses["collapsed"] = SkeletonRig.Pose.make(3, 14.5, 118, 132, 32, 82, 58, 92, -62, 78, 66, 62, 92)
	_poses["roar"] = SkeletonRig.Pose.make(0, -1, 198, 202, -36, 150, 142, 166, -26, 8, 26, 18, 228)

func load_boss_profile(b_idx: int, wave: int = 0, mut: String = "none") -> void:
	boss_index = clampi(b_idx, 0, BossRoster.count() - 1)
	boss_profile = BossRoster.get_boss(boss_index)
	is_endless = wave > 0
	endless_wave = wave
	mutator_id = mut
	boss_scale_h = float(boss_profile.get("scale_h", SCALE_H))
	boss_weapon_len = float(boss_profile.get("weapon_len", 38.0)) * boss_scale_h
	ai_archetype = String(boss_profile.get("ai_archetype", "knight"))
	pixel_body.set_boss_palette(boss_profile.get("palette", {}) as Dictionary, String(boss_profile.get("weapon_style", "greatsword")))
	reset_for_fight()

func set_player_context(airborne: bool) -> void:
	_player_airborne_hint = airborne

func reset_for_fight() -> void:
	if boss_profile.is_empty():
		boss_profile = BossRoster.get_boss(boss_index)
		boss_scale_h = float(boss_profile.get("scale_h", SCALE_H))
		boss_weapon_len = float(boss_profile.get("weapon_len", 38.0)) * boss_scale_h
		ai_archetype = String(boss_profile.get("ai_archetype", "knight"))
	var mut_d: Dictionary = BossRoster.get_mutator(endless_wave if is_endless else 1)
	var wave_hp_mult: float = pow(1.24, float(maxi(0, endless_wave - 1))) if is_endless else 1.0
	var wave_dmg_mult: float = pow(1.12, float(maxi(0, endless_wave - 1))) if is_endless else 1.0
	var wave_spd_mult: float = minf(1.38, 1.0 + float(maxi(0, endless_wave - 1)) * 0.04) if is_endless else 1.0
	max_hp = roundf(1400.0 * float(boss_profile.get("hp_mult", 1.0)) * GameState.get_cycle_hp_mult() * wave_hp_mult * float(mut_d["hp"]))
	hp = max_hp
	base_damage = 22.0 * float(boss_profile.get("dmg_mult", 1.0)) * GameState.get_cycle_dmg_mult() * wave_dmg_mult * float(mut_d["dmg"])
	speed_mult = clampf(float(boss_profile.get("speed_mult", 1.0)) * GameState.get_cycle_speed_mult() * wave_spd_mult * float(mut_d["spd"]), 0.85, 1.85)
	phase = 1
	phase2_triggered = false
	collapsed_triggered = false
	max_poise = 140.0 * float(boss_profile.get("poise_mult", 1.0)) * (1.0 + float(GameState.selected_cycle - 1) * 0.25)
	poise = max_poise
	poise_regen_delay = 0
	poise_breaks_count = 0
	poise_armor_frames = 0
	_hug_frames = 0
	shock_buildup = 0.0
	chill_timer = 0.0
	burn_visual_timer = 0.0
	hit_flash_frames = 0
	hit_recoil = 0.0
	active_telegraph = ""
	_attack_emitted = false
	_pattern_index = 0
	_step_tick = 0
	_delay_bonus = 0
	_last_attack_high = false
	_swing_smear_timer = 0.0
	position = Vector2(560.0, FLOOR_Y)
	velocity = Vector2.ZERO
	facing = -1
	state = State.INTRO
	state_frame = 0
	intro_frames = 40
	ai.reset()
	_current_pose = _poses["idle"]
	_joints = SkeletonRig.evaluate(_current_pose, boss_scale_h, facing, boss_weapon_len, 0.0, "")
	pixel_body.reset()
	queue_redraw()

func get_hurtboxes() -> Dictionary:
	return SkeletonRig.get_hurtboxes(_joints, position, boss_scale_h)

func get_hurtbox() -> Rect2:
	var hb: Dictionary = get_hurtboxes()
	var h: Rect2 = hb["head"] as Rect2
	var t: Rect2 = hb["torso"] as Rect2
	var l: Rect2 = hb["legs"] as Rect2
	return h.merge(t).merge(l)

func get_hp_pct() -> float:
	if max_hp <= 0.0:
		return 0.0
	return clampf((hp / max_hp) * 100.0, 0.0, 100.0)

func is_chilled() -> bool:
	return chill_timer > 0.0

func can_be_thrown() -> bool:
	return state == State.IDLE or state == State.APPROACH or state == State.RECOVER or state == State.STAGGERED or state == State.COLLAPSED

func apply_chill(duration: float) -> void:
	chill_timer = maxf(chill_timer, duration)

func apply_burn_visual(duration: float) -> void:
	burn_visual_timer = maxf(burn_visual_timer, duration)

func apply_damage(amount: float, poise_amount: float, knock_x: float, hit_zone: String = "torso", impact_world_pos: Vector2 = Vector2.INF) -> Dictionary:
	var result: Dictionary = {
		"poise_broken": false,
		"shocked": false,
		"phase2_now": false,
		"collapsed_now": false,
		"defeated": false,
	}
	if state == State.DEAD or state == State.PHASE2_ROAR:
		return result
	hp = maxf(0.0, hp - amount)
	hit_flash_frames = 5
	hit_recoil = 1.0 if hit_zone == "head" else 0.55
	recoil_zone = hit_zone

	# Resolve exact impact point on Varek's body (knee / chest / head!)
	var carve_pt: Vector2 = impact_world_pos
	if not carve_pt.is_finite():
		if hit_zone == "head":
			carve_pt = position + (_joints["head"] as Vector2)
		elif hit_zone == "legs":
			carve_pt = position + (_joints["r_knee"] as Vector2)
		else:
			carve_pt = position + (_joints["chest"] as Vector2)

	# Physically carve exact % of Boss pixels proportional to % Max HP dealt!
	var new_hp_ratio: float = clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
	var carved: Array[Dictionary] = pixel_body.carve_for_hp(new_hp_ratio, carve_pt, position, _joints)
	if not carved.is_empty():
		var hit_dir: Vector2 = Vector2(signf(knock_x) if absf(knock_x) > 0.1 else float(-facing), -0.32)
		boss_pixels_carved.emit(carved, hit_dir)

	if hit_zone == "head" and state != State.STAGGERED and poise_armor_frames <= 0:
		shock_buildup += 20.0

	if state == State.STAGGERED or state == State.COLLAPSED:
		velocity.x = knock_x * 0.24
	else:
		velocity.x = knock_x * 0.09
		if poise_armor_frames <= 0:
			poise = maxf(0.0, poise - poise_amount)
			poise_regen_delay = 85
			if shock_buildup >= 100.0 and hp > 0.0:
				shock_buildup = 0.0
				poise_breaks_count += 1
				state = State.STAGGERED
				state_frame = 0
				active_telegraph = ""
				poise = 0.0
				result["shocked"] = true
				result["poise_broken"] = true
				boss_shocked.emit()
				boss_poise_broken.emit()
			elif poise <= 0.0 and hp > 0.0:
				poise_breaks_count += 1
				state = State.STAGGERED
				state_frame = 0
				active_telegraph = ""
				poise = 0.0
				result["poise_broken"] = true
				boss_poise_broken.emit()

	if hp <= 0.0:
		state = State.DEAD
		state_frame = 0
		active_telegraph = ""
		result["defeated"] = true
		boss_defeated.emit()
		return result

	if not phase2_triggered and hp <= max_hp * 0.50:
		phase2_triggered = true
		phase = 2
		state = State.PHASE2_ROAR
		state_frame = 0
		active_telegraph = "crimson"
		result["phase2_now"] = true
		boss_phase2_started.emit()
	elif not collapsed_triggered and hp <= max_hp * 0.20 and hp > 0.0:
		collapsed_triggered = true
		state = State.COLLAPSED
		state_frame = 0
		active_telegraph = ""
		result["collapsed_now"] = true
		boss_collapsed.emit()

	return result

func on_parried() -> void:
	active_telegraph = ""
	if poise_armor_frames <= 0:
		poise = maxf(0.0, poise - 38.0)
		poise_regen_delay = 85
	velocity.x = -float(facing) * 85.0
	if poise <= 0.0 and poise_armor_frames <= 0:
		poise_breaks_count += 1
		state = State.STAGGERED
		state_frame = 0
		boss_poise_broken.emit()
	else:
		state = State.RECOVER
		state_frame = 0
		recover_frames = 38

func skip_intro() -> void:
	if state == State.INTRO:
		state = State.APPROACH
		state_frame = 0

func _scaled_frames(base_f: int) -> int:
	var eff_speed: float = speed_mult * (0.84 if is_chilled() else 1.0)
	return maxi(6, int(roundf(float(base_f) / eff_speed)))

func step_tick(dt: float, player_pos: Vector2) -> void:
	_anim_time += dt
	if hit_flash_frames > 0:
		hit_flash_frames -= 1
	if chill_timer > 0.0:
		chill_timer = maxf(0.0, chill_timer - dt)
	if burn_visual_timer > 0.0:
		burn_visual_timer = maxf(0.0, burn_visual_timer - dt)
	if _swing_smear_timer > 0.0:
		_swing_smear_timer = maxf(0.0, _swing_smear_timer - dt)
	hit_recoil = maxf(0.0, hit_recoil - dt * 5.0)
	shock_buildup = maxf(0.0, shock_buildup - dt * 9.0)
	if poise_armor_frames > 0:
		poise_armor_frames -= 1

	if poise_regen_delay > 0:
		poise_regen_delay -= 1
	elif state != State.STAGGERED and state != State.DEAD:
		poise = minf(max_poise, poise + 26.0 * dt)

	state_frame += 1
	var dist_x: float = player_pos.x - position.x
	var abs_dx: float = absf(dist_x)
	if abs_dx < 54.0 and (state == State.IDLE or state == State.APPROACH or state == State.RECOVER):
		_hug_frames += 1
		if _hug_frames >= 28:
			_hug_frames = 0
			state = State.CLOSE_STOMP
			state_frame = 0
			boss_ai_adapted.emit("ANTI-HUG STOMP!")
	else:
		_hug_frames = maxi(0, _hug_frames - 1)
	var target_pose: SkeletonRig.Pose = _poses["idle"]
	var blend_speed: float = 0.22

	match state:
		State.INTRO:
			facing = -1
			if state_frame >= intro_frames:
				state = State.APPROACH
				state_frame = 0
		State.IDLE:
			facing = 1 if dist_x >= 0.0 else -1
			velocity.x = lerpf(velocity.x, 0.0, 0.25)
			if state_frame >= _scaled_frames(18):
				_choose_next_attack(abs_dx)
		State.APPROACH:
			facing = 1 if dist_x >= 0.0 else -1
			var move_spd: float = (62.0 if phase == 1 else 78.0) * speed_mult * (0.82 if is_chilled() else 1.0)
			if abs_dx > 118.0:
				velocity.x = lerpf(velocity.x, float(facing) * move_spd, 0.20)
				var stride_idx: int = int(_anim_time * 3.2) % 2
				target_pose = _poses["walk_a"] if stride_idx == 0 else _poses["walk_b"]
				_step_tick += 1
				if _step_tick >= 26:
					_step_tick = 0
					boss_footstep.emit(position.x)
				if state_frame > _scaled_frames(58):
					_choose_next_attack(abs_dx)
			else:
				velocity.x *= 0.65
				_choose_next_attack(abs_dx)
		State.COMBO_1_HIGH:
			# HIGH HORIZONTAL CLEAVE — duck/roll underneath or parry Gold!
			var s1: int = _scaled_frames(22)
			if state_frame == 1:
				facing = 1 if dist_x >= 0.0 else -1
				active_telegraph = "gold"
				_attack_emitted = false
				boss_telegraph.emit("gold", position + Vector2(float(facing) * 44.0, -86.0))
			if state_frame < s1:
				target_pose = _poses["hi_wind"]
			else:
				target_pose = _poses["hi_strike"]
				blend_speed = 0.62
			if state_frame == s1 - 2:
				velocity.x = float(facing) * 105.0
			if state_frame == s1 and not _attack_emitted:
				_attack_emitted = true
				active_telegraph = ""
				_swing_smear_type = "high"
				_swing_smear_timer = 0.16
				_emit_bone_strike("weapon", base_damage * 0.88, "gold", "high", "combo", Vector2(float(facing) * 135.0, -45.0), false)
			if state_frame >= s1 + 16:
				state = State.COMBO_2_MID
				state_frame = 0
			velocity.x = lerpf(velocity.x, 0.0, 0.18)
		State.COMBO_2_MID:
			var s2: int = _scaled_frames(20)
			if state_frame == 1:
				facing = 1 if dist_x >= 0.0 else -1
				active_telegraph = "gold"
				_attack_emitted = false
				boss_telegraph.emit("gold", position + Vector2(float(facing) * 42.0, -68.0))
			if state_frame < s2:
				target_pose = _poses["mid_wind"]
			else:
				target_pose = _poses["mid_strike"]
				blend_speed = 0.60
			if state_frame == s2 - 2:
				velocity.x = float(facing) * 115.0
			if state_frame == s2 and not _attack_emitted:
				_attack_emitted = true
				active_telegraph = ""
				_swing_smear_type = "mid"
				_swing_smear_timer = 0.16
				_emit_bone_strike("weapon", base_damage * 0.96, "gold", "mid", "combo", Vector2(float(facing) * 145.0, -55.0), false)
			if state_frame >= s2 + 16:
				state = State.COMBO_3_DELAYED
				state_frame = 0
			velocity.x = lerpf(velocity.x, 0.0, 0.18)
		State.COMBO_3_DELAYED:
			# SIGNATURE SOULS DELAYED OVERHEAD
			var s3: int = _scaled_frames(42 if phase == 1 else 36)
			if state_frame == 1:
				facing = 1 if dist_x >= 0.0 else -1
				active_telegraph = "crimson"
				_attack_emitted = false
				boss_telegraph.emit("crimson", position + Vector2(0.0, -132.0))
			if state_frame < s3:
				target_pose = _poses["ov_wind"]
			else:
				target_pose = _poses["ov_slam"]
				blend_speed = 0.72
			if state_frame == s3 - 4:
				velocity.x = float(facing) * 95.0
			if state_frame == s3 and not _attack_emitted:
				_attack_emitted = true
				active_telegraph = ""
				_swing_smear_type = "overhead"
				_swing_smear_timer = 0.24
				_emit_bone_strike("weapon", base_damage * 1.45, "crimson", "high", "delayed_overhead", Vector2(float(facing) * 190.0, -130.0), true)
				boss_floor_slam.emit(position.x + float(facing) * 76.0, 48.0, 185.0, 165.0, phase == 2, facing)
			if state_frame >= s3 + 26:
				state = State.RECOVER
				state_frame = 0
				recover_frames = _scaled_frames(38)
				_delay_bonus = 0
			velocity.x = lerpf(velocity.x, 0.0, 0.20)
		State.GUARD:
			# Mirror-guard blocks light spam & ripostes!
			target_pose = _poses["hi_wind"]
			velocity.x = lerpf(velocity.x, 0.0, 0.30)
			if state_frame >= _scaled_frames(26):
				state = State.COMBO_1_HIGH
				state_frame = 0
		State.FEINT_GRAB:
			# Brief Gold parry-bait flash -> switches to unblockable Crimson slam!
			var sf: int = _scaled_frames(32) + _delay_bonus
			if state_frame == 1:
				facing = 1 if dist_x >= 0.0 else -1
				active_telegraph = "gold"
				_attack_emitted = false
				boss_telegraph.emit("gold", position + Vector2(float(facing) * 40.0, -90.0))
			elif state_frame == _scaled_frames(11):
				active_telegraph = "crimson"
				boss_telegraph.emit("crimson", position + Vector2(0.0, -130.0))
			if state_frame < sf:
				target_pose = _poses["ov_wind"]
			else:
				target_pose = _poses["ov_slam"]
				blend_speed = 0.72
			if state_frame == sf and not _attack_emitted:
				_attack_emitted = true
				active_telegraph = ""
				_swing_smear_type = "overhead"
				_swing_smear_timer = 0.22
				_emit_bone_strike("weapon", base_damage * 1.32, "crimson", "high", "parry_bait", Vector2(float(facing) * 195.0, -125.0), true)
			if state_frame >= sf + 24:
				state = State.RECOVER
				state_frame = 0
				recover_frames = _scaled_frames(34)
				_delay_bonus = 0
			velocity.x = lerpf(velocity.x, 0.0, 0.22)
		State.ANTI_AIR:
			var sa_f: int = _scaled_frames(14)
			if state_frame == 1:
				facing = 1 if dist_x >= 0.0 else -1
				active_telegraph = "gold"
				_attack_emitted = false
				boss_telegraph.emit("gold", position + Vector2(float(facing) * 32.0, -122.0))
			if state_frame < sa_f:
				target_pose = _poses["lo_wind"]
			else:
				target_pose = _poses["roar"]
				blend_speed = 0.70
			if state_frame == sa_f and not _attack_emitted:
				_attack_emitted = true
				active_telegraph = ""
				_swing_smear_type = "overhead"
				_swing_smear_timer = 0.20
				_emit_bone_strike("weapon", base_damage * 1.12, "gold", "high", "anti_air", Vector2(float(facing) * 140.0, -165.0), true)
			if state_frame >= sa_f + 18:
				state = State.RECOVER
				state_frame = 0
				recover_frames = _scaled_frames(28)
			velocity.x = lerpf(velocity.x, 0.0, 0.24)
		State.SHARD_VOLLEY:
			var sv_f: int = _scaled_frames(18)
			target_pose = _poses["roar"] if state_frame >= sv_f else _poses["mid_wind"]
			if state_frame == 1:
				facing = 1 if dist_x >= 0.0 else -1
				active_telegraph = "cyan"
				_attack_emitted = false
				boss_telegraph.emit("cyan", position + Vector2(float(facing) * 36.0, -34.0))
			if state_frame == sv_f and not _attack_emitted:
				_attack_emitted = true
				active_telegraph = ""
				var p_col: Color = (boss_profile.get("palette", {}) as Dictionary).get("molten", Color(0.45, 0.90, 1.0)) as Color
				# Fixed aiming: fire right at player torso/head height (20..36px off floor!)
				boss_shard_fired.emit(position + Vector2(float(facing) * 38.0, -22.0), float(facing), 265.0, base_damage * 0.65, p_col)
				if boss_index == 1 or boss_index == 4 or phase == 2:
					boss_shard_fired.emit(position + Vector2(float(facing) * 30.0, -36.0), float(facing), 230.0, base_damage * 0.55, p_col)
				if boss_index == 1 and phase == 2:
					boss_shard_fired.emit(position + Vector2(float(facing) * 20.0, -14.0), float(facing), 295.0, base_damage * 0.50, p_col)
			if state_frame >= sv_f + 20:
				state = State.RECOVER
				state_frame = 0
				recover_frames = _scaled_frames(24)
			velocity.x = lerpf(velocity.x, 0.0, 0.25)
		State.CLOSE_STOMP:
			# Anti-hug unblockable 360-degree shove/stomp knocks campers back to mid-range!
			var st_f: int = _scaled_frames(16)
			if state_frame == 1:
				active_telegraph = "crimson"
				_attack_emitted = false
				boss_telegraph.emit("crimson", position + Vector2(0.0, -68.0))
			target_pose = _poses["lo_wind"] if state_frame < st_f else _poses["ov_slam"]
			if state_frame == st_f and not _attack_emitted:
				_attack_emitted = true
				active_telegraph = ""
				_swing_smear_type = "sweep"
				_swing_smear_timer = 0.20
				var push_dir: float = -1.0 if player_pos.x < position.x else 1.0
				boss_strike_segment.emit(position + Vector2(-68.0, -24.0), position + Vector2(68.0, -24.0), 24.0, base_damage * 0.92, "crimson", "low", "anti_hug_stomp", Vector2(push_dir * 260.0, -110.0), true)
				boss_floor_slam.emit(position.x, 62.0, 195.0, 200.0, boss_index == 2 or phase == 2, -1)
				if boss_index == 2:
					boss_floor_slam.emit(position.x, 62.0, 195.0, 200.0, true, 1)
			if state_frame >= st_f + 16:
				state = State.RECOVER
				state_frame = 0
				recover_frames = _scaled_frames(22)
			velocity.x = lerpf(velocity.x, 0.0, 0.25)
		State.BACKSTEP:
			# Sera's agile backstep hop straight into an aimed shard fan!
			target_pose = _poses["walk_b"]
			if state_frame == 1:
				facing = 1 if dist_x >= 0.0 else -1
				velocity.x = -float(facing) * 260.0
				velocity.y = -180.0
			if state_frame >= 18:
				state = State.SHARD_VOLLEY
				state_frame = 0
		State.TITAN_CHARGE:
			# SF2 TITAN SHOULDER / HEADBUTT RUSH — Roll through ↘ or flip over ↗!
			var sc: int = _scaled_frames(24)
			if state_frame == 1:
				facing = 1 if dist_x >= 0.0 else -1
				active_telegraph = "crimson"
				_attack_emitted = false
				boss_telegraph.emit("crimson", position + Vector2(float(facing) * 28.0, -82.0))
			if state_frame < sc:
				target_pose = _poses["charge_wind"]
			else:
				target_pose = _poses["charge_hit"]
				blend_speed = 0.65
			if state_frame == sc - 2:
				velocity.x = float(facing) * 295.0
				boss_footstep.emit(position.x)
			if state_frame >= sc and state_frame <= sc + 12 and not _attack_emitted:
				_attack_emitted = true
				active_telegraph = ""
				_emit_bone_strike("shoulder", base_damage * 1.15, "crimson", "mid", "titan_charge", Vector2(float(facing) * 215.0, -120.0), true)
			if state_frame >= sc + 24:
				state = State.RECOVER
				state_frame = 0
				recover_frames = _scaled_frames(32)
			velocity.x = lerpf(velocity.x, 0.0, 0.14)
		State.LOW_SWEEP:
			var sl: int = _scaled_frames(24)
			if state_frame == 1:
				facing = 1 if dist_x >= 0.0 else -1
				active_telegraph = "cyan"
				_attack_emitted = false
				boss_telegraph.emit("cyan", position + Vector2(float(facing) * 38.0, -18.0))
			if state_frame < sl:
				target_pose = _poses["lo_wind"]
			else:
				target_pose = _poses["lo_strike"]
				blend_speed = 0.62
			if state_frame == sl - 2:
				velocity.x = float(facing) * 145.0
			if state_frame == sl and not _attack_emitted:
				_attack_emitted = true
				active_telegraph = ""
				_swing_smear_type = "sweep"
				_swing_smear_timer = 0.18
				_emit_bone_strike("weapon", base_damage * 0.98, "cyan", "low", "low_sweep", Vector2(float(facing) * 135.0, -105.0), true)
				boss_floor_slam.emit(position.x + float(facing) * 56.0, 32.0, 125.0, 150.0, false, facing)
			if state_frame >= sl + 18:
				state = State.RECOVER
				state_frame = 0
				recover_frames = _scaled_frames(28)
			velocity.x = lerpf(velocity.x, 0.0, 0.16)
		State.LEAP_SLAM:
			var prep: int = _scaled_frames(20)
			if state_frame == 1:
				facing = 1 if dist_x >= 0.0 else -1
				active_telegraph = "crimson"
				_attack_emitted = false
				_leap_target_x = clampf(player_pos.x, LEFT_X + 24.0, RIGHT_X - 24.0)
				boss_telegraph.emit("crimson", position + Vector2(0.0, -132.0))
				target_pose = _poses["ov_wind"]
			elif state_frame < prep:
				target_pose = _poses["charge_wind"]
			elif state_frame == prep:
				velocity.y = -370.0
				velocity.x = (_leap_target_x - position.x) * 1.45
			elif state_frame > prep:
				target_pose = _poses["ov_slam"]
				if position.y >= FLOOR_Y - 1.0 and not _attack_emitted:
					_attack_emitted = true
					active_telegraph = ""
					_swing_smear_type = "overhead"
					_swing_smear_timer = 0.25
					_emit_bone_strike("weapon", base_damage * 1.38, "crimson", "high", "leap_slam", Vector2(float(facing) * 185.0, -125.0), true)
					boss_floor_slam.emit(position.x, 68.0, 210.0, 200.0, true, -1)
					boss_floor_slam.emit(position.x, 68.0, 210.0, 200.0, true, 1)
					state = State.RECOVER
					state_frame = 0
					recover_frames = _scaled_frames(42)
		State.RECOVER:
			target_pose = _poses["idle"]
			velocity.x = lerpf(velocity.x, 0.0, 0.22)
			if state_frame >= recover_frames:
				state = State.APPROACH
				state_frame = 0
		State.STAGGERED:
			target_pose = _poses["kneel"]
			blend_speed = 0.28
			velocity.x = lerpf(velocity.x, 0.0, 0.24)
			if state_frame == 1:
				boss_sand_shed.emit(position + Vector2(0.0, -68.0), 55, Vector2(0.0, -1.0), 40.0, 150.0)
			var stag_dur: int = maxi(65, 115 - poise_breaks_count * 18)
			if state_frame >= stag_dur:
				# Diminishing returns: boss grows +50% max poise + 2s hyper-armor after waking up!
				max_poise = roundf(max_poise * 1.50)
				poise = max_poise
				poise_armor_frames = 120
				state = State.CLOSE_STOMP if abs_dx < 68.0 else State.APPROACH
				state_frame = 0
		State.PHASE2_ROAR:
			target_pose = _poses["roar"]
			velocity.x = 0.0
			if state_frame == 1 and boss_index == 4:
				# Malakor swaps to twin scythes/spear aesthetic in Phase 2!
				pixel_body.set_boss_palette(boss_profile.get("palette", {}) as Dictionary, "scythes")
				boss_ai_adapted.emit("WEAPON SWAP!")
			if state_frame == 24:
				boss_sand_shed.emit(position + Vector2(0.0, -78.0), 85, Vector2(0.0, -1.0), 75.0, 220.0)
				boss_floor_slam.emit(position.x, 76.0, 215.0, 215.0, true, -1)
				boss_floor_slam.emit(position.x, 76.0, 215.0, 215.0, true, 1)
			if state_frame >= 55:
				active_telegraph = ""
				state = State.APPROACH
				state_frame = 0
		State.COLLAPSED:
			target_pose = _poses["collapsed"]
			blend_speed = 0.22
			velocity.x = lerpf(velocity.x, 0.0, 0.28)
			if state_frame == 1:
				boss_sand_shed.emit(position + Vector2(0.0, -48.0), 48, Vector2(0.0, -1.0), 35.0, 120.0)
				boss_floor_slam.emit(position.x, 42.0, 120.0, 115.0, false, -1)
		State.DEAD:
			target_pose = _poses["collapsed"]
			velocity.x = 0.0

	velocity.y += GRAVITY * dt
	position += velocity * dt
	position.x = clampf(position.x, LEFT_X, RIGHT_X)
	if position.y >= FLOOR_Y:
		position.y = FLOOR_Y
		velocity.y = 0.0

	_current_pose = SkeletonRig.lerp_pose(_current_pose, target_pose, blend_speed)
	_joints = SkeletonRig.evaluate(_current_pose, boss_scale_h, facing, boss_weapon_len, hit_recoil, recoil_zone)
	queue_redraw()

func _emit_bone_strike(limb: String, dmg: float, telegraph: String, zone_type: String, cause_id: String, knock_vec: Vector2, knockdown: bool) -> void:
	_current_pose = SkeletonRig.lerp_pose(_current_pose, _poses["hi_strike"] if limb == "weapon" and zone_type == "high" else _current_pose, 0.5)
	_joints = SkeletonRig.evaluate(_current_pose, boss_scale_h, facing, boss_weapon_len, 0.0, "")
	var seg: Dictionary = SkeletonRig.get_strike_segment(_joints, position, limb, boss_scale_h * 0.55)
	boss_strike_segment.emit(seg["a"] as Vector2, seg["b"] as Vector2, float(seg["radius"]), dmg, telegraph, zone_type, cause_id, knock_vec, knockdown)

func _choose_next_attack(abs_dx: float) -> void:
	_pattern_index += 1
	var dec: Dictionary = ai.choose_decision(ai_archetype, abs_dx, phase, _player_airborne_hint, _last_attack_high, is_endless, endless_wave)
	var act: String = String(dec["action"])
	_delay_bonus = int(dec["delay_bonus"])
	var tag: String = String(dec["tag"])
	if tag != "":
		boss_ai_adapted.emit(tag)
	match act:
		"anti_air": state = State.ANTI_AIR
		"guard": state = State.GUARD
		"feint_grab": state = State.FEINT_GRAB
		"shard_volley": state = State.BACKSTEP if boss_index == 1 and abs_dx < 140.0 else State.SHARD_VOLLEY
		"close_stomp": state = State.CLOSE_STOMP
		"leap_slam": state = State.LEAP_SLAM
		"charge": state = State.TITAN_CHARGE
		"sweep":
			state = State.LOW_SWEEP
			_last_attack_high = false
		"overhead":
			state = State.COMBO_3_DELAYED
			_last_attack_high = true
		_:
			state = State.COMBO_1_HIGH
			_last_attack_high = true
	state_frame = 0

func _draw() -> void:
	if state == State.DEAD or _joints.is_empty():
		return

	pixel_body.draw_body(self, _joints, {
		"scale_h": boss_scale_h,
		"facing": facing,
		"flash": hit_flash_frames > 0,
		"phase": phase,
		"chilled": is_chilled(),
		"collapsed": (state == State.COLLAPSED),
		"anim_time": _anim_time,
	})

	var f: float = float(facing)
	# Heavy swing smear VFX
	if _swing_smear_timer > 0.0:
		var sa: float = clampf(_swing_smear_timer / 0.24, 0.0, 1.0)
		var sc: Color = Color(1.0, 0.36, 0.14, sa * 0.85) if _swing_smear_type == "overhead" else (Color(0.28, 0.90, 1.0, sa * 0.85) if _swing_smear_type == "sweep" else Color(1.0, 0.86, 0.34, sa * 0.82))
		if _swing_smear_type == "overhead":
			draw_arc(Vector2(f * 20.0, -68.0), 96.0, -PI * 0.6, 0.45, 20, sc, 11.0 * sa)
		elif _swing_smear_type == "sweep":
			draw_line(Vector2(f * 10.0, -14.0), Vector2(f * 124.0, -14.0), sc, 9.0 * sa)
		else:
			draw_line(Vector2(f * 12.0, -70.0), Vector2(f * 116.0, -70.0), sc, 8.0 * sa)

	# Universal Gold / Crimson / Cyan Telegraph Sparks
	if active_telegraph != "":
		var pulse: float = 0.72 + 0.28 * sin(_anim_time * 36.0)
		var head_p: Vector2 = _joints["head"] as Vector2
		var t_pos: Vector2 = head_p + Vector2(f * 18.0, -14.0)
		var t_col: Color = Color(1.0, 0.88, 0.24)
		if active_telegraph == "crimson":
			t_pos = head_p + Vector2(0.0, -24.0)
			t_col = Color(1.0, 0.16, 0.18)
		elif active_telegraph == "cyan":
			t_pos = Vector2(f * 36.0, -18.0)
			t_col = Color(0.24, 0.92, 1.0)
		var r: float = (15.0 if active_telegraph == "crimson" else 11.0) * pulse
		draw_line(t_pos + Vector2(-r, 0.0), t_pos + Vector2(r, 0.0), t_col, 2.8)
		draw_line(t_pos + Vector2(0.0, -r), t_pos + Vector2(0.0, r), t_col, 2.8)
		draw_circle(t_pos, r * 0.42, Color(1.0, 1.0, 0.94, pulse))
		draw_arc(t_pos, r * 1.15, 0.0, TAU, 16, Color(t_col.r, t_col.g, t_col.b, 0.65), 1.6)

	# Staggered star crown right above his knelt horned helm!
	if state == State.STAGGERED:
		var hp_pt: Vector2 = _joints["head"] as Vector2
		for k: int in range(3):
			var ka: float = _anim_time * 6.0 + float(k) * (TAU / 3.0)
			draw_circle(hp_pt + Vector2(cos(ka) * 18.0, -20.0 + sin(ka) * 5.0), 3.0, Color(1.0, 0.90, 0.30))

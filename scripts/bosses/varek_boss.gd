class_name VarekBoss
extends Node2D

signal boss_attack_hitbox(rect: Rect2, damage: float, telegraph: String, cause_id: String, knock_vec: Vector2)
signal boss_telegraph(telegraph_type: String, world_pos: Vector2)
signal boss_floor_slam(world_x: float, radius: float, impulse: float, spread_vx: float, is_fire_wave: bool, wave_dir: int)
signal boss_phase2_started()
signal boss_poise_broken()
signal boss_sand_shed(world_pos: Vector2, count: int, dir: Vector2, speed_min: float, speed_max: float)
signal boss_defeated()

const FLOOR_Y: float = 232.0
const LEFT_X: float = 52.0
const RIGHT_X: float = 428.0
const GRAVITY: float = 920.0

enum State {
	INTRO,
	IDLE,
	APPROACH,
	COMBO_1,
	COMBO_2,
	COMBO_3_DELAYED,
	LUNGE_THRUST,
	LOW_SWEEP,
	LEAP_SLAM,
	RECOVER,
	STAGGERED,
	PHASE2_ROAR,
	DEAD,
}

var state: State = State.INTRO
var facing: int = -1
var velocity: Vector2 = Vector2.ZERO
var state_frame: int = 0
var recover_frames: int = 24
var intro_frames: int = 50

var max_hp: float = 420.0
var hp: float = 420.0
var base_damage: float = 16.0
var speed_mult: float = 1.0
var phase: int = 1
var phase2_triggered: bool = false

var max_poise: float = 100.0
var poise: float = 100.0
var poise_regen_delay: int = 0

var chill_timer: float = 0.0
var burn_visual_timer: float = 0.0
var hit_flash_frames: int = 0
var active_telegraph: String = "" # "gold", "crimson", "cyan", ""
var _attack_emitted: bool = false
var _leap_target_x: float = 200.0
var _pattern_index: int = 0
var _anim_time: float = 0.0
var _swing_smear_timer: float = 0.0
var _swing_smear_type: String = ""

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 1337
	reset_for_fight()

func reset_for_fight() -> void:
	max_hp = roundf(420.0 * GameState.get_cycle_hp_mult())
	hp = max_hp
	base_damage = 16.0 * GameState.get_cycle_dmg_mult()
	speed_mult = GameState.get_cycle_speed_mult()
	phase = 1
	phase2_triggered = false
	max_poise = 100.0 * (1.0 + float(GameState.selected_cycle - 1) * 0.18)
	poise = max_poise
	poise_regen_delay = 0
	chill_timer = 0.0
	burn_visual_timer = 0.0
	hit_flash_frames = 0
	active_telegraph = ""
	_attack_emitted = false
	_pattern_index = 0
	_swing_smear_timer = 0.0
	position = Vector2(345.0, FLOOR_Y)
	velocity = Vector2.ZERO
	facing = -1
	state = State.INTRO
	state_frame = 0
	intro_frames = 42
	queue_redraw()

func get_hurtbox() -> Rect2:
	var h: float = 52.0 if state == State.STAGGERED else 66.0
	return Rect2(position.x - 18.0, position.y - h, 36.0, h)

func get_hp_pct() -> float:
	if max_hp <= 0.0:
		return 0.0
	return clampf((hp / max_hp) * 100.0, 0.0, 100.0)

func is_chilled() -> bool:
	return chill_timer > 0.0

func apply_chill(duration: float) -> void:
	chill_timer = maxf(chill_timer, duration)

func apply_burn_visual(duration: float) -> void:
	burn_visual_timer = maxf(burn_visual_timer, duration)

func apply_damage(amount: float, poise_amount: float, knock_x: float) -> Dictionary:
	var result: Dictionary = {
		"poise_broken": false,
		"phase2_now": false,
		"defeated": false,
	}
	if state == State.DEAD or state == State.PHASE2_ROAR:
		return result
	hp = maxf(0.0, hp - amount)
	hit_flash_frames = 5
	if state == State.STAGGERED:
		velocity.x = knock_x * 0.35
	else:
		velocity.x = knock_x * 0.14
		poise = maxf(0.0, poise - poise_amount)
		poise_regen_delay = 180
		if poise <= 0.0 and hp > 0.0:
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

	return result

func on_parried() -> void:
	active_telegraph = ""
	poise = maxf(0.0, poise - 38.0)
	poise_regen_delay = 180
	velocity.x = -float(facing) * 110.0
	if poise <= 0.0:
		state = State.STAGGERED
		state_frame = 0
		boss_poise_broken.emit()
	else:
		state = State.RECOVER
		state_frame = 0
		recover_frames = 44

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

	if poise_regen_delay > 0:
		poise_regen_delay -= 1
	elif state != State.STAGGERED and state != State.DEAD:
		poise = minf(max_poise, poise + 12.0 * dt)

	state_frame += 1
	var dist_x: float = player_pos.x - position.x
	var abs_dx: float = absf(dist_x)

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
				_choose_next_attack(abs_dx, player_pos.x)
		State.APPROACH:
			facing = 1 if dist_x >= 0.0 else -1
			var move_spd: float = (92.0 if phase == 1 else 116.0) * speed_mult * (0.82 if is_chilled() else 1.0)
			if abs_dx > 88.0:
				velocity.x = lerpf(velocity.x, float(facing) * move_spd, 0.22)
				if state_frame > _scaled_frames(52):
					_choose_next_attack(abs_dx, player_pos.x)
			else:
				velocity.x *= 0.65
				_choose_next_attack(abs_dx, player_pos.x)
		State.COMBO_1:
			var s1: int = _scaled_frames(18)
			if state_frame == 1:
				facing = 1 if dist_x >= 0.0 else -1
				active_telegraph = "gold"
				_attack_emitted = false
				boss_telegraph.emit("gold", position + Vector2(float(facing) * 24.0, -48.0))
			if state_frame == s1 - 2:
				velocity.x = float(facing) * 145.0
			if state_frame == s1 and not _attack_emitted:
				_attack_emitted = true
				active_telegraph = ""
				_swing_smear_type = "slash"
				_swing_smear_timer = 0.14
				var box: Rect2 = Rect2(position.x + (4.0 if facing > 0 else -70.0), position.y - 52.0, 66.0, 38.0)
				boss_attack_hitbox.emit(box, base_damage * 0.85, "gold", "combo", Vector2(float(facing) * 115.0, -40.0))
			if state_frame >= s1 + 12:
				state = State.COMBO_2
				state_frame = 0
			velocity.x = lerpf(velocity.x, 0.0, 0.18)
		State.COMBO_2:
			var s2: int = _scaled_frames(16)
			if state_frame == 1:
				facing = 1 if dist_x >= 0.0 else -1
				active_telegraph = "gold"
				_attack_emitted = false
				boss_telegraph.emit("gold", position + Vector2(float(facing) * 26.0, -44.0))
			if state_frame == s2 - 2:
				velocity.x = float(facing) * 160.0
			if state_frame == s2 and not _attack_emitted:
				_attack_emitted = true
				active_telegraph = ""
				_swing_smear_type = "backswing"
				_swing_smear_timer = 0.14
				var box2: Rect2 = Rect2(position.x + (6.0 if facing > 0 else -74.0), position.y - 50.0, 68.0, 36.0)
				boss_attack_hitbox.emit(box2, base_damage * 0.95, "gold", "combo", Vector2(float(facing) * 125.0, -50.0))
			if state_frame >= s2 + 12:
				state = State.COMBO_3_DELAYED
				state_frame = 0
			velocity.x = lerpf(velocity.x, 0.0, 0.18)
		State.COMBO_3_DELAYED:
			# SIGNATURE SOULS TRAP: delayed crimson overhead that punishes panic rolls!
			var s3: int = _scaled_frames(38 if phase == 1 else 32)
			if state_frame == 1:
				facing = 1 if dist_x >= 0.0 else -1
				active_telegraph = "crimson"
				_attack_emitted = false
				boss_telegraph.emit("crimson", position + Vector2(0.0, -74.0))
			if state_frame == s3 - 4:
				velocity.x = float(facing) * 135.0
			if state_frame == s3 and not _attack_emitted:
				_attack_emitted = true
				active_telegraph = ""
				_swing_smear_type = "overhead"
				_swing_smear_timer = 0.22
				var slam_x: float = position.x + float(facing) * 44.0
				var box3: Rect2 = Rect2(position.x + (-10.0 if facing > 0 else -82.0), position.y - 68.0, 92.0, 68.0)
				boss_attack_hitbox.emit(box3, base_damage * 1.48, "crimson", "delayed_overhead", Vector2(float(facing) * 175.0, -105.0))
				boss_floor_slam.emit(slam_x, 42.0, 175.0, 155.0, phase == 2, facing)
			if state_frame >= s3 + 22:
				state = State.RECOVER
				state_frame = 0
				recover_frames = _scaled_frames(34)
			velocity.x = lerpf(velocity.x, 0.0, 0.20)
		State.LUNGE_THRUST:
			var st: int = _scaled_frames(22)
			if state_frame == 1:
				facing = 1 if dist_x >= 0.0 else -1
				active_telegraph = "gold"
				_attack_emitted = false
				velocity.x = -float(facing) * 90.0
				boss_telegraph.emit("gold", position + Vector2(float(facing) * 28.0, -34.0))
			if state_frame == st - 3:
				velocity.x = float(facing) * 320.0
			if state_frame == st and not _attack_emitted:
				_attack_emitted = true
				active_telegraph = ""
				_swing_smear_type = "thrust"
				_swing_smear_timer = 0.16
				var boxt: Rect2 = Rect2(position.x + (4.0 if facing > 0 else -88.0), position.y - 42.0, 84.0, 26.0)
				boss_attack_hitbox.emit(boxt, base_damage * 1.15, "gold", "thrust", Vector2(float(facing) * 165.0, -45.0))
			if state_frame >= st + 18:
				state = State.RECOVER
				state_frame = 0
				recover_frames = _scaled_frames(28)
			velocity.x = lerpf(velocity.x, 0.0, 0.14)
		State.LOW_SWEEP:
			var sl: int = _scaled_frames(20)
			if state_frame == 1:
				facing = 1 if dist_x >= 0.0 else -1
				active_telegraph = "cyan"
				_attack_emitted = false
				boss_telegraph.emit("cyan", position + Vector2(float(facing) * 20.0, -14.0))
			if state_frame == sl - 2:
				velocity.x = float(facing) * 185.0
			if state_frame == sl and not _attack_emitted:
				_attack_emitted = true
				active_telegraph = ""
				_swing_smear_type = "sweep"
				_swing_smear_timer = 0.16
				var boxl: Rect2 = Rect2(position.x + (-10.0 if facing > 0 else -88.0), position.y - 20.0, 98.0, 20.0)
				boss_attack_hitbox.emit(boxl, base_damage * 1.0, "cyan", "low_sweep", Vector2(float(facing) * 130.0, -90.0))
				boss_floor_slam.emit(position.x + float(facing) * 34.0, 28.0, 125.0, 160.0, false, facing)
			if state_frame >= sl + 16:
				state = State.RECOVER
				state_frame = 0
				recover_frames = _scaled_frames(24)
			velocity.x = lerpf(velocity.x, 0.0, 0.16)
		State.LEAP_SLAM:
			var prep: int = _scaled_frames(18)
			if state_frame == 1:
				facing = 1 if dist_x >= 0.0 else -1
				active_telegraph = "crimson"
				_attack_emitted = false
				_leap_target_x = clampf(player_pos.x, LEFT_X + 18.0, RIGHT_X - 18.0)
				boss_telegraph.emit("crimson", position + Vector2(0.0, -76.0))
			elif state_frame == prep:
				velocity.y = -390.0
				velocity.x = (_leap_target_x - position.x) * 1.55
			elif state_frame > prep and position.y >= FLOOR_Y - 1.0 and not _attack_emitted:
				_attack_emitted = true
				active_telegraph = ""
				_swing_smear_type = "overhead"
				_swing_smear_timer = 0.24
				var boxs: Rect2 = Rect2(position.x - 56.0, position.y - 44.0, 112.0, 44.0)
				boss_attack_hitbox.emit(boxs, base_damage * 1.38, "crimson", "leap_slam", Vector2(float(facing) * 170.0, -110.0))
				boss_floor_slam.emit(position.x, 60.0, 210.0, 210.0, true, -1)
				boss_floor_slam.emit(position.x, 60.0, 210.0, 210.0, true, 1)
				state = State.RECOVER
				state_frame = 0
				recover_frames = _scaled_frames(38)
		State.RECOVER:
			velocity.x = lerpf(velocity.x, 0.0, 0.22)
			if state_frame >= recover_frames:
				state = State.APPROACH
				state_frame = 0
		State.STAGGERED:
			velocity.x = lerpf(velocity.x, 0.0, 0.24)
			if state_frame == 1:
				boss_sand_shed.emit(position + Vector2(0.0, -40.0), 65, Vector2(0.0, -1.0), 40.0, 160.0)
			if state_frame >= 132:
				poise = max_poise
				state = State.APPROACH
				state_frame = 0
		State.PHASE2_ROAR:
			velocity.x = 0.0
			if state_frame == 24:
				boss_sand_shed.emit(position + Vector2(0.0, -38.0), 140, Vector2(0.0, -1.0), 75.0, 240.0)
				boss_floor_slam.emit(position.x, 76.0, 220.0, 230.0, true, -1)
				boss_floor_slam.emit(position.x, 76.0, 220.0, 230.0, true, 1)
			if state_frame >= 55:
				active_telegraph = ""
				state = State.APPROACH
				state_frame = 0
		State.DEAD:
			velocity.x = 0.0

	velocity.y += GRAVITY * dt
	position += velocity * dt
	position.x = clampf(position.x, LEFT_X, RIGHT_X)
	if position.y >= FLOOR_Y:
		position.y = FLOOR_Y
		velocity.y = 0.0

	queue_redraw()

func _choose_next_attack(abs_dx: float, _player_x: float) -> void:
	_pattern_index += 1
	if phase == 2 and abs_dx > 135.0 and _pattern_index % 2 == 0:
		state = State.LEAP_SLAM
	elif abs_dx > 120.0:
		state = State.LUNGE_THRUST
	else:
		var pick: int = _pattern_index % 4
		if pick == 0:
			state = State.COMBO_1
		elif pick == 1:
			state = State.LOW_SWEEP
		elif pick == 2:
			state = State.LEAP_SLAM if phase == 2 else State.LUNGE_THRUST
		else:
			state = State.COMBO_1
	state_frame = 0

func _draw() -> void:
	if state == State.DEAD:
		return

	var flash: bool = hit_flash_frames > 0
	var f: float = float(facing)
	var hp_ratio: float = clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
	var kneel: float = 13.0 if state == State.STAGGERED else 0.0
	var crouch: float = 7.0 if (state == State.LOW_SWEEP and state_frame < 24) else 0.0
	var bob: float = sin(_anim_time * (5.2 if phase == 2 else 3.4)) * 1.5 + kneel + crouch

	# Contact shadow
	var shadow_pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(14):
		var a: float = TAU * float(i) / 14.0
		shadow_pts.append(Vector2(cos(a) * 24.0, sin(a) * 5.0))
	draw_colored_polygon(shadow_pts, Color(0.0, 0.0, 0.0, 0.5))

	# Erosion palette: outer rust peels open to reveal inner furnace core!
	var rust_dark: Color = Color(0.28, 0.14, 0.12)
	var rust_mid: Color = Color(0.49, 0.22, 0.16)
	var iron_trim: Color = Color(0.36, 0.34, 0.34)
	var core_glow: Color = Color(1.0, 0.44 + 0.18 * sin(_anim_time * 12.0), 0.12)
	if is_chilled():
		rust_mid = rust_mid.lerp(Color(0.38, 0.78, 0.96), 0.45)
		iron_trim = iron_trim.lerp(Color(0.55, 0.92, 1.0), 0.45)
	if flash:
		rust_dark = Color.WHITE
		rust_mid = Color.WHITE
		iron_trim = Color.WHITE

	# Phase 2 heat aura behind boss
	if phase == 2:
		draw_circle(Vector2(0.0, -34.0 + bob), 30.0 + sin(_anim_time * 14.0) * 3.0, Color(1.0, 0.34, 0.08, 0.16))

	# Tattered war-tabard
	var tabard: PackedVector2Array = PackedVector2Array([
		Vector2(-12.0, -24.0 + bob),
		Vector2(12.0, -24.0 + bob),
		Vector2(15.0 + sin(_anim_time * 6.0) * 2.0, -2.0),
		Vector2(-15.0 + sin(_anim_time * 6.0) * 2.0, -2.0),
	])
	draw_colored_polygon(tabard, Color(0.20, 0.09, 0.09) if not flash else Color.WHITE)

	# Heavy armored greaves
	draw_rect(Rect2(-12.0, -20.0 + bob * 0.6, 8.0, 20.0 - bob * 0.6), rust_dark)
	draw_rect(Rect2(4.0, -20.0 + bob * 0.6, 8.0, 20.0 - bob * 0.6), rust_dark)

	# Inner glowing furnace torso (exposed more as HP drops!)
	draw_rect(Rect2(-14.0, -48.0 + bob, 28.0, 26.0), Color(0.16, 0.08, 0.06))
	if hp_ratio < 0.85 or phase == 2:
		draw_rect(Rect2(-9.0, -44.0 + bob, 18.0, 18.0), Color(core_glow.r, core_glow.g, core_glow.b, 0.85 if phase == 2 else 0.55))

	# Outer destructible rust armor plates (progressively erode off!)
	if hp_ratio > 0.22:
		draw_rect(Rect2(-15.0, -49.0 + bob, 30.0, 11.0), rust_mid) # upper chest
	if hp_ratio > 0.45:
		draw_rect(Rect2(-13.0, -37.0 + bob, 12.0, 12.0), rust_mid) # left plate
	if hp_ratio > 0.65:
		draw_rect(Rect2(1.0, -37.0 + bob, 12.0, 12.0), rust_mid) # right plate
	if hp_ratio > 0.30:
		# Left & right heavy pauldrons
		draw_rect(Rect2(-22.0, -52.0 + bob, 12.0, 14.0), iron_trim)
		draw_rect(Rect2(10.0, -52.0 + bob, 12.0, 14.0), iron_trim)
	if hp_ratio <= 0.55:
		# Glowing furnace cracks across chest
		draw_line(Vector2(-10.0, -44.0 + bob), Vector2(4.0, -34.0 + bob), core_glow, 2.0)
		draw_line(Vector2(10.0, -42.0 + bob), Vector2(-3.0, -28.0 + bob), core_glow, 2.0)

	# Horned Greathelm
	draw_rect(Rect2(-9.0, -64.0 + bob, 18.0, 16.0), rust_mid)
	draw_rect(Rect2(-9.0, -64.0 + bob, 18.0, 4.0), iron_trim)
	# Curved iron horns
	draw_line(Vector2(-9.0, -60.0 + bob), Vector2(-17.0, -72.0 + bob), iron_trim, 3.5)
	draw_line(Vector2(9.0, -60.0 + bob), Vector2(17.0, -72.0 + bob), iron_trim, 3.5)
	# Blazing visor slit
	draw_rect(Rect2(-6.0 if facing < 0 else -1.0, -57.0 + bob, 7.0, 2.8), Color(1.0, 0.72, 0.24) if phase == 1 else Color(1.0, 0.28, 0.14))

	# Massive Rust Greatsword positioning by state
	var grip: Vector2 = Vector2(f * 13.0, -38.0 + bob)
	var blade_ang: float = -f * 0.45
	if state == State.COMBO_3_DELAYED and state_frame < _scaled_frames(38 if phase == 1 else 32):
		# Raised high in menacing delayed hold
		grip = Vector2(f * 4.0, -56.0 + bob)
		blade_ang = -PI * 0.5 - f * 0.35
	elif state == State.COMBO_3_DELAYED or state == State.LEAP_SLAM:
		blade_ang = PI * 0.25 if facing > 0 else PI * 0.75
	elif state == State.LOW_SWEEP:
		grip = Vector2(f * 10.0, -14.0 + bob)
		blade_ang = 0.08 if facing > 0 else PI - 0.08
	elif state == State.LUNGE_THRUST:
		blade_ang = 0.0 if facing > 0 else PI
	elif state == State.STAGGERED:
		blade_ang = 1.15 if facing > 0 else PI - 1.15
	else:
		blade_ang = (-0.55 if facing > 0 else PI + 0.55)

	var blade_dir: Vector2 = Vector2(cos(blade_ang), sin(blade_ang))
	var perp: Vector2 = Vector2(-blade_dir.y, blade_dir.x) * 4.5
	var tip: Vector2 = grip + blade_dir * 54.0
	var blade_col: Color = Color(0.56, 0.32, 0.24) if phase == 1 else Color(1.0, 0.46, 0.16)
	if flash:
		blade_col = Color.WHITE
	var poly: PackedVector2Array = PackedVector2Array([
		grip + perp,
		tip + perp * 0.72,
		tip + blade_dir * 8.0,
		tip - perp * 0.72,
		grip - perp,
	])
	draw_colored_polygon(poly, blade_col)
	# Heavy iron crossguard & pommel
	var guard_col: Color = Color(0.32, 0.28, 0.26) if not flash else Color.WHITE
	draw_line(grip + perp * 2.2, grip - perp * 2.2, guard_col, 3.0)
	draw_line(grip, grip - blade_dir * 10.0, guard_col, 2.5)
	draw_circle(grip - blade_dir * 11.0, 2.4, Color(0.68, 0.50, 0.26) if not flash else Color.WHITE)
	if phase == 2 and not flash:
		draw_line(grip, tip, Color(1.0, 0.88, 0.35, 0.9), 2.2)

	# Swing smear VFX
	if _swing_smear_timer > 0.0:
		var sa: float = clampf(_swing_smear_timer / 0.22, 0.0, 1.0)
		var sc: Color = Color(1.0, 0.38, 0.14, sa * 0.85) if _swing_smear_type == "overhead" else (Color(0.28, 0.90, 1.0, sa * 0.85) if _swing_smear_type == "sweep" else Color(1.0, 0.84, 0.34, sa * 0.85))
		if _swing_smear_type == "overhead":
			draw_arc(Vector2(f * 14.0, -34.0), 56.0, -PI * 0.65, 0.45, 18, sc, 9.0 * sa)
		elif _swing_smear_type == "sweep":
			draw_line(Vector2(f * 4.0, -10.0), Vector2(f * 84.0, -10.0), sc, 8.0 * sa)
		elif _swing_smear_type == "thrust":
			draw_line(Vector2(f * 8.0, -32.0), Vector2(f * 88.0, -32.0), sc, 7.0 * sa)
		else:
			draw_arc(Vector2(f * 12.0, -34.0), 46.0, -0.9, 0.9, 14, sc, 6.5 * sa)

	# UNIVERSAL TELEGRAPH SPARKS (instant readability!)
	if active_telegraph != "":
		var pulse: float = 0.72 + 0.28 * sin(_anim_time * 36.0)
		var t_pos: Vector2 = Vector2(f * 18.0, -52.0 + bob)
		var t_col: Color = Color(1.0, 0.88, 0.24)
		if active_telegraph == "crimson":
			t_pos = Vector2(0.0, -76.0 + bob)
			t_col = Color(1.0, 0.16, 0.18)
		elif active_telegraph == "cyan":
			t_pos = Vector2(f * 22.0, -14.0 + bob)
			t_col = Color(0.24, 0.92, 1.0)
		var r: float = (13.0 if active_telegraph == "crimson" else 9.0) * pulse
		draw_line(t_pos + Vector2(-r, 0.0), t_pos + Vector2(r, 0.0), t_col, 2.5)
		draw_line(t_pos + Vector2(0.0, -r), t_pos + Vector2(0.0, r), t_col, 2.5)
		draw_circle(t_pos, r * 0.42, Color(1.0, 1.0, 0.92, pulse))
		draw_arc(t_pos, r * 1.15, 0.0, TAU, 16, Color(t_col.r, t_col.g, t_col.b, 0.65), 1.6)

	# Staggered star crown indicator
	if state == State.STAGGERED:
		for k: int in range(3):
			var ka: float = _anim_time * 6.0 + float(k) * (TAU / 3.0)
			var kp: Vector2 = Vector2(cos(ka) * 14.0, -68.0 + bob + sin(ka) * 4.0)
			draw_circle(kp, 2.5, Color(1.0, 0.90, 0.30))

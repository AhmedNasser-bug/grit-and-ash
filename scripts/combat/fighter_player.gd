class_name FighterPlayer
extends Node2D

signal player_strike_segment(a: Vector2, b: Vector2, radius: float, spec: FrameData.AttackSpec, weapon_id: String, enchant_id: String)
signal player_throw_attempt(world_pos: Vector2, facing: int)
signal player_sand_event(world_x: float, radius: float, impulse: float, spread_vx: float, convert_mat: int)
signal player_sfx(sfx_name: String, volume_db: float, pitch_scale: float)
signal player_weapon_swapped(new_weapon_id: String, enchant_id: String)
signal player_died()
signal player_interaction()

const FLOOR_Y: float = 236.0
const LEFT_X: float = 48.0
const RIGHT_X: float = 812.0
const GRAVITY: float = 980.0
const WALK_SPEED: float = 152.0
const DASH_SPEED: float = 285.0
const ROLL_SPEED: float = 265.0
const JUMP_VEL: float = -355.0
const FLIP_VEL_X: float = 205.0
const SCALE_H: float = 1.0

enum State {
	IDLE,
	WALK,
	CROUCH,
	JUMP,
	FRONTFLIP,
	BACKFLIP,
	ROLL_FWD,
	ROLL_BACK,
	DASH,
	ATTACK,
	THROW,
	PARRY_ACTIVE,
	HURT,
	KNOCKDOWN,
	DEAD,
}

var state: State = State.IDLE
var velocity: Vector2 = Vector2.ZERO
var facing: int = 1
var on_ground: bool = true
var air_dash_used: bool = false

var max_hp: float = 100.0
var hp: float = 100.0
var max_stamina: float = 100.0
var stamina: float = 100.0
var stamina_regen_delay: int = 0
var ex_meter: float = 0.0

var active_slot: int = 0
var current_weapon: String = "gauntlets"
var state_frame: int = 0
var hit_flash_frames: int = 0
var invuln_frames: int = 0
var parry_cooldown: int = 0
var combo_step: int = 0
var combo_reset_timer: int = 0
var hit_recoil: float = 0.0
var recoil_zone: String = "torso"
var knockdown_bounced: bool = false

var active_attack: FrameData.AttackSpec = null
var attack_hit_landed: bool = false
var attack_emitted_this_swing: bool = false

# 7-frame input buffer
var _buffer_action: String = ""
var _buffer_frames: int = 0

# External 8-way touch state injected each tick by MainArena
var touch_dir_vec: Vector2 = Vector2.ZERO
var touch_hold_block: bool = false
var input_enabled: bool = true

var _slash_ribbons: Array[Dictionary] = []
var _second_wind_used: bool = false
var _squash: float = 0.0
var _sash_pts: Array[Vector2] = []
var _prev_on_ground: bool = true
var _roll_chain_count: int = 0
var _roll_fatigue_timer: float = 0.0
var _roll_iframe_end: int = 13
var _last_tap_dir: int = 0
var _last_tap_timer: float = 0.0

# Visual rig & polish
var _poses: Dictionary[String, SkeletonRig.Pose] = {}
var _current_pose: SkeletonRig.Pose
var _joints: Dictionary = {}
var _scarf_pts: Array[Vector2] = []
var _afterimages: Array[Dictionary] = []
var _anim_time: float = 0.0
var _slash_arc_timer: float = 0.0
var _slash_arc_style: String = ""
var _slash_arc_dir: int = 1
var _slash_arc_enchant: String = "none"

func _ready() -> void:
	_init_poses()
	reset_for_fight()

func _init_poses() -> void:
	# (hip_x, hip_y, torso, head, l_sh, l_el, r_sh, r_el, l_hip, l_kn, r_hip, r_kn, weapon)
	_poses["idle"] = SkeletonRig.Pose.make(0, 0, 174, 178, 34, 128, 48, 134, -22, 6, 26, 24, 136)
	_poses["guard_mid"] = SkeletonRig.Pose.make(-1, 1, 168, 175, 48, 152, 64, 162, -26, 8, 28, 32, 150)
	_poses["walk_a"] = SkeletonRig.Pose.make(0, -1, 168, 174, 24, 122, 54, 132, -32, 14, 34, 10, 130)
	_poses["walk_b"] = SkeletonRig.Pose.make(0, 1, 172, 176, 52, 134, 22, 124, 28, 8, -28, 16, 138)
	_poses["crouch"] = SkeletonRig.Pose.make(-1, 9.5, 148, 164, 52, 138, 66, 146, -42, 48, 52, 42, 102)
	_poses["jump"] = SkeletonRig.Pose.make(0, -3, 162, 172, 20, 118, 62, 140, -38, -20, 44, -18, 148)
	_poses["flip"] = SkeletonRig.Pose.make(0, -4, 132, 124, 90, 160, 100, 170, -70, -85, 65, -45, 220)
	_poses["roll"] = SkeletonRig.Pose.make(0, 9.0, 112, 104, 110, 165, 90, 155, -75, 18, 72, 10, 90)
	_poses["parry"] = SkeletonRig.Pose.make(2, 1, 184, 180, 62, 174, 88, 166, -24, 4, 32, 28, 168)
	_poses["hurt_head"] = SkeletonRig.Pose.make(-3, 2, 198, 224, -10, 60, 16, 86, -22, 4, 24, 18, 210)
	_poses["hurt_body"] = SkeletonRig.Pose.make(-3, 3, 192, 196, -8, 66, 20, 94, -26, 10, 22, 24, 198)
	_poses["knockdown"] = SkeletonRig.Pose.make(-4, 15.5, 258, 266, 210, 250, 160, 220, 88, 86, 108, 78, 250)
	_poses["throw_grab"] = SkeletonRig.Pose.make(3, 2, 156, 168, 82, 106, 94, 110, -28, 8, 40, 26, 112)

	# Gauntlets
	_poses["punch_wind"] = SkeletonRig.Pose.make(-2, 1, 180, 178, 36, 120, -28, 48, -28, 8, 28, 28, 86)
	_poses["jab_hit"] = SkeletonRig.Pose.make(3, 1, 164, 174, 20, 114, 92, 94, -30, 6, 38, 22, 94)
	_poses["cross_wind"] = SkeletonRig.Pose.make(-2, 1, 182, 178, -32, 52, 52, 134, -24, 6, 30, 28, 124)
	_poses["cross_hit"] = SkeletonRig.Pose.make(4, 1, 162, 172, 96, 92, 24, 118, -34, 8, 40, 20, 116)
	_poses["upper_wind"] = SkeletonRig.Pose.make(0, 6.5, 150, 166, 36, 120, 12, 34, -36, 22, 42, 30, 40)
	_poses["upper_hit"] = SkeletonRig.Pose.make(3, -3, 182, 184, 22, 110, 146, 176, -24, 6, 36, 14, 178)
	_poses["haymaker_wind"] = SkeletonRig.Pose.make(-4, 2, 190, 184, 28, 124, -56, 28, -32, 10, 32, 30, 40)
	_poses["haymaker_hit"] = SkeletonRig.Pose.make(6, 2, 152, 166, -20, 50, 96, 106, -42, 14, 48, 20, 104)
	_poses["low_punch"] = SkeletonRig.Pose.make(3, 9.5, 134, 152, 18, 104, 86, 84, -44, 46, 56, 36, 82)
	_poses["ex_punch"] = SkeletonRig.Pose.make(6, -1, 156, 168, 104, 116, 120, 108, -38, 8, 48, 16, 110)

	# Greatsword
	_poses["sword_wind_hi"] = SkeletonRig.Pose.make(-2, 1, 186, 180, -14, 148, -12, 168, -28, 8, 28, 26, 212)
	_poses["sword_wind_lo"] = SkeletonRig.Pose.make(-2, 5, 160, 170, 14, 70, 10, 48, -34, 16, 34, 24, 26)
	_poses["sword_slash_mid"] = SkeletonRig.Pose.make(5, 1, 160, 170, 18, 96, 86, 98, -34, 10, 42, 22, 92)
	_poses["sword_slash_up"] = SkeletonRig.Pose.make(4, -1, 176, 180, 34, 126, 118, 144, -26, 8, 38, 18, 156)
	_poses["sword_cleave"] = SkeletonRig.Pose.make(6, 3, 148, 162, 20, 88, 78, 80, -40, 12, 48, 24, 62)
	_poses["sword_follow"] = SkeletonRig.Pose.make(4, 3, 154, 166, 26, 94, 58, 56, -36, 10, 42, 24, 42)
	_poses["sword_sweep_lo"] = SkeletonRig.Pose.make(4, 9.0, 134, 152, 20, 100, 74, 74, -48, 46, 58, 34, 78)

	# Kicks (SF2 high crescent, push kick, low sweep!)
	_poses["kick_wind"] = SkeletonRig.Pose.make(-1, 1, 184, 180, 32, 128, 44, 132, -16, 6, 68, 8, 136)
	_poses["kick_mid"] = SkeletonRig.Pose.make(2, 0, 194, 184, 22, 114, 38, 124, -22, 2, 92, 94, 142)
	_poses["kick_fwd"] = SkeletonRig.Pose.make(4, -1, 200, 188, 18, 112, 34, 118, -28, 2, 100, 96, 148)
	_poses["kick_high"] = SkeletonRig.Pose.make(2, -2, 212, 198, 16, 110, 40, 122, -20, 0, 130, 136, 154)
	_poses["kick_sweep"] = SkeletonRig.Pose.make(3, 10.0, 136, 152, 2, 42, 58, 92, -36, 48, 82, 86, 104)
	_poses["kick_air"] = SkeletonRig.Pose.make(4, -2, 204, 190, 20, 120, 40, 130, -45, -18, 108, 102, 150)

func reset_for_fight() -> void:
	max_hp = GameState.get_player_max_hp()
	hp = max_hp
	max_stamina = GameState.get_player_max_stamina()
	stamina = max_stamina
	stamina_regen_delay = 0
	ex_meter = 0.0
	active_slot = 0
	current_weapon = GameState.equipped_weapons[0] if GameState.equipped_weapons.size() > 0 else "gauntlets"
	if current_weapon == "":
		current_weapon = "gauntlets"
	position = Vector2(290.0, FLOOR_Y)
	velocity = Vector2.ZERO
	facing = 1
	on_ground = true
	air_dash_used = false
	state = State.IDLE
	state_frame = 0
	hit_flash_frames = 0
	invuln_frames = 0
	parry_cooldown = 0
	combo_step = 0
	combo_reset_timer = 0
	hit_recoil = 0.0
	knockdown_bounced = false
	active_attack = null
	attack_hit_landed = false
	attack_emitted_this_swing = false
	_buffer_action = ""
	_buffer_frames = 0
	_afterimages.clear()
	_slash_arc_timer = 0.0
	_current_pose = _poses["idle"]
	_joints = SkeletonRig.evaluate(_current_pose, SCALE_H, facing, _get_weapon_len(), 0.0, "")
	_scarf_pts.clear()
	_sash_pts.clear()
	_slash_ribbons.clear()
	_second_wind_used = false
	_squash = 0.0
	_prev_on_ground = true
	for i: int in range(6):
		_scarf_pts.append(Vector2(-float(i) * 4.5, -34.0))
		_sash_pts.append(Vector2(-float(i) * 3.8, -16.0))
	queue_redraw()

func _get_weapon_len() -> float:
	var reach: float = GameState.get_player_reach_mult()
	match current_weapon:
		"greatsword": return 34.0 * reach
		"spear": return 44.0 * reach
		"warhammer": return 32.0 * reach
		"scythes": return 26.0 * reach
		"chakram": return 30.0 * reach
		_: return 10.0 * reach

func get_current_enchant() -> String:
	return GameState.get_weapon_enchant(current_weapon)

func get_hurtboxes() -> Dictionary:
	return SkeletonRig.get_hurtboxes(_joints, position, SCALE_H)

func get_hurtbox() -> Rect2:
	var hb: Dictionary = get_hurtboxes()
	var h: Rect2 = hb["head"] as Rect2
	var t: Rect2 = hb["torso"] as Rect2
	var l: Rect2 = hb["legs"] as Rect2
	return h.merge(t).merge(l)

func is_invulnerable() -> bool:
	if invuln_frames > 0:
		return true
	if (state == State.ROLL_FWD or state == State.ROLL_BACK) and state_frame >= 1 and state_frame <= _roll_iframe_end:
		return true
	if state == State.DASH and state_frame >= 1 and state_frame <= 7:
		return true
	if state == State.ATTACK and active_attack != null and active_attack.is_ex:
		return true
	if state == State.KNOCKDOWN:
		return true
	return false

func is_parry_active() -> bool:
	return state == State.PARRY_ACTIVE

func is_auto_blocking_high() -> bool:
	return state == State.IDLE

func is_auto_blocking_low() -> bool:
	return state == State.CROUCH

func is_blocking() -> bool:
	return state == State.IDLE or state == State.CROUCH

func queue_buffered_action(action_name: String) -> void:
	if state == State.DEAD or not input_enabled:
		return
	_buffer_action = action_name
	_buffer_frames = 7

func trigger_double_tap_dash(dir_x: int) -> void:
	if state == State.DEAD or not input_enabled:
		return
	if on_ground and stamina >= 12.0 and (state == State.IDLE or state == State.WALK):
		_start_dash(dir_x)
	elif not on_ground and GameState.has_move("air_dash") and not air_dash_used and stamina >= 14.0:
		_start_air_dash(dir_x)

func _poll_dir_vec() -> Vector2:
	if not input_enabled:
		return Vector2.ZERO
	var v: Vector2 = Vector2.ZERO
	if Input.is_action_pressed("move_left"):
		v.x -= 1.0
	if Input.is_action_pressed("move_right"):
		v.x += 1.0
	if Input.is_action_pressed("jump"):
		v.y -= 1.0
	if Input.is_action_pressed("dodge_roll") and Input.is_action_pressed("move_left"):
		v.y = 1.0
		v.x = -1.0
	elif Input.is_action_pressed("dodge_roll") and Input.is_action_pressed("move_right"):
		v.y = 1.0
		v.x = 1.0
	elif Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S):
		v.y = 1.0
	if touch_dir_vec.length_squared() > 0.05:
		return touch_dir_vec
	return v

func _capture_keyboard_inputs() -> void:
	if not input_enabled:
		return
	if Input.is_action_just_pressed("move_right"):
		if _last_tap_dir == 1 and _last_tap_timer > 0.0:
			trigger_double_tap_dash(1)
			_last_tap_dir = 0
		else:
			_last_tap_dir = 1
			_last_tap_timer = 0.24
	elif Input.is_action_just_pressed("move_left"):
		if _last_tap_dir == -1 and _last_tap_timer > 0.0:
			trigger_double_tap_dash(-1)
			_last_tap_dir = 0
		else:
			_last_tap_dir = -1
			_last_tap_timer = 0.24

	if Input.is_action_just_pressed("special_ex"):
		queue_buffered_action("ex")
	elif Input.is_action_just_pressed("parry_block"):
		queue_buffered_action("parry")
	elif Input.is_action_just_pressed("attack_heavy"):
		queue_buffered_action("kick")
	elif Input.is_action_just_pressed("attack_light"):
		queue_buffered_action("weapon")
	elif Input.is_action_just_pressed("swap_weapon"):
		queue_buffered_action("swap")
	elif Input.is_key_pressed(KEY_SHIFT) and (state == State.IDLE or state == State.WALK or state == State.CROUCH):
		queue_buffered_action("roll")

func step_tick(dt: float, boss_x: float, boss_can_be_thrown: bool = false) -> void:
	_anim_time += dt
	if hit_flash_frames > 0:
		hit_flash_frames -= 1
	if invuln_frames > 0:
		invuln_frames -= 1
	if parry_cooldown > 0:
		parry_cooldown -= 1
	if _last_tap_timer > 0.0:
		_last_tap_timer = maxf(0.0, _last_tap_timer - dt)
	if combo_reset_timer > 0:
		combo_reset_timer -= 1
		if combo_reset_timer == 0:
			combo_step = 0
	if _slash_arc_timer > 0.0:
		_slash_arc_timer = maxf(0.0, _slash_arc_timer - dt)
	if _roll_fatigue_timer > 0.0:
		_roll_fatigue_timer = maxf(0.0, _roll_fatigue_timer - dt)
		if _roll_fatigue_timer == 0.0:
			_roll_chain_count = 0
	hit_recoil = maxf(0.0, hit_recoil - dt * 6.0)

	_capture_keyboard_inputs()

	if _buffer_frames > 0:
		_buffer_frames -= 1
		if _buffer_frames == 0:
			_buffer_action = ""

	# Stamina regeneration
	if stamina_regen_delay > 0:
		stamina_regen_delay -= 1
	elif state != State.ATTACK and state != State.ROLL_FWD and state != State.ROLL_BACK and state != State.DEAD:
		stamina = minf(max_stamina, stamina + GameState.get_player_stamina_regen() * dt)

	var dir: Vector2 = _poll_dir_vec()
	var rel_x: float = dir.x * float(facing) # +1 = toward boss, -1 = away from boss
	state_frame += 1

	var target_pose: SkeletonRig.Pose = _poses["idle"]
	var blend_speed: float = 0.34

	match state:
		State.IDLE, State.WALK, State.CROUCH:
			facing = 1 if boss_x >= position.x else -1
			rel_x = dir.x * float(facing)
			if _try_consume_buffer(dir, rel_x, boss_x, boss_can_be_thrown):
				pass
			elif dir.y < -0.55:
				# SF2 Up / Frontflip / Backflip!
				_start_jump_or_flip(rel_x)
			elif dir.y > 0.55:
				# Stick down ONLY crouches — rolling uses the dedicated ROLL button!
				state = State.CROUCH
				velocity.x = lerpf(velocity.x, 0.0, 0.42)
				target_pose = _poses["crouch"]
			elif absf(dir.x) > 0.3:
				state = State.WALK
				velocity.x = lerpf(velocity.x, signf(dir.x) * WALK_SPEED, 0.34)
				target_pose = _poses["walk_a"] if (int(_anim_time * 9.0) % 2 == 0) else _poses["walk_b"]
			else:
				state = State.IDLE
				velocity.x = lerpf(velocity.x, 0.0, 0.44)
				var breathe: float = sin(_anim_time * 4.5) * 0.06
				target_pose = SkeletonRig.lerp_pose(_poses["idle"], _poses["guard_mid"], 0.35 + breathe)
		State.JUMP, State.FRONTFLIP, State.BACKFLIP:
			if _buffer_action == "weapon" or _buffer_action == "kick":
				_try_consume_buffer(dir, rel_x, boss_x, false)
			elif _buffer_action == "roll" and GameState.has_move("air_dash") and not air_dash_used and stamina >= 14.0:
				_buffer_action = ""
				_buffer_frames = 0
				_start_air_dash(1 if rel_x >= 0.0 else -1)
			if state == State.FRONTFLIP or state == State.BACKFLIP:
				target_pose = _poses["flip"]
				blend_speed = 0.45
				if state_frame % 3 == 0:
					_spawn_afterimage(Color(0.55, 0.88, 1.0, 0.38))
			else:
				target_pose = _poses["jump"]
		State.ROLL_FWD, State.ROLL_BACK:
			target_pose = _poses["roll"]
			blend_speed = 0.50
			if state_frame == 1:
				player_sand_event.emit(position.x, 18.0, 72.0, 95.0, -1)
			if state_frame % 3 == 0:
				_spawn_afterimage(Color(0.45, 0.88, 1.0, 0.45))
			if GameState.has_move("dash_strike") and state_frame >= 4 and state_frame <= 14:
				if _buffer_action == "weapon":
					_buffer_action = ""
					_buffer_frames = 0
					var sid: String = "gauntlet_super" if current_weapon == "gauntlets" else "sword_super"
					_start_attack(sid, boss_x)
			if state_frame >= 16:
				state = State.IDLE if on_ground else State.JUMP
				state_frame = 0
				velocity.x *= 0.42
		State.DASH:
			target_pose = _poses["walk_a"]
			if state_frame % 2 == 0:
				_spawn_afterimage(Color(1.0, 0.82, 0.40, 0.42))
			if _buffer_action == "weapon":
				_buffer_action = ""
				_buffer_frames = 0
				var sup_id: String = "gauntlet_super" if current_weapon == "gauntlets" else "sword_super"
				_start_attack(sup_id, boss_x)
			elif _buffer_action == "kick":
				_buffer_action = ""
				_buffer_frames = 0
				_start_attack("kick_fwd", boss_x)
			if state_frame >= 10:
				state = State.IDLE
				state_frame = 0
				velocity.x *= 0.45
		State.ATTACK, State.THROW:
			if active_attack == null:
				state = State.IDLE
				state_frame = 0
			else:
				var end_s: int = active_attack.startup
				var end_a: int = end_s + active_attack.active
				if state_frame < end_s:
					target_pose = _poses.get(active_attack.pose_windup, _poses["idle"]) as SkeletonRig.Pose
					blend_speed = 0.45
				elif state_frame <= end_a:
					target_pose = _poses.get(active_attack.pose_strike, _poses["idle"]) as SkeletonRig.Pose
					blend_speed = 0.78
					if state_frame == end_s:
						velocity.x = float(facing) * active_attack.lunge_x
						_trigger_slash_arc(active_attack)
						var sfx: String = "hit_cleave" if active_attack.weapon == "greatsword" and active_attack.is_heavy else "dodge_whoosh"
						player_sfx.emit(sfx, -5.0, 1.18 if active_attack.is_kick else (1.12 if active_attack.weapon == "gauntlets" else 0.76))
				else:
					target_pose = _poses.get(active_attack.pose_follow, _poses["idle"]) as SkeletonRig.Pose
					blend_speed = 0.34

				# Evaluate joints NOW so swept weapon/foot bone hitbox is frame-exact!
				_current_pose = SkeletonRig.lerp_pose(_current_pose, target_pose, blend_speed)
				_joints = SkeletonRig.evaluate(_current_pose, SCALE_H, facing, _get_weapon_len(), hit_recoil, recoil_zone)

				if state_frame >= end_s and state_frame <= end_a and not attack_emitted_this_swing:
					attack_emitted_this_swing = true
					var seg: Dictionary = SkeletonRig.get_strike_segment(_joints, position, active_attack.limb, SCALE_H)
					player_strike_segment.emit(seg["a"] as Vector2, seg["b"] as Vector2, float(seg["radius"]), active_attack, current_weapon, get_current_enchant())

				if active_attack.is_ex and state_frame % 2 == 0:
					_spawn_afterimage(Color(1.0, 0.72, 0.20, 0.62))

				if attack_hit_landed and state_frame >= end_s + 1 and _buffer_action != "":
					_try_cancel_attack(boss_x)

				velocity.x = lerpf(velocity.x, 0.0, 0.22)
				if active_attack != null and state_frame >= active_attack.total_frames():
					active_attack = null
					state = State.IDLE if on_ground else State.JUMP
					state_frame = 0
		State.PARRY_ACTIVE:
			target_pose = _poses["parry"]
			blend_speed = 0.75
			velocity.x = lerpf(velocity.x, 0.0, 0.45)
			if state_frame >= GameState.get_parry_window_frames():
				state = State.IDLE if on_ground else State.JUMP
				state_frame = 0
		State.HURT:
			target_pose = _poses["hurt_head"] if recoil_zone == "head" else _poses["hurt_body"]
			blend_speed = 0.55
			velocity.x = lerpf(velocity.x, 0.0, 0.16)
			if state_frame >= 14:
				state = State.IDLE if on_ground else State.JUMP
				state_frame = 0
		State.KNOCKDOWN:
			target_pose = _poses["knockdown"]
			blend_speed = 0.42
			velocity.x = lerpf(velocity.x, 0.0, 0.10)
			if on_ground and not knockdown_bounced:
				knockdown_bounced = true
				player_sand_event.emit(position.x, 26.0, 115.0, 120.0, -1)
			if state_frame >= 38:
				state = State.IDLE
				state_frame = 0
				invuln_frames = 14
		State.DEAD:
			target_pose = _poses["knockdown"]
			velocity.x = lerpf(velocity.x, 0.0, 0.08)

	# Gravity & arena bounds
	velocity.y += GRAVITY * dt
	position += velocity * dt
	position.x = clampf(position.x, LEFT_X, RIGHT_X)

	if position.y >= FLOOR_Y:
		var was_air: bool = not on_ground
		position.y = FLOOR_Y
		velocity.y = 0.0
		on_ground = true
		air_dash_used = false
		if was_air:
			player_sand_event.emit(position.x, 16.0, 68.0, 82.0, -1)
			if state == State.JUMP or state == State.FRONTFLIP or state == State.BACKFLIP:
				state = State.IDLE
				state_frame = 0
	else:
		on_ground = false

	# Pose & live joint update
	if state != State.ATTACK and state != State.THROW:
		_current_pose = SkeletonRig.lerp_pose(_current_pose, target_pose, blend_speed)
		_joints = SkeletonRig.evaluate(_current_pose, SCALE_H, facing, _get_weapon_len(), hit_recoil, recoil_zone)

	_update_scarf(dt)
	_update_afterimages(dt)
	queue_redraw()

func _start_jump_or_flip(rel_x: float) -> void:
	velocity.y = JUMP_VEL
	on_ground = false
	state_frame = 0
	if rel_x > 0.35:
		velocity.x = float(facing) * FLIP_VEL_X
		state = State.FRONTFLIP
	elif rel_x < -0.35:
		velocity.x = -float(facing) * FLIP_VEL_X * 0.92
		state = State.BACKFLIP
	else:
		velocity.x = 0.0
		state = State.JUMP
	player_sand_event.emit(position.x, 12.0, 62.0, 68.0, -1)
	player_sfx.emit("jump_whoosh", -5.0, 1.0)
	player_interaction.emit()

func enforce_body_separation(boss_x: float, min_dist: float) -> void:
	if not on_ground or state == State.ROLL_FWD or state == State.ROLL_BACK or state == State.DASH or state == State.DEAD:
		return
	var dx: float = position.x - boss_x
	var adx: float = absf(dx)
	if adx < min_dist:
		var push_dir: float = -1.0 if dx <= 0.0 else 1.0
		if adx < 0.1:
			push_dir = -float(facing)
		position.x = clampf(boss_x + push_dir * min_dist, LEFT_X, RIGHT_X)

func _start_roll(rel_dir: int) -> void:
	var cost: float = 14.0 + float(_roll_chain_count) * 10.0
	if stamina < cost:
		return
	_consume_stamina(cost)
	_roll_iframe_end = maxi(6, (13 + GameState.get_roll_iframe_bonus()) - _roll_chain_count * 2)
	_roll_chain_count = mini(4, _roll_chain_count + 1)
	_roll_fatigue_timer = 1.2
	state = State.ROLL_FWD if rel_dir >= 0 else State.ROLL_BACK
	state_frame = 0
	velocity.x = float(facing * rel_dir) * ROLL_SPEED
	player_sfx.emit("dodge_whoosh", -2.0, 1.05)
	player_interaction.emit()

func _start_dash(world_dir_x: int) -> void:
	_consume_stamina(12.0)
	state = State.DASH
	state_frame = 0
	velocity.x = float(world_dir_x) * DASH_SPEED
	player_sand_event.emit(position.x, 16.0, 72.0, 95.0, -1)
	player_sfx.emit("dodge_whoosh", -2.0, 1.24)
	player_interaction.emit()

func _start_air_dash(rel_dir: int) -> void:
	_consume_stamina(14.0)
	air_dash_used = true
	state = State.DASH
	state_frame = 0
	velocity = Vector2(float(facing * rel_dir) * 305.0, -25.0)
	player_sfx.emit("dodge_whoosh", -1.0, 1.35)

func _try_consume_buffer(dir: Vector2, rel_x: float, boss_x: float, boss_can_be_thrown: bool) -> bool:
	if _buffer_action == "":
		return false
	var act: String = _buffer_action
	_buffer_action = ""
	_buffer_frames = 0

	match act:
		"swap":
			return swap_weapon()
		"ex":
			if GameState.has_move("shatter_finisher") and ex_meter >= 100.0:
				ex_meter = 0.0
				_start_attack(FrameData.weapon_prefix(current_weapon) + "_ex", boss_x)
				return true
		"parry":
			if on_ground and parry_cooldown <= 0:
				facing = 1 if boss_x >= position.x else -1
				state = State.PARRY_ACTIVE
				state_frame = 0
				parry_cooldown = 10
				player_sfx.emit("weapon_swap", -8.0, 1.36)
				player_interaction.emit()
				return true
		"roll":
			if on_ground:
				var r_dir: int = 1 if rel_x > 0.2 else (-1 if rel_x < -0.2 else (-1 if absf(boss_x - position.x) < 60.0 else 1))
				_start_roll(r_dir)
				return true
		"weapon":
			player_interaction.emit()
			var w_prefix: String = FrameData.weapon_prefix(current_weapon)
			if not on_ground:
				_start_attack(w_prefix + "_air", boss_x)
				return true
			if rel_x > 0.45 and absf(boss_x - position.x) <= 58.0 and boss_can_be_thrown:
				player_throw_attempt.emit(position, facing)
				_start_attack("throw_slam", boss_x)
				state = State.THROW
				return true
			if dir.y < -0.45:
				_start_attack(w_prefix + "_up", boss_x)
			elif dir.y > 0.45:
				_start_attack(w_prefix + "_down", boss_x)
			elif rel_x > 0.45:
				_start_attack(w_prefix + "_fwd", boss_x)
			elif rel_x < -0.45:
				_start_attack(w_prefix + "_back", boss_x)
			else:
				_start_attack(_next_light_id(), boss_x)
			return true
		"kick":
			player_interaction.emit()
			if not on_ground:
				_start_attack("kick_air", boss_x)
				return true
			if dir.y < -0.45:
				_start_attack("kick_up", boss_x)
			elif dir.y > 0.45:
				_start_attack("kick_down", boss_x)
			elif rel_x > 0.45:
				_start_attack("kick_fwd", boss_x)
			elif rel_x < -0.45:
				_start_attack("kick_back", boss_x)
			else:
				_start_attack("kick_n", boss_x)
			return true
	return false

func _try_cancel_attack(boss_x: float) -> void:
	if active_attack == null:
		return
	var act: String = _buffer_action
	if act == "swap":
		_buffer_action = ""
		_buffer_frames = 0
		if swap_weapon():
			active_attack = null
			state = State.IDLE if on_ground else State.JUMP
			state_frame = 0
		return
	if act == "ex" and GameState.has_move("shatter_finisher") and ex_meter >= 100.0:
		_buffer_action = ""
		_buffer_frames = 0
		ex_meter = 0.0
		_start_attack(FrameData.weapon_prefix(current_weapon) + "_ex", boss_x)
		return
	if act == "weapon" and (GameState.has_move("cancel_chains") or active_attack.is_ex or active_attack.id.contains("_l")):
		var next_id: String = _next_light_id()
		_buffer_action = ""
		_buffer_frames = 0
		_start_attack(next_id, boss_x)

func _next_light_id() -> String:
	combo_reset_timer = 40
	var max_hits: int = GameState.get_combo_max_hits()
	var pref: String = FrameData.weapon_prefix(current_weapon)
	combo_step = (combo_step % max_hits) + 1
	return "%s_l%d" % [pref, combo_step]

func _start_attack(attack_id: String, boss_x: float) -> void:
	var sw: float = GameState.get_player_swiftness_mult()
	var spec: FrameData.AttackSpec = FrameData.get_attack(attack_id, sw)
	if not spec.is_ex and stamina < maxf(3.0, spec.stamina_cost * 0.45):
		return
	if not spec.is_ex:
		_consume_stamina(spec.stamina_cost)
	facing = 1 if boss_x >= position.x else -1
	active_attack = spec
	attack_hit_landed = false
	attack_emitted_this_swing = false
	state = State.ATTACK
	state_frame = 0
	if sw >= 1.25:
		_spawn_afterimage(Color(_get_enchant_color(get_current_enchant()).r, _get_enchant_color(get_current_enchant()).g, _get_enchant_color(get_current_enchant()).b, 0.34))
	if spec.is_ex:
		invuln_frames = 24
		player_sfx.emit("boss_phase2_roar", -6.0, 1.45)

func swap_weapon() -> bool:
	if GameState.equipped_weapons.size() < 2:
		return false
	var other_slot: int = 1 - active_slot
	var w: String = GameState.equipped_weapons[other_slot]
	if w == "":
		return false
	active_slot = other_slot
	current_weapon = w
	combo_step = 0
	player_sfx.emit("weapon_swap", -1.0, 1.0)
	player_weapon_swapped.emit(current_weapon, get_current_enchant())
	_spawn_afterimage(Color(1.0, 0.85, 0.45, 0.45))
	return true

func on_attack_connected(spec: FrameData.AttackSpec) -> void:
	attack_hit_landed = true
	if not spec.is_ex:
		ex_meter = minf(100.0, ex_meter + spec.ex_gain)

func on_perfect_parry() -> void:
	stamina = minf(max_stamina, stamina + 35.0)
	ex_meter = minf(100.0, ex_meter + 28.0)
	invuln_frames = 20
	state = State.IDLE
	state_frame = 0
	parry_cooldown = 0
	_spawn_afterimage(Color(1.0, 0.90, 0.35, 0.72))

func on_blocked_hit(stamina_drain: float, chip_dmg: float, knock_dir: float) -> void:
	_consume_stamina(stamina_drain)
	hp = maxf(1.0, hp - chip_dmg)
	velocity.x = knock_dir * 85.0
	hit_flash_frames = 3
	hit_recoil = 0.35
	recoil_zone = "torso"
	player_sfx.emit("block_thud", 0.0, 1.0)

func take_damage(amount: float, knock_vec: Vector2, hit_zone: String = "torso", knockdown: bool = false) -> bool:
	if state == State.DEAD:
		return false
	var red_dmg: float = amount * GameState.get_damage_reduction_mult()
	hp = maxf(0.0, hp - red_dmg)
	hit_flash_frames = 7
	hit_recoil = 1.0 if hit_zone == "head" else 0.7
	recoil_zone = hit_zone
	velocity = knock_vec
	active_attack = null
	if hp <= 0.0:
		if GameState.has_move("second_wind") and not _second_wind_used:
			_second_wind_used = true
			hp = max_hp * 0.35
			invuln_frames = 45
			player_sfx.emit("aura_rank_up", 2.0, 1.0)
			_spawn_afterimage(Color(1.0, 0.90, 0.40, 0.85))
			return false
		state = State.DEAD
		state_frame = 0
		player_sfx.emit("player_shatter", 2.0, 1.0)
		player_died.emit()
		return true
	if knockdown:
		state = State.KNOCKDOWN
		state_frame = 0
		knockdown_bounced = false
	else:
		state = State.HURT
		state_frame = 0
		invuln_frames = 22
	player_sfx.emit("player_hurt", 0.5, 1.0)
	return false

func _consume_stamina(amount: float) -> void:
	stamina = maxf(0.0, stamina - amount)
	stamina_regen_delay = 20

func _trigger_slash_arc(spec: FrameData.AttackSpec) -> void:
	_slash_arc_style = spec.arc_style
	_slash_arc_dir = facing
	_slash_arc_enchant = get_current_enchant()
	_slash_arc_timer = 0.20 if spec.is_finisher else (0.16 if spec.is_heavy else 0.12)
	var base_col: Color = _get_enchant_color(_slash_arc_enchant)
	if _slash_arc_enchant == "none":
		base_col = spec.slash_color
	_slash_ribbons.append({
		"dir": facing,
		"style": spec.arc_style,
		"color": base_col,
		"width": spec.ribbon_width,
		"radius": (42.0 if spec.is_ex else (34.0 if spec.is_heavy else 26.0)) * GameState.get_player_reach_mult(),
		"arc_rad": deg_to_rad(spec.ribbon_arc_deg),
		"life": _slash_arc_timer,
		"max_life": _slash_arc_timer,
	})
	var sw: float = GameState.get_player_swiftness_mult()
	if spec.weapon == "scythes":
		player_sfx.emit("slash_scythe", -2.0, clampf(0.92 + (sw - 1.0) * 0.45, 0.8, 1.6))
	elif spec.weapon == "spear":
		player_sfx.emit("slash_spear", -2.0, clampf(0.95 + (sw - 1.0) * 0.40, 0.8, 1.6))
	elif spec.weapon == "warhammer":
		player_sfx.emit("hammer_quake", -1.0, clampf(0.90 + (sw - 1.0) * 0.25, 0.75, 1.3))
	elif spec.weapon == "chakram":
		player_sfx.emit("chakram_whir", -2.0, clampf(0.95 + (sw - 1.0) * 0.45, 0.8, 1.6))

func _spawn_afterimage(col: Color) -> void:
	_afterimages.append({
		"pos": position,
		"color": col,
		"life": 0.16,
		"max_life": 0.16,
	})

func _update_afterimages(dt: float) -> void:
	for i: int in range(_afterimages.size() - 1, -1, -1):
		var a: Dictionary = _afterimages[i]
		var life: float = float(a["life"]) - dt
		if life <= 0.0:
			_afterimages.remove_at(i)
		else:
			a["life"] = life

func _update_scarf(dt: float) -> void:
	if _scarf_pts.is_empty() or _joints.is_empty():
		return
	var neck_p: Vector2 = _joints["neck"] as Vector2
	_scarf_pts[0] = neck_p + Vector2(-float(facing) * 2.5, 0.0)
	for i: int in range(1, _scarf_pts.size()):
		var target: Vector2 = _scarf_pts[i - 1] + Vector2(
			-float(facing) * 3.8 - velocity.x * 0.012,
			1.1 + sin(_anim_time * 9.0 + float(i) * 1.1) * 1.2 - velocity.y * 0.008
		)
		_scarf_pts[i] = _scarf_pts[i].lerp(target, clampf(dt * 24.0, 0.0, 1.0))
	if _sash_pts.size() >= 2:
		var hip_p: Vector2 = _joints["hip"] as Vector2
		_sash_pts[0] = hip_p + Vector2(-float(facing) * 2.0, 0.0)
		for i: int in range(1, _sash_pts.size()):
			var stgt: Vector2 = _sash_pts[i - 1] + Vector2(
				-float(facing) * 3.2 - velocity.x * 0.015,
				1.8 + cos(_anim_time * 7.5 + float(i) * 0.9) * 1.3
			)
			_sash_pts[i] = _sash_pts[i].lerp(stgt, clampf(dt * 20.0, 0.0, 1.0))
	for i: int in range(_slash_ribbons.size() - 1, -1, -1):
		var sr: Dictionary = _slash_ribbons[i]
		sr["life"] = float(sr["life"]) - dt
		if float(sr["life"]) <= 0.0:
			_slash_ribbons.remove_at(i)
	if on_ground and not _prev_on_ground:
		_squash = 0.28
	_prev_on_ground = on_ground
	_squash = maxf(0.0, _squash - dt * 2.8)

func _get_enchant_color(enchant_id: String) -> Color:
	if enchant_id == "pyre":
		return Color(1.0, 0.48, 0.14)
	if enchant_id == "cryo":
		return Color(0.32, 0.90, 1.0)
	if enchant_id == "volt":
		return Color(0.68, 0.44, 1.0)
	if enchant_id == "venom":
		return Color(0.34, 0.92, 0.48)
	return Color(0.95, 0.86, 0.68)

func _draw() -> void:
	if _joints.is_empty():
		return
	# Afterimages
	for a: Dictionary in _afterimages:
		var offset: Vector2 = (a["pos"] as Vector2) - position
		var alpha: float = clampf(float(a["life"]) / float(a["max_life"]), 0.0, 1.0)
		var c: Color = a["color"]
		c.a *= alpha
		draw_rect(Rect2(offset.x - 6.0, offset.y - 38.0, 12.0, 32.0), c)

	# Flowing dual SF2 cloth (headband scarf + waist sash)
	var scarf_col: Color = Color(0.88, 0.22, 0.20) if hit_flash_frames == 0 else Color.WHITE
	for i: int in range(_scarf_pts.size() - 1):
		draw_line(_scarf_pts[i], _scarf_pts[i + 1], scarf_col, maxf(1.4, 4.2 - float(i) * 0.55))
	var sash_col: Color = (_get_enchant_color(get_current_enchant()) if GameState.get_fighter_evolution_tier() >= 2 else Color(0.68, 0.18, 0.18)) if hit_flash_frames == 0 else Color.WHITE
	for i: int in range(_sash_pts.size() - 1):
		draw_line(_sash_pts[i], _sash_pts[i + 1], sash_col, maxf(1.2, 3.0 - float(i) * 0.40))

	SkeletonRig.draw_fighter_rig(self, _joints, {
		"scale_h": SCALE_H,
		"facing": facing,
		"flash": hit_flash_frames > 0,
		"is_boss": false,
		"weapon_id": current_weapon,
		"enchant_color": _get_enchant_color(get_current_enchant()),
		"evolution_tier": GameState.get_fighter_evolution_tier(),
		"anim_time": _anim_time,
	})

	# Parry aura
	if state == State.PARRY_ACTIVE:
		draw_arc(Vector2(float(facing) * 12.0, -24.0), 17.0, -1.2, 1.2, 14, Color(1.0, 0.88, 0.28, 0.95), 2.8)
		draw_circle(Vector2(float(facing) * 14.0, -24.0), 3.2, Color(1.0, 0.96, 0.72, 0.95))

	# Multi-pass tapered crescent slash ribbons with white razor cores & tip embers!
	for sr: Dictionary in _slash_ribbons:
		var af: float = clampf(float(sr["life"]) / maxf(0.01, float(sr["max_life"])), 0.0, 1.0)
		var sc: Color = sr["color"]
		var sd: float = float(sr["dir"])
		var rad: float = float(sr["radius"])
		var w: float = float(sr["width"])
		var arc_r: float = float(sr["arc_rad"])
		var center: Vector2 = Vector2(sd * 9.0, -23.0)
		var st_s: String = String(sr["style"])
		if st_s == "jab":
			var end_pt: Vector2 = center + Vector2(sd * (rad + 14.0), -2.0)
			draw_line(center, end_pt, Color(sc.r, sc.g, sc.b, 0.45 * af), w * 1.4 * af)
			draw_line(center + Vector2(sd * 4.0, 0.0), end_pt, Color(1.0, 1.0, 0.96, 0.92 * af), maxf(1.5, w * 0.42 * af))
		else:
			var mid_a: float = (-0.2 if sd > 0.0 else PI + 0.2)
			if st_s == "slash_up" or st_s == "uppercut" or st_s == "kick_high":
				mid_a = (-0.75 if sd > 0.0 else PI + 0.75)
			elif st_s == "low":
				mid_a = (0.35 if sd > 0.0 else PI - 0.35)
			var a0: float = mid_a - arc_r * 0.5
			var a1: float = mid_a + arc_r * 0.5
			draw_arc(center, rad, a0, a1, 18, Color(sc.r, sc.g, sc.b, 0.36 * af), w * 1.45 * af)
			draw_arc(center, rad + 1.5, a0, a1, 18, Color(sc.r, sc.g, sc.b, 0.85 * af), w * 0.78 * af)
			draw_arc(center, rad + 2.8, a0 + 0.12, a1 - 0.12, 16, Color(1.0, 1.0, 0.96, 0.95 * af), maxf(1.4, w * 0.28 * af))
			var tip_p: Vector2 = center + Vector2(cos(a1), sin(a1)) * (rad + 2.0)
			draw_circle(tip_p, 2.6 * af + 0.6, Color(1.0, 0.96, 0.80, af))

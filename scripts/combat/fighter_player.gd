class_name FighterPlayer
extends Node2D

signal player_attack_hitbox(rect: Rect2, spec: FrameData.AttackSpec, weapon_id: String, enchant_id: String, hit_origin: Vector2)
signal player_sand_event(world_x: float, radius: float, impulse: float, spread_vx: float, convert_mat: int)
signal player_sfx(sfx_name: String, volume_db: float, pitch_scale: float)
signal player_weapon_swapped(new_weapon_id: String, enchant_id: String)
signal player_died()
signal player_jumped()
signal player_dodged_feedback(world_pos: Vector2)

const GRAVITY: float = 980.0
const JUMP_VEL: float = -345.0
const DOUBLE_JUMP_VEL: float = -305.0
const MOVE_SPEED: float = 178.0
const ROLL_SPEED: float = 285.0
const AIR_DASH_SPEED: float = 310.0
const FLOOR_Y: float = 232.0
const LEFT_X: float = 34.0
const RIGHT_X: float = 446.0

enum State {
	IDLE,
	RUN,
	AIR,
	ROLL,
	AIR_DASH,
	ATTACK,
	PARRY_ACTIVE,
	BLOCK,
	HURT,
	DEAD,
}

var state: State = State.IDLE
var velocity: Vector2 = Vector2.ZERO
var facing: int = 1
var on_ground: bool = true
var jumps_left: int = 2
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

var active_attack: FrameData.AttackSpec = null
var attack_hit_landed: bool = false
var attack_emitted_this_swing: bool = false

# 6-frame input buffer
var _buffer_action: String = ""
var _buffer_frames: int = 0

# External touch state injected each tick by MainArena
var touch_move_axis: float = 0.0
var touch_hold_block: bool = false
var input_enabled: bool = true

# Visual polish: scarf ribbon, afterimages, slash smear, breathing
var _scarf_pts: Array[Vector2] = []
var _afterimages: Array[Dictionary] = []
var _anim_time: float = 0.0
var _slash_arc_timer: float = 0.0
var _slash_arc_style: String = ""
var _slash_arc_dir: int = 1
var _slash_arc_enchant: String = "none"

func _ready() -> void:
	reset_for_fight()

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
	position = Vector2(140.0, FLOOR_Y)
	velocity = Vector2.ZERO
	facing = 1
	on_ground = true
	jumps_left = 2
	air_dash_used = false
	state = State.IDLE
	state_frame = 0
	hit_flash_frames = 0
	invuln_frames = 0
	parry_cooldown = 0
	combo_step = 0
	combo_reset_timer = 0
	active_attack = null
	attack_hit_landed = false
	attack_emitted_this_swing = false
	_buffer_action = ""
	_buffer_frames = 0
	_afterimages.clear()
	_slash_arc_timer = 0.0
	_scarf_pts.clear()
	for i: int in range(6):
		_scarf_pts.append(Vector2(-float(i) * 4.5, -24.0))
	queue_redraw()

func get_current_enchant() -> String:
	return GameState.get_weapon_enchant(current_weapon)

func get_hurtbox() -> Rect2:
	return Rect2(position.x - 9.0, position.y - 34.0, 18.0, 34.0)

func is_invulnerable() -> bool:
	if invuln_frames > 0:
		return true
	if state == State.ROLL and state_frame >= 1 and state_frame <= 12:
		return true
	if state == State.AIR_DASH and state_frame >= 1 and state_frame <= 9:
		return true
	if state == State.ATTACK and active_attack != null and active_attack.is_ex:
		return true
	return false

func is_parry_active() -> bool:
	return state == State.PARRY_ACTIVE

func is_blocking() -> bool:
	return state == State.BLOCK

func queue_buffered_action(action_name: String) -> void:
	if state == State.DEAD or not input_enabled:
		return
	_buffer_action = action_name
	_buffer_frames = 6

func _poll_move_axis() -> float:
	if not input_enabled:
		return 0.0
	var kb: float = 0.0
	if Input.is_action_pressed("move_left"):
		kb -= 1.0
	if Input.is_action_pressed("move_right"):
		kb += 1.0
	if absf(touch_move_axis) > 0.1:
		return clampf(touch_move_axis, -1.0, 1.0)
	return kb

func _is_holding_block() -> bool:
	if not input_enabled:
		return false
	return Input.is_action_pressed("parry_block") or touch_hold_block

func _capture_keyboard_just_pressed() -> void:
	if not input_enabled:
		return
	if Input.is_action_just_pressed("special_ex"):
		queue_buffered_action("ex")
	elif Input.is_action_just_pressed("parry_block"):
		queue_buffered_action("parry")
	elif Input.is_action_just_pressed("dodge_roll"):
		queue_buffered_action("roll")
	elif Input.is_action_just_pressed("attack_heavy"):
		queue_buffered_action("heavy")
	elif Input.is_action_just_pressed("attack_light"):
		queue_buffered_action("light")
	elif Input.is_action_just_pressed("jump"):
		queue_buffered_action("jump")
	elif Input.is_action_just_pressed("swap_weapon"):
		queue_buffered_action("swap")

func step_tick(dt: float, boss_x: float) -> void:
	_anim_time += dt
	if hit_flash_frames > 0:
		hit_flash_frames -= 1
	if invuln_frames > 0:
		invuln_frames -= 1
	if parry_cooldown > 0:
		parry_cooldown -= 1
	if combo_reset_timer > 0:
		combo_reset_timer -= 1
		if combo_reset_timer == 0:
			combo_step = 0
	if _slash_arc_timer > 0.0:
		_slash_arc_timer = maxf(0.0, _slash_arc_timer - dt)

	_capture_keyboard_just_pressed()

	if _buffer_frames > 0:
		_buffer_frames -= 1
		if _buffer_frames == 0:
			_buffer_action = ""

	# Stamina regeneration
	if stamina_regen_delay > 0:
		stamina_regen_delay -= 1
	elif state != State.ATTACK and state != State.ROLL and state != State.BLOCK and state != State.DEAD:
		stamina = minf(max_stamina, stamina + GameState.get_player_stamina_regen() * dt)

	var move_axis: float = _poll_move_axis()
	state_frame += 1

	match state:
		State.IDLE, State.RUN, State.AIR:
			if _try_consume_buffer(move_axis, boss_x):
				pass
			else:
				if absf(move_axis) > 0.1:
					facing = 1 if move_axis > 0.0 else -1
					velocity.x = lerpf(velocity.x, move_axis * MOVE_SPEED, 0.34 if on_ground else 0.18)
					if on_ground:
						state = State.RUN
				else:
					velocity.x = lerpf(velocity.x, 0.0, 0.38 if on_ground else 0.08)
					if on_ground:
						state = State.IDLE
		State.ROLL:
			if state_frame == 1:
				player_sand_event.emit(position.x, 18.0, 95.0, 125.0, -1)
			if state_frame % 3 == 0:
				_spawn_afterimage(Color(0.5, 0.88, 1.0, 0.48))
			if GameState.has_move("dash_strike") and state_frame >= 4 and state_frame <= 14:
				if _buffer_action == "light" or _buffer_action == "heavy":
					_buffer_action = ""
					_buffer_frames = 0
					var dash_id: String = "gauntlet_dash" if current_weapon == "gauntlets" else "sword_dash"
					_start_attack(dash_id, boss_x)
			if state_frame >= 16:
				state = State.IDLE if on_ground else State.AIR
				state_frame = 0
				velocity.x *= 0.45
		State.AIR_DASH:
			if state_frame % 2 == 0:
				_spawn_afterimage(Color(0.45, 0.92, 1.0, 0.55))
			velocity.y = 0.0
			if state_frame >= 11:
				state = State.AIR
				state_frame = 0
				velocity.x *= 0.55
		State.ATTACK:
			if active_attack == null:
				state = State.IDLE
				state_frame = 0
			else:
				var end_startup: int = active_attack.startup
				var end_active: int = end_startup + active_attack.active
				if state_frame == end_startup:
					velocity.x = float(facing) * active_attack.lunge_x
					_trigger_slash_arc(active_attack)
					var sfx: String = "hit_cleave" if active_attack.weapon == "greatsword" and active_attack.is_heavy else "dodge_whoosh"
					player_sfx.emit(sfx, -5.0, 1.15 if active_attack.weapon == "gauntlets" else 0.78)
				elif state_frame > end_startup and state_frame <= end_active and not attack_emitted_this_swing:
					attack_emitted_this_swing = true
					var box: Rect2 = Rect2(
						position.x + float(facing) * active_attack.hitbox_offset.x - active_attack.hitbox_size.x * 0.5,
						position.y + active_attack.hitbox_offset.y - active_attack.hitbox_size.y * 0.5,
						active_attack.hitbox_size.x,
						active_attack.hitbox_size.y
					)
					var origin: Vector2 = Vector2(position.x + float(facing) * 20.0, position.y - 18.0)
					player_attack_hitbox.emit(box, active_attack, current_weapon, get_current_enchant(), origin)
				if active_attack.is_ex and state_frame % 2 == 0:
					_spawn_afterimage(Color(1.0, 0.68, 0.2, 0.65))
				# Check cancel routes on hit
				if attack_hit_landed and state_frame >= end_startup + 1 and _buffer_action != "":
					if _try_cancel_attack(boss_x):
						pass
				velocity.x = lerpf(velocity.x, 0.0, 0.24)
				if state_frame >= active_attack.total_frames():
					active_attack = null
					state = State.IDLE if on_ground else State.AIR
					state_frame = 0
		State.PARRY_ACTIVE:
			velocity.x = lerpf(velocity.x, 0.0, 0.45)
			var win: int = GameState.get_parry_window_frames()
			if state_frame >= win:
				if _is_holding_block() and stamina > 4.0:
					state = State.BLOCK
					state_frame = 0
				else:
					state = State.IDLE if on_ground else State.AIR
					state_frame = 0
		State.BLOCK:
			velocity.x = lerpf(velocity.x, 0.0, 0.5)
			if not _is_holding_block() or stamina <= 2.0:
				state = State.IDLE if on_ground else State.AIR
				state_frame = 0
			elif _buffer_action == "roll" or _buffer_action == "light" or _buffer_action == "heavy" or _buffer_action == "jump":
				_try_consume_buffer(move_axis, boss_x)
		State.HURT:
			velocity.x = lerpf(velocity.x, 0.0, 0.16)
			if state_frame >= 14:
				state = State.IDLE if on_ground else State.AIR
				state_frame = 0
		State.DEAD:
			velocity.x = lerpf(velocity.x, 0.0, 0.1)

	# Gravity & floor
	if state != State.AIR_DASH:
		velocity.y += GRAVITY * dt
	position += velocity * dt
	position.x = clampf(position.x, LEFT_X, RIGHT_X)

	if position.y >= FLOOR_Y:
		var was_air: bool = not on_ground
		position.y = FLOOR_Y
		velocity.y = 0.0
		on_ground = true
		jumps_left = 2
		air_dash_used = false
		if was_air:
			player_sand_event.emit(position.x, 16.0, 82.0, 95.0, -1)
			if state == State.AIR:
				state = State.IDLE
				state_frame = 0
	else:
		on_ground = false
		if state == State.IDLE or state == State.RUN:
			state = State.AIR

	_update_scarf(dt)
	_update_afterimages(dt)
	queue_redraw()

func _try_consume_buffer(move_axis: float, boss_x: float) -> bool:
	if _buffer_action == "":
		return false
	var act: String = _buffer_action
	_buffer_action = ""
	_buffer_frames = 0

	match act:
		"swap":
			if swap_weapon():
				return true
		"ex":
			if GameState.has_move("shatter_finisher") and ex_meter >= 100.0:
				ex_meter = 0.0
				var ex_id: String = "gauntlet_ex" if current_weapon == "gauntlets" else "sword_ex"
				_start_attack(ex_id, boss_x)
				return true
		"parry":
			if on_ground and parry_cooldown <= 0 and stamina >= 6.0:
				facing = 1 if boss_x >= position.x else -1
				state = State.PARRY_ACTIVE
				state_frame = 0
				parry_cooldown = 10
				player_sfx.emit("weapon_swap", -8.0, 1.35)
				return true
		"roll":
			if on_ground and stamina >= 16.0:
				_consume_stamina(16.0)
				if absf(move_axis) > 0.1:
					facing = 1 if move_axis > 0.0 else -1
				else:
					facing = 1 if boss_x >= position.x else -1
				state = State.ROLL
				state_frame = 0
				velocity.x = float(facing) * ROLL_SPEED
				player_sfx.emit("dodge_whoosh", -2.0, 1.0)
				return true
			elif not on_ground and GameState.has_move("air_dash") and not air_dash_used and stamina >= 14.0:
				_consume_stamina(14.0)
				air_dash_used = true
				if absf(move_axis) > 0.1:
					facing = 1 if move_axis > 0.0 else -1
				state = State.AIR_DASH
				state_frame = 0
				velocity = Vector2(float(facing) * AIR_DASH_SPEED, 0.0)
				player_sfx.emit("dodge_whoosh", -1.0, 1.32)
				return true
		"jump":
			if jumps_left > 0:
				velocity.y = JUMP_VEL if on_ground else DOUBLE_JUMP_VEL
				on_ground = false
				jumps_left -= 1
				state = State.AIR
				state_frame = 0
				player_sand_event.emit(position.x, 12.0, 72.0, 75.0, -1)
				player_sfx.emit("jump_whoosh", -5.0, 1.0 if jumps_left == 1 else 1.25)
				player_jumped.emit()
				return true
		"light":
			if not on_ground:
				var aid: String = "gauntlet_air" if current_weapon == "gauntlets" else "sword_air"
				_start_attack(aid, boss_x)
				return true
			facing = 1 if boss_x >= position.x else -1
			var lid: String = _next_light_id()
			_start_attack(lid, boss_x)
			return true
		"heavy":
			facing = 1 if boss_x >= position.x else -1
			var hid: String = "gauntlet_h" if current_weapon == "gauntlets" else "sword_h"
			_start_attack(hid, boss_x)
			return true
	return false

func _try_cancel_attack(boss_x: float) -> bool:
	if active_attack == null:
		return false
	var act: String = _buffer_action
	if act == "swap":
		_buffer_action = ""
		_buffer_frames = 0
		if swap_weapon():
			state = State.IDLE if on_ground else State.AIR
			state_frame = 0
			active_attack = null
			return true
		return false
	if act == "ex" and GameState.has_move("shatter_finisher") and ex_meter >= 100.0:
		_buffer_action = ""
		_buffer_frames = 0
		ex_meter = 0.0
		var ex_id: String = "gauntlet_ex" if current_weapon == "gauntlets" else "sword_ex"
		_start_attack(ex_id, boss_x)
		return true
	if act == "roll" and stamina >= 16.0 and GameState.has_move("cancel_chains"):
		_buffer_action = ""
		_buffer_frames = 0
		_consume_stamina(16.0)
		state = State.ROLL
		state_frame = 0
		velocity.x = float(facing) * ROLL_SPEED
		active_attack = null
		player_sfx.emit("dodge_whoosh", -2.0, 1.05)
		return true
	if act == "heavy" and (GameState.has_move("cancel_chains") or active_attack.is_ex):
		var hid: String = "gauntlet_h" if current_weapon == "gauntlets" else "sword_h"
		if active_attack.cancel_into.has(hid):
			_buffer_action = ""
			_buffer_frames = 0
			_start_attack(hid, boss_x)
			return true
	if act == "light":
		var next_l: String = _next_light_id()
		if active_attack.cancel_into.has(next_l):
			_buffer_action = ""
			_buffer_frames = 0
			_start_attack(next_l, boss_x)
			return true
	return false

func _next_light_id() -> String:
	combo_reset_timer = 34
	if current_weapon == "gauntlets":
		combo_step = (combo_step % 3) + 1
		if combo_step == 1:
			return "gauntlet_l1"
		elif combo_step == 2:
			return "gauntlet_l2"
		return "gauntlet_l3"
	else:
		combo_step = (combo_step % 2) + 1
		if combo_step == 1:
			return "sword_l1"
		return "sword_l2"

func _start_attack(attack_id: String, boss_x: float) -> void:
	var spec: FrameData.AttackSpec = FrameData.get_attack(attack_id, GameState.get_player_speed_mult())
	if not spec.is_ex and stamina < maxf(4.0, spec.stamina_cost * 0.5):
		return
	if not spec.is_ex:
		_consume_stamina(spec.stamina_cost)
	facing = 1 if boss_x >= position.x else -1
	active_attack = spec
	attack_hit_landed = false
	attack_emitted_this_swing = false
	state = State.ATTACK
	state_frame = 0
	if spec.is_ex:
		invuln_frames = 22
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
	invuln_frames = 18
	state = State.IDLE
	state_frame = 0
	parry_cooldown = 0
	_spawn_afterimage(Color(1.0, 0.88, 0.35, 0.7))

func on_blocked_hit(stamina_drain: float, chip_dmg: float, knock_dir: float) -> void:
	_consume_stamina(stamina_drain)
	hp = maxf(1.0, hp - chip_dmg)
	velocity.x = knock_dir * 95.0
	hit_flash_frames = 3
	player_sfx.emit("block_thud", 0.0, 1.0)

func take_damage(amount: float, knock_vec: Vector2) -> bool:
	if state == State.DEAD:
		return false
	hp = maxf(0.0, hp - amount)
	hit_flash_frames = 7
	velocity = knock_vec
	active_attack = null
	if hp <= 0.0:
		state = State.DEAD
		state_frame = 0
		player_sfx.emit("player_shatter", 2.0, 1.0)
		player_died.emit()
		return true
	state = State.HURT
	state_frame = 0
	invuln_frames = 22
	player_sfx.emit("player_hurt", 0.5, 1.0)
	return false

func _consume_stamina(amount: float) -> void:
	stamina = maxf(0.0, stamina - amount)
	stamina_regen_delay = 22

func _trigger_slash_arc(spec: FrameData.AttackSpec) -> void:
	_slash_arc_style = spec.arc_style
	_slash_arc_dir = facing
	_slash_arc_enchant = get_current_enchant()
	_slash_arc_timer = 0.14 if spec.is_heavy else 0.10

func _spawn_afterimage(col: Color) -> void:
	_afterimages.append({
		"pos": position,
		"facing": facing,
		"color": col,
		"life": 0.18,
		"max_life": 0.18,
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
	if _scarf_pts.is_empty():
		return
	var anchor: Vector2 = Vector2(-float(facing) * 3.0, -25.0)
	_scarf_pts[0] = anchor
	for i: int in range(1, _scarf_pts.size()):
		var target: Vector2 = _scarf_pts[i - 1] + Vector2(
			-float(facing) * 3.8 - velocity.x * 0.012,
			1.0 + sin(_anim_time * 9.0 + float(i) * 1.1) * 1.1 - velocity.y * 0.008
		)
		_scarf_pts[i] = _scarf_pts[i].lerp(target, clampf(dt * 24.0, 0.0, 1.0))

func _get_enchant_color(enchant_id: String) -> Color:
	if enchant_id == "pyre":
		return Color(1.0, 0.48, 0.14)
	if enchant_id == "cryo":
		return Color(0.32, 0.90, 1.0)
	return Color(0.95, 0.86, 0.68)

func _draw() -> void:
	# Afterimages drawn in local space relative to player
	for a: Dictionary in _afterimages:
		var ap: Vector2 = a["pos"]
		var offset: Vector2 = ap - position
		var alpha: float = clampf(float(a["life"]) / float(a["max_life"]), 0.0, 1.0)
		var c: Color = a["color"]
		c.a *= alpha
		draw_rect(Rect2(offset.x - 6.0, offset.y - 31.0, 12.0, 26.0), c)

	if state == State.DEAD:
		return

	var flash: bool = hit_flash_frames > 0
	var f: float = float(facing)
	var bob: float = sin(_anim_time * 6.5) * 1.0 if state == State.IDLE else (sin(_anim_time * 18.0) * 1.8 if state == State.RUN else 0.0)
	var lean: float = 0.0
	if state == State.RUN:
		lean = f * 3.5
	elif state == State.ROLL:
		lean = f * 6.0
	elif state == State.ATTACK and active_attack != null:
		lean = f * 5.0 if state_frame >= active_attack.startup else -f * 2.5

	# Contact shadow on sand
	draw_ellipse_approx(Vector2(0.0, 0.0), 11.0, 3.0, Color(0.0, 0.0, 0.0, 0.45))

	# Trailing cloth scarf ribbon
	var scarf_col: Color = Color(0.86, 0.24, 0.20) if not flash else Color.WHITE
	for i: int in range(_scarf_pts.size() - 1):
		var width: float = maxf(1.5, 4.5 - float(i) * 0.6)
		draw_line(_scarf_pts[i], _scarf_pts[i + 1], scarf_col, width)

	# Roll tuck silhouette
	if state == State.ROLL:
		draw_circle(Vector2(0.0, -13.0), 10.0, Color(0.18, 0.20, 0.24) if not flash else Color.WHITE)
		draw_arc(Vector2(0.0, -13.0), 11.0, 0.0, TAU, 16, Color(0.42, 0.88, 1.0, 0.85), 1.6)
		return

	var body_dark: Color = Color(0.14, 0.14, 0.17) if not flash else Color.WHITE
	var steel: Color = Color(0.54, 0.56, 0.62) if not flash else Color.WHITE
	var enchant_col: Color = _get_enchant_color(get_current_enchant())

	# Legs
	var stride: float = sin(_anim_time * 18.0) * 5.0 if state == State.RUN else 0.0
	draw_line(Vector2(-3.0, -12.0 + bob), Vector2(-4.0 - stride, -1.0), body_dark, 4.0)
	draw_line(Vector2(3.0, -12.0 + bob), Vector2(4.0 + stride, -1.0), body_dark, 4.0)

	# Armored cloak torso
	var torso: PackedVector2Array = PackedVector2Array([
		Vector2(-7.0 + lean * 0.5, -26.0 + bob),
		Vector2(7.0 + lean * 0.5, -26.0 + bob),
		Vector2(6.0, -10.0 + bob),
		Vector2(-6.0, -10.0 + bob),
	])
	draw_colored_polygon(torso, body_dark)
	# Chestplate iron highlight
	draw_rect(Rect2(-4.0 + lean * 0.5, -24.0 + bob, 8.0, 9.0), steel)
	draw_line(Vector2(-4.0 + lean * 0.5, -24.0 + bob), Vector2(4.0 + lean * 0.5, -24.0 + bob), enchant_col, 1.5)

	# Hooded Ashborn Helm + Glowing Visor
	draw_rect(Rect2(-5.0 + lean * 0.8, -35.0 + bob, 10.0, 10.0), Color(0.22, 0.22, 0.26) if not flash else Color.WHITE)
	draw_rect(Rect2(lean * 0.8 + (0.0 if facing > 0 else -4.0), -31.0 + bob, 4.5, 2.0), Color(1.0, 0.82, 0.38))

	# Weapon visuals
	if current_weapon == "gauntlets":
		var punch_ext: float = 0.0
		if state == State.ATTACK and active_attack != null and state_frame >= active_attack.startup and state_frame <= active_attack.startup + active_attack.active + 2:
			punch_ext = 14.0
		var fist_pos: Vector2 = Vector2(f * (8.0 + punch_ext) + lean * 0.6, -18.0 + bob)
		draw_rect(Rect2(fist_pos.x - 4.0, fist_pos.y - 4.0, 8.0, 8.0), Color(0.68, 0.66, 0.64) if not flash else Color.WHITE)
		if get_current_enchant() != "none":
			draw_rect(Rect2(fist_pos.x - 4.5, fist_pos.y - 4.5, 9.0, 9.0), enchant_col, false, 1.5)
	else:
		# Executioner Greatsword
		var sword_ang: float = -f * 2.15
		if state == State.ATTACK and active_attack != null:
			if state_frame < active_attack.startup:
				sword_ang = -f * 2.45
			else:
				sword_ang = f * 0.28
		var grip: Vector2 = Vector2(f * 5.0 + lean * 0.5, -19.0 + bob)
		var tip: Vector2 = grip + Vector2(cos(sword_ang - PI * 0.5) * 32.0, sin(sword_ang - PI * 0.5) * 32.0)
		var perp: Vector2 = Vector2(-sin(sword_ang - PI * 0.5), cos(sword_ang - PI * 0.5)) * 3.0
		var blade: PackedVector2Array = PackedVector2Array([
			grip + perp,
			tip + perp * 0.75,
			tip + Vector2(cos(sword_ang - PI * 0.5), sin(sword_ang - PI * 0.5)) * 6.0,
			tip - perp * 0.75,
			grip - perp,
		])
		draw_colored_polygon(blade, Color(0.58, 0.60, 0.66) if not flash else Color.WHITE)
		if get_current_enchant() != "none":
			draw_line(grip, tip, enchant_col, 2.0)

	# Parry / Block shield aura
	if state == State.PARRY_ACTIVE:
		draw_arc(Vector2(f * 10.0, -19.0), 16.0, -1.2, 1.2, 14, Color(1.0, 0.88, 0.28, 0.95), 2.8)
		draw_circle(Vector2(f * 12.0, -19.0), 3.2, Color(1.0, 0.96, 0.72, 0.95))
	elif state == State.BLOCK:
		draw_arc(Vector2(f * 10.0, -19.0), 13.0, -1.1, 1.1, 12, Color(0.75, 0.78, 0.86, 0.72), 2.0)

	# Weapon swing smear arcs
	if _slash_arc_timer > 0.0:
		var a_frac: float = _slash_arc_timer / 0.14
		var sc: Color = _get_enchant_color(_slash_arc_enchant)
		sc.a = clampf(a_frac * 0.95, 0.0, 1.0)
		var sd: float = float(_slash_arc_dir)
		if _slash_arc_style in ["cleave", "slash_down", "slash_up", "air_crescent", "ex_guillotine"]:
			var rad: float = 44.0 if _slash_arc_style == "ex_guillotine" else (34.0 if _slash_arc_style == "cleave" else 28.0)
			var start_a: float = -1.2 if sd > 0 else PI - 0.5
			var end_a: float = 0.8 if sd > 0 else PI + 1.2
			draw_arc(Vector2(sd * 8.0, -20.0), rad, start_a, end_a, 14, sc, 7.0 * a_frac)
			draw_arc(Vector2(sd * 8.0, -20.0), rad + 2.0, start_a, end_a, 14, Color(1.0, 1.0, 0.95, a_frac * 0.8), 2.2)
		else:
			var punch_r: float = 30.0 if _slash_arc_style == "ex_barrage" else 19.0
			draw_line(Vector2(sd * 10.0, -18.0), Vector2(sd * (14.0 + punch_r), -18.0), sc, 6.0 * a_frac)
			draw_line(Vector2(sd * 14.0, -18.0), Vector2(sd * (14.0 + punch_r), -18.0), Color(1.0, 1.0, 0.95, a_frac * 0.85), 2.0)

func draw_ellipse_approx(center: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(12):
		var a: float = TAU * float(i) / 12.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)

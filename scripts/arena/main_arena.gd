class_name MainArena
extends Node2D

const FLOOR_Y: float = 232.0
const ARENA_W: float = 480.0
const ARENA_H: float = 270.0

enum Phase {
	FIGHT,
	SIPHON_WAIT,
	CRUCIBLE,
}

@onready var cam: Camera2D = $Camera2D
@onready var sand_world: SandWorld = $SandWorld
@onready var player: FighterPlayer = $Player
@onready var varek: VarekBoss = $VarekBoss
@onready var hud: ArenaHUD = $UILayer/ArenaHUD
@onready var touch: TouchControls = $UILayer/TouchControls
@onready var crucible: CrucibleOverlay = $UILayer/CrucibleOverlay

var game_phase: Phase = Phase.FIGHT
var hitstop_frames: int = 0
var shake_trauma: float = 0.0
var flash_color: Color = Color.WHITE
var flash_alpha: float = 0.0
var cam_zoom_target: float = 1.0

var run_sand_harvested: float = 0.0
var run_parries: int = 0
var run_combo: int = 0
var run_best_combo: int = 0
var run_combo_timer: float = 0.0
var run_no_hit_time: float = 0.0
var run_is_victory: bool = false
var siphon_wait_timer: float = 0.0
var hazard_tick_counter: int = 0
var siphon_sfx_cooldown: float = 0.0

# Traveling molten ground waves (Phase 2 overhead / leap slam!)
var molten_waves: Array[Dictionary] = []

# Ambient background ash motes
var ash_motes: Array[Dictionary] = []
var _bg_time: float = 0.0

# Optional screenshot preview capture mode (--capture-preview)
var _capture_mode: bool = false
var _capture_frame: int = 0
var _capture_dir: String = ""

func _ready() -> void:
	for i: int in range(38):
		ash_motes.append({
			"pos": Vector2(randf_range(0.0, ARENA_W), randf_range(0.0, FLOOR_Y)),
			"vel": Vector2(randf_range(-10.0, -3.0), randf_range(6.0, 22.0)),
			"size": randf_range(1.0, 2.2),
			"alpha": randf_range(0.16, 0.52),
		})

	# Signals
	player.player_attack_hitbox.connect(_on_player_attack_hitbox)
	player.player_sand_event.connect(_on_player_sand_event)
	player.player_sfx.connect(_on_entity_sfx)
	player.player_weapon_swapped.connect(_on_weapon_swapped)
	player.player_died.connect(_on_player_died)
	player.player_jumped.connect(_on_player_interaction_skip_clash)

	varek.boss_attack_hitbox.connect(_on_boss_attack_hitbox)
	varek.boss_telegraph.connect(_on_boss_telegraph)
	varek.boss_floor_slam.connect(_on_boss_floor_slam)
	varek.boss_phase2_started.connect(_on_boss_phase2)
	varek.boss_poise_broken.connect(_on_boss_poise_broken)
	varek.boss_sand_shed.connect(_on_boss_sand_shed)
	varek.boss_defeated.connect(_on_boss_defeated)

	sand_world.siphon_grain_arrived.connect(_on_siphon_grain_arrived)
	touch.action_triggered.connect(_on_touch_action)
	hud.touch_toggle_requested.connect(_on_touch_toggle)
	crucible.rematch_requested.connect(_on_rematch_requested)

	# Check CLI args for preview capture
	var user_args: PackedStringArray = OS.get_cmdline_user_args()
	for arg: String in user_args:
		if arg.begins_with("--capture-preview="):
			_capture_mode = true
			_capture_dir = arg.trim_prefix("--capture-preview=")
		elif arg == "--capture-preview":
			_capture_mode = true
			_capture_dir = ProjectSettings.globalize_path("user://")

	start_new_run()

func start_new_run() -> void:
	GameState.attempts += 1
	GameState.save_game()
	game_phase = Phase.FIGHT
	hitstop_frames = 0
	shake_trauma = 0.0
	flash_alpha = 0.0
	cam_zoom_target = 1.0
	run_sand_harvested = 0.0
	run_parries = 0
	run_combo = 0
	run_best_combo = 0
	run_combo_timer = 0.0
	run_no_hit_time = 0.0
	run_is_victory = false
	siphon_wait_timer = 0.0
	hazard_tick_counter = 0
	molten_waves.clear()

	sand_world.set_cycle_material(GameState.selected_cycle)
	sand_world.clear_world()
	sand_world.seed_ambient_dunes()

	player.reset_for_fight()
	player.input_enabled = true
	varek.reset_for_fight()

	crucible.close_overlay()
	touch.set_controls_visible(touch.controls_enabled)

	cam.position = Vector2(ARENA_W * 0.5, ARENA_H * 0.5)
	cam.zoom = Vector2.ONE

	hud.show_clash(GameState.get_varek_clash_lines(), 2.35)
	_push_hud_state()
	queue_redraw()

func _on_rematch_requested() -> void:
	start_new_run()

func _on_touch_toggle() -> void:
	var nxt: bool = not touch.controls_enabled
	touch.set_controls_visible(nxt)
	hud.set_touch_enabled_visual(nxt)
	AudioSynth.play_sfx("ui_click", -3.0, 1.0)

func _on_touch_action(action_name: String) -> void:
	if game_phase != Phase.FIGHT:
		return
	hud.skip_clash()
	varek.skip_intro()
	player.queue_buffered_action(action_name)

func _on_player_interaction_skip_clash() -> void:
	hud.skip_clash()
	varek.skip_intro()

func _on_entity_sfx(sfx_name: String, volume_db: float, pitch_scale: float) -> void:
	AudioSynth.play_sfx(sfx_name, volume_db, pitch_scale)

func _on_weapon_swapped(new_weapon_id: String, enchant_id: String) -> void:
	var label: String = "GAUNTLETS" if new_weapon_id == "gauntlets" else "GREATSWORD"
	var col: Color = Color(1.0, 0.48, 0.14) if enchant_id == "pyre" else (Color(0.32, 0.90, 1.0) if enchant_id == "cryo" else Color(1.0, 0.88, 0.52))
	hud.add_popup(player.position + Vector2(0.0, -40.0), label, col, 0.95)

func _on_player_sand_event(world_x: float, radius: float, impulse: float, spread_vx: float, convert_mat: int) -> void:
	sand_world.disturb_floor(world_x, radius, impulse, spread_vx, convert_mat)

func _on_boss_sand_shed(world_pos: Vector2, count: int, dir: Vector2, speed_min: float, speed_max: float) -> void:
	sand_world.spawn_sand_burst(world_pos, count, dir, speed_min, speed_max, sand_world.get_default_sand_mat(), 1.35)

func _on_boss_telegraph(telegraph_type: String, _world_pos: Vector2) -> void:
	if telegraph_type == "gold":
		AudioSynth.play_sfx("telegraph_gold", -1.5, 1.0, 0.02)
	elif telegraph_type == "crimson":
		AudioSynth.play_sfx("telegraph_crimson", 0.5, 1.0, 0.02)
	elif telegraph_type == "cyan":
		AudioSynth.play_sfx("telegraph_cyan", -1.5, 1.0, 0.02)

func _on_boss_floor_slam(world_x: float, radius: float, impulse: float, spread_vx: float, is_fire_wave: bool, wave_dir: int) -> void:
	sand_world.disturb_floor(world_x, radius, impulse, spread_vx, SandWorld.Mat.PYRE_SAND if is_fire_wave else -1)
	sand_world.spawn_sand_burst(Vector2(world_x, FLOOR_Y - 4.0), 42, Vector2(0.0, -1.0), 90.0, 220.0, SandWorld.Mat.PYRE_SAND if is_fire_wave else sand_world.get_default_sand_mat(), 1.15)
	add_shake(0.55)
	AudioSynth.play_sfx("hit_heavy", 0.5, 0.72)
	if is_fire_wave:
		molten_waves.append({
			"x": world_x,
			"dir": float(wave_dir),
			"speed": 185.0,
			"life": 1.4,
			"hit_done": false,
		})

func _on_boss_phase2() -> void:
	GameState.reached_phase_2 = true
	hitstop_frames = 8
	add_shake(0.85)
	trigger_flash(Color(1.0, 0.36, 0.12), 0.42)
	cam_zoom_target = 1.07
	AudioSynth.play_sfx("boss_phase2_roar", 2.0, 1.0)
	hud.show_banner("PHASE II · THE FURNACE", Color(1.0, 0.46, 0.14), 1.85)

func _on_boss_poise_broken() -> void:
	GameState.total_poise_breaks += 1
	hitstop_frames = 7
	add_shake(0.75)
	trigger_flash(Color(1.0, 0.86, 0.30), 0.35)
	cam_zoom_target = 1.06
	AudioSynth.play_sfx("poise_break", 2.0, 1.0)
	hud.show_banner("POISE BROKEN!", Color(1.0, 0.88, 0.28), 1.4)

func _on_boss_defeated() -> void:
	run_is_victory = true
	hitstop_frames = 12
	add_shake(1.0)
	trigger_flash(Color(1.0, 0.90, 0.52), 0.58)
	cam_zoom_target = 1.09
	AudioSynth.play_sfx("boss_defeat", 2.5, 1.0)
	sand_world.spawn_sand_burst(varek.position + Vector2(0.0, -34.0), 420, Vector2(0.0, -1.0), 90.0, 310.0, sand_world.get_default_sand_mat(), PI)
	var victory_bonus: float = roundf(140.0 * GameState.get_sand_yield_mult() * GameState.get_cycle_sand_mult())
	_award_sand(victory_bonus)
	GameState.record_victory()
	hud.show_banner("VAREK SHATTERED! +%s" % GameState.format_num(victory_bonus), Color(1.0, 0.88, 0.32), 2.0)
	_begin_siphon_transition(1.15)

func _on_player_died() -> void:
	run_is_victory = false
	hitstop_frames = 9
	add_shake(0.85)
	trigger_flash(Color(0.95, 0.16, 0.18), 0.48)
	sand_world.spawn_sand_burst(player.position + Vector2(0.0, -18.0), 110, Vector2(0.0, -1.0), 65.0, 210.0, SandWorld.Mat.RUST_SAND, PI)
	GameState.record_death(GameState.last_death_cause if GameState.last_death_cause != "" else "combo", varek.get_hp_pct())
	hud.show_banner("VESSEL SHATTERED", Color(1.0, 0.34, 0.30), 1.1)
	_begin_siphon_transition(0.88)

func _begin_siphon_transition(delay: float) -> void:
	game_phase = Phase.SIPHON_WAIT
	player.input_enabled = false
	siphon_wait_timer = delay
	sand_world.start_siphon(hud.get_vessel_world_pos())

func _on_siphon_grain_arrived(_count: int) -> void:
	hud.pulse_vessel()
	if siphon_sfx_cooldown <= 0.0:
		siphon_sfx_cooldown = 0.048
		AudioSynth.play_sfx("sand_tick", -8.0, clampf(0.85 + (1.0 - siphon_wait_timer) * 0.65, 0.8, 1.55))

func _award_sand(amount: float) -> void:
	var val: float = maxf(0.0, amount)
	run_sand_harvested += val
	GameState.add_sand(val)

func _on_player_attack_hitbox(rect: Rect2, spec: FrameData.AttackSpec, _weapon_id: String, enchant_id: String, hit_origin: Vector2) -> void:
	if game_phase != Phase.FIGHT or varek.state == VarekBoss.State.DEAD:
		return
	if not rect.intersects(varek.get_hurtbox()):
		return

	hud.skip_clash()
	varek.skip_intro()
	player.on_attack_connected(spec)

	var dmg: float = GameState.get_player_base_damage() * spec.damage_mult
	var poise_dmg: float = spec.poise_dmg * GameState.get_player_poise_mult()
	var is_shatter: bool = false

	if varek.state == VarekBoss.State.STAGGERED:
		dmg *= 1.75
	if varek.is_chilled() and spec.is_heavy:
		dmg *= 2.5
		is_shatter = true
		varek.chill_timer = 0.0
		AudioSynth.play_sfx("cryo_shatter", 2.0, 1.0)
		hud.add_popup(varek.position + Vector2(0.0, -68.0), "SHATTER!", Color(0.38, 0.95, 1.0), 1.35)
		sand_world.spawn_sand_burst(varek.position + Vector2(0.0, -34.0), 95, Vector2(float(player.facing), -0.6), 95.0, 260.0, SandWorld.Mat.CRYO_SAND, 1.2)

	var dmg_res: Dictionary = varek.apply_damage(dmg, poise_dmg, float(player.facing) * spec.knockback.x)
	var impact_pos: Vector2 = Vector2(clampf(hit_origin.x, varek.position.x - 16.0, varek.position.x + 16.0), varek.position.y - 34.0)

	# Combo tracking
	run_combo += 1
	run_combo_timer = 2.0
	if run_combo > run_best_combo:
		run_best_combo = run_combo
	if run_combo > GameState.best_combo:
		GameState.best_combo = run_combo

	# Falling-sand burst along hit vector!
	var burst_mat: int = sand_world.get_default_sand_mat()
	if enchant_id == "pyre":
		burst_mat = SandWorld.Mat.PYRE_SAND
		sand_world.ignite_area(varek.position.x, 42.0)
		varek.apply_burn_visual(1.8)
		AudioSynth.play_sfx("pyre_ignite", -4.0, 1.0)
	elif enchant_id == "cryo":
		burst_mat = SandWorld.Mat.CRYO_SAND
		sand_world.freeze_area(varek.position.x, 40.0)
		varek.apply_chill(3.2)

	var burst_count: int = spec.sand_burst
	if varek.state == VarekBoss.State.STAGGERED:
		burst_count = int(float(burst_count) * 1.65)
	sand_world.spawn_sand_burst(impact_pos, burst_count, Vector2(float(player.facing), -0.35), 75.0, 235.0, burst_mat, 0.78)
	sand_world.disturb_floor(varek.position.x, 28.0, 75.0, 105.0, -1)

	# Sand yield per hit!
	var base_sand: float = (4.5 + dmg * 0.42) * GameState.get_sand_yield_mult() * GameState.get_cycle_sand_mult()
	if varek.state == VarekBoss.State.STAGGERED:
		base_sand *= 1.6
	if is_shatter:
		base_sand *= 1.8
	_award_sand(base_sand)

	# Juice: Hitstop + Camera Shake + Flash + SFX + Floating Popups
	hitstop_frames = maxi(hitstop_frames, spec.hitstop + (3 if is_shatter else 0))
	add_shake(0.28 + (0.28 if spec.is_heavy else 0.0) + (0.22 if is_shatter else 0.0))
	if spec.is_ex or is_shatter:
		trigger_flash(Color(1.0, 0.88, 0.48) if spec.is_ex else Color(0.45, 0.94, 1.0), 0.25)
		cam_zoom_target = 1.06
	elif spec.is_heavy:
		trigger_flash(Color.WHITE, 0.12)

	if spec.is_heavy:
		AudioSynth.play_sfx("hit_cleave" if spec.weapon == "greatsword" else "hit_heavy", 1.0, 1.0)
	else:
		AudioSynth.play_sfx("hit_light", -1.0, 1.0 + float(run_combo % 5) * 0.04)

	var num_col: Color = Color(0.42, 0.95, 1.0) if is_shatter else (Color(1.0, 0.86, 0.30) if spec.is_heavy else Color(1.0, 0.96, 0.90))
	hud.add_popup(impact_pos + Vector2(0.0, -12.0), str(int(roundf(dmg))), num_col, 1.25 if (spec.is_heavy or is_shatter) else 0.95)
	hud.add_popup(impact_pos + Vector2(10.0, -2.0), "+%s" % GameState.format_num(base_sand), Color(1.0, 0.72, 0.32), 0.78)

	if bool(dmg_res["defeated"]):
		return

func _on_boss_attack_hitbox(rect: Rect2, damage: float, telegraph: String, cause_id: String, knock_vec: Vector2) -> void:
	if game_phase != Phase.FIGHT or player.state == FighterPlayer.State.DEAD:
		return
	if not rect.intersects(player.get_hurtbox()):
		return

	# Check i-frame dodge
	if player.is_invulnerable():
		player.ex_meter = minf(100.0, player.ex_meter + 5.0)
		hud.add_popup(player.position + Vector2(0.0, -38.0), "DODGE", Color(0.45, 0.94, 1.0), 0.9)
		sand_world.disturb_floor(player.position.x, 20.0, 80.0, 110.0, -1)
		return

	# Check PERFECT PARRY (on gold parryable strikes!)
	if player.is_parry_active() and telegraph == "gold":
		run_parries += 1
		GameState.total_parries += 1
		player.on_perfect_parry()
		varek.on_parried()
		var parry_sand: float = (26.0 * (4.0 / 3.0 if GameState.has_move("parry_mastery") else 1.0)) * GameState.get_sand_yield_mult() * GameState.get_cycle_sand_mult()
		_award_sand(parry_sand)
		sand_world.spawn_sand_burst(varek.position + Vector2(0.0, -36.0), 95, Vector2(float(player.facing), -0.55), 110.0, 260.0, sand_world.get_default_sand_mat(), 1.1)
		hitstop_frames = 9
		add_shake(0.72)
		trigger_flash(Color(1.0, 0.90, 0.36), 0.36)
		cam_zoom_target = 1.07
		AudioSynth.play_sfx("parry_clang", 2.0, 1.0)
		hud.show_banner("PARRY! +%s SAND" % GameState.format_num(parry_sand), Color(1.0, 0.90, 0.28), 1.05)
		hud.add_popup(player.position + Vector2(0.0, -46.0), "PARRY!", Color(1.0, 0.94, 0.32), 1.45)
		return

	# Check standard block (cannot block Crimson unblockables!)
	if player.is_blocking() and telegraph != "crimson":
		var knock_dir: float = -1.0 if varek.position.x > player.position.x else 1.0
		player.on_blocked_hit(18.0, damage * 0.28, knock_dir)
		add_shake(0.28)
		hud.add_popup(player.position + Vector2(0.0, -38.0), "GUARD", Color(0.84, 0.86, 0.92), 0.9)
		return

	# Player hit!
	run_no_hit_time = 0.0
	run_combo = 0
	GameState.last_death_cause = cause_id
	player.take_damage(damage, knock_vec)
	add_shake(0.58)
	trigger_flash(Color(1.0, 0.18, 0.18), 0.26)
	hitstop_frames = 5
	sand_world.spawn_sand_burst(player.position + Vector2(0.0, -18.0), 28, Vector2(signf(knock_vec.x), -0.4), 60.0, 160.0, SandWorld.Mat.RUST_SAND, 0.9)
	hud.add_popup(player.position + Vector2(0.0, -40.0), "-%d" % int(roundf(damage)), Color(1.0, 0.34, 0.30), 1.15)

func add_shake(amount: float) -> void:
	shake_trauma = clampf(shake_trauma + amount, 0.0, 1.0)

func trigger_flash(col: Color, alpha: float) -> void:
	flash_color = col
	flash_alpha = maxf(flash_alpha, alpha)

func _physics_process(delta: float) -> void:
	_bg_time += delta
	if siphon_sfx_cooldown > 0.0:
		siphon_sfx_cooldown = maxf(0.0, siphon_sfx_cooldown - delta)

	# Quick rematch shortcut from Crucible
	if game_phase == Phase.CRUCIBLE and Input.is_action_just_pressed("quick_rematch"):
		start_new_run()
		return

	# Skip clash intro on any movement/attack
	if hud.clash_timer > 0.0 and (
		Input.is_action_just_pressed("move_left") or
		Input.is_action_just_pressed("move_right") or
		Input.is_action_just_pressed("attack_light") or
		Input.is_action_just_pressed("attack_heavy") or
		Input.is_action_just_pressed("parry_block")
	):
		hud.skip_clash()
		varek.skip_intro()

	# Ambient ash motes
	for m: Dictionary in ash_motes:
		var mp: Vector2 = m["pos"]
		var mv: Vector2 = m["vel"]
		mp += mv * delta
		if mp.x < -4.0:
			mp.x = ARENA_W + 4.0
		if mp.y > FLOOR_Y:
			mp.y = -4.0
			mp.x = randf_range(0.0, ARENA_W)
		m["pos"] = mp

	# Update preview capture automation if invoked via --capture-preview
	if _capture_mode:
		_step_capture_preview()

	# Screen flash & camera decay
	flash_alpha = maxf(0.0, flash_alpha - delta * 2.2)
	shake_trauma = maxf(0.0, shake_trauma - delta * 3.1)
	cam_zoom_target = lerpf(cam_zoom_target, 1.0, clampf(delta * 5.0, 0.0, 1.0))

	if game_phase == Phase.FIGHT:
		if run_combo_timer > 0.0:
			run_combo_timer = maxf(0.0, run_combo_timer - delta)
			if run_combo_timer == 0.0:
				run_combo = 0
		if player.state != FighterPlayer.State.DEAD:
			run_no_hit_time += delta
			if run_no_hit_time > GameState.best_no_hit_seconds:
				GameState.best_no_hit_seconds = run_no_hit_time

		if hitstop_frames > 0:
			hitstop_frames -= 1
		else:
			player.touch_move_axis = touch.move_axis
			player.touch_hold_block = touch.holding_block
			player.step_tick(delta, varek.position.x)
			varek.step_tick(delta, player.position)
			_step_molten_waves(delta)
			sand_world.step_simulation(delta)

			# Elemental dunes interaction check every 10 frames
			hazard_tick_counter += 1
			if hazard_tick_counter >= 10:
				hazard_tick_counter = 0
				_process_boss_dune_hazards()

		touch.update_state(player.ex_meter >= 100.0, GameState.equipped_weapons.size() >= 2 and GameState.equipped_weapons[1] != "")
	elif game_phase == Phase.SIPHON_WAIT:
		sand_world.step_simulation(delta)
		siphon_wait_timer -= delta
		if siphon_wait_timer <= 0.0:
			game_phase = Phase.CRUCIBLE
			touch.set_controls_visible(false)
			crucible.open_overlay(run_is_victory, {
				"harvested": run_sand_harvested,
				"parries": run_parries,
				"best_combo": run_best_combo,
				"boss_hp_pct": varek.get_hp_pct(),
			})

	# Camera dynamic framing + trauma shake
	var mid_x: float = lerpf(ARENA_W * 0.5, (player.position.x + varek.position.x) * 0.5, 0.22)
	var shake_mag: float = shake_trauma * shake_trauma * 9.5
	var sx: float = randf_range(-shake_mag, shake_mag)
	var sy: float = randf_range(-shake_mag, shake_mag)
	cam.position = Vector2(clampf(mid_x, 210.0, 270.0) + sx, ARENA_H * 0.5 + sy)
	cam.zoom = cam.zoom.lerp(Vector2(cam_zoom_target, cam_zoom_target), clampf(delta * 12.0, 0.0, 1.0))

	_push_hud_state()
	queue_redraw()

func _step_molten_waves(dt: float) -> void:
	for i: int in range(molten_waves.size() - 1, -1, -1):
		var w: Dictionary = molten_waves[i]
		var wx: float = float(w["x"]) + float(w["dir"]) * float(w["speed"]) * dt
		var life: float = float(w["life"]) - dt
		w["x"] = wx
		w["life"] = life
		sand_world.disturb_floor(wx, 10.0, 75.0, 65.0, SandWorld.Mat.PYRE_SAND)
		if life <= 0.0 or wx < 20.0 or wx > ARENA_W - 20.0:
			molten_waves.remove_at(i)
			continue
		if not bool(w["hit_done"]):
			var wave_box: Rect2 = Rect2(wx - 10.0, FLOOR_Y - 22.0, 20.0, 22.0)
			if wave_box.intersects(player.get_hurtbox()):
				w["hit_done"] = true
				if player.is_invulnerable():
					hud.add_popup(player.position + Vector2(0.0, -36.0), "DODGE", Color(0.45, 0.94, 1.0), 0.9)
				else:
					GameState.last_death_cause = "fire_wave"
					run_no_hit_time = 0.0
					player.take_damage(varek.base_damage * 0.85, Vector2(float(w["dir"]) * 125.0, -90.0))
					add_shake(0.42)
					trigger_flash(Color(1.0, 0.36, 0.12), 0.22)

func _process_boss_dune_hazards() -> void:
	if varek.state == VarekBoss.State.DEAD:
		return
	var hz: Dictionary = sand_world.sample_hazard_at(varek.position.x, 22.0)
	var pyre_c: int = int(hz["pyre_count"])
	var cryo_c: int = int(hz["cryo_count"])
	if pyre_c >= 6:
		var burn_dmg: float = maxf(2.0, GameState.get_player_base_damage() * 0.24)
		varek.apply_burn_visual(0.6)
		varek.apply_damage(burn_dmg, 0.0, 0.0)
		hud.add_popup(varek.position + Vector2(randf_range(-10.0, 10.0), -58.0), str(int(roundf(burn_dmg))), Color(1.0, 0.48, 0.14), 0.78)
	if cryo_c >= 6:
		varek.apply_chill(0.9)

func _push_hud_state() -> void:
	hud.update_stats(
		player.hp, player.max_hp,
		player.stamina, player.max_stamina,
		player.ex_meter,
		player.current_weapon, player.get_current_enchant(),
		varek.hp, varek.max_hp,
		varek.poise, varek.max_poise,
		varek.phase, varek.is_chilled(), varek.burn_visual_timer > 0.0,
		GameState.sand, run_sand_harvested, run_combo
	)

func _draw() -> void:
	# --- HANDMADE PROCEDURAL RUINED ASHEN CATHEDRAL ---
	# Sky gradient bands
	draw_rect(Rect2(-40.0, -40.0, ARENA_W + 80.0, 62.0), Color(0.08, 0.045, 0.07))
	draw_rect(Rect2(-40.0, 22.0, ARENA_W + 80.0, 62.0), Color(0.13, 0.06, 0.07))
	draw_rect(Rect2(-40.0, 84.0, ARENA_W + 80.0, 74.0), Color(0.19, 0.08, 0.07))
	draw_rect(Rect2(-40.0, 158.0, ARENA_W + 80.0, 78.0), Color(0.24, 0.11, 0.08))

	# Cracked eclipsed sun behind the cathedral arches
	var sun_c: Vector2 = Vector2(240.0, 96.0)
	draw_circle(sun_c, 48.0, Color(0.86, 0.34, 0.14, 0.18))
	draw_circle(sun_c, 34.0, Color(0.95, 0.56, 0.24, 0.42))
	draw_circle(sun_c, 28.0, Color(0.09, 0.045, 0.06))
	draw_arc(sun_c, 28.5, 0.0, TAU, 28, Color(1.0, 0.72, 0.30, 0.80), 1.8)

	# Far gothic arches silhouette framing the eclipsed sun
	for ax: int in [68, 162, 318, 412]:
		var x: float = float(ax)
		draw_rect(Rect2(x - 10.0, 44.0, 20.0, FLOOR_Y - 44.0), Color(0.11, 0.065, 0.08))
		draw_rect(Rect2(x - 13.0, 42.0, 26.0, 6.0), Color(0.16, 0.095, 0.10))
		draw_rect(Rect2(x - 13.0, FLOOR_Y - 8.0, 26.0, 8.0), Color(0.15, 0.09, 0.095))
	draw_arc(Vector2(115.0, 68.0), 47.0, PI, TAU, 18, Color(0.11, 0.065, 0.08), 7.0)
	draw_arc(Vector2(240.0, 74.0), 78.0, PI, TAU, 24, Color(0.11, 0.065, 0.08), 7.0)
	draw_arc(Vector2(365.0, 68.0), 47.0, PI, TAU, 18, Color(0.11, 0.065, 0.08), 7.0)

	# Midground ruined side pillars
	draw_rect(Rect2(0.0, 0.0, 24.0, FLOOR_Y), Color(0.07, 0.05, 0.07))
	draw_rect(Rect2(ARENA_W - 24.0, 0.0, 24.0, FLOOR_Y), Color(0.07, 0.05, 0.07))
	draw_line(Vector2(24.0, 0.0), Vector2(24.0, FLOOR_Y), Color(0.30, 0.18, 0.14), 2.0)
	draw_line(Vector2(ARENA_W - 24.0, 0.0), Vector2(ARENA_W - 24.0, FLOOR_Y), Color(0.30, 0.18, 0.14), 2.0)

	# Flickering forge braziers flanking the battleground
	for bx: float in [64.0, 416.0]:
		var fl: float = 0.78 + 0.22 * sin(_bg_time * 16.0 + bx)
		draw_rect(Rect2(bx - 6.0, FLOOR_Y - 26.0, 12.0, 26.0), Color(0.15, 0.12, 0.14))
		draw_rect(Rect2(bx - 9.0, FLOOR_Y - 30.0, 18.0, 5.0), Color(0.28, 0.22, 0.20))
		draw_circle(Vector2(bx, FLOOR_Y - 35.0), 18.0 * fl, Color(1.0, 0.44, 0.12, 0.16))
		draw_colored_polygon(PackedVector2Array([
			Vector2(bx - 5.0, FLOOR_Y - 30.0),
			Vector2(bx + 5.0, FLOOR_Y - 30.0),
			Vector2(bx + sin(_bg_time * 22.0 + bx) * 2.0, FLOOR_Y - 42.0 * fl),
		]), Color(1.0, 0.68, 0.20))

	# Ambient ash motes
	for m: Dictionary in ash_motes:
		var mp: Vector2 = m["pos"]
		draw_circle(mp, float(m["size"]) * 0.5, Color(0.95, 0.76, 0.56, float(m["alpha"])))

	# Scorched flagstone arena floor
	draw_rect(Rect2(-40.0, FLOOR_Y, ARENA_W + 80.0, ARENA_H - FLOOR_Y + 40.0), Color(0.11, 0.085, 0.095))
	draw_line(Vector2(-40.0, FLOOR_Y), Vector2(ARENA_W + 40.0, FLOOR_Y), Color(0.46, 0.30, 0.22), 2.0)
	for fx: int in range(24, 460, 28):
		draw_line(Vector2(float(fx), FLOOR_Y + 2.0), Vector2(float(fx), FLOOR_Y + 38.0), Color(0.07, 0.05, 0.06), 1.0)
		draw_rect(Rect2(float(fx) + 4.0, FLOOR_Y + 5.0, 18.0, 3.0), Color(0.18, 0.13, 0.13))

	# Molten Phase 2 floor waves
	for w: Dictionary in molten_waves:
		var wx: float = float(w["x"])
		var pulse: float = 0.8 + 0.2 * sin(_bg_time * 30.0)
		draw_colored_polygon(PackedVector2Array([
			Vector2(wx - 12.0, FLOOR_Y),
			Vector2(wx + 12.0, FLOOR_Y),
			Vector2(wx, FLOOR_Y - 24.0 * pulse),
		]), Color(1.0, 0.42, 0.10, 0.92))
		draw_colored_polygon(PackedVector2Array([
			Vector2(wx - 6.0, FLOOR_Y),
			Vector2(wx + 6.0, FLOOR_Y),
			Vector2(wx, FLOOR_Y - 14.0 * pulse),
		]), Color(1.0, 0.92, 0.46, 0.95))

	# Impact screen flash overlay
	if flash_alpha > 0.01:
		var fc: Color = flash_color
		fc.a = flash_alpha
		draw_rect(Rect2(-60.0, -60.0, ARENA_W + 120.0, ARENA_H + 120.0), fc)

func _step_capture_preview() -> void:
	_capture_frame += 1
	if _capture_frame == 12:
		hud.skip_clash()
		varek.skip_intro()
		player.position = Vector2(215.0, FLOOR_Y)
		varek.position = Vector2(268.0, FLOOR_Y)
		GameState.add_sand(420.0)
		GameState.buy_weapon("greatsword")
		GameState.buy_enchant("pyre")
		GameState.set_weapon_enchant("gauntlets", "pyre")
		sand_world.spawn_sand_burst(Vector2(260.0, 194.0), 190, Vector2(1.0, -0.5), 70.0, 210.0, SandWorld.Mat.RUST_SAND, 0.95)
		sand_world.spawn_sand_burst(Vector2(252.0, 200.0), 110, Vector2(-0.6, -0.7), 60.0, 170.0, SandWorld.Mat.PYRE_SAND, 0.9)
		sand_world.disturb_floor(265.0, 40.0, 120.0, 120.0, -1)
	elif _capture_frame == 38:
		player.queue_buffered_action("heavy")
		varek.apply_damage(120.0, 45.0, 40.0)
		sand_world.spawn_sand_burst(Vector2(262.0, 195.0), 160, Vector2(1.0, -0.45), 95.0, 250.0, SandWorld.Mat.PYRE_SAND, 0.85)
		hud.add_popup(Vector2(256.0, 170.0), "PARRY!", Color(1.0, 0.92, 0.30), 1.4)
		hud.add_popup(Vector2(278.0, 184.0), "+48", Color(1.0, 0.72, 0.32), 0.95)
		hud.show_banner("PHASE II · THE FURNACE", Color(1.0, 0.46, 0.14), 1.5)
	elif _capture_frame == 48:
		var img_c: Image = get_viewport().get_texture().get_image()
		if img_c != null:
			img_c.save_png(_capture_dir.path_join("combat_preview.png"))
		crucible.open_overlay(false, {
			"harvested": 265.0,
			"parries": 4,
			"best_combo": 9,
			"boss_hp_pct": 42.0,
		})
		touch.set_controls_visible(false)
	elif _capture_frame == 54:
		var img_u: Image = get_viewport().get_texture().get_image()
		if img_u != null:
			img_u.save_png(_capture_dir.path_join("crucible_preview.png"))
		GameState.reset_save()
		get_tree().quit()

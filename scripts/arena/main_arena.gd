class_name MainArena
extends Node2D

const FLOOR_Y: float = 236.0
const ARENA_W: float = 860.0
const ARENA_H: float = 270.0

enum Phase {
	FIGHT,
	SIPHON_WAIT,
	CRUCIBLE,
}

# Real CC0 Gothicvania Church stage textures (by Luis Zuno / ansimuz)
const TEX_WINDOW: Texture2D = preload("res://assets/stage/window_panel.png")
const TEX_ALTAR: Texture2D = preload("res://assets/stage/altar_panel.png")
const TEX_GARGOYLE: Texture2D = preload("res://assets/stage/gargoyle_panel.png")
const TEX_TORCH_WALL: Texture2D = preload("res://assets/stage/torch_wall_panel.png")
const TEX_COLUMN: Texture2D = preload("res://assets/stage/column.png")
const TEX_FLOOR_A: Texture2D = preload("res://assets/stage/floor_a.png")
const TEX_FLOOR_B: Texture2D = preload("res://assets/stage/floor_b.png")
const TEX_FLOOR_C: Texture2D = preload("res://assets/stage/floor_c.png")
const TEX_BALUSTRADE: Texture2D = preload("res://assets/stage/balustrade.png")
const TEX_ARCH_DOOR: Texture2D = preload("res://assets/stage/arch_door.png")

@onready var cam: Camera2D = $Camera2D
@onready var sand_world: SandWorld = $SandWorld
@onready var player: FighterPlayer = $Player
@onready var varek: VarekBoss = $VarekBoss
@onready var hud: ArenaHUD = $UILayer/ArenaHUD
@onready var touch: TouchControls = $UILayer/TouchControls
@onready var crucible: CrucibleOverlay = $UILayer/CrucibleOverlay

var game_phase: Phase = Phase.FIGHT
var hitstop_frames: int = 0
var slowmo_timer: float = 0.0
var slowmo_scale: float = 1.0
var shake_trauma: float = 0.0
var flash_color: Color = Color.WHITE
var flash_alpha: float = 0.0
var cam_zoom_target: float = 1.0
var cam_zoom_punch: float = 0.0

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
var hits_since_siphon: int = 0

var molten_waves: Array[Dictionary] = []
var ash_motes: Array[Dictionary] = []
var _bg_time: float = 0.0
var touch_pad_pref: bool = true

var _demo_mode: bool = false
var _demo_frame: int = 0
var _demo_dir: String = ""
var _bot_mode: bool = false
var _bot_act: int = 1
var _bot_frame: int = 0
var _bot_crucible_frames: int = 0
var _bot_attack_cd: int = 0
var _bot_retreat_frames: int = 0
var _bot_burst_left: int = 2
var _bot_mistakes_left: int = 2
var _bot_last_telegraph_key: int = -1
var _bot_swap_done_p2: bool = false
var _bot_swings: int = 0
var _bot_act1_hits: int = 0

func _ready() -> void:
	# Minimal subtle distant dust (zero foreground clutter!)
	for i: int in range(8):
		ash_motes.append({
			"pos": Vector2(randf_range(40.0, ARENA_W - 40.0), randf_range(16.0, FLOOR_Y - 60.0)),
			"vel": Vector2(randf_range(-6.0, -2.0), randf_range(3.0, 9.0)),
			"size": randf_range(1.0, 1.4),
			"alpha": randf_range(0.08, 0.16),
		})

	player.player_strike_segment.connect(_on_player_strike_segment)
	player.player_throw_attempt.connect(_on_player_throw_attempt)
	player.player_sand_event.connect(_on_player_sand_event)
	player.player_sfx.connect(_on_entity_sfx)
	player.player_weapon_swapped.connect(_on_weapon_swapped)
	player.player_died.connect(_on_player_died)
	player.player_interaction.connect(_on_player_interaction_skip_clash)

	varek.boss_strike_segment.connect(_on_boss_strike_segment)
	varek.boss_telegraph.connect(_on_boss_telegraph)
	varek.boss_floor_slam.connect(_on_boss_floor_slam)
	varek.boss_footstep.connect(_on_boss_footstep)
	varek.boss_phase2_started.connect(_on_boss_phase2)
	varek.boss_poise_broken.connect(_on_boss_poise_broken)
	varek.boss_shocked.connect(_on_boss_shocked)
	varek.boss_collapsed.connect(_on_boss_collapsed)
	varek.boss_pixels_carved.connect(_on_boss_pixels_carved)
	varek.boss_sand_shed.connect(_on_boss_sand_shed)
	varek.boss_defeated.connect(_on_boss_defeated)

	sand_world.siphon_grain_arrived.connect(_on_siphon_grain_arrived)
	touch.action_triggered.connect(_on_touch_action)
	touch.double_tap_dir.connect(_on_touch_double_tap)
	hud.touch_toggle_requested.connect(_on_touch_toggle)
	crucible.rematch_requested.connect(_on_rematch_requested)

	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-sf2-demo="):
			_demo_mode = true
			_demo_dir = arg.trim_prefix("--capture-sf2-demo=")
		elif arg == "--record-boss-kill":
			_bot_mode = true
			_bot_act = 1
			_setup_bot_act1()

	start_new_run()

func _get_vessel_world_pos() -> Vector2:
	var half_w: float = 240.0 / maxf(0.5, cam.zoom.x)
	var half_h: float = 135.0 / maxf(0.5, cam.zoom.y)
	return Vector2(cam.position.x + half_w * 0.80, cam.position.y - half_h * 0.86)

func _world_to_hud(world_pos: Vector2) -> Vector2:
	return (world_pos - cam.position) * cam.zoom + Vector2(240.0, 135.0)

func start_new_run() -> void:
	GameState.attempts += 1
	GameState.save_game()
	game_phase = Phase.FIGHT
	hitstop_frames = 0
	slowmo_timer = 0.0
	slowmo_scale = 1.0
	shake_trauma = 0.0
	flash_alpha = 0.0
	cam_zoom_target = 1.0
	cam_zoom_punch = 0.0
	run_sand_harvested = 0.0
	run_parries = 0
	run_combo = 0
	run_best_combo = 0
	run_combo_timer = 0.0
	run_no_hit_time = 0.0
	run_is_victory = false
	siphon_wait_timer = 0.0
	hazard_tick_counter = 0
	hits_since_siphon = 0
	molten_waves.clear()

	sand_world.set_cycle_material(GameState.selected_cycle)
	sand_world.clear_world()
	sand_world.seed_ambient_dunes()

	player.reset_for_fight()
	player.input_enabled = true
	varek.reset_for_fight()

	crucible.close_overlay()
	touch.set_controls_visible(touch_pad_pref)
	hud.visible = true
	hud.set_touch_enabled_visual(touch_pad_pref)

	cam.position = Vector2((player.position.x + varek.position.x) * 0.5, ARENA_H * 0.5)
	cam.zoom = Vector2(0.95, 0.95)

	hud.show_clash(GameState.get_varek_clash_lines(), 2.15)
	_push_hud_state()
	queue_redraw()

func trigger_slowmo(duration: float, scale_val: float = 0.25) -> void:
	slowmo_timer = maxf(slowmo_timer, duration)
	slowmo_scale = minf(slowmo_scale, scale_val)

func _on_rematch_requested() -> void:
	start_new_run()

func _on_touch_toggle() -> void:
	touch_pad_pref = not touch_pad_pref
	touch.set_controls_visible(touch_pad_pref and game_phase == Phase.FIGHT)
	hud.set_touch_enabled_visual(touch_pad_pref)
	AudioSynth.play_sfx("ui_click", -3.0, 1.0)

func _on_touch_action(action_name: String) -> void:
	if game_phase != Phase.FIGHT:
		return
	hud.skip_clash()
	varek.skip_intro()
	player.queue_buffered_action(action_name)

func _on_touch_double_tap(dir_x: int) -> void:
	if game_phase != Phase.FIGHT:
		return
	hud.skip_clash()
	varek.skip_intro()
	player.trigger_double_tap_dash(dir_x)

func _on_player_interaction_skip_clash() -> void:
	hud.skip_clash()
	varek.skip_intro()

func _on_entity_sfx(sfx_name: String, volume_db: float, pitch_scale: float) -> void:
	AudioSynth.play_sfx(sfx_name, volume_db, pitch_scale)

func _on_weapon_swapped(new_weapon_id: String, enchant_id: String) -> void:
	var label: String = "GAUNTLETS" if new_weapon_id == "gauntlets" else "GREATSWORD"
	var col: Color = Color(1.0, 0.48, 0.14) if enchant_id == "pyre" else (Color(0.32, 0.90, 1.0) if enchant_id == "cryo" else Color(1.0, 0.88, 0.52))
	hud.add_popup(_world_to_hud(player.position + Vector2(0.0, -48.0)), label, col, 0.95)

func _on_player_sand_event(world_x: float, radius: float, impulse: float, spread_vx: float, convert_mat: int) -> void:
	sand_world.disturb_floor(world_x, radius * 0.8, impulse * 0.65, spread_vx * 0.65, convert_mat)

func _on_boss_footstep(world_x: float) -> void:
	add_shake(0.14)
	sand_world.disturb_floor(world_x, 18.0, 48.0, 55.0, -1)
	AudioSynth.play_sfx("block_thud", -9.0, 0.58)

func _on_boss_sand_shed(world_pos: Vector2, count: int, dir: Vector2, speed_min: float, speed_max: float) -> void:
	sand_world.spawn_sand_burst(world_pos, mini(count, 24), dir, speed_min * 0.6, speed_max * 0.65, sand_world.get_default_sand_mat(), 0.9)

func _on_boss_pixels_carved(carved_points: Array, hit_dir: Vector2) -> void:
	var e_id: String = player.get_current_enchant()
	var base_mat: int = sand_world.get_default_sand_mat()
	if e_id == "pyre":
		base_mat = SandWorld.Mat.PYRE_SAND
	elif e_id == "cryo":
		base_mat = SandWorld.Mat.CRYO_SAND
	# Grounded heavy chunks — drop fast straight toward the stone floor!
	for cp_v: Variant in carved_points:
		var cp: Dictionary = cp_v as Dictionary
		var pt: Vector2 = cp["pos"] as Vector2
		var mat: int = SandWorld.Mat.PYRE_SAND if (bool(cp.get("molten", false)) and e_id != "cryo") else base_mat
		sand_world.spawn_sand_burst(pt, 1, hit_dir + Vector2(0.0, 0.35), 28.0, 86.0, mat, 0.48)

func _on_boss_telegraph(telegraph_type: String, _world_pos: Vector2) -> void:
	if telegraph_type == "gold":
		AudioSynth.play_sfx("telegraph_gold", -1.5, 1.0, 0.02)
	elif telegraph_type == "crimson":
		AudioSynth.play_sfx("telegraph_crimson", 0.5, 1.0, 0.02)
	elif telegraph_type == "cyan":
		AudioSynth.play_sfx("telegraph_cyan", -1.5, 1.0, 0.02)

func _on_boss_floor_slam(world_x: float, radius: float, impulse: float, spread_vx: float, is_fire_wave: bool, wave_dir: int) -> void:
	sand_world.disturb_floor(world_x, radius * 0.75, impulse * 0.65, spread_vx * 0.65, SandWorld.Mat.PYRE_SAND if is_fire_wave else -1)
	sand_world.spawn_sand_burst(Vector2(world_x, FLOOR_Y - 4.0), 18, Vector2(0.0, -1.0), 55.0, 125.0, SandWorld.Mat.PYRE_SAND if is_fire_wave else sand_world.get_default_sand_mat(), 0.95)
	add_shake(0.55)
	AudioSynth.play_sfx("hit_heavy", 0.5, 0.68)
	if is_fire_wave:
		molten_waves.append({
			"x": world_x,
			"dir": float(wave_dir),
			"speed": 185.0,
			"life": 1.35,
			"hit_done": false,
		})

func _on_boss_phase2() -> void:
	GameState.reached_phase_2 = true
	hitstop_frames = 8
	trigger_slowmo(0.45, 0.28)
	add_shake(0.84)
	trigger_flash(Color(1.0, 0.36, 0.12), 0.38)
	cam_zoom_punch = 0.08
	AudioSynth.play_sfx("boss_phase2_roar", 2.0, 1.0)
	hud.show_banner("PHASE II · THE FURNACE", Color(1.0, 0.46, 0.14), 1.85)

func _on_boss_poise_broken() -> void:
	GameState.total_poise_breaks += 1
	hitstop_frames = 7
	add_shake(0.70)
	trigger_flash(Color(1.0, 0.86, 0.30), 0.30)
	cam_zoom_punch = 0.06
	AudioSynth.play_sfx("poise_break", 2.0, 1.0)
	hud.show_banner("POISE BROKEN!", Color(1.0, 0.88, 0.28), 1.4)

func _on_boss_shocked() -> void:
	trigger_slowmo(0.55, 0.24)
	hitstop_frames = 10
	add_shake(0.90)
	trigger_flash(Color(1.0, 0.92, 0.55), 0.44)
	cam_zoom_punch = 0.10
	sand_world.spawn_sand_burst(varek.position + Vector2(0.0, -96.0), 26, Vector2(0.0, -0.3), 50.0, 140.0, sand_world.get_default_sand_mat(), 1.2)
	sand_world.trigger_rolling_siphon(_get_vessel_world_pos(), 0.82)
	AudioSynth.play_sfx("poise_break", 2.5, 1.25)
	hud.show_banner("SHOCK! ARMOR FRACTURED", Color(1.0, 0.94, 0.40), 1.7)

func _on_boss_collapsed() -> void:
	trigger_slowmo(0.45, 0.25)
	hitstop_frames = 9
	add_shake(0.80)
	trigger_flash(Color(1.0, 0.44, 0.16), 0.36)
	cam_zoom_punch = 0.09
	AudioSynth.play_sfx("poise_break", 2.2, 0.78)
	hud.show_banner("STRUCTURE COLLAPSED! FINISH HIM!", Color(1.0, 0.52, 0.22), 1.9)

func _on_boss_defeated() -> void:
	run_is_victory = true
	hitstop_frames = 12
	trigger_slowmo(0.70, 0.24)
	add_shake(0.95)
	trigger_flash(Color(1.0, 0.90, 0.52), 0.50)
	cam_zoom_punch = 0.10
	AudioSynth.play_sfx("boss_defeat", 2.5, 1.0)
	sand_world.spawn_sand_burst(varek.position + Vector2(0.0, -56.0), 36, Vector2(0.0, -0.5), 60.0, 165.0, sand_world.get_default_sand_mat(), PI)
	# Balanced 10-20 fight victory reward
	var victory_bonus: float = roundf(220.0 * GameState.get_sand_yield_mult() * GameState.get_cycle_sand_mult())
	_award_sand(victory_bonus)
	GameState.record_victory()
	hud.show_banner("VAREK SHATTERED! +%s" % GameState.format_num(victory_bonus), Color(1.0, 0.88, 0.32), 2.0)
	_begin_siphon_transition(1.10)

func _on_player_died() -> void:
	run_is_victory = false
	hitstop_frames = 9
	trigger_slowmo(0.45, 0.26)
	add_shake(0.80)
	trigger_flash(Color(0.95, 0.16, 0.18), 0.42)
	sand_world.spawn_sand_burst(player.position + Vector2(0.0, -24.0), 24, Vector2(0.0, -0.5), 45.0, 125.0, SandWorld.Mat.RUST_SAND, PI)
	GameState.record_death(GameState.last_death_cause if GameState.last_death_cause != "" else "combo", varek.get_hp_pct())
	hud.show_banner("VESSEL SHATTERED", Color(1.0, 0.34, 0.30), 1.1)
	_begin_siphon_transition(0.85)

func _begin_siphon_transition(delay: float) -> void:
	game_phase = Phase.SIPHON_WAIT
	player.input_enabled = false
	siphon_wait_timer = delay
	sand_world.start_siphon(_get_vessel_world_pos())

func _on_siphon_grain_arrived(_count: int) -> void:
	hud.pulse_vessel()
	if siphon_sfx_cooldown <= 0.0:
		siphon_sfx_cooldown = 0.06
		AudioSynth.play_sfx("sand_tick", -8.0, clampf(0.92 + float(hits_since_siphon) * 0.12, 0.85, 1.55))

func _award_sand(amount: float) -> void:
	var val: float = maxf(0.0, amount)
	run_sand_harvested += val
	GameState.add_sand(val)

func _on_player_throw_attempt(_world_pos: Vector2, dir: int) -> void:
	if game_phase != Phase.FIGHT or not varek.can_be_thrown():
		return
	var dmg: float = GameState.get_player_base_damage() * 2.15
	varek.apply_damage(dmg, 40.0, float(dir) * 180.0, "torso")
	_award_sand((12.0 + dmg * 0.25) * GameState.get_sand_yield_mult() * GameState.get_cycle_sand_mult())
	trigger_slowmo(0.30, 0.30)
	hitstop_frames = 7
	add_shake(0.62)
	AudioSynth.play_sfx("hit_heavy", 1.5, 0.82)
	hud.add_popup(_world_to_hud(varek.position + Vector2(0.0, -86.0)), "THROW!", Color(1.0, 0.86, 0.32), 1.3)

func _on_player_strike_segment(a: Vector2, b: Vector2, radius: float, spec: FrameData.AttackSpec, _weapon_id: String, enchant_id: String) -> void:
	if game_phase != Phase.FIGHT or varek.state == VarekBoss.State.DEAD:
		return
	var hit_zone: String = SkeletonRig.test_strike_vs_hurtboxes(a, b, radius, varek.get_hurtboxes())
	if hit_zone == "":
		return

	hud.skip_clash()
	varek.skip_intro()
	player.on_attack_connected(spec)

	var dmg: float = GameState.get_player_base_damage() * spec.damage_mult
	var poise_dmg: float = spec.poise_dmg * GameState.get_player_poise_mult()
	var is_head_hit: bool = (hit_zone == "head")
	var is_shatter: bool = false

	if is_head_hit:
		dmg *= 1.60
		poise_dmg *= 1.50
		trigger_slowmo(0.32, 0.26)
		cam_zoom_punch = 0.07

	if varek.state == VarekBoss.State.STAGGERED or varek.state == VarekBoss.State.COLLAPSED:
		dmg *= 1.50
	if varek.is_chilled() and spec.is_heavy:
		dmg *= 2.5
		is_shatter = true
		varek.chill_timer = 0.0
		trigger_slowmo(0.38, 0.25)
		AudioSynth.play_sfx("cryo_shatter", 2.0, 1.0)
		hud.add_popup(_world_to_hud(varek.position + Vector2(0.0, -112.0)), "SHATTER!", Color(0.38, 0.95, 1.0), 1.35)

	var v_hbs: Dictionary = varek.get_hurtboxes()
	var zone_rect: Rect2 = v_hbs[hit_zone] as Rect2
	var seg_mid: Vector2 = (a + b) * 0.5
	var impact_pos: Vector2 = Vector2(
		clampf(seg_mid.x, zone_rect.position.x, zone_rect.end.x),
		clampf(seg_mid.y, zone_rect.position.y, zone_rect.end.y)
	)
	var dmg_res: Dictionary = varek.apply_damage(dmg, poise_dmg, float(player.facing) * spec.knockback.x, hit_zone, impact_pos)

	run_combo += 1
	run_combo_timer = 2.1
	if run_combo > run_best_combo:
		run_best_combo = run_combo
	if run_combo > GameState.best_combo:
		GameState.best_combo = run_combo

	if enchant_id == "pyre":
		sand_world.ignite_area(varek.position.x, 42.0)
		varek.apply_burn_visual(1.8)
		AudioSynth.play_sfx("pyre_ignite", -4.0, 1.0)
	elif enchant_id == "cryo":
		sand_world.freeze_area(varek.position.x, 40.0)
		varek.apply_chill(3.2)

	# 10-20 fight paced Sand yield per hit!
	var base_sand: float = (2.2 + dmg * 0.20) * GameState.get_sand_yield_mult() * GameState.get_cycle_sand_mult()
	if is_head_hit:
		base_sand *= 1.45
	if varek.state == VarekBoss.State.STAGGERED or varek.state == VarekBoss.State.COLLAPSED:
		base_sand *= 1.35
	if is_shatter:
		base_sand *= 1.65
	_award_sand(base_sand)

	hits_since_siphon += 1
	if hits_since_siphon >= 3 or (hits_since_siphon >= 2 and sand_world.settled_grain_count >= 55) or sand_world.settled_grain_count >= 120:
		hits_since_siphon = 0
		sand_world.trigger_rolling_siphon(_get_vessel_world_pos(), 0.82)

	hitstop_frames = maxi(hitstop_frames, spec.hitstop + (2 if is_head_hit or is_shatter else 0))
	add_shake(0.24 + (0.22 if spec.is_heavy else 0.0) + (0.20 if is_head_hit else 0.0))
	if spec.is_ex or is_shatter or is_head_hit:
		trigger_flash(Color(1.0, 0.88, 0.48) if not is_shatter else Color(0.45, 0.94, 1.0), 0.20)
	elif spec.is_heavy:
		trigger_flash(Color.WHITE, 0.10)

	if spec.is_heavy:
		AudioSynth.play_sfx("hit_cleave" if spec.weapon == "greatsword" else "hit_heavy", 1.0, 1.0)
	else:
		AudioSynth.play_sfx("hit_light", -1.0, 1.0 + float(run_combo % 5) * 0.04)

	var hud_pt: Vector2 = _world_to_hud(impact_pos)
	if is_head_hit:
		hud.add_popup(hud_pt + Vector2(0.0, -18.0), "HEAD HIT!", Color(1.0, 0.92, 0.28), 1.32)
		hud.add_popup(hud_pt + Vector2(0.0, -4.0), "%d" % int(roundf(dmg)), Color(1.0, 0.84, 0.28), 1.15)
	else:
		var num_col: Color = Color(0.42, 0.95, 1.0) if is_shatter else (Color(1.0, 0.86, 0.30) if spec.is_heavy else Color(1.0, 0.96, 0.90))
		hud.add_popup(hud_pt + Vector2(0.0, -12.0), str(int(roundf(dmg))), num_col, 1.18 if spec.is_heavy else 0.95)
	hud.add_popup(hud_pt + Vector2(12.0, 2.0), "+%s" % GameState.format_num(base_sand), Color(1.0, 0.72, 0.32), 0.75)

	if bool(dmg_res["defeated"]):
		return

func _on_boss_strike_segment(a: Vector2, b: Vector2, radius: float, damage: float, telegraph: String, zone_type: String, cause_id: String, knock_vec: Vector2, knockdown: bool) -> void:
	if game_phase != Phase.FIGHT or player.state == FighterPlayer.State.DEAD:
		return
	var hit_zone: String = SkeletonRig.test_strike_vs_hurtboxes(a, b, radius, player.get_hurtboxes())
	if hit_zone == "":
		return

	if player.is_invulnerable():
		player.ex_meter = minf(100.0, player.ex_meter + 6.0)
		hud.add_popup(_world_to_hud(player.position + Vector2(0.0, -46.0)), "EVADE!", Color(0.45, 0.94, 1.0), 0.92)
		return

	if player.is_parry_active() and telegraph == "gold":
		run_parries += 1
		GameState.total_parries += 1
		player.on_perfect_parry()
		varek.on_parried()
		var parry_sand: float = (16.0 * (4.0 / 3.0 if GameState.has_move("parry_mastery") else 1.0)) * GameState.get_sand_yield_mult() * GameState.get_cycle_sand_mult()
		_award_sand(parry_sand)
		sand_world.spawn_sand_burst(varek.position + Vector2(0.0, -64.0), 22, Vector2(float(player.facing), -0.35), 55.0, 140.0, sand_world.get_default_sand_mat(), 0.7)
		sand_world.trigger_rolling_siphon(_get_vessel_world_pos(), 0.75)
		hitstop_frames = 9
		trigger_slowmo(0.42, 0.22)
		add_shake(0.72)
		trigger_flash(Color(1.0, 0.90, 0.36), 0.34)
		cam_zoom_punch = 0.08
		AudioSynth.play_sfx("parry_clang", 2.0, 1.0)
		hud.show_banner("PARRY! +%s SAND" % GameState.format_num(parry_sand), Color(1.0, 0.90, 0.28), 1.05)
		hud.add_popup(_world_to_hud(player.position + Vector2(0.0, -52.0)), "PARRY!", Color(1.0, 0.94, 0.32), 1.45)
		return

	var can_auto_block: bool = (telegraph != "crimson") and (
		(zone_type == "low" and player.is_auto_blocking_low()) or
		(zone_type != "low" and player.is_auto_blocking_high())
	)
	if can_auto_block:
		var knock_dir: float = -1.0 if varek.position.x > player.position.x else 1.0
		player.on_blocked_hit(16.0, damage * 0.22, knock_dir)
		add_shake(0.22)
		hud.add_popup(_world_to_hud(player.position + Vector2(0.0, -46.0)), "BLOCK", Color(0.84, 0.86, 0.92), 0.9)
		return

	var final_dmg: float = damage * (1.25 if hit_zone == "head" else 1.0)
	run_no_hit_time = 0.0
	run_combo = 0
	GameState.last_death_cause = cause_id
	player.take_damage(final_dmg, knock_vec, hit_zone, knockdown)
	add_shake(0.55)
	trigger_flash(Color(1.0, 0.18, 0.18), 0.24)
	hitstop_frames = 5
	hud.add_popup(_world_to_hud(player.position + Vector2(0.0, -48.0)), "-%d" % int(roundf(final_dmg)), Color(1.0, 0.34, 0.30), 1.15)

func add_shake(amount: float) -> void:
	shake_trauma = clampf(shake_trauma + amount, 0.0, 1.0)

func trigger_flash(col: Color, alpha: float) -> void:
	flash_color = col
	flash_alpha = maxf(flash_alpha, alpha)

func _physics_process(delta: float) -> void:
	_bg_time += delta
	if siphon_sfx_cooldown > 0.0:
		siphon_sfx_cooldown = maxf(0.0, siphon_sfx_cooldown - delta)

	if game_phase == Phase.CRUCIBLE and Input.is_action_just_pressed("quick_rematch"):
		start_new_run()
		return

	if hud.clash_timer > 0.0 and (
		Input.is_action_just_pressed("move_left") or
		Input.is_action_just_pressed("move_right") or
		Input.is_action_just_pressed("attack_light") or
		Input.is_action_just_pressed("attack_heavy") or
		Input.is_action_just_pressed("parry_block")
	):
		hud.skip_clash()
		varek.skip_intro()

	for m: Dictionary in ash_motes:
		var mp: Vector2 = m["pos"]
		mp += (m["vel"] as Vector2) * delta
		if mp.x < 30.0:
			mp.x = ARENA_W - 30.0
		if mp.y > FLOOR_Y - 40.0:
			mp.y = 14.0
			mp.x = randf_range(40.0, ARENA_W - 40.0)
		m["pos"] = mp

	if _demo_mode:
		_step_demo_capture()
	elif _bot_mode:
		_step_boss_kill_bot()

	flash_alpha = maxf(0.0, flash_alpha - delta * 2.2)
	shake_trauma = maxf(0.0, shake_trauma - delta * 3.1)
	cam_zoom_punch = lerpf(cam_zoom_punch, 0.0, clampf(delta * 5.5, 0.0, 1.0))

	var eff_dt: float = delta
	if slowmo_timer > 0.0:
		slowmo_timer = maxf(0.0, slowmo_timer - delta)
		eff_dt = delta * slowmo_scale
		if slowmo_timer == 0.0:
			slowmo_scale = 1.0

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
			player.touch_dir_vec = touch.dir_vec
			player.touch_hold_block = touch.holding_block
			player.step_tick(eff_dt, varek.position.x, varek.can_be_thrown())
			varek.step_tick(eff_dt, player.position)
			_step_molten_waves(eff_dt)
			sand_world.step_simulation(delta)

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

	# --- DYNAMIC WIDE SF2 CAMERA ---
	var sep: float = absf(player.position.x - varek.position.x)
	var base_zoom: float = clampf(lerpf(1.02, 0.84, clampf((sep - 110.0) / 360.0, 0.0, 1.0)) + cam_zoom_punch, 0.82, 1.12)
	cam.zoom = cam.zoom.lerp(Vector2(base_zoom, base_zoom), clampf(delta * 8.0, 0.0, 1.0))
	var half_view_w: float = 240.0 / maxf(0.5, cam.zoom.x)
	var mid_x: float = (player.position.x + varek.position.x) * 0.5
	var clamped_x: float = clampf(mid_x, half_view_w, ARENA_W - half_view_w)
	var shake_mag: float = shake_trauma * shake_trauma * 8.5
	cam.position = Vector2(
		lerpf(cam.position.x, clamped_x, clampf(delta * 9.0, 0.0, 1.0)) + randf_range(-shake_mag, shake_mag),
		ARENA_H * 0.5 + randf_range(-shake_mag, shake_mag)
	)

	_push_hud_state()
	queue_redraw()

func _step_molten_waves(dt: float) -> void:
	for i: int in range(molten_waves.size() - 1, -1, -1):
		var w: Dictionary = molten_waves[i]
		var wx: float = float(w["x"]) + float(w["dir"]) * float(w["speed"]) * dt
		var life: float = float(w["life"]) - dt
		w["x"] = wx
		w["life"] = life
		if life <= 0.0 or wx < 40.0 or wx > ARENA_W - 40.0:
			molten_waves.remove_at(i)
			continue
		if not bool(w["hit_done"]):
			var wave_box: Rect2 = Rect2(wx - 10.0, FLOOR_Y - 22.0, 20.0, 22.0)
			if wave_box.intersects(player.get_hurtbox()):
				w["hit_done"] = true
				if player.is_invulnerable():
					hud.add_popup(_world_to_hud(player.position + Vector2(0.0, -44.0)), "EVADE!", Color(0.45, 0.94, 1.0), 0.9)
				else:
					GameState.last_death_cause = "fire_wave"
					run_no_hit_time = 0.0
					player.take_damage(varek.base_damage * 0.85, Vector2(float(w["dir"]) * 125.0, -90.0), "legs", true)
					add_shake(0.42)
					trigger_flash(Color(1.0, 0.36, 0.12), 0.22)

func _process_boss_dune_hazards() -> void:
	if varek.state == VarekBoss.State.DEAD:
		return
	var hz: Dictionary = sand_world.sample_hazard_at(varek.position.x, 26.0)
	if int(hz["pyre_count"]) >= 4:
		var burn_dmg: float = maxf(2.0, GameState.get_player_base_damage() * 0.24)
		varek.apply_burn_visual(0.6)
		varek.apply_damage(burn_dmg, 0.0, 0.0, "legs")
		hud.add_popup(_world_to_hud(varek.position + Vector2(randf_range(-10.0, 10.0), -98.0)), str(int(roundf(burn_dmg))), Color(1.0, 0.48, 0.14), 0.78)
	if int(hz["cryo_count"]) >= 4:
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
	# --- REAL CC0 GOTHICVANIA CHURCH CATHEDRAL STAGE (860px WIDE) ---
	draw_rect(Rect2(-120.0, -80.0, ARENA_W + 240.0, ARENA_H + 160.0), Color(0.09, 0.075, 0.12))

	# Repeating cathedral nave wall bays (scale 1.25x for towering gothic scale!)
	var wall_tint: Color = Color(0.86, 0.80, 0.90, 1.0)
	var bay_sequence: Array[Texture2D] = [
		TEX_TORCH_WALL,
		TEX_WINDOW,
		TEX_GARGOYLE,
		TEX_ALTAR,
		TEX_GARGOYLE,
		TEX_WINDOW,
		TEX_TORCH_WALL,
	]
	var wx_cursor: float = -24.0
	for tex: Texture2D in bay_sequence:
		var tw: float = float(tex.get_width()) * 1.15
		var th: float = float(tex.get_height()) * 1.22
		draw_texture_rect(tex, Rect2(wx_cursor, FLOOR_Y - th, tw, th), false, wall_tint)
		wx_cursor += tw

	# Arched side doors flanking the wide arena ends
	draw_texture_rect(TEX_ARCH_DOOR, Rect2(26.0, FLOOR_Y - 120.0, 60.0, 120.0), false, Color(0.75, 0.70, 0.82))
	draw_texture_rect(TEX_ARCH_DOOR, Rect2(ARENA_W - 86.0, FLOOR_Y - 120.0, 60.0, 120.0), false, Color(0.75, 0.70, 0.82))

	# Subtle stone balustrade railing along background floor edge
	for rx: int in range(80, int(ARENA_W) - 100, 160):
		draw_texture_rect(TEX_BALUSTRADE, Rect2(float(rx), FLOOR_Y - 46.0, 76.0, 48.0), false, Color(0.68, 0.62, 0.76, 0.78))

	# Towering skull-carved Gothicvania lantern columns (spaced cleanly across 860px!)
	for cx: float in [150.0, 430.0, 710.0]:
		var cw: float = float(TEX_COLUMN.get_width()) * 0.96
		var ch: float = float(TEX_COLUMN.get_height()) * 1.28
		draw_texture_rect(TEX_COLUMN, Rect2(cx - cw * 0.5, FLOOR_Y - ch, cw, ch), false, Color(0.78, 0.72, 0.84))
		# Subtle warm lantern flicker glow
		var fl: float = 0.75 + 0.25 * sin(_bg_time * 10.0 + cx)
		draw_circle(Vector2(cx - 26.0, FLOOR_Y - 110.0), 16.0 * fl, Color(1.0, 0.44, 0.14, 0.12))
		draw_circle(Vector2(cx + 26.0, FLOOR_Y - 110.0), 16.0 * fl, Color(1.0, 0.44, 0.14, 0.12))

	# Subtle dark atmospheric scrim behind fighting plane so SF2 silhouettes pop!
	draw_rect(Rect2(-120.0, -80.0, ARENA_W + 240.0, FLOOR_Y + 80.0), Color(0.05, 0.03, 0.07, 0.28))

	# Minimal distant ambient dust specks (only 8 total!)
	for m: Dictionary in ash_motes:
		draw_circle(m["pos"] as Vector2, float(m["size"]) * 0.5, Color(0.92, 0.80, 0.66, float(m["alpha"])))

	# --- REAL CC0 GOTHICVANIA CRACKED STONE FLOOR SLABS ---
	var floor_tiles: Array[Texture2D] = [TEX_FLOOR_A, TEX_FLOOR_B, TEX_FLOOR_C]
	var ti: int = 0
	for fx: int in range(-64, int(ARENA_W) + 96, 48):
		var ft: Texture2D = floor_tiles[ti % 3]
		draw_texture_rect(ft, Rect2(float(fx), FLOOR_Y - 2.0, 50.0, 48.0), false, Color(0.86, 0.82, 0.92))
		ti += 1
	draw_rect(Rect2(-120.0, FLOOR_Y + 44.0, ARENA_W + 240.0, 120.0), Color(0.07, 0.05, 0.09))

	# Side fortress edge shadow borders
	draw_rect(Rect2(-120.0, -80.0, 152.0, ARENA_H + 160.0), Color(0.04, 0.03, 0.05, 0.92))
	draw_rect(Rect2(ARENA_W - 32.0, -80.0, 152.0, ARENA_H + 160.0), Color(0.04, 0.03, 0.05, 0.92))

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

	if flash_alpha > 0.01:
		var fc: Color = flash_color
		fc.a = flash_alpha
		draw_rect(Rect2(-120.0, -80.0, ARENA_W + 240.0, ARENA_H + 160.0), fc)

func _step_demo_capture() -> void:
	_demo_frame += 1
	if _demo_frame == 14:
		hud.skip_clash()
		varek.skip_intro()
		GameState.add_sand(1400.0)
		GameState.buy_stat("attack_power")
		GameState.buy_stat("max_hp")
		GameState.buy_weapon("greatsword")
		GameState.buy_enchant("pyre")
		player.reset_for_fight()
		player.swap_weapon()
		player.position = Vector2(390.0, FLOOR_Y)
		varek.position = Vector2(476.0, FLOOR_Y)
	elif _demo_frame == 48:
		player.queue_buffered_action("kick")
		var knee_pt: Vector2 = varek.position + (varek._joints["r_knee"] as Vector2)
		var chest_pt: Vector2 = varek.position + (varek._joints["chest"] as Vector2)
		varek.apply_damage(varek.max_hp * 0.14, 25.0, 35.0, "legs", knee_pt)
		varek.apply_damage(varek.max_hp * 0.12, 20.0, 35.0, "torso", chest_pt)
		hud.add_popup(_world_to_hud(knee_pt + Vector2(-6.0, -14.0)), "CHUNK!", Color(1.0, 0.86, 0.28), 1.25)
	elif _demo_frame == 62:
		var img_c: Image = get_viewport().get_texture().get_image()
		if img_c != null:
			img_c.save_png(_demo_dir.path_join("sf2_combat.png"))
		crucible.open_overlay(false, {
			"harvested": 140.0,
			"parries": 3,
			"best_combo": 7,
			"boss_hp_pct": 74.0,
		})
		crucible.show_tab("tree")
		touch.set_controls_visible(false)
	elif _demo_frame == 72:
		var img_t: Image = get_viewport().get_texture().get_image()
		if img_t != null:
			img_t.save_png(_demo_dir.path_join("sf2_skilltree.png"))
		crucible.show_tab("armory")
	elif _demo_frame == 82:
		var img_a: Image = get_viewport().get_texture().get_image()
		if img_a != null:
			img_a.save_png(_demo_dir.path_join("sf2_armory.png"))
		GameState.reset_save()
		get_tree().quit()

func _setup_bot_act1() -> void:
	# Act 1: Early Attempt #2 player (32 Sand banked from Attempt #1, Iron Gauntlets only)
	GameState.reset_save()
	GameState.attempts = 1
	GameState.sand = 32.0
	GameState.total_sand_earned = 32.0
	GameState.selected_cycle = 1
	_bot_act1_hits = 0
	_bot_retreat_frames = 0
	_bot_burst_left = 2
	_bot_mistakes_left = 0
	_bot_attack_cd = 0
	_bot_crucible_frames = 0
	_bot_last_telegraph_key = -1

func _setup_bot_act2() -> void:
	# Act 2: Legal Boss-1-capped climber build (Run ~9, NO Tier-2 locked moves!)
	GameState.reset_save()
	GameState.attempts = 9
	GameState.selected_cycle = 1
	GameState.highest_cycle_unlocked = 1
	GameState.stat_levels["attack_power"] = 4
	GameState.stat_levels["attack_speed"] = 2
	GameState.stat_levels["poise_break"] = 3
	GameState.stat_levels["max_hp"] = 5
	GameState.stat_levels["stamina"] = 3
	GameState.stat_levels["sand_yield"] = 4
	GameState.unlocked_moves["cancel_chains"] = true
	GameState.unlocked_moves["dash_strike"] = true
	GameState.unlocked_moves["parry_mastery"] = true
	GameState.unlocked_weapons["gauntlets"] = true
	GameState.unlocked_weapons["greatsword"] = true
	GameState.equipped_weapons = ["gauntlets", "greatsword"]
	GameState.unlocked_enchants["pyre"] = true
	GameState.weapon_enchants["gauntlets"] = "none"
	GameState.weapon_enchants["greatsword"] = "pyre"
	_bot_crucible_frames = 0
	_bot_retreat_frames = 0
	_bot_burst_left = 2
	_bot_mistakes_left = 2
	_bot_attack_cd = 0
	_bot_swap_done_p2 = false
	_bot_last_telegraph_key = -1
	_bot_swings = 0

func _step_boss_kill_bot() -> void:
	_bot_frame += 1
	if _bot_frame > 3400:
		print("BOT_TIMEOUT act=%d boss_hp=%.1f player_hp=%.1f parries=%d" % [_bot_act, varek.hp, player.hp, run_parries])
		GameState.reset_save()
		get_tree().quit()
		return

	# Handle Crucible phases between Act 1 -> Act 2 and after Act 2 Victory
	if game_phase == Phase.CRUCIBLE:
		_bot_crucible_frames += 1
		touch.dir_vec = Vector2.ZERO
		if _bot_act == 1:
			if _bot_crucible_frames == 20:
				crucible.demo_select_node("attack_power")
			elif _bot_crucible_frames == 52:
				crucible.demo_buy_selected()
			elif _bot_crucible_frames == 82:
				crucible.demo_select_node("shatter_finisher")
			elif _bot_crucible_frames >= 124:
				print("BOT_ACT1_DONE harvested=%.0f sand_now=%.0f" % [run_sand_harvested, GameState.sand])
				_bot_act = 2
				_setup_bot_act2()
				start_new_run()
			return
		else:
			if not run_is_victory:
				print("BOT_ACT2_FAILED boss_hp=%.1f player_hp=%.1f parries=%d" % [varek.hp, player.hp, run_parries])
				GameState.reset_save()
				get_tree().quit()
				return
			if _bot_crucible_frames == 35:
				crucible.demo_select_node("shatter_finisher")
			elif _bot_crucible_frames == 75:
				if GameState.sand >= GameState.get_move_cost("shatter_finisher"):
					crucible.demo_buy_selected()
				else:
					crucible.demo_select_node("attack_power")
					crucible.demo_buy_selected()
			elif _bot_crucible_frames == 135:
				crucible.show_tab("armory")
			elif _bot_crucible_frames >= 185:
				print("BOT_ACT2_VICTORY harvested=%.0f parries=%d best_combo=%d frame=%d" % [run_sand_harvested, run_parries, run_best_combo, _bot_frame])
				GameState.reset_save()
				get_tree().quit()
			return

	if game_phase != Phase.FIGHT:
		touch.dir_vec = Vector2.ZERO
		return

	if _bot_attack_cd > 0:
		_bot_attack_cd -= 1
	if _bot_retreat_frames > 0:
		_bot_retreat_frames -= 1

	var dx: float = varek.position.x - player.position.x
	var abs_dx: float = absf(dx)
	var dir_to_boss: float = 1.0 if dx >= 0.0 else -1.0

	# --- ACT 1: Fresh beginner learning Attempt #2 (lands a few pokes, fails to parry, gets crushed!) ---
	if _bot_act == 1:
		if _bot_frame < 40:
			touch.dir_vec = Vector2.ZERO
			return
		# Greedy beginner tries to hit Varek 4 times so banked+harvested Sand exceeds 40 for Iron Edge Lv.1
		if abs_dx > 66.0:
			touch.dir_vec = Vector2(dir_to_boss, 0.0)
			return
		if _bot_act1_hits < 4 and _bot_attack_cd <= 0 and varek.active_telegraph == "":
			_bot_act1_hits += 1
			touch.dir_vec = Vector2.ZERO
			player.queue_buffered_action("weapon" if _bot_act1_hits % 2 == 1 else "kick")
			_bot_attack_cd = 18
			return
		# Stands in melee hesitating — never parries Gold or rolls Crimson so Varek teaches the lesson!
		if varek.active_telegraph != "" and abs_dx < 106.0:
			touch.dir_vec = Vector2.ZERO
			return
		touch.dir_vec = Vector2(dir_to_boss, 0.0) if abs_dx > 50.0 else Vector2.ZERO
		return

	# --- ACT 2: Human-paced learning duel (spacing, mistakes, real parries, Phase 2 swap, gritty win!) ---
	if _bot_crucible_frames == 0 and hud.clash_timer > 1.4:
		touch.dir_vec = Vector2.ZERO
		return

	# Respect Phase 2 roar: step back and pull out Pyre Greatsword!
	if varek.state == VarekBoss.State.PHASE2_ROAR:
		if not _bot_swap_done_p2:
			_bot_swap_done_p2 = true
			player.queue_buffered_action("swap")
		touch.dir_vec = Vector2(-dir_to_boss, 0.0) if abs_dx < 145.0 else Vector2.ZERO
		return

	var low_hp: bool = player.hp < player.max_hp * 0.36
	if low_hp:
		_bot_mistakes_left = 0

	# Track new enemy telegraphs so beginner makes at most 2 real mistakes early, then adapts!
	var tkey: int = int(varek.state)
	var skip_defense_for_mistake: bool = false
	if varek.active_telegraph != "" and abs_dx < 134.0:
		if tkey != _bot_last_telegraph_key and varek.state_frame <= 4:
			_bot_last_telegraph_key = tkey
			if _bot_mistakes_left > 0 and player.hp > player.max_hp * 0.52:
				_bot_mistakes_left -= 1
				skip_defense_for_mistake = true
		if skip_defense_for_mistake:
			touch.dir_vec = Vector2.ZERO
			return
		if varek.active_telegraph == "gold" and abs_dx < 120.0 and varek.state_frame >= 10:
			player.queue_buffered_action("parry")
			_bot_retreat_frames = 0
			_bot_burst_left = 3
			touch.dir_vec = Vector2.ZERO
			return
		elif varek.active_telegraph == "crimson" and abs_dx < 132.0 and varek.state_frame >= 13:
			touch.dir_vec = Vector2(-dir_to_boss if low_hp else dir_to_boss, 1.0)
			return
		elif varek.active_telegraph == "cyan" and abs_dx < 130.0 and varek.state_frame >= 8:
			touch.dir_vec = Vector2(dir_to_boss, -1.0)
			if not player.on_ground and not low_hp:
				player.queue_buffered_action("weapon")
			return
		touch.dir_vec = Vector2.ZERO
		return
	else:
		_bot_last_telegraph_key = -1

	# Punish STAGGERED or COLLAPSED decisively (varied 2-3 hit punish, not endless uppercut spam)
	if varek.state == VarekBoss.State.STAGGERED or varek.state == VarekBoss.State.COLLAPSED:
		if abs_dx > 82.0:
			touch.dir_vec = Vector2(dir_to_boss, 0.0)
			return
		if _bot_attack_cd <= 0:
			_bot_swings += 1
			var m_idx: int = _bot_swings % 3
			if m_idx == 0:
				touch.dir_vec = Vector2.ZERO
				player.queue_buffered_action("weapon")
				_bot_attack_cd = 17
			elif m_idx == 1:
				touch.dir_vec = Vector2(dir_to_boss, 0.0)
				player.queue_buffered_action("weapon")
				_bot_attack_cd = 20
			else:
				touch.dir_vec = Vector2(0.0, 1.0)
				player.queue_buffered_action("kick")
				_bot_attack_cd = 20
		return

	# Breathing room between exchanges — lets Varek walk & swing back!
	if _bot_retreat_frames > 0:
		if abs_dx < 132.0:
			touch.dir_vec = Vector2(-dir_to_boss, 0.0)
		else:
			touch.dir_vec = Vector2.ZERO
		return

	# Defensive posture when low HP until Varek commits & gets parried/recovers
	if low_hp and varek.state != VarekBoss.State.RECOVER and abs_dx < 105.0 and _bot_burst_left <= 0:
		touch.dir_vec = Vector2(-dir_to_boss, 0.0)
		return

	# Approach into poke range cleanly
	if abs_dx > 76.0:
		touch.dir_vec = Vector2(dir_to_boss, 0.0)
		return

	# Human-paced 2-hit burst with 18-22f gaps, then back off to neutral!
	if _bot_attack_cd <= 0:
		_bot_swings += 1
		var c_idx: int = _bot_swings % 4
		if c_idx == 0:
			touch.dir_vec = Vector2.ZERO
			player.queue_buffered_action("weapon")
			_bot_attack_cd = 18
		elif c_idx == 1:
			touch.dir_vec = Vector2.ZERO
			player.queue_buffered_action("kick")
			_bot_attack_cd = 19
		elif c_idx == 2:
			touch.dir_vec = Vector2(dir_to_boss, 0.0)
			player.queue_buffered_action("weapon")
			_bot_attack_cd = 22
		else:
			touch.dir_vec = Vector2(0.0, 1.0)
			player.queue_buffered_action("kick")
			_bot_attack_cd = 20
		_bot_burst_left -= 1
		if _bot_burst_left <= 0:
			_bot_retreat_frames = 44
			_bot_burst_left = 2
	else:
		touch.dir_vec = Vector2.ZERO

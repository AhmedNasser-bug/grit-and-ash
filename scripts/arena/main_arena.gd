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
const STAGE_BACKDROPS: Dictionary = {
	"res://assets/stage/stage_spire.png": preload("res://assets/stage/stage_spire.png"),
	"res://assets/stage/stage_belfry.png": preload("res://assets/stage/stage_belfry.png"),
	"res://assets/stage/stage_courtyard.png": preload("res://assets/stage/stage_courtyard.png"),
	"res://assets/stage/stage_throne.png": preload("res://assets/stage/stage_throne.png"),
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
var volt_arcs: Array[Dictionary] = []
var boss_shards: Array[Dictionary] = []
var hit_sparks: Array[Dictionary] = []
var ash_motes: Array[Dictionary] = []
var _bg_time: float = 0.0
var touch_pad_pref: bool = true

# Beta 1.0 Gauntlet & Endless Aura Mode
var endless_wave: int = 1
var current_mutator: Dictionary = {"id": "none", "label": "STANDARD", "aura": 1.0}
var aura_score: float = 0.0
var last_aura_rank: String = "D"
var pending_next_boss: bool = false
var next_boss_timer: float = 0.0
var _gauntlet_boss_idx: int = 0
var _bot_sera_timer: int = 0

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
	varek.boss_ai_adapted.connect(_on_boss_ai_adapted)
	varek.boss_shard_fired.connect(_on_boss_shard_fired)

	sand_world.siphon_grain_arrived.connect(_on_siphon_grain_arrived)
	touch.action_triggered.connect(_on_touch_action)
	touch.double_tap_dir.connect(_on_touch_double_tap)
	hud.touch_toggle_requested.connect(_on_touch_toggle)
	hud.surrender_requested.connect(_on_surrender_requested)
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
	pending_next_boss = false
	next_boss_timer = 0.0
	aura_score = 0.0
	last_aura_rank = "D"
	endless_wave = 1
	molten_waves.clear()
	volt_arcs.clear()
	boss_shards.clear()
	hit_sparks.clear()

	_gauntlet_boss_idx = GameState.current_boss_index
	if GameState.game_mode == "endless":
		_gauntlet_boss_idx = 0
		current_mutator = BossRoster.get_mutator(endless_wave)
	else:
		current_mutator = BossRoster.get_mutator(1)

	sand_world.set_cycle_material(GameState.selected_cycle)
	var b_def: Dictionary = BossRoster.get_boss(_gauntlet_boss_idx)
	sand_world.set_boss_sand_color(b_def.get("sand_color", Color(0.76, 0.30, 0.18)) as Color)
	sand_world.clear_world()
	sand_world.seed_ambient_dunes()

	player.reset_for_fight()
	player.input_enabled = true
	varek.load_boss_profile(_gauntlet_boss_idx, endless_wave if GameState.game_mode == "endless" else 0, String(current_mutator["id"]))

	crucible.close_overlay()
	touch.set_controls_visible(touch_pad_pref)
	hud.visible = true
	hud.set_touch_enabled_visual(touch_pad_pref)
	var mtag: String = ("W%d ENDLESS" % endless_wave) if GameState.game_mode == "endless" else ("BOSS %d/%d" % [_gauntlet_boss_idx + 1, BossRoster.count()])
	hud.set_boss_meta(_gauntlet_boss_idx, String(b_def["name"]), mtag, String(current_mutator.get("label", "")))

	cam.position = Vector2((player.position.x + varek.position.x) * 0.5, ARENA_H * 0.5)
	cam.zoom = Vector2(0.95, 0.95)

	hud.show_clash(BossRoster.get_clash_lines(_gauntlet_boss_idx, GameState.attempts), 2.15)
	_push_hud_state()
	queue_redraw()

func advance_to_next_boss() -> void:
	pending_next_boss = false
	molten_waves.clear()
	volt_arcs.clear()
	boss_shards.clear()
	hit_sparks.clear()
	if GameState.game_mode == "endless":
		endless_wave += 1
		if endless_wave > GameState.endless_best_wave:
			GameState.endless_best_wave = endless_wave
		_gauntlet_boss_idx = (endless_wave - 1) % BossRoster.count()
		current_mutator = BossRoster.get_mutator(endless_wave)
	else:
		if _gauntlet_boss_idx + 1 < BossRoster.count():
			_gauntlet_boss_idx += 1
			GameState.current_boss_index = _gauntlet_boss_idx
		else:
			_gauntlet_boss_idx = 0
			GameState.current_boss_index = 0
			GameState.selected_cycle = mini(GameState.highest_cycle_unlocked, GameState.selected_cycle + 1)
		current_mutator = BossRoster.get_mutator(1)

	var next_b: Dictionary = BossRoster.get_boss(_gauntlet_boss_idx)
	sand_world.set_boss_sand_color(next_b.get("sand_color", Color(0.76, 0.30, 0.18)) as Color)
	sand_world.clear_world()
	sand_world.seed_ambient_dunes()

	# Heal +45% HP & full stamina surge between gauntlet bosses!
	player.hp = minf(player.max_hp, player.hp + player.max_hp * 0.45)
	player.stamina = player.max_stamina
	player.position = Vector2(290.0, FLOOR_Y)
	player.velocity = Vector2.ZERO
	player.input_enabled = true
	varek.load_boss_profile(_gauntlet_boss_idx, endless_wave if GameState.game_mode == "endless" else 0, String(current_mutator["id"]))
	var mtag: String = ("W%d ENDLESS" % endless_wave) if GameState.game_mode == "endless" else ("BOSS %d/%d" % [_gauntlet_boss_idx + 1, BossRoster.count()])
	hud.set_boss_meta(_gauntlet_boss_idx, String(next_b["name"]), mtag, String(current_mutator.get("label", "")))
	hud.show_clash(BossRoster.get_clash_lines(_gauntlet_boss_idx, GameState.attempts), 1.9)
	game_phase = Phase.FIGHT
	AudioSynth.play_sfx("boss_transition", 1.5, 1.0)
	_push_hud_state()

func get_aura_rank() -> Dictionary:
	if aura_score >= 220.0: return {"lbl": "SSS", "mult": 2.40, "col": Color(1.0, 0.36, 0.86)}
	if aura_score >= 145.0: return {"lbl": "SS", "mult": 1.90, "col": Color(1.0, 0.84, 0.24)}
	if aura_score >= 95.0:  return {"lbl": "S", "mult": 1.55, "col": Color(1.0, 0.56, 0.18)}
	if aura_score >= 55.0:  return {"lbl": "A", "mult": 1.30, "col": Color(0.36, 0.90, 1.0)}
	if aura_score >= 28.0:  return {"lbl": "B", "mult": 1.15, "col": Color(0.56, 0.90, 0.44)}
	if aura_score >= 12.0:  return {"lbl": "C", "mult": 1.05, "col": Color(0.84, 0.82, 0.78)}
	return {"lbl": "D", "mult": 1.00, "col": Color(0.68, 0.64, 0.60)}

func _add_aura_style(pts: float) -> void:
	aura_score = minf(300.0, aura_score + pts)
	var r: Dictionary = get_aura_rank()
	var rl: String = String(r["lbl"])
	if rl != last_aura_rank:
		last_aura_rank = rl
		if rl in ["S", "SS", "SSS"]:
			AudioSynth.play_sfx("aura_rank_up", 0.0, 1.05)

func _on_boss_ai_adapted(tag: String) -> void:
	hud.add_popup(_world_to_hud(varek.position + Vector2(0.0, -116.0)), tag, Color(1.0, 0.46, 0.32), 0.92)

func _on_boss_shard_fired(origin: Vector2, dir: float, speed: float, dmg: float, col: Color) -> void:
	boss_shards.append({
		"pos": origin,
		"dir": dir,
		"speed": speed,
		"dmg": dmg,
		"color": col,
		"life": 2.4,
		"hit": false,
	})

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

func _on_surrender_requested() -> void:
	if game_phase != Phase.FIGHT:
		return
	run_is_victory = false
	GameState.record_death("surrender", varek.get_hp_pct())
	hud.show_banner("RETREATED TO CRUCIBLE", Color(1.0, 0.72, 0.36), 0.9)
	_begin_siphon_transition(0.55)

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
	trigger_slowmo(0.65, 0.25)
	add_shake(0.95)
	trigger_flash(Color(1.0, 0.90, 0.52), 0.50)
	cam_zoom_punch = 0.10
	AudioSynth.play_sfx("boss_defeat", 2.5, 1.0)
	sand_world.spawn_sand_burst(varek.position + Vector2(0.0, -56.0), 36, Vector2(0.0, -0.5), 60.0, 165.0, sand_world.get_default_sand_mat(), PI)
	var cur_b: Dictionary = BossRoster.get_boss(_gauntlet_boss_idx)
	var rank_m: float = float(get_aura_rank()["mult"])
	var victory_bonus: float = roundf(220.0 * GameState.get_sand_yield_mult() * GameState.get_cycle_sand_mult() * rank_m)
	_award_sand(victory_bonus)
	GameState.record_boss_kill(_gauntlet_boss_idx)
	var next_i: int = (_gauntlet_boss_idx + 1) % BossRoster.count()
	var interlude: Array = cur_b.get("interlude", ["The titan shatters.", "Another challenger stirs..."]) as Array
	var i_lines: Array[String] = [String(interlude[0]), String(interlude[1])]
	hud.show_banner("%s SHATTERED! +%s" % [String(cur_b["short_name"]), GameState.format_num(victory_bonus)], Color(1.0, 0.88, 0.32), 1.65)
	hud.show_interlude(i_lines, next_i, 2.0)
	# Seamless Continuous Gauntlet: keep pushing straight to the next boss until you die!
	pending_next_boss = true
	next_boss_timer = 1.95
	game_phase = Phase.SIPHON_WAIT
	player.input_enabled = false
	sand_world.start_siphon(_get_vessel_world_pos())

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
	var is_crit: bool = randf() < GameState.get_crit_chance()

	# Active Boss Guard & Riposte (Kaelen / Malakor / Endless waves)!
	if varek.state == VarekBoss.State.GUARD and not spec.is_ex:
		dmg *= 0.20
		poise_dmg *= 0.25
		varek.apply_damage(dmg, poise_dmg, float(player.facing) * 20.0, "torso")
		AudioSynth.play_sfx("block_thud", 1.5, 0.92)
		hud.add_popup(_world_to_hud(varek.position + Vector2(0.0, -76.0)), "GUARDED!", Color(0.92, 0.92, 1.0), 1.08)
		varek.ai.record_player_action("light")
		if varek.boss_index >= 3:
			varek.state = VarekBoss.State.COMBO_1_HIGH
			varek.state_frame = 0
		return

	varek.ai.record_player_action("heavy" if spec.is_heavy else "light")
	if is_crit:
		dmg *= 1.85
		AudioSynth.play_sfx("crit_slash", 0.5, 1.12)

	if is_head_hit:
		dmg *= 1.60
		poise_dmg *= 1.50 * GameState.get_shock_mult()
		trigger_slowmo(0.32, 0.26)
		cam_zoom_punch = 0.07

	if varek.state == VarekBoss.State.STAGGERED or varek.state == VarekBoss.State.COLLAPSED:
		dmg *= (1.85 if GameState.has_move("titan_execution") else 1.50)
	if varek.is_chilled() and spec.is_heavy:
		dmg *= 2.5 * GameState.get_elemental_mult()
		is_shatter = true
		varek.chill_timer = 0.0
		trigger_slowmo(0.38, 0.25)
		AudioSynth.play_sfx("cryo_shatter", 2.0, 1.0)
		hud.add_popup(_world_to_hud(varek.position + Vector2(0.0, -112.0)), "SHATTER!", Color(0.38, 0.95, 1.0), 1.35)

	# Blood-Siphon HP leech!
	var leech_pct: float = GameState.get_blood_siphon_pct()
	if leech_pct > 0.0:
		player.hp = minf(player.max_hp, player.hp + maxf(1.0, dmg * leech_pct))

	var v_hbs: Dictionary = varek.get_hurtboxes()
	var zone_rect: Rect2 = v_hbs[hit_zone] as Rect2
	var seg_mid: Vector2 = (a + b) * 0.5
	var impact_pos: Vector2 = Vector2(
		clampf(seg_mid.x, zone_rect.position.x, zone_rect.end.x),
		clampf(seg_mid.y, zone_rect.position.y, zone_rect.end.y)
	)
	var dmg_res: Dictionary = varek.apply_damage(dmg, poise_dmg, float(player.facing) * spec.knockback.x, hit_zone, impact_pos)
	hit_sparks.append({"pos": impact_pos, "color": Color(1.0, 0.90, 0.42) if is_crit else Color(1.0, 0.96, 0.86), "life": 0.14, "max_life": 0.14, "size": 16.0 if (spec.is_heavy or is_crit) else 10.0})

	run_combo += 1
	run_combo_timer = 2.1
	if run_combo > run_best_combo:
		run_best_combo = run_combo
	if run_combo > GameState.best_combo:
		GameState.best_combo = run_combo

	_add_aura_style(4.0 + (5.0 if is_crit else 0.0) + (4.0 if spec.is_finisher else 0.0))
	var ar: Dictionary = get_aura_rank()
	var aura_earn: float = (0.8 + (0.6 if is_head_hit else 0.0)) * GameState.get_aura_mult() * float(ar["mult"]) * float(current_mutator.get("aura", 1.0))
	GameState.add_aura(aura_earn)

	if enchant_id == "pyre":
		sand_world.ignite_area(varek.position.x, 42.0)
		varek.apply_burn_visual(1.8)
		AudioSynth.play_sfx("pyre_ignite", -4.0, 1.0)
	elif enchant_id == "cryo":
		sand_world.freeze_area(varek.position.x, 40.0)
		varek.apply_chill(3.2)
	elif enchant_id == "volt":
		sand_world.electrify_area(varek.position.x, 46.0)
		AudioSynth.play_sfx("volt_arc", -3.0, 1.0)
		var arc_to: Vector2 = varek.position + Vector2(randf_range(-28.0, 28.0), randf_range(-105.0, -24.0))
		volt_arcs.append({"a": impact_pos, "b": arc_to, "life": 0.18, "max_life": 0.18})
		varek.apply_damage(dmg * 0.22 * GameState.get_elemental_mult(), 4.0, 0.0, "torso", arc_to)
	elif enchant_id == "venom":
		sand_world.corrode_area(varek.position.x, 44.0)
		varek.apply_damage(dmg * 0.18 * GameState.get_elemental_mult(), 2.0, 0.0, "legs", impact_pos)
		AudioSynth.play_sfx("venom_hiss", -4.0, 1.2)

	var combo_bonus: float = (1.0 + float(GameState.get_stat_level("magnet_siphon")) * 0.15) if run_combo >= 5 else 1.0
	var base_sand: float = (2.2 + dmg * 0.20) * GameState.get_sand_yield_mult() * GameState.get_cycle_sand_mult() * float(ar["mult"]) * combo_bonus * GameState.get_armor_shear_mult()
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
			if not player.on_ground:
				varek.set_player_context(true)
			else:
				varek.set_player_context(false)
			if player.state == FighterPlayer.State.ROLL_FWD or player.state == FighterPlayer.State.ROLL_BACK:
				if player.state_frame == 1:
					varek.ai.record_player_action("roll")
			elif player.state == FighterPlayer.State.PARRY_ACTIVE and player.state_frame == 1:
				varek.ai.record_player_action("parry")
			player.step_tick(eff_dt, varek.position.x, varek.can_be_thrown())
			varek.step_tick(eff_dt, player.position)
			player.enforce_body_separation(varek.position.x, 42.0)
			_step_molten_waves(eff_dt)
			_step_beta_fx(eff_dt)
			sand_world.step_simulation(delta)
			aura_score = maxf(0.0, aura_score - delta * 4.5)

			hazard_tick_counter += 1
			if hazard_tick_counter >= 10:
				hazard_tick_counter = 0
				_process_boss_dune_hazards()

		touch.update_state(
			player.ex_meter >= 100.0,
			GameState.equipped_weapons.size() >= 2 and GameState.equipped_weapons[1] != "",
			varek.active_telegraph == "gold"
		)
	elif game_phase == Phase.SIPHON_WAIT:
		sand_world.step_simulation(delta)
		_step_beta_fx(delta)
		if pending_next_boss:
			next_boss_timer -= delta
			if next_boss_timer <= 0.0:
				advance_to_next_boss()
		else:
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

func _step_beta_fx(dt: float) -> void:
	for i: int in range(volt_arcs.size() - 1, -1, -1):
		var va: Dictionary = volt_arcs[i]
		va["life"] = float(va["life"]) - dt
		if float(va["life"]) <= 0.0:
			volt_arcs.remove_at(i)
	for i: int in range(hit_sparks.size() - 1, -1, -1):
		var hs: Dictionary = hit_sparks[i]
		hs["life"] = float(hs["life"]) - dt
		if float(hs["life"]) <= 0.0:
			hit_sparks.remove_at(i)
	for i: int in range(boss_shards.size() - 1, -1, -1):
		var sh: Dictionary = boss_shards[i]
		var sp: Vector2 = (sh["pos"] as Vector2) + Vector2(float(sh["dir"]) * float(sh["speed"]) * dt, 0.0)
		sh["pos"] = sp
		sh["life"] = float(sh["life"]) - dt
		if float(sh["life"]) <= 0.0 or sp.x < 20.0 or sp.x > ARENA_W - 20.0:
			boss_shards.remove_at(i)
			continue
		if not bool(sh["hit"]) and Rect2(sp - Vector2(8.0, 5.0), Vector2(16.0, 10.0)).intersects(player.get_hurtbox()):
			sh["hit"] = true
			if player.is_invulnerable():
				hud.add_popup(_world_to_hud(player.position + Vector2(0.0, -44.0)), "EVADE!", Color(0.45, 0.94, 1.0), 0.9)
			else:
				player.take_damage(float(sh["dmg"]), Vector2(float(sh["dir"]) * 120.0, -60.0), "torso", false)
				add_shake(0.32)

func _push_hud_state() -> void:
	var ar: Dictionary = get_aura_rank()
	hud.set_aura_meta(GameState.aura, String(ar["lbl"]), ar["col"] as Color)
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
	# --- PER-BOSS PIXELATED STAGE BACKDROP (860px WIDE) ---
	draw_rect(Rect2(-120.0, -80.0, ARENA_W + 240.0, ARENA_H + 160.0), Color(0.07, 0.055, 0.10))
	var b_def: Dictionary = BossRoster.get_boss(_gauntlet_boss_idx)
	var stage_path: String = String(b_def.get("stage_path", ""))
	if stage_path != "" and STAGE_BACKDROPS.has(stage_path):
		var st_tex: Texture2D = STAGE_BACKDROPS[stage_path] as Texture2D
		# Tile/stretch smoothly across 860px wide fighting chamber while preserving crisp dark stone floor
		draw_texture_rect(st_tex, Rect2(-20.0, -10.0, ARENA_W + 40.0, ARENA_H + 20.0), false, Color(0.92, 0.90, 0.98))
		draw_rect(Rect2(-120.0, -80.0, ARENA_W + 240.0, FLOOR_Y + 80.0), Color(0.04, 0.025, 0.07, 0.24))
		draw_rect(Rect2(-120.0, FLOOR_Y + 34.0, ARENA_W + 240.0, 120.0), Color(0.06, 0.045, 0.08))
		for m: Dictionary in ash_motes:
			draw_circle(m["pos"] as Vector2, float(m["size"]) * 0.6, (b_def.get("sand_color", Color.WHITE) as Color) * Color(1, 1, 1, float(m["alpha"]) * 1.4))
	else:
		# Real CC0 Gothicvania Church layered stage for Boss #1 Varek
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
		draw_texture_rect(TEX_ARCH_DOOR, Rect2(26.0, FLOOR_Y - 120.0, 60.0, 120.0), false, Color(0.75, 0.70, 0.82))
		draw_texture_rect(TEX_ARCH_DOOR, Rect2(ARENA_W - 86.0, FLOOR_Y - 120.0, 60.0, 120.0), false, Color(0.75, 0.70, 0.82))
		for rx: int in range(80, int(ARENA_W) - 100, 160):
			draw_texture_rect(TEX_BALUSTRADE, Rect2(float(rx), FLOOR_Y - 46.0, 76.0, 48.0), false, Color(0.68, 0.62, 0.76, 0.78))
		for cx: float in [150.0, 430.0, 710.0]:
			var cw: float = float(TEX_COLUMN.get_width()) * 0.96
			var ch: float = float(TEX_COLUMN.get_height()) * 1.28
			draw_texture_rect(TEX_COLUMN, Rect2(cx - cw * 0.5, FLOOR_Y - ch, cw, ch), false, Color(0.78, 0.72, 0.84))
			var fl: float = 0.75 + 0.25 * sin(_bg_time * 10.0 + cx)
			draw_circle(Vector2(cx - 26.0, FLOOR_Y - 110.0), 16.0 * fl, Color(1.0, 0.44, 0.14, 0.12))
			draw_circle(Vector2(cx + 26.0, FLOOR_Y - 110.0), 16.0 * fl, Color(1.0, 0.44, 0.14, 0.12))
		draw_rect(Rect2(-120.0, -80.0, ARENA_W + 240.0, FLOOR_Y + 80.0), Color(0.05, 0.03, 0.07, 0.28))
		for m: Dictionary in ash_motes:
			draw_circle(m["pos"] as Vector2, float(m["size"]) * 0.5, Color(0.92, 0.80, 0.66, float(m["alpha"])))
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

	# Volt chain-lightning arcs
	for va: Dictionary in volt_arcs:
		var a_pt: Vector2 = va["a"] as Vector2
		var b_pt: Vector2 = va["b"] as Vector2
		var vf: float = clampf(float(va["life"]) / float(va["max_life"]), 0.0, 1.0)
		var mid1: Vector2 = a_pt.lerp(b_pt, 0.35) + Vector2(randf_range(-10.0, 10.0), randf_range(-10.0, 10.0))
		var mid2: Vector2 = a_pt.lerp(b_pt, 0.70) + Vector2(randf_range(-10.0, 10.0), randf_range(-10.0, 10.0))
		draw_polyline(PackedVector2Array([a_pt, mid1, mid2, b_pt]), Color(0.72, 0.46, 1.0, vf), 3.2 * vf)
		draw_polyline(PackedVector2Array([a_pt, mid1, mid2, b_pt]), Color(0.95, 0.92, 1.0, vf), 1.4 * vf)

	# Boss crystal/eclipse shard projectiles
	for sh: Dictionary in boss_shards:
		var sp: Vector2 = sh["pos"] as Vector2
		var sd: float = float(sh["dir"])
		var sc: Color = sh["color"] as Color
		draw_colored_polygon(PackedVector2Array([
			sp + Vector2(sd * 14.0, 0.0),
			sp + Vector2(-sd * 8.0, -5.0),
			sp + Vector2(-sd * 8.0, 5.0),
		]), sc)
		draw_circle(sp, 3.0, Color.WHITE)

	# Hit-spark cross flares on impact
	for hs: Dictionary in hit_sparks:
		var hp: Vector2 = hs["pos"] as Vector2
		var hf: float = clampf(float(hs["life"]) / float(hs["max_life"]), 0.0, 1.0)
		var sz: float = float(hs["size"]) * hf
		var hc: Color = hs["color"] as Color
		hc.a = hf
		draw_line(hp + Vector2(-sz, 0.0), hp + Vector2(sz, 0.0), hc, 2.2 * hf)
		draw_line(hp + Vector2(0.0, -sz), hp + Vector2(0.0, sz), hc, 2.2 * hf)
		draw_circle(hp, sz * 0.25, Color(1.0, 1.0, 1.0, hf))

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
	# Beta 1.0 Showcase Build: Evolved SF2 Ronin Hero (Tier 2 Kasa Hat!), Twin Blood-Scythes [VOLT] + Greatsword [PYRE]
	GameState.reset_save()
	GameState.attempts = 6
	GameState.selected_cycle = 1
	GameState.highest_cycle_unlocked = 1
	GameState.stat_levels["attack_power"] = 5
	GameState.stat_levels["attack_speed"] = 3
	GameState.stat_levels["combo_depth"] = 2
	GameState.stat_levels["poise_break"] = 4
	GameState.stat_levels["max_hp"] = 5
	GameState.stat_levels["stamina"] = 4
	GameState.stat_levels["sand_yield"] = 4
	GameState.stat_levels["fighter_rank"] = 2
	GameState.stat_levels["crit_edge"] = 3
	GameState.stat_levels["blood_siphon"] = 2
	GameState.stat_levels["aura_gain"] = 3
	GameState.unlocked_moves["cancel_chains"] = true
	GameState.unlocked_moves["dash_strike"] = true
	GameState.unlocked_moves["parry_mastery"] = true
	GameState.unlocked_weapons["gauntlets"] = true
	GameState.unlocked_weapons["greatsword"] = true
	GameState.unlocked_weapons["scythes"] = true
	GameState.unlocked_weapons["spear"] = true
	GameState.unlocked_weapons["warhammer"] = true
	GameState.unlocked_weapons["chakram"] = true
	GameState.equipped_weapons = ["scythes", "greatsword"]
	GameState.unlocked_enchants["volt"] = true
	GameState.unlocked_enchants["pyre"] = true
	GameState.unlocked_enchants["cryo"] = true
	GameState.unlocked_enchants["venom"] = true
	GameState.weapon_enchants["scythes"] = "volt"
	GameState.weapon_enchants["greatsword"] = "pyre"
	_bot_act = 2
	_bot_sera_timer = 0
	_bot_act1_hits = 0
	_bot_retreat_frames = 0
	_bot_burst_left = 3
	_bot_mistakes_left = 1
	_bot_attack_cd = 0
	_bot_crucible_frames = 0
	_bot_last_telegraph_key = -1
	_bot_swap_done_p2 = false
	_bot_swings = 0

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
	if _bot_frame > 3000:
		print("BOT_TIMEOUT boss=%d boss_hp=%.1f player_hp=%.1f parries=%d" % [_gauntlet_boss_idx, varek.hp, player.hp, run_parries])
		GameState.reset_save()
		get_tree().quit()
		return

	# Once we reach Boss #2 (Sera on the Moonlit Spire!), fight ~7.5s then showcase all Beta Crucible tabs!
	if _gauntlet_boss_idx >= 1 and game_phase == Phase.FIGHT:
		_bot_sera_timer += 1
		if _bot_sera_timer == 260:
			game_phase = Phase.CRUCIBLE
			touch.set_controls_visible(false)
			crucible.open_overlay(true, {
				"harvested": run_sand_harvested,
				"parries": run_parries,
				"best_combo": run_best_combo,
				"boss_hp_pct": varek.get_hp_pct(),
			})
			crucible.show_tab("tree")
			_bot_crucible_frames = 0
			return

	# Showcase 5-Branch Skill Tree -> 6-Weapon Armory -> 5-Boss Chronicle!
	if game_phase == Phase.CRUCIBLE:
		_bot_crucible_frames += 1
		touch.dir_vec = Vector2.ZERO
		if _bot_crucible_frames == 65:
			crucible.show_tab("armory")
		elif _bot_crucible_frames == 130:
			crucible.show_tab("chronicle")
		elif _bot_crucible_frames >= 195:
			print("BOT_BETA_DONE boss=%d harvested=%.0f aura=%.0f parries=%d best_combo=%d frame=%d" % [_gauntlet_boss_idx, run_sand_harvested, GameState.aura, run_parries, run_best_combo, _bot_frame])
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

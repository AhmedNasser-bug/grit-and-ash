class_name SandWorld
extends Node2D

signal siphon_grain_arrived(count: int)

# Wide 860px arena sand grid: 288x90 at 3x scale — heavy, crisp, low-clutter!
const GRID_W: int = 288
const GRID_H: int = 90
const CELL_SCALE: float = 3.0
const WORLD_W: float = 860.0
const WORLD_H: float = 270.0
const FLOOR_Y: float = 236.0
const GRID_FLOOR_Y: int = 79
const LEFT_WALL_X: float = 40.0
const RIGHT_WALL_X: float = 820.0
const GRID_LEFT_X: int = 13
const GRID_RIGHT_X: int = 274

const MAX_PARTICLES: int = 280
const MAX_SETTLED_CELLS: int = 180

enum Mat {
	EMPTY = 0,
	RUST_SAND = 1,
	PYRE_SAND = 2,
	CRYO_SAND = 3,
	MOLTEN_SAND = 4,
	STAR_SAND = 5,
	VOLT_SAND = 6,
	VENOM_SAND = 7,
}

var boss_sand_tint: Color = Color(0.76, 0.30, 0.18)

func set_boss_sand_color(col: Color) -> void:
	boss_sand_tint = col
	_dirty_image = true

var grid_mat: PackedByteArray = PackedByteArray()
var grid_shade: PackedByteArray = PackedByteArray()
var grid_timer: PackedByteArray = PackedByteArray()
var pixel_buf: PackedByteArray = PackedByteArray()

var img: Image
var tex: ImageTexture
var sprite: Sprite2D

# SoA airborne ballistic + concurrent homing siphon pool
var p_active: PackedByteArray = PackedByteArray()
var p_homing: PackedByteArray = PackedByteArray() # 0 = normal falling grain, 1 = flying to wallet!
var p_x: PackedFloat32Array = PackedFloat32Array()
var p_y: PackedFloat32Array = PackedFloat32Array()
var p_vx: PackedFloat32Array = PackedFloat32Array()
var p_vy: PackedFloat32Array = PackedFloat32Array()
var p_mat: PackedByteArray = PackedByteArray()
var p_shade: PackedByteArray = PackedByteArray()
var p_age: PackedFloat32Array = PackedFloat32Array()
var p_cursor: int = 0

var min_active_y: int = GRID_FLOOR_Y
var tick_count: int = 0
var active_grain_count: int = 0
var settled_grain_count: int = 0
var cycle_material: int = Mat.RUST_SAND

# Siphon target (used both by rolling 2-3 hit siphon and end-of-run drain)
var siphoning: bool = false
var siphon_target: Vector2 = Vector2(442.0, 13.0)
var siphon_elapsed: float = 0.0
var siphon_launch_timer: float = 0.0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _dirty_image: bool = true

func _ready() -> void:
	_rng.seed = 9001
	var total_cells: int = GRID_W * GRID_H
	grid_mat.resize(total_cells)
	grid_shade.resize(total_cells)
	grid_timer.resize(total_cells)
	pixel_buf.resize(total_cells * 4)

	p_active.resize(MAX_PARTICLES)
	p_homing.resize(MAX_PARTICLES)
	p_x.resize(MAX_PARTICLES)
	p_y.resize(MAX_PARTICLES)
	p_vx.resize(MAX_PARTICLES)
	p_vy.resize(MAX_PARTICLES)
	p_mat.resize(MAX_PARTICLES)
	p_shade.resize(MAX_PARTICLES)
	p_age.resize(MAX_PARTICLES)

	img = Image.create_empty(GRID_W, GRID_H, false, Image.FORMAT_RGBA8)
	tex = ImageTexture.create_from_image(img)
	sprite = Sprite2D.new()
	sprite.centered = false
	sprite.texture = tex
	sprite.scale = Vector2(CELL_SCALE, CELL_SCALE)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)

	clear_world()

func set_cycle_material(cycle_num: int) -> void:
	if cycle_num <= 1:
		cycle_material = Mat.RUST_SAND
	elif cycle_num == 2:
		cycle_material = Mat.MOLTEN_SAND
	else:
		cycle_material = Mat.STAR_SAND

func get_default_sand_mat() -> int:
	return cycle_material

func clear_world() -> void:
	grid_mat.fill(0)
	grid_shade.fill(0)
	grid_timer.fill(0)
	pixel_buf.fill(0)
	p_active.fill(0)
	p_homing.fill(0)
	min_active_y = GRID_FLOOR_Y
	active_grain_count = 0
	settled_grain_count = 0
	siphoning = false
	siphon_elapsed = 0.0
	siphon_launch_timer = 0.0
	_dirty_image = true
	_flush_image()

func seed_ambient_dunes() -> void:
	for i: int in range(14):
		var wx: float = _rng.randf_range(64.0, 210.0)
		var wy: float = FLOOR_Y - _rng.randf_range(1.0, 6.0)
		_place_settled_world(wx, wy, cycle_material)
	for i: int in range(16):
		var wx: float = _rng.randf_range(650.0, 795.0)
		var wy: float = FLOOR_Y - _rng.randf_range(1.0, 7.0)
		_place_settled_world(wx, wy, cycle_material)
	_dirty_image = true

func _place_settled_world(wx: float, wy: float, mat: int) -> void:
	var gx: int = clampi(int(wx / CELL_SCALE), GRID_LEFT_X, GRID_RIGHT_X - 1)
	var gy: int = clampi(int(wy / CELL_SCALE), 2, GRID_FLOOR_Y - 1)
	var idx: int = gy * GRID_W + gx
	if grid_mat[idx] == Mat.EMPTY:
		grid_mat[idx] = mat
		grid_shade[idx] = _rng.randi_range(0, 255)
		grid_timer[idx] = _init_timer_for_mat(mat)
		settled_grain_count += 1
		if gy < min_active_y:
			min_active_y = gy

func _init_timer_for_mat(mat: int) -> int:
	if mat == Mat.PYRE_SAND:
		return _rng.randi_range(100, 165)
	if mat == Mat.CRYO_SAND:
		return _rng.randi_range(135, 200)
	return 0

func spawn_sand_burst(world_pos: Vector2, count: int, dir: Vector2, speed_min: float, speed_max: float, mat: int = -1, spread_rad: float = 0.72) -> void:
	var use_mat: int = mat if mat >= 1 else cycle_material
	var capped: int = mini(count, 42) # crisp grounded chunks, zero screen clutter
	var base_angle: float = dir.angle() if dir.length_squared() > 0.001 else -PI * 0.5
	for i: int in range(capped):
		var slot: int = p_cursor
		p_cursor = (p_cursor + 1) % MAX_PARTICLES
		if p_active[slot] == 0:
			active_grain_count += 1
		p_active[slot] = 1
		p_homing[slot] = 0
		var ang: float = base_angle + _rng.randf_range(-spread_rad, spread_rad)
		var spd: float = _rng.randf_range(speed_min, speed_max)
		p_x[slot] = clampf(world_pos.x + _rng.randf_range(-4.0, 4.0), LEFT_WALL_X + 2.0, RIGHT_WALL_X - 2.0)
		p_y[slot] = clampf(world_pos.y + _rng.randf_range(-4.0, 4.0), 4.0, FLOOR_Y - 2.0)
		p_vx[slot] = cos(ang) * spd
		p_vy[slot] = sin(ang) * spd - _rng.randf_range(8.0, 32.0)
		p_mat[slot] = use_mat
		p_shade[slot] = _rng.randi_range(0, 255)
		p_age[slot] = 0.0

func disturb_floor(world_x: float, radius_px: float, upward_impulse: float, spread_vx: float, convert_mat: int = -1) -> int:
	var gx_min: int = maxi(GRID_LEFT_X, int((world_x - radius_px) / CELL_SCALE))
	var gx_max: int = mini(GRID_RIGHT_X - 1, int((world_x + radius_px) / CELL_SCALE))
	var gy_min: int = maxi(min_active_y, GRID_FLOOR_Y - 16)
	var kicked: int = 0
	var max_kick: int = 44
	for gy: int in range(gy_min, GRID_FLOOR_Y):
		var row_off: int = gy * GRID_W
		for gx: int in range(gx_min, gx_max + 1):
			if kicked >= max_kick:
				return kicked
			var idx: int = row_off + gx
			var m: int = grid_mat[idx]
			if m == Mat.EMPTY:
				continue
			if _rng.randf() > 0.55:
				continue
			var wx: float = (float(gx) + 0.5) * CELL_SCALE
			var wy: float = (float(gy) + 0.5) * CELL_SCALE
			var dist_frac: float = clampf(absf(wx - world_x) / maxf(1.0, radius_px), 0.0, 1.0)
			grid_mat[idx] = Mat.EMPTY
			grid_timer[idx] = 0
			settled_grain_count = maxi(0, settled_grain_count - 1)
			var use_mat: int = convert_mat if convert_mat >= 1 else m
			var dir_sign: float = 1.0 if wx >= world_x else -1.0
			var slot: int = p_cursor
			p_cursor = (p_cursor + 1) % MAX_PARTICLES
			if p_active[slot] == 0:
				active_grain_count += 1
			p_active[slot] = 1
			p_homing[slot] = 0
			p_x[slot] = wx
			p_y[slot] = wy - 1.0
			p_vx[slot] = dir_sign * _rng.randf_range(0.25, 1.0) * spread_vx + _rng.randf_range(-18.0, 18.0)
			p_vy[slot] = -upward_impulse * _rng.randf_range(0.55, 1.15) * (1.0 - dist_frac * 0.4)
			p_mat[slot] = use_mat
			p_shade[slot] = grid_shade[idx]
			p_age[slot] = 0.0
			kicked += 1
	if kicked > 0:
		_dirty_image = true
	return kicked

func ignite_area(world_x: float, radius_px: float) -> int:
	return _convert_area(world_x, radius_px, Mat.PYRE_SAND)

func freeze_area(world_x: float, radius_px: float) -> int:
	return _convert_area(world_x, radius_px, Mat.CRYO_SAND)

func electrify_area(world_x: float, radius_px: float) -> int:
	return _convert_area(world_x, radius_px, Mat.VOLT_SAND)

func corrode_area(world_x: float, radius_px: float) -> int:
	return _convert_area(world_x, radius_px, Mat.VENOM_SAND)

func _convert_area(world_x: float, radius_px: float, new_mat: int) -> int:
	var gx_min: int = maxi(GRID_LEFT_X, int((world_x - radius_px) / CELL_SCALE))
	var gx_max: int = mini(GRID_RIGHT_X - 1, int((world_x + radius_px) / CELL_SCALE))
	var gy_min: int = maxi(min_active_y, GRID_FLOOR_Y - 16)
	var changed: int = 0
	for gy: int in range(gy_min, GRID_FLOOR_Y):
		var row_off: int = gy * GRID_W
		for gx: int in range(gx_min, gx_max + 1):
			var idx: int = row_off + gx
			var m: int = grid_mat[idx]
			if m != Mat.EMPTY and m != new_mat:
				grid_mat[idx] = new_mat
				grid_timer[idx] = _init_timer_for_mat(new_mat)
				changed += 1
	if changed > 0:
		_dirty_image = true
	return changed

func sample_hazard_at(world_x: float, half_width_px: float) -> Dictionary:
	var gx_min: int = maxi(GRID_LEFT_X, int((world_x - half_width_px) / CELL_SCALE))
	var gx_max: int = mini(GRID_RIGHT_X - 1, int((world_x + half_width_px) / CELL_SCALE))
	var gy_min: int = maxi(min_active_y, GRID_FLOOR_Y - 10)
	var pyre_count: int = 0
	var cryo_count: int = 0
	var volt_count: int = 0
	var venom_count: int = 0
	for gy: int in range(gy_min, GRID_FLOOR_Y):
		var row_off: int = gy * GRID_W
		for gx: int in range(gx_min, gx_max + 1):
			var m: int = grid_mat[row_off + gx]
			if m == Mat.PYRE_SAND:
				pyre_count += 1
			elif m == Mat.CRYO_SAND:
				cryo_count += 1
			elif m == Mat.VOLT_SAND:
				volt_count += 1
			elif m == Mat.VENOM_SAND:
				venom_count += 1
	return {
		"pyre_count": pyre_count,
		"cryo_count": cryo_count,
		"volt_count": volt_count,
		"venom_count": venom_count,
	}

# MID-FIGHT ROLLING SIPHON (sleek <=24 visual streaks, keeps arena clean & lag-free!)
func trigger_rolling_siphon(target_world_pos: Vector2, fraction: float = 0.80) -> int:
	siphon_target = target_world_pos
	var want: int = int(ceilf(float(settled_grain_count) * clampf(fraction, 0.1, 1.0)))
	var launched: int = 0
	if want > 0:
		launched = _launch_settled_batch(want, 1)
	var air_take: int = 0
	for i: int in range(MAX_PARTICLES):
		if p_active[i] == 1 and p_homing[i] == 0 and p_age[i] > 0.18:
			p_homing[i] = 1
			p_age[i] = 0.0
			air_take += 1
			if air_take >= 24:
				break
	return launched + air_take

# END-OF-RUN FULL DRAIN
func start_siphon(target_world_pos: Vector2) -> void:
	siphoning = true
	siphon_target = target_world_pos
	siphon_elapsed = 0.0
	siphon_launch_timer = 0.0
	for i: int in range(MAX_PARTICLES):
		if p_active[i] == 1:
			p_homing[i] = 1
			p_age[i] = 0.0
	_launch_settled_batch(260, 1)

func _launch_settled_batch(max_count: int, as_homing: int) -> int:
	var launched: int = 0
	# Pull from upper/outer grains first so a thin elemental carpet survives on floor
	for gy: int in range(min_active_y, GRID_FLOOR_Y):
		var row_off: int = gy * GRID_W
		for gx: int in range(GRID_LEFT_X, GRID_RIGHT_X):
			var idx: int = row_off + gx
			var m: int = grid_mat[idx]
			if m == Mat.EMPTY:
				continue
			grid_mat[idx] = Mat.EMPTY
			grid_timer[idx] = 0
			settled_grain_count = maxi(0, settled_grain_count - 1)
			var slot: int = p_cursor
			p_cursor = (p_cursor + 1) % MAX_PARTICLES
			if p_active[slot] == 0:
				active_grain_count += 1
			p_active[slot] = 1
			p_homing[slot] = as_homing
			p_x[slot] = (float(gx) + 0.5) * CELL_SCALE
			p_y[slot] = (float(gy) + 0.5) * CELL_SCALE
			p_vx[slot] = _rng.randf_range(-70.0, 70.0)
			p_vy[slot] = _rng.randf_range(-175.0, -70.0)
			p_mat[slot] = m
			p_shade[slot] = grid_shade[idx]
			p_age[slot] = 0.0
			launched += 1
			if launched >= max_count:
				_dirty_image = true
				return launched
	if launched > 0:
		_dirty_image = true
	return launched

func step_simulation(dt: float) -> void:
	tick_count += 1
	if siphoning:
		siphon_elapsed += dt
		siphon_launch_timer += dt
		if siphon_launch_timer >= 0.04 and settled_grain_count > 0:
			siphon_launch_timer = 0.0
			_launch_settled_batch(260, 1)
	_step_particles_unified(dt)
	if not siphoning:
		# Hard cap safeguard: if floor gets crowded, auto-sweep oldest layer to wallet
		if settled_grain_count > MAX_SETTLED_CELLS:
			trigger_rolling_siphon(siphon_target, 0.72)
		if tick_count % 2 == 0:
			_step_cellular_automata()

	if _dirty_image or (tick_count % 2 == 0 and (active_grain_count > 0 or settled_grain_count > 0)):
		_flush_image()

func _step_particles_unified(dt: float) -> void:
	if active_grain_count == 0:
		return
	var gravity: float = 1180.0 # Heavy grounded iron sand — drops straight to the floor!
	var count_alive: int = 0
	var arrived: int = 0

	for i: int in range(MAX_PARTICLES):
		if p_active[i] == 0:
			continue
		p_age[i] += dt

		if p_homing[i] == 1:
			var px: float = p_x[i]
			var py: float = p_y[i]
			var to_t: Vector2 = siphon_target - Vector2(px, py)
			var dist: float = to_t.length()
			if dist < 20.0 or p_age[i] > 0.42:
				p_active[i] = 0
				p_homing[i] = 0
				arrived += 1
				continue
			var dir: Vector2 = to_t / maxf(1.0, dist)
			var vx_h: float = lerpf(p_vx[i], dir.x * 760.0, clampf(dt * 14.0, 0.0, 1.0))
			var vy_h: float = lerpf(p_vy[i], dir.y * 760.0, clampf(dt * 14.0, 0.0, 1.0))
			p_x[i] = clampf(px + vx_h * dt, 0.0, WORLD_W - 1.0)
			p_y[i] = clampf(py + vy_h * dt, 0.0, WORLD_H - 1.0)
			p_vx[i] = vx_h
			p_vy[i] = vy_h
			count_alive += 1
			continue

		if p_age[i] > 1.8:
			p_active[i] = 0
			continue
		var vx: float = p_vx[i] * 0.96
		var vy: float = minf(480.0, p_vy[i] + gravity * dt)
		var nx: float = p_x[i] + vx * dt
		var ny: float = p_y[i] + vy * dt

		if nx < LEFT_WALL_X + 1.0:
			nx = LEFT_WALL_X + 1.0
			vx = absf(vx) * 0.42
		elif nx > RIGHT_WALL_X - 1.0:
			nx = RIGHT_WALL_X - 1.0
			vx = -absf(vx) * 0.42

		var settle: bool = false
		if ny >= FLOOR_Y - 1.0:
			ny = FLOOR_Y - 1.0
			if absf(vy) > 165.0 and _rng.randf() < 0.25:
				vy = -vy * 0.28
				vx *= 0.65
			else:
				settle = true
		else:
			var gx: int = clampi(int(nx / CELL_SCALE), GRID_LEFT_X, GRID_RIGHT_X - 1)
			var gy: int = clampi(int(ny / CELL_SCALE), 0, GRID_FLOOR_Y - 1)
			if grid_mat[gy * GRID_W + gx] != Mat.EMPTY and p_age[i] > 0.08:
				settle = true
				ny = p_y[i]
				nx = p_x[i]

		if settle:
			var sgx: int = clampi(int(nx / CELL_SCALE), GRID_LEFT_X, GRID_RIGHT_X - 1)
			var sgy: int = clampi(int(ny / CELL_SCALE), 1, GRID_FLOOR_Y - 1)
			var placed: bool = false
			for up: int in range(0, 4):
				var ty: int = sgy - up
				if ty < 1:
					break
				var idx: int = ty * GRID_W + sgx
				if grid_mat[idx] == Mat.EMPTY:
					grid_mat[idx] = p_mat[i]
					grid_shade[idx] = p_shade[i]
					grid_timer[idx] = _init_timer_for_mat(p_mat[i])
					settled_grain_count += 1
					if ty < min_active_y:
						min_active_y = ty
					placed = true
					break
			p_active[i] = 0
			if placed:
				_dirty_image = true
			continue

		p_x[i] = nx
		p_y[i] = ny
		p_vx[i] = vx
		p_vy[i] = vy
		count_alive += 1

	active_grain_count = count_alive
	if arrived > 0:
		siphon_grain_arrived.emit(arrived)

func _step_cellular_automata() -> void:
	if settled_grain_count == 0:
		min_active_y = GRID_FLOOR_Y
		return
	var left_to_right: bool = ((tick_count / 2) % 2) == 0
	var new_min_y: int = GRID_FLOOR_Y
	var changed: bool = false

	for y: int in range(GRID_FLOOR_Y - 1, maxi(1, min_active_y - 1), -1):
		var row_off: int = y * GRID_W
		var below_off: int = (y + 1) * GRID_W
		var can_fall: bool = y < GRID_FLOOR_Y - 1
		for step_x: int in range(GRID_LEFT_X, GRID_RIGHT_X):
			var x: int = step_x if left_to_right else (GRID_RIGHT_X - 1 - (step_x - GRID_LEFT_X))
			var idx: int = row_off + x
			var m: int = grid_mat[idx]
			if m == Mat.EMPTY:
				continue
			if y < new_min_y:
				new_min_y = y

			if m == Mat.PYRE_SAND:
				var t: int = grid_timer[idx]
				if t > 0:
					t -= 1
					grid_timer[idx] = t
					if t == 0:
						grid_mat[idx] = cycle_material
						m = cycle_material
						changed = true
					elif _rng.randf() < 0.018:
						var nx_s: int = x + _rng.randi_range(-1, 1)
						if nx_s >= GRID_LEFT_X and nx_s < GRID_RIGHT_X:
							var nidx: int = row_off + nx_s
							var nm: int = grid_mat[nidx]
							if nm == Mat.RUST_SAND or nm == Mat.MOLTEN_SAND or nm == Mat.STAR_SAND:
								grid_mat[nidx] = Mat.PYRE_SAND
								grid_timer[nidx] = _init_timer_for_mat(Mat.PYRE_SAND)
								changed = true
			elif m == Mat.CRYO_SAND:
				var ct: int = grid_timer[idx]
				if ct > 0:
					ct -= 1
					grid_timer[idx] = ct
					if ct == 0:
						grid_mat[idx] = cycle_material
						m = cycle_material
						changed = true

			if not can_fall:
				continue

			var slide_chance: float = 0.25 if m == Mat.CRYO_SAND else 0.94
			var below_idx: int = below_off + x
			if grid_mat[below_idx] == Mat.EMPTY:
				grid_mat[below_idx] = m
				grid_shade[below_idx] = grid_shade[idx]
				grid_timer[below_idx] = grid_timer[idx]
				grid_mat[idx] = Mat.EMPTY
				grid_timer[idx] = 0
				changed = true
				continue

			if _rng.randf() > slide_chance:
				continue

			var dir1: int = -1 if _rng.randf() < 0.5 else 1
			var dir2: int = -dir1
			var x1: int = x + dir1
			var x2: int = x + dir2
			if x1 >= GRID_LEFT_X and x1 < GRID_RIGHT_X and grid_mat[below_off + x1] == Mat.EMPTY:
				var d1_idx: int = below_off + x1
				grid_mat[d1_idx] = m
				grid_shade[d1_idx] = grid_shade[idx]
				grid_timer[d1_idx] = grid_timer[idx]
				grid_mat[idx] = Mat.EMPTY
				grid_timer[idx] = 0
				changed = true
			elif x2 >= GRID_LEFT_X and x2 < GRID_RIGHT_X and grid_mat[below_off + x2] == Mat.EMPTY:
				var d2_idx: int = below_off + x2
				grid_mat[d2_idx] = m
				grid_shade[d2_idx] = grid_shade[idx]
				grid_timer[d2_idx] = grid_timer[idx]
				grid_mat[idx] = Mat.EMPTY
				grid_timer[idx] = 0
				changed = true

	min_active_y = new_min_y
	if changed:
		_dirty_image = true

func _write_pixel(idx: int, mat: int, shade: int, shimmer: int, is_homing: bool = false) -> void:
	var sf: float = float(shade) / 255.0
	var r: int = 0
	var g: int = 0
	var b: int = 0
	if is_homing:
		r = 255; g = 216; b = 104
		pixel_buf[idx] = r; pixel_buf[idx + 1] = g; pixel_buf[idx + 2] = b; pixel_buf[idx + 3] = 255
		return
	match mat:
		Mat.RUST_SAND:
			if shade > 234:
				r = clampi(int(boss_sand_tint.r * 310.0), 0, 255)
				g = clampi(int(boss_sand_tint.g * 310.0), 0, 255)
				b = clampi(int(boss_sand_tint.b * 310.0), 0, 255)
			else:
				var f_s: float = 0.72 + 0.45 * sf
				r = clampi(int(boss_sand_tint.r * 255.0 * f_s), 0, 255)
				g = clampi(int(boss_sand_tint.g * 255.0 * f_s), 0, 255)
				b = clampi(int(boss_sand_tint.b * 255.0 * f_s), 0, 255)
		Mat.VOLT_SAND:
			var vl: int = (shimmer + shade) & 31
			if vl > 22:
				r = 228; g = 212; b = 255
			else:
				r = int(124.0 + 78.0 * sf)
				g = int(76.0 + 62.0 * sf)
				b = 255
		Mat.VENOM_SAND:
			var vn: int = (shimmer + shade) & 31
			if vn > 22:
				r = 148; g = 255; b = 152
			else:
				r = int(42.0 + 48.0 * sf)
				g = int(182.0 + 68.0 * sf)
				b = int(72.0 + 48.0 * sf)
		Mat.PYRE_SAND:
			var fl: int = (shimmer + shade) & 31
			if fl > 22:
				r = 255; g = 236; b = 122
			elif fl > 10:
				r = 255; g = 132; b = 32
			else:
				r = 208; g = 52; b = 18
		Mat.CRYO_SAND:
			var gl: int = (shimmer + shade) & 31
			if gl > 24:
				r = 228; g = 254; b = 255
			else:
				r = int(58.0 + 78.0 * sf)
				g = int(190.0 + 50.0 * sf)
				b = int(226.0 + 29.0 * sf)
		Mat.MOLTEN_SAND:
			r = int(172.0 + 76.0 * sf)
			g = int(96.0 + 72.0 * sf)
			b = int(32.0 + 42.0 * sf)
		Mat.STAR_SAND:
			var st: float = float((shimmer + shade) & 63) / 63.0
			r = int(175.0 + 80.0 * st)
			g = int(138.0 + 85.0 * sf)
			b = int(206.0 + 49.0 * (1.0 - st * 0.4))
		_:
			pixel_buf[idx] = 0; pixel_buf[idx + 1] = 0; pixel_buf[idx + 2] = 0; pixel_buf[idx + 3] = 0
			return
	pixel_buf[idx] = r; pixel_buf[idx + 1] = g; pixel_buf[idx + 2] = b; pixel_buf[idx + 3] = 255

func _flush_image() -> void:
	pixel_buf.fill(0)
	var shimmer: int = tick_count >> 1
	for gy: int in range(min_active_y, GRID_FLOOR_Y):
		var row_off: int = gy * GRID_W
		for gx: int in range(GRID_LEFT_X, GRID_RIGHT_X):
			var cell_idx: int = row_off + gx
			var m: int = grid_mat[cell_idx]
			if m != Mat.EMPTY:
				_write_pixel(cell_idx * 4, m, grid_shade[cell_idx], shimmer)

	if active_grain_count > 0:
		for i: int in range(MAX_PARTICLES):
			if p_active[i] == 0:
				continue
			var gx: int = clampi(int(p_x[i] / CELL_SCALE), 0, GRID_W - 1)
			var gy: int = clampi(int(p_y[i] / CELL_SCALE), 0, GRID_H - 1)
			_write_pixel((gy * GRID_W + gx) * 4, p_mat[i], p_shade[i], shimmer + i, p_homing[i] == 1)

	img.set_data(GRID_W, GRID_H, false, Image.FORMAT_RGBA8, pixel_buf)
	tex.update(img)
	_dirty_image = false

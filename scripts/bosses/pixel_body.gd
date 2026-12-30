class_name BossPixelBody
extends RefCounted

# Bone-bound destructible pixel-art body for Titan-scale bosses.
# Every 1% of Boss Max HP dealt physically erases 1% of the boss's live body pixels
# directly from the exact world impact point (e.g. knee, torso, helm) and returns
# those exact pixel world coordinates so SandWorld drops them onto the floor!

const PIXEL_SIZE: float = 2.0

class Part extends RefCounted:
	var id: String = ""
	var w: int = 8
	var h: int = 8
	var pivot_px: Vector2 = Vector2(4.0, 1.0)
	var start_joint: String = "hip"
	var end_joint: String = "neck"
	var base_alive: PackedByteArray = PackedByteArray()
	var base_rgba: PackedByteArray = PackedByteArray()
	var base_molten: PackedByteArray = PackedByteArray()
	var base_outline: PackedByteArray = PackedByteArray()
	var alive: PackedByteArray = PackedByteArray()
	var rgba: PackedByteArray = PackedByteArray()
	var alive_count: int = 0
	var initial_count: int = 0
	var dirty: bool = false
	var img: Image
	var tex: ImageTexture

var parts: Array[Part] = []
var initial_total_pixels: int = 0
var remaining_pixels: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _palette: Dictionary = {
	"outer": Color(0.46, 0.20, 0.15),
	"core": Color(0.24, 0.11, 0.10),
	"trim": Color(0.68, 0.44, 0.28),
	"molten": Color(1.0, 0.56, 0.14),
	"ghost_edge": Color(0.65, 0.34, 0.26, 0.46),
	"blade": Color(0.56, 0.27, 0.19),
	"blade_edge": Color(1.0, 0.62, 0.24),
}
var _weapon_style: String = "greatsword"

func _init() -> void:
	_rng.seed = 20261229
	_build_parts()
	reset()

func set_boss_palette(pal: Dictionary, w_style: String = "greatsword") -> void:
	_palette = pal.duplicate()
	_weapon_style = w_style
	_build_parts()
	reset()

func _build_parts() -> void:
	parts.clear()
	var outer_c: Color = _palette.get("outer", Color(0.46, 0.20, 0.15)) as Color
	var core_c: Color = _palette.get("core", Color(0.24, 0.11, 0.10)) as Color
	var back_o: Color = outer_c.darkened(0.42)
	var back_c: Color = core_c.darkened(0.35)
	# Painter's order: back legs -> back arm -> torso -> head -> front legs -> front arm
	parts.append(_make_limb("l_thigh", 9, 17, Vector2(4.5, 1.5), "hip", "l_knee", 3.6, 3.0, back_o, back_c, true))
	parts.append(_make_limb("l_shin", 9, 17, Vector2(4.5, 1.5), "l_knee", "l_foot", 3.1, 2.5, back_o.lightened(0.08), back_c, true))
	parts.append(_make_limb("l_uarm", 9, 14, Vector2(4.5, 1.5), "l_sh", "l_elbow", 3.3, 2.7, back_o, back_c, false))
	parts.append(_make_limb("l_farm", 8, 14, Vector2(4.0, 1.5), "l_elbow", "l_hand", 2.8, 2.4, back_o.lightened(0.10), back_c, false))

	parts.append(_make_torso())
	parts.append(_make_head())

	parts.append(_make_limb("r_thigh", 10, 17, Vector2(5.0, 1.5), "hip", "r_knee", 4.0, 3.3, outer_c, core_c, true))
	parts.append(_make_limb("r_shin", 10, 17, Vector2(5.0, 1.5), "r_knee", "r_foot", 3.5, 2.8, outer_c.lightened(0.12), core_c, true))
	parts.append(_make_limb("r_uarm", 10, 14, Vector2(5.0, 1.5), "r_sh", "r_elbow", 3.8, 3.0, outer_c, core_c, false))
	parts.append(_make_limb("r_farm", 9, 14, Vector2(4.5, 1.5), "r_elbow", "r_hand", 3.2, 2.6, outer_c.lightened(0.12), core_c, false))

	initial_total_pixels = 0
	for p: Part in parts:
		initial_total_pixels += p.initial_count
	remaining_pixels = initial_total_pixels

func _finalize_part(p: Part) -> Part:
	var n: int = p.w * p.h
	p.alive.resize(n)
	p.rgba.resize(n * 4)
	p.base_outline.resize(n)
	p.img = Image.create_empty(p.w, p.h, false, Image.FORMAT_RGBA8)
	p.tex = ImageTexture.create_from_image(p.img)
	var cnt: int = 0
	for y: int in range(p.h):
		for x: int in range(p.w):
			var i: int = y * p.w + x
			if p.base_alive[i] == 1:
				cnt += 1
				# Precompute 1px contour mask so carved pixels leave a crisp ghost-outline cue!
				var is_edge: bool = (
					x == 0 or x == p.w - 1 or y == 0 or y == p.h - 1 or
					p.base_alive[i - 1] == 0 or p.base_alive[i + 1] == 0 or
					p.base_alive[i - p.w] == 0 or p.base_alive[i + p.w] == 0
				)
				p.base_outline[i] = 1 if is_edge else 0
	p.initial_count = cnt
	p.alive_count = cnt
	return p

func _set_px(p: Part, x: int, y: int, col: Color, molten: int = 0) -> void:
	if x < 0 or x >= p.w or y < 0 or y >= p.h:
		return
	var idx: int = y * p.w + x
	p.base_alive[idx] = 1
	p.base_molten[idx] = molten
	var off: int = idx * 4
	p.base_rgba[off] = clampi(int(roundf(col.r * 255.0)), 0, 255)
	p.base_rgba[off + 1] = clampi(int(roundf(col.g * 255.0)), 0, 255)
	p.base_rgba[off + 2] = clampi(int(roundf(col.b * 255.0)), 0, 255)
	p.base_rgba[off + 3] = 255

func _make_limb(
	id: String, w: int, h: int, pivot: Vector2,
	s_joint: String, e_joint: String,
	r_top: float, r_bot: float,
	outer_col: Color, core_col: Color, is_leg: bool
) -> Part:
	var p: Part = Part.new()
	p.id = id
	p.w = w
	p.h = h
	p.pivot_px = pivot
	p.start_joint = s_joint
	p.end_joint = e_joint
	var n: int = w * h
	p.base_alive.resize(n)
	p.base_molten.resize(n)
	p.base_rgba.resize(n * 4)

	var max_y: float = float(h - 2)
	for y: int in range(0, h):
		var t: float = clampf(float(y) / maxf(1.0, max_y), 0.0, 1.0)
		var rad: float = lerpf(r_top, r_bot, t)
		for x: int in range(0, w):
			var dx: float = absf((float(x) + 0.5) - pivot.x)
			if dx <= rad:
				var edge: bool = dx > rad - 1.15
				var col: Color = outer_col if edge else core_col
				# Armored knee guard / greave trim band
				if is_leg and y <= 4 and id.ends_with("shin"):
					col = Color(0.46, 0.43, 0.44) if not edge else Color(0.62, 0.56, 0.50)
				elif not is_leg and y <= 3 and id.ends_with("uarm"):
					col = Color(0.42, 0.39, 0.41) # shoulder cap
				var jit: float = _rng.randf_range(-0.04, 0.04)
				_set_px(p, x, y, Color(col.r + jit, col.g + jit * 0.6, col.b + jit * 0.5), 0)
	return _finalize_part(p)

func _make_torso() -> Part:
	var p: Part = Part.new()
	p.id = "torso"
	p.w = 24
	p.h = 26
	# Pivot at hip (bottom-ish of torso so local +Y goes UP when rotated by hip->neck!)
	p.pivot_px = Vector2(12.0, 3.0)
	p.start_joint = "hip"
	p.end_joint = "neck"
	var n: int = p.w * p.h
	p.base_alive.resize(n)
	p.base_molten.resize(n)
	p.base_rgba.resize(n * 4)

	for y: int in range(0, p.h):
		var t: float = clampf((float(y) - 2.0) / 21.0, 0.0, 1.0)
		# Broad V-tapered Titan chestplate & armored pauldrons
		var half_w: float = lerpf(6.5, 11.2, pow(t, 0.72))
		if y < 2:
			half_w = 6.2
		if y > 22:
			half_w = lerpf(11.2, 6.0, (float(y) - 22.0) / 3.0)
		for x: int in range(0, p.w):
			var dx: float = absf((float(x) + 0.5) - p.pivot_px.x)
			if dx <= half_w:
				var is_edge: bool = dx > half_w - 1.3 or y <= 1 or y >= 23
				var is_core: bool = (dx <= 4.2 and y >= 8 and y <= 17)
				var is_trim: bool = (y >= 17 and y <= 20 and dx <= 9.5) or (y == 3 and dx <= 6.2)
				var col: Color
				var molten: int = 0
				if is_core:
					# Glowing molten furnace heart buried inside armor
					var glow: float = 1.0 - (dx / 5.0)
					col = Color(0.98, 0.38 + glow * 0.36, 0.10 + glow * 0.12)
					molten = 1
				elif is_trim:
					col = Color(0.44, 0.40, 0.39)
				elif is_edge:
					col = Color(0.56, 0.25, 0.17)
				else:
					col = Color(0.32, 0.15, 0.13)
				var jit: float = _rng.randf_range(-0.04, 0.04)
				_set_px(p, x, y, Color(col.r + jit, col.g + jit * 0.6, col.b + jit * 0.4), molten)
	return _finalize_part(p)

func _make_head() -> Part:
	var p: Part = Part.new()
	p.id = "head"
	p.w = 18
	p.h = 16
	p.pivot_px = Vector2(9.0, 2.5)
	p.start_joint = "neck"
	p.end_joint = "head"
	var n: int = p.w * p.h
	p.base_alive.resize(n)
	p.base_molten.resize(n)
	p.base_rgba.resize(n * 4)

	for y: int in range(0, 12):
		for x: int in range(3, 15):
			var dx: float = absf((float(x) + 0.5) - 9.0)
			var dy: float = absf((float(y) + 0.5) - 6.0)
			if dx <= 5.5 and dy <= 5.2 and (dx + dy) <= 9.2:
				var edge: bool = dx > 4.2 or dy > 4.0
				var visor: bool = (y >= 6 and y <= 7 and x >= 5 and x <= 12)
				var crown: bool = (y >= 9 and y <= 10)
				var col: Color
				var molten: int = 0
				if visor:
					col = Color(1.0, 0.78, 0.22)
					molten = 1
				elif crown:
					col = Color(0.46, 0.42, 0.42)
				elif edge:
					col = Color(0.56, 0.26, 0.18)
				else:
					col = Color(0.32, 0.16, 0.13)
				_set_px(p, x, y, col, molten)

	# Curved Titan iron horns!
	for i: int in range(4):
		_set_px(p, 2 - mini(2, i / 2), 9 + i, Color(0.52, 0.47, 0.44), 0)
		_set_px(p, 3 - mini(2, i / 2), 9 + i, Color(0.42, 0.37, 0.35), 0)
		_set_px(p, 15 + mini(2, i / 2), 9 + i, Color(0.52, 0.47, 0.44), 0)
		_set_px(p, 14 + mini(2, i / 2), 9 + i, Color(0.42, 0.37, 0.35), 0)

	return _finalize_part(p)

func reset() -> void:
	for p: Part in parts:
		p.alive = p.base_alive.duplicate()
		p.rgba = p.base_rgba.duplicate()
		p.alive_count = p.initial_count
		p.dirty = false
		p.img.set_data(p.w, p.h, false, Image.FORMAT_RGBA8, p.rgba)
		p.tex.update(p.img)
	remaining_pixels = initial_total_pixels

func _get_part_transform(p: Part, joints: Dictionary) -> Dictionary:
	var s_pt: Vector2 = joints[p.start_joint] as Vector2
	var e_pt: Vector2 = joints[p.end_joint] as Vector2
	var d: Vector2 = e_pt - s_pt
	var rot: float = (d.angle() - PI * 0.5) if d.length_squared() > 0.001 else 0.0
	return {
		"origin": s_pt,
		"rot": rot,
		"cos_r": cos(rot),
		"sin_r": sin(rot),
	}

func carve_for_hp(
	new_hp_ratio: float,
	impact_world_pos: Vector2,
	boss_world_pos: Vector2,
	joints: Dictionary
) -> Array[Dictionary]:
	var clamped_ratio: float = clampf(new_hp_ratio, 0.0, 1.0)
	var target_rem: int = 0 if clamped_ratio <= 0.0 else int(roundf(float(initial_total_pixels) * clamped_ratio))
	var to_carve: int = clampi(remaining_pixels - target_rem, 0, remaining_pixels)
	var carved_out: Array[Dictionary] = []
	if to_carve <= 0:
		return carved_out

	# Gather all remaining live pixels scored by distance from exact impact point (e.g. knee!)
	var candidates: Array[Dictionary] = []
	for pi: int in range(parts.size()):
		var p: Part = parts[pi]
		if p.alive_count <= 0:
			continue
		var xf: Dictionary = _get_part_transform(p, joints)
		var origin: Vector2 = boss_world_pos + (xf["origin"] as Vector2)
		var cr: float = float(xf["cos_r"])
		var sr: float = float(xf["sin_r"])
		for py: int in range(p.h):
			var ly: float = (float(py) + 0.5 - p.pivot_px.y) * PIXEL_SIZE
			var row_off: int = py * p.w
			for px: int in range(p.w):
				var idx: int = row_off + px
				if p.alive[idx] == 0:
					continue
				var lx: float = (float(px) + 0.5 - p.pivot_px.x) * PIXEL_SIZE
				var wx: float = origin.x + (lx * cr - ly * sr)
				var wy: float = origin.y + (lx * sr + ly * cr)
				var dx: float = wx - impact_world_pos.x
				var dy: float = wy - impact_world_pos.y
				# Tiny organic bite noise so craters look like jagged blade chunks
				var jag: float = float(((px * 73 + py * 151 + pi * 31) & 15) - 7) * 1.4
				var score: float = dx * dx + dy * dy + jag
				candidates.append({
					"s": score,
					"pi": pi,
					"idx": idx,
					"wx": wx,
					"wy": wy,
					"m": p.base_molten[idx],
				})

	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["s"]) < float(b["s"])
	)

	var take: int = mini(to_carve, candidates.size())
	var emit_stride: int = maxi(1, int(ceilf(float(take) / 26.0))) # crisp heavy chunks, zero clutter!
	for i: int in range(take):
		var c: Dictionary = candidates[i]
		var part: Part = parts[int(c["pi"])]
		var idx: int = int(c["idx"])
		part.alive[idx] = 0
		var roff: int = idx * 4
		if part.base_outline[idx] == 1:
			var ge: Color = _palette.get("ghost_edge", Color(0.65, 0.34, 0.26, 0.46)) as Color
			part.rgba[roff] = clampi(int(roundf(ge.r * 255.0)), 0, 255)
			part.rgba[roff + 1] = clampi(int(roundf(ge.g * 255.0)), 0, 255)
			part.rgba[roff + 2] = clampi(int(roundf(ge.b * 255.0)), 0, 255)
			part.rgba[roff + 3] = clampi(int(roundf(ge.a * 255.0)), 0, 255)
		else:
			# Faint translucent smoke interior lets background show through craters
			part.rgba[roff] = 42
			part.rgba[roff + 1] = 24
			part.rgba[roff + 2] = 30
			part.rgba[roff + 3] = 38
		part.alive_count = maxi(0, part.alive_count - 1)
		part.dirty = true
		remaining_pixels = maxi(0, remaining_pixels - 1)
		if i % emit_stride == 0:
			carved_out.append({
				"pos": Vector2(float(c["wx"]), float(c["wy"])),
				"molten": int(c["m"]) == 1,
			})

	# Upload only the modified part textures!
	for p: Part in parts:
		if p.dirty:
			p.img.set_data(p.w, p.h, false, Image.FORMAT_RGBA8, p.rgba)
			p.tex.update(p.img)
			p.dirty = false

	return carved_out

func draw_body(canvas: CanvasItem, joints: Dictionary, opts: Dictionary) -> void:
	var scale_h: float = float(opts.get("scale_h", 2.72))
	var flash: bool = bool(opts.get("flash", false))
	var phase: int = int(opts.get("phase", 1))
	var chilled: bool = bool(opts.get("chilled", false))
	var collapsed: bool = bool(opts.get("collapsed", false))
	var anim_time: float = float(opts.get("anim_time", 0.0))

	var hip: Vector2 = joints["hip"] as Vector2
	var chest: Vector2 = joints["chest"] as Vector2
	var w_base: Vector2 = joints["weapon_base"] as Vector2
	var w_tip: Vector2 = joints["weapon_tip"] as Vector2
	var w_dir: Vector2 = joints["weapon_dir"] as Vector2

	# Contact shadow
	var sh_pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(14):
		var ang: float = TAU * float(i) / 14.0
		sh_pts.append(Vector2(hip.x * 0.5 + cos(ang) * 30.0, sin(ang) * 5.2))
	canvas.draw_colored_polygon(sh_pts, Color(0.0, 0.0, 0.0, 0.52))

	# Phase 2 heat glow behind eroded Titan body
	if phase == 2 and not flash:
		canvas.draw_circle(chest, 38.0 + sin(anim_time * 14.0) * 3.5, Color(1.0, 0.34, 0.08, 0.17))

	var tint: Color = Color.WHITE
	if flash:
		tint = Color(2.4, 2.4, 2.4, 1.0)
	elif chilled:
		tint = Color(0.66, 0.92, 1.08, 1.0)
	elif phase == 2:
		tint = Color(1.18, 0.92, 0.80, 1.0)

	# Draw every destructible bone-bound pixel part (always draws ghost silhouette even when 0 alive!)
	for p: Part in parts:
		var xf: Dictionary = _get_part_transform(p, joints)
		canvas.draw_set_transform(xf["origin"] as Vector2, float(xf["rot"]), Vector2.ONE)
		var dest_rect: Rect2 = Rect2(-p.pivot_px * PIXEL_SIZE, Vector2(float(p.w), float(p.h)) * PIXEL_SIZE)
		canvas.draw_texture_rect(p.tex, dest_rect, false, tint)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Boss signature weapon along weapon bone (dimmed/ghosted once collapsed!)
	var wp: Vector2 = Vector2(-w_dir.y, w_dir.x) * (3.6 * scale_h * 0.58)
	var b_base: Color = _palette.get("blade", Color(0.56, 0.28, 0.20)) as Color
	var b_edge: Color = _palette.get("blade_edge", Color(1.0, 0.62, 0.24)) as Color
	var b_col: Color = b_base if phase == 1 else b_edge
	if collapsed:
		b_col = Color(b_base.r * 0.65, b_base.g * 0.65, b_base.b * 0.65, 0.60)
	if flash:
		b_col = Color.WHITE
	if _weapon_style == "warhammer":
		canvas.draw_line(w_base - w_dir * 12.0, w_tip, Color(0.32, 0.24, 0.18) if not flash else Color.WHITE, 4.4)
		var mh: PackedVector2Array = PackedVector2Array([
			w_tip + wp * 2.2 - w_dir * 10.0,
			w_tip + wp * 2.2 + w_dir * 12.0,
			w_tip - wp * 2.2 + w_dir * 12.0,
			w_tip - wp * 2.2 - w_dir * 10.0,
		])
		canvas.draw_colored_polygon(mh, b_col)
		if phase == 2 and not flash:
			canvas.draw_polyline(mh, b_edge, 2.2)
	elif _weapon_style == "scythes":
		canvas.draw_line(w_base - w_dir * 10.0, w_tip, Color(0.28, 0.26, 0.34) if not flash else Color.WHITE, 3.0)
		var sy: PackedVector2Array = PackedVector2Array([
			w_tip,
			w_tip + w_dir * 14.0 + wp * 2.4,
			w_tip - w_dir * 6.0 + wp * 4.4,
			w_tip - w_dir * 8.0 + wp * 2.0,
		])
		canvas.draw_colored_polygon(sy, b_col)
		if not flash:
			canvas.draw_line(w_tip, w_tip - w_dir * 6.0 + wp * 4.4, b_edge, 2.0)
	elif _weapon_style == "spear":
		canvas.draw_line(w_base - w_dir * 16.0, w_tip, Color(0.38, 0.30, 0.26) if not flash else Color.WHITE, 3.2)
		var sp: PackedVector2Array = PackedVector2Array([
			w_tip + w_dir * 22.0,
			w_tip + wp * 1.4,
			w_tip - w_dir * 6.0,
			w_tip - wp * 1.4,
		])
		canvas.draw_colored_polygon(sp, b_col)
		if not flash:
			canvas.draw_line(w_tip - w_dir * 4.0, w_tip + w_dir * 22.0, b_edge, 2.0)
	else:
		var blade: PackedVector2Array = PackedVector2Array([
			w_base + wp,
			w_tip + wp * 0.72,
			w_tip + w_dir * 12.0,
			w_tip - wp * 0.72,
			w_base - wp,
		])
		canvas.draw_colored_polygon(blade, b_col)
		var g_col: Color = Color(0.32, 0.28, 0.26) if not flash else Color.WHITE
		canvas.draw_line(w_base + wp * 2.2, w_base - wp * 2.2, g_col, 3.8)
		canvas.draw_line(w_base, w_base - w_dir * 16.0, g_col, 3.2)
		canvas.draw_circle(w_base - w_dir * 18.0, 3.2, (_palette.get("trim", Color(0.76, 0.56, 0.26)) as Color) if not flash else Color.WHITE)
		if phase == 2 and not flash:
			canvas.draw_line(w_base, w_tip, b_edge, 2.4)

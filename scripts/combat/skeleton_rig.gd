class_name SkeletonRig
extends RefCounted

# 12-joint articulated 2D martial-arts skeleton inspired by Shadow Fight 2.
# Angles are in degrees relative to straight DOWN (0 = down, +90 = forward, -90 = back, 180 = up).

class Pose extends RefCounted:
	var hip_offset: Vector2 = Vector2.ZERO # local offset in facing space (x = forward, y = down)
	var torso_deg: float = 175.0           # ~straight up leaning slightly forward
	var head_deg: float = 178.0
	var l_sh_deg: float = 28.0
	var l_el_deg: float = 108.0
	var r_sh_deg: float = 42.0
	var r_el_deg: float = 118.0
	var l_hip_deg: float = -18.0
	var l_kn_deg: float = 8.0
	var r_hip_deg: float = 22.0
	var r_kn_deg: float = 28.0
	var weapon_deg: float = 128.0
	var use_left_hand: bool = false

	static func make(
		hip_x: float, hip_y: float,
		torso: float, head: float,
		l_sh: float, l_el: float,
		r_sh: float, r_el: float,
		l_hip: float, l_kn: float,
		r_hip: float, r_kn: float,
		wpn: float
	) -> Pose:
		var p: Pose = Pose.new()
		p.hip_offset = Vector2(hip_x, hip_y)
		p.torso_deg = torso
		p.head_deg = head
		p.l_sh_deg = l_sh
		p.l_el_deg = l_el
		p.r_sh_deg = r_sh
		p.r_el_deg = r_el
		p.l_hip_deg = l_hip
		p.l_kn_deg = l_kn
		p.r_hip_deg = r_hip
		p.r_kn_deg = r_kn
		p.weapon_deg = wpn
		return p

static func _lerp_angle_deg(a: float, b: float, t: float) -> float:
	var diff: float = fmod(b - a + 540.0, 360.0) - 180.0
	return a + diff * t

static func lerp_pose(a: Pose, b: Pose, t: float) -> Pose:
	var ct: float = clampf(t, 0.0, 1.0)
	var p: Pose = Pose.new()
	p.hip_offset = a.hip_offset.lerp(b.hip_offset, ct)
	p.torso_deg = _lerp_angle_deg(a.torso_deg, b.torso_deg, ct)
	p.head_deg = _lerp_angle_deg(a.head_deg, b.head_deg, ct)
	p.l_sh_deg = _lerp_angle_deg(a.l_sh_deg, b.l_sh_deg, ct)
	p.l_el_deg = _lerp_angle_deg(a.l_el_deg, b.l_el_deg, ct)
	p.r_sh_deg = _lerp_angle_deg(a.r_sh_deg, b.r_sh_deg, ct)
	p.r_el_deg = _lerp_angle_deg(a.r_el_deg, b.r_el_deg, ct)
	p.l_hip_deg = _lerp_angle_deg(a.l_hip_deg, b.l_hip_deg, ct)
	p.l_kn_deg = _lerp_angle_deg(a.l_kn_deg, b.l_kn_deg, ct)
	p.r_hip_deg = _lerp_angle_deg(a.r_hip_deg, b.r_hip_deg, ct)
	p.r_kn_deg = _lerp_angle_deg(a.r_kn_deg, b.r_kn_deg, ct)
	p.weapon_deg = _lerp_angle_deg(a.weapon_deg, b.weapon_deg, ct)
	return p

static func _dir_from_deg(deg_val: float, facing: int) -> Vector2:
	# 0 = down (0, +1), +90 = forward (+facing, 0), 180 = up (0, -1)
	var rad: float = deg_to_rad(deg_val)
	return Vector2(sin(rad) * float(facing), cos(rad))

static func evaluate(
	pose: Pose,
	scale_h: float,
	facing: int,
	weapon_len: float,
	hit_recoil: float = 0.0,
	recoil_zone: String = ""
) -> Dictionary:
	# Base fighter height at scale_h = 1.0 is ~44px (leg 21 + torso 15 + head 8)
	var thigh_len: float = 10.5 * scale_h
	var shin_len: float = 10.5 * scale_h
	var torso_len: float = 14.5 * scale_h
	var head_neck_len: float = 5.5 * scale_h
	var uarm_len: float = 8.2 * scale_h
	var farm_len: float = 8.0 * scale_h
	var hip_y_base: float = -21.0 * scale_h

	var hip: Vector2 = Vector2(
		pose.hip_offset.x * scale_h * float(facing),
		hip_y_base + pose.hip_offset.y * scale_h
	)

	var torso_recoil: float = -hit_recoil * 26.0 if recoil_zone == "torso" else (-hit_recoil * 10.0 if recoil_zone == "head" else 0.0)
	var head_recoil: float = -hit_recoil * 44.0 if recoil_zone == "head" else 0.0

	var torso_dir: Vector2 = _dir_from_deg(pose.torso_deg + torso_recoil, facing)
	var chest: Vector2 = hip + torso_dir * (torso_len * 0.78)
	var neck: Vector2 = hip + torso_dir * torso_len
	var head_dir: Vector2 = _dir_from_deg(pose.head_deg + head_recoil, facing)
	var head: Vector2 = neck + head_dir * head_neck_len

	var l_sh: Vector2 = chest + Vector2(-1.6 * scale_h * float(facing), 0.5 * scale_h)
	var r_sh: Vector2 = chest + Vector2(1.8 * scale_h * float(facing), 0.0)

	var l_elbow: Vector2 = l_sh + _dir_from_deg(pose.l_sh_deg, facing) * uarm_len
	var l_hand: Vector2 = l_elbow + _dir_from_deg(pose.l_el_deg, facing) * farm_len

	var r_elbow: Vector2 = r_sh + _dir_from_deg(pose.r_sh_deg, facing) * uarm_len
	var r_hand: Vector2 = r_elbow + _dir_from_deg(pose.r_el_deg, facing) * farm_len

	var l_knee: Vector2 = hip + _dir_from_deg(pose.l_hip_deg, facing) * thigh_len
	var l_foot: Vector2 = l_knee + _dir_from_deg(pose.l_kn_deg, facing) * shin_len

	var r_knee: Vector2 = hip + _dir_from_deg(pose.r_hip_deg, facing) * thigh_len
	var r_foot: Vector2 = r_knee + _dir_from_deg(pose.r_kn_deg, facing) * shin_len

	var weapon_base: Vector2 = r_hand
	var weapon_dir: Vector2 = _dir_from_deg(pose.weapon_deg, facing)
	var weapon_tip: Vector2 = weapon_base + weapon_dir * weapon_len

	return {
		"hip": hip,
		"chest": chest,
		"neck": neck,
		"head": head,
		"l_sh": l_sh,
		"l_elbow": l_elbow,
		"l_hand": l_hand,
		"r_sh": r_sh,
		"r_elbow": r_elbow,
		"r_hand": r_hand,
		"l_knee": l_knee,
		"l_foot": l_foot,
		"r_knee": r_knee,
		"r_foot": r_foot,
		"weapon_base": weapon_base,
		"weapon_tip": weapon_tip,
		"weapon_dir": weapon_dir,
	}

static func get_hurtboxes(joints: Dictionary, world_pos: Vector2, scale_h: float) -> Dictionary:
	var head_p: Vector2 = world_pos + (joints["head"] as Vector2)
	var chest_p: Vector2 = world_pos + (joints["chest"] as Vector2)
	var hip_p: Vector2 = world_pos + (joints["hip"] as Vector2)
	var l_foot_p: Vector2 = world_pos + (joints["l_foot"] as Vector2)
	var r_foot_p: Vector2 = world_pos + (joints["r_foot"] as Vector2)

	var hr: float = 6.4 * scale_h
	var head_box: Rect2 = Rect2(head_p.x - hr, head_p.y - hr * 1.15, hr * 2.0, hr * 2.1)

	var torso_cx: float = (chest_p.x + hip_p.x) * 0.5
	var torso_top: float = minf(chest_p.y, hip_p.y) - 4.5 * scale_h
	var torso_bot: float = maxf(chest_p.y, hip_p.y) + 2.5 * scale_h
	var tw: float = 11.5 * scale_h
	var torso_box: Rect2 = Rect2(torso_cx - tw * 0.5, torso_top, tw, maxf(6.0, torso_bot - torso_top))

	var leg_min_x: float = minf(hip_p.x, minf(l_foot_p.x, r_foot_p.x)) - 4.0 * scale_h
	var leg_max_x: float = maxf(hip_p.x, maxf(l_foot_p.x, r_foot_p.x)) + 4.0 * scale_h
	var leg_top: float = hip_p.y + 1.0 * scale_h
	var leg_bot: float = maxf(l_foot_p.y, r_foot_p.y) + 1.5 * scale_h
	var leg_box: Rect2 = Rect2(leg_min_x, leg_top, maxf(10.0, leg_max_x - leg_min_x), maxf(6.0, leg_bot - leg_top))

	return {
		"head": head_box,
		"torso": torso_box,
		"legs": leg_box,
	}

static func get_strike_segment(joints: Dictionary, world_pos: Vector2, limb: String, scale_h: float = 1.0) -> Dictionary:
	var a: Vector2 = world_pos + (joints["weapon_base"] as Vector2)
	var b: Vector2 = world_pos + (joints["weapon_tip"] as Vector2)
	var radius: float = 4.5 * scale_h
	match limb:
		"weapon":
			a = world_pos + (joints["weapon_base"] as Vector2)
			b = world_pos + (joints["weapon_tip"] as Vector2)
			radius = 5.5 * scale_h
		"r_hand":
			a = world_pos + (joints["r_elbow"] as Vector2)
			b = world_pos + (joints["r_hand"] as Vector2)
			radius = 6.0 * scale_h
		"l_hand":
			a = world_pos + (joints["l_elbow"] as Vector2)
			b = world_pos + (joints["l_hand"] as Vector2)
			radius = 6.0 * scale_h
		"r_foot":
			a = world_pos + (joints["r_knee"] as Vector2)
			b = world_pos + (joints["r_foot"] as Vector2)
			radius = 5.5 * scale_h
		"l_foot":
			a = world_pos + (joints["l_knee"] as Vector2)
			b = world_pos + (joints["l_foot"] as Vector2)
			radius = 5.5 * scale_h
		"shoulder":
			a = world_pos + (joints["hip"] as Vector2)
			b = world_pos + (joints["chest"] as Vector2)
			radius = 10.5 * scale_h
	return {
		"a": a,
		"b": b,
		"radius": radius,
	}

static func segment_intersects_rect(a: Vector2, b: Vector2, radius: float, rect: Rect2) -> bool:
	var exp_rect: Rect2 = rect.grow(radius)
	if exp_rect.has_point(a) or exp_rect.has_point(b):
		return true
	var d: Vector2 = b - a
	var t_min: float = 0.0
	var t_max: float = 1.0
	# Slab X
	if absf(d.x) < 0.0001:
		if a.x < exp_rect.position.x or a.x > exp_rect.end.x:
			return false
	else:
		var inv_dx: float = 1.0 / d.x
		var t1: float = (exp_rect.position.x - a.x) * inv_dx
		var t2: float = (exp_rect.end.x - a.x) * inv_dx
		if t1 > t2:
			var tmp: float = t1
			t1 = t2
			t2 = tmp
		t_min = maxf(t_min, t1)
		t_max = minf(t_max, t2)
		if t_min > t_max:
			return false
	# Slab Y
	if absf(d.y) < 0.0001:
		if a.y < exp_rect.position.y or a.y > exp_rect.end.y:
			return false
	else:
		var inv_dy: float = 1.0 / d.y
		var ty1: float = (exp_rect.position.y - a.y) * inv_dy
		var ty2: float = (exp_rect.end.y - a.y) * inv_dy
		if ty1 > ty2:
			var tmp2: float = ty1
			ty1 = ty2
			ty2 = tmp2
		t_min = maxf(t_min, ty1)
		t_max = minf(t_max, ty2)
		if t_min > t_max:
			return false
	return true

static func test_strike_vs_hurtboxes(a: Vector2, b: Vector2, radius: float, hurtboxes: Dictionary) -> String:
	# Priority order matches Shadow Fight 2: HEAD -> TORSO -> LEGS
	if hurtboxes.has("head") and segment_intersects_rect(a, b, radius, hurtboxes["head"] as Rect2):
		return "head"
	if hurtboxes.has("torso") and segment_intersects_rect(a, b, radius, hurtboxes["torso"] as Rect2):
		return "torso"
	if hurtboxes.has("legs") and segment_intersects_rect(a, b, radius, hurtboxes["legs"] as Rect2):
		return "legs"
	return ""

static func _draw_bone(canvas: CanvasItem, p1: Vector2, p2: Vector2, thickness: float, col: Color) -> void:
	canvas.draw_line(p1, p2, col, thickness, false)
	canvas.draw_circle(p1, thickness * 0.46, col)
	canvas.draw_circle(p2, thickness * 0.46, col)

static func draw_fighter_rig(canvas: CanvasItem, joints: Dictionary, opts: Dictionary) -> void:
	var scale_h: float = float(opts.get("scale_h", 1.0))
	var facing: int = int(opts.get("facing", 1))
	var flash: bool = bool(opts.get("flash", false))
	var is_boss: bool = bool(opts.get("is_boss", false))
	var phase: int = int(opts.get("phase", 1))
	var hp_ratio: float = float(opts.get("hp_ratio", 1.0))
	var chilled: bool = bool(opts.get("chilled", false))
	var anim_time: float = float(opts.get("anim_time", 0.0))
	var weapon_id: String = String(opts.get("weapon_id", "gauntlets"))
	var enchant_col: Color = opts.get("enchant_color", Color(0.95, 0.86, 0.68))
	var evolution_tier: int = int(opts.get("evolution_tier", 0))

	var body_back: Color = Color(0.06, 0.05, 0.08)
	var body_main: Color = Color(0.09, 0.08, 0.11)
	var rim_col: Color = Color(0.56, 0.54, 0.60)
	var visor_col: Color = Color(1.0, 0.86, 0.38)
	var core_glow: Color = Color(1.0, 0.42 + 0.18 * sin(anim_time * 12.0), 0.12)

	if not is_boss and evolution_tier >= 2:
		rim_col = Color(0.86, 0.72, 0.42)
		visor_col = Color(1.0, 0.94, 0.55) if evolution_tier == 2 else Color(0.52, 0.95, 1.0)
	if is_boss:
		body_back = Color(0.11, 0.06, 0.06)
		body_main = Color(0.16, 0.08, 0.07)
		rim_col = Color(0.54, 0.25, 0.18)
		visor_col = Color(1.0, 0.72, 0.22) if phase == 1 else Color(1.0, 0.26, 0.10)
		if chilled:
			body_main = body_main.lerp(Color(0.28, 0.64, 0.84), 0.42)
			rim_col = rim_col.lerp(Color(0.55, 0.92, 1.0), 0.55)
	if flash:
		body_back = Color.WHITE
		body_main = Color.WHITE
		rim_col = Color.WHITE

	var hip: Vector2 = joints["hip"] as Vector2
	var chest: Vector2 = joints["chest"] as Vector2
	var neck: Vector2 = joints["neck"] as Vector2
	var head: Vector2 = joints["head"] as Vector2
	var l_sh: Vector2 = joints["l_sh"] as Vector2
	var l_el: Vector2 = joints["l_elbow"] as Vector2
	var l_ha: Vector2 = joints["l_hand"] as Vector2
	var r_sh: Vector2 = joints["r_sh"] as Vector2
	var r_el: Vector2 = joints["r_elbow"] as Vector2
	var r_ha: Vector2 = joints["r_hand"] as Vector2
	var l_kn: Vector2 = joints["l_knee"] as Vector2
	var l_ft: Vector2 = joints["l_foot"] as Vector2
	var r_kn: Vector2 = joints["r_knee"] as Vector2
	var r_ft: Vector2 = joints["r_foot"] as Vector2
	var w_base: Vector2 = joints["weapon_base"] as Vector2
	var w_tip: Vector2 = joints["weapon_tip"] as Vector2
	var w_dir: Vector2 = joints["weapon_dir"] as Vector2

	# Contact shadow on ground
	var sh_rx: float = (13.0 if not is_boss else 28.0) * (0.9 + 0.1 * absf(l_ft.x - r_ft.x) / (18.0 * scale_h))
	var sh_pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(14):
		var ang: float = TAU * float(i) / 14.0
		sh_pts.append(Vector2((hip.x) * 0.5 + cos(ang) * sh_rx, sin(ang) * (2.6 if not is_boss else 5.2)))
	canvas.draw_colored_polygon(sh_pts, Color(0.0, 0.0, 0.0, 0.52))

	# Tier 3 Sovereign Aura Halo behind hero!
	if not is_boss and evolution_tier >= 3 and not flash:
		var pulse_r: float = 20.0 + sin(anim_time * 8.0) * 2.5
		canvas.draw_arc(chest + Vector2(0.0, -3.0), pulse_r, 0.0, TAU, 28, Color(enchant_col.r, enchant_col.g, enchant_col.b, 0.34), 2.2)
		canvas.draw_arc(chest + Vector2(0.0, -3.0), pulse_r + 3.0, anim_time * 1.8, anim_time * 1.8 + PI * 0.7, 14, Color(1.0, 0.90, 0.48, 0.55), 1.6)

	# Boss Phase 2 furnace aura
	if is_boss and phase == 2 and not flash:
		canvas.draw_circle(chest, 26.0 * scale_h * 0.55 + sin(anim_time * 14.0) * 3.0, Color(1.0, 0.34, 0.08, 0.16))

	# Back leg & back arm (darker silhouette depth like SF2)
	_draw_bone(canvas, hip, l_kn, 5.2 * scale_h, body_back)
	_draw_bone(canvas, l_kn, l_ft, 4.4 * scale_h, body_back)
	_draw_bone(canvas, l_sh, l_el, 4.0 * scale_h, body_back)
	_draw_bone(canvas, l_el, l_ha, 3.6 * scale_h, body_back)

	# Boss tattered war-tabard
	if is_boss:
		var sway: float = sin(anim_time * 5.0) * 4.0
		var tabard: PackedVector2Array = PackedVector2Array([
			hip + Vector2(-9.0 * scale_h * 0.65, 0.0),
			hip + Vector2(9.0 * scale_h * 0.65, 0.0),
			hip + Vector2(11.0 * scale_h * 0.72 + sway, 19.0 * scale_h),
			hip + Vector2(-11.0 * scale_h * 0.72 + sway, 19.0 * scale_h),
		])
		canvas.draw_colored_polygon(tabard, Color(0.18, 0.07, 0.07) if not flash else Color.WHITE)

	# Torso (broad V-taper silhouette!)
	var t_dir: Vector2 = (neck - hip).normalized()
	var t_perp: Vector2 = Vector2(-t_dir.y, t_dir.x)
	var shoulder_w: float = (6.6 if not is_boss else 8.8) * scale_h
	var waist_w: float = (4.2 if not is_boss else 5.8) * scale_h
	var torso_poly: PackedVector2Array = PackedVector2Array([
		chest + t_perp * shoulder_w,
		chest - t_perp * shoulder_w,
		hip - t_perp * waist_w,
		hip + t_perp * waist_w,
	])
	canvas.draw_colored_polygon(torso_poly, body_main)

	# Boss eroding outer rust armor + glowing inner furnace ribs!
	if is_boss and not flash:
		if hp_ratio < 0.88 or phase == 2:
			var core_alpha: float = 0.90 if phase == 2 else clampf(1.0 - hp_ratio, 0.25, 0.8)
			var c_col: Color = Color(core_glow.r, core_glow.g, core_glow.b, core_alpha)
			canvas.draw_line(chest + t_perp * 2.5 * scale_h, hip + t_perp * 1.2 * scale_h, c_col, 3.8 * scale_h * 0.55)
			canvas.draw_line(chest - t_perp * 3.0 * scale_h, hip + t_perp * 2.2 * scale_h, c_col, 2.2 * scale_h * 0.5)
		if hp_ratio > 0.28:
			var bp: PackedVector2Array = PackedVector2Array([
				chest + t_perp * shoulder_w * 0.92 + t_dir * 2.0,
				chest - t_perp * shoulder_w * 0.92 + t_dir * 2.0,
				chest - t_perp * waist_w * 1.05 - t_dir * 5.0 * scale_h,
				chest + t_perp * waist_w * 1.05 - t_dir * 5.0 * scale_h,
			])
			canvas.draw_colored_polygon(bp, rim_col)
		if hp_ratio > 0.52:
			canvas.draw_circle(r_sh, 5.4 * scale_h, Color(0.32, 0.30, 0.32))
			canvas.draw_circle(l_sh, 4.8 * scale_h, Color(0.24, 0.22, 0.25))
		if hp_ratio <= 0.60:
			canvas.draw_line(chest + t_perp * 4.0 * scale_h, chest - t_perp * 2.5 * scale_h - t_dir * 6.0 * scale_h, core_glow, 2.2)
	elif not is_boss and not flash:
		# Lively SF2 rim highlight, belt sash & evolution armor pauldrons!
		canvas.draw_line(chest + t_perp * shoulder_w * 0.72, hip + t_perp * waist_w * 0.62, rim_col * Color(1, 1, 1, 0.68), 1.6)
		canvas.draw_line(chest + t_perp * shoulder_w * 0.85, chest - t_perp * shoulder_w * 0.85, enchant_col, 1.8)
		canvas.draw_line(hip + t_perp * waist_w * 1.1, hip - t_perp * waist_w * 1.1, Color(0.88, 0.22, 0.20), 2.2)
		if evolution_tier >= 1:
			# Horned iron pauldrons (Tier 1+)
			canvas.draw_circle(r_sh, 4.3, Color(0.28, 0.26, 0.34))
			canvas.draw_arc(r_sh, 4.3, 0.0, TAU, 10, rim_col, 1.3)
			canvas.draw_circle(l_sh, 3.6, Color(0.22, 0.20, 0.28))

	# Head, Helm & Iconic SF2 Ronin Cosmetics
	var head_r: float = (4.8 if not is_boss else 5.6) * scale_h
	canvas.draw_circle(head, head_r, body_main)
	if is_boss:
		var h_up: Vector2 = (head - neck).normalized()
		var h_side: Vector2 = Vector2(-h_up.y, h_up.x)
		canvas.draw_rect(Rect2(head.x - head_r * 0.85, head.y - head_r * 0.75, head_r * 1.7, head_r * 1.5), rim_col)
		canvas.draw_line(head + h_side * head_r * 0.8, head + h_side * head_r * 1.9 + h_up * head_r * 1.55, Color(0.42, 0.38, 0.36) if not flash else Color.WHITE, 2.8 * scale_h * 0.6)
		canvas.draw_line(head - h_side * head_r * 0.8, head - h_side * head_r * 1.9 + h_up * head_r * 1.55, Color(0.42, 0.38, 0.36) if not flash else Color.WHITE, 2.8 * scale_h * 0.6)
	elif not flash:
		if evolution_tier >= 2:
			# Iconic Shadow Fight 2 Ronin Kasa Conical Hat!
			var kasa: PackedVector2Array = PackedVector2Array([
				head + Vector2(-13.0, -1.6),
				head + Vector2(0.0, -9.2),
				head + Vector2(13.0, -1.6),
				head + Vector2(0.0, -0.4),
			])
			canvas.draw_colored_polygon(kasa, Color(0.14, 0.11, 0.16))
			canvas.draw_line(head + Vector2(-13.0, -1.6), head + Vector2(0.0, -9.2), rim_col, 1.4)
			canvas.draw_line(head + Vector2(0.0, -9.2), head + Vector2(13.0, -1.6), rim_col, 1.4)
		if evolution_tier >= 3:
			# Floating shattered sovereign crown halo above Kasa!
			var cy: float = head.y - 14.0 + sin(anim_time * 7.0) * 1.4
			var cr: PackedVector2Array = PackedVector2Array([
				Vector2(head.x - 6.0, cy + 2.0),
				Vector2(head.x - 4.0, cy - 3.0),
				Vector2(head.x, cy + 0.5),
				Vector2(head.x + 4.0, cy - 3.0),
				Vector2(head.x + 6.0, cy + 2.0),
			])
			canvas.draw_polyline(cr, Color(1.0, 0.86, 0.34), 1.8)
	# Fierce glowing eyes/visor slit!
	var eye_pos: Vector2 = head + Vector2(float(facing) * head_r * 0.42, -head_r * 0.10)
	canvas.draw_rect(Rect2(eye_pos.x - head_r * 0.36, eye_pos.y - head_r * 0.16, head_r * 0.72, head_r * 0.28), visor_col)
	if not is_boss and not flash:
		canvas.draw_circle(eye_pos + Vector2(float(facing) * 1.4, 0.0), 1.5, Color(1.0, 1.0, 0.85, 0.92))

	# Front leg
	_draw_bone(canvas, hip, r_kn, 5.4 * scale_h, body_main)
	_draw_bone(canvas, r_kn, r_ft, 4.6 * scale_h, body_main)
	if is_boss and not flash:
		canvas.draw_line(r_kn, r_ft, rim_col, 2.8 * scale_h * 0.55)
	elif not is_boss and not flash and evolution_tier >= 1:
		canvas.draw_line(r_kn, r_ft, rim_col * Color(1, 1, 1, 0.7), 1.6)

	# Front arm
	_draw_bone(canvas, r_sh, r_el, 4.2 * scale_h, body_main)
	_draw_bone(canvas, r_el, r_ha, 3.8 * scale_h, body_main)

	# All 6 Distinct Weapon Silhouettes along live weapon bone!
	if is_boss:
		var wp: Vector2 = Vector2(-w_dir.y, w_dir.x) * (3.6 * scale_h * 0.58)
		var b_col: Color = Color(0.56, 0.28, 0.20) if phase == 1 else Color(1.0, 0.44, 0.14)
		if flash:
			b_col = Color.WHITE
		var blade: PackedVector2Array = PackedVector2Array([
			w_base + wp,
			w_tip + wp * 0.72,
			w_tip + w_dir * 8.0 * scale_h * 0.55,
			w_tip - wp * 0.72,
			w_base - wp,
		])
		canvas.draw_colored_polygon(blade, b_col)
		var g_col: Color = Color(0.32, 0.28, 0.26) if not flash else Color.WHITE
		canvas.draw_line(w_base + wp * 2.2, w_base - wp * 2.2, g_col, 3.8)
		canvas.draw_line(w_base, w_base - w_dir * 16.0, g_col, 3.2)
		canvas.draw_circle(w_base - w_dir * 18.0, 3.2, Color(0.76, 0.56, 0.26) if not flash else Color.WHITE)
		if phase == 2 and not flash:
			canvas.draw_line(w_base, w_tip, Color(1.0, 0.88, 0.34, 0.92), 2.4)
	else:
		var wp2: Vector2 = Vector2(-w_dir.y, w_dir.x)
		match weapon_id:
			"greatsword":
				var g_blade: PackedVector2Array = PackedVector2Array([
					w_base + wp2 * 2.8,
					w_tip + wp2 * 2.2,
					w_tip + w_dir * 5.8,
					w_tip - wp2 * 2.2,
					w_base - wp2 * 2.8,
				])
				canvas.draw_colored_polygon(g_blade, Color(0.62, 0.64, 0.72) if not flash else Color.WHITE)
				canvas.draw_line(w_base + wp2 * 5.2, w_base - wp2 * 5.2, Color(0.82, 0.72, 0.44) if not flash else Color.WHITE, 2.2)
				if not flash:
					canvas.draw_line(w_base, w_tip, enchant_col, 1.8)
			"scythes":
				# Twin curved blood-red sickles on both hands!
				for sc_hand: Vector2 in [l_ha, r_ha]:
					var s_dir: Vector2 = w_dir if sc_hand == r_ha else (w_dir * 0.85 + Vector2(-float(facing) * 0.2, -0.3)).normalized()
					var s_perp: Vector2 = Vector2(-s_dir.y, s_dir.x)
					canvas.draw_line(sc_hand - s_dir * 4.0, sc_hand + s_dir * 14.0, Color(0.36, 0.22, 0.20) if not flash else Color.WHITE, 2.2)
					var arc_pts: PackedVector2Array = PackedVector2Array([
						sc_hand + s_dir * 14.0,
						sc_hand + s_dir * 18.0 + s_perp * 6.0,
						sc_hand + s_dir * 11.0 + s_perp * 13.0,
						sc_hand + s_dir * 9.0 + s_perp * 8.0,
					])
					canvas.draw_colored_polygon(arc_pts, Color(0.92, 0.22, 0.28) if not flash else Color.WHITE)
					if not flash:
						canvas.draw_line(sc_hand + s_dir * 14.0, sc_hand + s_dir * 11.0 + s_perp * 13.0, enchant_col, 1.5)
			"spear":
				# Long radiant Sun-Spear Halberd
				canvas.draw_line(w_base - w_dir * 10.0, w_tip + w_dir * 4.0, Color(0.42, 0.30, 0.20) if not flash else Color.WHITE, 2.4)
				var sp_head: PackedVector2Array = PackedVector2Array([
					w_tip + w_dir * 12.0,
					w_tip + wp2 * 4.8,
					w_tip - w_dir * 4.0,
					w_tip - wp2 * 4.8,
				])
				canvas.draw_colored_polygon(sp_head, Color(0.98, 0.84, 0.32) if not flash else Color.WHITE)
				if not flash:
					canvas.draw_line(w_tip - w_dir * 2.0, w_tip + w_dir * 12.0, enchant_col, 1.8)
			"warhammer":
				# Heavy Siege Maul
				canvas.draw_line(w_base - w_dir * 6.0, w_tip, Color(0.32, 0.22, 0.16) if not flash else Color.WHITE, 3.2)
				var mh: PackedVector2Array = PackedVector2Array([
					w_tip + wp2 * 7.5 - w_dir * 3.5,
					w_tip + wp2 * 7.5 + w_dir * 4.5,
					w_tip - wp2 * 7.5 + w_dir * 4.5,
					w_tip - wp2 * 7.5 - w_dir * 3.5,
				])
				canvas.draw_colored_polygon(mh, Color(0.50, 0.44, 0.38) if not flash else Color.WHITE)
				if not flash:
					canvas.draw_polyline(mh, enchant_col, 1.6)
			"chakram":
				# Glowing Solar Chakram spinning ring at hand tip!
				var ch_c: Vector2 = w_base + w_dir * 13.0
				canvas.draw_arc(ch_c, 7.2, 0.0, TAU, 16, Color(1.0, 0.82, 0.28) if not flash else Color.WHITE, 2.4)
				canvas.draw_arc(ch_c, 5.2, anim_time * 10.0, anim_time * 10.0 + PI * 1.4, 12, enchant_col, 1.6)
				for k: int in range(6):
					var ta: float = anim_time * 12.0 + float(k) * (TAU / 6.0)
					canvas.draw_line(ch_c + Vector2(cos(ta), sin(ta)) * 6.8, ch_c + Vector2(cos(ta), sin(ta)) * 10.5, Color(1.0, 0.90, 0.45) if not flash else Color.WHITE, 1.4)
			_:
				# Iron Gauntlets on BOTH hands!
				for hp_pt: Vector2 in [l_ha, r_ha]:
					canvas.draw_circle(hp_pt, 3.8, Color(0.58, 0.58, 0.64) if not flash else Color.WHITE)
					if enchant_col != Color(0.95, 0.86, 0.68) and not flash:
						canvas.draw_arc(hp_pt, 4.1, 0.0, TAU, 10, enchant_col, 1.4)

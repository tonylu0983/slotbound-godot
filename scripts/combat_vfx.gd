extends Node
class_name CombatVFX

const GLOW_DOT_PATH := "res://assets/ui/fx_glow_dot.png"
const SLASH_ARC_PATH := "res://assets/ui/fx_slash_arc.png"

static func _load_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return ResourceLoader.load(path)
	return null

static func _add_mat() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m

static func spawn_glow_burst(fx_layer: Node2D, pos: Vector2, col: Color, count: int = 12, spread_spd: float = 160.0) -> void:
	if not is_instance_valid(fx_layer):
		return
	var p := CPUParticles2D.new()
	p.position = pos
	p.texture = _load_tex(GLOW_DOT_PATH)
	p.material = _add_mat()
	p.emitting = true
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = count
	p.lifetime = 0.45
	p.spread = 180.0
	p.initial_velocity_min = spread_spd * 0.35
	p.initial_velocity_max = spread_spd
	p.damping_min = 90.0
	p.damping_max = 160.0
	p.scale_amount_min = 0.25
	p.scale_amount_max = 0.55
	var grad := Gradient.new()
	grad.set_color(0, Color(col.r, col.g, col.b, 0.95))
	grad.set_color(1, Color(col.r, col.g, col.b, 0.0))
	p.color_ramp = grad
	fx_layer.add_child(p)
	fx_layer.get_tree().create_timer(0.65).timeout.connect(func():
		if is_instance_valid(p): p.queue_free()
	)

static func spawn_shockwave_ring(fx_layer: Node2D, pos: Vector2, max_radius: float, col: Color, dur: float = 0.38, line_w: float = 6.0) -> void:
	if not is_instance_valid(fx_layer):
		return
	var ring := Line2D.new()
	ring.position = pos
	ring.width = line_w
	ring.default_color = col
	ring.material = _add_mat()
	var pts := PackedVector2Array()
	for i in range(33):
		var a := float(i) / 32.0 * TAU
		pts.append(Vector2(cos(a) * 18.0, sin(a) * 8.5))
	ring.points = pts
	ring.scale = Vector2(0.4, 0.4)
	fx_layer.add_child(ring)

	var end_sc := maxf(1.0, max_radius / 18.0)
	var tw := fx_layer.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector2(end_sc, end_sc), dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(ring, "width", 1.0, dur)
	tw.tween_property(ring, "modulate:a", 0.0, dur)
	tw.chain().tween_callback(func():
		if is_instance_valid(ring): ring.queue_free()
	)

static func spawn_slash_arc(fx_layer: Node2D, pos: Vector2, angle: float, col: Color, scale_f: float = 0.55, flip_v: bool = false) -> void:
	if not is_instance_valid(fx_layer):
		return
	var spr := Sprite2D.new()
	spr.texture = _load_tex(SLASH_ARC_PATH)
	spr.material = _add_mat()
	spr.position = pos
	spr.rotation = angle - 0.38
	spr.flip_v = flip_v
	spr.modulate = col
	spr.scale = Vector2(scale_f * 0.7, scale_f * 0.7)
	fx_layer.add_child(spr)

	var tw := fx_layer.create_tween()
	tw.set_parallel(true)
	tw.tween_property(spr, "rotation", angle + 0.42, 0.18).set_ease(Tween.EASE_OUT)
	tw.tween_property(spr, "scale", Vector2(scale_f * 1.15, scale_f * 1.15), 0.14).set_ease(Tween.EASE_OUT)
	tw.tween_property(spr, "modulate:a", 0.0, 0.22).set_delay(0.04)
	tw.chain().tween_callback(func():
		if is_instance_valid(spr): spr.queue_free()
	)

static func spawn_evolution_ceremony(fx_layer: Node2D, pos: Vector2, col: Color, accent: Color) -> void:
	if not is_instance_valid(fx_layer):
		return
	# Vertical tapered light pillar
	var pillar := Polygon2D.new()
	pillar.position = pos
	pillar.polygon = PackedVector2Array([
		Vector2(-38, 22), Vector2(38, 22), Vector2(22, -320), Vector2(-22, -320)
	])
	pillar.color = Color(accent.r, accent.g, accent.b, 0.65)
	pillar.material = _add_mat()
	pillar.scale = Vector2(0.15, 1.0)
	fx_layer.add_child(pillar)

	var ptw := fx_layer.create_tween()
	ptw.tween_property(pillar, "scale:x", 1.35, 0.18).set_ease(Tween.EASE_OUT)
	ptw.parallel().tween_property(pillar, "modulate:a", 0.95, 0.18)
	ptw.tween_property(pillar, "scale:x", 0.05, 0.48).set_ease(Tween.EASE_IN)
	ptw.parallel().tween_property(pillar, "modulate:a", 0.0, 0.48)
	ptw.tween_callback(func():
		if is_instance_valid(pillar): pillar.queue_free()
	)

	# Staggered ground shockwaves
	spawn_shockwave_ring(fx_layer, pos + Vector2(0, 20), 115.0, col, 0.48, 7.0)
	fx_layer.get_tree().create_timer(0.12).timeout.connect(func():
		if is_instance_valid(fx_layer):
			spawn_shockwave_ring(fx_layer, pos + Vector2(0, 20), 150.0, accent, 0.52, 5.0)
	)

	# Rising fountain particles
	var fount := CPUParticles2D.new()
	fount.position = pos + Vector2(0, 12)
	fount.texture = _load_tex(GLOW_DOT_PATH)
	fount.material = _add_mat()
	fount.emitting = true
	fount.one_shot = true
	fount.explosiveness = 0.72
	fount.amount = 28
	fount.lifetime = 0.75
	fount.direction = Vector2(0, -1)
	fount.spread = 48.0
	fount.gravity = Vector2(0, -40)
	fount.initial_velocity_min = 90.0
	fount.initial_velocity_max = 240.0
	fount.scale_amount_min = 0.28
	fount.scale_amount_max = 0.65
	var grad := Gradient.new()
	grad.set_color(0, Color(accent.r, accent.g, accent.b, 1.0))
	grad.set_color(1, Color(col.r, col.g, col.b, 0.0))
	fount.color_ramp = grad
	fx_layer.add_child(fount)
	fx_layer.get_tree().create_timer(1.0).timeout.connect(func():
		if is_instance_valid(fount): fount.queue_free()
	)

static func spawn_lightning_chain(fx_layer: Node2D, points_list: Array, col: Color) -> void:
	if not is_instance_valid(fx_layer) or points_list.size() < 2:
		return
	var jagged := PackedVector2Array()
	for i in range(points_list.size() - 1):
		var a: Vector2 = points_list[i]
		var b: Vector2 = points_list[i + 1]
		jagged.append(a)
		var segs := 4
		var perp := (b - a).normalized().orthogonal()
		for s in range(1, segs):
			var t := float(s) / float(segs)
			var mid := a.lerp(b, t) + perp * randf_range(-16.0, 16.0)
			jagged.append(mid)
	jagged.append(points_list[points_list.size() - 1])

	var outer := Line2D.new()
	outer.points = jagged
	outer.width = 9.0
	outer.default_color = Color(col.r, col.g, col.b, 0.78)
	outer.material = _add_mat()
	outer.begin_cap_mode = Line2D.LINE_CAP_ROUND
	outer.end_cap_mode = Line2D.LINE_CAP_ROUND
	fx_layer.add_child(outer)

	var core := Line2D.new()
	core.points = jagged
	core.width = 3.0
	core.default_color = Color(1.0, 1.0, 1.0, 0.96)
	core.material = _add_mat()
	fx_layer.add_child(core)

	var tw := fx_layer.create_tween()
	tw.set_parallel(true)
	tw.tween_property(outer, "modulate:a", 0.0, 0.24)
	tw.tween_property(core, "modulate:a", 0.0, 0.20)
	tw.chain().tween_callback(func():
		if is_instance_valid(outer): outer.queue_free()
		if is_instance_valid(core): core.queue_free()
	)

static func spawn_sniper_beam(fx_layer: Node2D, from_pos: Vector2, to_pos: Vector2, col: Color) -> void:
	if not is_instance_valid(fx_layer):
		return
	var outer := Line2D.new()
	outer.points = PackedVector2Array([from_pos, to_pos])
	outer.width = 11.0
	outer.default_color = Color(col.r, col.g, col.b, 0.85)
	outer.material = _add_mat()
	fx_layer.add_child(outer)

	var core := Line2D.new()
	core.points = PackedVector2Array([from_pos, to_pos])
	core.width = 3.5
	core.default_color = Color(1.0, 1.0, 0.92, 1.0)
	core.material = _add_mat()
	fx_layer.add_child(core)

	spawn_shockwave_ring(fx_layer, from_pos.lerp(to_pos, 0.25), 26.0, col, 0.25, 3.5)
	spawn_glow_burst(fx_layer, to_pos, col, 10, 180.0)

	var tw := fx_layer.create_tween()
	tw.set_parallel(true)
	tw.tween_property(outer, "width", 1.0, 0.22)
	tw.tween_property(outer, "modulate:a", 0.0, 0.24)
	tw.tween_property(core, "modulate:a", 0.0, 0.20)
	tw.chain().tween_callback(func():
		if is_instance_valid(outer): outer.queue_free()
		if is_instance_valid(core): core.queue_free()
	)

static func spawn_sky_meteor(fx_layer: Node2D, target_pos: Vector2, col: Color, on_impact: Callable) -> void:
	if not is_instance_valid(fx_layer):
		return
	var start_pos := target_pos + Vector2(-140.0, -260.0)
	var meteor := Sprite2D.new()
	meteor.texture = _load_tex(GLOW_DOT_PATH)
	meteor.material = _add_mat()
	meteor.modulate = col
	meteor.scale = Vector2(1.15, 1.15)
	meteor.position = start_pos
	fx_layer.add_child(meteor)

	var trail := Line2D.new()
	trail.width = 14.0
	trail.default_color = Color(col.r, col.g * 0.7, 0.2, 0.75)
	trail.material = _add_mat()
	trail.points = PackedVector2Array([start_pos, start_pos])
	fx_layer.add_child(trail)

	var tw := fx_layer.create_tween()
	tw.set_parallel(true)
	tw.tween_property(meteor, "position", target_pos, 0.26).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_method(func(t: float):
		if is_instance_valid(trail):
			var cur := start_pos.lerp(target_pos, t)
			var tail := start_pos.lerp(target_pos, maxf(0.0, t - 0.35))
			trail.points = PackedVector2Array([tail, cur])
	, 0.0, 1.0, 0.26)
	tw.chain().tween_callback(func():
		if is_instance_valid(meteor): meteor.queue_free()
		if is_instance_valid(trail): trail.queue_free()
		if on_impact.is_valid():
			on_impact.call()
		if is_instance_valid(fx_layer):
			spawn_shockwave_ring(fx_layer, target_pos, 145.0, col, 0.44, 8.0)
			spawn_glow_burst(fx_layer, target_pos, col, 22, 230.0)
	)

static func spawn_holy_pillar(fx_layer: Node2D, pos: Vector2, col: Color, width: float = 46.0) -> void:
	if not is_instance_valid(fx_layer):
		return
	var beam := Polygon2D.new()
	beam.position = pos
	var hw := width * 0.5
	beam.polygon = PackedVector2Array([
		Vector2(-hw, 16), Vector2(hw, 16), Vector2(hw * 0.75, -300), Vector2(-hw * 0.75, -300)
	])
	beam.color = Color(col.r, col.g, col.b, 0.72)
	beam.material = _add_mat()
	fx_layer.add_child(beam)

	spawn_shockwave_ring(fx_layer, pos + Vector2(0, 14), width * 1.4, col, 0.42, 4.5)
	spawn_glow_burst(fx_layer, pos, col, 8, 110.0)

	var tw := fx_layer.create_tween()
	tw.set_parallel(true)
	tw.tween_property(beam, "scale:x", 0.1, 0.42).set_ease(Tween.EASE_IN)
	tw.tween_property(beam, "modulate:a", 0.0, 0.42)
	tw.chain().tween_callback(func():
		if is_instance_valid(beam): beam.queue_free()
	)

static func spawn_venom_cloud(fx_layer: Node2D, pos: Vector2, radius: float, col: Color) -> void:
	if not is_instance_valid(fx_layer):
		return
	for i in range(3):
		var puff := Sprite2D.new()
		puff.texture = _load_tex(GLOW_DOT_PATH)
		puff.position = pos + Vector2(randf_range(-24, 24), randf_range(-14, 14))
		puff.modulate = Color(col.r, col.g, col.b, 0.42)
		var base_s := (radius * 0.022) * (0.7 + i * 0.25)
		puff.scale = Vector2(base_s * 0.4, base_s * 0.4)
		fx_layer.add_child(puff)

		var tw := fx_layer.create_tween()
		tw.set_parallel(true)
		tw.tween_property(puff, "scale", Vector2(base_s, base_s * 0.72), 0.35).set_ease(Tween.EASE_OUT)
		tw.tween_property(puff, "modulate:a", 0.0, 1.5).set_delay(0.3)
		tw.chain().tween_callback(func():
			if is_instance_valid(puff): puff.queue_free()
		)

	spawn_glow_burst(fx_layer, pos, col, 16, 120.0)

static func spawn_shadow_cross(fx_layer: Node2D, pos: Vector2, col: Color) -> void:
	if not is_instance_valid(fx_layer):
		return
	spawn_slash_arc(fx_layer, pos, -0.68, col, 0.88, false)
	spawn_slash_arc(fx_layer, pos, 0.68, Color(1.0, 0.45, 0.55, 0.95), 0.88, true)
	spawn_shockwave_ring(fx_layer, pos, 76.0, col, 0.30, 5.0)
	spawn_glow_burst(fx_layer, pos, col, 14, 200.0)

static func spawn_life_drain_orb(fx_layer: Node2D, from_pos: Vector2, to_node: Node2D, col: Color) -> void:
	if not is_instance_valid(fx_layer) or not is_instance_valid(to_node):
		return
	var orb := Sprite2D.new()
	orb.texture = _load_tex(GLOW_DOT_PATH)
	orb.material = _add_mat()
	orb.modulate = col
	orb.scale = Vector2(0.38, 0.38)
	orb.position = from_pos
	fx_layer.add_child(orb)

	var mid := (from_pos + to_node.position) * 0.5 + Vector2(0, -42)
	var tw := fx_layer.create_tween()
	tw.tween_property(orb, "position", mid, 0.14).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(t: float):
		if is_instance_valid(orb) and is_instance_valid(to_node):
			orb.position = mid.lerp(to_node.position + Vector2(0, -10), t)
	, 0.0, 1.0, 0.18)
	tw.tween_callback(func():
		if is_instance_valid(orb): orb.queue_free()
	)

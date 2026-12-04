extends Node2D
class_name UnitActor

var unit_ref: Dictionary = {}
var unit_id: String = ""
var class_id: String = "warrior"
var evo_id: String = ""
var star: int = 1
var is_prism: bool = false
var imprint: String = ""
var is_summon: bool = false

var hp: float = 200.0
var max_hp: float = 200.0
var shield: float = 0.0
var atk: float = 24.0
var aspd: float = 1.0
var atk_range: float = 100.0
var splash: float = 0.0
var crit: float = 0.12
var crit_dmg: float = 1.8
var mana: float = 20.0
var max_mana: float = 100.0

var atk_cd: float = 0.2
var frenzy_stacks: int = 0
var lunge: float = 0.0
var flash_t: float = 0.0
var buff_aspd_t: float = 0.0
var anim_t: float = 0.0
var is_core: bool = false
var is_moving: bool = false

var _visual_root: Node2D
var _sprite: Sprite2D
var _shader_mat: ShaderMaterial
var _crown: Sprite2D
var _star_lbl: Label
var _hp_bg: ColorRect
var _hp_fill: ColorRect
var _shield_fill: ColorRect
var _mana_fill: ColorRect
var _aura_ring: Line2D
var _aura_inner_ring: Line2D
var _aura_particles: CPUParticles2D
var _anim_tween: Tween
var _base_sprite_scale: Vector2 = Vector2(0.175, 0.175)

func setup(u: Dictionary, start_pos: Vector2, summon_mode: bool = false, custom_atk: float = 0.0, custom_hp: float = 0.0) -> void:
	position = start_pos
	is_summon = summon_mode
	anim_t = randf() * 6.28

	if summon_mode:
		unit_id = "sk_%d" % randi()
		class_id = "warrior"
		star = 1
		hp = maxf(70.0, custom_hp)
		max_hp = hp
		atk = maxf(12.0, custom_atk)
		aspd = 1.15
		atk_range = 68.0
		max_mana = 999.0
		mana = 0.0
	else:
		unit_ref = u
		unit_id = String(u["id"])
		class_id = String(u["class_id"])
		evo_id = String(u.get("evo_id", ""))
		star = int(u["star"])
		is_prism = bool(u.get("is_prism", false))
		imprint = String(u.get("imprint", ""))
		is_core = (String(GameData.run.get("core_unit_id", "")) == unit_id)
		var st := GameData.compute_unit_stats(u)
		hp = float(st["hp"])
		max_hp = hp
		var sh_pct: float = (0.40 if imprint == "aegis" else 0.0) + (0.20 if GameData.has_core("fortress_wall") else 0.0)
		shield = roundf(max_hp * sh_pct)
		atk = float(st["atk"])
		aspd = float(st["aspd"])
		atk_range = float(st["range"])
		splash = float(st["splash"])
		crit = float(st["crit"])
		crit_dmg = float(st["crit_dmg"])

	_build_visuals()

func _build_visuals() -> void:
	var fx := GameData.get_evo_fx(class_id, evo_id) if not is_summon else {}
	var has_evo := not fx.is_empty()

	# Ground contact shadow
	var shadow := Polygon2D.new()
	var pts := PackedVector2Array()
	var rx := 24.0 if is_summon else (36.0 if has_evo else 32.0)
	var ry := 9.0 if is_summon else 12.0
	for i in range(16):
		var a := float(i) / 16.0 * TAU
		pts.append(Vector2(cos(a) * rx, sin(a) * ry + 26.0))
	shadow.polygon = pts
	shadow.color = Color(0, 0, 0, 0.54)
	add_child(shadow)

	# Ground Aura Rings (Evolved 3★+, Prism, or 4★+)
	if not is_summon and (has_evo or is_prism or star >= 4):
		var ring_col: Color = fx["outline_color"] if has_evo else (Color("#5ce1e6") if is_prism else Color("#ffe08a"))
		_aura_ring = Line2D.new()
		_aura_ring.width = 3.6 if has_evo else 3.0
		_aura_ring.default_color = Color(ring_col.r, ring_col.g, ring_col.b, 0.88)
		var rpts := PackedVector2Array()
		for i in range(25):
			var a := float(i) / 24.0 * TAU
			rpts.append(Vector2(cos(a) * 41.0, sin(a) * 16.0 + 26.0))
		_aura_ring.points = rpts
		add_child(_aura_ring)

		if has_evo:
			var acc: Color = fx["accent_glow"]
			_aura_inner_ring = Line2D.new()
			_aura_inner_ring.width = 2.0
			_aura_inner_ring.default_color = Color(acc.r, acc.g, acc.b, 0.65)
			var irpts := PackedVector2Array()
			for i in range(25):
				var a := float(i) / 24.0 * TAU
				irpts.append(Vector2(cos(a) * 31.0, sin(a) * 11.5 + 26.0))
			_aura_inner_ring.points = irpts
			add_child(_aura_inner_ring)

	# Visual pivot root for squash/stretch, lean, lunge, leap
	_visual_root = Node2D.new()
	add_child(_visual_root)

	# Ambient particles for evolved / prism heroes
	if not is_summon and (has_evo or is_prism):
		_build_ambient_aura(fx)

	# Hero artwork sprite
	_sprite = Sprite2D.new()
	if is_summon:
		_sprite.texture = GameData.get_enemy_tex("archer")
		_sprite.flip_h = true
		_sprite.modulate = Color(0.55, 0.95, 0.88, 0.92)
		_base_sprite_scale = Vector2(0.14, 0.14)
	else:
		_sprite.texture = GameData.get_hero_tex(class_id)
		var sc := 0.175 + float(star - 1) * 0.014 + (0.012 if has_evo else 0.0)
		_base_sprite_scale = Vector2(sc, sc)
		_shader_mat = GameData.make_hero_shader_material(class_id, evo_id, is_prism, star)
		_sprite.material = _shader_mat
	_sprite.scale = _base_sprite_scale
	_sprite.position = Vector2(0, -8)
	_visual_root.add_child(_sprite)

	# Core crown icon above head
	if is_core and not is_summon:
		_crown = Sprite2D.new()
		_crown.texture = GameData.get_tex("res://assets/ui/ui_crown.png")
		_crown.scale = Vector2(0.32, 0.32)
		_crown.position = Vector2(0, -60)
		add_child(_crown)

	# Star pips beneath feet
	if not is_summon:
		_star_lbl = Label.new()
		_star_lbl.text = "★".repeat(star)
		_star_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_star_lbl.position = Vector2(-42, 26)
		_star_lbl.size = Vector2(84, 22)
		_star_lbl.add_theme_font_size_override("font_size", 14)
		var star_col: Color = fx["accent_glow"] if has_evo else (Color("#7ef7ec") if is_prism else Color("#ffe08a"))
		_star_lbl.add_theme_color_override("font_color", star_col)
		_star_lbl.add_theme_color_override("font_outline_color", Color("#120d0a"))
		_star_lbl.add_theme_constant_override("outline_size", 4)
		add_child(_star_lbl)

	# HP / Shield / Mana bars (shown during combat)
	var bw := 46.0 if is_summon else 64.0
	_hp_bg = ColorRect.new()
	_hp_bg.color = Color(0.06, 0.04, 0.03, 0.9)
	_hp_bg.position = Vector2(-bw * 0.5, -54)
	_hp_bg.size = Vector2(bw, 9)
	add_child(_hp_bg)

	_hp_fill = ColorRect.new()
	_hp_fill.color = Color("#5ed970")
	_hp_fill.position = Vector2(1, 1)
	_hp_fill.size = Vector2(bw - 2, 5)
	_hp_bg.add_child(_hp_fill)

	_shield_fill = ColorRect.new()
	_shield_fill.color = Color("#75e3ff")
	_shield_fill.position = Vector2(1, 1)
	_shield_fill.size = Vector2(0, 2.5)
	_hp_bg.add_child(_shield_fill)

	_mana_fill = ColorRect.new()
	_mana_fill.color = Color("#4cb8f0")
	_mana_fill.position = Vector2(1, 6.5)
	_mana_fill.size = Vector2(0, 2.0)
	_hp_bg.add_child(_mana_fill)

func _build_ambient_aura(fx: Dictionary) -> void:
	var p := CPUParticles2D.new()
	p.texture = GameData.get_tex("res://assets/ui/fx_glow_dot.png")
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = mat
	p.position = Vector2(0, 4)
	p.amount = 10
	p.lifetime = 0.95
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(22, 18)

	var style := String(fx.get("aura_style", "holy"))
	var pcol: Color = fx.get("particle_color", Color("#6bf2dc"))
	match style:
		"flame", "holy":
			p.direction = Vector2(0, -1)
			p.spread = 28.0
			p.gravity = Vector2(0, -35)
			p.initial_velocity_min = 24.0
			p.initial_velocity_max = 52.0
		"frost":
			p.direction = Vector2(0, 1)
			p.spread = 45.0
			p.gravity = Vector2(0, 18)
			p.initial_velocity_min = 12.0
			p.initial_velocity_max = 30.0
		"lightning", "wind":
			p.direction = Vector2(1, -0.4)
			p.spread = 180.0
			p.gravity = Vector2(0, 0)
			p.initial_velocity_min = 32.0
			p.initial_velocity_max = 68.0
		"shadow", "venom":
			p.direction = Vector2(0, -1)
			p.spread = 65.0
			p.gravity = Vector2(0, -16)
			p.initial_velocity_min = 16.0
			p.initial_velocity_max = 40.0
		_:
			p.direction = Vector2(0, -1)
			p.spread = 110.0
			p.gravity = Vector2(0, -20)
			p.initial_velocity_min = 14.0
			p.initial_velocity_max = 36.0

	p.scale_amount_min = 0.16
	p.scale_amount_max = 0.34
	var grad := Gradient.new()
	grad.set_color(0, Color(pcol.r, pcol.g, pcol.b, 0.78))
	grad.set_color(1, Color(pcol.r, pcol.g, pcol.b, 0.0))
	p.color_ramp = grad
	_visual_root.add_child(p)
	_aura_particles = p

func set_combat_bars_visible(vis: bool) -> void:
	if _hp_bg:
		_hp_bg.visible = vis

func play_attack_anim(style: String) -> void:
	if not is_instance_valid(_visual_root):
		return
	if _anim_tween and _anim_tween.is_valid():
		_anim_tween.kill()
	_anim_tween = create_tween()
	match style:
		"heavy":
			_anim_tween.tween_property(_visual_root, "position", Vector2(-8, -4), 0.06)
			_anim_tween.parallel().tween_property(_visual_root, "rotation", -0.18, 0.06)
			_anim_tween.parallel().tween_property(_visual_root, "scale", Vector2(0.90, 1.10), 0.06)
			_anim_tween.tween_property(_visual_root, "position", Vector2(26, 2), 0.07).set_ease(Tween.EASE_OUT)
			_anim_tween.parallel().tween_property(_visual_root, "rotation", 0.24, 0.07)
			_anim_tween.parallel().tween_property(_visual_root, "scale", Vector2(1.18, 0.86), 0.07)
			_anim_tween.tween_property(_visual_root, "position", Vector2.ZERO, 0.16).set_ease(Tween.EASE_OUT)
			_anim_tween.parallel().tween_property(_visual_root, "rotation", 0.0, 0.16)
			_anim_tween.parallel().tween_property(_visual_root, "scale", Vector2.ONE, 0.16)
		"dagger":
			_anim_tween.tween_property(_visual_root, "position", Vector2(26, -2), 0.05).set_ease(Tween.EASE_OUT)
			_anim_tween.parallel().tween_property(_visual_root, "rotation", 0.26, 0.05)
			_anim_tween.parallel().tween_property(_visual_root, "scale", Vector2(1.20, 0.85), 0.05)
			_anim_tween.tween_property(_visual_root, "position", Vector2.ZERO, 0.11).set_ease(Tween.EASE_OUT)
			_anim_tween.parallel().tween_property(_visual_root, "rotation", 0.0, 0.11)
			_anim_tween.parallel().tween_property(_visual_root, "scale", Vector2.ONE, 0.11)
		"ranged":
			_anim_tween.tween_property(_visual_root, "position", Vector2(-8, 0), 0.06)
			_anim_tween.parallel().tween_property(_visual_root, "rotation", -0.10, 0.06)
			_anim_tween.parallel().tween_property(_visual_root, "scale", Vector2(0.93, 1.07), 0.06)
			_anim_tween.tween_property(_visual_root, "position", Vector2(6, 0), 0.05)
			_anim_tween.parallel().tween_property(_visual_root, "rotation", 0.05, 0.05)
			_anim_tween.tween_property(_visual_root, "position", Vector2.ZERO, 0.13)
			_anim_tween.parallel().tween_property(_visual_root, "rotation", 0.0, 0.13)
			_anim_tween.parallel().tween_property(_visual_root, "scale", Vector2.ONE, 0.13)
		_:
			_anim_tween.tween_property(_visual_root, "position", Vector2(-6, -2), 0.05)
			_anim_tween.parallel().tween_property(_visual_root, "rotation", -0.12, 0.05)
			_anim_tween.tween_property(_visual_root, "position", Vector2(20, 0), 0.06).set_ease(Tween.EASE_OUT)
			_anim_tween.parallel().tween_property(_visual_root, "rotation", 0.18, 0.06)
			_anim_tween.parallel().tween_property(_visual_root, "scale", Vector2(1.14, 0.89), 0.06)
			_anim_tween.tween_property(_visual_root, "position", Vector2.ZERO, 0.14)
			_anim_tween.parallel().tween_property(_visual_root, "rotation", 0.0, 0.14)
			_anim_tween.parallel().tween_property(_visual_root, "scale", Vector2.ONE, 0.14)

func play_skill_anim(fx_layer: Node2D) -> void:
	if not is_instance_valid(_visual_root):
		return
	if _anim_tween and _anim_tween.is_valid():
		_anim_tween.kill()
	_anim_tween = create_tween()
	_anim_tween.tween_property(_visual_root, "position", Vector2(4, -24), 0.13).set_ease(Tween.EASE_OUT)
	_anim_tween.parallel().tween_property(_visual_root, "scale", Vector2(1.24, 1.24), 0.13)
	_anim_tween.tween_property(_visual_root, "position", Vector2.ZERO, 0.18).set_ease(Tween.EASE_IN_OUT)
	_anim_tween.parallel().tween_property(_visual_root, "scale", Vector2.ONE, 0.18)

	if _shader_mat:
		_shader_mat.set_shader_parameter("ascend_flash", 0.85)
		var ftw := create_tween()
		ftw.tween_method(func(v: float):
			if is_instance_valid(_shader_mat):
				_shader_mat.set_shader_parameter("ascend_flash", v)
		, 0.85, 0.0, 0.36)

	if (class_id == "assassin" or evo_id == "reaper") and is_instance_valid(fx_layer):
		var fx := GameData.get_evo_fx(class_id, evo_id)
		var tint: Color = fx.get("outline_color", Color("#ff4d5c"))
		spawn_afterimages(fx_layer, tint, 3)

func spawn_afterimages(fx_layer: Node2D, tint: Color, count: int = 3) -> void:
	if not is_instance_valid(fx_layer) or not is_instance_valid(_sprite):
		return
	for i in range(count):
		get_tree().create_timer(float(i) * 0.05).timeout.connect(func():
			if not is_instance_valid(fx_layer) or not is_instance_valid(self) or not is_instance_valid(_sprite):
				return
			var ghost := Sprite2D.new()
			ghost.texture = _sprite.texture
			ghost.scale = _base_sprite_scale
			ghost.position = position + Vector2(-float(i + 1) * 14.0, -8.0)
			ghost.modulate = Color(tint.r, tint.g, tint.b, 0.62)
			fx_layer.add_child(ghost)
			var tw := fx_layer.create_tween()
			tw.tween_property(ghost, "modulate:a", 0.0, 0.28)
			tw.tween_callback(func():
				if is_instance_valid(ghost): ghost.queue_free()
			)
		)

func play_ascension_pop() -> void:
	if is_instance_valid(_visual_root):
		_visual_root.scale = Vector2(1.45, 1.45)
		var tw := create_tween()
		tw.tween_property(_visual_root, "scale", Vector2.ONE, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
	if _shader_mat:
		_shader_mat.set_shader_parameter("ascend_flash", 1.0)
		var ftw := create_tween()
		ftw.tween_method(func(v: float):
			if is_instance_valid(_shader_mat):
				_shader_mat.set_shader_parameter("ascend_flash", v)
		, 1.0, 0.0, 0.65)

func update_visuals(dt: float) -> void:
	anim_t += dt
	if flash_t > 0.0:
		flash_t = maxf(0.0, flash_t - dt)
	if lunge > 0.0:
		lunge = maxf(0.0, lunge - dt * 6.5)
	if buff_aspd_t > 0.0:
		buff_aspd_t = maxf(0.0, buff_aspd_t - dt)

	if _sprite:
		if is_moving:
			var hop := absf(sin(anim_t * 14.0)) * 6.0
			_sprite.position = Vector2(lunge * 10.0, -8.0 - hop)
			_sprite.rotation = 0.08 * sin(anim_t * 14.0)
			_sprite.scale = _base_sprite_scale * Vector2(1.04, 0.96)
		else:
			var breath := sin(anim_t * 3.8)
			_sprite.position = Vector2(lunge * 10.0, -8.0 + breath * 2.2)
			_sprite.rotation = 0.0
			_sprite.scale = _base_sprite_scale * Vector2(1.0 - breath * 0.025, 1.0 + breath * 0.035)

		if _shader_mat and not is_summon:
			_shader_mat.set_shader_parameter("flash_amount", clampf(flash_t / 0.14, 0.0, 1.0))
		elif is_summon:
			_sprite.modulate = Color(2.4, 2.4, 2.4, 1.0) if flash_t > 0.0 else Color(0.55, 0.95, 0.88, 0.92)

	if _aura_ring:
		_aura_ring.modulate.a = 0.68 + 0.32 * sin(anim_t * 4.5)
	if _aura_inner_ring:
		_aura_inner_ring.modulate.a = 0.55 + 0.40 * cos(anim_t * 5.2)
	if _crown:
		_crown.position.y = -60.0 + sin(anim_t * 3.2) * 3.0

	if _hp_bg and _hp_bg.visible:
		var bw := _hp_bg.size.x - 2.0
		_hp_fill.size.x = bw * clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
		_shield_fill.size.x = bw * clampf(shield / maxf(1.0, max_hp), 0.0, 1.0)
		if not is_summon:
			_mana_fill.size.x = bw * clampf(mana / maxf(1.0, max_mana), 0.0, 1.0)

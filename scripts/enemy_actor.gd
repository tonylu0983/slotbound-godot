extends Node2D
class_name EnemyActor

var enemy_id: String = ""
var kind: String = "goblin"
var display_name: String = "哥布林"
var hp: float = 100.0
var max_hp: float = 100.0
var atk: float = 10.0
var aspd: float = 1.0
var atk_range: float = 48.0
var speed: float = 54.0
var gold_val: int = 5
var is_boss: bool = false
var is_elite: bool = false
var hit_radius: float = 24.0

var atk_cd: float = 0.4
var skill_cd: float = 99.0
var slow_t: float = 0.0
var stun_t: float = 0.0
var burn_t: float = 0.0
var burn_dps: float = 0.0
var flash_t: float = 0.0
var anim_t: float = 0.0
var kb_offset: float = 0.0
var hit_tilt: float = 0.0
var is_moving: bool = false

var _sprite: Sprite2D
var _hp_bg: ColorRect
var _hp_fill: ColorRect
var _name_lbl: Label
var _stun_lbl: Label
var _telegraph_ring: Polygon2D
var _base_sprite_scale: Vector2 = Vector2(0.155, 0.155)

func setup(p_kind: String, wave: int, start_pos: Vector2) -> void:
	kind = p_kind
	position = start_pos
	anim_t = randf() * 6.28
	enemy_id = "e_%d" % randi()
	var scale_hp := pow(1.22, float(wave - 1))
	var scale_atk := pow(1.14, float(wave - 1))

	if kind == "boss":
		is_boss = true
		is_elite = true
		hit_radius = 44.0
		skill_cd = 3.8
		gold_val = 45
		if wave == 5:
			display_name = "熔岩巨像"
			hp = 1650.0; atk = 44.0; aspd = 0.75; atk_range = 92.0; speed = 34.0
			kind = "boss_magma"
		elif wave == 10:
			display_name = "深淵骨王"
			hp = 4200.0; atk = 78.0; aspd = 0.78; atk_range = 220.0; speed = 36.0
			kind = "boss_lich"
		elif wave == 15:
			display_name = "虛空審判者"
			hp = 9800.0; atk = 120.0; aspd = 0.80; atk_range = 240.0; speed = 38.0
			kind = "boss_lich"
		elif wave == 20:
			display_name = "命運吞噬者"
			hp = 22000.0; atk = 175.0; aspd = 0.82; atk_range = 190.0; speed = 36.0
			kind = "boss_magma"
		else:
			display_name = "無盡泰坦 Lv.%d" % wave
			hp = roundf(1400.0 * scale_hp)
			atk = roundf(28.0 * scale_atk)
			aspd = 0.82; atk_range = 150.0; speed = 38.0
			kind = "boss_magma" if (wave % 10 == 5) else "boss_lich"
	else:
		match kind:
			"goblin":
				display_name = "哥布林"; hp = roundf(82.0 * scale_hp); atk = roundf(9.0 * scale_atk)
				aspd = 1.0; atk_range = 46.0; speed = 60.0; gold_val = 4; hit_radius = 22.0
			"orc":
				display_name = "獸人戰士"; hp = roundf(165.0 * scale_hp); atk = roundf(15.0 * scale_atk)
				aspd = 0.85; atk_range = 52.0; speed = 44.0; gold_val = 6; hit_radius = 28.0
			"archer":
				display_name = "暗影弓手"; hp = roundf(96.0 * scale_hp); atk = roundf(13.0 * scale_atk)
				aspd = 0.95; atk_range = 230.0; speed = 48.0; gold_val = 5; hit_radius = 22.0
			"knight":
				display_name = "黑鐵衛士"; hp = roundf(280.0 * scale_hp); atk = roundf(18.0 * scale_atk)
				aspd = 0.72; atk_range = 54.0; speed = 36.0; gold_val = 8; is_elite = true; hit_radius = 30.0
			"mage":
				display_name = "骸骨法師"; hp = roundf(120.0 * scale_hp); atk = roundf(20.0 * scale_atk)
				aspd = 0.75; atk_range = 245.0; speed = 40.0; gold_val = 7; hit_radius = 24.0
			_:
				display_name = "魔物"; hp = roundf(90.0 * scale_hp); atk = roundf(10.0 * scale_atk)
	max_hp = hp
	_build_visuals()

func _build_visuals() -> void:
	# Boss AoE danger telegraph ring on the ground
	if is_boss:
		_telegraph_ring = Polygon2D.new()
		var tpts := PackedVector2Array()
		for i in range(32):
			var a := float(i) / 32.0 * TAU
			tpts.append(Vector2(cos(a) * 205.0, sin(a) * 95.0 + 24.0))
		_telegraph_ring.polygon = tpts
		_telegraph_ring.color = Color(0.95, 0.22, 0.16, 0.0)
		_telegraph_ring.visible = false
		add_child(_telegraph_ring)

	var shadow := Polygon2D.new()
	var pts := PackedVector2Array()
	var rx := 46.0 if is_boss else 26.0
	var ry := 15.0 if is_boss else 9.0
	var sy := 42.0 if is_boss else 24.0
	for i in range(16):
		var a := float(i) / 16.0 * TAU
		pts.append(Vector2(cos(a) * rx, sin(a) * ry + sy))
	shadow.polygon = pts
	shadow.color = Color(0, 0, 0, 0.55)
	add_child(shadow)

	_sprite = Sprite2D.new()
	_sprite.texture = GameData.get_enemy_tex(kind)
	var sc := 0.29 if is_boss else (0.19 if is_elite else (0.175 if kind == "orc" else 0.155))
	_base_sprite_scale = Vector2(sc, sc)
	_sprite.scale = _base_sprite_scale
	_sprite.position = Vector2(0, -16 if is_boss else -6)
	add_child(_sprite)

	var bw := 104.0 if is_boss else 52.0
	var by := -86.0 if is_boss else -48.0
	_hp_bg = ColorRect.new()
	_hp_bg.color = Color(0.06, 0.03, 0.03, 0.92)
	_hp_bg.position = Vector2(-bw * 0.5, by)
	_hp_bg.size = Vector2(bw, 10 if is_boss else 6)
	add_child(_hp_bg)

	_hp_fill = ColorRect.new()
	_hp_fill.color = Color("#ff9838") if is_boss else (Color("#f0c850") if is_elite else Color("#e44e4e"))
	_hp_fill.position = Vector2(1, 1)
	_hp_fill.size = Vector2(bw - 2, (10 if is_boss else 6) - 2)
	_hp_bg.add_child(_hp_fill)

	_stun_lbl = Label.new()
	_stun_lbl.text = "★ 暈眩"
	_stun_lbl.visible = false
	_stun_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stun_lbl.position = Vector2(-44, by - 22)
	_stun_lbl.size = Vector2(88, 20)
	_stun_lbl.add_theme_font_size_override("font_size", 13)
	_stun_lbl.add_theme_color_override("font_color", Color("#ffe875"))
	_stun_lbl.add_theme_color_override("font_outline_color", Color("#120806"))
	_stun_lbl.add_theme_constant_override("outline_size", 4)
	add_child(_stun_lbl)

	if is_boss:
		_name_lbl = Label.new()
		_name_lbl.text = "BOSS · %s" % display_name
		_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_name_lbl.position = Vector2(-90, by - 22)
		_name_lbl.size = Vector2(180, 20)
		_name_lbl.add_theme_font_size_override("font_size", 14)
		_name_lbl.add_theme_color_override("font_color", Color("#ffcf70"))
		_name_lbl.add_theme_color_override("font_outline_color", Color("#120806"))
		_name_lbl.add_theme_constant_override("outline_size", 4)
		add_child(_name_lbl)

func apply_hit_react(is_crit: bool) -> void:
	flash_t = 0.13
	kb_offset = maxf(kb_offset, 14.0 if is_crit else 7.0)
	hit_tilt = maxf(hit_tilt, 0.22 if is_crit else 0.12)

func set_boss_telegraph(progress: float) -> void:
	if not is_boss or not is_instance_valid(_telegraph_ring):
		return
	if progress <= 0.0:
		_telegraph_ring.visible = false
	else:
		_telegraph_ring.visible = true
		var pulse := 0.14 + 0.22 * progress + 0.06 * sin(anim_t * 18.0)
		_telegraph_ring.color = Color(0.95, 0.24, 0.16, clampf(pulse, 0.08, 0.42))
		_telegraph_ring.scale = Vector2(0.7 + 0.3 * progress, 0.7 + 0.3 * progress)

func update_visuals(dt: float) -> void:
	anim_t += dt
	if flash_t > 0.0:
		flash_t = maxf(0.0, flash_t - dt)
	if kb_offset > 0.05:
		kb_offset = maxf(0.0, kb_offset - dt * 56.0)
	else:
		kb_offset = 0.0
	if hit_tilt > 0.005:
		hit_tilt = maxf(0.0, hit_tilt - dt * 1.4)
	else:
		hit_tilt = 0.0

	if _stun_lbl:
		_stun_lbl.visible = stun_t > 0.0
		if _stun_lbl.visible:
			_stun_lbl.position.x = -44.0 + sin(anim_t * 12.0) * 5.0

	if _sprite:
		var base_y := -16.0 if is_boss else -6.0
		if stun_t > 0.0:
			_sprite.position = Vector2(kb_offset + sin(anim_t * 28.0) * 2.5, base_y)
			_sprite.rotation = hit_tilt
			_sprite.scale = _base_sprite_scale
		elif is_moving:
			var hop := absf(sin(anim_t * 10.0)) * 5.0
			_sprite.position = Vector2(kb_offset, base_y - hop)
			_sprite.rotation = -0.08 + hit_tilt
			_sprite.scale = _base_sprite_scale * Vector2(1.03, 0.97)
		else:
			var breath := sin(anim_t * 5.2)
			_sprite.position = Vector2(kb_offset, base_y + breath * 2.4)
			_sprite.rotation = hit_tilt
			_sprite.scale = _base_sprite_scale * Vector2(1.0 - breath * 0.025, 1.0 + breath * 0.03)

		if flash_t > 0.0:
			_sprite.modulate = Color(2.5, 2.5, 2.5, 1.0)
		elif stun_t > 0.0:
			_sprite.modulate = Color(0.85, 0.85, 0.65, 1.0)
		elif slow_t > 0.0:
			_sprite.modulate = Color(0.55, 0.85, 1.18, 1.0)
		elif burn_t > 0.0:
			_sprite.modulate = Color(1.22, 0.72, 0.55, 1.0)
		else:
			_sprite.modulate = Color(1, 1, 1, 1)

	if _hp_fill:
		var bw := _hp_bg.size.x - 2.0
		_hp_fill.size.x = bw * clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)

extends Control
class_name Battlefield

signal board_cell_tapped(idx: int)
signal wave_cleared()
signal castle_destroyed()
signal hud_dirty()

var _bg: TextureRect
var _world: Node2D
var _grid_layer: Control
var _fx_layer: Node2D
var _castle_hp_fill: ColorRect
var _castle_flash: ColorRect
var _grid_panels: Array[Panel] = []

var unit_actors: Array[UnitActor] = []
var enemy_actors: Array[EnemyActor] = []
var projectiles: Array[Dictionary] = []

var spawn_queue: Array[Dictionary] = []
var spawn_timer: float = 0.0
var total_to_spawn: int = 0
var killed_this_wave: int = 0
var necro_counter: int = 0
var shake_amt: float = 0.0

func _ready() -> void:
	clip_contents = true
	_bg = TextureRect.new()
	_bg.texture = GameData.get_tex("res://assets/bg/arena_bg.png")
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_bg)

	_castle_flash = ColorRect.new()
	_castle_flash.color = Color(0.95, 0.15, 0.12, 0.0)
	_castle_flash.position = Vector2(0, 0)
	_castle_flash.size = Vector2(88, 520)
	add_child(_castle_flash)

	var wall_bg := ColorRect.new()
	wall_bg.color = Color(0.06, 0.04, 0.03, 0.88)
	wall_bg.position = Vector2(10, 96)
	wall_bg.size = Vector2(12, 270)
	add_child(wall_bg)
	_castle_hp_fill = ColorRect.new()
	_castle_hp_fill.color = Color("#e45252")
	_castle_hp_fill.position = Vector2(2, 2)
	_castle_hp_fill.size = Vector2(8, 266)
	wall_bg.add_child(_castle_hp_fill)

	_grid_layer = Control.new()
	_grid_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_grid_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_grid_layer)

	for i in range(9):
		var p := Panel.new()
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_grid_layer.add_child(p)
		_grid_panels.append(p)

	_world = Node2D.new()
	_world.y_sort_enabled = true
	add_child(_world)

	_fx_layer = Node2D.new()
	add_child(_fx_layer)

	resized.connect(_layout_grid)
	call_deferred("_layout_grid")

func get_cell_rect(idx: int) -> Rect2:
	var w := maxf(size.x, 720.0)
	var h := maxf(size.y, 420.0)
	var row := idx / 3
	var col := idx % 3
	var left_x := w * 0.155
	var grid_w := w * 0.38
	var top_y := h * 0.34
	var grid_h := h * 0.56
	var cw := grid_w / 3.0
	var ch := grid_h / 3.0
	return Rect2(left_x + col * cw, top_y + row * ch, cw, ch)

func _layout_grid() -> void:
	for i in range(9):
		var r := get_cell_rect(i)
		_grid_panels[i].position = r.position + Vector2(3, 3)
		_grid_panels[i].size = r.size - Vector2(6, 6)
	refresh_prep_board()

func _gui_input(event: InputEvent) -> void:
	if GameData.run.is_empty() or GameData.run.get("phase", "") != "prep":
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var pos: Vector2 = event.position
		for i in range(9):
			if get_cell_rect(i).has_point(pos):
				board_cell_tapped.emit(i)
				return
		board_cell_tapped.emit(-1)

func refresh_prep_board() -> void:
	if GameData.run.is_empty():
		return
	_update_castle_bar()
	var is_prep: bool = GameData.run["phase"] == "prep"
	var sel = GameData.run.get("selected", null)
	for i in range(9):
		var is_sel: bool = (sel != null and sel["loc"] == "board" and int(sel["idx"]) == i)
		var bg_c := Color(0.92, 0.72, 0.28, 0.26) if is_sel else (Color(0.08, 0.06, 0.04, 0.36) if is_prep else Color(0, 0, 0, 0.0))
		var bd_c := Color("#ffe291") if is_sel else (Color(0.65, 0.50, 0.28, 0.45) if is_prep else Color(0, 0, 0, 0.0))
		_grid_panels[i].add_theme_stylebox_override("panel", UITheme.make_box(bg_c, bd_c, 3 if is_sel else 1, 10, 0))

	if not is_prep:
		return

	_clear_actors()
	for i in range(9):
		var u = GameData.run["board"][i]
		if u == null:
			continue
		var r := get_cell_rect(i)
		var actor := UnitActor.new()
		actor.setup(u, r.get_center(), false)
		actor.set_combat_bars_visible(false)
		_world.add_child(actor)
		unit_actors.append(actor)

func play_evolution_ceremony(uid: String) -> void:
	for u in unit_actors:
		if is_instance_valid(u) and u.unit_id == uid:
			var fx := GameData.get_evo_fx(u.class_id, u.evo_id)
			var col: Color = fx.get("outline_color", Color("#5ce1e6"))
			var acc: Color = fx.get("accent_glow", Color("#ffe08a"))
			u.play_ascension_pop()
			CombatVFX.spawn_evolution_ceremony(_fx_layer, u.position, col, acc)
			shake_amt = maxf(shake_amt, 6.5)
			_spawn_float(u.position + Vector2(0, -64), "★ 覺醒！", acc, 22)
			return

func _clear_actors() -> void:
	for a in unit_actors:
		if is_instance_valid(a): a.queue_free()
	unit_actors.clear()
	for e in enemy_actors:
		if is_instance_valid(e): e.queue_free()
	enemy_actors.clear()
	for p in projectiles:
		if is_instance_valid(p.get("node")): p["node"].queue_free()
		if is_instance_valid(p.get("trail")): p["trail"].queue_free()
	projectiles.clear()

func start_wave_battle() -> Dictionary:
	_clear_actors()
	necro_counter = 0
	killed_this_wave = 0
	var wave: int = int(GameData.run["wave"])

	for i in range(9):
		var u = GameData.run["board"][i]
		if u == null:
			continue
		var r := get_cell_rect(i)
		var actor := UnitActor.new()
		actor.setup(u, r.get_center(), false)
		actor.set_combat_bars_visible(true)
		_world.add_child(actor)
		unit_actors.append(actor)

	var is_boss := (wave % 5 == 0)
	var is_judge := (not is_boss and wave % 4 == 0 and wave >= 4)
	spawn_queue.clear()
	var add_grp := func(k: String, cnt: int, gap: float):
		for _n in range(cnt):
			spawn_queue.append({ "kind": k, "delay": gap, "lane": randi() % 3 })

	if is_boss:
		add_grp.call("orc", 3 + wave / 3, 0.72)
		add_grp.call("archer", 2 + wave / 4, 0.65)
		spawn_queue.append({ "kind": "boss", "delay": 1.2, "lane": 1 })
		add_grp.call("goblin", 4 + wave / 3, 0.55)
	elif is_judge:
		add_grp.call("knight", 3 + wave / 4, 0.75)
		add_grp.call("archer", 4 + wave / 3, 0.48)
		add_grp.call("mage", 2 + wave / 4, 0.65)
		add_grp.call("orc", 4 + wave / 3, 0.52)
	else:
		add_grp.call("goblin", 5 + int(wave * 1.15), maxf(0.32, 0.78 - wave * 0.02))
		if wave >= 2: add_grp.call("orc", 1 + int(wave * 0.6), 0.65)
		if wave >= 3: add_grp.call("archer", 1 + int(wave * 0.45), 0.6)
		if wave >= 6: add_grp.call("knight", 1 + int((wave - 4) * 0.35), 0.8)
		if wave >= 7: add_grp.call("mage", 1 + int((wave - 5) * 0.3), 0.8)

	total_to_spawn = spawn_queue.size()
	spawn_timer = 0.25
	refresh_prep_board()
	return { "is_boss": is_boss, "is_judge": is_judge }

func _process(delta: float) -> void:
	if shake_amt > 0.1:
		shake_amt = maxf(0.0, shake_amt - delta * 24.0)
		_world.position = Vector2(randf_range(-shake_amt, shake_amt), randf_range(-shake_amt, shake_amt))
	else:
		_world.position = Vector2.ZERO

	if _castle_flash.color.a > 0.01:
		_castle_flash.color.a = maxf(0.0, _castle_flash.color.a - delta * 2.5)

	for u in unit_actors:
		if is_instance_valid(u):
			u.update_visuals(delta)
	for e in enemy_actors:
		if is_instance_valid(e):
			e.update_visuals(delta)

	if GameData.run.is_empty() or GameData.run.get("phase", "") != "battle":
		return

	var sim_dt := delta * float(GameData.run.get("speed", 1))
	_step_combat(sim_dt)

func _step_combat(sim_dt: float) -> void:
	var w := maxf(size.x, 720.0)
	var h := maxf(size.y, 420.0)
	var wave: int = int(GameData.run["wave"])

	# Spawn enemies
	if not spawn_queue.is_empty():
		spawn_timer -= sim_dt
		if spawn_timer <= 0.0:
			var item: Dictionary = spawn_queue.pop_front()
			var lane_y := h * (0.43 + float(item["lane"]) * 0.19) + randf_range(-14.0, 14.0)
			var e := EnemyActor.new()
			e.setup(String(item["kind"]), wave, Vector2(w + 35.0, lane_y))
			_world.add_child(e)
			enemy_actors.append(e)
			spawn_timer = float(item["delay"])

	# Update heroes
	for u in unit_actors:
		if not is_instance_valid(u) or u.hp <= 0.0:
			continue
		u.is_moving = false
		var nearest: EnemyActor = null
		var best_d := 99999.0
		for e in enemy_actors:
			if not is_instance_valid(e) or e.hp <= 0.0:
				continue
			var d := u.position.distance_to(e.position)
			if d < best_d:
				best_d = d
				nearest = e
		if nearest == null:
			continue

		if best_d > u.atk_range and u.atk_range < 220.0:
			u.is_moving = true
			var step := (92.0 if u.is_summon else 74.0) * sim_dt
			var dir := (nearest.position - u.position).normalized()
			u.position = Vector2(
				clampf(u.position.x + dir.x * step, w * 0.16, w * 0.88),
				clampf(u.position.y + dir.y * step, h * 0.34, h * 0.90)
			)

		var frenzy_m := 1.0 + minf(0.9, float(u.frenzy_stacks) * 0.06)
		var buff_m := 1.25 if u.buff_aspd_t > 0.0 else 1.0
		u.atk_cd -= sim_dt * u.aspd * frenzy_m * buff_m
		if u.atk_cd <= 0.0 and best_d <= u.atk_range + nearest.hit_radius + 14.0:
			u.atk_cd = 1.0
			u.lunge = 1.0
			if u.imprint == "frenzy":
				u.frenzy_stacks = mini(15, u.frenzy_stacks + 1)
			u.mana = minf(u.max_mana, u.mana + (26.0 if GameData.has_core("blood_banner") else 20.0))

			if u.mana >= u.max_mana and not u.is_summon:
				_trigger_skill(u, nearest)
			else:
				var anim_style := "ranged" if u.atk_range >= 180.0 else ("dagger" if u.class_id == "assassin" else ("heavy" if (u.evo_id in ["berserker", "bastion", "judgement"]) else "melee"))
				u.play_attack_anim(anim_style)

				var is_crit := randf() < u.crit
				var dmg := u.atk * (u.crit_dmg if is_crit else 1.0)
				if u.atk_range >= 180.0:
					var style := "arrow" if u.class_id == "ranger" else "orb"
					_fire_proj(u, nearest, dmg, is_crit, style)
					if u.evo_id == "frost_volley":
						for e2 in enemy_actors:
							if is_instance_valid(e2) and e2.hp > 0.0 and e2 != nearest:
								_fire_proj(u, e2, dmg * 0.8, false, "arrow")
								break
				else:
					var fx := GameData.get_evo_fx(u.class_id, u.evo_id)
					var slash_col: Color = fx.get("outline_color", Color("#ffe08a") if is_crit else Color("#f2c894"))
					CombatVFX.spawn_slash_arc(
						_fx_layer,
						u.position.lerp(nearest.position, 0.58) + Vector2(0, -8),
						(nearest.position - u.position).angle(),
						slash_col,
						0.62 if u.evo_id != "" else 0.48,
						randf() < 0.5
					)
					_damage_enemy(u, nearest, dmg, is_crit)
					if u.splash > 0.0:
						for o in enemy_actors:
							if o != nearest and is_instance_valid(o) and o.hp > 0.0 and o.position.distance_to(nearest.position) < u.splash:
								_damage_enemy(u, o, dmg * 0.65, false)

				if u.imprint == "chain" or u.evo_id == "arcanist":
					var hops := 3 if u.evo_id == "arcanist" else 2
					var c := 0
					var chain_pts: Array = [nearest.position + Vector2(0, -10)]
					for o in enemy_actors:
						if o != nearest and is_instance_valid(o) and o.hp > 0.0 and o.position.distance_to(nearest.position) < 185.0:
							chain_pts.append(o.position + Vector2(0, -10))
							_damage_enemy(u, o, dmg * 0.45, false, Color("#6ef0e8"))
							if u.evo_id == "arcanist":
								o.stun_t = maxf(o.stun_t, 0.35)
							c += 1
							if c >= hops:
								break
					if chain_pts.size() >= 2:
						CombatVFX.spawn_lightning_chain(_fx_layer, chain_pts, Color("#5ce8ff"))

	# Update projectiles
	for i in range(projectiles.size() - 1, -1, -1):
		var p: Dictionary = projectiles[i]
		var node: Node2D = p["node"]
		var trail: Line2D = p.get("trail", null)
		var tgt = p["target"]
		if is_instance_valid(tgt) and tgt.hp > 0.0:
			p["tx"] = tgt.position + Vector2(0, -8)
		var diff: Vector2 = p["tx"] - node.position
		var dist := diff.length()
		var step := float(p["speed"]) * sim_dt
		if dist <= step + 12.0:
			if bool(p["from_enemy"]):
				if is_instance_valid(tgt) and tgt.hp > 0.0:
					_damage_hero(tgt, float(p["dmg"]), null)
			else:
				var sp := float(p["splash"])
				if sp > 0.0:
					_spawn_burst(p["tx"], p["color"], 14 if p["style"] == "meteor" else 8)
					if p["style"] == "meteor" or (is_instance_valid(p["attacker"]) and p["attacker"].evo_id == "frost_volley"):
						CombatVFX.spawn_shockwave_ring(_fx_layer, p["tx"], minf(135.0, sp), p["color"], 0.34, 5.0)
					for e in enemy_actors:
						if is_instance_valid(e) and e.hp > 0.0 and e.position.distance_to(p["tx"]) <= sp + e.hit_radius:
							_damage_enemy(p["attacker"], e, float(p["dmg"]) if e == tgt else float(p["dmg"]) * 0.72, bool(p["is_crit"]) and e == tgt)
				elif is_instance_valid(tgt) and tgt.hp > 0.0:
					_damage_enemy(p["attacker"], tgt, float(p["dmg"]), bool(p["is_crit"]))
			if is_instance_valid(node): node.queue_free()
			if is_instance_valid(trail): trail.queue_free()
			projectiles.remove_at(i)
		else:
			node.position += (diff / dist) * step
			node.rotation = diff.angle()
			if is_instance_valid(trail):
				var tpts: Array = p["trail_pts"]
				tpts.append(node.position)
				if tpts.size() > 6:
					tpts.remove_at(0)
				trail.points = PackedVector2Array(tpts)

	# Update enemies
	var castle_x := w * 0.12
	for i in range(enemy_actors.size() - 1, -1, -1):
		var e: EnemyActor = enemy_actors[i]
		if not is_instance_valid(e) or e.hp <= 0.0:
			if is_instance_valid(e): e.queue_free()
			enemy_actors.remove_at(i)
			continue
		e.is_moving = false
		if e.slow_t > 0.0: e.slow_t = maxf(0.0, e.slow_t - sim_dt)
		if e.stun_t > 0.0:
			e.stun_t = maxf(0.0, e.stun_t - sim_dt)
			e.set_boss_telegraph(0.0)
			continue
		if e.burn_t > 0.0:
			e.burn_t -= sim_dt
			e.hp -= e.burn_dps * sim_dt
			if e.hp <= 0.0:
				_handle_enemy_death(e, null)
				e.queue_free()
				enemy_actors.remove_at(i)
				continue

		var slow_mul := 0.62 if e.slow_t > 0.0 else 1.0
		if e.is_boss:
			e.skill_cd -= sim_dt
			if e.skill_cd < 0.9 and e.skill_cd > 0.0:
				e.set_boss_telegraph(clampf((0.9 - e.skill_cd) / 0.9, 0.0, 1.0))
			else:
				e.set_boss_telegraph(0.0)
			if e.skill_cd <= 0.0:
				e.skill_cd = 4.2
				e.set_boss_telegraph(0.0)
				shake_amt = 9.0
				CombatVFX.spawn_shockwave_ring(_fx_layer, e.position + Vector2(0, 20), 210.0, Color("#ff6838"), 0.45, 9.0)
				_spawn_burst(e.position, Color("#ff7e38"), 20)
				for u in unit_actors:
					if is_instance_valid(u) and u.hp > 0.0 and u.position.distance_to(e.position) < 210.0:
						_damage_hero(u, roundf(e.atk * 1.35), e)

		var target_u: UnitActor = null
		var best_d := 99999.0
		for u in unit_actors:
			if is_instance_valid(u) and u.hp > 0.0:
				var d := e.position.distance_to(u.position)
				if d < best_d:
					best_d = d
					target_u = u

		if target_u != null and best_d <= e.atk_range + e.hit_radius + 26.0:
			e.atk_cd -= sim_dt * e.aspd * slow_mul
			if e.atk_cd <= 0.0:
				e.atk_cd = 1.0
				if e.atk_range >= 160.0:
					_fire_enemy_proj(e, target_u)
				else:
					_damage_hero(target_u, e.atk, e)
		elif e.position.x <= castle_x + e.hit_radius:
			e.atk_cd -= sim_dt * e.aspd * slow_mul
			if e.atk_cd <= 0.0:
				e.atk_cd = 1.0
				var wdmg := 14 if e.is_boss else (7 if e.is_elite else 4)
				GameData.run["castle_hp"] = maxi(0, int(GameData.run["castle_hp"]) - wdmg)
				_castle_flash.color.a = 0.52
				shake_amt = 8.0
				SFX.play("castle_hit")
				SFX.vibrate(32)
				_spawn_float(Vector2(castle_x + 20, e.position.y - 20), "-%d" % wdmg, Color("#ff5e5e"), 22)
				_update_castle_bar()
				hud_dirty.emit()
				if int(GameData.run["castle_hp"]) <= 0:
					castle_destroyed.emit()
					return
		else:
			e.is_moving = true
			if target_u != null and best_d < 190.0:
				e.position += (target_u.position - e.position).normalized() * e.speed * slow_mul * sim_dt
			else:
				e.position.x -= e.speed * slow_mul * sim_dt

	if spawn_queue.is_empty() and enemy_actors.is_empty():
		wave_cleared.emit()

func _trigger_skill(u: UnitActor, target: EnemyActor) -> void:
	u.mana = 0.0
	u.play_skill_anim(_fx_layer)
	var fx := GameData.get_evo_fx(u.class_id, u.evo_id)
	var fx_col: Color = fx.get("outline_color", Color("#ffe08a"))
	_spawn_burst(u.position, fx_col, 10)

	# 1. PALADIN / ORACLE / JUDGEMENT
	if u.class_id == "paladin":
		if u.evo_id == "oracle":
			for ally in unit_actors:
				if is_instance_valid(ally) and ally.hp > 0.0:
					var heal := roundf(u.max_hp * 0.24)
					ally.hp = minf(ally.max_hp, ally.hp + heal)
					ally.buff_aspd_t = 4.0
					CombatVFX.spawn_holy_pillar(_fx_layer, ally.position, Color("#ffe875"), 44.0)
					_spawn_float(ally.position + Vector2(0, -36), "+%d" % int(heal), Color("#78eb8c"), 18)
		else:
			var rec: UnitActor = u
			var lowest := 2.0
			for ally in unit_actors:
				if is_instance_valid(ally) and ally.hp > 0.0 and (ally.hp / ally.max_hp) < lowest:
					lowest = ally.hp / ally.max_hp
					rec = ally
			var heal := roundf(u.max_hp * 0.30)
			rec.hp = minf(rec.max_hp, rec.hp + heal)
			rec.shield += roundf(u.max_hp * 0.18)
			CombatVFX.spawn_holy_pillar(_fx_layer, rec.position, Color("#ffe488"), 42.0)
			_spawn_float(rec.position + Vector2(0, -34), "+%d" % int(heal), Color("#78eb8c"), 19)
			if u.evo_id == "judgement":
				var self_heal := roundf(u.max_hp * 0.20)
				u.hp = minf(u.max_hp, u.hp + self_heal)
				CombatVFX.spawn_holy_pillar(_fx_layer, u.position, Color("#ffa638"), 72.0)
				CombatVFX.spawn_shockwave_ring(_fx_layer, u.position + Vector2(0, 14), 175.0, Color("#ff9838"), 0.42, 7.0)
				shake_amt = maxf(shake_amt, 6.0)
				for e in enemy_actors:
					if is_instance_valid(e) and e.hp > 0.0 and e.position.distance_to(u.position) < 175.0:
						_damage_enemy(u, e, u.atk * 2.2, true, Color("#ffe680"))
		return

	if not is_instance_valid(target) or target.hp <= 0.0:
		return

	# 2. WARRIOR / BERSERKER / BASTION
	if u.class_id == "warrior":
		if u.evo_id == "berserker":
			var ang := (target.position - u.position).angle()
			CombatVFX.spawn_slash_arc(_fx_layer, u.position.lerp(target.position, 0.5), ang, Color("#ff3b2e"), 1.25, false)
			CombatVFX.spawn_slash_arc(_fx_layer, u.position.lerp(target.position, 0.5), ang + 0.25, Color("#ff9838"), 1.15, true)
			CombatVFX.spawn_shockwave_ring(_fx_layer, target.position, 125.0, Color("#ff4433"), 0.36, 6.5)
			for e in enemy_actors:
				if is_instance_valid(e) and e.hp > 0.0 and e.position.distance_to(target.position) < u.splash + 60.0:
					_damage_enemy(u, e, u.atk * 2.45, true, Color("#ff6852"))
					CombatVFX.spawn_life_drain_orb(_fx_layer, e.position, u, Color("#ff3b2e"))
		elif u.evo_id == "bastion":
			u.shield += roundf(u.max_hp * 0.22)
			CombatVFX.spawn_shockwave_ring(_fx_layer, u.position + Vector2(0, 14), 115.0, Color("#f5c84c"), 0.34, 7.0)
			CombatVFX.spawn_shockwave_ring(_fx_layer, u.position + Vector2(0, 14), 155.0, Color("#fff6c4"), 0.44, 5.0)
			_spawn_burst(u.position, Color("#ffd966"), 16)
			shake_amt = maxf(shake_amt, 6.5)
			for e in enemy_actors:
				if is_instance_valid(e) and e.hp > 0.0 and e.position.distance_to(target.position) < u.splash + 64.0:
					_damage_enemy(u, e, u.atk * 1.9, true, Color("#ffe49e"))
					e.stun_t = maxf(e.stun_t, 1.4)
		else:
			CombatVFX.spawn_slash_arc(_fx_layer, u.position.lerp(target.position, 0.55), (target.position - u.position).angle(), Color("#ff9c54"), 0.85, false)
			CombatVFX.spawn_shockwave_ring(_fx_layer, target.position, 96.0, Color("#ff9c54"), 0.32, 5.0)
			for e in enemy_actors:
				if is_instance_valid(e) and e.hp > 0.0 and e.position.distance_to(target.position) < u.splash + 60.0:
					_damage_enemy(u, e, u.atk * 1.85, true, Color("#ff9c54"))

	# 3. RANGER / SNIPER / FROST VOLLEY
	elif u.class_id == "ranger":
		if u.evo_id == "sniper":
			var cnt := 0
			for e in enemy_actors:
				if is_instance_valid(e) and e.hp > 0.0:
					CombatVFX.spawn_sniper_beam(_fx_layer, u.position + Vector2(14, -10), e.position + Vector2(0, -10), Color("#6eff9e"))
					_damage_enemy(u, e, u.atk * 2.35, true, Color("#a6f77e"))
					cnt += 1
					if cnt >= 3: break
		elif u.evo_id == "frost_volley":
			var cnt := 0
			for e in enemy_actors:
				if is_instance_valid(e) and e.hp > 0.0:
					_fire_proj(u, e, u.atk * 1.65, true, "arrow")
					cnt += 1
					if cnt >= 3: break
			CombatVFX.spawn_shockwave_ring(_fx_layer, u.position, 72.0, Color("#7ae8ff"), 0.32, 4.5)
		else:
			var cnt := 0
			for e in enemy_actors:
				if is_instance_valid(e) and e.hp > 0.0:
					_fire_proj(u, e, u.atk * 1.55, true, "arrow")
					cnt += 1
					if cnt >= 3: break

	# 4. MAGE / PYROMANCER / ARCANIST
	elif u.class_id == "mage":
		if u.evo_id == "pyromancer":
			var imp_pos := target.position
			var dmg_val := u.atk * 2.45
			var rad := u.splash + 45.0
			CombatVFX.spawn_sky_meteor(_fx_layer, imp_pos, Color("#ff7b29"), func():
				if not is_instance_valid(self): return
				shake_amt = maxf(shake_amt, 7.5)
				for e in enemy_actors:
					if is_instance_valid(e) and e.hp > 0.0 and e.position.distance_to(imp_pos) <= rad + e.hit_radius:
						_damage_enemy(u, e, dmg_val, true, Color("#ff8a3d"))
						e.burn_t = maxf(e.burn_t, 3.5)
						e.burn_dps = maxf(e.burn_dps, roundf(u.atk * 0.45))
			)
		elif u.evo_id == "arcanist":
			var pts: Array = [u.position + Vector2(12, -12)]
			var hit_cnt := 0
			for e in enemy_actors:
				if is_instance_valid(e) and e.hp > 0.0:
					pts.append(e.position + Vector2(0, -10))
					_damage_enemy(u, e, u.atk * 2.0, true, Color("#70fff8"))
					e.stun_t = maxf(e.stun_t, 0.75)
					hit_cnt += 1
					if hit_cnt >= 4: break
			CombatVFX.spawn_lightning_chain(_fx_layer, pts, Color("#42fff2"))
		else:
			_fire_proj(u, target, u.atk * 2.25, true, "meteor")

	# 5. ASSASSIN / REAPER / VENOM
	elif u.class_id == "assassin":
		if u.evo_id == "reaper":
			CombatVFX.spawn_shadow_cross(_fx_layer, target.position + Vector2(0, -8), Color("#ff3048"))
			_damage_enemy(u, target, u.atk * 2.85, true, Color("#ff4d5c"))
		elif u.evo_id == "venom":
			var vpos := target.position
			CombatVFX.spawn_venom_cloud(_fx_layer, vpos, 130.0, Color("#5eff52"))
			for e in enemy_actors:
				if is_instance_valid(e) and e.hp > 0.0 and e.position.distance_to(vpos) <= 130.0 + e.hit_radius:
					_damage_enemy(u, e, u.atk * 2.0, e == target, Color("#72f56b"))
					e.burn_t = maxf(e.burn_t, 4.0)
					e.burn_dps = maxf(e.burn_dps, roundf(u.atk * 0.42))
		else:
			CombatVFX.spawn_shadow_cross(_fx_layer, target.position + Vector2(0, -8), Color("#ff6969"))
			_damage_enemy(u, target, u.atk * 2.65, true, Color("#ff6969"))

func _damage_enemy(attacker, e: EnemyActor, raw_dmg: float, is_crit: bool, col_override: Color = Color.TRANSPARENT) -> void:
	if not is_instance_valid(e) or e.hp <= 0.0:
		return
	var dmg := raw_dmg
	if is_instance_valid(attacker) and attacker.imprint == "execute" and (e.hp / e.max_hp) < 0.35:
		dmg *= 1.65
	if (e.is_boss or e.is_elite) and GameData.has_core("boss_slayer"):
		dmg *= 1.35
	var final_dmg := maxf(1.0, roundf(dmg))
	e.hp -= final_dmg
	e.apply_hit_react(is_crit)

	if is_crit:
		SFX.play("crit")
		shake_amt = maxf(shake_amt, 4.5)
	elif randf() < 0.45:
		SFX.play("hit")

	var col := col_override if col_override.a > 0.01 else (Color("#ffe173") if is_crit else Color("#f7f0e2"))
	_spawn_float(e.position + Vector2(randf_range(-10, 10), -e.hit_radius - 16), "%d%s" % [int(final_dmg), "!" if is_crit else ""], col, 21 if is_crit else 16)

	if is_instance_valid(attacker) and attacker.hp > 0.0:
		var leech := (0.20 if attacker.imprint == "vampiric" else 0.0) + (0.15 if attacker.evo_id == "berserker" else 0.0)
		if leech > 0.0:
			attacker.hp = minf(attacker.max_hp, attacker.hp + maxf(1.0, roundf(final_dmg * leech)))
			if randf() < 0.45:
				CombatVFX.spawn_life_drain_orb(_fx_layer, e.position, attacker, Color("#ff4757"))
		if attacker.imprint == "frost" or attacker.evo_id == "frost_volley":
			e.slow_t = maxf(e.slow_t, 2.2)
		if attacker.evo_id == "venom" or attacker.evo_id == "pyromancer":
			e.burn_t = maxf(e.burn_t, 3.0)
			e.burn_dps = maxf(e.burn_dps, roundf(attacker.atk * 0.38))

	if e.hp <= 0.0:
		_handle_enemy_death(e, attacker)

func _handle_enemy_death(e: EnemyActor, killer) -> void:
	killed_this_wave += 1
	GameData.run["total_kills"] = int(GameData.run["total_kills"]) + 1
	GameData.run["gold"] = int(GameData.run["gold"]) + e.gold_val
	_spawn_burst(e.position, Color("#ff9848") if e.is_boss else Color("#c96b4b"), 24 if e.is_boss else 10)

	if is_instance_valid(killer):
		if killer.imprint == "greed":
			GameData.run["gold"] = int(GameData.run["gold"]) + 3
			_spawn_float(e.position + Vector2(0, -32), "+3G", Color("#ebb94b"), 17)
		if killer.imprint == "overlord" and not killer.is_summon:
			_spawn_skeleton(e.position, killer.atk * 0.48, killer.max_hp * 0.42)
		if killer.imprint == "detonate":
			var boom := roundf(e.max_hp * 0.22)
			_spawn_burst(e.position, Color("#ff8e42"), 14)
			for o in enemy_actors:
				if o != e and is_instance_valid(o) and o.hp > 0.0 and o.position.distance_to(e.position) < 115.0:
					o.hp -= boom
					o.apply_hit_react(false)
					_spawn_float(o.position + Vector2(0, -24), "%d" % int(boom), Color("#ff9452"), 17)
					if o.hp <= 0.0:
						_handle_enemy_death(o, null)
		if killer.evo_id == "reaper":
			killer.mana = killer.max_mana

	if GameData.has_core("necromancy"):
		necro_counter += 1
		if necro_counter >= 4:
			necro_counter = 0
			var wv := int(GameData.run["wave"])
			_spawn_skeleton(e.position + Vector2(-24, 0), 26.0 + wv * 6.0, 180.0 + wv * 32.0)

	hud_dirty.emit()

func _spawn_skeleton(pos: Vector2, p_atk: float, p_hp: float) -> void:
	var sk := UnitActor.new()
	sk.setup({}, pos, true, p_atk, p_hp)
	sk.set_combat_bars_visible(true)
	_world.add_child(sk)
	unit_actors.append(sk)
	_spawn_burst(pos, Color("#62e5d6"), 10)

func _damage_hero(u: UnitActor, raw_dmg: float, melee_attacker) -> void:
	var dmg := raw_dmg
	if u.imprint == "thorns":
		dmg = roundf(dmg * 0.85)
		if is_instance_valid(melee_attacker) and melee_attacker.hp > 0.0:
			var rd := roundf(raw_dmg * 0.35)
			melee_attacker.hp -= rd
			_spawn_float(melee_attacker.position + Vector2(0, -24), "%d" % int(rd), Color("#9be880"), 15)
			if melee_attacker.hp <= 0.0:
				_handle_enemy_death(melee_attacker, u)
	if u.shield > 0.0:
		var ab := minf(u.shield, dmg)
		u.shield -= ab
		dmg -= ab
	if dmg > 0.0:
		u.hp -= dmg
		u.flash_t = 0.14
		if u.hp <= 0.0:
			_spawn_burst(u.position, Color("#e87a58"), 12)
			u.queue_free()

func _fire_proj(u: UnitActor, tgt: EnemyActor, dmg: float, is_crit: bool, style: String) -> void:
	var col := Color("#ff8b3d") if style == "meteor" else (Color("#70e2ff") if (style == "arrow" and u.evo_id == "frost_volley") else (Color("#a8f07a") if style == "arrow" else Color("#65d6ff")))
	var start_pos := u.position + Vector2(16, -10)

	var node := Sprite2D.new()
	node.texture = GameData.get_tex("res://assets/ui/fx_glow_dot.png")
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	node.material = mat
	node.modulate = col
	var sc := 0.55 if style == "meteor" else (0.34 if style == "orb" else 0.28)
	node.scale = Vector2(sc * (1.45 if style == "arrow" else 1.0), sc * (0.65 if style == "arrow" else 1.0))
	node.position = start_pos
	_fx_layer.add_child(node)

	var trail := Line2D.new()
	trail.width = 7.0 if style == "meteor" else (4.0 if style == "orb" else 3.0)
	trail.default_color = Color(col.r, col.g, col.b, 0.65)
	trail.material = mat
	trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
	trail.end_cap_mode = Line2D.LINE_CAP_ROUND
	trail.points = PackedVector2Array([start_pos, start_pos])
	_fx_layer.add_child(trail)

	projectiles.append({
		"node": node, "trail": trail, "trail_pts": [start_pos],
		"from_enemy": false, "attacker": u, "target": tgt,
		"tx": tgt.position + Vector2(0, -8),
		"speed": 620.0 if style == "arrow" else (410.0 if style == "meteor" else 480.0),
		"dmg": dmg, "is_crit": is_crit, "style": style, "color": col,
		"splash": maxf(120.0, u.splash + 36.0) if style == "meteor" else u.splash
	})

func _fire_enemy_proj(e: EnemyActor, tgt: UnitActor) -> void:
	var start_pos := e.position + Vector2(-12, -8)
	var col := Color("#ff5b5b")

	var node := Sprite2D.new()
	node.texture = GameData.get_tex("res://assets/ui/fx_glow_dot.png")
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	node.material = mat
	node.modulate = col
	node.scale = Vector2(0.32, 0.26)
	node.position = start_pos
	_fx_layer.add_child(node)

	var trail := Line2D.new()
	trail.width = 3.0
	trail.default_color = Color(col.r, col.g, col.b, 0.6)
	trail.material = mat
	trail.points = PackedVector2Array([start_pos, start_pos])
	_fx_layer.add_child(trail)

	projectiles.append({
		"node": node, "trail": trail, "trail_pts": [start_pos],
		"from_enemy": true, "attacker": e, "target": tgt,
		"tx": tgt.position + Vector2(0, -8), "speed": 390.0, "dmg": e.atk, "is_crit": false,
		"style": "enemy", "color": col, "splash": 0.0
	})

func _spawn_burst(pos: Vector2, col: Color, count: int) -> void:
	CombatVFX.spawn_glow_burst(_fx_layer, pos, col, count)

func _spawn_float(pos: Vector2, text: String, col: Color, fsize: int) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.position = pos - Vector2(36, 12)
	lbl.size = Vector2(72, 24)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", fsize)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color("#0c0704"))
	lbl.add_theme_constant_override("outline_size", 4)
	_fx_layer.add_child(lbl)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 42.0, 0.72).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.72).set_delay(0.22)
	tw.chain().tween_callback(lbl.queue_free)

func _update_castle_bar() -> void:
	if GameData.run.is_empty():
		return
	var pct := clampf(float(GameData.run["castle_hp"]) / maxf(1.0, float(GameData.run["castle_max_hp"])), 0.0, 1.0)
	var fh := 266.0 * pct
	_castle_hp_fill.position.y = 2.0 + (266.0 - fh)
	_castle_hp_fill.size.y = fh

extends PanelContainer
class_name SlotMachine

signal spin_resolved(wins: Array, from_nudge: bool)
signal state_changed()

var _grid: GridContainer
var _cells: Array[Button] = []
var _cell_icons: Array[TextureRect] = []
var _cell_names: Array[Label] = []
var _cell_locks: Array[Label] = []
var _payline_layer: Node2D
var _nudge_bar: HBoxContainer

func _ready() -> void:
	add_theme_stylebox_override("panel", UITheme.make_box(Color("#1d1610"), UITheme.COL_BRASS, 3, 18, 12))

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 8)
	add_child(root_vbox)

	var board_wrap := Control.new()
	board_wrap.custom_minimum_size = Vector2(0, 316)
	board_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(board_wrap)

	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.set_anchors_preset(Control.PRESET_FULL_RECT)
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	board_wrap.add_child(_grid)

	for i in range(9):
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 96)
		btn.pressed.connect(_on_cell_pressed.bind(i))
		_grid.add_child(btn)
		_cells.append(btn)

		var vb := VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(vb)

		var tex_rect := TextureRect.new()
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.custom_minimum_size = Vector2(68, 68)
		tex_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(tex_rect)
		_cell_icons.append(tex_rect)

		var lbl := Label.new()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", UITheme.COL_TEXT_MUTED)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(lbl)
		_cell_names.append(lbl)

		var lock_lbl := Label.new()
		lock_lbl.text = "LOCK"
		lock_lbl.position = Vector2(8, 4)
		lock_lbl.add_theme_font_size_override("font_size", 12)
		lock_lbl.add_theme_color_override("font_color", UITheme.COL_GOLD_BRIGHT)
		lock_lbl.visible = false
		lock_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(lock_lbl)
		_cell_locks.append(lock_lbl)

	_payline_layer = Node2D.new()
	board_wrap.add_child(_payline_layer)

	# Column nudge bar (visible only in Nudge Mode)
	_nudge_bar = HBoxContainer.new()
	_nudge_bar.add_theme_constant_override("separation", 10)
	_nudge_bar.visible = false
	root_vbox.add_child(_nudge_bar)
	var col_names := ["微調左列", "微調中列", "微調右列"]
	for c in range(3):
		var nb := Button.new()
		nb.text = col_names[c]
		nb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nb.custom_minimum_size = Vector2(0, 42)
		nb.add_theme_font_size_override("font_size", 16)
		UITheme.style_teal_cta(nb)
		nb.pressed.connect(nudge_column.bind(c))
		_nudge_bar.add_child(nb)

func render_reels(wins: Array = []) -> void:
	if GameData.run.is_empty():
		return
	var win_map: Dictionary = {}
	for w in wins:
		for ci in w["line"]["cells"]:
			win_map[ci] = "prism" if bool(w["is_prism_jackpot"]) else "win"

	var nudge_on := bool(GameData.run.get("nudge_mode", false))
	_nudge_bar.visible = nudge_on

	for i in range(9):
		var sid := String(GameData.run["reels"][i])
		var sym: Dictionary = GameData.SYMBOLS.get(sid, GameData.SYMBOLS["warrior"])
		_cell_icons[i].texture = GameData.get_symbol_tex(sid)
		_cell_names[i].text = String(sym["name"])
		_cell_names[i].add_theme_color_override("font_color", sym["color"])
		var locked := bool(GameData.run["locks"][i])
		_cell_locks[i].visible = locked

		var bg := Color("#231c15")
		var bd := Color("#4c3b2a")
		var bw := 2
		if win_map.has(i):
			if win_map[i] == "prism":
				bg = Color("#1e4240"); bd = UITheme.COL_ESSENCE; bw = 3
			else:
				bg = Color("#463315"); bd = UITheme.COL_GOLD_BRIGHT; bw = 3
		elif locked:
			bg = Color("#382a16"); bd = UITheme.COL_GOLD; bw = 3
		elif nudge_on:
			bd = UITheme.COL_ESSENCE; bw = 2
		UITheme.style_button(_cells[i], bg, bd, UITheme.COL_TEXT_MAIN, 12, bw)

func clear_paylines() -> void:
	for c in _payline_layer.get_children():
		c.queue_free()

func draw_paylines(wins: Array) -> void:
	clear_paylines()
	for w in wins:
		var c0: Button = _cells[int(w["line"]["cells"][0])]
		var c2: Button = _cells[int(w["line"]["cells"][2])]
		var p0 := c0.position + c0.size * 0.5
		var p2 := c2.position + c2.size * 0.5
		var line := Line2D.new()
		line.width = 9.0
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		line.end_cap_mode = Line2D.LINE_CAP_ROUND
		line.default_color = Color("#5ce1e6", 0.85) if bool(w["is_prism_jackpot"]) else Color("#ffe08a", 0.85)
		line.points = PackedVector2Array([p0, p2])
		_payline_layer.add_child(line)

func _on_cell_pressed(idx: int) -> void:
	if GameData.run.is_empty() or GameData.run["phase"] != "prep" or bool(GameData.run["spinning"]):
		return
	if bool(GameData.run["nudge_mode"]):
		nudge_column(idx % 3)
		return
	if bool(GameData.run["locks"][idx]):
		GameData.run["locks"][idx] = false
	else:
		var cnt := 0
		for l in GameData.run["locks"]:
			if l: cnt += 1
		if cnt >= 2:
			return
		GameData.run["locks"][idx] = true
	SFX.play("click")
	render_reels()
	state_changed.emit()

func nudge_column(col: int) -> void:
	if GameData.run.is_empty() or GameData.run["phase"] != "prep" or bool(GameData.run["spinning"]):
		return
	if int(GameData.run["nudges"]) <= 0:
		return
	GameData.run["nudges"] = int(GameData.run["nudges"]) - 1
	var top := String(GameData.run["reels"][col])
	var mid := String(GameData.run["reels"][3 + col])
	var bot := String(GameData.run["reels"][6 + col])
	GameData.run["reels"][col] = bot
	GameData.run["reels"][3 + col] = top
	GameData.run["reels"][6 + col] = mid
	GameData.run["nudge_mode"] = false
	SFX.play("reel_stop")
	SFX.vibrate(18)
	var wins := GameData.evaluate_paylines(GameData.run["reels"])
	render_reels(wins)
	draw_paylines(wins)
	spin_resolved.emit(wins, true)

func do_spin() -> void:
	if GameData.run.is_empty() or GameData.run["phase"] != "prep" or bool(GameData.run["spinning"]):
		return
	GameData.run["nudge_mode"] = false
	var cost := GameData.get_spin_cost()
	var is_free := GameData.has_core("free_spin") and randf() < 0.25
	if not is_free and int(GameData.run["gold"]) < cost:
		SFX.play("click")
		return
	if not is_free:
		GameData.run["gold"] = int(GameData.run["gold"]) - cost

	GameData.run["spinning"] = true
	var fate_boost := int(GameData.run["fate"]) >= 100
	if fate_boost:
		GameData.run["fate"] = 0

	SFX.play("click")
	SFX.vibrate(16)
	clear_paylines()
	state_changed.emit()

	var next_reels: Array = GameData.run["reels"].duplicate()
	for i in range(9):
		if not bool(GameData.run["locks"][i]):
			next_reels[i] = GameData.pick_random_symbol()
	if fate_boost:
		next_reels[4] = "wild"
		var picks := ["warrior", "ranger", "mage", "paladin", "assassin"]
		var chosen: String = picks[randi() % picks.size()]
		if not bool(GameData.run["locks"][3]): next_reels[3] = chosen
		if not bool(GameData.run["locks"][5]): next_reels[5] = chosen

	# Visual spin wobble on unlocked cells
	for i in range(9):
		if not bool(GameData.run["locks"][i]):
			var tw := create_tween().set_loops(4)
			tw.tween_property(_cell_icons[i], "modulate:a", 0.35, 0.06)
			tw.tween_property(_cell_icons[i], "modulate:a", 1.0, 0.06)

	var delays := [0.22, 0.39, 0.56]
	for col in range(3):
		var on_stop := func(c: int):
			for row in range(3):
				var idx := row * 3 + c
				GameData.run["reels"][idx] = next_reels[idx]
				_cell_icons[idx].modulate.a = 1.0
				var pop := create_tween()
				pop.tween_property(_cell_icons[idx], "scale", Vector2(1.14, 1.14), 0.08)
				pop.tween_property(_cell_icons[idx], "scale", Vector2.ONE, 0.1)
			SFX.play("reel_stop", 0.06)
			render_reels()
			if c == 2:
				GameData.run["spinning"] = false
				for k in range(9):
					GameData.run["locks"][k] = false
				var wins := GameData.evaluate_paylines(GameData.run["reels"])
				render_reels(wins)
				draw_paylines(wins)
				spin_resolved.emit(wins, false)
		get_tree().create_timer(delays[col]).timeout.connect(on_stop.bind(col))

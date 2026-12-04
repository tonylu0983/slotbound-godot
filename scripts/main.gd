extends Control

var _hud_wave: Label
var _hud_hp: Label
var _hud_gold: Label
var _hud_essence: Label
var _btn_speed: Button
var _btn_shop: Button
var _btn_audio: Button

var _battlefield: Battlefield
var _banner_panel: PanelContainer
var _banner_lbl: Label

var _bench_row: HBoxContainer
var _bench_slots_box: HBoxContainer
var _bench_count_lbl: Label
var _btn_feed_all: Button

var _sel_row: HBoxContainer
var _sel_title_lbl: Label
var _sel_sub_lbl: Label
var _btn_sel_core: Button

var _fate_lbl: Label
var _fate_bar: ProgressBar
var _btn_cores_badge: Button
var _slot: SlotMachine

var _btn_nudge: Button
var _btn_spin: Button
var _btn_battle: Button

var _toast_lbl: Label
var _modal_bg: ColorRect
var _modal_box: PanelContainer
var _modal_content: VBoxContainer
var _modal_dismissible: bool = true

var _title_overlay: Control
var _title_best_lbl: Label
var _title_crest_lbl: Label
var _keep_grid: GridContainer
var _btn_resume: Button

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_layout()
	_build_title_screen()
	_build_modal_layer()
	_show_title_screen()

func _build_layout() -> void:
	var bg := ColorRect.new()
	bg.color = UITheme.COL_BG_DEEP
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var main_vb := VBoxContainer.new()
	main_vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	main_vb.add_theme_constant_override("separation", 0)
	add_child(main_vb)

	# 1. TOP HUD BAR
	var hud_panel := PanelContainer.new()
	hud_panel.custom_minimum_size = Vector2(0, 74)
	hud_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color("#1e1712"), UITheme.COL_BRASS, 2, 0, 10))
	main_vb.add_child(hud_panel)

	var hud_hb := HBoxContainer.new()
	hud_hb.add_theme_constant_override("separation", 8)
	hud_panel.add_child(hud_hb)

	_hud_wave = _make_pill(hud_hb, "W1/20", UITheme.COL_GOLD_BRIGHT)
	_hud_hp = _make_pill(hud_hb, "HP 100", Color("#ff8a8a"))
	_hud_gold = _make_pill(hud_hb, "G 65", UITheme.COL_GOLD)
	_hud_essence = _make_pill(hud_hb, "E 10", UITheme.COL_ESSENCE)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_hb.add_child(spacer)

	_btn_speed = _make_hud_btn(hud_hb, "1x", _on_speed_pressed)
	_btn_shop = _make_hud_btn(hud_hb, "商店", func(): _open_shop_modal("shop"))
	_btn_audio = _make_hud_btn(hud_hb, "音效", _on_audio_pressed)
	_make_hud_btn(hud_hb, "說明", _open_help_modal)

	# 2. BATTLEFIELD ARENA (~440px tall)
	var arena_holder := Control.new()
	arena_holder.custom_minimum_size = Vector2(0, 440)
	arena_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vb.add_child(arena_holder)

	_battlefield = Battlefield.new()
	_battlefield.set_anchors_preset(Control.PRESET_FULL_RECT)
	_battlefield.board_cell_tapped.connect(_on_board_cell_tapped)
	_battlefield.wave_cleared.connect(_on_wave_cleared)
	_battlefield.castle_destroyed.connect(func(): _end_run(false))
	_battlefield.hud_dirty.connect(_update_hud)
	arena_holder.add_child(_battlefield)

	# Floating Arena Banner (Boss / Jackpot / Wave Clear)
	_banner_panel = PanelContainer.new()
	_banner_panel.visible = false
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.14, 0.10, 0.06, 0.94), UITheme.COL_GOLD, 3, 14, 14))
	_banner_panel.set_anchors_preset(Control.PRESET_CENTER)
	_banner_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	arena_holder.add_child(_banner_panel)

	_banner_lbl = Label.new()
	_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_lbl.add_theme_font_size_override("font_size", 26)
	_banner_lbl.add_theme_color_override("font_color", UITheme.COL_GOLD_BRIGHT)
	_banner_panel.add_child(_banner_lbl)

	# 3. BENCH / SELECTED BAR
	var bench_panel := PanelContainer.new()
	bench_panel.custom_minimum_size = Vector2(0, 96)
	bench_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color("#17120e"), UITheme.COL_BRASS_DIM, 2, 0, 8))
	main_vb.add_child(bench_panel)

	_bench_row = HBoxContainer.new()
	_bench_row.add_theme_constant_override("separation", 8)
	bench_panel.add_child(_bench_row)

	var bl_vb := VBoxContainer.new()
	bl_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	_bench_row.add_child(bl_vb)
	var btitle := Label.new()
	btitle.text = "備戰"
	btitle.add_theme_font_size_override("font_size", 15)
	btitle.add_theme_color_override("font_color", UITheme.COL_TEXT_MUTED)
	bl_vb.add_child(btitle)
	_bench_count_lbl = Label.new()
	_bench_count_lbl.text = "0/6"
	_bench_count_lbl.add_theme_font_size_override("font_size", 14)
	_bench_count_lbl.add_theme_color_override("font_color", UITheme.COL_GOLD)
	bl_vb.add_child(_bench_count_lbl)

	_bench_slots_box = HBoxContainer.new()
	_bench_slots_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bench_slots_box.add_theme_constant_override("separation", 6)
	_bench_row.add_child(_bench_slots_box)

	_btn_feed_all = Button.new()
	_btn_feed_all.text = "一鍵餵核心"
	_btn_feed_all.custom_minimum_size = Vector2(124, 68)
	_btn_feed_all.add_theme_font_size_override("font_size", 16)
	UITheme.style_dark_btn(_btn_feed_all)
	_btn_feed_all.pressed.connect(_on_feed_all_pressed)
	_bench_row.add_child(_btn_feed_all)

	_sel_row = HBoxContainer.new()
	_sel_row.visible = false
	_sel_row.add_theme_constant_override("separation", 8)
	bench_panel.add_child(_sel_row)

	var sel_vb := VBoxContainer.new()
	sel_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sel_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	_sel_row.add_child(sel_vb)
	_sel_title_lbl = Label.new()
	_sel_title_lbl.add_theme_font_size_override("font_size", 18)
	_sel_title_lbl.add_theme_color_override("font_color", UITheme.COL_GOLD_BRIGHT)
	sel_vb.add_child(_sel_title_lbl)
	_sel_sub_lbl = Label.new()
	_sel_sub_lbl.add_theme_font_size_override("font_size", 14)
	_sel_sub_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT_MUTED)
	sel_vb.add_child(_sel_sub_lbl)

	_btn_sel_core = Button.new()
	_btn_sel_core.text = "設核心"
	_btn_sel_core.custom_minimum_size = Vector2(96, 60)
	_btn_sel_core.add_theme_font_size_override("font_size", 16)
	UITheme.style_dark_btn(_btn_sel_core)
	_btn_sel_core.pressed.connect(_on_set_core_pressed)
	_sel_row.add_child(_btn_sel_core)

	var btn_insp := Button.new()
	btn_insp.text = "吞噬 / 詳情"
	btn_insp.custom_minimum_size = Vector2(126, 60)
	btn_insp.add_theme_font_size_override("font_size", 16)
	UITheme.style_gold_cta(btn_insp)
	btn_insp.pressed.connect(func():
		var u := _get_selected_unit()
		if not u.is_empty(): _open_unit_sheet(u)
	)
	_sel_row.add_child(btn_insp)

	var btn_cancel := Button.new()
	btn_cancel.text = "✕"
	btn_cancel.custom_minimum_size = Vector2(54, 60)
	btn_cancel.add_theme_font_size_override("font_size", 18)
	UITheme.style_dark_btn(btn_cancel)
	btn_cancel.pressed.connect(func():
		GameData.run["selected"] = null
		_refresh_all()
	)
	_sel_row.add_child(btn_cancel)

	# 4. SLOT MACHINE CONSOLE
	var console_margin := MarginContainer.new()
	console_margin.add_theme_constant_override("margin_left", 14)
	console_margin.add_theme_constant_override("margin_right", 14)
	console_margin.add_theme_constant_override("margin_top", 10)
	console_margin.add_theme_constant_override("margin_bottom", 14)
	main_vb.add_child(console_margin)

	var console_vb := VBoxContainer.new()
	console_vb.add_theme_constant_override("separation", 10)
	console_margin.add_child(console_vb)

	# Fate Meter + Cores Pill
	var meta_hb := HBoxContainer.new()
	meta_hb.add_theme_constant_override("separation", 10)
	console_vb.add_child(meta_hb)

	_fate_lbl = Label.new()
	_fate_lbl.text = "命運槽 0%"
	_fate_lbl.add_theme_font_size_override("font_size", 16)
	_fate_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT_MUTED)
	meta_hb.add_child(_fate_lbl)

	_fate_bar = ProgressBar.new()
	_fate_bar.min_value = 0
	_fate_bar.max_value = 100
	_fate_bar.show_percentage = false
	_fate_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fate_bar.custom_minimum_size = Vector2(0, 16)
	_fate_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_fate_bar.add_theme_stylebox_override("background", UITheme.make_box(Color("#0d0907"), UITheme.COL_BRASS_DIM, 1, 8, 0))
	_fate_bar.add_theme_stylebox_override("fill", UITheme.make_box(UITheme.COL_GOLD, UITheme.COL_GOLD_BRIGHT, 0, 8, 0))
	meta_hb.add_child(_fate_bar)

	_btn_cores_badge = Button.new()
	_btn_cores_badge.text = "核心 0"
	_btn_cores_badge.custom_minimum_size = Vector2(104, 34)
	_btn_cores_badge.add_theme_font_size_override("font_size", 15)
	UITheme.style_dark_btn(_btn_cores_badge)
	_btn_cores_badge.pressed.connect(func(): _open_shop_modal("cores"))
	meta_hb.add_child(_btn_cores_badge)

	# 3x3 Slot Cabinet
	_slot = SlotMachine.new()
	_slot.spin_resolved.connect(_on_spin_resolved)
	_slot.state_changed.connect(_update_hud)
	console_vb.add_child(_slot)

	# Thumb Action Buttons
	var act_hb := HBoxContainer.new()
	act_hb.add_theme_constant_override("separation", 10)
	console_vb.add_child(act_hb)

	_btn_nudge = Button.new()
	_btn_nudge.text = "微調 (1)"
	_btn_nudge.custom_minimum_size = Vector2(142, 82)
	_btn_nudge.add_theme_font_size_override("font_size", 19)
	UITheme.style_teal_cta(_btn_nudge)
	_btn_nudge.pressed.connect(_on_nudge_toggle)
	act_hb.add_child(_btn_nudge)

	_btn_spin = Button.new()
	_btn_spin.text = "拉霸召喚\n12 金幣"
	_btn_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_spin.custom_minimum_size = Vector2(0, 82)
	_btn_spin.add_theme_font_size_override("font_size", 22)
	UITheme.style_gold_cta(_btn_spin)
	_btn_spin.pressed.connect(func(): _slot.do_spin())
	act_hb.add_child(_btn_spin)

	_btn_battle = Button.new()
	_btn_battle.text = "開戰\nWAVE 1"
	_btn_battle.custom_minimum_size = Vector2(188, 82)
	_btn_battle.add_theme_font_size_override("font_size", 20)
	UITheme.style_crimson_cta(_btn_battle)
	_btn_battle.pressed.connect(_on_battle_pressed)
	act_hb.add_child(_btn_battle)

	# Floating Toast
	_toast_lbl = Label.new()
	_toast_lbl.visible = false
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.position = Vector2(30, 84)
	_toast_lbl.size = Vector2(660, 40)
	_toast_lbl.add_theme_font_size_override("font_size", 18)
	_toast_lbl.add_theme_color_override("font_color", UITheme.COL_GOLD_BRIGHT)
	_toast_lbl.add_theme_color_override("font_outline_color", Color("#0b0704"))
	_toast_lbl.add_theme_constant_override("outline_size", 5)
	add_child(_toast_lbl)

func _make_pill(parent: HBoxContainer, txt: String, col: Color) -> Label:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UITheme.make_box(Color("#120e0b"), UITheme.COL_BRASS_DIM, 1, 9, 7))
	parent.add_child(pc)
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", col)
	pc.add_child(l)
	return l

func _make_hud_btn(parent: HBoxContainer, txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(64, 48)
	b.add_theme_font_size_override("font_size", 15)
	UITheme.style_dark_btn(b)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _build_title_screen() -> void:
	_title_overlay = Control.new()
	_title_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_title_overlay)

	var bg_tex := TextureRect.new()
	bg_tex.texture = GameData.get_tex("res://assets/bg/title_key_art.png")
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_overlay.add_child(bg_tex)

	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.02, 0.48)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_overlay.add_child(dim)

	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 28)
	m.add_theme_constant_override("margin_right", 28)
	m.add_theme_constant_override("margin_top", 56)
	m.add_theme_constant_override("margin_bottom", 46)
	_title_overlay.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	m.add_child(vb)

	var title := Label.new()
	title.text = "SLOTBOUND"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 58)
	title.add_theme_color_override("font_color", UITheme.COL_GOLD_BRIGHT)
	title.add_theme_color_override("font_outline_color", Color("#160d05"))
	title.add_theme_constant_override("outline_size", 10)
	vb.add_child(title)

	var sub := Label.new()
	sub.text = "命運輪盤防線 · 3×3 拉霸自走棋 Roguelike"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 20)
	sub.add_theme_color_override("font_color", UITheme.COL_TEXT_MAIN)
	vb.add_child(sub)

	_title_best_lbl = Label.new()
	_title_best_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_best_lbl.add_theme_font_size_override("font_size", 18)
	_title_best_lbl.add_theme_color_override("font_color", UITheme.COL_GOLD)
	vb.add_child(_title_best_lbl)

	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(sp)

	# Keep Permanent Upgrades panel
	var keep_panel := PanelContainer.new()
	keep_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.09, 0.07, 0.05, 0.90), UITheme.COL_BRASS, 2, 18, 16))
	vb.add_child(keep_panel)
	var kvb := VBoxContainer.new()
	kvb.add_theme_constant_override("separation", 10)
	keep_panel.add_child(kvb)

	var khb := HBoxContainer.new()
	kvb.add_child(khb)
	var kt := Label.new()
	kt.text = "聖殿永久強化"
	kt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kt.add_theme_font_size_override("font_size", 20)
	kt.add_theme_color_override("font_color", UITheme.COL_GOLD_BRIGHT)
	khb.add_child(kt)
	_title_crest_lbl = Label.new()
	_title_crest_lbl.add_theme_font_size_override("font_size", 20)
	_title_crest_lbl.add_theme_color_override("font_color", UITheme.COL_ESSENCE)
	khb.add_child(_title_crest_lbl)

	_keep_grid = GridContainer.new()
	_keep_grid.columns = 2
	_keep_grid.add_theme_constant_override("h_separation", 10)
	_keep_grid.add_theme_constant_override("v_separation", 10)
	kvb.add_child(_keep_grid)

	_btn_resume = Button.new()
	_btn_resume.text = "▶ 繼續上次戰局"
	_btn_resume.custom_minimum_size = Vector2(0, 68)
	_btn_resume.add_theme_font_size_override("font_size", 22)
	UITheme.style_teal_cta(_btn_resume)
	_btn_resume.pressed.connect(func():
		if GameData.load_saved_run():
			_title_overlay.visible = false
			SFX.play("click")
			_refresh_all()
	)
	vb.add_child(_btn_resume)

	var btn_new := Button.new()
	btn_new.text = "開始全新征途"
	btn_new.custom_minimum_size = Vector2(0, 82)
	btn_new.add_theme_font_size_override("font_size", 26)
	UITheme.style_gold_cta(btn_new)
	btn_new.pressed.connect(func():
		GameData.create_new_run()
		_title_overlay.visible = false
		SFX.play("wave_start")
		_refresh_all()
	)
	vb.add_child(btn_new)

func _show_title_screen() -> void:
	_title_overlay.visible = true
	var best := int(GameData.meta.get("best_wave", 0))
	var runs := int(GameData.meta.get("runs", 0))
	_title_best_lbl.text = ("最佳紀錄：WAVE %d · 累計征途 %d 場" % [best, runs]) if best > 0 else "準備拉動命運拉桿，打造傳說軍團！"
	_title_crest_lbl.text = "徽章 %d" % int(GameData.meta.get("crests", 0))
	_btn_resume.visible = GameData.has_saved_run()

	for c in _keep_grid.get_children():
		c.queue_free()
	var ups: Dictionary = GameData.meta.get("upgrades", {})
	for u in GameData.KEEP_UPGRADES:
		var uid := String(u["id"])
		var lv := int(ups.get(uid, 0))
		var cost := int(u["base_cost"]) + lv * 12
		var maxed := lv >= int(u["max"])
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 88)
		b.add_theme_font_size_override("font_size", 15)
		b.text = "%s Lv.%d/%d\n%s\n%s" % [u["name"], lv, u["max"], u["desc"], "已滿級" if maxed else ("升級 (%d徽章)" % cost)]
		UITheme.style_dark_btn(b)
		b.disabled = maxed or int(GameData.meta["crests"]) < cost
		b.pressed.connect(func():
			if int(GameData.meta["crests"]) < cost or maxed: return
			GameData.meta["crests"] = int(GameData.meta["crests"]) - cost
			GameData.meta["upgrades"][uid] = lv + 1
			GameData.save_meta()
			SFX.play("absorb")
			_show_title_screen()
		)
		_keep_grid.add_child(b)

func _build_modal_layer() -> void:
	_modal_bg = ColorRect.new()
	_modal_bg.color = Color(0.02, 0.015, 0.01, 0.80)
	_modal_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_bg.visible = false
	_modal_bg.gui_input.connect(func(ev):
		if _modal_dismissible and ev is InputEventMouseButton and ev.pressed:
			_close_modal()
	)
	add_child(_modal_bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	_modal_bg.add_child(center)

	_modal_box = PanelContainer.new()
	_modal_box.custom_minimum_size = Vector2(656, 0)
	_modal_box.add_theme_stylebox_override("panel", UITheme.make_box(Color("#201913"), UITheme.COL_BRASS, 3, 20, 20))
	center.add_child(_modal_box)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(616, 620)
	_modal_box.add_child(scroll)

	_modal_content = VBoxContainer.new()
	_modal_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_content.add_theme_constant_override("separation", 12)
	scroll.add_child(_modal_content)

func _open_modal(title_txt: String, dismissible: bool = true) -> void:
	_modal_dismissible = dismissible
	for c in _modal_content.get_children():
		c.queue_free()
	var head := HBoxContainer.new()
	_modal_content.add_child(head)
	var t := Label.new()
	t.text = title_txt
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_font_size_override("font_size", 24)
	t.add_theme_color_override("font_color", UITheme.COL_GOLD_BRIGHT)
	head.add_child(t)
	if dismissible:
		var cb := Button.new()
		cb.text = "✕"
		cb.custom_minimum_size = Vector2(48, 44)
		UITheme.style_dark_btn(cb)
		cb.pressed.connect(_close_modal)
		head.add_child(cb)
	_modal_bg.visible = true

func _close_modal() -> void:
	_modal_bg.visible = false

func _toast(msg: String) -> void:
	_toast_lbl.text = msg
	_toast_lbl.visible = true
	_toast_lbl.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(_toast_lbl, "modulate:a", 0.0, 0.45)
	tw.tween_callback(func(): _toast_lbl.visible = false)

func _show_banner(msg: String, border_col: Color = UITheme.COL_GOLD) -> void:
	_banner_lbl.text = msg
	_banner_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.14, 0.10, 0.06, 0.95), border_col, 3, 14, 16))
	_banner_panel.visible = true
	_banner_panel.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(1.35)
	tw.tween_property(_banner_panel, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func(): _banner_panel.visible = false)

func _refresh_all() -> void:
	_update_hud()
	_battlefield.refresh_prep_board()
	_slot.render_reels()
	_render_bench()

func _update_hud() -> void:
	if GameData.run.is_empty():
		return
	var r := GameData.run
	var wave := int(r["wave"])
	var is_boss := (wave % 5 == 0)
	_hud_wave.text = ("∞ W%d" % wave) if bool(r["endless"]) else ("W%d/20" % wave)
	_hud_hp.text = "HP %d" % int(r["castle_hp"])
	_hud_gold.text = "G %d" % int(r["gold"])
	_hud_essence.text = "E %d" % int(r["essence"])

	var fate := int(r["fate"])
	_fate_lbl.text = "命運爆發就緒！" if fate >= 100 else ("命運槽 %d%%" % fate)
	_fate_bar.value = fate
	_btn_cores_badge.text = "核心 %d" % r["cores"].size()
	_btn_speed.text = "%dx" % int(r["speed"])

	var is_prep: bool = r["phase"] == "prep"
	var spinning := bool(r["spinning"])
	var cost := GameData.get_spin_cost()
	_btn_nudge.text = "微調 (%d)" % int(r["nudges"])
	_btn_nudge.disabled = (not is_prep) or spinning or int(r["nudges"]) <= 0
	_btn_spin.text = ("命運爆發拉霸\n%d 金幣" % cost) if fate >= 100 else ("拉霸召喚\n%d 金幣" % cost)
	_btn_spin.disabled = (not is_prep) or spinning
	if is_prep:
		_btn_battle.disabled = spinning
		_btn_battle.text = ("迎戰首領\nBOSS W%d" % wave) if is_boss else ("開戰\nWAVE %d" % wave)
	else:
		_btn_battle.disabled = true
		_btn_battle.text = "交戰中\n%d/%d" % [_battlefield.killed_this_wave, _battlefield.total_to_spawn]

func _get_selected_unit() -> Dictionary:
	var sel = GameData.run.get("selected", null)
	if sel == null:
		return {}
	if sel["loc"] == "board":
		var u = GameData.run["board"][int(sel["idx"])]
		return u if u != null else {}
	var bi := int(sel["idx"])
	if bi >= 0 and bi < GameData.run["bench"].size():
		return GameData.run["bench"][bi]
	return {}

func _render_bench() -> void:
	if GameData.run.is_empty():
		return
	var sel_u := _get_selected_unit()
	if not sel_u.is_empty() and GameData.run["phase"] == "prep":
		_bench_row.visible = false
		_sel_row.visible = true
		var st := GameData.compute_unit_stats(sel_u)
		var imp := GameData.get_imprint(String(sel_u["imprint"]))
		_sel_title_lbl.text = "%s %s (%s)" % [GameData.unit_display_name(sel_u), "★".repeat(int(sel_u["star"])), sel_u["grade"]]
		_sel_sub_lbl.text = "攻%d · 血%d · 烙印:%s" % [st["atk"], st["hp"], imp["name"]]
		_btn_sel_core.text = "已為核心" if String(GameData.run["core_unit_id"]) == String(sel_u["id"]) else "設為核心"
		return

	_sel_row.visible = false
	_bench_row.visible = true
	var bench: Array = GameData.run["bench"]
	_bench_count_lbl.text = "%d/6" % bench.size()

	for c in _bench_slots_box.get_children():
		c.queue_free()

	for i in range(6):
		var b := Button.new()
		b.custom_minimum_size = Vector2(76, 76)
		if i < bench.size():
			var u: Dictionary = bench[i]
			var border := UITheme.COL_ESSENCE if bool(u["is_prism"]) else UITheme.COL_BRASS
			UITheme.style_button(b, Color("#241d16"), border, UITheme.COL_GOLD_BRIGHT, 12, 2)
			var tr := TextureRect.new()
			tr.texture = GameData.get_hero_tex(String(u["class_id"]))
			tr.material = GameData.make_hero_shader_material(String(u["class_id"]), String(u.get("evo_id", "")), bool(u["is_prism"]), int(u["star"]))
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.set_anchors_preset(Control.PRESET_FULL_RECT)
			tr.offset_left = 6; tr.offset_top = 4; tr.offset_right = -6; tr.offset_bottom = -16
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(tr)
			var sl := Label.new()
			sl.text = "★".repeat(int(u["star"]))
			sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			sl.position = Vector2(0, 54); sl.size = Vector2(76, 20)
			sl.add_theme_font_size_override("font_size", 12)
			sl.add_theme_color_override("font_color", UITheme.COL_GOLD_BRIGHT)
			sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(sl)
			var on_bench := func(bi: int):
				if String(GameData.run["phase"]) != "prep": return
				GameData.run["selected"] = { "loc": "bench", "idx": bi }
				SFX.play("click")
				_refresh_all()
			b.pressed.connect(on_bench.bind(i))
		else:
			UITheme.style_button(b, Color(0.08, 0.06, 0.05, 0.55), UITheme.COL_BRASS_DIM, UITheme.COL_TEXT_MUTED, 12, 1)
			b.disabled = true
		_bench_slots_box.add_child(b)

	var core := GameData.find_unit_by_id(String(GameData.run["core_unit_id"]))
	var can_feed: bool = String(GameData.run["phase"]) == "prep" and not core.is_empty() and bench.size() > 0
	_btn_feed_all.disabled = not can_feed

func _on_board_cell_tapped(idx: int) -> void:
	if idx < 0:
		GameData.run["selected"] = null
		_refresh_all()
		return
	var clicked = GameData.run["board"][idx]
	var sel = GameData.run.get("selected", null)
	if sel == null:
		if clicked != null:
			GameData.run["selected"] = { "loc": "board", "idx": idx }
			SFX.play("click")
			_refresh_all()
		return
	if sel["loc"] == "board" and int(sel["idx"]) == idx:
		if clicked != null:
			_open_unit_sheet(clicked)
		return
	if sel["loc"] == "board":
		var tmp = GameData.run["board"][int(sel["idx"])]
		GameData.run["board"][int(sel["idx"])] = clicked
		GameData.run["board"][idx] = tmp
		GameData.run["selected"] = { "loc": "board", "idx": idx }
	elif sel["loc"] == "bench":
		var bi := int(sel["idx"])
		if bi >= 0 and bi < GameData.run["bench"].size():
			var bu = GameData.run["bench"][bi]
			if clicked != null:
				GameData.run["board"][idx] = bu
				GameData.run["bench"][bi] = clicked
			else:
				GameData.run["board"][idx] = bu
				GameData.run["bench"].remove_at(bi)
			GameData.run["selected"] = { "loc": "board", "idx": idx }
	SFX.play("click")
	GameData.save_run()
	_refresh_all()

func _on_spin_resolved(wins: Array, from_nudge: bool) -> void:
	if wins.is_empty():
		if not from_nudge:
			var fg := 48 if GameData.has_core("prism_magnet") else 34
			GameData.run["fate"] = mini(100, int(GameData.run["fate"]) + fg)
			GameData.run["gold"] = int(GameData.run["gold"]) + 4
			_toast("命運槽已滿！下次拉霸必出爆發！" if int(GameData.run["fate"]) >= 100 else "未連線 · 命運槽充能 + 返還 4G")
		else:
			_toast("微調完成")
		GameData.save_run()
		_refresh_all()
		return

	var eff_wins := wins.duplicate()
	if GameData.has_core("double_line") and not bool(GameData.run["first_win_used"]):
		GameData.run["first_win_used"] = true
		eff_wins.append(wins[0])

	var has_prism := false
	for w in wins:
		if bool(w["is_prism_jackpot"]): has_prism = true
	if wins.size() >= 3 or has_prism:
		SFX.play("jackpot")
		SFX.vibrate(45)
		_show_banner("PRISM 傳說大獎！" if has_prism else ("%d 連大滿貫！" % wins.size()), UITheme.COL_ESSENCE)
		if wins.size() >= 3:
			GameData.run["gold"] = int(GameData.run["gold"]) + 25
			GameData.run["essence"] = int(GameData.run["essence"]) + 10
	else:
		SFX.play("win_line")
		SFX.vibrate(22)

	var midas := 1.65 if GameData.has_core("midas_touch") else 1.0
	var unit_cnt := 0
	var parts: Array[String] = []
	for w in eff_wins:
		var sym: Dictionary = GameData.SYMBOLS[String(w["symbol"])]
		match String(sym["type"]):
			"gold":
				var amt := int(round((20.0 + float(GameData.run["wave"]) * 1.6) * midas))
				GameData.run["gold"] = int(GameData.run["gold"]) + amt
				parts.append("+%dG" % amt)
			"essence":
				var amt := int(round((10.0 + floor(float(GameData.run["wave"]) * 0.7)) * midas))
				GameData.run["essence"] = int(GameData.run["essence"]) + amt
				parts.append("+%d精華" % amt)
			"prism":
				var keys := GameData.CLASSES.keys()
				var cid := String(keys[randi() % keys.size()])
				var u := GameData.make_unit(cid, 2, true)
				GameData.place_summoned_unit(u)
				parts.append("稜鏡%s2★" % GameData.CLASSES[cid]["name"])
			"unit":
				unit_cnt += 1
				var star := 1
				var prism := false
				if bool(w["line"]["diag"]) and GameData.has_core("diag_king"):
					star = 2
					GameData.run["gold"] = int(GameData.run["gold"]) + 10
				if wins.size() >= 2 and unit_cnt == 2: star = maxi(star, 2)
				if wins.size() >= 3 and unit_cnt == 1: star = 2; prism = true
				var u := GameData.make_unit(String(sym["id"]), star, prism)
				GameData.place_summoned_unit(u)
				parts.append("%s%s" % [sym["name"], ("%d★" % star) if star > 1 else ""])

	_toast(" · ".join(parts))
	GameData.save_run()
	_refresh_all()
	if not GameData.run["pending_evos"].is_empty():
		_show_next_evo_modal()

func _on_nudge_toggle() -> void:
	GameData.run["nudge_mode"] = not bool(GameData.run["nudge_mode"])
	SFX.play("click")
	_slot.render_reels()
	_update_hud()

func _on_battle_pressed() -> void:
	var has_any := false
	for u in GameData.run["board"]:
		if u != null: has_any = true; break
	if not has_any:
		_toast("場上沒有任何單位！先拉霸召喚或部署英雄")
		return
	GameData.run["phase"] = "battle"
	GameData.run["selected"] = null
	GameData.run["nudge_mode"] = false
	var info := _battlefield.start_wave_battle()
	SFX.play("wave_start")
	var wv := int(GameData.run["wave"])
	if bool(info["is_boss"]):
		_show_banner("首領來襲：WAVE %d！" % wv, UITheme.COL_CRIMSON)
	elif bool(info["is_judge"]):
		_show_banner("審判波次：WAVE %d！" % wv, UITheme.COL_CRIMSON)
	else:
		_show_banner("WAVE %d 開戰！" % wv, UITheme.COL_GOLD)
	_refresh_all()

func _on_wave_cleared() -> void:
	GameData.run["phase"] = "prep"
	var wv := int(GameData.run["wave"])
	var is_boss := (wv % 5 == 0)
	var base_g := 24 + wv * 4 + (40 if is_boss else 0)
	var interest := mini(35, int(floor(float(GameData.run["gold"]) * 0.20))) if GameData.has_core("compound_vault") else 0
	var ess := 4 + int(floor(float(wv) * 0.8)) + (14 if is_boss else 0)
	GameData.run["gold"] = int(GameData.run["gold"]) + base_g + interest
	GameData.run["essence"] = int(GameData.run["essence"]) + ess
	GameData.run["nudges"] = int(GameData.run["nudges"]) + 1 + (2 if GameData.has_core("nudge_master") else 0)
	GameData.run["first_win_used"] = false

	SFX.play("wave_win")
	SFX.vibrate(30)
	if wv > int(GameData.meta["best_wave"]):
		GameData.meta["best_wave"] = wv
		GameData.save_meta()

	if wv == 20 and not bool(GameData.run["endless"]):
		GameData.run["wave"] = wv + 1
		_refresh_all()
		_open_victory_modal()
		return

	GameData.run["wave"] = wv + 1
	_show_banner("WAVE %d 守衛成功！+%dG +%dE" % [wv, base_g + interest, ess], UITheme.COL_ESSENCE)
	var draft_waves := [2, 5, 8, 11, 14, 17]
	var should_draft := (wv in draft_waves) or (wv >= 20 and wv % 3 == 0)
	GameData.save_run()
	_refresh_all()
	if should_draft:
		_open_core_draft_modal()

func _end_run(victory: bool) -> void:
	GameData.run["phase"] = "ended"
	var cleared := maxi(0, int(GameData.run["wave"]) - 1)
	var crests := maxi(5, cleared * 4 + (40 if victory else 0))
	GameData.meta["crests"] = int(GameData.meta["crests"]) + crests
	GameData.meta["runs"] = int(GameData.meta["runs"]) + 1
	if cleared > int(GameData.meta["best_wave"]):
		GameData.meta["best_wave"] = cleared
	GameData.save_meta()
	GameData.save_run()

	_open_modal("凱旋歸來！" if victory else "城牆陷落", false)
	var info := Label.new()
	info.text = "通過波次：WAVE %d\n獲得聖殿徽章：+%d\n擊殺敵軍：%d · 吞噬次數：%d" % [cleared, crests, int(GameData.run["total_kills"]), int(GameData.run["total_absorbs"])]
	info.add_theme_font_size_override("font_size", 20)
	_modal_content.add_child(info)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	_modal_content.add_child(hb)
	var b1 := Button.new(); b1.text = "返回聖殿強化"; b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b1.custom_minimum_size = Vector2(0, 62)
	UITheme.style_dark_btn(b1)
	b1.pressed.connect(func(): _close_modal(); _show_title_screen())
	hb.add_child(b1)
	var b2 := Button.new(); b2.text = "再來一局"; b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b2.custom_minimum_size = Vector2(0, 62)
	UITheme.style_gold_cta(b2)
	b2.pressed.connect(func(): _close_modal(); GameData.create_new_run(); _refresh_all())
	hb.add_child(b2)

func _on_speed_pressed() -> void:
	GameData.run["speed"] = 2 if int(GameData.run["speed"]) == 1 else 1
	SFX.play("click")
	_update_hud()

func _on_audio_pressed() -> void:
	SFX.muted = not SFX.muted
	_btn_audio.text = "靜音" if SFX.muted else "音效"

func _on_set_core_pressed() -> void:
	var u := _get_selected_unit()
	if u.is_empty(): return
	GameData.run["core_unit_id"] = String(u["id"])
	SFX.play("click")
	_toast("已將 %s 設為核心主力" % GameData.unit_display_name(u))
	GameData.save_run()
	_refresh_all()

func _on_feed_all_pressed() -> void:
	var core := GameData.find_unit_by_id(String(GameData.run["core_unit_id"]))
	if core.is_empty() or GameData.run["bench"].is_empty(): return
	var to_feed: Array = GameData.run["bench"].duplicate()
	var cnt := 0
	for f in to_feed:
		if String(f["id"]) == String(core["unit"]["id"]): continue
		GameData.remove_unit_by_id(String(f["id"]))
		GameData.absorb_unit(core["unit"], f, false)
		cnt += 1
	SFX.play("absorb")
	SFX.vibrate(28)
	_toast("一鍵吞噬 %d 名備戰單位！核心目前 %d★" % [cnt, int(core["unit"]["star"])])
	GameData.save_run()
	_refresh_all()
	if not GameData.run["pending_evos"].is_empty():
		_show_next_evo_modal()

func _open_unit_sheet(u: Dictionary) -> void:
	var st := GameData.compute_unit_stats(u)
	var imp := GameData.get_imprint(String(u["imprint"]))
	var cls: Dictionary = GameData.CLASSES[String(u["class_id"])]
	var evo := GameData.get_evo(String(u["class_id"]), String(u.get("evo_id", "")))
	_open_modal("%s %s (%s)" % [GameData.unit_display_name(u), "★".repeat(int(u["star"])), u["grade"]], true)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 14)
	_modal_content.add_child(top_hb)
	var portrait := TextureRect.new()
	portrait.texture = GameData.get_hero_tex(String(u["class_id"]))
	portrait.material = GameData.make_hero_shader_material(String(u["class_id"]), String(u.get("evo_id", "")), bool(u["is_prism"]), int(u["star"]))
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.custom_minimum_size = Vector2(128, 128)
	top_hb.add_child(portrait)

	var fx_info := GameData.get_evo_fx(String(u["class_id"]), String(u.get("evo_id", "")))
	var skill_label: String = ("%s：%s" % [fx_info["skill_name"], evo["desc"]]) if (not evo.is_empty() and not fx_info.is_empty()) else (String(evo["desc"]) if not evo.is_empty() else String(cls["skill_desc"]))
	var stats_lbl := Label.new()
	stats_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	stats_lbl.add_theme_font_size_override("font_size", 17)
	stats_lbl.text = "生命：%d  |  攻擊：%d\n攻速：%.2f/s  |  暴擊：%d%%\n烙印：%s — %s\n技能：%s" % [
		st["hp"], st["atk"], st["aspd"], int(round(st["crit"] * 100)),
		imp["name"], imp["desc"], skill_label
	]
	top_hb.add_child(stats_lbl)

	var inherit_chk := CheckBox.new()
	inherit_chk.text = "吞噬時改用被吞噬單位的烙印"
	inherit_chk.add_theme_font_size_override("font_size", 16)
	_modal_content.add_child(inherit_chk)

	var fg := GridContainer.new()
	fg.columns = 2
	fg.add_theme_constant_override("h_separation", 8)
	fg.add_theme_constant_override("v_separation", 8)
	_modal_content.add_child(fg)

	var fodders: Array = []
	for b in GameData.run["bench"]:
		if String(b["id"]) != String(u["id"]): fodders.append({ "u": b, "loc": "備戰" })
	for b in GameData.run["board"]:
		if b != null and String(b["id"]) != String(u["id"]): fodders.append({ "u": b, "loc": "場上" })

	for f in fodders:
		var fu: Dictionary = f["u"]
		var exp_g := GameData.calc_absorb_exp(u, fu)
		var fb := Button.new()
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.custom_minimum_size = Vector2(0, 72)
		fb.add_theme_font_size_override("font_size", 15)
		fb.text = "%s %s (+%.1f EXP)\n%s · %s · %s" % [
			GameData.unit_display_name(fu), "★".repeat(int(fu["star"])), exp_g,
			f["loc"], fu["grade"], GameData.get_imprint(String(fu["imprint"]))["name"]
		]
		UITheme.style_dark_btn(fb)
		fb.pressed.connect(func():
			GameData.remove_unit_by_id(String(fu["id"]))
			var ref := GameData.find_unit_by_id(String(u["id"]))
			GameData.run["selected"] = { "loc": ref["loc"], "idx": ref["idx"] } if not ref.is_empty() else null
			GameData.absorb_unit(u, fu, inherit_chk.button_pressed)
			SFX.play("absorb")
			GameData.save_run()
			_refresh_all()
			if not GameData.run["pending_evos"].is_empty():
				_close_modal()
				_show_next_evo_modal()
			else:
				_open_unit_sheet(u)
		)
		fg.add_child(fb)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	_modal_content.add_child(actions)
	var b_core := Button.new(); b_core.text = "設為核心主力"; b_core.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b_core.custom_minimum_size = Vector2(0, 58)
	UITheme.style_gold_cta(b_core)
	b_core.pressed.connect(func():
		GameData.run["core_unit_id"] = String(u["id"])
		SFX.play("click")
		GameData.save_run()
		_close_modal()
		_refresh_all()
	)
	actions.add_child(b_core)

func _show_next_evo_modal() -> void:
	if GameData.run["pending_evos"].is_empty():
		return
	var uid := String(GameData.run["pending_evos"].pop_front())
	var found := GameData.find_unit_by_id(uid)
	if found.is_empty() or String(found["unit"].get("evo_id", "")) != "":
		_show_next_evo_modal()
		return
	var u: Dictionary = found["unit"]
	var cls: Dictionary = GameData.CLASSES[u["class_id"]]
	SFX.play("evolve")
	_open_modal("3★ 分支轉職覺醒！", false)

	var intro := Label.new()
	intro.text = "選擇進階職業路線（即時預覽覺醒戰甲色調、靈氣外框與專屬奧義）："
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD
	intro.add_theme_font_size_override("font_size", 16)
	intro.add_theme_color_override("font_color", UITheme.COL_TEXT_MUTED)
	_modal_content.add_child(intro)

	for evo in cls["evos"]:
		var fx: Dictionary = evo.get("fx", {})
		var accent_col: Color = fx.get("outline_color", UITheme.COL_GOLD_BRIGHT)
		var skill_name: String = String(fx.get("skill_name", "奧義"))

		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 152)
		UITheme.style_button(b, Color("#241b13"), accent_col, UITheme.COL_TEXT_MAIN, 14, 3)

		var hb := HBoxContainer.new()
		hb.set_anchors_preset(Control.PRESET_FULL_RECT)
		hb.offset_left = 12; hb.offset_right = -12; hb.offset_top = 10; hb.offset_bottom = -10
		hb.add_theme_constant_override("separation", 14)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(hb)

		var preview_bg := PanelContainer.new()
		preview_bg.custom_minimum_size = Vector2(118, 118)
		preview_bg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		preview_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		preview_bg.add_theme_stylebox_override("panel", UITheme.make_box(Color("#130e0a"), accent_col, 2, 12, 6))
		hb.add_child(preview_bg)

		var prev_tex := TextureRect.new()
		prev_tex.texture = GameData.get_hero_tex(String(u["class_id"]))
		prev_tex.material = GameData.make_hero_shader_material(String(u["class_id"]), String(evo["id"]), bool(u["is_prism"]), 3)
		prev_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		prev_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		prev_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		preview_bg.add_child(prev_tex)

		var rvb := VBoxContainer.new()
		rvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rvb.alignment = BoxContainer.ALIGNMENT_CENTER
		rvb.add_theme_constant_override("separation", 4)
		rvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(rvb)

		var t_lbl := Label.new()
		t_lbl.text = "%s  (血×%.2f · 攻×%.2f · 速×%.2f)" % [evo["name"], evo["hp_mul"], evo["atk_mul"], evo["aspd_mul"]]
		t_lbl.add_theme_font_size_override("font_size", 18)
		t_lbl.add_theme_color_override("font_color", accent_col)
		t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rvb.add_child(t_lbl)

		var sk_lbl := Label.new()
		sk_lbl.text = "專屬粒子奧義：%s" % skill_name
		sk_lbl.add_theme_font_size_override("font_size", 15)
		sk_lbl.add_theme_color_override("font_color", UITheme.COL_GOLD_BRIGHT)
		sk_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rvb.add_child(sk_lbl)

		var d_lbl := Label.new()
		d_lbl.text = String(evo["desc"])
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
		d_lbl.add_theme_font_size_override("font_size", 14)
		d_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT_MUTED)
		d_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rvb.add_child(d_lbl)

		var on_pick := func(eid: String, ename: String, ecol: Color):
			u["evo_id"] = eid
			SFX.play("jackpot")
			SFX.vibrate(45)
			_show_banner("轉職覺醒：%s！" % ename, ecol)
			GameData.save_run()
			_close_modal()
			_refresh_all()
			_battlefield.play_evolution_ceremony(String(u["id"]))
			if not GameData.run["pending_evos"].is_empty():
				_show_next_evo_modal()
		b.pressed.connect(on_pick.bind(String(evo["id"]), String(evo["name"]), accent_col))
		_modal_content.add_child(b)

func _open_core_draft_modal() -> void:
	var pool: Array = []
	for c in GameData.CORES:
		if not (c["id"] in GameData.run["cores"]):
			pool.append(c)
	if pool.is_empty():
		return
	pool.shuffle()
	_open_modal("選擇命運核心 (3選1)", false)
	for i in range(mini(3, pool.size())):
		var c: Dictionary = pool[i]
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 104)
		b.add_theme_font_size_override("font_size", 18)
		b.text = "[%s型] %s\n%s" % [c["cat"], c["name"], c["desc"]]
		UITheme.style_dark_btn(b)
		b.pressed.connect(func():
			GameData.run["cores"].append(c["id"])
			if c["id"] == "fortress_wall":
				GameData.run["castle_hp"] = mini(int(GameData.run["castle_max_hp"]), int(GameData.run["castle_hp"]) + 35)
			if c["id"] == "nudge_master":
				GameData.run["nudges"] = int(GameData.run["nudges"]) + 2
			SFX.play("evolve")
			_toast("獲得核心：%s" % c["name"])
			GameData.save_run()
			_close_modal()
			_refresh_all()
		)
		_modal_content.add_child(b)

func _open_shop_modal(tab: String) -> void:
	if GameData.run["phase"] != "prep":
		_toast("戰鬥結束後可開啟商店")
		return
	_open_modal("秘寶商店與核心", true)
	var thb := HBoxContainer.new()
	thb.add_theme_constant_override("separation", 10)
	_modal_content.add_child(thb)
	var t1 := Button.new(); t1.text = "購買道具"; t1.size_flags_horizontal = Control.SIZE_EXPAND_FILL; t1.custom_minimum_size = Vector2(0, 48)
	var t2 := Button.new(); t2.text = "已持有核心 (%d)" % GameData.run["cores"].size(); t2.size_flags_horizontal = Control.SIZE_EXPAND_FILL; t2.custom_minimum_size = Vector2(0, 48)
	if tab == "shop":
		UITheme.style_gold_cta(t1)
		UITheme.style_dark_btn(t2)
	else:
		UITheme.style_dark_btn(t1)
		UITheme.style_gold_cta(t2)
	t1.pressed.connect(func(): _open_shop_modal("shop"))
	t2.pressed.connect(func(): _open_shop_modal("cores"))
	thb.add_child(t1); thb.add_child(t2)

	if tab == "cores":
		if GameData.run["cores"].is_empty():
			var empty_l := Label.new()
			empty_l.text = "尚未持有任何核心。第 2 波後過關或以精華購買即可獲得！"
			empty_l.autowrap_mode = TextServer.AUTOWRAP_WORD
			empty_l.add_theme_font_size_override("font_size", 17)
			_modal_content.add_child(empty_l)
		for cid in GameData.run["cores"]:
			for c in GameData.CORES:
				if c["id"] == cid:
					var l := Label.new()
					l.text = "[%s] %s — %s" % [c["cat"], c["name"], c["desc"]]
					l.autowrap_mode = TextServer.AUTOWRAP_WORD
					l.add_theme_font_size_override("font_size", 17)
					_modal_content.add_child(l)
		return

	var add_item := func(txt: String, enabled: bool, cb: Callable):
		var b := Button.new(); b.text = txt; b.custom_minimum_size = Vector2(0, 82)
		b.add_theme_font_size_override("font_size", 16)
		UITheme.style_dark_btn(b); b.disabled = not enabled; b.pressed.connect(cb)
		_modal_content.add_child(b)

	var core_entry := GameData.find_unit_by_id(String(GameData.run.get("core_unit_id", "")))
	var core_u: Dictionary = core_entry["unit"] if not core_entry.is_empty() else {}

	add_item.call("隨機命運核心 3選1  [18 精華]\n獲得改變規則的流派核心遺物", int(GameData.run["essence"]) >= 18, func():
		GameData.run["essence"] = int(GameData.run["essence"]) - 18
		_close_modal(); _open_core_draft_modal(); _update_hud()
	)
	add_item.call("微調代幣 ×2  [18 金幣]\n推移單列湊出三連線或對角大獎", int(GameData.run["gold"]) >= 18, func():
		GameData.run["gold"] = int(GameData.run["gold"]) - 18
		GameData.run["nudges"] = int(GameData.run["nudges"]) + 2
		SFX.play("absorb"); GameData.save_run(); _update_hud(); _open_shop_modal("shop")
	)
	add_item.call("城牆修補 +30 HP  [22 金幣]\n目前城牆 %d / %d" % [int(GameData.run["castle_hp"]), int(GameData.run["castle_max_hp"])],
		int(GameData.run["gold"]) >= 22 and int(GameData.run["castle_hp"]) < int(GameData.run["castle_max_hp"]), func():
		GameData.run["gold"] = int(GameData.run["gold"]) - 22
		GameData.run["castle_hp"] = mini(int(GameData.run["castle_max_hp"]), int(GameData.run["castle_hp"]) + 30)
		SFX.play("absorb"); GameData.save_run(); _refresh_all(); _open_shop_modal("shop")
	)
	add_item.call("核心烙印重鑄捲軸  [10 精華]\n為核心主力 %s 重新隨機烙印" % (GameData.unit_display_name(core_u) if not core_u.is_empty() else "(需先設核心)"),
		int(GameData.run["essence"]) >= 10 and not core_u.is_empty(), func():
		GameData.run["essence"] = int(GameData.run["essence"]) - 10
		var others: Array = []
		for imp in GameData.IMPRINTS:
			if imp["id"] != core_u["imprint"]: others.append(imp)
		var nxt: Dictionary = others[randi() % others.size()]
		core_u["imprint"] = nxt["id"]
		SFX.play("evolve"); _toast("核心烙印重鑄為：%s！" % nxt["name"])
		GameData.save_run(); _refresh_all(); _open_shop_modal("shop")
	)
	add_item.call("核心素質鍛造  [12 精華]\n將核心主力基礎素質保底升至 S 級",
		int(GameData.run["essence"]) >= 12 and not core_u.is_empty(), func():
		GameData.run["essence"] = int(GameData.run["essence"]) - 12
		core_u["stat_mul"] = maxf(float(core_u["stat_mul"]) + 0.06, 1.16)
		core_u["grade"] = "S+" if float(core_u["stat_mul"]) >= 1.22 else "S"
		SFX.play("evolve"); _toast("核心素質鍛造完成：%s 級！" % core_u["grade"])
		GameData.save_run(); _refresh_all(); _open_shop_modal("shop")
	)

func _open_victory_modal() -> void:
	SFX.play("jackpot")
	_open_modal("擊敗命運吞噬者！通關成功！", false)
	var l := Label.new()
	l.text = "成功守衛全部 20 波攻勢！是否進入無盡模式繼續挑戰？"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.add_theme_font_size_override("font_size", 20)
	_modal_content.add_child(l)
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 12); _modal_content.add_child(hb)
	var b1 := Button.new(); b1.text = "領取徽章結束"; b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b1.custom_minimum_size = Vector2(0, 62)
	UITheme.style_dark_btn(b1); b1.pressed.connect(func(): _close_modal(); _end_run(true)); hb.add_child(b1)
	var b2 := Button.new(); b2.text = "進入無盡模式"; b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b2.custom_minimum_size = Vector2(0, 62)
	UITheme.style_gold_cta(b2); b2.pressed.connect(func():
		GameData.run["endless"] = true; _close_modal(); _open_core_draft_modal(); GameData.save_run(); _refresh_all()
	); hb.add_child(b2)

func _open_help_modal() -> void:
	_open_modal("玩法指南", true)
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.add_theme_font_size_override("font_size", 18)
	l.text = "1. 3×3 拉霸共 8 條連線（橫/豎/對角），點轉輪格可鎖定（最多2格），或使用微調推移單列。\n\n2. 吞噬進化：點選場上英雄設為核心，再將其他單位餵給它（同職 1.5 倍經驗！），3★ 解鎖分支轉職。\n\n3. 陣型與流派：點單位再點空位可換位；通關或商店獲取核心遺物，擊敗第 5/10/15/20 波首領！"
	_modal_content.add_child(l)
	var b_home := Button.new(); b_home.text = "返回主選單"; b_home.custom_minimum_size = Vector2(0, 58)
	UITheme.style_crimson_cta(b_home)
	b_home.pressed.connect(func(): GameData.save_run(); _close_modal(); _show_title_screen())
	_modal_content.add_child(b_home)

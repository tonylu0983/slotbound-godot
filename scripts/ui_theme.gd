extends Node

const COL_BG_DEEP     := Color("#110d0a")
const COL_BG_PANEL    := Color("#1c1611")
const COL_BG_ELEV     := Color("#292018")
const COL_BRASS       := Color("#7a5c32")
const COL_BRASS_DIM   := Color("#453626")
const COL_GOLD        := Color("#ebb94b")
const COL_GOLD_BRIGHT := Color("#ffe291")
const COL_ESSENCE     := Color("#3ad1b3")
const COL_CRIMSON     := Color("#d94b4b")
const COL_TEXT_MAIN   := Color("#f6ecd9")
const COL_TEXT_MUTED  := Color("#b3a18a")
const COL_TEXT_DARK   := Color("#1b1105")

func make_box(bg: Color, border: Color = COL_BRASS_DIM, bw: int = 2, radius: int = 12, pad: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	return sb

func style_button(btn: Button, bg: Color, border: Color, text_col: Color = COL_TEXT_MAIN, radius: int = 14, bw: int = 2) -> void:
	var normal := make_box(bg, border, bw, radius, 8)
	var hover := make_box(bg.lightened(0.08), border.lightened(0.12), bw, radius, 8)
	var pressed := make_box(bg.darkened(0.14), border, bw, radius, 8)
	var disabled := make_box(bg.darkened(0.42), COL_BRASS_DIM, bw, radius, 8)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_disabled_color", text_col * Color(1, 1, 1, 0.45))

func style_gold_cta(btn: Button) -> void:
	style_button(btn, Color("#d49828"), COL_GOLD_BRIGHT, COL_TEXT_DARK, 16, 3)

func style_crimson_cta(btn: Button) -> void:
	style_button(btn, Color("#a82c2c"), Color("#f28b8b"), Color("#fff4f4"), 16, 3)

func style_teal_cta(btn: Button) -> void:
	style_button(btn, Color("#204740"), COL_ESSENCE, Color("#c8fff3"), 16, 2)

func style_dark_btn(btn: Button) -> void:
	style_button(btn, COL_BG_ELEV, COL_BRASS, COL_TEXT_MAIN, 12, 2)

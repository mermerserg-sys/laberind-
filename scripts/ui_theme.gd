class_name UiTheme
extends RefCounted
## Общий стиль интерфейса (аниме: розово-фиолетовые кнопки с обводкой)


static func _sb(bg: Color, border: Color, radius: int = 14, bw: int = 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(12)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 3)
	return sb


static func make() -> Theme:
	var th := Theme.new()
	th.default_font_size = 20
	th.set_stylebox("normal", "Button", _sb(Color(0.42, 0.16, 0.6), Color(1.0, 0.55, 0.85)))
	th.set_stylebox("hover", "Button", _sb(Color(0.55, 0.22, 0.75), Color(1.0, 0.75, 0.95)))
	th.set_stylebox("pressed", "Button", _sb(Color(0.3, 0.1, 0.45), Color(1.0, 0.55, 0.85)))
	th.set_stylebox("disabled", "Button", _sb(Color(0.22, 0.2, 0.28), Color(0.4, 0.38, 0.45)))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", Color.WHITE)
	th.set_color("font_hover_color", "Button", Color.WHITE)
	th.set_color("font_pressed_color", "Button", Color(1, 0.85, 0.95))
	th.set_color("font_disabled_color", "Button", Color(0.6, 0.6, 0.65))
	th.set_color("font_outline_color", "Button", Color(0.12, 0.0, 0.18))
	th.set_constant("outline_size", "Button", 5)
	th.set_font_size("font_size", "Button", 22)
	if DisplayServer.is_touchscreen_available() or OS.get_cmdline_user_args().has("--touch-ui"):
		# на телефоне — крупные кнопки, удобно нажимать пальцем
		th.set_font_size("font_size", "Button", 26)
		for st in ["normal", "hover", "pressed", "disabled"]:
			var sb: StyleBoxFlat = th.get_stylebox(st, "Button")
			sb.content_margin_top = 18
			sb.content_margin_bottom = 18
	var p := _sb(Color(0.08, 0.06, 0.15, 0.9), Color(0.65, 0.4, 0.95, 0.85), 18, 2)
	th.set_stylebox("panel", "PanelContainer", p)
	th.set_stylebox("panel", "Panel", p)
	th.set_color("font_color", "Label", Color.WHITE)
	th.set_color("font_outline_color", "Label", Color(0.05, 0.0, 0.1))
	th.set_constant("outline_size", "Label", 5)
	return th


static func label(text: String, size: int = 20, col: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l


static func button(text: String, cb: Callable, min_w: float = 0.0) -> Button:
	var b := Button.new()
	b.text = text
	if min_w > 0.0:
		b.custom_minimum_size = Vector2(min_w, 0)
	b.pressed.connect(cb)
	return b

class_name HeroPreview
extends Control
## Анимированный портрет героя для меню

var cls := "assassin"
var pal: Dictionary = {}
var lvl := 1
var t := 0.0
var locked := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	t = randf() * 5.0


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	var c := Vector2(size.x * 0.5, size.y * 0.88)
	var sc := size.y / 92.0
	for i in 4:
		draw_colored_polygon(Art.ell(c, size.x * (0.42 - i * 0.06), size.y * (0.1 - i * 0.015), 30), Color(1, 0.5, 0.9, 0.06 + i * 0.03))
	var opts := {"offset": c, "scale": sc, "t": t, "facing": 1.0, "moving": false}
	if cls == "necro":
		opts["aura"] = HeroDB.aura_color(lvl)
	if cls == "tank":
		opts["power"] = 0
	Art.draw_hero(self, cls, pal, opts)
	if locked:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.55))
		var f := ThemeDB.fallback_font
		draw_string_outline(f, Vector2(0, size.y * 0.5), "ЗАКРЫТ", HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, 6, Color.BLACK)
		draw_string(f, Vector2(0, size.y * 0.5), "ЗАКРЫТ", HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, Color(1, 0.8, 0.4))

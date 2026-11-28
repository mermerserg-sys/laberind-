extends Node2D
## Выход из лабиринта. Если на уровне есть живой босс — выход запечатан.

var world
var locked := false
var col := Color.MAGENTA
var t := 0.0


func _ready() -> void:
	z_index = -5


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	var c := col if not locked else Color(0.6, 0.1, 0.15)
	draw_colored_polygon(Art.ell(Vector2.ZERO, 54, 30, 32), Color(c.r, c.g, c.b, 0.25))
	for i in 4:
		var r := 14.0 + float(i) * 11.0
		var a := t * (2.5 - float(i) * 0.4) + float(i)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.55))
		draw_arc(Vector2.ZERO, r, a, a + PI * 1.3, 24, Color(c.r, c.g, c.b, 0.9 - float(i) * 0.15), 5.0)
		draw_arc(Vector2.ZERO, r, a + PI, a + PI * 1.6, 12, Color(1, 1, 1, 0.6), 2.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in 8:
		var ph := fmod(t * 0.6 + float(i) / 8.0, 1.0)
		var x := sin(float(i) * 2.7) * 40.0
		draw_circle(Vector2(x * (1.0 - ph * 0.5), -ph * 70.0), 3.0 * (1.0 - ph), Color(c.r, c.g, c.b, 1.0 - ph))
	var f := ThemeDB.fallback_font
	var label := "ВЫХОД" if not locked else "ЗАПЕЧАТАНО"
	draw_string_outline(f, Vector2(-80, -48), label, HORIZONTAL_ALIGNMENT_CENTER, 160, 18, 6, Color.BLACK)
	draw_string(f, Vector2(-80, -48), label, HORIZONTAL_ALIGNMENT_CENTER, 160, 18, Color.WHITE)
	if locked:
		for s in [-1.0, 1.0]:
			var a := Vector2(-40, -26 * s)
			var b := Vector2(40, 26 * s)
			for i in 9:
				var p := a.lerp(b, float(i) / 8.0)
				draw_arc(p, 5.0, 0, TAU, 12, Color(0.75, 0.75, 0.8), 2.5)
		Art.poly(self, [Vector2(-10, -6), Vector2(10, -6), Vector2(10, 12), Vector2(-10, 12)], Color("ffcf33"), 2.0)
		draw_arc(Vector2(0, -6), 7.0, PI, TAU, 12, Art.INK, 3.0)
		draw_circle(Vector2(0, 3), 2.5, Art.INK)

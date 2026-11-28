class_name MenuBg
extends Control
## Фон меню: тёмная "тетрадь в клетку" с падающими лепестками сакуры

var t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.05, 0.13))
	var steps := 12
	for i in steps:
		var y := size.y * float(i) / float(steps)
		draw_rect(Rect2(0, y, size.x, size.y / steps + 1), Color(0.35, 0.1, 0.45, 0.05 * float(i) / steps))
	var lc := Color(0.5, 0.45, 0.8, 0.08)
	var gs := 32.0
	var off := fmod(t * 6.0, gs)
	var x := -gs + off
	while x < size.x:
		draw_line(Vector2(x, 0), Vector2(x, size.y), lc, 1.0)
		x += gs
	var y2 := -gs + off
	while y2 < size.y:
		draw_line(Vector2(0, y2), Vector2(size.x, y2), lc, 1.0)
		y2 += gs
	for i in 40:
		var sp := 20.0 + fmod(float(i) * 37.0, 40.0)
		var px := fmod(float(i) * 131.7 + t * 25.0 + sin(t + float(i)) * 30.0, size.x + 40.0) - 20.0
		var py := fmod(float(i) * 89.3 + t * sp, size.y + 40.0) - 20.0
		var a := t * 1.5 + float(i)
		var pts := PackedVector2Array()
		for k in 8:
			var ang := TAU * float(k) / 8.0
			var r := 5.0 if k % 4 == 0 else 3.0
			pts.append(Vector2(px, py) + Vector2(cos(ang + a), sin(ang + a) * 0.6) * r)
		draw_colored_polygon(pts, Color(1.0, 0.6, 0.85, 0.5))

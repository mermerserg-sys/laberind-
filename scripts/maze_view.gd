extends Node2D
## Рисует пол и стены лабиринта в стиле выбранной темы (рисуется один раз и кешируется).

var world


func _ready() -> void:
	z_index = -10


func _draw() -> void:
	var T: int = world.TILE
	var th: Dictionary = world.theme
	var gw: int = world.gw
	var gh: int = world.gh
	var g: Array = world.grid
	var tid: String = th["id"]
	var r := RandomNumberGenerator.new()
	r.seed = 99991 + world.depth * 7
	draw_rect(Rect2(-T * 30, -T * 30, (gw + 60) * T, (gh + 60) * T), th["wall"])
	draw_rect(Rect2(0, 0, gw * T, gh * T), th["floor_a"])
	for y in gh:
		for x in gw:
			if g[y * gw + x] == 0 and (x + y) % 2 == 0:
				draw_rect(Rect2(x * T, y * T, T, T), th["floor_b"])
	if tid == "normal":
		# клетчатая тетрадь — как на рисунке
		var lc := Color(0.55, 0.6, 0.72, 0.35)
		for x in range(0, gw * T + 1, T / 2):
			draw_line(Vector2(x, 0), Vector2(x, gh * T), lc, 1.0)
		for y in range(0, gh * T + 1, T / 2):
			draw_line(Vector2(0, y), Vector2(gw * T, y), lc, 1.0)
	# декор пола
	for y in gh:
		for x in gw:
			if g[y * gw + x] != 0:
				continue
			if r.randf() < 0.09:
				_decor(tid, Vector2(x * T + r.randf_range(12, T - 12), y * T + r.randf_range(12, T - 12)), r)
	# стены
	for y in gh:
		for x in gw:
			if g[y * gw + x] != 1:
				continue
			var px := float(x * T)
			var py := float(y * T)
			draw_rect(Rect2(px, py, T, T), th["wall"])
			if tid == "normal" or tid == "blood":
				# штрихи маркера
				for i in 3:
					var o := r.randf_range(0, T)
					draw_line(Vector2(px + o, py), Vector2(px, py + o), Color(th["wall_hi"], 0.35), 3.0)
			var below: bool = y + 1 < gh and g[(y + 1) * gw + x] == 0
			var above: bool = y > 0 and g[(y - 1) * gw + x] == 0
			var left: bool = x > 0 and g[y * gw + x - 1] == 0
			var right: bool = x + 1 < gw and g[y * gw + x + 1] == 0
			if below:
				draw_rect(Rect2(px, py + T - 18, T, 18), th["wall_front"])
				if tid == "blood" and r.randf() < 0.5:
					var dx := px + r.randf_range(8, T - 8)
					var ln := r.randf_range(8, 22)
					draw_colored_polygon(PackedVector2Array([Vector2(dx - 3, py + T), Vector2(dx + 3, py + T), Vector2(dx + 1.5, py + T + ln), Vector2(dx - 1.5, py + T + ln)]), Color(0.55, 0.0, 0.06, 0.9))
					draw_circle(Vector2(dx, py + T + ln), 3.0, Color(0.55, 0.0, 0.06, 0.9))
			if above:
				draw_line(Vector2(px, py + 3), Vector2(px + T, py + 3), th["wall_hi"], 5.0)
			var oc: Color = th["outline"]
			var ow := 4.0
			if below:
				draw_line(Vector2(px, py + T), Vector2(px + T, py + T), oc, ow)
			if above:
				draw_line(Vector2(px, py), Vector2(px + T, py), oc, ow)
			if left:
				draw_line(Vector2(px, py), Vector2(px, py + T), oc, ow)
			if right:
				draw_line(Vector2(px + T, py), Vector2(px + T, py + T), oc, ow)
			if (left or right or above or below):
				_wall_decor(tid, Vector2(px, py), T, r, left, right, above)


func _decor(tid: String, p: Vector2, r: RandomNumberGenerator) -> void:
	match tid:
		"normal":
			draw_circle(p, r.randf_range(1.5, 4.0), Color(0.08, 0.08, 0.1, 0.55))
			if r.randf() < 0.4:
				draw_line(p, p + Vector2(r.randf_range(-14, 14), r.randf_range(-8, 8)), Color(0.4, 0.4, 0.45, 0.4), 1.0)
		"blood":
			draw_colored_polygon(Art.ell(p, r.randf_range(8, 18), r.randf_range(4, 9), 14), Color(0.45, 0.0, 0.05, 0.75))
			for i in 3:
				draw_circle(p + Vector2(r.randf_range(-20, 20), r.randf_range(-12, 12)), r.randf_range(1, 3), Color(0.55, 0.0, 0.06, 0.8))
		"ocean":
			if r.randf() < 0.5:
				for i in 3:
					var x := p.x + float(i) * 5.0 - 5.0
					draw_polyline(PackedVector2Array([Vector2(x, p.y + 10), Vector2(x + 3, p.y), Vector2(x - 2, p.y - 10), Vector2(x + 2, p.y - 18)]), Color(0.2, 0.7, 0.45, 0.85), 2.5)
			else:
				draw_colored_polygon(Art.ell(p, 7, 5, 10), Color(1.0, 0.6, 0.65, 0.85))
				for i in 4:
					draw_line(p + Vector2(0, 4), p + Vector2(-6 + i * 4, -4), Color(0.85, 0.4, 0.45), 1.0)
		"heaven":
			if r.randf() < 0.5:
				for i in 3:
					draw_circle(p + Vector2(float(i) * 8.0 - 8.0, -abs(float(i) - 1.0) * -3.0), 7.0, Color(1, 1, 1, 0.9))
			else:
				for i in 5:
					var a := TAU * float(i) / 5.0
					draw_circle(p + Vector2(cos(a), sin(a)) * 4.0, 3.2, Color("ffe38a"))
				draw_circle(p, 2.5, Color("ff9f1a"))
		"plant":
			var k := r.randf()
			if k < 0.45:
				for i in 3:
					draw_line(p, p + Vector2(-5 + i * 5, -10 - r.randf_range(0, 6)), Color(0.45, 0.85, 0.3), 2.0)
			elif k < 0.75:
				var pc := Color.from_hsv(r.randf(), 0.6, 1.0)
				for i in 5:
					var a := TAU * float(i) / 5.0
					draw_circle(p + Vector2(cos(a), sin(a)) * 4.0, 3.0, pc)
				draw_circle(p, 2.2, Color("ffe14d"))
			else:
				draw_rect(Rect2(p + Vector2(-2, -2), Vector2(4, 8)), Color("f2e3d5"))
				draw_colored_polygon(Art.ell(p + Vector2(0, -3), 7, 4.5, 12), Color("e8463a"))
				draw_circle(p + Vector2(-2, -4), 1.2, Color.WHITE)


func _wall_decor(tid: String, p: Vector2, T: int, r: RandomNumberGenerator, left: bool, right: bool, above: bool) -> void:
	match tid:
		"plant":
			if r.randf() < 0.55:
				var x := p.x + (2.0 if left else (float(T) - 2.0 if right else r.randf_range(6, T - 6)))
				var y := p.y + r.randf_range(8, T - 8)
				draw_colored_polygon(Art.ell(Vector2(x, y), 6, 3.5, 10), Color(0.35, 0.8, 0.3))
				draw_colored_polygon(Art.ell(Vector2(x + 3, y + 6), 5, 3, 10), Color(0.25, 0.65, 0.25))
		"heaven":
			if above:
				draw_line(p + Vector2(0, 8), p + Vector2(T, 8), Color("e8c25a"), 2.0)
			if r.randf() < 0.15:
				var c := p + Vector2(T * 0.5, T * 0.45)
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -6), c + Vector2(2, -2), c + Vector2(6, 0), c + Vector2(2, 2), c + Vector2(0, 6), c + Vector2(-2, 2), c + Vector2(-6, 0), c + Vector2(-2, -2)]), Color("ffd34d"))
		"ocean":
			if above:
				var pts := PackedVector2Array()
				for i in 9:
					pts.append(p + Vector2(float(i) * T / 8.0, 12.0 + sin(float(i) * 1.6 + p.x * 0.1) * 3.0))
				draw_polyline(pts, Color(0.6, 0.9, 1.0, 0.6), 2.0)

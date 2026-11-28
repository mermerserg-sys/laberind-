extends Node2D
## Короткие визуальные эффекты в аниме-стиле: цифры урона, дуги взмахов, удары, кольца, облачка.

var kind := "text"
var t := 0.0
var dur := 0.5
var col := Color.WHITE
var text := ""
var size := 22
var radius := 60.0
var angle := 0.0
var arc := 2.4
var vel := Vector2.ZERO


func setup(p_kind: String, p_col: Color, params: Dictionary = {}) -> void:
	kind = p_kind
	col = p_col
	text = params.get("text", "")
	size = params.get("size", 22)
	radius = params.get("radius", 60.0)
	angle = params.get("angle", 0.0)
	arc = params.get("arc", 2.4)
	match kind:
		"text":
			dur = 0.8
			vel = Vector2(randf_range(-20, 20), -70)
			z_index = 50
		"slash":
			dur = 0.22
		"ring":
			dur = 0.45
		"burst":
			dur = 0.3
		"puff":
			dur = 0.5
		"flash":
			dur = 0.35
	dur = params.get("dur", dur)


func _process(delta: float) -> void:
	t += delta
	if t >= dur:
		queue_free()
		return
	if kind == "text":
		position += vel * delta
		vel.y += 60.0 * delta
	queue_redraw()


func _draw() -> void:
	var k := t / dur
	match kind:
		"text":
			var f := ThemeDB.fallback_font
			var a := 1.0 - maxf(0.0, k - 0.6) / 0.4
			var sc := 1.0 + maxf(0.0, 0.15 - t) * 3.0
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(sc, sc))
			draw_string_outline(f, Vector2(-40, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 80, size, 6, Color(0, 0, 0, a))
			draw_string(f, Vector2(-40, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 80, size, Color(col.r, col.g, col.b, a))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"slash":
			# серповидная дуга с белым ядром — "аниме-взмах"
			var sweep := clampf(k * 1.6, 0.0, 1.0)
			if sweep < 0.05:
				return
			var a0 := angle - arc * 0.5
			var a1 := a0 + arc * sweep
			var n := 18
			var outer := PackedVector2Array()
			var inner := PackedVector2Array()
			for i in n + 1:
				var u := float(i) / float(n)
				var a := lerpf(a0, a1, u)
				var thick := sin(u * PI) * radius * 0.35 + 2.0
				outer.append(Vector2(cos(a), sin(a)) * radius)
				inner.append(Vector2(cos(a), sin(a)) * (radius - thick))
			var al := 1.0 - maxf(0.0, k - 0.5) * 2.0
			var fc := Color(col.r, col.g, col.b, 0.75 * al)
			for i in n:
				draw_colored_polygon(PackedVector2Array([outer[i], outer[i + 1], inner[i + 1], inner[i]]), fc)
			var core := PackedVector2Array()
			for i in n + 1:
				var a := lerpf(a0, a1, float(i) / float(n))
				core.append(Vector2(cos(a), sin(a)) * (radius - 4.0))
			draw_polyline(core, Color(1, 1, 1, al), 3.0, true)
		"ring":
			var r := radius * (0.3 + 0.7 * k)
			draw_arc(Vector2.ZERO, r, 0, TAU, 40, Color(col.r, col.g, col.b, 1.0 - k), 6.0 * (1.0 - k) + 1.0)
			draw_arc(Vector2.ZERO, r * 0.8, 0, TAU, 40, Color(1, 1, 1, (1.0 - k) * 0.6), 2.0)
		"burst":
			# звёздочка удара с линиями
			for i in 8:
				var a := TAU * float(i) / 8.0 + angle
				var r0 := radius * 0.2 * (1.0 + k)
				var r1 := radius * (0.5 + 0.6 * k)
				draw_line(Vector2(cos(a), sin(a)) * r0, Vector2(cos(a), sin(a)) * r1, Color(col.r, col.g, col.b, 1.0 - k), 3.0)
			var star := PackedVector2Array()
			for i in 8:
				var a := TAU * float(i) / 8.0 + angle
				var r := radius * (0.35 if i % 2 == 0 else 0.15) * (1.0 - k * 0.5)
				star.append(Vector2(cos(a), sin(a)) * r)
			draw_colored_polygon(star, Color(1, 1, 1, 1.0 - k))
		"puff":
			for i in 6:
				var a := TAU * float(i) / 6.0
				var p := Vector2(cos(a), sin(a)) * radius * 0.5 * k
				draw_circle(p + Vector2(0, -16), radius * 0.25 * (1.0 - k * 0.6), Color(col.r, col.g, col.b, (1.0 - k) * 0.8))
		"flash":
			draw_circle(Vector2.ZERO, radius * (0.5 + k), Color(col.r, col.g, col.b, (1.0 - k) * 0.5))

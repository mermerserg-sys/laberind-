extends Node2D
## Монеты и сундук босса

var world
var kind := "coin"
var value := 1
var t := 0.0
var vel := Vector2.ZERO


func _ready() -> void:
	z_index = -1


func _process(delta: float) -> void:
	t += delta
	position += vel * delta
	vel = vel.move_toward(Vector2.ZERO, 500.0 * delta)
	var p = world.player
	if p != null and p.alive and t > 0.35:
		var d: float = global_position.distance_to(p.global_position)
		if kind == "coin" and d < 160.0:
			global_position = global_position.move_toward(p.global_position, 650.0 * delta)
		if d < 30.0:
			if kind == "coin":
				world.add_coins(value)
				world.spawn_text(global_position, "+%d" % value, Color("ffd34d"), 18)
			else:
				world.open_chest()
			queue_free()
			return
	queue_redraw()


func _draw() -> void:
	if kind == "coin":
		var hop := absf(sin(t * 5.0)) * 4.0
		draw_colored_polygon(Art.ell(Vector2(0, 2), 8, 3), Color(0, 0, 0, 0.25))
		var w := absf(cos(t * 3.0)) * 8.0 + 2.0
		var c := Vector2(0, -8 - hop)
		Art.blob(self, c, w, 8, Color("ffcf33"), 1.5, Color("8a5a00"))
		if w > 5.0:
			Art.blob(self, c, w * 0.55, 4.5, Color("ffe98a"), 0.0)
		draw_circle(c + Vector2(-w * 0.3, -3), 1.5, Color.WHITE)
	else:
		var glow := 0.5 + 0.5 * sin(t * 4.0)
		draw_circle(Vector2(0, -14), 34.0 + glow * 6.0, Color(1, 0.85, 0.3, 0.18))
		for i in 6:
			var a := t * 1.5 + TAU * float(i) / 6.0
			draw_line(Vector2(0, -14), Vector2(0, -14) + Vector2(cos(a), sin(a)) * (40.0 + glow * 8.0), Color(1, 0.9, 0.4, 0.35), 3.0)
		draw_colored_polygon(Art.ell(Vector2(0, 2), 24, 7), Color(0, 0, 0, 0.3))
		Art.poly(self, [Vector2(-22, -24), Vector2(22, -24), Vector2(22, 0), Vector2(-22, 0)], Color("8a4b22"), 2.5)
		Art.poly(self, [Vector2(-22, -24), Vector2(-18, -36), Vector2(18, -36), Vector2(22, -24)], Color("a85e2c"), 2.5)
		draw_rect(Rect2(-22, -26, 44, 5), Color("ffcf33"))
		draw_rect(Rect2(-4, -36, 8, 36), Color("ffcf33"))
		Art.blob(self, Vector2(0, -20), 5, 6, Color("ffe98a"), 2.0)
		draw_circle(Vector2(0, -20), 1.8, Art.INK)

extends Node2D
## Снаряд (стрелки-монстры и залпы босса)

var world
var team := 1
var vel := Vector2.ZERO
var dmg := 10.0
var col := Color.RED
var life := 3.0
var r := 7.0
var t := 0.0


func _physics_process(delta: float) -> void:
	t += delta
	position += vel * delta
	life -= delta
	if life <= 0.0 or world.is_wall_at(position):
		world.spawn_fx("burst", position, col, {"radius": 18.0})
		queue_free()
		return
	for e in world.enemies_of(team):
		if position.distance_to(e.global_position + Vector2(0, -16)) < r + e.radius:
			e.take_damage(dmg, team)
			world.spawn_fx("burst", position, col, {"radius": 24.0})
			queue_free()
			return
	queue_redraw()


func _draw() -> void:
	var p := 1.0 + sin(t * 25.0) * 0.15
	draw_circle(Vector2.ZERO, r * 2.0 * p, Color(col.r, col.g, col.b, 0.25))
	draw_circle(Vector2.ZERO, r * p, col)
	draw_circle(Vector2.ZERO, r * 0.5, Color(1, 1, 1, 0.9))
	var tail := -vel.normalized() * r * 2.5
	draw_line(Vector2.ZERO, tail, Color(col.r, col.g, col.b, 0.5), r)

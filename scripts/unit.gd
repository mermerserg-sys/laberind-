extends CharacterBody2D
## Юнит: монстр (team 1), босс (team 1, is_boss) или тень некроманта (team 0).

var world
var team := 1
var arch := "grunt"
var info: Dictionary = {}
var max_hp := 100.0
var hp := 100.0
var dmg := 10.0
var speed := 100.0
var radius := 16.0
var atk_range := 40.0
var atk_cd := 1.0
var atk_t := 0.0
var ranged := false
var bomber := false
var is_boss := false
var lifetime := -1.0
var alive := true
var facing := 1.0
var anim_t := 0.0
var flash := 0.0
var target = null
var retarget_t := 0.0
var path := PackedVector2Array()
var path_t := 0.0
var wander_pt := Vector2.ZERO
var wander_t := 0.0
var knock := Vector2.ZERO
var home := Vector2.ZERO
var atk_anim := 0.0
var boss_burst_t := 3.0
var boss_summon_t := 8.0
var coins: Array = [1, 2]
var aggro := false
var draw_scale := 1.0
var weak := false
var stun := 0.0


func apply_stats(s: Dictionary) -> void:
	max_hp = s.get("hp", 100.0)
	hp = max_hp
	dmg = s.get("dmg", 10.0)
	speed = s.get("speed", 100.0)
	radius = s.get("radius", 16.0)
	atk_range = s.get("range", 40.0)
	atk_cd = s.get("cd", 1.0)
	ranged = s.get("ranged", false)
	bomber = s.get("bomber", false)
	coins = s.get("coins", [1, 2])
	lifetime = s.get("lifetime", -1.0)


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 4 if team == 1 else 8
	collision_mask = 1
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = minf(radius, 26.0)
	cs.shape = sh
	add_child(cs)
	is_boss = arch == "boss"
	if is_boss:
		draw_scale = 1.9
	elif weak:
		draw_scale = 0.8
	retarget_t = randf() * 0.3
	atk_t = randf() * 0.5
	wander_pt = global_position


func _physics_process(delta: float) -> void:
	if not alive:
		return
	anim_t += delta
	flash -= delta
	atk_t -= delta
	atk_anim -= delta
	path_t -= delta
	stun -= delta
	if lifetime > 0.0:
		lifetime -= delta
		if lifetime <= 0.0:
			die(-1)
			return
	retarget_t -= delta
	if retarget_t <= 0.0:
		retarget_t = 0.25 + randf() * 0.15
		_find_target()
	var move_dir := Vector2.ZERO
	var spd := speed
	var player = world.player
	if target != null and is_instance_valid(target) and target.alive:
		var tp: Vector2 = target.global_position
		var d := global_position.distance_to(tp)
		var los: bool = world.has_los(global_position, tp)
		var reach: float = atk_range + radius + float(target.radius)
		if ranged:
			if d <= atk_range and los:
				if d < atk_range * 0.5:
					move_dir = (global_position - tp).normalized()
					spd *= 0.6
				_try_attack(target)
			else:
				move_dir = _dir_to(tp, los)
		else:
			if d <= reach:
				_try_attack(target)
			else:
				move_dir = _dir_to(tp, los)
		if absf(tp.x - global_position.x) > 4.0:
			facing = signf(tp.x - global_position.x)
		if is_boss:
			_boss_skills(delta)
	else:
		target = null
		if team == 0 and player != null and player.alive:
			var pd: float = global_position.distance_to(player.global_position)
			if pd > 900.0:
				global_position = player.global_position + Vector2(randf_range(-30, 30), randf_range(-30, 30))
			elif pd > 90.0:
				move_dir = _dir_to(player.global_position, world.has_los(global_position, player.global_position))
		elif team == 1:
			if is_boss and global_position.distance_to(home) > 60.0:
				move_dir = _dir_to(home, world.has_los(global_position, home))
			else:
				wander_t -= delta
				if wander_t <= 0.0 or global_position.distance_to(wander_pt) < 20.0:
					wander_t = randf_range(2.0, 4.5)
					var tt: Vector2i = world.world_to_tile(home) + Vector2i(randi_range(-4, 4), randi_range(-4, 4))
					wander_pt = world.tile_center(tt) if world.is_floor(tt) else global_position
				if global_position.distance_to(wander_pt) > 20.0:
					move_dir = _dir_to(wander_pt, world.has_los(global_position, wander_pt))
					spd *= 0.4
		if move_dir.x != 0.0:
			facing = signf(move_dir.x)
	# расталкивание своих
	var sep := Vector2.ZERO
	for u in world.units:
		if u == self or u.team != team:
			continue
		var dv: Vector2 = global_position - u.global_position
		var md: float = radius + u.radius
		var l := dv.length()
		if l < md and l > 0.01:
			sep += dv / l * (md - l) * 6.0
	if stun > 0.0:
		move_dir = Vector2.ZERO
	velocity = move_dir * spd + knock + sep
	knock = knock.move_toward(Vector2.ZERO, 1100.0 * delta)
	move_and_slide()
	queue_redraw()


func _process(_delta: float) -> void:
	var base := Color(1, 1, 1, 1) if team == 1 else Color(0.32, 0.2, 0.55, 0.85)
	if weak and team == 0:
		base.a = 0.65
	if flash > 0.0:
		modulate = Color(2.2, 2.2, 2.2, base.a)
	else:
		modulate = base


func _dir_to(tp: Vector2, los: bool) -> Vector2:
	if los:
		path = PackedVector2Array()
		return (tp - global_position).normalized()
	if path_t <= 0.0 or path.is_empty():
		path = world.find_path(global_position, tp)
		path_t = 0.5 + randf() * 0.2
	while path.size() > 0 and global_position.distance_to(path[0]) < 14.0:
		path.remove_at(0)
	if path.size() > 0:
		return (path[0] - global_position).normalized()
	return (tp - global_position).normalized()


func _find_target() -> void:
	var best = null
	var bd := INF
	if team == 1:
		var aggro_r := 320.0
		if aggro:
			aggro_r = 620.0
		if is_boss:
			aggro_r = 480.0 if not aggro else 900.0
		for c in world.enemies_of(1):
			if c == world.player and c.is_hidden():
				continue
			var d := global_position.distance_to(c.global_position)
			if d < aggro_r and d < bd and (aggro or world.has_los(global_position, c.global_position)):
				best = c
				bd = d
		aggro = best != null
	else:
		var player = world.player
		for c in world.enemies_of(0):
			var d := global_position.distance_to(c.global_position)
			if player != null and c.global_position.distance_to(player.global_position) > 560.0:
				continue
			if d < 420.0 and d < bd and (d < 320.0 or world.has_los(global_position, c.global_position)):
				best = c
				bd = d
	target = best


func _try_attack(t) -> void:
	if atk_t > 0.0 or stun > 0.0:
		return
	atk_t = atk_cd
	atk_anim = 0.25
	var tp: Vector2 = t.global_position
	if bomber:
		world.spawn_fx("ring", global_position + Vector2(0, -14), Color(1, 0.55, 0.1), {"radius": 110.0})
		world.spawn_fx("burst", global_position + Vector2(0, -14), Color(1, 0.85, 0.2), {"radius": 70.0})
		world.shake(6.0)
		for e in world.enemies_of(team):
			if global_position.distance_to(e.global_position) < 95.0 + e.radius:
				e.take_damage(dmg, team)
		die(-1)
	elif ranged:
		var dir := (tp + Vector2(0, -14) - (global_position + Vector2(0, -26))).normalized()
		world.spawn_projectile(team, global_position + Vector2(0, -26) + dir * 14.0, dir, dmg, info.get("accent", Color.RED), 330.0)
	elif is_boss:
		world.spawn_fx("ring", global_position, info.get("accent", Color.RED), {"radius": 150.0})
		world.shake(8.0)
		for e in world.enemies_of(team):
			if global_position.distance_to(e.global_position) < atk_range + radius + 40.0 + e.radius:
				e.take_damage(dmg, team)
	else:
		t.take_damage(dmg, team)
		world.spawn_fx("burst", tp.lerp(global_position, 0.4) + Vector2(0, -16), Color(1, 1, 1) if team == 1 else Color(0.7, 0.4, 1.0), {"radius": 22.0, "angle": randf() * TAU})


func _boss_skills(delta: float) -> void:
	boss_burst_t -= delta
	boss_summon_t -= delta
	if boss_burst_t <= 0.0:
		boss_burst_t = 4.5
		var n := 14
		for i in n:
			var dir := Vector2.RIGHT.rotated(TAU * float(i) / float(n) + anim_t)
			world.spawn_projectile(1, global_position + Vector2(0, -40) + dir * 40.0, dir, dmg * 0.55, info.get("accent", Color.RED), 250.0)
		world.spawn_fx("flash", global_position + Vector2(0, -40), info.get("accent", Color.RED), {"radius": 90.0})
	if boss_summon_t <= 0.0:
		boss_summon_t = 12.0
		var cnt := 0
		for u in world.units:
			if u.team == 1 and u.global_position.distance_to(global_position) < 500.0:
				cnt += 1
		if cnt < 12:
			for i in 2:
				var off := Vector2(randf_range(-80, 80), randf_range(-80, 80))
				var p := global_position + off
				if not world.is_wall_at(p):
					var m = world.spawn_monster("grunt" if i == 0 else "runner", p)
					m.aggro = true
					world.spawn_fx("puff", p, Color(0.2, 0.0, 0.3), {"radius": 60.0})


func take_damage(amount: float, src_team: int = -1) -> void:
	if not alive:
		return
	if src_team == team:
		return
	hp -= amount
	flash = 0.1
	if team == 1:
		aggro = true
	var tc := Color.WHITE if team == 1 else Color(0.85, 0.6, 1.0)
	if amount >= 500.0:
		tc = Color("ffd34d")
	world.spawn_text(global_position + Vector2(0, -Art.top_of(arch) * draw_scale), str(int(amount)), tc, 24 if amount >= 500.0 else 20)
	if hp <= 0.0:
		die(src_team)


func die(killer_team: int) -> void:
	if not alive:
		return
	alive = false
	world.on_unit_died(self, killer_team)
	queue_free()


func _draw() -> void:
	if team == 0:
		for i in 4:
			var ph := fmod(anim_t * 0.9 + float(i) * 0.25, 1.0)
			var x := sin(float(i) * 2.1 + anim_t) * 12.0
			draw_circle(Vector2(x, -10.0 - ph * 40.0), 7.0 * (1.0 - ph) * draw_scale, Color(0.1, 0.0, 0.2, 0.6 * (1.0 - ph)))
		draw_colored_polygon(Art.ell(Vector2.ZERO, 22.0 * draw_scale, 8.0 * draw_scale), Color(0.15, 0.0, 0.3, 0.5))
	var opts := {"t": anim_t, "facing": facing, "moving": velocity.length() > 8.0,
		"atk": clampf(atk_anim / 0.25, 0.0, 1.0), "scale": draw_scale}
	if arch == "necro_self":
		Art.draw_hero(self, "necro", info["pal"], opts)
	else:
		Art.draw_monster(self, arch, info, opts)
	if hp < max_hp and not is_boss:
		var top := -Art.top_of(arch) * draw_scale - 12.0
		var w := 34.0
		draw_rect(Rect2(-w * 0.5 - 1, top - 1, w + 2, 6), Color(0, 0, 0, 0.7))
		var c := Color(0.95, 0.25, 0.3) if team == 1 else Color(0.7, 0.45, 1.0)
		draw_rect(Rect2(-w * 0.5, top, w * clampf(hp / max_hp, 0, 1), 4), c)
	if team == 0 and world.player != null and world.player.select_target == self:
		var pulse := 0.5 + 0.5 * sin(anim_t * 10.0)
		draw_arc(Vector2(0, -4), 26.0 + pulse * 4.0, 0, TAU, 32, Color(0.5, 1.0, 0.6, 0.9), 3.0)
		var f := ThemeDB.fallback_font
		draw_string_outline(f, Vector2(-40, -Art.top_of(arch) - 24), "ВЫБРАТЬ", HORIZONTAL_ALIGNMENT_CENTER, 80, 14, 4, Color.BLACK)
		draw_string(f, Vector2(-40, -Art.top_of(arch) - 24), "ВЫБРАТЬ", HORIZONTAL_ALIGNMENT_CENTER, 80, 14, Color(0.6, 1, 0.7))

extends CharacterBody2D
## Герой игрока. Класс и уровень берутся из GameData.

var world
var team := 0
var cls := "assassin"
var lvl := 1
var st: Dictionary = {}
var pal: Dictionary = {}
var abilities: Array = []
var cds: Dictionary = {}
var max_hp := 100.0
var hp := 100.0
var max_mana := 0.0
var mana := 0.0
var radius := 15.0
var alive := true
var facing := 1.0
var aim := Vector2.RIGHT
var anim_t := 0.0
var moving := false
var attack_anim := 0.0
var hurt_flash := 0.0
var joystick_vec := Vector2.ZERO
# ассасин
var invuln := 0.0
var camo_time := 0.0
# танк
var power_stacks := 0
var barrage_left := 0
var barrage_t := 0.0
# некромант
var souls: Array = []
var portal_active := false
var portal_pos := Vector2.ZERO
var portal_spawn_t := 0.0
var select_mode := false
var select_target = null

const MAX_SHADOWS := 10
const MAX_PORTAL_SHADOWS := 22


func _ready() -> void:
	cls = GameData.current_class
	lvl = GameData.get_level(cls)
	st = HeroDB.stats(cls, lvl)
	pal = GameData.current_skin_pal(cls)
	abilities = HeroDB.abilities(cls)
	for a in abilities:
		cds[a["id"]] = 0.0
	max_hp = st["hp"]
	hp = max_hp
	max_mana = st["mana"]
	mana = max_mana
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 15.0
	cs.shape = sh
	add_child(cs)


func vision() -> float:
	return float(st["vision"])


func is_hidden() -> bool:
	return camo_time > 0.0 and not moving


func power_mult() -> float:
	return 1.0 + 0.15 * float(power_stacks)


func _physics_process(delta: float) -> void:
	if not alive:
		return
	anim_t += delta
	for k in cds.keys():
		cds[k] = maxf(0.0, cds[k] - delta)
	invuln -= delta
	hurt_flash -= delta
	attack_anim -= delta
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if joystick_vec.length() > 0.15:
		dir = joystick_vec
	if portal_active:
		dir = Vector2.ZERO
	moving = dir.length() > 0.1
	velocity = dir * float(st["speed"])
	if moving:
		aim = dir.normalized()
		if absf(dir.x) > 0.1:
			facing = signf(dir.x)
	move_and_slide()
	# камуфляж: движение снимает его
	if camo_time > 0.0:
		camo_time -= delta
		if moving:
			camo_time = 0.0
			world.hud.show_message("Камуфляж снят", 1.0)
	# регенерация (ассасин не регенерирует, некромант — не в портале)
	if float(st["regen"]) > 0.0 and not portal_active:
		hp = minf(max_hp, hp + max_hp * float(st["regen"]) * delta)
	if cls == "necro":
		if portal_active:
			mana -= 20.0 * delta
			portal_spawn_t -= delta
			if portal_spawn_t <= 0.0:
				portal_spawn_t = 0.45
				if _count_shadows() < MAX_PORTAL_SHADOWS:
					_spawn_shadow(null, true, portal_pos)
			if mana <= 0.0:
				mana = 0.0
				_end_portal()
		else:
			mana = minf(max_mana, mana + float(st["mana_regen"]) * delta)
		if select_mode:
			if select_target == null or not is_instance_valid(select_target) or not select_target.alive:
				_cycle_select()
			if Input.is_action_just_pressed("confirm"):
				_confirm_consume()
	# град кулаков
	if barrage_left > 0:
		barrage_t -= delta
		if barrage_t <= 0.0:
			barrage_t = 0.08
			barrage_left -= 1
			attack_anim = 0.12
			var tdir := _auto_aim(160.0)
			var n := _hit_enemies(global_position, 90.0, tdir, 140.0, float(st["dmg"]) * power_mult() * 0.6, 120.0)
			world.spawn_fx("burst", global_position + tdir * 40.0 + Vector2(randf_range(-14, 14), -20 + randf_range(-14, 14)), Color(1, 0.8, 0.3), {"radius": 26.0, "angle": randf() * TAU})
			if n > 0:
				world.shake(2.0)
	# клавиши способностей
	for i in abilities.size():
		var act := "ab%d" % (i + 1)
		if i == 0 and cls != "necro":
			if Input.is_action_pressed(act):
				use_ability(0)
		elif Input.is_action_just_pressed(act):
			use_ability(i)
	queue_redraw()


func _process(_delta: float) -> void:
	var m := Color(1, 1, 1, 1)
	if is_hidden():
		m = Color(0.7, 0.85, 1.0, 0.35)
	elif camo_time > 0.0:
		m.a = 0.7
	if hurt_flash > 0.0:
		m = Color(1.8, 0.6, 0.6, m.a)
	modulate = m


func _unhandled_input(event: InputEvent) -> void:
	if not alive:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if select_mode:
			_select_at(get_global_mouse_position())
		elif cls != "necro":
			use_ability(0)


func ability_ready(i: int) -> bool:
	var a: Dictionary = abilities[i]
	return lvl >= int(a["unlock"]) and cds[a["id"]] <= 0.0


func use_ability(i: int) -> void:
	if not alive or i < 0 or i >= abilities.size():
		return
	var a: Dictionary = abilities[i]
	var id: String = a["id"]
	if lvl < int(a["unlock"]):
		world.hud.show_message("«%s» откроется на %d уровне" % [a["name"], a["unlock"]], 1.5)
		return
	if id == "portal" and portal_active:
		_end_portal()
		return
	if id == "consume" and select_mode:
		_cycle_select()
		return
	if cds[id] > 0.0:
		return
	var cost := float(a["mana"])
	if cost > 0.0 and mana < cost:
		world.hud.show_message("Не хватает маны!", 1.0)
		return
	if _do_ability(id):
		cds[id] = float(a["cd"])
		mana -= cost


func _auto_aim(r: float) -> Vector2:
	var best = null
	var bd := r
	for e in world.enemies_of(0):
		var d := global_position.distance_to(e.global_position)
		if d < bd and world.has_los(global_position, e.global_position):
			bd = d
			best = e
	if best != null:
		var v: Vector2 = (best.global_position - global_position)
		if v.length() > 1.0:
			aim = v.normalized()
			if absf(v.x) > 2.0:
				facing = signf(v.x)
	return aim


func _nearest_enemy(r: float):
	var best = null
	var bd := r
	for e in world.enemies_of(0):
		var d := global_position.distance_to(e.global_position)
		if d < bd:
			bd = d
			best = e
	return best


func _hit_enemies(center: Vector2, rr: float, dir: Vector2, arc_deg: float, dmg: float, knock: float = 0.0) -> int:
	var n := 0
	for e in world.enemies_of(0):
		var to: Vector2 = e.global_position - center
		var l := to.length()
		if l > rr + float(e.radius):
			continue
		if arc_deg < 360.0 and l > 12.0 and absf(dir.angle_to(to)) > deg_to_rad(arc_deg * 0.5):
			continue
		e.take_damage(dmg * randf_range(0.9, 1.1), 0)
		if knock > 0.0 and not e.is_boss and l > 0.1:
			e.knock = to / l * knock
		n += 1
	return n


func _do_ability(id: String) -> bool:
	var dmg := float(st["dmg"])
	var body := global_position + Vector2(0, -20)
	match id:
		# ------------------------- АССАСИН
		"slash":
			camo_time = 0.0
			var d := _auto_aim(200.0)
			attack_anim = 0.25
			_hit_enemies(global_position, float(st["range"]), d, 160.0, dmg)
			world.spawn_fx("slash", body, pal["blade"], {"radius": 70.0, "angle": d.angle(), "arc": 2.6})
			return true
		"guard":
			invuln = 3.0 + float(lvl - 3) * 0.2
			world.spawn_fx("ring", body, Color(0.5, 0.8, 1.0), {"radius": 70.0})
			world.hud.show_message("Защита!", 1.0)
			return true
		"double":
			camo_time = 0.0
			attack_anim = 0.25
			_hit_enemies(global_position, float(st["range"]) + 30.0, aim, 360.0, dmg * 2.0, 150.0)
			world.spawn_fx("slash", body, pal["blade"], {"radius": 95.0, "angle": 0.0, "arc": TAU, "dur": 0.3})
			world.spawn_fx("slash", body, Color.WHITE, {"radius": 80.0, "angle": PI, "arc": TAU, "dur": 0.3})
			world.shake(4.0)
			return true
		"camo":
			camo_time = 4.0 + float(lvl - 10) * 2.0
			world.spawn_fx("puff", global_position, Color(0.3, 0.3, 0.4), {"radius": 60.0})
			world.hud.show_message("Камуфляж: не двигайся!", 1.5)
			return true
		"execute":
			var e = _nearest_enemy(170.0)
			if e == null:
				world.hud.show_message("Нет цели рядом", 1.0)
				return false
			camo_time = 0.0
			attack_anim = 0.25
			var ep: Vector2 = e.global_position
			world.spawn_fx("slash", ep + Vector2(0, -20), Color(1, 0.1, 0.2), {"radius": 60.0, "angle": -0.8, "arc": 2.0, "dur": 0.35})
			world.spawn_fx("flash", ep + Vector2(0, -20), Color(1, 0.1, 0.2), {"radius": 80.0})
			world.shake(7.0)
			if e.is_boss:
				e.take_damage(e.max_hp * 0.25, 0)
			else:
				e.take_damage(e.hp + 1.0, 0)
			return true
		# ------------------------- ТАНК
		"punch":
			var d := _auto_aim(160.0)
			attack_anim = 0.25
			var n := _hit_enemies(global_position, float(st["range"]), d, 130.0, dmg * power_mult(), 220.0)
			world.spawn_fx("burst", body + d * 36.0, Color(1, 0.85, 0.3), {"radius": 30.0, "angle": randf()})
			if n > 0:
				world.shake(2.5)
			return true
		"power":
			if power_stacks >= 10:
				world.hud.show_message("Сила уже на максимуме!", 1.0)
				return false
			power_stacks += 1
			world.spawn_fx("ring", body, Color(1, 0.3, 0.1), {"radius": 80.0})
			world.hud.show_message("Сила +15%%  (x%d)" % power_stacks, 1.2)
			return true
		"barrage":
			barrage_left = 12
			barrage_t = 0.0
			world.hud.show_message("Град кулаков!", 1.0)
			return true
		"smash":
			attack_anim = 0.25
			_hit_enemies(global_position, 150.0, aim, 360.0, dmg * power_mult() * 5.0, 420.0)
			world.spawn_fx("ring", global_position, Color(1, 0.55, 0.1), {"radius": 170.0, "dur": 0.6})
			world.spawn_fx("burst", body, Color(1, 0.9, 0.3), {"radius": 110.0})
			world.shake(12.0)
			return true
		# ------------------------- НЕКРОМАНТ
		"summon":
			if _count_shadows() >= MAX_SHADOWS:
				world.hud.show_message("Слишком много теней", 1.0)
				return false
			_spawn_shadow(souls.pop_back() if not souls.is_empty() else null, false, Vector2.ZERO)
			return true
		"summon3":
			if _count_shadows() >= MAX_SHADOWS:
				world.hud.show_message("Слишком много теней", 1.0)
				return false
			for i in 3:
				_spawn_shadow(souls.pop_back() if not souls.is_empty() else null, false, Vector2.ZERO)
			return true
		"consume":
			if _count_shadows() == 0:
				world.hud.show_message("Нет теней", 1.0)
				return false
			select_mode = true
			select_target = null
			_cycle_select()
			world.hud.show_message("Выбери тень: клик по тени / клавиша ещё раз — следующая, Пробел — поглотить", 3.0)
			return false
		"portal":
			portal_active = true
			portal_spawn_t = 0.0
			portal_pos = global_position + aim * 60.0
			if world.is_wall_at(portal_pos):
				portal_pos = global_position
			world.spawn_fx("ring", portal_pos, Color(0.6, 0.2, 1.0), {"radius": 90.0})
			world.hud.show_message("Портал теней открыт", 1.2)
			return false
	return false


func _end_portal() -> void:
	if not portal_active:
		return
	portal_active = false
	for a in abilities:
		if a["id"] == "portal":
			cds["portal"] = float(a["cd"])
	world.hud.show_message("Портал закрыт", 1.0)


func _shadows() -> Array:
	var res: Array = []
	for u in world.units:
		if u.team == 0 and u.alive:
			res.append(u)
	return res


func _count_shadows() -> int:
	return _shadows().size()


func add_soul(arch: String, info: Dictionary) -> void:
	souls.append({"arch": arch, "info": info})
	if souls.size() > 12:
		souls.pop_front()


func _spawn_shadow(soul, is_weak: bool, at: Vector2) -> void:
	var aura := 1.0 + float(HeroDB.aura_pct(lvl)) / 100.0
	var pos := at
	if pos == Vector2.ZERO:
		pos = global_position + Vector2(randf_range(-50, 50), randf_range(-40, 40))
		if world.is_wall_at(pos):
			pos = global_position
	var s: Dictionary
	var arch := "necro_self"
	var info: Dictionary
	if soul == null:
		s = {"hp": float(st["shadow_hp"]) * aura, "dmg": float(st["shadow_dmg"]) * aura,
			"speed": 235.0, "radius": 15.0, "range": 30.0, "cd": 0.9}
		info = {"pal": pal, "name": "Тень"}
	else:
		arch = soul["arch"]
		info = soul["info"]
		s = MazeThemes.ARCH[arch].duplicate()
		var k := (0.55 + 0.06 * float(lvl)) * aura
		s["hp"] = float(s["hp"]) * k
		s["dmg"] = float(s["dmg"]) * k * 1.2
		s["speed"] = maxf(float(s["speed"]), 150.0)
	if is_weak:
		s["hp"] = float(s["hp"]) * 0.3
		s["dmg"] = float(s["dmg"]) * 0.35
		s["lifetime"] = 14.0
	else:
		s["lifetime"] = 45.0
	s["coins"] = [0, 0]
	world.spawn_unit(0, arch, info, s, pos, is_weak)
	world.spawn_fx("puff", pos, Color(0.35, 0.1, 0.55), {"radius": 50.0})
	return


func _cycle_select() -> void:
	var list := _shadows()
	if list.is_empty():
		select_mode = false
		select_target = null
		return
	var idx := list.find(select_target)
	select_target = list[(idx + 1) % list.size()]


func _select_at(p: Vector2) -> void:
	var best = null
	var bd := 60.0
	for u in _shadows():
		var d: float = (u.global_position + Vector2(0, -20)).distance_to(p)
		if d < bd:
			bd = d
			best = u
	if best != null:
		select_target = best
		_confirm_consume()


func cancel_select() -> void:
	select_mode = false
	select_target = null


func _confirm_consume() -> void:
	if select_target == null or not is_instance_valid(select_target) or not select_target.alive:
		return
	var u = select_target
	var heal := max_hp * 0.2 + float(u.hp) * 0.5
	hp = minf(max_hp, hp + heal)
	world.spawn_text(global_position + Vector2(0, -60), "+%d" % int(heal), Color(0.5, 1.0, 0.5), 22)
	world.spawn_fx("ring", global_position + Vector2(0, -20), Color(0.4, 1.0, 0.5), {"radius": 60.0})
	u.die(-1)
	select_mode = false
	select_target = null
	cds["consume"] = 10.0


func heal_on_kill() -> void:
	var h := max_hp * float(st["heal_on_kill"])
	if h <= 0.0:
		return
	hp = minf(max_hp, hp + h)
	world.spawn_text(global_position + Vector2(0, -60), "+%d" % int(h), Color(0.5, 1.0, 0.5), 18)


func take_damage(amount: float, src_team: int = -1) -> void:
	if not alive or src_team == team:
		return
	if invuln > 0.0:
		world.spawn_text(global_position + Vector2(0, -60), "Блок", Color(0.5, 0.8, 1.0), 18)
		return
	var d := amount * 100.0 / (100.0 + float(st["def"]))
	hp -= d
	hurt_flash = 0.15
	camo_time = 0.0
	world.spawn_text(global_position + Vector2(0, -60), str(int(d)), Color(1, 0.3, 0.35), 20)
	world.shake(3.0)
	if hp <= 0.0:
		hp = 0.0
		alive = false
		portal_active = false
		select_mode = false
		world.spawn_fx("puff", global_position, Color(0.8, 0.1, 0.2), {"radius": 80.0})
		world.player_died()


func _draw() -> void:
	if portal_active:
		var pp := to_local(portal_pos)
		draw_set_transform(pp, 0.0, Vector2(1, 0.55))
		draw_circle(Vector2.ZERO, 50.0, Color(0.9, 0.2, 0.6, 0.5))
		draw_circle(Vector2.ZERO, 42.0, Color(0.03, 0.15, 0.15))
		for i in 3:
			var a := -anim_t * 4.0 + float(i) * TAU / 3.0
			draw_arc(Vector2.ZERO, 14.0 + float(i) * 9.0, a, a + 3.5, 20, Color(0.3, 0.5, 1.0), 4.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var opts := {"t": anim_t, "facing": facing, "moving": moving, "atk": clampf(attack_anim / 0.25, 0.0, 1.0), "power": power_stacks}
	if cls == "necro":
		opts["aura"] = HeroDB.aura_color(lvl)
	Art.draw_hero(self, cls, pal, opts)
	if invuln > 0.0:
		var a := 0.35 + 0.15 * sin(anim_t * 10.0)
		draw_circle(Vector2(0, -30), 40.0, Color(0.5, 0.8, 1.0, a * 0.5))
		draw_arc(Vector2(0, -30), 40.0, 0, TAU, 40, Color(0.7, 0.9, 1.0, 0.9), 3.0)
		draw_arc(Vector2(0, -30), 34.0, -2.4, -1.4, 10, Color(1, 1, 1, 0.8), 3.0)

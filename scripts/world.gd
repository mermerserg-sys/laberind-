extends Node2D
## Один забег по лабиринту: генерация, монстры, босс, туман, эффекты темы, HUD.

signal run_finished(result: String, info: Dictionary)

const TILE := 64
const PlayerScript = preload("res://scripts/player.gd")
const UnitScript = preload("res://scripts/unit.gd")
const ProjectileScript = preload("res://scripts/projectile.gd")
const PickupScript = preload("res://scripts/pickup.gd")
const FxScript = preload("res://scripts/fx.gd")
const MazeViewScript = preload("res://scripts/maze_view.gd")
const ExitScript = preload("res://scripts/exit_portal.gd")
const HudScript = preload("res://scripts/hud.gd")
const FogShader = preload("res://shaders/fog.gdshader")
const ThemeFxShader = preload("res://shaders/theme_fx.gdshader")

var depth := 1
var theme_id := "normal"
var theme: Dictionary = {}
var grid: Array = []
var gw := 0
var gh := 0
var dist_map: Array = []
var astar: AStarGrid2D
var rng := RandomNumberGenerator.new()
var player = null
var units: Array = []
var boss = null
var has_boss := false
var start_tile := Vector2i.ONE
var exit_tile := Vector2i.ONE
var exit_pos := Vector2.ZERO
var exit_node = null
var maze_coins := 0
var kills := 0
var chest_info := ""
var finished := false
var entities: Node2D
var floor_objs: Node2D
var fx_layer: Node2D
var hud = null
var camera: Camera2D
var fog_mat: ShaderMaterial
var overlay_mat: ShaderMaterial
var shake_amt := 0.0
var exit_msg_t := 0.0
var forced_theme := ""


func _ready() -> void:
	rng.randomize()
	theme_id = forced_theme if forced_theme != "" else MazeThemes.LIST[rng.randi() % MazeThemes.LIST.size()]
	theme = MazeThemes.get_theme(theme_id)
	has_boss = (depth % 5 == 0) or rng.randf() < 0.3
	var cw := 10 + mini(depth, 8)
	var ch := 7 + mini(int(depth / 2.0), 5)
	var gen := MazeGenerator.generate(cw, ch, rng)
	grid = gen["grid"]
	gw = gen["w"]
	gh = gen["h"]
	dist_map = gen["dist"]
	start_tile = gen["start"]
	exit_tile = gen["exit"]
	exit_pos = tile_center(exit_tile) + Vector2(TILE * 0.5, TILE * 0.5)
	_build_astar()
	var view = MazeViewScript.new()
	view.world = self
	add_child(view)
	_build_collision()
	var cm := CanvasModulate.new()
	cm.color = theme["ambient"]
	add_child(cm)
	floor_objs = Node2D.new()
	add_child(floor_objs)
	entities = Node2D.new()
	entities.y_sort_enabled = true
	add_child(entities)
	fx_layer = Node2D.new()
	fx_layer.z_index = 20
	add_child(fx_layer)

	exit_node = ExitScript.new()
	exit_node.world = self
	exit_node.col = theme["portal"]
	exit_node.position = exit_pos
	floor_objs.add_child(exit_node)

	player = PlayerScript.new()
	player.world = self
	player.position = tile_center(start_tile) + Vector2(TILE * 0.5, TILE * 0.5)
	entities.add_child(player)

	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 9.0
	camera.zoom = Vector2(1.3, 1.3)
	camera.limit_left = -TILE
	camera.limit_top = -TILE
	camera.limit_right = gw * TILE + TILE
	camera.limit_bottom = gh * TILE + TILE
	camera.position = player.position
	add_child(camera)
	camera.make_current()

	_spawn_monsters()
	_build_layers()
	hud = HudScript.new()
	hud.world = self
	add_child(hud)
	var txt := "Лабиринт %d — %s" % [depth, theme["name"]]
	if has_boss:
		txt += "\nЗдесь обитает босс: %s!" % theme["boss"]["name"]
	hud.show_message(txt, 3.5)


# ---------------------------------------------------------------- сетка

func tile_center(t: Vector2i) -> Vector2:
	return Vector2(t.x * TILE + TILE * 0.5, t.y * TILE + TILE * 0.5)


func world_to_tile(p: Vector2) -> Vector2i:
	return Vector2i(int(floor(p.x / TILE)), int(floor(p.y / TILE)))


func is_floor(t: Vector2i) -> bool:
	if t.x < 0 or t.y < 0 or t.x >= gw or t.y >= gh:
		return false
	return grid[t.y * gw + t.x] == 0


func is_wall_at(p: Vector2) -> bool:
	return not is_floor(world_to_tile(p))


func has_los(a: Vector2, b: Vector2) -> bool:
	var d := a.distance_to(b)
	var steps := int(d / 16.0) + 1
	for i in range(1, steps):
		if is_wall_at(a.lerp(b, float(i) / float(steps))):
			return false
	return true


func _nearest_floor(t: Vector2i) -> Vector2i:
	if is_floor(t):
		return t
	for r in range(1, 3):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var n := t + Vector2i(dx, dy)
				if is_floor(n):
					return n
	return t


func find_path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var a := _nearest_floor(world_to_tile(from))
	var b := _nearest_floor(world_to_tile(to))
	if not is_floor(a) or not is_floor(b):
		return PackedVector2Array()
	var p := astar.get_point_path(a, b)
	if p.size() > 0:
		p.remove_at(0)
	return p


func _build_astar() -> void:
	astar = AStarGrid2D.new()
	astar.region = Rect2i(0, 0, gw, gh)
	astar.cell_size = Vector2(TILE, TILE)
	astar.offset = Vector2(TILE * 0.5, TILE * 0.5)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	for y in gh:
		for x in gw:
			if grid[y * gw + x] == 1:
				astar.set_point_solid(Vector2i(x, y), true)


func _build_collision() -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	for y in gh:
		var x := 0
		while x < gw:
			if grid[y * gw + x] == 1:
				var sx := x
				while x < gw and grid[y * gw + x] == 1:
					x += 1
				var cs := CollisionShape2D.new()
				var sh := RectangleShape2D.new()
				sh.size = Vector2((x - sx) * TILE, TILE)
				cs.shape = sh
				cs.position = Vector2(sx * TILE + (x - sx) * TILE * 0.5, y * TILE + TILE * 0.5)
				body.add_child(cs)
			else:
				x += 1


# ---------------------------------------------------------------- слои: тема, туман, частицы

func _build_layers() -> void:
	var ol := CanvasLayer.new()
	ol.layer = 1
	add_child(ol)
	var orect := ColorRect.new()
	orect.set_anchors_preset(Control.PRESET_FULL_RECT)
	orect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_mat = ShaderMaterial.new()
	overlay_mat.shader = ThemeFxShader
	overlay_mat.set_shader_parameter("mode", int(theme["overlay"]))
	orect.material = overlay_mat
	ol.add_child(orect)

	var fl := CanvasLayer.new()
	fl.layer = 2
	add_child(fl)
	var frect := ColorRect.new()
	frect.set_anchors_preset(Control.PRESET_FULL_RECT)
	frect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fog_mat = ShaderMaterial.new()
	fog_mat.shader = FogShader
	fog_mat.set_shader_parameter("fog_color", theme["fog"])
	frect.material = fog_mat
	fl.add_child(frect)

	var pl := CanvasLayer.new()
	pl.layer = 3
	add_child(pl)
	for p in _make_particles():
		pl.add_child(p)


static func _tex(kind: String) -> ImageTexture:
	var s := 32
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var c := (s - 1) / 2.0
	for y in s:
		for x in s:
			var v := Vector2(x - c, y - c)
			var a := 0.0
			match kind:
				"soft":
					a = clampf(1.0 - v.length() / c, 0.0, 1.0)
					a = a * a
				"ring":
					var d := v.length() / c
					a = clampf(1.0 - absf(d - 0.8) * 6.0, 0.0, 1.0) + (0.8 if Vector2(x - c * 0.6, y - c * 0.6).length() < 3.0 else 0.0)
					a = clampf(a, 0.0, 1.0)
				"leaf":
					var e := (v.x * v.x) / (c * c) + (v.y * v.y) / (c * c * 0.16)
					a = 1.0 if e <= 1.0 else 0.0
					if absf(v.y) < 1.0 and absf(v.x) < c * 0.8:
						a = 0.55
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


func _emitter(amount: int, life: float, tex: ImageTexture, col: Color, full: bool, from_top: bool) -> CPUParticles2D:
	var vs := get_viewport().get_visible_rect().size
	var p := CPUParticles2D.new()
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.texture = tex
	p.color = col
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	if full:
		p.position = vs * 0.5
		p.emission_rect_extents = vs * 0.5
	elif from_top:
		p.position = Vector2(vs.x * 0.5, -20)
		p.emission_rect_extents = Vector2(vs.x * 0.6, 4)
	else:
		p.position = Vector2(vs.x * 0.5, vs.y + 20)
		p.emission_rect_extents = Vector2(vs.x * 0.6, 4)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.15, 0.8, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	p.color_ramp = g
	return p


func _make_particles() -> Array:
	var res: Array = []
	match theme_id:
		"blood":
			var p := _emitter(70, 2.2, _tex("soft"), Color(0.8, 0.02, 0.08, 0.9), false, true)
			p.direction = Vector2(0, 1)
			p.spread = 3
			p.gravity = Vector2(0, 520)
			p.initial_velocity_min = 40
			p.initial_velocity_max = 120
			p.scale_amount_min = 0.15
			p.scale_amount_max = 0.35
			res.append(p)
			var m := _emitter(25, 4.0, _tex("soft"), Color(0.5, 0.0, 0.05, 0.5), true, false)
			m.gravity = Vector2.ZERO
			m.initial_velocity_min = 5
			m.initial_velocity_max = 15
			m.scale_amount_min = 1.0
			m.scale_amount_max = 2.5
			res.append(m)
		"ocean":
			var p := _emitter(60, 9.0, _tex("ring"), Color(0.75, 0.93, 1.0, 0.7), false, false)
			p.direction = Vector2(0, -1)
			p.spread = 12
			p.gravity = Vector2(0, -20)
			p.initial_velocity_min = 30
			p.initial_velocity_max = 80
			p.scale_amount_min = 0.2
			p.scale_amount_max = 0.7
			p.tangential_accel_min = -10
			p.tangential_accel_max = 10
			res.append(p)
			var f := _emitter(18, 7.0, _tex("soft"), Color(0.4, 1.0, 0.9, 0.35), true, false)
			f.gravity = Vector2.ZERO
			f.initial_velocity_min = 5
			f.initial_velocity_max = 20
			f.scale_amount_min = 0.2
			f.scale_amount_max = 0.5
			res.append(f)
		"heaven":
			var p := _emitter(30, 10.0, _tex("leaf"), Color(1, 1, 1, 0.95), false, true)
			p.direction = Vector2(0.3, 1)
			p.spread = 25
			p.gravity = Vector2(10, 20)
			p.initial_velocity_min = 20
			p.initial_velocity_max = 50
			p.angular_velocity_min = -90
			p.angular_velocity_max = 90
			p.angle_min = 0
			p.angle_max = 360
			p.scale_amount_min = 0.5
			p.scale_amount_max = 0.9
			res.append(p)
			var s := _emitter(50, 3.0, _tex("soft"), Color(1, 0.85, 0.35, 0.9), true, false)
			s.gravity = Vector2(0, -10)
			s.initial_velocity_min = 2
			s.initial_velocity_max = 10
			s.scale_amount_min = 0.1
			s.scale_amount_max = 0.3
			res.append(s)
		"plant":
			var p := _emitter(40, 9.0, _tex("leaf"), Color(0.45, 0.85, 0.3, 0.95), false, true)
			p.direction = Vector2(0.4, 1)
			p.spread = 30
			p.gravity = Vector2(25, 35)
			p.initial_velocity_min = 20
			p.initial_velocity_max = 60
			p.angular_velocity_min = -160
			p.angular_velocity_max = 160
			p.angle_min = 0
			p.angle_max = 360
			p.scale_amount_min = 0.4
			p.scale_amount_max = 0.8
			p.hue_variation_min = -0.06
			p.hue_variation_max = 0.08
			res.append(p)
			var s := _emitter(35, 5.0, _tex("soft"), Color(0.85, 1.0, 0.4, 0.6), true, false)
			s.gravity = Vector2(0, -6)
			s.initial_velocity_min = 3
			s.initial_velocity_max = 12
			s.scale_amount_min = 0.1
			s.scale_amount_max = 0.25
			res.append(s)
		_:
			var p := _emitter(45, 6.0, _tex("soft"), Color(0.82, 0.82, 0.9, 0.35), true, false)
			p.direction = Vector2(0, -1)
			p.gravity = Vector2(0, -8)
			p.initial_velocity_min = 5
			p.initial_velocity_max = 18
			p.scale_amount_min = 0.1
			p.scale_amount_max = 0.3
			res.append(p)
	return res


# ---------------------------------------------------------------- монстры

func _spawn_monsters() -> void:
	var count := mini(18 + depth * 4, 55)
	var candidates: Array = []
	for y in gh:
		for x in gw:
			var i := y * gw + x
			if grid[i] == 0 and int(dist_map[i]) > 12:
				var t := Vector2i(x, y)
				if has_boss and tile_center(t).distance_to(exit_pos) < 260.0:
					continue
				candidates.append(t)
	var weights := {"grunt": 30, "runner": 22, "shooter": 18, "brute": 12, "bomber": 18}
	var total := 0
	for k in weights:
		total += weights[k]
	for n in count:
		if candidates.is_empty():
			break
		var t: Vector2i = candidates[rng.randi() % candidates.size()]
		var roll := rng.randi() % total
		var arch := "grunt"
		for k in weights:
			roll -= weights[k]
			if roll < 0:
				arch = k
				break
		spawn_monster(arch, tile_center(t) + Vector2(rng.randf_range(-12, 12), rng.randf_range(-12, 12)))
	if has_boss:
		var info: Dictionary = theme["boss"].duplicate()
		info["deco"] = theme_id
		boss = spawn_unit(1, "boss", info, MazeThemes.monster_stats("boss", depth), exit_pos + Vector2(0, 10))
		exit_node.locked = true


func spawn_monster(arch: String, pos: Vector2):
	var idx := MazeThemes.ARCH_ORDER.find(arch)
	var info: Dictionary = theme["monsters"][idx].duplicate()
	info["deco"] = theme_id
	return spawn_unit(1, arch, info, MazeThemes.monster_stats(arch, depth), pos)


func spawn_unit(team: int, arch: String, info: Dictionary, stats: Dictionary, pos: Vector2, weak: bool = false):
	var u = UnitScript.new()
	u.world = self
	u.team = team
	u.arch = arch
	u.info = info
	u.weak = weak
	u.apply_stats(stats)
	u.position = pos
	u.home = pos
	entities.add_child(u)
	units.append(u)
	return u


func enemies_of(team: int) -> Array:
	var res: Array = []
	if team == 1:
		if player != null and player.alive:
			res.append(player)
		for u in units:
			if u.alive and u.team == 0:
				res.append(u)
	else:
		for u in units:
			if u.alive and u.team == 1:
				res.append(u)
	return res


func on_unit_died(u, killer_team: int) -> void:
	units.erase(u)
	var c: Color = u.info.get("body", Color(0.3, 0.1, 0.5)) if u.team == 1 else Color(0.3, 0.1, 0.5)
	spawn_fx("puff", u.global_position, c, {"radius": 60.0 * u.draw_scale})
	if u.team != 1:
		return
	if killer_team == 0:
		kills += 1
		GameData.total_kills += 1
		var cr: Array = u.coins
		var total: int = rng.randi_range(int(cr[0]), int(cr[1]))
		var pieces := clampi(int(total / 4.0), 1, 4)
		for i in pieces:
			_drop_coin(u.global_position, int(ceil(float(total) / pieces)))
		if player != null and player.alive:
			if player.cls == "necro" and not u.is_boss:
				player.add_soul(u.arch, u.info)
			if player.cls == "assassin":
				player.heal_on_kill()
	if u.is_boss:
		boss = null
		exit_node.locked = false
		var ch = PickupScript.new()
		ch.world = self
		ch.kind = "chest"
		ch.position = u.global_position
		floor_objs.add_child(ch)
		for i in 10:
			_drop_coin(u.global_position, 10 + depth * 2)
		hud.show_message("Босс повержен! Выход открыт.\nЗабери сундук!", 3.0)
		shake(14.0)


func _drop_coin(pos: Vector2, value: int) -> void:
	var c = PickupScript.new()
	c.world = self
	c.kind = "coin"
	c.value = maxi(1, value)
	c.position = pos
	c.vel = Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized() * randf_range(60, 160)
	floor_objs.add_child(c)


func open_chest() -> void:
	var coins_won := 150 + depth * 50 + rng.randi_range(0, 100)
	var skin_txt := ""
	if rng.randf() < 0.3:
		var mine: Array = []
		var any: Array = []
		for cls in HeroDB.CLASSES:
			var list := HeroDB.skins(cls)
			for i in list.size():
				if not GameData.has_skin(cls, i):
					any.append([cls, i])
					if cls == GameData.current_class:
						mine.append([cls, i])
		var pool := mine if not mine.is_empty() and rng.randf() < 0.7 else any
		if not pool.is_empty():
			var pick: Array = pool[rng.randi() % pool.size()]
			GameData.unlock_skin(pick[0], pick[1])
			skin_txt = "НОВЫЙ СКИН: «%s» (%s)" % [HeroDB.skins(pick[0])[pick[1]]["name"], HeroDB.NAMES[pick[0]]]
	add_coins(coins_won)
	chest_info = skin_txt
	GameData.save_game()
	spawn_fx("ring", player.global_position, Color(1, 0.85, 0.3), {"radius": 120.0})
	hud.show_chest(coins_won, skin_txt)


# ---------------------------------------------------------------- эффекты

func spawn_fx(kind: String, pos: Vector2, col: Color, params: Dictionary = {}) -> void:
	var f = FxScript.new()
	f.setup(kind, col, params)
	f.position = pos
	fx_layer.add_child(f)


func spawn_text(pos: Vector2, text: String, col: Color, size: int = 20) -> void:
	spawn_fx("text", pos, col, {"text": text, "size": size})


func spawn_projectile(team: int, pos: Vector2, dir: Vector2, dmg: float, col: Color, speed: float = 330.0) -> void:
	var p = ProjectileScript.new()
	p.world = self
	p.team = team
	p.vel = dir * speed
	p.dmg = dmg
	p.col = col
	p.position = pos
	fx_layer.add_child(p)


func shake(a: float) -> void:
	shake_amt = maxf(shake_amt, a)


func add_coins(n: int) -> void:
	maze_coins += n
	GameData.coins += n


# ---------------------------------------------------------------- цикл

func _process(delta: float) -> void:
	if player == null:
		return
	shake_amt = maxf(0.0, shake_amt - 30.0 * delta)
	camera.position = player.position
	camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake_amt
	var vs := get_viewport().get_visible_rect().size
	var sp: Vector2 = player.get_global_transform_with_canvas().origin
	fog_mat.set_shader_parameter("center", sp + Vector2(0, -24))
	fog_mat.set_shader_parameter("res", vs)
	fog_mat.set_shader_parameter("radius", player.vision() * camera.zoom.x)
	overlay_mat.set_shader_parameter("res", vs)
	overlay_mat.set_shader_parameter("cam", camera.get_screen_center_position())
	exit_msg_t -= delta
	if not finished and player.alive and player.global_position.distance_to(exit_pos) < 50.0:
		if boss != null and is_instance_valid(boss) and boss.alive:
			if exit_msg_t <= 0.0:
				exit_msg_t = 2.5
				hud.show_message("Выход запечатан! Победи босса: %s" % theme["boss"]["name"], 2.0)
		else:
			_finish_win()


func _finish_win() -> void:
	finished = true
	GameData.best_depth = maxi(GameData.best_depth, depth)
	GameData.save_game()
	run_finished.emit("win", {"coins": maze_coins, "kills": kills, "depth": depth, "theme": theme["name"]})


func player_died() -> void:
	if finished:
		return
	finished = true
	GameData.save_game()
	await get_tree().create_timer(1.5).timeout
	run_finished.emit("dead", {"coins": maze_coins, "kills": kills, "depth": depth, "theme": theme["name"]})


func quit_run() -> void:
	finished = true
	GameData.save_game()
	run_finished.emit("quit", {})

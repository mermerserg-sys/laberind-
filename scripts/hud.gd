extends CanvasLayer
## Интерфейс во время забега

var world
var root: Control
var hp_bar
var mana_bar
var name_lbl: Label
var coins_lbl: Label
var maze_lbl: Label
var info_lbl: Label
var msg_lbl: Label
var msg_t := 0.0
var boss_box: VBoxContainer
var boss_bar
var boss_lbl: Label
var pause_panel: Control
var chest_panel: Control
var chest_lbl: Label
var chest_t := 0.0
var joystick


class Bar extends Control:
	var value := 1.0
	var col := Color.RED
	var text := ""

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0, 0, 0, 0.6))
		var w := (size.x - 4.0) * clampf(value, 0.0, 1.0)
		draw_rect(Rect2(Vector2(2, 2), Vector2(w, size.y - 4.0)), col)
		draw_rect(Rect2(Vector2(2, 2), Vector2(w, (size.y - 4.0) * 0.4)), Color(1, 1, 1, 0.22))
		draw_rect(r, Color(1, 1, 1, 0.85), false, 2.0)
		if text != "":
			var f := ThemeDB.fallback_font
			var p := Vector2(8, size.y * 0.5 + 6)
			draw_string_outline(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, size.x - 16, 16, 5, Color.BLACK)
			draw_string(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, size.x - 16, 16, Color.WHITE)


class AbilityButton extends Control:
	var hud
	var idx := 0
	var ab: Dictionary = {}
	var btn_size := 84.0
	var held := false
	var touch_idx := -1

	func _ready() -> void:
		custom_minimum_size = Vector2(btn_size, btn_size)
		size_flags_vertical = Control.SIZE_SHRINK_END
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _gui_input(e: InputEvent) -> void:
		if GameData.is_touch():
			if e is InputEventScreenTouch:
				if e.pressed:
					touch_idx = e.index
					held = true
					hud.world.player.use_ability(idx)
				elif e.index == touch_idx:
					held = false
					touch_idx = -1
				accept_event()
		elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			held = e.pressed
			if e.pressed:
				hud.world.player.use_ability(idx)
			accept_event()

	func _process(_d: float) -> void:
		# удержание кнопки атаки = непрерывная атака
		var p = hud.world.player
		if held and idx == 0 and p != null and p.cls != "necro" and not get_tree().paused:
			p.use_ability(0)
		queue_redraw()

	func _draw() -> void:
		var p = hud.world.player
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5 - 4.0
		var locked: bool = p.lvl < int(ab["unlock"])
		var cdv: float = p.cds[ab["id"]]
		var frac := clampf(cdv / float(ab["cd"]), 0.0, 1.0)
		var base := Color(0.45, 0.15, 0.6)
		match p.cls:
			"assassin":
				base = Color(0.55, 0.08, 0.15)
			"tank":
				base = Color(0.3, 0.5, 0.12)
		var active := false
		match ab["id"]:
			"portal":
				active = p.portal_active
			"consume":
				active = p.select_mode
			"camo":
				active = p.camo_time > 0.0
			"guard":
				active = p.invuln > 0.0
		draw_circle(c + Vector2(0, 3), r + 3.0, Color(0, 0, 0, 0.45))
		draw_circle(c, r + 3.0, Color(1, 0.75, 0.95) if active else Color(1, 1, 1, 0.9))
		draw_circle(c, r, base)
		draw_circle(c + Vector2(-r * 0.25, -r * 0.3), r * 0.55, Color(1, 1, 1, 0.08))
		Art.draw_icon(self, ab["id"], c, r * 0.62, Color(1, 0.92, 0.95) if p.cls != "tank" else Color("f0b429"))
		if frac > 0.0 and not locked:
			var pts := PackedVector2Array([c])
			var n := 32
			for i in n + 1:
				var a := -PI * 0.5 + TAU * frac * float(i) / float(n)
				pts.append(c + Vector2(cos(a), sin(a)) * r)
			if pts.size() >= 3:
				draw_colored_polygon(pts, Color(0, 0, 0, 0.6))
			var f := ThemeDB.fallback_font
			draw_string_outline(f, c + Vector2(-30, 8), "%.1f" % cdv if cdv < 10.0 else str(int(cdv)), HORIZONTAL_ALIGNMENT_CENTER, 60, 22, 5, Color.BLACK)
			draw_string(f, c + Vector2(-30, 8), "%.1f" % cdv if cdv < 10.0 else str(int(cdv)), HORIZONTAL_ALIGNMENT_CENTER, 60, 22, Color.WHITE)
		if locked:
			draw_circle(c, r, Color(0, 0, 0, 0.65))
			var f := ThemeDB.fallback_font
			draw_string_outline(f, c + Vector2(-40, 8), "Ур.%d" % int(ab["unlock"]), HORIZONTAL_ALIGNMENT_CENTER, 80, 20, 5, Color.BLACK)
			draw_string(f, c + Vector2(-40, 8), "Ур.%d" % int(ab["unlock"]), HORIZONTAL_ALIGNMENT_CENTER, 80, 20, Color(1, 0.8, 0.4))
		if ab["mana"] > 0:
			var f := ThemeDB.fallback_font
			draw_string_outline(f, Vector2(0, size.y - 2), str(ab["mana"]), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 2, 14, 4, Color.BLACK)
			draw_string(f, Vector2(0, size.y - 2), str(ab["mana"]), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 2, 14, Color(0.5, 0.75, 1.0))
		if not GameData.is_touch():
			var fk := ThemeDB.fallback_font
			draw_circle(Vector2(12, 12), 11.0, Color(0, 0, 0, 0.75))
			draw_string(fk, Vector2(1, 18), str(idx + 1), HORIZONTAL_ALIGNMENT_CENTER, 22, 15, Color.WHITE)


class Joystick extends Control:
	var hud
	var touch_idx := -1
	var knob := Vector2.ZERO
	var rad := 95.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventScreenTouch:
			if e.pressed and touch_idx == -1:
				touch_idx = e.index
				_upd(e.position)
			elif not e.pressed and e.index == touch_idx:
				touch_idx = -1
				knob = Vector2.ZERO
				hud.world.player.joystick_vec = Vector2.ZERO
			accept_event()
		elif e is InputEventScreenDrag and e.index == touch_idx:
			_upd(e.position)
			accept_event()

	func _upd(p: Vector2) -> void:
		var v := p - size * 0.5
		if v.length() > rad:
			v = v.normalized() * rad
		knob = v
		hud.world.player.joystick_vec = v / rad
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		draw_circle(c, rad + 10.0, Color(1, 1, 1, 0.12))
		draw_arc(c, rad + 10.0, 0, TAU, 40, Color(1, 0.7, 0.95, 0.6), 3.0)
		draw_circle(c + knob, 44.0, Color(1, 0.6, 0.9, 0.55))
		draw_arc(c + knob, 44.0, 0, TAU, 30, Color(1, 1, 1, 0.8), 3.0)


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiTheme.make()
	add_child(root)
	var p = world.player

	# слева сверху: имя, HP, мана
	var panel := PanelContainer.new()
	panel.position = Vector2(12, 12)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)
	name_lbl = UiTheme.label("", 20)
	vb.add_child(name_lbl)
	hp_bar = Bar.new()
	hp_bar.custom_minimum_size = Vector2(280, 26)
	hp_bar.col = Color(0.92, 0.2, 0.35)
	vb.add_child(hp_bar)
	if p.cls == "necro":
		mana_bar = Bar.new()
		mana_bar.custom_minimum_size = Vector2(280, 20)
		mana_bar.col = Color(0.25, 0.45, 1.0)
		vb.add_child(mana_bar)
	info_lbl = UiTheme.label("", 16, Color(1, 0.85, 0.95))
	vb.add_child(info_lbl)

	# справа сверху: монеты, лабиринт, пауза
	var tr := VBoxContainer.new()
	tr.anchor_left = 1.0
	tr.anchor_right = 1.0
	tr.offset_left = -420
	tr.offset_right = -84
	tr.offset_top = 12
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tr)
	coins_lbl = UiTheme.label("", 26, Color("ffd34d"))
	coins_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tr.add_child(coins_lbl)
	maze_lbl = UiTheme.label("", 18)
	maze_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tr.add_child(maze_lbl)
	var touch := GameData.is_touch()
	var pb := UiTheme.button("II", _toggle_pause)
	pb.anchor_left = 1.0
	pb.anchor_right = 1.0
	pb.offset_left = -96 if touch else -72
	pb.offset_right = -12
	pb.offset_top = 12
	pb.offset_bottom = 96 if touch else 64
	if touch:
		pb.add_theme_font_size_override("font_size", 34)
		tr.offset_right = -108
	root.add_child(pb)

	# босс
	boss_box = VBoxContainer.new()
	boss_box.anchor_left = 0.5
	boss_box.anchor_right = 0.5
	boss_box.offset_left = -260
	boss_box.offset_right = 260
	boss_box.offset_top = 86
	boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_box.visible = false
	root.add_child(boss_box)
	boss_lbl = UiTheme.label("", 22, Color(1, 0.7, 0.75))
	boss_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_box.add_child(boss_lbl)
	boss_bar = Bar.new()
	boss_bar.custom_minimum_size = Vector2(520, 22)
	boss_bar.col = Color(0.75, 0.05, 0.2)
	boss_box.add_child(boss_bar)

	# сообщения
	msg_lbl = UiTheme.label("", 28)
	msg_lbl.anchor_left = 0.0
	msg_lbl.anchor_right = 1.0
	msg_lbl.anchor_top = 0.24
	msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg_lbl.add_theme_constant_override("outline_size", 8)
	msg_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(msg_lbl)

	# кнопки способностей (на телефоне — крупные, атака самая большая и в углу)
	var n: int = p.abilities.size()
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14 if touch else 10)
	hb.alignment = BoxContainer.ALIGNMENT_END
	hb.anchor_left = 1.0
	hb.anchor_right = 1.0
	hb.anchor_top = 1.0
	hb.anchor_bottom = 1.0
	hb.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hb.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hb.offset_right = -24 if touch else -16
	hb.offset_bottom = -24 if touch else -16
	root.add_child(hb)
	var order: Array = []
	for i in n:
		order.append(i)
	if touch:
		order.remove_at(0)
		order.append(0)
	for i in order:
		var b := AbilityButton.new()
		b.hud = self
		b.idx = i
		b.ab = p.abilities[i]
		if touch:
			b.btn_size = 150.0 if i == 0 else 112.0
		hb.add_child(b)

	# подсказка по управлению / джойстик
	if touch:
		joystick = Joystick.new()
		joystick.hud = self
		joystick.anchor_top = 1.0
		joystick.anchor_bottom = 1.0
		joystick.offset_left = 30
		joystick.offset_right = 330
		joystick.offset_top = -330
		joystick.offset_bottom = -30
		root.add_child(joystick)
	else:
		var hint := UiTheme.label("WASD/стрелки — движение   1-5 (J K L U I) — способности   Esc — пауза", 15, Color(1, 1, 1, 0.7))
		hint.anchor_top = 1.0
		hint.anchor_bottom = 1.0
		hint.offset_left = 16
		hint.offset_top = -36
		root.add_child(hint)

	_build_pause()
	_build_chest()


func _build_pause() -> void:
	pause_panel = Control.new()
	pause_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_panel.visible = false
	root.add_child(pause_panel)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_panel.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_panel.add_child(cc)
	var pc := PanelContainer.new()
	cc.add_child(pc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	pc.add_child(vb)
	var t := UiTheme.label("ПАУЗА", 40, Color(1, 0.6, 0.9))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	vb.add_child(UiTheme.button("Продолжить", _toggle_pause, 320))
	vb.add_child(UiTheme.button("Выйти в меню", _quit, 320))


func _build_chest() -> void:
	chest_panel = PanelContainer.new()
	chest_panel.anchor_left = 0.5
	chest_panel.anchor_right = 0.5
	chest_panel.anchor_top = 0.5
	chest_panel.anchor_bottom = 0.5
	chest_panel.offset_left = -260
	chest_panel.offset_right = 260
	chest_panel.offset_top = 60
	chest_panel.visible = false
	chest_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(chest_panel)
	chest_lbl = UiTheme.label("", 24)
	chest_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chest_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chest_panel.add_child(chest_lbl)


func _notification(what: int) -> void:
	# кнопка «Назад» на Android ставит игру на паузу
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and world != null and not world.finished:
		if world.player != null and world.player.select_mode:
			world.player.cancel_select()
		elif not get_tree().paused:
			_toggle_pause()


func show_message(text: String, dur: float = 2.0) -> void:
	if msg_lbl == null:
		return
	msg_lbl.text = text
	msg_t = dur


func show_chest(coins: int, skin_txt: String) -> void:
	var s := "СУНДУК БОССА!\n+%d монет" % coins
	if skin_txt != "":
		s += "\n" + skin_txt
	else:
		s += "\n(скин не выпал — повезёт в следующий раз)"
	chest_lbl.text = s
	chest_panel.visible = true
	chest_t = 5.0


func _toggle_pause() -> void:
	if world.finished:
		return
	pause_panel.visible = not pause_panel.visible
	get_tree().paused = pause_panel.visible


func _quit() -> void:
	get_tree().paused = false
	world.quit_run()


func _process(delta: float) -> void:
	var p = world.player
	if p == null:
		return
	if Input.is_action_just_pressed("cancel"):
		if p.select_mode:
			p.cancel_select()
		else:
			_toggle_pause()
	if get_tree().paused:
		return
	name_lbl.text = "%s · Ур. %d" % [HeroDB.NAMES[p.cls], p.lvl]
	hp_bar.value = p.hp / p.max_hp
	hp_bar.text = "HP %d / %d" % [int(p.hp), int(p.max_hp)]
	hp_bar.queue_redraw()
	if mana_bar != null:
		mana_bar.value = p.mana / maxf(1.0, p.max_mana)
		mana_bar.text = "Мана %d / %d" % [int(p.mana), int(p.max_mana)]
		mana_bar.queue_redraw()
	var info := ""
	match p.cls:
		"necro":
			info = "Души: %d   Тени: %d   Аура: +%d%%" % [p.souls.size(), p._count_shadows(), HeroDB.aura_pct(p.lvl)]
		"tank":
			info = "Сила: +%d%%   Защита: %d" % [p.power_stacks * 15, int(p.st["def"])]
		"assassin":
			info = "Урон: %d   Лечение только от убийств" % int(p.st["dmg"])
			if p.is_hidden():
				info = "КАМУФЛЯЖ: %.1f c" % p.camo_time
	info_lbl.text = info
	coins_lbl.text = "Монеты: %d" % GameData.coins
	maze_lbl.text = "Лабиринт %d · %s\nУбито: %d" % [world.depth, world.theme["name"], world.kills]
	var b = world.boss
	if b != null and is_instance_valid(b) and b.alive and b.global_position.distance_to(p.global_position) < 700.0:
		boss_box.visible = true
		boss_lbl.text = "БОСС: " + str(b.info["name"])
		boss_bar.value = b.hp / b.max_hp
		boss_bar.text = "%d / %d" % [int(b.hp), int(b.max_hp)]
		boss_bar.queue_redraw()
	else:
		boss_box.visible = false
	if msg_t > 0.0:
		msg_t -= delta
		msg_lbl.modulate.a = clampf(msg_t * 2.0, 0.0, 1.0)
	else:
		msg_lbl.text = ""
	if chest_t > 0.0:
		chest_t -= delta
		chest_panel.modulate.a = clampf(chest_t, 0.0, 1.0)
		if chest_t <= 0.0:
			chest_panel.visible = false

extends Node
## Главный узел: меню, выбор класса, база (прокачка/скины/смена класса), запуск лабиринтов.

const WorldScript = preload("res://scripts/world.gd")

var ui_layer: CanvasLayer
var ui: Control = null
var world = null
var run_depth := 1
var run_coins := 0


func _ready() -> void:
	randomize()
	get_tree().set_quit_on_go_back(false)
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 20
	add_child(ui_layer)
	var args := OS.get_cmdline_user_args()
	if args.has("--test-run"):
		if GameData.current_class == "":
			GameData.current_class = "assassin"
		_start_world()
		return
	show_main_menu()


func _notification(what: int) -> void:
	# кнопка «Назад» на Android в меню: на главный экран, с главного — выход
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and world == null and ui != null:
		if ui.has_meta("main_menu"):
			get_tree().quit()
		else:
			show_main_menu()


func _new_screen(with_bg: bool = true) -> Control:
	if ui != null:
		ui.queue_free()
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.theme = UiTheme.make()
	ui_layer.add_child(ui)
	if with_bg:
		var bg := MenuBg.new()
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		ui.add_child(bg)
	return ui


func _center(parent: Control) -> CenterContainer:
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(cc)
	return cc


func _preview(cls: String, w: float, h: float, skin_idx: int = -1) -> HeroPreview:
	var hp := HeroPreview.new()
	hp.cls = cls
	hp.lvl = GameData.get_level(cls)
	if skin_idx < 0:
		hp.pal = GameData.current_skin_pal(cls)
	else:
		hp.pal = HeroDB.skins(cls)[skin_idx]["pal"]
	hp.custom_minimum_size = Vector2(w, h)
	return hp


# ---------------------------------------------------------------- главное меню

func show_main_menu() -> void:
	var s := _new_screen()
	s.set_meta("main_menu", true)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	_center(s).add_child(vb)
	var title := UiTheme.label("ЛАБИРИНТ ТЕНЕЙ", 72, Color(1, 0.55, 0.88))
	title.add_theme_constant_override("outline_size", 14)
	title.add_theme_color_override("font_outline_color", Color(0.2, 0.0, 0.3))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var sub := UiTheme.label("аниме-рогалик · 5 лабиринтов · 3 класса · боссы и скины", 20, Color(0.85, 0.8, 1.0))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	var heroes := HBoxContainer.new()
	heroes.alignment = BoxContainer.ALIGNMENT_CENTER
	for c in HeroDB.CLASSES:
		heroes.add_child(_preview(c, 190, 210))
	vb.add_child(heroes)
	var bb := VBoxContainer.new()
	bb.alignment = BoxContainer.ALIGNMENT_CENTER
	bb.add_theme_constant_override("separation", 10)
	var cc := CenterContainer.new()
	cc.add_child(bb)
	vb.add_child(cc)
	bb.add_child(UiTheme.button("ИГРАТЬ", _on_play, 340))
	if GameData.best_depth > 0:
		var rec := UiTheme.label("Рекорд: лабиринт %d" % GameData.best_depth, 18, Color("ffd34d"))
		rec.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bb.add_child(rec)
	if OS.get_name() != "Web" and OS.get_name() != "iOS":
		bb.add_child(UiTheme.button("Выход", func(): get_tree().quit(), 340))


func _on_play() -> void:
	if GameData.current_class == "":
		show_class_select(true)
	else:
		show_hub()


# ---------------------------------------------------------------- выбор класса

func show_class_select(first: bool) -> void:
	var s := _new_screen()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	_center(s).add_child(vb)
	var title := UiTheme.label("ВЫБЕРИ КЛАСС" if first else "СМЕНИТЬ КЛАСС", 46, Color(1, 0.6, 0.9))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	if not first:
		var note := UiTheme.label("Уровни каждого класса сохраняются отдельно", 18, Color(0.85, 0.8, 1.0))
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(note)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	vb.add_child(hb)
	for c in HeroDB.CLASSES:
		var card := PanelContainer.new()
		hb.add_child(card)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)
		cv.add_child(_preview(c, 300, 210))
		var nl := UiTheme.label(HeroDB.NAMES[c], 30, Color(1, 0.75, 0.9))
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(nl)
		var lv := GameData.get_level(c)
		var st := HeroDB.stats(c, lv)
		var stl := UiTheme.label("Ур. %d · HP %d · Защ. %d · Урон %s" % [lv, int(st["hp"]), int(st["def"]), str(int(st["dmg"])) if st["dmg"] > 0 else "тени"], 16, Color("ffd34d"))
		stl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(stl)
		var d := UiTheme.label(HeroDB.DESCS[c], 16)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(300, 112)
		cv.add_child(d)
		var is_cur: bool = c == GameData.current_class
		var b := UiTheme.button("Текущий" if is_cur else "Выбрать", _pick_class.bind(c))
		b.disabled = is_cur
		cv.add_child(b)
	if not first:
		var back := UiTheme.button("Назад", show_hub, 240)
		var bc := CenterContainer.new()
		bc.add_child(back)
		vb.add_child(bc)


func _pick_class(c: String) -> void:
	GameData.current_class = c
	GameData.save_game()
	show_hub()


# ---------------------------------------------------------------- база

func show_hub() -> void:
	var s := _new_screen()
	var cls := GameData.current_class
	var lvl := GameData.get_level()
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 24)
	_center(s).add_child(hb)

	# левая колонка: герой
	var lp := PanelContainer.new()
	hb.add_child(lp)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	lp.add_child(lv)
	var nm := UiTheme.label("%s · Уровень %d / %d" % [HeroDB.NAMES[cls], lvl, HeroDB.MAX_LEVEL], 28, Color(1, 0.7, 0.9))
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lv.add_child(nm)
	lv.add_child(_preview(cls, 380, 330))
	var skin_name: String = HeroDB.skins(cls)[int(GameData.selected_skin[cls])]["name"]
	var sl := UiTheme.label("Скин: " + skin_name, 18, Color(0.85, 0.8, 1.0))
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lv.add_child(sl)
	if cls == "necro":
		var al := UiTheme.label("Аура: +%d%% к теням" % HeroDB.aura_pct(lvl), 18, HeroDB.aura_color(lvl).lightened(0.3))
		al.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lv.add_child(al)

	# правая колонка: действия и характеристики
	var rp := PanelContainer.new()
	hb.add_child(rp)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	rv.custom_minimum_size = Vector2(500, 0)
	rp.add_child(rv)
	var coins := UiTheme.label("Монеты: %d" % GameData.coins, 30, Color("ffd34d"))
	rv.add_child(coins)
	rv.add_child(UiTheme.button("В ЛАБИРИНТ!", _start_run))
	var up_txt := "Максимальный уровень!"
	if lvl < HeroDB.MAX_LEVEL:
		up_txt = "Прокачать: ур. %d → %d  (%d монет)" % [lvl, lvl + 1, GameData.upgrade_cost(lvl)]
	var ub := UiTheme.button(up_txt, _upgrade)
	ub.disabled = not GameData.can_upgrade()
	rv.add_child(ub)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	rv.add_child(row)
	var sb := UiTheme.button("Скины", show_skins)
	sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sb)
	var cb := UiTheme.button("Сменить класс", show_class_select.bind(false))
	cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(cb)
	var mb := UiTheme.button("Меню", show_main_menu)
	row.add_child(mb)

	var st := HeroDB.stats(cls, lvl)
	var nx := HeroDB.stats(cls, mini(lvl + 1, HeroDB.MAX_LEVEL))
	var stats_txt := "HP: %d → %d    Защита: %d → %d" % [int(st["hp"]), int(nx["hp"]), int(st["def"]), int(nx["def"])]
	if cls == "necro":
		stats_txt += "\nМана: %d → %d    Тень: %d урона" % [int(st["mana"]), int(nx["mana"]), int(st["shadow_dmg"])]
	else:
		stats_txt += "\nУрон: %d → %d" % [int(st["dmg"]), int(nx["dmg"])]
	stats_txt += "    Обзор: %d" % int(st["vision"])
	rv.add_child(UiTheme.label(stats_txt, 17, Color(0.8, 1.0, 0.85)))
	rv.add_child(UiTheme.label("Способности:", 20, Color(1, 0.7, 0.9)))
	for i in HeroDB.abilities(cls).size():
		var a: Dictionary = HeroDB.abilities(cls)[i]
		var open: bool = lvl >= int(a["unlock"])
		var line := "%d. %s — %s" % [i + 1, a["name"], a["desc"]]
		if not open:
			line = "%d. [ур. %d] %s — %s" % [i + 1, a["unlock"], a["name"], a["desc"]]
		var l := UiTheme.label(line, 15, Color.WHITE if open else Color(0.6, 0.6, 0.7))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(500, 0)
		rv.add_child(l)


func _upgrade() -> void:
	if GameData.try_upgrade():
		show_hub()


func show_skins() -> void:
	var s := _new_screen()
	var cls := GameData.current_class
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	_center(s).add_child(vb)
	var title := UiTheme.label("СКИНЫ: " + HeroDB.NAMES[cls], 42, Color(1, 0.6, 0.9))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var note := UiTheme.label("Новые скины выпадают из сундука босса (с небольшим шансом)", 18, Color(0.85, 0.8, 1.0))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(note)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	vb.add_child(hb)
	var list := HeroDB.skins(cls)
	for i in list.size():
		var card := PanelContainer.new()
		hb.add_child(card)
		var cv := VBoxContainer.new()
		card.add_child(cv)
		var owned := GameData.has_skin(cls, i)
		var pv := _preview(cls, 220, 220, i)
		pv.locked = not owned
		cv.add_child(pv)
		var nl := UiTheme.label(list[i]["name"], 20)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(nl)
		var sel: bool = int(GameData.selected_skin[cls]) == i
		var txt := "Выбран" if sel else ("Выбрать" if owned else "Из сундука")
		var b := UiTheme.button(txt, _select_skin.bind(i))
		b.disabled = sel or not owned
		cv.add_child(b)
	var bc := CenterContainer.new()
	bc.add_child(UiTheme.button("Назад", show_hub, 240))
	vb.add_child(bc)


func _select_skin(i: int) -> void:
	GameData.selected_skin[GameData.current_class] = i
	GameData.save_game()
	show_skins()


# ---------------------------------------------------------------- забег

func _start_run() -> void:
	run_depth = 1
	run_coins = 0
	_start_world()


func _start_world() -> void:
	if ui != null:
		ui.queue_free()
		ui = null
	get_tree().paused = false
	world = WorldScript.new()
	world.depth = run_depth
	add_child(world)
	world.run_finished.connect(_on_run_finished)


func _end_world() -> void:
	get_tree().paused = false
	if world != null:
		world.queue_free()
		world = null


func _on_run_finished(result: String, info: Dictionary) -> void:
	if result == "quit":
		_end_world()
		show_hub()
		return
	world.process_mode = Node.PROCESS_MODE_DISABLED
	if world.hud != null:
		world.hud.visible = false
	run_coins += int(info.get("coins", 0))
	var s := _new_screen(false)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.0, 0.08, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	s.add_child(dim)
	var pc := PanelContainer.new()
	_center(s).add_child(pc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	vb.custom_minimum_size = Vector2(480, 0)
	pc.add_child(vb)
	var win := result == "win"
	var t := UiTheme.label("ЛАБИРИНТ %d ПРОЙДЕН!" % info["depth"] if win else "ТЫ ПАЛ...", 40, Color(0.6, 1.0, 0.7) if win else Color(1, 0.35, 0.45))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var body := "%s\nМонет за лабиринт: %d\nУбито монстров: %d\nМонет за весь забег: %d" % [info["theme"], info["coins"], info["kills"], run_coins]
	if not win:
		body += "\nДошёл до лабиринта %d (монеты сохранены)" % info["depth"]
	var bl := UiTheme.label(body, 20)
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(bl)
	if win:
		var nb := UiTheme.button("Следующий лабиринт (%d)" % (run_depth + 1), _next_maze)
		vb.add_child(nb)
		var hint := UiTheme.label("Дальше — сильнее монстры и больше монет", 15, Color(0.85, 0.8, 1.0))
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(hint)
	vb.add_child(UiTheme.button("На базу (прокачка, скины)", _back_to_hub))


func _next_maze() -> void:
	_end_world()
	run_depth += 1
	_start_world()


func _back_to_hub() -> void:
	_end_world()
	show_hub()

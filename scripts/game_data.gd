extends Node
## Глобальные данные игрока: монеты, класс, уровни, скины. Сохраняются в user://save.json

const SAVE_PATH := "user://save.json"

var coins: int = 0
var current_class: String = ""
var levels := {"assassin": 1, "necro": 1, "tank": 1}
var owned_skins := {"assassin": [0], "necro": [0], "tank": [0]}
var selected_skin := {"assassin": 0, "necro": 0, "tank": 0}
var best_depth: int = 0
var total_kills: int = 0


func _ready() -> void:
	_setup_input()
	load_game()


func _add_key(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


func _setup_input() -> void:
	_add_key("move_up", [KEY_W, KEY_UP])
	_add_key("move_down", [KEY_S, KEY_DOWN])
	_add_key("move_left", [KEY_A, KEY_LEFT])
	_add_key("move_right", [KEY_D, KEY_RIGHT])
	_add_key("ab1", [KEY_1, KEY_J])
	_add_key("ab2", [KEY_2, KEY_K])
	_add_key("ab3", [KEY_3, KEY_L])
	_add_key("ab4", [KEY_4, KEY_U])
	_add_key("ab5", [KEY_5, KEY_I])
	_add_key("confirm", [KEY_SPACE, KEY_ENTER])
	_add_key("cancel", [KEY_ESCAPE, KEY_P])


## Сенсорный интерфейс: на телефоне/планшете, или принудительно флагом --touch-ui
func is_touch() -> bool:
	return DisplayServer.is_touchscreen_available() or OS.get_cmdline_user_args().has("--touch-ui")


func get_level(cls: String = "") -> int:
	if cls == "":
		cls = current_class
	return int(levels.get(cls, 1))


func upgrade_cost(lvl: int) -> int:
	return int(100.0 * pow(1.45, lvl - 1))


func can_upgrade() -> bool:
	var l := get_level()
	return l < HeroDB.MAX_LEVEL and coins >= upgrade_cost(l)


func try_upgrade() -> bool:
	if not can_upgrade():
		return false
	var l := get_level()
	coins -= upgrade_cost(l)
	levels[current_class] = l + 1
	save_game()
	return true


func has_skin(cls: String, idx: int) -> bool:
	return owned_skins[cls].has(idx)


func unlock_skin(cls: String, idx: int) -> void:
	if not has_skin(cls, idx):
		owned_skins[cls].append(idx)
	save_game()


func current_skin_pal(cls: String = "") -> Dictionary:
	if cls == "":
		cls = current_class
	var list := HeroDB.skins(cls)
	var i: int = clampi(int(selected_skin.get(cls, 0)), 0, list.size() - 1)
	return list[i]["pal"]


func save_game() -> void:
	var d := {
		"coins": coins,
		"class": current_class,
		"levels": levels,
		"owned_skins": owned_skins,
		"selected_skin": selected_skin,
		"best_depth": best_depth,
		"total_kills": total_kills,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
		return
	coins = int(d.get("coins", 0))
	current_class = str(d.get("class", ""))
	if not HeroDB.CLASSES.has(current_class):
		current_class = ""
	best_depth = int(d.get("best_depth", 0))
	total_kills = int(d.get("total_kills", 0))
	for c in HeroDB.CLASSES:
		if d.has("levels") and d["levels"].has(c):
			levels[c] = clampi(int(d["levels"][c]), 1, HeroDB.MAX_LEVEL)
		if d.has("owned_skins") and d["owned_skins"].has(c):
			var arr: Array = []
			for v in d["owned_skins"][c]:
				arr.append(int(v))
			if not arr.has(0):
				arr.append(0)
			owned_skins[c] = arr
		if d.has("selected_skin") and d["selected_skin"].has(c):
			var s := int(d["selected_skin"][c])
			selected_skin[c] = s if owned_skins[c].has(s) else 0


func reset_progress() -> void:
	coins = 0
	current_class = ""
	levels = {"assassin": 1, "necro": 1, "tank": 1}
	owned_skins = {"assassin": [0], "necro": [0], "tank": [0]}
	selected_skin = {"assassin": 0, "necro": 0, "tank": 0}
	best_depth = 0
	total_kills = 0
	save_game()

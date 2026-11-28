class_name HeroDB
extends RefCounted
## Данные классов: характеристики по уровням, способности, ауры, скины.

const CLASSES := ["assassin", "necro", "tank"]
const MAX_LEVEL := 13

const NAMES := {"assassin": "Ассасин", "necro": "Некромант", "tank": "Танк"}

const DESCS := {
	"assassin": "Огромный урон, мало HP и защиты. Не регенерирует — лечится только убивая врагов. Видит дальше всех.",
	"necro": "Сам не бьёт — сражается тенями. Убитые враги становятся твоими тенями. Аура усиливает тени.",
	"tank": "Очень много HP и защиты, но мало урона. Медленно восстанавливается и наращивает силу в бою.",
}

# Аура некроманта (по рисунку): 1% 3% 5% 11% 13% — усиление теней
const AURA_LEVELS := [1, 3, 5, 11, 13]
const AURA_PCT := [1, 3, 5, 11, 13]
const AURA_COLORS := [
	Color(1.0, 0.45, 0.1), Color(0.2, 0.35, 1.0), Color(0.05, 0.6, 0.45),
	Color(0.95, 0.1, 0.15), Color(1.0, 0.85, 0.1)]


static func lv(a: float, b: float, lvl: int) -> float:
	return lerpf(a, b, float(clampi(lvl, 1, MAX_LEVEL) - 1) / float(MAX_LEVEL - 1))


static func stats(cls: String, lvl: int) -> Dictionary:
	match cls:
		"assassin":
			return {"hp": lv(320, 1500, lvl), "def": lv(4, 35, lvl), "dmg": lv(150, 1250, lvl),
				"speed": 270.0, "vision": 340.0, "mana": 0.0, "mana_regen": 0.0,
				"regen": 0.0, "heal_on_kill": 0.12, "range": 100.0}
		"necro":
			return {"hp": lv(320, 1500, lvl), "def": lv(4, 35, lvl), "dmg": 0.0,
				"speed": 225.0, "vision": 255.0, "mana": lv(100, 320, lvl), "mana_regen": lv(9, 24, lvl),
				"regen": 0.006, "heal_on_kill": 0.0, "range": 0.0,
				"shadow_hp": lv(240, 1200, lvl), "shadow_dmg": lv(55, 330, lvl)}
		_:
			return {"hp": lv(1100, 5200, lvl), "def": lv(45, 220, lvl), "dmg": lv(70, 480, lvl),
				"speed": 205.0, "vision": 255.0, "mana": 0.0, "mana_regen": 0.0,
				"regen": 0.012, "heal_on_kill": 0.0, "range": 78.0}


static func abilities(cls: String) -> Array:
	match cls:
		"assassin":
			return [
				{"id": "slash", "name": "Взмах мечом", "unlock": 1, "cd": 0.45, "mana": 0, "desc": "Удар мечом по дуге."},
				{"id": "guard", "name": "Защита", "unlock": 3, "cd": 10.0, "mana": 0, "desc": "Монстры не могут ранить тебя несколько секунд."},
				{"id": "double", "name": "Двойной взмах", "unlock": 6, "cd": 15.0, "mana": 0, "desc": "Круговой удар двумя мечами, x2 урона."},
				{"id": "camo", "name": "Камуфляж", "unlock": 10, "cd": 20.0, "mana": 0, "desc": "Пока стоишь — монстры тебя не видят. Чем выше уровень, тем дольше."},
				{"id": "execute", "name": "Мгновенное убийство", "unlock": 13, "cd": 25.0, "mana": 0, "desc": "Мгновенно убивает ближайшего монстра (боссу — 25% HP)."},
			]
		"necro":
			return [
				{"id": "summon", "name": "Призвать тень", "unlock": 1, "cd": 1.5, "mana": 25, "desc": "Тень последнего убитого врага, а если никого не убил — твоя тень."},
				{"id": "summon3", "name": "Три тени", "unlock": 3, "cd": 10.0, "mana": 50, "desc": "Призывает сразу три тени (в 2 раза больше маны)."},
				{"id": "consume", "name": "Поглотить тень", "unlock": 7, "cd": 10.0, "mana": 0, "desc": "Выбери тень — она исчезнет и вылечит тебя."},
				{"id": "portal", "name": "Портал теней", "unlock": 11, "cd": 4.0, "mana": 0, "desc": "Толпа слабых теней. Ты не двигаешься и не лечишься, мана быстро тает."},
			]
		_:
			return [
				{"id": "punch", "name": "Удар", "unlock": 1, "cd": 0.6, "mana": 0, "desc": "Удар кулаком."},
				{"id": "power", "name": "Повысить силу", "unlock": 3, "cd": 10.0, "mana": 0, "desc": "+15% силы до конца лабиринта (до x10)."},
				{"id": "barrage", "name": "Град кулаков", "unlock": 5, "cd": 15.0, "mana": 0, "desc": "Серия из множества быстрых ударов."},
				{"id": "smash", "name": "Сильный удар", "unlock": 13, "cd": 15.0, "mana": 0, "desc": "Огромный урон по всем вокруг."},
			]


static func aura_index(lvl: int) -> int:
	var idx := 0
	for i in AURA_LEVELS.size():
		if lvl >= AURA_LEVELS[i]:
			idx = i
	return idx


static func aura_pct(lvl: int) -> int:
	return AURA_PCT[aura_index(lvl)]


static func aura_color(lvl: int) -> Color:
	return AURA_COLORS[aura_index(lvl)]


static func skins(cls: String) -> Array:
	match cls:
		"assassin":
			return [
				{"name": "Классика", "pal": {"cloak": Color("1c1c24"), "cloak2": Color("34343f"), "accent": Color("c0182c"), "blade": Color("d01a32"), "eye": Color("ff3344"), "skin": Color("f6e9df")}},
				{"name": "Багровый клинок", "pal": {"cloak": Color("4a0d18"), "cloak2": Color("6e1726"), "accent": Color("15151a"), "blade": Color("ff2a4a"), "eye": Color("ffcc00"), "skin": Color("f6e9df")}},
				{"name": "Снежный призрак", "pal": {"cloak": Color("e8eef7"), "cloak2": Color("b4c2d8"), "accent": Color("4fb3ff"), "blade": Color("8fe3ff"), "eye": Color("2a7fff"), "skin": Color("fff6f0")}},
				{"name": "Золотой ронин", "pal": {"cloak": Color("2b2236"), "cloak2": Color("4a3b60"), "accent": Color("ffcc33"), "blade": Color("ffd84a"), "eye": Color("ffd84a"), "skin": Color("f3dccb")}},
			]
		"necro":
			return [
				{"name": "Классика", "pal": {"skin": Color("c42bd1"), "hair": Color("2a4bd6"), "cloak": Color("5a2318"), "eye": Color("3dfcff"), "orb": Color("9b5cff")}},
				{"name": "Ледяной лич", "pal": {"skin": Color("9fd8ff"), "hair": Color("f4fbff"), "cloak": Color("1d3c66"), "eye": Color("00e5ff"), "orb": Color("aeeeff")}},
				{"name": "Пламя бездны", "pal": {"skin": Color("4a1212"), "hair": Color("ff5a1f"), "cloak": Color("1a0a0a"), "eye": Color("ffae00"), "orb": Color("ff5a1f")}},
				{"name": "Королева ночи", "pal": {"skin": Color("f2d3e8"), "hair": Color("5b1a8a"), "cloak": Color("14102a"), "eye": Color("ff4fd8"), "orb": Color("c86bff")}},
			]
		_:
			return [
				{"name": "Классика", "pal": {"skin": Color("f0b429"), "armor": Color("6cc24a"), "armor2": Color("3f8a2a"), "eye": Color("e0302a")}},
				{"name": "Стальной голем", "pal": {"skin": Color("9aa5b1"), "armor": Color("4b5563"), "armor2": Color("2b3138"), "eye": Color("4fd1ff")}},
				{"name": "Лавовый", "pal": {"skin": Color("4a2a24"), "armor": Color("ff6a00"), "armor2": Color("b83200"), "eye": Color("ffd000")}},
				{"name": "Нефритовый", "pal": {"skin": Color("d9f2e6"), "armor": Color("00a37a"), "armor2": Color("00684d"), "eye": Color("00a37a")}},
			]

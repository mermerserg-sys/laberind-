class_name MazeThemes
extends RefCounted
## 5 видов лабиринтов, у каждого свои 5 монстров и босс.

const LIST := ["normal", "blood", "ocean", "heaven", "plant"]
const ARCH_ORDER := ["grunt", "runner", "shooter", "brute", "bomber"]

const ARCH := {
	"grunt": {"hp": 420.0, "dmg": 32.0, "speed": 115.0, "radius": 18.0, "range": 34.0, "cd": 1.0, "coins": [4, 8]},
	"runner": {"hp": 260.0, "dmg": 20.0, "speed": 195.0, "radius": 15.0, "range": 30.0, "cd": 0.7, "coins": [3, 7]},
	"shooter": {"hp": 300.0, "dmg": 34.0, "speed": 95.0, "radius": 16.0, "range": 260.0, "cd": 1.7, "coins": [5, 9], "ranged": true},
	"brute": {"hp": 1300.0, "dmg": 75.0, "speed": 78.0, "radius": 25.0, "range": 40.0, "cd": 1.8, "coins": [10, 18]},
	"bomber": {"hp": 320.0, "dmg": 140.0, "speed": 150.0, "radius": 15.0, "range": 26.0, "cd": 0.1, "coins": [5, 10], "bomber": true},
	"boss": {"hp": 9000.0, "dmg": 95.0, "speed": 95.0, "radius": 40.0, "range": 60.0, "cd": 1.4, "coins": [0, 0]},
}


static func monster_stats(arch: String, depth: int) -> Dictionary:
	var b: Dictionary = ARCH[arch].duplicate()
	var hm := 1.0 + 0.4 * float(depth - 1)
	var dm := 1.0 + 0.22 * float(depth - 1)
	b["hp"] = float(b["hp"]) * hm
	b["dmg"] = float(b["dmg"]) * dm
	b["speed"] = float(b["speed"]) * (1.0 + minf(0.03 * float(depth - 1), 0.3))
	var cm := 1.0 + 0.15 * float(depth - 1)
	b["coins"] = [int(b["coins"][0] * cm), int(b["coins"][1] * cm)]
	return b


static func get_theme(id: String) -> Dictionary:
	match id:
		"blood":
			return {
				"id": "blood", "name": "Кровавый лабиринт",
				"floor_a": Color("3a0e12"), "floor_b": Color("441219"),
				"wall": Color("7a0a14"), "wall_front": Color("3a0308"), "wall_hi": Color("b01a30"),
				"outline": Color("14000a"), "fog": Color(0.1, 0.0, 0.015, 1.0),
				"ambient": Color(1.0, 0.9, 0.9), "portal": Color("ff3355"), "overlay": 1,
				"monsters": [
					{"name": "Кровавый бес", "body": Color("d1263c"), "accent": Color("ffd0d6"), "eye": Color("ffe14d")},
					{"name": "Багровая гончая", "body": Color("8e0f22"), "accent": Color("ff5a6e"), "eye": Color("ffffff")},
					{"name": "Кровавый глаз", "body": Color("b5122b"), "accent": Color("ff2a4a"), "eye": Color("ff0022")},
					{"name": "Мясной огр", "body": Color("a3434e"), "accent": Color("f2e3d5"), "eye": Color("ffcc00")},
					{"name": "Кровяной пузырь", "body": Color("ff2a4a"), "accent": Color("ffe14d"), "eye": Color("ff7a8a")},
				],
				"boss": {"name": "Кровавая Королева", "body": Color("c0102a"), "accent": Color("ffd34d"), "eye": Color("ffe14d")},
			}
		"ocean":
			return {
				"id": "ocean", "name": "Океанский лабиринт",
				"floor_a": Color("0e3a5c"), "floor_b": Color("114468"),
				"wall": Color("0b5d8c"), "wall_front": Color("053552"), "wall_hi": Color("4ab8ee"),
				"outline": Color("021a2b"), "fog": Color(0.0, 0.05, 0.12, 1.0),
				"ambient": Color(0.9, 1.0, 1.05), "portal": Color("4fe3ff"), "overlay": 2,
				"monsters": [
					{"name": "Краб-воин", "body": Color("ff6b4a"), "accent": Color("ffd2a8"), "eye": Color("1a8cff")},
					{"name": "Акулёнок", "body": Color("6f8fa8"), "accent": Color("e8f4ff"), "eye": Color("00d0ff")},
					{"name": "Медуза-стрелок", "body": Color("c58cff"), "accent": Color("7af0ff"), "eye": Color("ff4fd8")},
					{"name": "Глубинный кракен", "body": Color("5a3a9a"), "accent": Color("ff8ad8"), "eye": Color("ffe14d")},
					{"name": "Иглобрюх", "body": Color("ffd34d"), "accent": Color("ff7a3a"), "eye": Color("1a8cff")},
				],
				"boss": {"name": "Левиафан", "body": Color("12608f"), "accent": Color("7af0ff"), "eye": Color("ffe14d")},
			}
		"heaven":
			return {
				"id": "heaven", "name": "Райский лабиринт",
				"floor_a": Color("fbf3dc"), "floor_b": Color("f4e8c6"),
				"wall": Color("e6efff"), "wall_front": Color("b9c8e6"), "wall_hi": Color("ffffff"),
				"outline": Color("d9a93a"), "fog": Color(1.0, 0.98, 0.92, 0.97),
				"ambient": Color(1.0, 1.0, 1.0), "portal": Color("ffd34d"), "overlay": 3,
				"monsters": [
					{"name": "Падший херувим", "body": Color("ffe0c2"), "accent": Color("ffd34d"), "eye": Color("5aa0ff")},
					{"name": "Небесная лиса", "body": Color("fff2d6"), "accent": Color("ffb347"), "eye": Color("ff6bd6")},
					{"name": "Глаз-ангел", "body": Color("ffffff"), "accent": Color("ffd34d"), "eye": Color("3a8cff")},
					{"name": "Мраморный страж", "body": Color("e3e0da"), "accent": Color("c9a43a"), "eye": Color("3ad1ff")},
					{"name": "Сияющая сфера", "body": Color("fff6b3"), "accent": Color("ffffff"), "eye": Color("ff9f1a")},
				],
				"boss": {"name": "Падший Серафим", "body": Color("f6efe2"), "accent": Color("ffd34d"), "eye": Color("ff3355")},
			}
		"plant":
			return {
				"id": "plant", "name": "Растительный лабиринт",
				"floor_a": Color("2f4a22"), "floor_b": Color("36552a"),
				"wall": Color("1f6b2e"), "wall_front": Color("0f3d18"), "wall_hi": Color("4fb85c"),
				"outline": Color("06200b"), "fog": Color(0.01, 0.07, 0.02, 1.0),
				"ambient": Color(0.95, 1.0, 0.92), "portal": Color("9dff5a"), "overlay": 4,
				"monsters": [
					{"name": "Гриб-забияка", "body": Color("e8463a"), "accent": Color("fff2d6"), "eye": Color("2a2a2a")},
					{"name": "Лиана-змея", "body": Color("4fbf3a"), "accent": Color("c8ff6b"), "eye": Color("ffcc00")},
					{"name": "Плевун-цветок", "body": Color("ff6bd6"), "accent": Color("ffe14d"), "eye": Color("2aa84a")},
					{"name": "Древесный тролль", "body": Color("7a5232"), "accent": Color("5fd04a"), "eye": Color("c8ff6b")},
					{"name": "Взрыв-тыква", "body": Color("ff8a1f"), "accent": Color("4fbf3a"), "eye": Color("ffe14d")},
				],
				"boss": {"name": "Древний Энт", "body": Color("6b4a2a"), "accent": Color("7be04a"), "eye": Color("e6ff4d")},
			}
		_:
			return {
				"id": "normal", "name": "Обычный лабиринт",
				"floor_a": Color("efeee6"), "floor_b": Color("e9e8df"),
				"wall": Color("17181c"), "wall_front": Color("08080a"), "wall_hi": Color("34363e"),
				"outline": Color("000000"), "fog": Color(0.0, 0.0, 0.0, 1.0),
				"ambient": Color(1.0, 1.0, 1.0), "portal": Color("b06bff"), "overlay": 0,
				"monsters": [
					{"name": "Чернильный слизень", "body": Color("2b2b38"), "accent": Color("b06bff"), "eye": Color("ff4fd8")},
					{"name": "Теневой волк", "body": Color("3b3b4f"), "accent": Color("9aa0b8"), "eye": Color("ffe14d")},
					{"name": "Летучий глаз", "body": Color("1f1f2a"), "accent": Color("6b6b8a"), "eye": Color("ff3355")},
					{"name": "Каменный голем", "body": Color("6a6a72"), "accent": Color("3a3a42"), "eye": Color("4fe3ff")},
					{"name": "Клякса-бомба", "body": Color("101018"), "accent": Color("ff7a1f"), "eye": Color("ffffff")},
				],
				"boss": {"name": "Король Клякс", "body": Color("16161e"), "accent": Color("b06bff"), "eye": Color("ff3355")},
			}

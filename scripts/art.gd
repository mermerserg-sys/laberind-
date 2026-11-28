class_name Art
extends RefCounted
## Процедурная рисовка в аниме-стиле: чиби-пропорции, большие глаза с бликами,
## cel-shading (тень + свет), толстый контур. Вид сверху под углом (как в топ-даун играх).
## Начало координат персонажа — точка у ног.

const INK := Color(0.07, 0.05, 0.1)


static func P(a: Array) -> PackedVector2Array:
	return PackedVector2Array(a)


static func ell(c: Vector2, rx: float, ry: float, n: int = 22) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


static func outline(ci: CanvasItem, pts: PackedVector2Array, w: float = 2.0, col: Color = INK) -> void:
	if pts.size() < 2:
		return
	var c := pts.duplicate()
	c.append(pts[0])
	ci.draw_polyline(c, col, w, true)


static func poly(ci: CanvasItem, pts: Array, fill: Color, ow: float = 2.0, oc: Color = INK) -> void:
	var p := PackedVector2Array(pts)
	ci.draw_colored_polygon(p, fill)
	if ow > 0.0:
		outline(ci, p, ow, oc)


static func blob(ci: CanvasItem, c: Vector2, rx: float, ry: float, fill: Color, ow: float = 2.0, oc: Color = INK) -> void:
	var pts := ell(c, rx, ry)
	ci.draw_colored_polygon(pts, fill)
	if ow > 0.0:
		outline(ci, pts, ow, oc)


## Cel-shading: тёмная база, основной цвет со сдвигом к свету, блик, контур
static func cel(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color, ow: float = 2.0, oc: Color = INK) -> void:
	ci.draw_colored_polygon(ell(c, rx, ry), col.darkened(0.3))
	ci.draw_colored_polygon(ell(c + Vector2(-rx * 0.1, -ry * 0.13), rx * 0.86, ry * 0.84), col)
	ci.draw_colored_polygon(ell(c + Vector2(-rx * 0.38, -ry * 0.45), rx * 0.26, ry * 0.15, 12), col.lightened(0.4))
	if ow > 0.0:
		outline(ci, ell(c, rx, ry), ow, oc)


## Аниме-глаз: белок, радужка с градиентом, зрачок, два блика, толстое веко
static func eye(ci: CanvasItem, c: Vector2, s: float, iris: Color, angry: float = 0.0, inner: float = 1.0, skin: Color = Color(0, 0, 0, 0)) -> void:
	ci.draw_colored_polygon(ell(c, s * 0.72, s, 14), Color(1, 1, 1))
	var ic := c + Vector2(inner * s * 0.1, s * 0.12)
	ci.draw_colored_polygon(ell(ic, s * 0.54, s * 0.8, 14), iris.darkened(0.2))
	ci.draw_colored_polygon(ell(ic + Vector2(0, s * 0.25), s * 0.44, s * 0.46, 12), iris.lightened(0.3))
	ci.draw_colored_polygon(ell(ic + Vector2(0, -s * 0.05), s * 0.26, s * 0.42, 12), INK)
	ci.draw_circle(ic + Vector2(-s * 0.2, -s * 0.32), s * 0.21, Color.WHITE)
	ci.draw_circle(ic + Vector2(s * 0.18, s * 0.3), s * 0.1, Color.WHITE)
	var outer := -inner
	var p1 := c + Vector2(outer * s * 0.95, -s * 0.78)
	var p2 := c + Vector2(inner * s * 0.95, -s * 0.78 + angry * s * 0.65)
	if skin.a > 0.0 and angry > 0.0:
		ci.draw_colored_polygon(P([p1 + Vector2(0, -s * 0.6), p2 + Vector2(0, -s * 1.2), p2, p1]), skin)
	ci.draw_line(p1, p2, INK, maxf(1.5, s * 0.38))
	ci.draw_line(p1, p1 + Vector2(outer * s * 0.4, -s * 0.12), INK, maxf(1.0, s * 0.26))


static func shadow(ci: CanvasItem, rx: float = 20.0, ry: float = 7.0) -> void:
	ci.draw_colored_polygon(ell(Vector2.ZERO, rx, ry), Color(0, 0, 0, 0.28))


static func blade(ci: CanvasItem, from: Vector2, to: Vector2, col: Color) -> void:
	var d := (to - from).normalized()
	var n := Vector2(-d.y, d.x)
	var hilt := from + d * 7.0
	ci.draw_line(from - d * 2.0, hilt, INK, 4.0)
	ci.draw_line(hilt - n * 4.0, hilt + n * 4.0, Color("d9b04a"), 3.0)
	poly(ci, [hilt + n * 2.2, to + n * 0.6, to + d * 3.0, to - n * 0.6, hilt - n * 2.2], col, 1.5)
	ci.draw_line(hilt + d * 3.0 + n * 0.6, to - d * 2.0, Color(1, 1, 1, 0.75), 1.0)


# ---------------------------------------------------------------- ГЕРОИ

static func draw_hero(ci: CanvasItem, cls: String, pal: Dictionary, opts: Dictionary = {}) -> void:
	var f: float = opts.get("facing", 1.0)
	var sc: float = opts.get("scale", 1.0)
	var off: Vector2 = opts.get("offset", Vector2.ZERO)
	var t: float = opts.get("t", 0.0)
	var mv: bool = opts.get("moving", false)
	var bob := sin(t * 12.0) * 2.0 if mv else sin(t * 3.0) * 1.0
	ci.draw_set_transform(off, 0.0, Vector2(sc * f, sc))
	match cls:
		"assassin":
			_assassin(ci, pal, t, mv, bob, opts)
		"necro":
			_necro(ci, pal, t, mv, bob, opts)
		_:
			_tank(ci, pal, t, mv, bob, opts)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _assassin(ci: CanvasItem, pal: Dictionary, t: float, mv: bool, bob: float, opts: Dictionary) -> void:
	var atk: float = opts.get("atk", 0.0)
	var leg := sin(t * 14.0) * 4.0 if mv else 0.0
	shadow(ci, 18, 6)
	var cloak: Color = pal["cloak"]
	var cloak2: Color = pal["cloak2"]
	var acc: Color = pal["accent"]
	# задний меч
	blade(ci, Vector2(-9, -20 + bob), Vector2(-27, -1 + bob), pal["blade"])
	# развевающийся шарф
	var sw := sin(t * 8.0) * 4.0
	poly(ci, [Vector2(-4, -35 + bob), Vector2(-22, -33 + bob + sw), Vector2(-33, -26 + bob + sw * 1.4),
		Vector2(-21, -28 + bob + sw * 0.5), Vector2(-5, -30 + bob)], acc, 1.5)
	# ноги
	blob(ci, Vector2(-6 + leg, -3), 5, 3.5, cloak2, 1.5)
	blob(ci, Vector2(6 - leg, -3), 5, 3.5, cloak2, 1.5)
	# тело-плащ
	poly(ci, [Vector2(-11, -31 + bob), Vector2(11, -31 + bob), Vector2(14, -6), Vector2(0, -9), Vector2(-14, -6)], cloak, 2.0)
	poly(ci, [Vector2(-3, -31 + bob), Vector2(5, -31 + bob), Vector2(3, -9), Vector2(-4, -9)], cloak2, 0.0)
	ci.draw_line(Vector2(-11, -18 + bob), Vector2(12, -20 + bob), acc, 4.0)
	# голова-капюшон
	poly(ci, [Vector2(-10, -54 + bob), Vector2(-2, -66 + bob), Vector2(8, -55 + bob)], cloak, 2.0)
	cel(ci, Vector2(0, -42 + bob), 18, 17, cloak)
	# прорезь маски (как на рисунке)
	var sk: Color = pal["skin"]
	blob(ci, Vector2(3, -41 + bob), 13.5, 7.5, sk, 1.8)
	eye(ci, Vector2(-2.5, -40.5 + bob), 4.4, pal["eye"], 1.0, 1.0, sk)
	eye(ci, Vector2(9, -40.5 + bob), 4.4, pal["eye"], 1.0, -1.0, sk)
	# передняя рука и меч (анимация взмаха)
	var ang := lerpf(0.6, -1.9, atk) if atk > 0.0 else 0.5 + sin(t * 3.0) * 0.05
	var sh := Vector2(7, -27 + bob)
	var hand := sh + Vector2(cos(ang - 0.4), sin(ang - 0.4)) * 11.0
	ci.draw_line(sh, hand, INK, 7.0)
	ci.draw_line(sh, hand, cloak2, 4.5)
	blade(ci, hand, hand + Vector2(cos(ang), sin(ang)) * 32.0, pal["blade"])


static func _necro(ci: CanvasItem, pal: Dictionary, t: float, mv: bool, bob: float, opts: Dictionary) -> void:
	var skin: Color = pal["skin"]
	var hair: Color = pal["hair"]
	var cloak: Color = pal["cloak"]
	var leg := sin(t * 12.0) * 3.0 if mv else 0.0
	# аура (цвет зависит от уровня)
	if opts.has("aura"):
		var ac: Color = opts["aura"]
		var pulse := 0.5 + 0.5 * sin(t * 4.0)
		ci.draw_colored_polygon(ell(Vector2(0, -2), 30 + pulse * 3.0, 10 + pulse), Color(ac.r, ac.g, ac.b, 0.28))
		outline(ci, ell(Vector2(0, -2), 30 + pulse * 3.0, 10 + pulse), 2.0, Color(ac.r, ac.g, ac.b, 0.85))
		for i in 6:
			var ph := fmod(t * 0.7 + float(i) / 6.0, 1.0)
			var px := sin(float(i) * 2.3) * 24.0
			ci.draw_circle(Vector2(px, -4 - ph * 60.0), 2.2 * (1.0 - ph), Color(ac.r, ac.g, ac.b, 1.0 - ph))
	else:
		shadow(ci, 20, 7)
	# плащ сзади (коричневый треугольник как на рисунке)
	var cw := sin(t * 2.0) * 2.0
	poly(ci, [Vector2(-9, -33 + bob), Vector2(9, -33 + bob), Vector2(25 + cw, -1), Vector2(0, -5), Vector2(-25 - cw, -1)], cloak, 2.0)
	poly(ci, [Vector2(-5, -30 + bob), Vector2(-18 - cw, -3), Vector2(-10, -4)], cloak.darkened(0.3), 0.0)
	poly(ci, [Vector2(5, -30 + bob), Vector2(18 + cw, -3), Vector2(10, -4)], cloak.darkened(0.3), 0.0)
	var oc := hair.darkened(0.35)
	blob(ci, Vector2(-5 + leg, -5), 4, 5, skin, 1.5, oc)
	blob(ci, Vector2(5 - leg, -5), 4, 5, skin, 1.5, oc)
	cel(ci, Vector2(0, -20 + bob), 9, 12, skin, 2.0, oc)
	# руки
	ci.draw_line(Vector2(-7, -27 + bob), Vector2(-13, -15 + bob), oc, 6.0)
	ci.draw_line(Vector2(-7, -27 + bob), Vector2(-13, -15 + bob), skin, 4.0)
	var hand := Vector2(14, -22 + bob)
	ci.draw_line(Vector2(7, -27 + bob), hand, oc, 6.0)
	ci.draw_line(Vector2(7, -27 + bob), hand, skin, 4.0)
	# сфера душ
	var orb: Color = pal["orb"]
	var op := hand + Vector2(6, -8 + sin(t * 3.0) * 2.0)
	ci.draw_circle(op, 9.0, Color(orb.r, orb.g, orb.b, 0.25))
	ci.draw_circle(op, 5.5, orb)
	ci.draw_circle(op + Vector2(-1.5, -1.5), 2.0, Color(1, 1, 1, 0.9))
	# волосы — синие шипы (как на рисунке)
	var hc := Vector2(0, -44 + bob)
	var spikes: Array = []
	var n := 9
	for i in n + 1:
		var a := lerpf(PI * 1.05, PI * 1.95, float(i) / float(n))
		var r_in := 15.0
		var r_out := 27.0 + sin(float(i) * 1.7) * 3.0
		spikes.append(hc + Vector2(cos(a), sin(a)) * r_in)
		if i < n:
			var am := a + (PI * 0.9 / float(n)) * 0.5
			spikes.append(hc + Vector2(cos(am), sin(am)) * r_out + Vector2(-2, 0))
	spikes.append(hc + Vector2(14, 2))
	spikes.append(hc + Vector2(-14, 2))
	poly(ci, spikes, hair, 2.0)
	cel(ci, hc, 15, 15, skin, 2.0, oc)
	# чёлка
	poly(ci, [hc + Vector2(-15, -4), hc + Vector2(-9, -15), hc + Vector2(-4, -5), hc + Vector2(1, -16),
		hc + Vector2(5, -6), hc + Vector2(11, -14), hc + Vector2(15, -3), hc + Vector2(15, -17), hc + Vector2(-15, -17)], hair, 1.5)
	eye(ci, hc + Vector2(-4, 2), 4.3, pal["eye"], 0.9, 1.0, skin)
	eye(ci, hc + Vector2(8, 2), 4.3, pal["eye"], 0.9, -1.0, skin)
	ci.draw_line(hc + Vector2(1, 10), hc + Vector2(5, 9.5), INK, 1.5)


static func _tank(ci: CanvasItem, pal: Dictionary, t: float, mv: bool, bob: float, opts: Dictionary) -> void:
	var skin: Color = pal["skin"]
	var armor: Color = pal["armor"]
	var armor2: Color = pal["armor2"]
	var atk: float = opts.get("atk", 0.0)
	var power: int = opts.get("power", 0)
	var leg := sin(t * 10.0) * 3.0 if mv else 0.0
	shadow(ci, 26, 8)
	if power > 0:
		var pulse := 0.5 + 0.5 * sin(t * 8.0)
		for i in mini(power, 5):
			var a := t * 2.0 + float(i) * TAU / 5.0
			ci.draw_line(Vector2(cos(a) * 26, -30 + sin(a) * 10), Vector2(cos(a) * 30, -44 + sin(a) * 10), Color(1, 0.3, 0.1, 0.6 + pulse * 0.4), 3.0)
	blob(ci, Vector2(-10 + leg, -5), 8, 6, skin, 2.0)
	blob(ci, Vector2(10 - leg, -5), 8, 6, skin, 2.0)
	# задняя рука
	cel(ci, Vector2(-24, -24 + bob), 8, 12, skin)
	cel(ci, Vector2(-25, -11 + bob), 7.5, 7, skin)
	# тело
	cel(ci, Vector2(0, -24 + bob), 21, 19, skin)
	# зелёная броня с рваным краем (как на рисунке)
	var b := bob
	poly(ci, [Vector2(-17, -33 + b), Vector2(-11, -36 + b), Vector2(-5, -32 + b), Vector2(1, -36 + b), Vector2(7, -32 + b),
		Vector2(13, -36 + b), Vector2(18, -32 + b), Vector2(19, -13 + b), Vector2(12, -9 + b), Vector2(6, -13 + b),
		Vector2(0, -8 + b), Vector2(-6, -13 + b), Vector2(-12, -9 + b), Vector2(-19, -13 + b)], armor, 2.0)
	poly(ci, [Vector2(-17, -33 + b), Vector2(-11, -36 + b), Vector2(-5, -32 + b), Vector2(-8, -16 + b), Vector2(-18, -15 + b)], armor.lightened(0.2), 0.0)
	for x in [-7.0, 0.0, 7.0]:
		ci.draw_line(Vector2(x, -29 + b), Vector2(x, -16 + b), armor2.darkened(0.3), 2.5)
	# голова
	var hc := Vector2(0, -49 + bob)
	cel(ci, hc, 15, 14, skin)
	ci.draw_line(hc + Vector2(-9, -6), hc + Vector2(-2, -2), INK, 3.0)
	ci.draw_line(hc + Vector2(9, -6), hc + Vector2(2, -2), INK, 3.0)
	eye(ci, hc + Vector2(-5, 1), 3.2, pal["eye"], 1.0, 1.0, skin)
	eye(ci, hc + Vector2(6, 1), 3.2, pal["eye"], 1.0, -1.0, skin)
	poly(ci, [hc + Vector2(-5, 7), hc + Vector2(5, 7), hc + Vector2(4, 11), hc + Vector2(-4, 11)], INK, 0.0)
	ci.draw_rect(Rect2(hc + Vector2(-4, 7), Vector2(8, 1.6)), Color.WHITE)
	# передняя рука с кулаком (удар)
	var punch := atk * 16.0
	cel(ci, Vector2(24 + punch * 0.4, -24 + bob), 8, 12, skin)
	var fist := Vector2(26 + punch, -12 + bob - punch * 0.3)
	cel(ci, fist, 8.5, 8, skin)
	ci.draw_line(fist + Vector2(2, -4), fist + Vector2(2, 3), INK, 1.5)
	ci.draw_line(fist + Vector2(5, -3), fist + Vector2(5, 3), INK, 1.5)
	if atk > 0.3:
		for i in 3:
			var y := fist.y - 6.0 + float(i) * 6.0
			ci.draw_line(Vector2(fist.x + 12, y), Vector2(fist.x + 24, y), Color(1, 1, 1, atk), 2.0)


# ---------------------------------------------------------------- МОНСТРЫ

static func top_of(arch: String) -> float:
	match arch:
		"runner":
			return 34.0
		"shooter":
			return 50.0
		"brute":
			return 66.0
		"bomber":
			return 42.0
		"boss":
			return 70.0
		"necro_self":
			return 70.0
	return 38.0


static func draw_monster(ci: CanvasItem, arch: String, info: Dictionary, opts: Dictionary = {}) -> void:
	var f: float = opts.get("facing", 1.0)
	var sc: float = opts.get("scale", 1.0)
	var off: Vector2 = opts.get("offset", Vector2.ZERO)
	var t: float = opts.get("t", 0.0)
	var mv: bool = opts.get("moving", false)
	var atk: float = opts.get("atk", 0.0)
	ci.draw_set_transform(off, 0.0, Vector2(sc * f, sc))
	var body: Color = info.get("body", Color.GRAY)
	var acc: Color = info.get("accent", Color.WHITE)
	var eyec: Color = info.get("eye", Color.RED)
	var deco: String = info.get("deco", "normal")
	var bob := sin(t * 10.0) * 2.0 if mv else sin(t * 2.5) * 1.2
	var top := 0.0
	match arch:
		"grunt":
			shadow(ci, 18, 6)
			var lg := sin(t * 12.0) * 3.0 if mv else 0.0
			blob(ci, Vector2(-7 + lg, -3), 5, 3.5, body.darkened(0.3), 1.5)
			blob(ci, Vector2(7 - lg, -3), 5, 3.5, body.darkened(0.3), 1.5)
			poly(ci, [Vector2(-12, -24 + bob), Vector2(-15, -38 + bob), Vector2(-5, -28 + bob)], acc, 1.5)
			poly(ci, [Vector2(12, -24 + bob), Vector2(15, -38 + bob), Vector2(5, -28 + bob)], acc, 1.5)
			cel(ci, Vector2(0, -16 + bob), 17, 15, body)
			eye(ci, Vector2(-5, -18 + bob), 4.5, eyec, 0.9, 1.0, body)
			eye(ci, Vector2(7, -18 + bob), 4.5, eyec, 0.9, -1.0, body)
			poly(ci, [Vector2(-4, -9 + bob), Vector2(6, -9 + bob), Vector2(1, -6 + bob - atk * 3.0)], INK, 0.0)
			ci.draw_colored_polygon(P([Vector2(-2, -9 + bob), Vector2(0, -9 + bob), Vector2(-1, -6.5 + bob)]), Color.WHITE)
			top = -32 + bob
		"runner":
			shadow(ci, 20, 6)
			var lg := sin(t * 18.0) * 5.0 if mv else 0.0
			for x in [-11.0, -5.0, 5.0, 11.0]:
				var s := lg if int(x) % 2 == 0 else -lg
				ci.draw_line(Vector2(x, -10), Vector2(x + s, -1), body.darkened(0.4), 4.0)
			var tw := sin(t * 9.0) * 5.0
			ci.draw_polyline(P([Vector2(-14, -14 + bob), Vector2(-22, -20 + bob + tw), Vector2(-28, -16 + bob + tw * 1.5)]), INK, 5.0)
			ci.draw_polyline(P([Vector2(-14, -14 + bob), Vector2(-22, -20 + bob + tw), Vector2(-28, -16 + bob + tw * 1.5)]), acc, 3.0)
			cel(ci, Vector2(-2, -13 + bob), 16, 9, body)
			var hc := Vector2(11, -21 + bob)
			poly(ci, [hc + Vector2(-8, -5), hc + Vector2(-6, -18), hc + Vector2(0, -8)], body, 1.5)
			poly(ci, [hc + Vector2(2, -7), hc + Vector2(7, -18), hc + Vector2(9, -5)], body, 1.5)
			cel(ci, hc, 10, 9, body)
			eye(ci, hc + Vector2(-1, -1), 3.4, eyec, 1.0, 1.0, body)
			eye(ci, hc + Vector2(6, -1), 3.4, eyec, 1.0, -1.0, body)
			ci.draw_line(hc + Vector2(3, 5), hc + Vector2(8, 4), INK, 1.5)
			top = hc.y - 18
		"shooter":
			var hov := -26.0 + sin(t * 3.0) * 4.0
			shadow(ci, 14, 5)
			var fl := sin(t * 14.0) * 6.0
			poly(ci, [Vector2(-10, hov), Vector2(-30, hov - 12 + fl), Vector2(-24, hov + 2), Vector2(-28, hov + 6 - fl * 0.3), Vector2(-12, hov + 6)], acc, 1.5)
			poly(ci, [Vector2(10, hov), Vector2(30, hov - 12 + fl), Vector2(24, hov + 2), Vector2(28, hov + 6 - fl * 0.3), Vector2(12, hov + 6)], acc, 1.5)
			for i in 3:
				var x := -6.0 + float(i) * 6.0
				var w := sin(t * 5.0 + float(i)) * 3.0
				ci.draw_polyline(P([Vector2(x, hov + 10), Vector2(x + w, hov + 18), Vector2(x - w, hov + 24)]), body.darkened(0.3), 3.0)
			cel(ci, Vector2(0, hov), 15, 14, body)
			eye(ci, Vector2(0, hov), 8.5, eyec, 0.4 + atk, 1.0, body)
			top = hov - 16
		"brute":
			shadow(ci, 28, 9)
			var lg := sin(t * 8.0) * 3.0 if mv else 0.0
			blob(ci, Vector2(-12 + lg, -5), 9, 6, body.darkened(0.3), 2.0)
			blob(ci, Vector2(12 - lg, -5), 9, 6, body.darkened(0.3), 2.0)
			cel(ci, Vector2(-27, -26 + bob), 9, 15, body)
			cel(ci, Vector2(0, -28 + bob), 25, 23, body)
			poly(ci, [Vector2(-14, -40 + bob), Vector2(14, -40 + bob), Vector2(18, -18 + bob), Vector2(-18, -18 + bob)], acc, 2.0)
			var hc := Vector2(0, -54 + bob)
			poly(ci, [hc + Vector2(-8, -6), hc + Vector2(-16, -18), hc + Vector2(-3, -10)], acc.lightened(0.3), 1.5)
			poly(ci, [hc + Vector2(8, -6), hc + Vector2(16, -18), hc + Vector2(3, -10)], acc.lightened(0.3), 1.5)
			cel(ci, hc, 12, 11, body)
			eye(ci, hc + Vector2(-4, 0), 3.2, eyec, 1.0, 1.0, body)
			eye(ci, hc + Vector2(5, 0), 3.2, eyec, 1.0, -1.0, body)
			ci.draw_line(hc + Vector2(-4, 7), hc + Vector2(5, 7), INK, 2.0)
			var pu := atk * 12.0
			cel(ci, Vector2(28 + pu * 0.3, -26 + bob), 9, 15, body)
			cel(ci, Vector2(30 + pu, -12 + bob), 10, 9, body.darkened(0.1))
			top = hc.y - 18
		"bomber":
			shadow(ci, 16, 5)
			var c := Vector2(0, -17 + bob)
			var pts: Array = []
			for i in 24:
				var a := TAU * float(i) / 24.0 + t * 0.5
				var r := 19.0 if i % 2 == 0 else 14.5
				pts.append(c + Vector2(cos(a) * r, sin(a) * r * 0.95))
			poly(ci, pts, acc, 1.5)
			cel(ci, c, 14.5, 13.5, body)
			ci.draw_polyline(P([c + Vector2(0, -14), c + Vector2(4, -22), c + Vector2(9, -24)]), INK, 2.5)
			var flick := 0.6 + 0.4 * sin(t * 30.0)
			ci.draw_circle(c + Vector2(10, -25), 5.0 * flick, Color(1, 0.6, 0.1, 0.8))
			ci.draw_circle(c + Vector2(10, -25), 2.5, Color(1, 1, 0.7))
			eye(ci, c + Vector2(-5, -1), 4.2, eyec, 0.0, 1.0)
			eye(ci, c + Vector2(6, -1), 4.2, eyec, 0.0, -1.0)
			ci.draw_colored_polygon(ell(c + Vector2(-9, 5), 3, 1.6, 10), Color(1, 0.4, 0.5, 0.6))
			ci.draw_colored_polygon(ell(c + Vector2(10, 5), 3, 1.6, 10), Color(1, 0.4, 0.5, 0.6))
			top = c.y - 26
		"boss":
			shadow(ci, 30, 10)
			var cw := sin(t * 2.0) * 3.0
			poly(ci, [Vector2(-18, -48 + bob), Vector2(18, -48 + bob), Vector2(34 + cw, -2), Vector2(-34 - cw, -2)], acc.darkened(0.45), 2.0)
			var lg := sin(t * 8.0) * 3.0 if mv else 0.0
			blob(ci, Vector2(-11 + lg, -5), 9, 6, body.darkened(0.3), 2.0)
			blob(ci, Vector2(11 - lg, -5), 9, 6, body.darkened(0.3), 2.0)
			cel(ci, Vector2(-26, -28 + bob), 8, 14, body)
			cel(ci, Vector2(0, -28 + bob), 22, 22, body)
			ci.draw_line(Vector2(-14, -40 + bob), Vector2(14, -16 + bob), acc, 4.0)
			var hc := Vector2(0, -54 + bob)
			cel(ci, hc, 15, 14, body)
			poly(ci, [hc + Vector2(-13, -9), hc + Vector2(-15, -24), hc + Vector2(-7, -15), hc + Vector2(0, -27),
				hc + Vector2(7, -15), hc + Vector2(15, -24), hc + Vector2(13, -9)], Color("ffd34d"), 2.0)
			ci.draw_circle(hc + Vector2(0, -17), 2.5, Color("ff3355"))
			eye(ci, hc + Vector2(-5, 1), 4.6, eyec, 1.0, 1.0, body)
			eye(ci, hc + Vector2(6, 1), 4.6, eyec, 1.0, -1.0, body)
			poly(ci, [hc + Vector2(-5, 8), hc + Vector2(6, 8), hc + Vector2(0, 11 + atk * 3.0)], INK, 0.0)
			var pu := atk * 14.0
			cel(ci, Vector2(26 + pu * 0.3, -28 + bob), 8, 14, body)
			cel(ci, Vector2(28 + pu, -14 + bob), 9, 8, body.darkened(0.1))
			top = hc.y - 26
	_deco(ci, deco, top, t, acc, arch)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _deco(ci: CanvasItem, deco: String, top: float, t: float, acc: Color, arch: String) -> void:
	match deco:
		"blood":
			for i in 3:
				var ph := fmod(t * 0.8 + float(i) * 0.33, 1.0)
				var x := -8.0 + float(i) * 8.0
				ci.draw_colored_polygon(ell(Vector2(x, -6 + ph * 8.0), 1.6, 2.6, 8), Color(0.7, 0.0, 0.08, 1.0 - ph))
		"ocean":
			for i in 2:
				var ph := fmod(t * 0.5 + float(i) * 0.5, 1.0)
				outline(ci, ell(Vector2(10 - float(i) * 18.0, top - ph * 22.0), 3, 3, 10), 1.2, Color(0.8, 0.95, 1, 1.0 - ph))
		"heaven":
			outline(ci, ell(Vector2(0, top - 4 + sin(t * 2.0) * 1.5), 10, 3, 18), 2.5, Color("ffd34d"))
			if arch != "shooter":
				var fl := sin(t * 6.0) * 2.0
				poly(ci, [Vector2(-8, top + 16), Vector2(-24, top + 8 + fl), Vector2(-20, top + 20), Vector2(-10, top + 22)], Color(1, 1, 1, 0.95), 1.2, Color("d9a93a"))
		"plant":
			var sw := sin(t * 3.0) * 0.2
			var base := Vector2(0, top + 4)
			ci.draw_line(base, base + Vector2(0, -6), Color("2f7a2a"), 2.0)
			poly(ci, [base + Vector2(0, -6), base + Vector2(-9, -12 + sw * 10), base + Vector2(-2, -9)], Color("5fd04a"), 1.2)
			poly(ci, [base + Vector2(0, -6), base + Vector2(9, -12 - sw * 10), base + Vector2(2, -9)], Color("5fd04a"), 1.2)
		"normal":
			for i in 3:
				var a := t * 1.5 + float(i) * TAU / 3.0
				ci.draw_circle(Vector2(cos(a) * 16.0, -14 + sin(a) * 5.0), 2.2, Color(0.05, 0.05, 0.08, 0.7))


# ---------------------------------------------------------------- ИКОНКИ СПОСОБНОСТЕЙ

static func draw_icon(ci: CanvasItem, id: String, c: Vector2, s: float, col: Color) -> void:
	match id:
		"slash":
			ci.draw_arc(c, s * 0.8, -2.4, 0.2, 16, Color(1, 1, 1, 0.7), s * 0.12)
			blade(ci, c + Vector2(-s * 0.5, s * 0.5), c + Vector2(s * 0.6, -s * 0.6), col)
		"guard":
			poly(ci, [c + Vector2(-s * 0.6, -s * 0.6), c + Vector2(s * 0.6, -s * 0.6), c + Vector2(s * 0.55, s * 0.1), c + Vector2(0, s * 0.75), c + Vector2(-s * 0.55, s * 0.1)], col, 2.0, Color.WHITE)
			ci.draw_line(c + Vector2(0, -s * 0.45), c + Vector2(0, s * 0.5), Color(1, 1, 1, 0.8), 2.0)
		"double":
			blade(ci, c + Vector2(-s * 0.6, s * 0.6), c + Vector2(s * 0.6, -s * 0.6), col)
			blade(ci, c + Vector2(s * 0.6, s * 0.6), c + Vector2(-s * 0.6, -s * 0.6), col)
		"camo":
			var e := ell(c, s * 0.75, s * 0.4, 18)
			ci.draw_colored_polygon(e, Color(1, 1, 1, 0.9))
			outline(ci, e, 2.0)
			ci.draw_circle(c, s * 0.25, col)
			ci.draw_line(c + Vector2(-s * 0.7, s * 0.6), c + Vector2(s * 0.7, -s * 0.6), INK, 4.0)
			ci.draw_line(c + Vector2(-s * 0.7, s * 0.6), c + Vector2(s * 0.7, -s * 0.6), col, 2.0)
		"execute":
			blob(ci, c + Vector2(0, -s * 0.1), s * 0.55, s * 0.5, Color(0.95, 0.95, 0.95), 2.0)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.28, s * 0.25), Vector2(s * 0.56, s * 0.3)), Color(0.95, 0.95, 0.95))
			ci.draw_circle(c + Vector2(-s * 0.22, -s * 0.12), s * 0.15, col)
			ci.draw_circle(c + Vector2(s * 0.22, -s * 0.12), s * 0.15, col)
			for i in 3:
				var x := -s * 0.18 + float(i) * s * 0.18
				ci.draw_line(c + Vector2(x, s * 0.28), c + Vector2(x, s * 0.52), INK, 1.5)
		"punch", "smash", "barrage":
			var pts: Array = [c]
			if id == "barrage":
				pts = [c + Vector2(-s * 0.35, -s * 0.3), c + Vector2(s * 0.35, -s * 0.3), c + Vector2(0, s * 0.35)]
			var fs := s * (0.42 if id == "barrage" else 0.6)
			if id == "smash":
				var star: Array = []
				for i in 16:
					var a := TAU * float(i) / 16.0
					var r := s * (0.95 if i % 2 == 0 else 0.6)
					star.append(c + Vector2(cos(a), sin(a)) * r)
				poly(ci, star, Color(1, 0.55, 0.1), 2.0)
			for p in pts:
				cel(ci, p, fs, fs * 0.85, col)
				ci.draw_line(p + Vector2(-fs * 0.2, -fs * 0.5), p + Vector2(-fs * 0.2, fs * 0.3), INK, 1.5)
				ci.draw_line(p + Vector2(fs * 0.2, -fs * 0.5), p + Vector2(fs * 0.2, fs * 0.3), INK, 1.5)
		"power":
			poly(ci, [c + Vector2(0, -s * 0.8), c + Vector2(s * 0.6, -s * 0.1), c + Vector2(s * 0.25, -s * 0.1),
				c + Vector2(s * 0.25, s * 0.7), c + Vector2(-s * 0.25, s * 0.7), c + Vector2(-s * 0.25, -s * 0.1), c + Vector2(-s * 0.6, -s * 0.1)], col, 2.0, Color.WHITE)
		"summon", "summon3":
			var ps: Array = [c]
			var gs := s * 0.75
			if id == "summon3":
				ps = [c + Vector2(-s * 0.45, s * 0.1), c + Vector2(s * 0.45, s * 0.1), c + Vector2(0, -s * 0.2)]
				gs = s * 0.48
			for p in ps:
				_ghost(ci, p, gs, col)
		"consume":
			var hp: Array = []
			for i in 24:
				var a := TAU * float(i) / 24.0
				var x := 16.0 * pow(sin(a), 3)
				var y := -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))
				hp.append(c + Vector2(x, y) * s * 0.045)
			poly(ci, hp, Color(0.95, 0.2, 0.35), 2.0, Color.WHITE)
			ci.draw_line(c + Vector2(-s * 0.25, 0), c + Vector2(s * 0.25, 0), Color(0.6, 1, 0.5), 4.0)
			ci.draw_line(c + Vector2(0, -s * 0.25), c + Vector2(0, s * 0.25), Color(0.6, 1, 0.5), 4.0)
		"portal":
			ci.draw_circle(c, s * 0.85, Color(0.9, 0.2, 0.6, 0.6))
			ci.draw_circle(c, s * 0.72, Color(0.05, 0.2, 0.2))
			var sp: Array = []
			for i in 40:
				var a := float(i) * 0.32
				sp.append(c + Vector2(cos(a), sin(a)) * (float(i) / 40.0) * s * 0.68)
			ci.draw_polyline(PackedVector2Array(sp), Color(0.3, 0.5, 1.0), 2.5)


static func _ghost(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	var pts: Array = []
	for i in 13:
		var a := PI + PI * float(i) / 12.0
		pts.append(c + Vector2(cos(a) * s * 0.55, sin(a) * s * 0.6 - s * 0.05))
	pts.append(c + Vector2(s * 0.55, s * 0.6))
	pts.append(c + Vector2(s * 0.28, s * 0.4))
	pts.append(c + Vector2(0, s * 0.62))
	pts.append(c + Vector2(-s * 0.28, s * 0.4))
	pts.append(c + Vector2(-s * 0.55, s * 0.6))
	poly(ci, pts, col, 2.0)
	ci.draw_circle(c + Vector2(-s * 0.18, -s * 0.1), s * 0.1, Color.WHITE)
	ci.draw_circle(c + Vector2(s * 0.18, -s * 0.1), s * 0.1, Color.WHITE)

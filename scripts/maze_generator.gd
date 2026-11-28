class_name MazeGenerator
extends RefCounted
## Случайный лабиринт: каждая "клетка" = 2x2 плитки пола, стены толщиной 1 плитку.
## Возвращает сетку (1 = стена, 0 = пол), старт и выход (самая дальняя клетка).

const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


static func generate(cw: int, ch: int, rng: RandomNumberGenerator) -> Dictionary:
	var w := cw * 3 + 1
	var h := ch * 3 + 1
	var g: Array = []
	g.resize(w * h)
	g.fill(1)
	for cy in ch:
		for cx in cw:
			for dy in 2:
				for dx in 2:
					g[(cy * 3 + 1 + dy) * w + cx * 3 + 1 + dx] = 0
	# Рекурсивный бэктрекер
	var visited: Array = []
	visited.resize(cw * ch)
	visited.fill(false)
	var stack: Array = [Vector2i(0, 0)]
	visited[0] = true
	while not stack.is_empty():
		var cur: Vector2i = stack.back()
		var opts: Array = []
		for d in DIRS:
			var n: Vector2i = cur + d
			if n.x >= 0 and n.y >= 0 and n.x < cw and n.y < ch and not visited[n.y * cw + n.x]:
				opts.append(n)
		if opts.is_empty():
			stack.pop_back()
		else:
			var nx: Vector2i = opts[rng.randi() % opts.size()]
			_open(g, w, cur, nx)
			visited[nx.y * cw + nx.x] = true
			stack.append(nx)
	# Дополнительные проходы (петли), чтобы можно было убегать
	var extra := int(cw * ch * 0.12)
	for i in extra:
		var c := Vector2i(rng.randi() % cw, rng.randi() % ch)
		var d: Vector2i = DIRS[rng.randi() % 4]
		var n := c + d
		if n.x >= 0 and n.y >= 0 and n.x < cw and n.y < ch:
			_open(g, w, c, n)
	# Комнаты
	var rooms := 2 + rng.randi() % 3
	for i in rooms:
		var rw := 2 + rng.randi() % 2
		var rh := 2
		var rx := rng.randi() % (cw - rw + 1)
		var ry := rng.randi() % (ch - rh + 1)
		for ty in range(ry * 3 + 1, (ry + rh) * 3):
			for tx in range(rx * 3 + 1, (rx + rw) * 3):
				g[ty * w + tx] = 0
	var start := Vector2i(1, 1)
	var dist := bfs(g, w, h, start)
	var best := start
	var bd := -1
	for cy in ch:
		for cx in cw:
			var t := Vector2i(cx * 3 + 1, cy * 3 + 1)
			var dv: int = dist[t.y * w + t.x]
			if dv > bd:
				bd = dv
				best = t
	return {"grid": g, "w": w, "h": h, "start": start, "exit": best, "dist": dist}


static func _open(g: Array, w: int, a: Vector2i, b: Vector2i) -> void:
	if a.x != b.x:
		var wx := maxi(a.x, b.x) * 3
		for dy in 2:
			g[(a.y * 3 + 1 + dy) * w + wx] = 0
	else:
		var wy := maxi(a.y, b.y) * 3
		for dx in 2:
			g[wy * w + a.x * 3 + 1 + dx] = 0


static func bfs(g: Array, w: int, h: int, s: Vector2i) -> Array:
	var dist: Array = []
	dist.resize(w * h)
	dist.fill(-1)
	dist[s.y * w + s.x] = 0
	var q: Array = [s]
	var head := 0
	while head < q.size():
		var c: Vector2i = q[head]
		head += 1
		for d in DIRS:
			var n: Vector2i = c + d
			if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h:
				continue
			var i := n.y * w + n.x
			if g[i] == 0 and dist[i] == -1:
				dist[i] = dist[c.y * w + c.x] + 1
				q.append(n)
	return dist

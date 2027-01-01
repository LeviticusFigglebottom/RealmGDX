class_name SitePuzzleModels
extends RefCounted
## The state machines of the site dungeon puzzles (docs/cloud/s/PUZZLES.md). A puzzle's logic state is one flat
## Array[int] `v`; its fixed layout is `params`. Every model answers three questions: which logic moves are legal in
## `v` (`moves`), what one move does (`step`: the next `v` and the events the live game shows or hears), and whether
## `v` is the goal (`goal`). The solver searches these; `SitePuzzles.act` drives them one player command at a time.
## Pure data, no randomness here, no theme nouns (the theme names the families that use a model).

const DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]   # n e s w
const DIR_IDS: Array[String] = ["n", "e", "s", "w"]
const AGE_BANDS := [100, 300, 600]   # years_ago below each bound -> band 0, 1, 2; else band 3


static func moves(model: String, P: Dictionary, v: Array) -> Array[String]:
	var out: Array[String] = []
	match model:
		"pools":
			var caps: Array = P.caps
			for i in caps.size():
				if (P.inlets as Array).has(i) and int(v[i]) < int(caps[i]):
					out.append("fill:%d" % i)
				if (P.outlets as Array).has(i) and int(v[i]) > 0:
					out.append("drain:%d" % i)
			for s: Array in P.sluices:
				var a := int(s[0])
				var b := int(s[1])
				if int(v[a]) > 0 and int(v[b]) < int(caps[b]):
					out.append("pour:%d:%d" % [a, b])
		"flip_ring":
			for i in v.size():
				out.append("light:%d" % i)
		"train":
			for i in int(P.n):
				if int(v[i]) == 0:
					out.append("light:%d" % i)
			for k in v.size() - int(P.n):
				if int(v[int(P.n) + k]) == 0:
					out.append("pull:%d" % k)
		"balance":
			for i in v.size():
				if int(v[i]) == 0:
					out.append("put:%d:l" % i)
					out.append("put:%d:r" % i)
				else:
					out.append("take:%d" % i)
		"beam", "rings":
			for i in v.size():
				out.append("turn:%d" % i)
		"tones":
			for i in (P.pitch as Array).size():
				out.append("strike:%d" % i)
		"lineage":
			for i in v.size():
				for j in range(i + 1, v.size()):
					out.append("swap:%d:%d" % [i, j])
		"seal":
			for q in (P.answers as Array).size():
				out.append("turn:%d" % q)
			out.append("press")
		"lock":
			if String(P.get("key_room", "")) != "" and int(v[0]) == 0:
				out.append("take_key")
			if int(v[0]) == 1 and int(v[1]) == 0:
				out.append("use_key")
		"plates":
			var cells: Array = P.cells
			var here: Array = cells[int(v[0])]
			for k in cells.size():
				var c: Array = cells[k]
				if absi(int(c[0]) - int(here[0])) + absi(int(c[1]) - int(here[1])) == 1:
					out.append("step:%d" % k)
		"levers":
			for i in int(P.n):
				out.append("pull:%d" % i)
			out.append("try")
		"pipes":
			for i in (P.rot_cells as Array).size():
				out.append("rotate:%d" % i)
		"push":
			for d in 4:
				if _push_ok(P, v, d):
					out.append("move:%s" % DIR_IDS[d])
	return out


## One logic move. Returns {v, events, ok}; an illegal move gives ok false and the same v.
static func step(model: String, P: Dictionary, v: Array, action: String) -> Dictionary:
	var a := action.split(":")
	var verb := a[0]
	var n := v.duplicate()
	var ev: Array = []
	match model:
		"pools":
			var caps: Array = P.caps
			if verb == "fill":
				var i := int(a[1])
				n[i] = int(caps[i])
				ev.append({kind = "water", pool = i, level = n[i]})
			elif verb == "drain":
				var i := int(a[1])
				n[i] = 0
				ev.append({kind = "water", pool = i, level = 0})
			elif verb == "pour":
				var i := int(a[1])
				var j := int(a[2])
				var q := mini(int(n[i]), int(caps[j]) - int(n[j]))
				n[i] = int(n[i]) - q
				n[j] = int(n[j]) + q
				ev.append({kind = "water", pool = j, level = n[j], from = i})
		"flip_ring":
			var i := int(a[1])
			for k: int in (P.links as Array)[i]:
				n[k] = 1 - int(n[k])
			ev.append({kind = "light", lit = n.duplicate()})
		"train":
			# bowls lit one after another in the order the wall shows (`order`): the wrong one, and the draught takes them all.
			# `gusts` [[bowl, shutter], ...]: that bowl stands in a draught until its shutter is down.
			var i := int(a[1])
			var many := int(P.n)
			if verb == "pull":
				n[many + i] = 1
				ev.append({kind = "lever", lever = i, up = 1})
			else:
				var lit := 0
				for k in many:
					lit += int(n[k])
				if int((P.order as Array)[lit]) != i:
					for k2 in many:
						n[k2] = 0
					ev.append({kind = "light", lit = n.slice(0, many)})
					ev.append({kind = "discord"})
				elif (P.get("gusts", []) as Array).any(func(g: Array) -> bool: return int(g[0]) == i and int(v[many + int(g[1])]) == 0):
					ev.append({kind = "light", lit = n.slice(0, many)})
					ev.append({kind = "gust", bowl = i})
				else:
					n[i] = 1
					ev.append({kind = "light", lit = n.slice(0, many)})
		"balance":
			var i := int(a[1])
			if verb == "put":
				n[i] = 1 if a[2] == "l" else 2
			else:
				n[i] = 0
			ev.append({kind = "tilt", diff = balance_diff(P, n)})
		"beam":
			var i := int(a[1])
			n[i] = 1 - int(n[i])
			ev.append({kind = "beam", exit = beam_exit(P, n)})
		"rings":
			var i := int(a[1])
			var s := int(P.positions)
			n[i] = (int(n[i]) + 1) % s
			var l := int((P.links as Array)[i])
			if l >= 0:
				n[l] = (int(n[l]) + 1) % s
			ev.append({kind = "grind", rings = n.duplicate()})
		"tones":
			var i := int(a[1])
			var pitch := int((P.pitch as Array)[i])
			var mel: Array = P.melody
			var p := int(n[0])
			if pitch == int(mel[p]):
				p += 1
			else:
				p = 1 if pitch == int(mel[0]) else 0
				ev.append({kind = "discord"})
			n[0] = p
			ev.append({kind = "tone", pitch = pitch, progress = p})
		"lineage":
			var i := int(a[1])
			var j := int(a[2])
			var t: int = n[i]
			n[i] = n[j]
			n[j] = t
			ev.append({kind = "moved", niches = [i, j]})
		"seal":
			var q := (P.answers as Array).size()
			if verb == "turn":
				var i := int(a[1])
				n[i] = (int(n[i]) + 1) % (P.options[i] as Array).size()
				ev.append({kind = "grind", dial = i, at = n[i]})
			else:
				var right := true
				for k in q:
					right = right and int(n[k]) == int(P.answers[k])
				if right:
					n[q] = 1
				else:
					ev.append({kind = "wrong", damage = int(P.get("wrong_damage", 2))})
		"lock":
			if verb == "take_key":
				n[0] = 1
				ev.append({kind = "item", item = "key"})
			elif verb == "use_key":
				n[1] = 1
		"plates":
			var k := int(a[1])
			var mask := int(n[1])
			if mask & (1 << k):
				n[0] = int(P.start)
				n[1] = 1 << int(P.start)
				ev.append({kind = "trap", damage = int(P.get("trap_damage", 3)), noise = 15})
			else:
				n[0] = k
				n[1] = mask | (1 << k)
				ev.append({kind = "plate", cell = k})
		"levers":
			var m := int(P.n)
			if verb == "pull":
				var i := int(a[1])
				n[i] = 1 - int(n[i])
				ev.append({kind = "lever", lever = i, up = n[i]})
			else:
				var right := 0
				for i in m:
					if int(n[i]) == int(P.target[i]):
						right += 1
				ev.append({kind = "needle", right = right, of = m})
				if right == m:
					n[m] = 1
		"pipes":
			var i := int(a[1])
			n[i] = (int(n[i]) + 1) % 4
			ev.append({kind = "grind", block = i})
		"push":
			var d := DIR_IDS.find(a[1])
			var w := int(P.w)
			var pl := Vector2i(int(n[0]) % w, int(n[0]) / w)
			var bl := Vector2i(int(n[1]) % w, int(n[1]) / w)
			var to: Vector2i = pl + DIRS[d]
			if to == bl:
				var bto: Vector2i = bl + DIRS[d]
				n[1] = bto.y * w + bto.x
				ev.append({kind = "scrape", block = n[1]})
			n[0] = to.y * w + to.x
	return {v = n, events = ev}


static func goal(model: String, P: Dictionary, v: Array) -> bool:
	match model:
		"pools":
			return int(v[int(P.goal_pool)]) == int(P.goal_level)
		"flip_ring":
			for x: int in v:
				if x == 0:
					return false
			return true
		"train":
			return not v.slice(0, int(P.n)).has(0)
		"balance":
			return balance_diff(P, v) == int(P.target)
		"beam":
			var e: Array = beam_exit(P, v)
			return e.size() == 2 and String(e[0]) == String(P.recv[0]) and int(e[1]) == int(P.recv[1])
		"rings":
			for x: int in v:
				if x != 0:
					return false
			return true
		"tones":
			return int(v[0]) >= (P.melody as Array).size()
		"lineage":
			for i in v.size():
				if int(v[i]) != i:
					return false
			return true
		"seal":
			return int(v[(P.answers as Array).size()]) == 1
		"lock":
			return int(v[1]) == 1
		"plates":
			return int(v[1]) == (1 << (P.cells as Array).size()) - 1
		"levers":
			return int(v[int(P.n)]) == 1
		"pipes":
			return pipes_flow(P, v)
		"push":
			return int(v[1]) == int(P.plate)
	return false


static func key(v: Array) -> String:
	return ",".join(PackedStringArray(v.map(func(x: Variant) -> String: return str(x))))


# ------------------------------------------------------------------------------------------------ model helpers

static func balance_diff(P: Dictionary, v: Array) -> int:
	var d := 0
	for i in v.size():
		if int(v[i]) == 1:
			d += int(P.masses[i])
		elif int(v[i]) == 2:
			d -= int(P.masses[i])
	return d


## Where the beam leaves the grid: [side, index] (side n/e/s/w, index along that side), [] if it never leaves.
## The source shines east into row `src_row` from the west wall; mirror 0 is '/', 1 is '\'; pillars stop the beam.
static func beam_exit(P: Dictionary, v: Array) -> Array:
	var w := int(P.w)
	var h := int(P.h)
	var at := {}
	var mi: Array = P.mirrors
	for k in mi.size():
		at[Vector2i(int(mi[k][0]), int(mi[k][1]))] = k
	var block := {}
	for b: Array in P.get("pillars", []):
		block[Vector2i(int(b[0]), int(b[1]))] = true
	var pos := Vector2i(-1, int(P.src_row))
	var d := 1
	for _guard in w * h * 4 + 4:
		pos += DIRS[d]
		if pos.x < 0:
			return ["w", pos.y]
		if pos.x >= w:
			return ["e", pos.y]
		if pos.y < 0:
			return ["n", pos.x]
		if pos.y >= h:
			return ["s", pos.x]
		if block.has(pos):
			return []
		if at.has(pos):
			var o := int(v[int(at[pos])])
			# '/': e->n, n->e, w->s, s->w ; '\': e->s, s->e, w->n, n->w
			if o == 0:
				d = [1, 0, 3, 2][d]
			else:
				d = [3, 2, 1, 0][d]
	return []


static func rot_mask(m: int, r: int) -> int:
	var x := m
	for _i in (r % 4):
		x = ((x << 1) | (x >> 3)) & 15
	return x


## Water enters cell (0, src_row) from the west; the goal is water leaving cell (w - 1, sink_row) to the east.
## Openings: n 1, e 2, s 4, w 8.
static func pipes_flow(P: Dictionary, v: Array) -> bool:
	var w := int(P.w)
	var h := int(P.h)
	var masks: Array = (P.base as Array).duplicate()
	var rc: Array = P.rot_cells
	for i in rc.size():
		masks[int(rc[i])] = rot_mask(int(masks[int(rc[i])]), int(v[i]))
	var s := int(P.src_row) * w
	if (int(masks[s]) & 8) == 0:
		return false
	var seen := {s: true}
	var q: Array = [s]
	var bits := [1, 2, 4, 8]
	var opp := [4, 8, 1, 2]
	while not q.is_empty():
		var c: int = q.pop_back()
		var cx := c % w
		var cy := c / w
		if cx == w - 1 and cy == int(P.sink_row) and (int(masks[c]) & 2) != 0:
			return true
		for d in 4:
			if (int(masks[c]) & int(bits[d])) == 0:
				continue
			var nx: int = cx + DIRS[d].x
			var ny: int = cy + DIRS[d].y
			if nx < 0 or ny < 0 or nx >= w or ny >= h:
				continue
			var nc := ny * w + nx
			if seen.has(nc) or (int(masks[nc]) & int(opp[d])) == 0:
				continue
			seen[nc] = true
			q.append(nc)
	return false


static func _push_ok(P: Dictionary, v: Array, d: int) -> bool:
	var w := int(P.w)
	var h := int(P.h)
	var walls: Array = P.walls
	var pl := Vector2i(int(v[0]) % w, int(v[0]) / w)
	var bl := Vector2i(int(v[1]) % w, int(v[1]) / w)
	var to: Vector2i = pl + DIRS[d]
	if to.x < 0 or to.y < 0 or to.x >= w or to.y >= h or walls.has(to.y * w + to.x):
		return false
	if to == bl:
		var bto: Vector2i = bl + DIRS[d]
		if bto.x < 0 or bto.y < 0 or bto.x >= w or bto.y >= h or walls.has(bto.y * w + bto.x):
			return false
	return true


static func age_band(years: int) -> int:
	for i in AGE_BANDS.size():
		if years < int(AGE_BANDS[i]):
			return i
	return AGE_BANDS.size()

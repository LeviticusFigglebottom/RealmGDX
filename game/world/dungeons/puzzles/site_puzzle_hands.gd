class_name SitePuzzleHands
extends RefCounted
## A site dungeon puzzle worked by hand: which things of it stand in the room, and what the one key does at each of them.
## A bell is rung, a brazier lit, a weight lifted and laid in a pan; no panel anywhere. The logic is SitePuzzleModels' own;
## here are only the hand's side of it: what he carries (`hold`), which side he pushes from, the blows at the one part that
## gives, and that a puzzle can always be begun again. Pure data (SitePuzzlePieces says where the things stand, SitePuzzleStage
## shows and works them); words are the theme's (dungeons/puzzle_hands.json).
##
## A piece: {id, kind, n, act}. Kinds that are not worked but trodden on: "plate". `state` is the puzzle's (SitePuzzles): v,
## force, solved, plus `hold` (-1, or the weight or niche whose burden he carries).

const PIPE_DIRS := 4


## The things of a puzzle that are worked, in the order they stand beside one another.
static func pieces(pz: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var P: Dictionary = pz.params
	var start: Array = pz.start
	match String(pz.model):
		"tones":
			for i in (P.pitch as Array).size():
				out.append(_p("bell", i))
		"flip_ring":
			for i in start.size():
				out.append(_p("fire", i))
		"train":
			for i in int(P.n):
				out.append(_p("fire", i))
			for i in start.size() - int(P.n):
				out.append(_p("lever", i))
		"balance":
			out.append(_p("pan", 0))
			out.append(_p("pan", 1))
			for i in start.size():
				out.append(_p("weight", i))
		"beam":
			for i in (P.mirrors as Array).size():
				out.append(_p("mirror", i))
		"rings":
			for i in start.size():
				out.append(_p("ring", i))
		"lineage":
			for i in start.size():
				out.append(_p("niche", i))
		"seal":
			for i in (P.answers as Array).size():
				out.append(_p("dial", i))
			out.append(_p("press", 0))
		"lock":
			out.append(_p("lock", 0))
		"plates":
			for i in (P.cells as Array).size():
				out.append(_p("plate", i))
		"levers":
			for i in int(P.n):
				out.append(_p("lever", i))
			out.append(_p("handle", 0))
		"pipes":
			for i in (P.rot_cells as Array).size():
				out.append(_p("gutter", i))
		"push":
			out.append(_p("statue", 0))
			out.append(_p("winch", 0))
		"pools":
			for i in (P.caps as Array).size():
				if (P.inlets as Array).has(i):
					out.append(_p("tap", i))
				for s: Array in P.sluices:
					if int(s[0]) == i:
						out.append(_p("gate", i * 8 + int(s[1])))
				if (P.outlets as Array).has(i):
					out.append(_p("plug", i))
	return out


## Where a puzzle's levers begin in its state (the shutters of a train of fires come after its bowls).
static func lever_from(pz: Dictionary) -> int:
	return int((pz.params as Dictionary).n) if String(pz.model) == "train" else 0


static func _p(kind: String, n: int) -> Dictionary:
	return {id = "%s%d" % [kind, n], kind = kind, n = n}


## The state of a puzzle nobody has touched.
static func fresh(pz: Dictionary) -> Dictionary:
	return {v = (pz.start as Array).duplicate(), hold = -1, force = 0}


## "1,0,2;-1;3": numbers, what he carries, blows. "" for the untouched.
static func write(pz: Dictionary, s: Dictionary) -> String:
	if s == fresh(pz):
		return ""
	return "%s;%d;%d" % [SitePuzzleModels.key(s.v), int(s.hold), int(s.force)]


static func read(pz: Dictionary, text: String) -> Dictionary:
	var s := fresh(pz)
	var parts := text.split(";")
	if parts.size() != 3:
		return s
	var nums := parts[0].split(",")
	if nums.size() != (s.v as Array).size() or not parts[1].is_valid_int() or not parts[2].is_valid_int():
		return s
	var v: Array = []
	for x: String in nums:
		if not x.is_valid_int():
			return s
		v.append(x.to_int())
	return {v = v, hold = parts[1].to_int(), force = parts[2].to_int()}


## How many blows the part that gives takes: the puzzle's own force way where it has one, else twice as many and more.
static func blows(pz: Dictionary) -> int:
	var alts: Dictionary = pz.get("alts", {})
	if alts.has("force"):
		return int((alts.force as Dictionary).hits)
	return 6 + 2 * int(pz.get("grade", 1))


## The skip that breaking a puzzle without a force way comes to: the cheapest in the reward, and one that needs no thing.
static func break_way(pz: Dictionary) -> String:
	var ways: Dictionary = (pz.get("skip", {}) as Dictionary).get("methods", {})
	var ids := ways.keys()
	ids.sort()
	var best := String((pz.skip as Dictionary).get("method", ""))
	var least := INF
	for id: String in ids:
		var price: Dictionary = (ways[id] as Dictionary).price
		if price.has("item"):
			continue
		var cost := 1000.0 * float(price.get("reward_loss", 0.0)) + float(price.get("damage", 0.0)) + 0.1 * float(price.get("noise", 0.0))
		if cost < least:
			least = cost
			best = id
	return best


## He works piece `id` standing `side` of it (flat, from the piece to him; for what is pushed). Returns {ok, s, events, solved,
## via, say}: `say` = the key of the words (puzzle_hands.json `say`), "" none.
static func work(pz: Dictionary, s: Dictionary, id: String, side := Vector2.ZERO) -> Dictionary:
	var kind := id.rstrip("0123456789")
	var n := id.trim_prefix(kind).to_int() if id != kind else 0
	var model := String(pz.model)
	var P: Dictionary = pz.params
	var v: Array = s.v
	match kind:
		"bell":
			return _do(pz, s, "strike:%d" % n)
		"fire":
			return _do(pz, s, "light:%d" % n)
		"mirror", "ring", "dial":
			return _do(pz, s, "turn:%d" % n)
		"press":
			return _do(pz, s, "press")
		"lever":
			return _do(pz, s, "pull:%d" % n)
		"handle":
			var tried := s.duplicate(true)             # (`hold`: where the needle came to rest, for whoever looks later)
			tried.hold = -1
			var r0 := _do(pz, tried, "try")
			if bool(r0.ok) and not bool(r0.solved):
				for ev: Dictionary in r0.events:
					if String(ev.kind) == "needle":
						(r0.s as Dictionary)["hold"] = int(ev.right)
			return r0 if bool(r0.ok) else _no(s, String(r0.say))
		"gutter":
			return _do(pz, s, "rotate:%d" % n)
		"tap":
			return _do(pz, s, "fill:%d" % n)
		"plug":
			return _do(pz, s, "drain:%d" % n)
		"gate":
			return _do(pz, s, "pour:%d:%d" % [n >> 3, n & 7])
		"key":
			return _do(pz, s, "take_key")
		"lock":
			return _do(pz, s, "use_key", "no_key")
		"weight":
			if int(s.hold) >= 0 and int(s.hold) != n:
				return _no(s, "hands_full")
			var out := s.duplicate(true)
			if int(s.hold) == n:                       # back on its shelf
				out.hold = -1
				return _yes(out, [{kind = "set_down", piece = id}])
			out.hold = n
			if int(v[n]) != 0:
				out.v = SitePuzzleModels.step(model, P, v, "take:%d" % n).v
				if SitePuzzleModels.goal(model, P, out.v):      # the last one too many is off: the beam comes level there and then
					out.hold = -1
					return _settle(pz, out, [{kind = "lifted", piece = id}])
			return _yes(out, [{kind = "lifted", piece = id}])
		"pan":
			if int(s.hold) < 0:                       # nothing in hand: the uppermost weight comes off
				for i in range(v.size() - 1, -1, -1):
					if int(v[i]) == n + 1:
						return work(pz, s, "weight%d" % i)
				return _no(s, "nothing_there")
			var put := s.duplicate(true)
			put.hold = -1
			return _do(pz, put, "put:%d:%s" % [int(s.hold), "l" if n == 0 else "r"])
		"niche":
			var o := s.duplicate(true)
			if int(s.hold) < 0:
				o.hold = n
				return _yes(o, [{kind = "lifted", piece = id}])
			if int(s.hold) == n:                      # laid where the empty niche is
				o.hold = -1
				return _settle(pz, o, [{kind = "set_down", piece = id}])
			o.v = SitePuzzleModels.step(model, P, v, "swap:%d:%d" % [mini(n, int(s.hold)), maxi(n, int(s.hold))]).v
			return _yes(o, [{kind = "changed", piece = id}])
		"plate":
			return _tread(pz, s, n)
		"winch":
			var back := s.duplicate(true)
			back.v = (pz.start as Array).duplicate()
			return _yes(back, [{kind = "wound_back"}])
		"statue":
			return _push(pz, s, side)
	return _no(s, "")


## One move of the logic, and whether it was the last.
static func _do(pz: Dictionary, s: Dictionary, move: String, refused := "no_use") -> Dictionary:
	if not SitePuzzleModels.moves(String(pz.model), pz.params, s.v).has(move):
		return _no(s, refused)
	var r := SitePuzzleModels.step(String(pz.model), pz.params, s.v, move)
	var out := s.duplicate(true)
	out.v = r.v
	return _settle(pz, out, r.events)


static func _settle(pz: Dictionary, s: Dictionary, events: Array) -> Dictionary:
	var out := _yes(s, events)
	out.solved = int(s.hold) < 0 and SitePuzzleModels.goal(String(pz.model), pz.params, s.v)
	return out


static func _yes(s: Dictionary, events: Array) -> Dictionary:
	return {ok = true, s = s, events = events, solved = false, say = ""}


static func _no(s: Dictionary, say: String) -> Dictionary:
	return {ok = false, s = s, events = [], solved = false, say = say}


## His foot on plate `k`. The first is the one with the foot cut in it; from there every plate beside the last one sinks and
## stays. A sunken one, or one that is not beside it, lets all of them up again; only the sunken one bites.
static func _tread(pz: Dictionary, s: Dictionary, k: int) -> Dictionary:
	var start := int((pz.start as Array)[0])
	var here := int((s.v as Array)[0])
	var walking := int(s.hold) >= 0                    # (`hold` 0: he is on his way over the plates)
	if walking and k == here:
		return _no(s, "")
	var on := s.duplicate(true)
	if not walking or k == start and int((s.v as Array)[1]) == 1 << start:
		if k != start:
			return _no(s, "")
		on.v = (pz.start as Array).duplicate()
		on.hold = 0
		var first := _yes(on, [{kind = "plate", cell = k}])
		first.solved = SitePuzzleModels.goal("plates", pz.params, on.v)
		return first
	if not SitePuzzleModels.moves("plates", pz.params, s.v).has("step:%d" % k):
		return _lifted(pz, "too_far")
	var r := SitePuzzleModels.step("plates", pz.params, s.v, "step:%d" % k)
	if (int((s.v as Array)[1]) >> k) & 1 == 1:
		var up := _lifted(pz, "sunken_twice")
		up.events = r.events
		return up
	on.v = r.v
	var out := _yes(on, r.events)
	out.solved = SitePuzzleModels.goal("plates", pz.params, on.v)
	return out


static func _lifted(pz: Dictionary, say: String) -> Dictionary:
	var out := _yes(fresh(pz), [{kind = "plates_up"}])
	out.say = say
	return out


## He has stepped off the plates before the last one sank: they come up, and nothing bites.
static func step_off(pz: Dictionary, s: Dictionary) -> Dictionary:
	return _lifted(pz, "stepped_off") if int(s.hold) >= 0 else _no(s, "")


## He leans on the statue from `side` (from it to him): it goes one cell the other way when nothing stands there.
static func _push(pz: Dictionary, s: Dictionary, side: Vector2) -> Dictionary:
	var P: Dictionary = pz.params
	var w := int(P.w)
	var h := int(P.h)
	var walls: Array = P.walls
	var d := away(side)
	var at := cell_of(int((s.v as Array)[1]), w)
	var to := at + d
	if to.x < 0 or to.y < 0 or to.x >= w or to.y >= h or walls.has(to.y * w + to.x):
		return _no(s, "stuck")
	var out := s.duplicate(true)
	var him := at - d
	if him.x >= 0 and him.y >= 0 and him.x < w and him.y < h:
		(out.v as Array)[0] = him.y * w + him.x
	(out.v as Array)[1] = to.y * w + to.x
	return _settle(pz, out, [{kind = "scrape", block = to.y * w + to.x}])


## Which way a thing goes that is pushed from `side`.
static func away(side: Vector2) -> Vector2i:
	if absf(side.x) >= absf(side.y):
		return Vector2i(-1 if side.x > 0.0 else 1, 0)
	return Vector2i(0, -1 if side.y > 0.0 else 1)


static func cell_of(c: int, w: int) -> Vector2i:
	return Vector2i(c % w, floori(float(c) / w))


## One blow at the part that gives. {ok, s, events, solved, via, price, effect}: `via` "force", or "skip" (a way that costs).
static func strike(pz: Dictionary, s: Dictionary) -> Dictionary:
	var out := s.duplicate(true)
	out.force = int(s.force) + 1
	var of := blows(pz)
	var per: Dictionary = (pz.get("alts", {}) as Dictionary).get("force", {})
	var r := _yes(out, [{kind = "strain", hits = int(out.force), of = of}, {kind = "noise", noise = int(per.get("noise_per_hit", 20))}])
	r.solved = int(out.force) >= of
	r["via"] = "force" if not per.is_empty() else "skip"
	if bool(r.solved) and per.is_empty():
		var way: Dictionary = ((pz.skip as Dictionary).methods as Dictionary)[break_way(pz)]
		var price: Dictionary = way.price
		if price.has("damage"):
			(r.events as Array).append({kind = "damage", damage = int(price.damage)})
		if price.has("noise"):
			(r.events as Array).append({kind = "noise", noise = int(price.noise)})
	return r


## What a player does from state `s` to solve it, as [[piece id, side]]: for the player that tests, and for a hint. [] when
## there is no way from here (the statue in a corner: the winch first).
static func way_from(pz: Dictionary, s: Dictionary) -> Array:
	var out: Array = []
	var now := s.duplicate(true)
	if String(pz.model) == "push":
		return _push_way(pz, s)
	if int(now.hold) >= 0 and String(pz.model) != "plates" and String(pz.model) != "levers":         # lay down what he carries first
		var back := "%s%d" % ["weight" if String(pz.model) == "balance" else "niche", int(now.hold)]
		out.append([back, Vector2.ZERO])
		var put := work(pz, now, back)
		now = put.s
		if bool(put.solved):
			return out
	var probe := {model = pz.model, params = pz.params, state = {v = now.v}}
	var sol := SitePuzzleSolver.solve(probe)
	if not bool(sol.ok):
		return []
	if String(pz.model) == "plates" and int(now.hold) < 0:
		out.append(["plate%d" % int((pz.start as Array)[0]), Vector2.ZERO])
	var lying := int((now.v as Array)[1]) if String(pz.model) == "plates" else 0      # which plates lie sunk along that way
	for m: String in sol.path:
		var a := m.split(":")
		match a[0]:
			"strike": out.append(["bell" + a[1], Vector2.ZERO])
			"light": out.append(["fire" + a[1], Vector2.ZERO])
			"turn": out.append([{"beam": "mirror", "rings": "ring", "seal": "dial"}[String(pz.model)] + a[1], Vector2.ZERO])
			"press": out.append(["press0", Vector2.ZERO])
			"pull": out.append(["lever" + a[1], Vector2.ZERO])
			"try": out.append(["handle0", Vector2.ZERO])
			"rotate": out.append(["gutter" + a[1], Vector2.ZERO])
			"fill": out.append(["tap" + a[1], Vector2.ZERO])
			"drain": out.append(["plug" + a[1], Vector2.ZERO])
			"pour": out.append(["gate%d" % (a[1].to_int() * 8 + a[2].to_int()), Vector2.ZERO])
			"take_key": out.append(["key0", Vector2.ZERO])
			"use_key": out.append(["lock0", Vector2.ZERO])
			"step":
				out.append(["plate" + a[1], Vector2.ZERO])
				if (lying >> a[1].to_int()) & 1 == 1:      # they all come up, and he begins again where the foot is cut
					out.append(["plate%d" % int((pz.start as Array)[0]), Vector2.ZERO])
					lying = 1 << int((pz.start as Array)[0])
				else:
					lying |= 1 << a[1].to_int()
			"put":
				out.append(["weight" + a[1], Vector2.ZERO])
				out.append(["pan0" if a[2] == "l" else "pan1", Vector2.ZERO])
			"take":
				out.append(["weight" + a[1], Vector2.ZERO])
				out.append(["weight" + a[1], Vector2.ZERO])
			"swap":
				out.append(["niche" + a[1], Vector2.ZERO])
				out.append(["niche" + a[2], Vector2.ZERO])
				out.append(["niche" + a[1], Vector2.ZERO])
	return out


## The statue's shortest way to its plate, he walking round it as he likes.
static func _push_way(pz: Dictionary, s: Dictionary) -> Array:
	var goal := int((pz.params as Dictionary).plate)
	var from := {int((s.v as Array)[1]): []}
	var q: Array = [s]
	while not q.is_empty():
		var c: Dictionary = q.pop_front()
		var at := int((c.v as Array)[1])
		if at == goal:
			return from[at]
		for side: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			if not can_stand(pz, at, side):
				continue
			var r := _push(pz, c, side)
			var to := int(((r.s as Dictionary).v as Array)[1])
			if bool(r.ok) and not from.has(to):
				from[to] = (from[at] as Array) + [["statue0", side]]
				q.append(r.s)
	return []


## Whether somebody can stand on that side of the statue at cell `c` (a fixed block may be there).
static func can_stand(pz: Dictionary, c: int, side: Vector2) -> bool:
	var P: Dictionary = pz.params
	var w := int(P.w)
	var p := cell_of(c, w) + Vector2i(int(side.x), int(side.y))
	return p.x < 0 or p.y < 0 or p.x >= w or p.y >= int(P.h) or not (P.walls as Array).has(p.y * w + p.x)

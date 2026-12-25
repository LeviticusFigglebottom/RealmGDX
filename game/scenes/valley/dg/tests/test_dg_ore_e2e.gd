extends "res://scenes/valley/dg/tests/test_dg_earth_e2e.gd"
## Lane DG, ore as seams in two places of the walked valley (docs/cloud/dg/EARTH.md), from New Journey by the player's keys.
##   TELL   the foreman sells the pick, and asked he says where both seams lie; it stands in the journal
##   PLACE  two lodes, of two ores, far apart, each reached on foot from the green; their bare stone is seen from some metres
##   DIG    interact names the seam; the pick takes ore out of it cell by cell, a measure lands in the pack, the seam is less
##   SAVE   Save, title, Continue: each seam as he left it (planted: a ground that forgot is told apart)
##   PAY    what ten hours of digging a day bring over five days at the market's own prices, at each seam and in plain
##          ground: under twice honest mixed work (166 copper a day, lane N). Planted: at a measure a cell it is far over
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/dg/tests/test_dg_ore_e2e.gd

const HONEST_CP := 98.0                # a day of mixed work (test_n_mixed_week_e2e on 24 December's market; 166 while the board opened at four times base)
const DAY_MIN := 600                   # ten hours at the face
const DAYS := 5


func _init() -> void:
	summary = "DG_ORE_E2E_SUMMARY"


func _seam_cells(e: ValleyEarth, l: EarthLode) -> Dictionary:
	var out := {}
	var r := ceili(l.reach)
	for z in range(int(l.c.z) - r, int(l.c.z) + r + 1):
		for x in range(int(l.c.x) - r, int(l.c.x) + r + 1):
			if absf(Vector3(float(x) - l.c.x, 0.0, float(z) - l.c.z).dot(Vector3(l.nrm.x, 0.0, l.nrm.z).normalized())) > 26.0:
				continue
			for y in range(int(l.c.y) - r, e.ledger.base_top(x, z)):
				if l.at(x, y, z) == 2:
					out[Vector3i(x, y, z)] = true
	return out


func _left(e: ValleyEarth, cells: Dictionary, ore: int) -> int:
	var n := 0
	for c: Vector3i in cells:
		n += int(e.material(c) == ore)
	return n


## From the green on two metres' steps, never a step of more than 1.2 m up or down, never where one cannot walk.
func _on_foot(lv: LivingValley, to: Vector2) -> bool:
	var a := Vector2i(0, 0)
	for k: Vector2i in [Vector2i(0, 0), Vector2i(3, 3), Vector2i(-3, 3), Vector2i(3, -3), Vector2i(-2, -2)]:
		if lv.world.is_walkable(Vector3(float(k.x) * 2.0, lv.world.ground_y_at(float(k.x) * 2.0, float(k.y) * 2.0), float(k.y) * 2.0)):
			a = k
			break
	var seen := {a: true}
	var q: Array[Vector2i] = [a]
	var i := 0
	while i < q.size() and q.size() < 70000:
		var c := q[i]
		i += 1
		var p := Vector2(c) * 2.0
		if p.distance_to(to) < 4.0:
			return true
		var y := lv.world.ground_y_at(p.x, p.y)
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + d
			var np := Vector2(n) * 2.0
			if seen.has(n) or absf(np.x) > 250.0 or absf(np.y) > 250.0:
				continue
			seen[n] = true
			var ny := lv.world.ground_y_at(np.x, np.y)
			if absf(ny - y) < 1.2 and lv.world.is_walkable(Vector3(np.x, ny, np.y)):
				q.append(n)
	return false


## The bare columns of a lode an eye 1.7 m over the ground sees from `from`.
func _seen_from(lv: LivingValley, cols: Array, from: Vector2) -> int:
	var eye := Vector3(from.x, lv.world.ground_y_at(from.x, from.y) + 1.7, from.y)
	var n := 0
	for c: Vector2i in cols:
		var x := (float(c.x) + 0.5) * 0.25
		var z := (float(c.y) + 0.5) * 0.25
		var at := Vector3(x, lv.world.natural_y_at(x, z) + 0.1, z)
		var q := PhysicsRayQueryParameters3D.create(eye, at, 1)
		q.exclude = [lv.player_actor.get_rid()]
		n += int(lv.get_world_3d().direct_space_state.intersect_ray(q).is_empty())
	return n


## The outcrop columns of `l`, ore first.
func _bare(e: ValleyEarth, l: EarthLode) -> Array:
	var ore: Array = []
	var stain: Array = []
	for col: Vector2i in e.ledger.outcrop:
		var k := l.at(col.x, e.ledger.base_top(col.x, col.y) - 1, col.y)
		if k == 2:
			ore.append(col)
		elif k == 1:
			stain.append(col)
	return [ore, stain]


func _mid(cols: Array) -> Vector2:
	var s := Vector2.ZERO
	for c: Vector2i in cols:
		s += Vector2(c)
	var m := s / maxf(1.0, float(cols.size()))
	var best := Vector2(cols[0])
	for c: Vector2i in cols:
		if Vector2(c).distance_to(m) < best.distance_to(m):
			best = Vector2(c)
	return (best + Vector2(0.5, 0.5)) * 0.25


func _play(lv: LivingValley) -> void:
	var land := ValleyLand.of(lv)
	var e := ValleyEarth.of(lv)
	var h := e.hand(lv.local_slot)
	if not land.keeper_here("quarry"):
		await _sleep(lv)
	await _open(lv, land, "quarry")
	await _press(land, "buy:pick")
	var told := await _press(land, "ask:ore")
	_ok("TELL", "the foreman sells a pick", h.has(&"pick"), String(land.last_line))
	_ok("TELL", "asked, he tells of both seams", String(told.get("line", "")).length() > 60 and String(told["line"]) == ValleyEarth.word("ore_told"), String(told.get("line", "")))
	var jr: Array = lv.session.surfaces.player_state(0).get("journal", [])
	_ok("TELL", "and it stands in the journal", jr.any(func(r: Dictionary) -> bool: return String(r.get("title", "")) == ValleyEarth.word("ore_journal")), "%d entries" % jr.size())
	await _leave(land)
	await _wait_until(func() -> bool: return not e.busy(), 60.0)
	_ok("PLACE", "far off none of it is opened yet: the silver waits for him", e.lodes.size() == 2 and not e._shown.has("silver"), str(e._shown.keys()))
	_ok("PLACE", "two lodes of two ores", e.lodes.size() == 2 and e.lodes[0].ore != e.lodes[1].ore, str(e.lodes.map(func(l: EarthLode) -> String: return "%s at %s" % [l.id, l.c * 0.25])))
	if e.lodes.size() != 2:
		return
	_ok("PLACE", "far from each other", e.lodes[0].c.distance_to(e.lodes[1].c) * 0.25 > 100.0, "%.0f m" % (e.lodes[0].c.distance_to(e.lodes[1].c) * 0.25))
	await _tap(&"dig_tool")
	if lv.player_ctrl.view != &"fp":
		await _tap(&"toggle_view")
	_ok("DIG", "the pick is in hand", h.held == &"pick")
	var before := {}
	var after := {}
	for l: EarthLode in e.lodes:
		await _at_seam(lv, e, h, l, before, after)
	if OS.get_environment("DG_ORE_NOPAY") == "":
		await _pay(lv, e, h)

	await _wait_until(func() -> bool: return not e.busy(), 30.0)
	var left := {}
	for l: EarthLode in e.lodes:
		left[l.id] = _left(e, _seam_cells(e, l), l.ore)
	var sv: Dictionary = lv.action_quick_save(true)
	_ok("SAVE", "Save Journey", bool(sv.get("ok", false)), str(sv.get("error", "")))
	lv.request_return_to_menu()
	var back := await _wait_until(func() -> bool: return _world() == null, 120.0)
	await _frames(6)
	var cont: Dictionary = _menu().call(&"trigger_continue") if (back and _menu() != null) else {"ok": false}
	_ok("SAVE", "Continue from the title", bool(cont.get("ok", false)), str(cont.get("error", "")))
	if not await _wait_until(_valley_ready, 300.0):
		_ok("SAVE", "the valley is back", false)
		return
	await _frames(10)
	var e2 := ValleyEarth.of(_world())
	for l: EarthLode in e2.lodes:
		var cells := _seam_cells(e2, l)
		_ok("SAVE", "the %s seam is as he left it" % l.id, _left(e2, cells, l.ore) == int(left[l.id]) and int(left[l.id]) < int(before[l.id]), "%d, left %d, first %d" % [_left(e2, cells, l.ore), left[l.id], before[l.id]])
		var kept := e2.ledger.plots
		e2.ledger.plots = {}
		_ok("SAVE", "planted: a ground that forgot is told apart (%s)" % l.id, _left(e2, cells, l.ore) != int(left[l.id]))
		e2.ledger.plots = kept


func _at_seam(lv: LivingValley, e: ValleyEarth, h: ValleyEarthHand, l: EarthLode, before: Dictionary, after: Dictionary) -> void:
	var bare := _bare(e, l)
	var ore: Array = bare[0]
	_ok("PLACE", "the %s comes to the day" % l.id, ore.size() >= 8 and (bare[1] as Array).size() >= 12, "%d columns of ore, %d of stained stone" % [ore.size(), (bare[1] as Array).size()])
	if ore.is_empty():
		return
	var at := _mid(ore)
	_ok("PLACE", "the %s is reached on foot" % l.id, _on_foot(lv, at), str(at))
	var may := 0
	for c: Vector2i in ore:
		may += int(bool(e.may_dig(0, Vector3i(c.x, e.ledger.top(c.x, c.y) - 1, c.y))["ok"]))
	_ok("PLACE", "and may be dug, and is nobody's (%s)" % l.id, may > ore.size() * 3 / 4, "%d of %d columns" % [may, ore.size()])
	var seen := 0
	for k in 16:
		var p := at + Vector2.from_angle(TAU * float(k) / 16.0) * 8.0
		seen = maxi(seen, _seen_from(lv, ore + (bare[1] as Array), p))
	_ok("PLACE", "eight metres off the %s can be seen" % l.id, seen >= 12, "%d bare columns in sight" % seen)
	# On foot beside it, the tool away: what is it?
	await _stand(lv, at.x, at.y)
	await _frames(25)
	await _wait_until(func() -> bool: return not e.busy(), 60.0)
	var drawn := 0
	for c: Vector2i in ore:
		drawn += int(e._open.has(EarthLedger.plot_of(c.x, c.y)))
	_ok("PLACE", "near by, its bare stone is drawn by its cells (%s)" % l.id, drawn == ore.size(), "%d of %d columns" % [drawn, ore.size()])
	h.hold(&"")
	var t := e.interact_candidates(lv.player_actor.global_position)
	_ok("DIG", "interact has the %s seam" % l.id, not t.is_empty() and String((t[0] as Dictionary).get("seam", "")) == l.id and e.prompt_for(t[0]) != "")
	e.interact(0, t[0] if not t.is_empty() else {"seam": ""})
	_ok("DIG", "and names it (%s)" % l.id, h.last_line.begins_with(ValleyEarth.word("seam_" + l.id)) and h.last_line.length() > 40, h.last_line)
	h.hold(&"pick")
	_ok("DIG", "with the pick in hand it makes way for the pick's own line (%s)" % l.id, e.interact_candidates(lv.player_actor.global_position).is_empty())
	var cells := _seam_cells(e, l)
	before[l.id] = _left(e, cells, l.ore)
	var good := StringName(String((ValleyEarth.data()["yields"] as Dictionary)[String(EarthStrata.NAMES[l.ore])][0]))
	var g0 := lv.session.surfaces.goods_of(0, good)
	var s0 := h.strokes
	# By keys: stand by the nearest ore, look at it, strike, until a measure is in the pack.
	var tries := 0
	while lv.session.surfaces.goods_of(0, good) == g0 and tries < 260:
		tries += 1
		var want := Vector2i(1 << 30, 0)
		var bd := 1.0e9
		var me := Vector2(lv.player_actor.global_position.x, lv.player_actor.global_position.z)
		for c: Vector2i in ore:
			var top := e.ledger.top(c.x, c.y)
			var d := ((Vector2(c) + Vector2(0.5, 0.5)) * 0.25).distance_to(me)
			if e.material(Vector3i(c.x, top - 1, c.y)) == l.ore and bool(e.may_dig(0, Vector3i(c.x, top - 1, c.y))["ok"]) and d < bd:
				bd = d
				want = c
		if want.x == 1 << 30:
			break
		var aim := Vector3((float(want.x) + 0.5) * 0.25, float(e.ledger.top(want.x, want.y)) * 0.25, (float(want.y) + 0.5) * 0.25)
		if bd > 1.9 or bd < 0.5 or h.target.is_empty():
			for k in 12:
				var p := Vector2(aim.x, aim.z) + Vector2.from_angle(TAU * float(k) / 12.0 + float(tries)) * 1.3
				if absf(lv.world.ground_y_at(p.x, p.y) - aim.y) < 0.7:
					await _stand(lv, p.x, p.y)
					break
		await _look(lv, aim)
		await _strike(lv, h)
	after[l.id] = _left(e, cells, l.ore)
	_ok("DIG", "the pick brings a measure of %s out of it" % good, lv.session.surfaces.goods_of(0, good) > g0, "%d strokes, %s" % [h.strokes - s0, str(h.part)])
	_ok("DIG", "and the %s seam is less by it" % l.id, int(after[l.id]) < int(before[l.id]), "%d cells, then %d" % [before[l.id], after[l.id]])


# ------------------------------------------------------------------ what it pays

## The cells a digger who knows the seam would take, nearest ore first, with the waste he must break to come to it.
## Greedy and without the room his body wants, so nobody does better.
func _best_order(e: ValleyEarth, start: Vector3i, minutes: int, ore: int, r := 26) -> Array[Vector3i]:
	var mins: Dictionary = ValleyEarth.data()["minutes"]
	var y: Dictionary = ValleyEarth.data()["yields"]
	var out: Array[Vector3i] = []
	var gone := {}
	var mat := {}                          # Vector3i -> what is there (the searches ask the same cells again and again)
	var spent := 0
	var front: Array[Vector3i] = []
	for dz in range(-3, 4):
		for dx in range(-3, 4):
			front.append(Vector3i(start.x + dx, e.ledger.top(start.x + dx, start.z + dz), start.z + dz))
	while spent < minutes:
		# Dijkstra by minutes from the open front to the nearest ore; buckets of minutes.
		var cost := {}
		var from := {}
		var buckets: Array = []
		buckets.resize(120)
		for i in 120:
			buckets[i] = []
		for c: Vector3i in front:
			cost[c] = 0
			(buckets[0] as Array).append(c)
		var hit := Vector3i(1 << 30, 0, 0)
		for b in 120:
			var row: Array = buckets[b]
			var i := 0
			while i < row.size() and hit.x == 1 << 30:
				var c: Vector3i = row[i]
				i += 1
				if int(cost[c]) != b:
					continue
				var m := EarthStrata.AIR if gone.has(c) else _mat_of(e, mat, c)
				if m == ore:
					hit = c
					break
				for d: Vector3i in EarthMesher.DIRS:
					var n := c + d
					if absi(n.x - start.x) > r or absi(n.z - start.z) > r or start.y - n.y > 26 or n.y > start.y + 14:
						continue
					var mn := EarthStrata.AIR if gone.has(n) else _mat_of(e, mat, n)
					var w := b
					if mn != EarthStrata.AIR:
						var nm: String = EarthStrata.NAMES[mn]
						w += int(mins.get(nm, mins["rock" if y.has(nm) else "loose"]))
					elif n.y > e.ledger.top(n.x, n.z):
						continue                   # up in the open air
					if w < 120 and w < int(cost.get(n, 1 << 30)):
						cost[n] = w
						from[n] = c
						(buckets[w] as Array).append(n)
			if hit.x != 1 << 30:
				break
		if hit.x == 1 << 30:
			break
		var path: Array[Vector3i] = []
		var at := hit
		while true:
			if not gone.has(at) and e.solid(at):
				path.append(at)
			if not from.has(at):
				break
			at = from[at]
		path.reverse()
		for c: Vector3i in path:
			gone[c] = true
			front.append(c)
			out.append(c)
		spent += int(cost[hit])
		if front.size() > 900:
			front = front.slice(front.size() - 900)
	return out


static func _mat_of(e: ValleyEarth, mat: Dictionary, c: Vector3i) -> int:
	if not mat.has(c):
		mat[c] = e.material(c)
	return mat[c]


## Plain ground: a passage a man can walk, a metre wide and seven cells high, straight into the stone.
func _plain_order(e: ValleyEarth, start: Vector3i) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for i in 140:
		var z := start.z + i
		var fl := maxi(start.y - i, start.y - 20)
		for y in range(fl + 6, fl - 1, -1):
			for x in range(start.x - 2, start.x + 2):
				if e.solid(Vector3i(x, y, z)):
					out.append(Vector3i(x, y, z))
	return out


func _pay(lv: LivingValley, e: ValleyEarth, h: ValleyEarthHand) -> void:
	var land := ValleyLand.of(lv)
	var surf := lv.session.surfaces
	var keep: Dictionary = {}
	print("  board: %s" % str(surf.market.get("price_mult_bp", {})))
	for g: StringName in [&"stone", &"iron", &"luxury"]:
		print("  the buyer pays %d for %s" % [surf.sell_price_for(0, g), g])
	var free := _free_ground(lv, e)
	var spots := {"plain": Vector3i(floori(free.x * 4.0), e.ledger.base_top(floori(free.x * 4.0), floori(free.y * 4.0)), floori(free.y * 4.0))}
	for l: EarthLode in e.lodes:
		var ore: Array = _bare(e, l)[0]
		if not ore.is_empty():
			var m := _mid(ore)
			spots[l.id] = Vector3i(floori(m.x * 4.0), e.ledger.base_top(floori(m.x * 4.0), floori(m.y * 4.0)), floori(m.y * 4.0))
	var best_iron := 0.0
	var worst_hour := 0.0
	for r: Array in [["stone", "stone"], ["red_ore", "iron"], ["pale_ore", "luxury"]]:      # the very first measure, no glut yet, not a cell of waste
		var row: Array = (ValleyEarth.data()["yields"] as Dictionary)[r[0]]
		var mn: Dictionary = ValleyEarth.data()["minutes"]
		var hour := float(surf.sell_price_for(0, StringName(String(r[1])))) * 60.0 / float(int(row[1]) * int(mn.get(r[0], mn["rock"])))
		print("  PAY one measure of %s: %d cells, %.1f copper an hour (honest work %.1f)" % [r[1], row[1], hour, HONEST_CP * 60.0 / DAY_MIN])
		worst_hour = maxf(worst_hour, hour)
	_ok("PAY", "not even the first measure pays more than about twice honest work by the hour", worst_hour <= HONEST_CP / 10.0 * 2.1, "%.1f an hour" % worst_hour)
	for id: String in spots:
		for g0: StringName in [&"stone", &"iron", &"luxury"]:      # what is left of the place before is not this one's pay
			surf.credit_goods(0, g0, -surf.goods_of(0, g0))
		land._reconcile(0)
		h.part = {}
		# A journey's rest between the places: the market forgets.
		for _k in 8:
			land.pass_time(1440)
		await _frames(2)
		var order := _plain_order(e, spots[id]) if id == "plain" else _best_order(e, spots[id], DAY_MIN * DAYS, e.lode(id).ore)
		var days: Array[int] = []
		var goods := {}
		var i := 0
		for day in DAYS:
			var c0 := land._purse(0)
			var owed := 0
			while i < order.size() and owed < DAY_MIN:
				var c := order[i]
				i += 1
				var nm: String = EarthStrata.NAMES[e.material(c)]
				if e.ledger.set_cell(c, EarthStrata.AIR):
					e._touch(c)
					var m0 := h.minutes
					var t0 := land.now_minutes()
					var got := h._take_goods({nm: 1})
					owed += h.minutes - m0 + land.now_minutes() - t0
					for g: String in got:
						goods[g] = int(goods.get(g, 0)) + int(got[g])
			for g: StringName in [&"stone", &"iron", &"luxury"]:
				if surf.goods_of(0, g) > 0:
					land._sell(0, g)
			days.append(land._purse(0) - c0)
			land.pass_time(maxi(0, 1440 - owed))
			await _frames(2)
		var sum := 0
		for d: int in days:
			sum += d
		var a_day := float(sum) / float(DAYS)
		best_iron = maxf(best_iron, a_day)
		print("  PAY %s: %s, %.0f copper a day, %.1f an hour; %s; %d cells of %d" % [id, str(days), a_day, a_day / 10.0, str(goods), i, order.size()])
		if id == "plain":
			_ok("PAY", "plain ground is no trade", a_day < HONEST_CP, "%.0f copper a day of ten hours" % a_day)
		else:
			_ok("PAY", "the %s seam pays, and not more than twice honest work" % id, a_day > HONEST_CP * 0.5 and a_day <= HONEST_CP * 2.0, "%.0f copper a day of ten hours, honest work %.0f" % [a_day, HONEST_CP])
	# Planted: were every cell of ore a measure, the best of them would be far over.
	var y: Dictionary = ValleyEarth.data()["yields"]
	keep = y.duplicate(true)
	y["red_ore"] = ["iron", 1]
	var h1 := h.part.duplicate()
	var got2 := h._take_goods({"red_ore": 40})
	_ok("PAY", "planted: a measure a cell would be told apart", float(int(got2.get("iron", 0)) * surf.sell_price_for(0, &"iron")) * 0.7 > HONEST_CP * 2.0 and 40 * int((ValleyEarth.data()["minutes"] as Dictionary).get("red_ore", 3)) <= DAY_MIN, str(got2))
	y["red_ore"] = keep["red_ore"]
	h.part = h1

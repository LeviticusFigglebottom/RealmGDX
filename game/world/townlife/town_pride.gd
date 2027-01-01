class_name TownPride
extends RefCounted
## Cloud CT (docs/cloud/ct/PRIDES.md): what each town of the open country is proud of, pure. One row of the theme's
## towns/prides.json a town: its trade, a dish, a building, a saint, a quarrel or a beast. No two towns of a country have the same,
## and as few as can be the same sort. The row gives the town's headline and the things to be done only there (TownIdentity), a thing on
## its square with words of its own (TownPrides draws and opens it), what its people say of it and what the neighbours say (SettlementVoice).
## Which town has which follows the world (its trade, houses, walls) and the seed; what a journey once had is kept (`kept`), so
## that a town whose trade changes does not wake up proud of something else.
## RNG: RealmRng STREAM_TWN_LIFE, keys 0x7B00.. (this file's namespace).

const _ThemeData = preload("res://themes/theme_data.gd")
const DATA_SUB := "towns/prides.json"
const SALT := 0x7B00

static var planted_same := false          # tests: every town may have the same


static func doc() -> Dictionary:
	return _ThemeData.int_table(DATA_SUB)


static func word(key: String, args: Dictionary = {}) -> String:
	return TownModel.fill(String((doc().get("words", {}) as Dictionary).get(key, "")), args)


static func rule(key: String) -> float:
	return float((doc().get("rules", {}) as Dictionary).get(key, 0.0))


static func row(id: String) -> Dictionary:
	for r: Dictionary in (doc().get("prides", []) as Array):
		if String(r["id"]) == id:
			return r
	return {}


## The row of a planned town, {} when it has none.
static func of_town(town: Dictionary) -> Dictionary:
	return row(String((town.get("identity", {}) as Dictionary).get("pride", "")))


## How well the row fits, -1 when the town has not what it needs. What the town lives by and what stands there weigh more.
static func score(r: Dictionary, town: Dictionary, bs: Array, neighbour: bool) -> float:
	var nd: Dictionary = r.get("needs", {})
	var have: Array = bs.map(func(b: Dictionary) -> String: return String(b.get("kind", "")))
	var tr: Array = town.get("trades", [])
	var out := 0.0
	if nd.has("trades"):
		if tr.is_empty() or not (nd["trades"] as Array).has(String(tr[0])):
			return -1.0
		out += 1.5
	if nd.has("families"):
		if not (nd["families"] as Array).has(String(town.get("family", ""))):
			return -1.0
		out += 0.3
	if nd.has("kinds"):
		if not (nd["kinds"] as Array).any(func(k: Variant) -> bool: return have.has(String(k))):
			return -1.0
		out += 0.5
	if (nd.get("not_kinds", []) as Array).any(func(k: Variant) -> bool: return have.has(String(k))):
		return -1.0
	for f: Variant in (nd.get("facts", []) as Array):
		if not bool((town.get("facts", {}) as Dictionary).get(String(f), false)):
			return -1.0
		out += 1.5
	if bool(nd.get("neighbour", false)) and not neighbour:
		return -1.0
	return out


## {sid: row} for the planned towns ([{town, businesses}]) that are not the home: `kept` ({sid: id}) first, the others in the list's
## order, each the row that fits best with the seed's own say, a sort already in the country far behind the others.
static func assign(towns: Array, seed: int, kept: Dictionary = {}) -> Dictionary:
	var out: Dictionary = {}
	var used: Dictionary = {}
	var sorts: Dictionary = {}
	var mine: Array = towns.filter(func(e: Dictionary) -> bool: return bool((e["town"] as Dictionary).get("own_people", false)) and not (e["businesses"] as Array).is_empty())
	for e: Dictionary in mine:
		var sid := String((e["town"] as Dictionary)["sid"])
		var r := row(String(kept.get(sid, "")))
		if not r.is_empty() and not used.has(r["id"]):
			out[sid] = r
			used[r["id"]] = true
			sorts[r["sort"]] = int(sorts.get(r["sort"], 0)) + 1
	var rows: Array = doc().get("prides", [])
	for e2: Dictionary in mine:
		var t: Dictionary = e2["town"]
		var sid2 := String(t["sid"])
		if out.has(sid2):
			continue
		var best: Dictionary = {}
		var best_k := -INF
		for r2: Dictionary in rows:
			var sc := score(r2, t, e2["businesses"], mine.size() > 1)
			if sc < 0.0 or (used.has(r2["id"]) and not planted_same):
				continue
			# By the row's name, not its place in the file: a row added later does not turn the others over.
			sc += 4.0 * RealmRng.draw_f01(seed, int(t.get("entity", 0)), RealmRng.STREAM_TWN_LIFE, SALT, String(r2["id"]).hash() & 0xFFFF) if not planted_same else 0.0
			sc -= 3.0 * float(int(sorts.get(r2["sort"], 0)))
			if sc > best_k:
				best_k = sc
				best = r2
		if not best.is_empty():
			out[sid2] = best
			used[best["id"]] = true
			sorts[best["sort"]] = int(sorts.get(best["sort"], 0)) + 1
	return out


## The row's acts for the business that looks after it, their words filled.
static func acts_of(r: Dictionary, args: Dictionary) -> Array:
	return (r["acts"] as Array).map(func(a: Dictionary) -> Dictionary:
		var x: Dictionary = _filled(a, args)
		x["local"] = true
		return x)


static func _filled(v: Variant, args: Dictionary) -> Variant:
	if v is Dictionary:
		var d := {}
		for k: Variant in v:
			d[k] = _filled(v[k], args)
		return d
	if v is Array:
		return (v as Array).map(func(x: Variant) -> Variant: return _filled(x, args))
	return TownModel.fill(v, args) if v is String else v


## What a town says of its neighbour `nb`'s pride, "" when it has none. Two towns that both speak of it say different things.
static func near_line(nb: Dictionary, by: Dictionary) -> String:
	var lines: Array = of_town(nb).get("near", [])
	return "" if lines.is_empty() else TownModel.fill(String(lines[posmod(int(by.get("entity", 0)), lines.size())]), {"near": nb.get("name", "")})


## What the people of `town` may say of their own accord (SettlementVoice): of their own pride, and of their neighbours'.
## [{t, who?, see?, own?}].
static func voices(town: Dictionary, near: Array) -> Array:
	var out: Array = []
	var args := {"town": town.get("name", "")}
	for l: Dictionary in (of_town(town).get("say", []) as Array):
		var x := {"t": TownModel.fill(String(l["t"]), args), "own": true, "known": String(of_town(town).get("ours", of_town(town).get("known", "")))}
		if l.has("who"):
			x["who"] = (l["who"] as Array) + (["youth"] if (l["who"] as Array).has("adult") else [])
		out.append(x)
	for nb: Dictionary in near:
		for n: Variant in (of_town(nb).get("near", []) as Array):
			out.append({"t": TownModel.fill(String(n), {"near": nb.get("name", "")}), "see": true, "who": ["youth", "adult", "elder"]})
	return out


# ------------------------------------------------------------------ where it stands

## Where on the square of `rec` a thing `half` metres wide each way (`deep` from front to back, where it is long and thin) stands: near
## the middle, clear of houses and their doors, of the square's pieces, of `solids` ([Vector3 x, z, r]: dress, pens) and, where it can
## be had, of the streets. {pos: Vector2, yaw}: its front to the middle.
static func spot(rec: Dictionary, half: float, solids: Array = [], deep := 0.0) -> Dictionary:
	var c: Vector2 = rec["pos"]
	var doors: Array = []
	for b: Dictionary in (rec.get("buildings", []) as Array):
		var d: Vector2 = b.get("door", b["pos"])
		var out := d - Vector2(b["pos"])
		doors.append(d + (out.normalized() * 1.5 if out.length() > 0.1 else Vector2.ZERO))
	var r := deep if deep > 0.0 else half
	var in_street := Vector2.INF
	for ring in 26:
		for dv: Vector2 in SettlementPlanner.dodecagon():
			var at := c + dv * (rule("from_m") + r + float(ring))
			var room := true
			var street := false
			for p: Vector2 in along(at, c, half, r):
				if not ValleyLawTowns._clear_of(rec, p, r) or doors.any(func(q: Vector2) -> bool: return q.distance_to(p) < r + 2.2) \
						or solids.any(func(s: Vector3) -> bool: return Vector2(s.x, s.y).distance_to(p) < r + s.z + 0.5):
					room = false
					break
				street = street or (rec.get("streets", []) as Array).any(func(st: Dictionary) -> bool: return SettlementPlanner.poly_dist(p, st["points"]) < float(st.get("half_width", 1.5)) + r + 0.2)
			if not room:
				continue
			if not street:
				return _at(at, c)
			if in_street == Vector2.INF:
				in_street = at
	return _at(in_street, c) if in_street != Vector2.INF else {}


## The middles of the rounds, `r` each, that a thing at `p` with its front to `c` takes up: one, or a row of them where it is long.
static func along(p: Vector2, c: Vector2, half: float, r: float) -> Array[Vector2]:
	var n := maxi(1, ceili(half / r))
	var side := (c - p).normalized().orthogonal()
	var out: Array[Vector2] = []
	for i in n:
		out.append(p + side * ((half - r) * (2.0 * float(i) / float(n - 1) - 1.0) if n > 1 else 0.0))
	return out


static func _at(p: Vector2, c: Vector2) -> Dictionary:
	return {"pos": p, "yaw": atan2(c.x - p.x, c.y - p.y)}


## The dress and the pens of the place `rec` in `design`, as spot() takes them.
static func solids_of(design: RegionDesign, rec: Dictionary) -> Array:
	var out: Array = []
	for st: Dictionary in design.sites:
		if String(st.get("settlement", "")) == String(rec["id"]):
			for q: Dictionary in ((st.get("dress", {}) as Dictionary).get("props", []) as Array):
				var h: Vector2 = q.get("half", Vector2.ONE)
				out.append(Vector3(q["pos"].x, q["pos"].y, maxf(h.x, h.y)))
	for a: Dictionary in SettlementAnimals.plan(rec, design.seed_val):
		out.append(Vector3((a["at"] as Vector2).x, (a["at"] as Vector2).y, float(a["radius_m"]) if bool(a.get("ring", false)) else 0.0))
	return out

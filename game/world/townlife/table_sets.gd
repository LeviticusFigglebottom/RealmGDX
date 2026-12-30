class_name TableSets
extends RefCounted
## What stands on the tables of an inn (cloud CT; the lead: "he looks at it from half a metre, and there stand plain boxes"). Only before
## who sits there: his mug and his food to the hand, bread, cheese, a jug, a candle and a game in the middle for all of one table; by the
## hour, by the people whose house it is, and by its purse. Late the mugs are empty and the food is bones. Pure: the table is felt for by
## `top_at`, so every people's inn answers and no house is asked how it is built. Data: towns/table.json.
## RNG: RealmRng.draw_f01 with the caller's seed and the sitter's key, STREAM_TWN_LIFE; it says only what is drawn, never what happens.

const _ThemeData = preload("res://themes/theme_data.gd")
const DATA_SUB := "towns/table.json"
const SALT := 5210


static func doc() -> Dictionary:
	return _ThemeData.int_table(DATA_SUB)


static func rule(key: String) -> float:
	return float((doc().get("rules", {}) as Dictionary).get(key, 0.0))


static func fare(people: String) -> Dictionary:
	var all: Dictionary = doc().get("peoples", {})
	return all.get(people, all.get("default", {}))


## The meal of the hour `h` ("morning", "day", "" between) and how far it is on, 0 to 1.
static func meal_at(h: float) -> Array:
	for m: Array in (doc().get("rules", {}) as Dictionary).get("meals", []):
		if h >= float(m[0]) and h < float(m[1]):
			return [String(m[2]), (h - float(m[0])) / (float(m[1]) - float(m[0]))]
	return ["", 0.0]


static func dark(at_hour: float) -> bool:
	var h := DayLight.sun_hour(at_hour)
	return h >= rule("dark_from") or h < rule("dark_to")


## How much room a thing takes on the board: its half width in metres.
static func half_of(model: String) -> float:
	return float((doc().get("half_m", {}) as Dictionary).get(model.get_slice("_", 0), 0.1))


## `sitters` [{key, pos (Vector3, the floor under him), yaw}]; `top_at` (Vector2 x, z) -> the height of what is highest there under a man's
## chest, NAN for none. [{model, pos, yaw, key ("" for what is shared)}].
## `day`: nobody eats today what he ate yesterday, nor what his neighbour at the table has, as long as the kitchen knows two dishes.
## `heaped`: a house that sets a full board in the middle of each table while they eat (the Flagon where its hall is worked).
## `small`: the small tables that stand in the room (stands(), InnRoom.measure).
static func plan(sitters: Array, top_at_in: Callable, h: float, people: String, wealth: int, seed: int, day := 0, small: Array = [], heaped := false) -> Array:
	var f := fare(people)
	var wide := float((doc()["stands"] as Dictionary)["half"])
	var top_at := func(p: Vector2) -> float:
		for t: Dictionary in small:
			if p.distance_to(Vector2(t["pos"].x, t["pos"].z)) <= wide:
				return float(t["top"])
		return float(top_at_in.call(p))
	var w := clampi(wealth, 0, 3)
	var meal := meal_at(h)
	var late := h >= rule("late_from") or h < 5.0
	var out: Array = small.map(func(t: Dictionary) -> Dictionary: return {"model": t["model"], "pos": t["pos"], "yaw": t["yaw"], "key": "", "solid": not bool(t["his"])})
	var tables: Array = []                                # [{mid: Vector2, n, y, dir}]
	var turn := -1                                        # one beside the other is served the next dish of the card, and tomorrow each the one after
	for s: Dictionary in sitters:
		turn += 1
		var at := Vector2(s["pos"].x, s["pos"].z)
		var fwd := Vector2(sin(float(s["yaw"])), cos(float(s["yaw"])))
		var right := Vector2(-fwd.y, fwd.x)
		var floor_y: float = s["pos"].y
		var p := Vector2.INF
		var y := NAN
		for reach: float in [rule("reach_m"), rule("reach_m") + 0.12, rule("reach_m") - 0.12]:
			y = float(top_at.call(at + fwd * reach))
			if not is_nan(y) and y - floor_y >= (rule("low_m") if small.is_empty() else 0.4) and y - floor_y <= rule("high_m"):
				p = at + fwd * reach
				break
		if p == Vector2.INF:                               # a bench by the wall, a settle by the fire
			continue
		var id := AiData.key_id(String(s["key"]))
		var draw := func(n: int) -> float: return RealmRng.draw_f01(seed, id, RealmRng.STREAM_TWN_LIFE, SALT + int(h) * 16 + day * 512, n)
		var empty: bool = draw.call(0) < (0.75 if late else 0.2)
		var ware: String = (f["mugs"] as Array)[mini(w, (f["mugs"] as Array).size() - 1)]
		_put(out, "mug_" + ware + ("_e" if empty else ""), p + right * 0.21 + fwd * 0.05, y, float(s["yaw"]) + 0.5 + draw.call(4), s["key"], top_at, [Vector2.ZERO, -right * 0.42, -right * 0.12 + fwd * 0.16, fwd * 0.1, -right * 0.21 - fwd * 0.08, -right * 0.21 - fwd * 0.16])
		if meal[0] != "" and draw.call(1) < rule("eats"):
			var menu: Array = f[meal[0]]
			var card: Array = []
			for m: String in menu.slice(0, maxi(2, w + 1)):
				if not card.has(m):
					card.append(m)
			var dish: String = card[posmod(turn + day, card.size())]
			if float(meal[1]) > 0.35 + 0.6 * draw.call(3):
				dish = "done"
			_put(out, "dish_" + dish, p, y, float(s["yaw"]), s["key"], top_at, [Vector2.ZERO, fwd * 0.06, -right * 0.08])
		var with := {}
		for t: Dictionary in tables:
			if (t["mid"] as Vector2).distance_to(p) < rule("shared_m") and absf(float(t["y"]) - y) < 0.05:
				with = t
		if with.is_empty():
			tables.append({"mid": p + fwd * 0.2, "n": 1, "y": y, "dir": right, "id": id})
		else:
			with["mid"] = ((with["mid"] as Vector2) * float(with["n"]) + p) / float(int(with["n"]) + 1)
			with["n"] = int(with["n"]) + 1
	for t2: Dictionary in tables:
		var mid: Vector2 = t2["mid"]
		var dir: Vector2 = t2["dir"]
		var draw2 := func(n: int) -> float: return RealmRng.draw_f01(seed, int(t2["id"]), RealmRng.STREAM_TWN_LIFE, SALT + 7 + int(h) * 16 + day * 512, n)
		var things: Array = []
		if dark(h):
			things.append("candle_lit")
		if meal[0] != "":
			if heaped:
				things.append("dish_feast")
			things.append_array((f["shared"] as Array).slice(0, 1 if w < 2 and not heaped else 2))
		if int(t2["n"]) >= 2 and not late:
			things.append(f["jug"])
		if int(t2["n"]) >= 2 and h >= rule("games_from") and meal[0] == "" or (int(t2["n"]) >= 2 and late and draw2.call(0) < 0.7):
			things.append((f["games"] as Array)[int(draw2.call(1) * float((f["games"] as Array).size()))])
		var yaw := atan2(dir.x, dir.y)
		for i in things.size():
			var spots: Array = []
			for k in 9:
				var along := dir * 0.13 * float(ceili(k * 0.5)) * (1.0 if k % 2 == 0 else -1.0)
				spots.append(along)
			for k2 in 9:
				spots.append(dir * 0.13 * float(ceili(k2 * 0.5)) * (1.0 if k2 % 2 == 0 else -1.0) + Vector2(-dir.y, dir.x) * 0.1)
			_put(out, things[i], mid, float(t2["y"]), yaw + (draw2.call(2 + i) - 0.5) * 0.7, "", top_at, spots)
	return out


## The small tables of a room: one before each bench place that has none, where the floor under it is free, its neighbour's is a step away and one
## can still go past it. [{model, pos, yaw, top, his: before the place that is left for him}].
static func stands(seats: Array, top_at: Callable, people: String) -> Array:
	var r: Dictionary = doc()["stands"]
	var kind := String(fare(people).get("stand", ""))
	var out: Array = []
	if kind == "" or not r.has(kind):
		return out
	for i in seats.size():
		var s: Dictionary = seats[seats.size() - 1 - i]        # the last place first: it is the one left for him (TownEvening)
		var at := Vector2(s["pos"].x, s["pos"].z)
		var fwd := Vector2(sin(float(s["yaw"])), cos(float(s["yaw"])))
		var side := Vector2(-fwd.y, fwd.x)
		var fl: float = s["pos"].y
		var free := func(p: Vector2) -> bool:
			var y := float(top_at.call(p))
			return not is_nan(y) and absf(y - fl) < 0.12
		var half := float(r["half"])
		for off: Vector2 in [Vector2.ZERO, Vector2(0.1, 0.0), Vector2(0.0, 0.12), Vector2(0.0, -0.12), Vector2(0.1, 0.12), Vector2(0.1, -0.12)]:      # a hand further, a hand aside
			var c := at + fwd * (float(r["at_m"]) + off.x) + side * off.y
			var ok := out.all(func(t: Dictionary) -> bool: return Vector2(t["pos"].x, t["pos"].z).distance_to(c) >= float(r["apart_m"])) \
					and seats.all(func(o: Dictionary) -> bool: return Vector2(o["pos"].x, o["pos"].z).distance_to(c) >= half + 0.14)
			for a: float in [-1.0, 0.0, 1.0]:
				for b: float in [-1.0, 0.0, 1.0]:
					ok = ok and bool(free.call(c + side * a * half + fwd * b * half))
				ok = ok and bool(free.call(at + fwd * float(r["past_m"]) + side * a * half)) and bool(free.call(at + fwd * (float(r["past_m"]) - 0.25) + side * a * half))
			if ok:
				out.append({"model": "stand_" + kind, "pos": Vector3(c.x, fl, c.y), "yaw": snappedf(float(s["yaw"]), PI * 0.5), "top": fl + float(r[kind]), "his": i == 0})
				break
	return out


## Puts `model` at `p`, or at the first of `p` + `tries` where the board bears it whole and nothing stands; not at all where there is no room.
static func _put(out: Array, model: String, p: Vector2, y: float, yaw: float, key: String, top_at: Callable, tries: Array) -> bool:
	var r := half_of(model)
	var edge := rule("edge_m") if model.begins_with("mug_") else 0.0         # a hand's breadth from the edge, where the board is wide enough
	for n in tries.size() * (2 if edge > 0.0 else 1):
		var q: Vector2 = p + tries[n % tries.size()]
		var brim := r * 0.85 + (edge if n < tries.size() else 0.0)
		if out.any(func(x: Dictionary) -> bool: return Vector2(x["pos"].x, x["pos"].z).distance_to(q) < r + half_of(x["model"]) and absf(x["pos"].y - y) < 0.3):
			continue
		var borne := true
		for c: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			var ty := float(top_at.call(q + c * brim))
			borne = borne and not is_nan(ty) and absf(ty - y) < 0.05
		if borne:
			out.append({"model": model, "pos": Vector3(q.x, y, q.y), "yaw": yaw, "key": key})
			return true
	return false

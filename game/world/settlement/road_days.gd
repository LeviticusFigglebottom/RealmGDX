class_name RoadDays
extends RefCounted
## Cloud W (the lead, 25 December: "let the road bring goods, told of beforehand, so that every country has one good round";
## docs/cloud/w/ROAD_DAYS.md). Every few days carters from far off stand in one place of the country. That day its stalls pay well for
## what its neighbours live by, and sell cheap what nobody in the country makes. The places take turns.
##
## Pure and saved nowhere: a function of the seed, the day (the Chronicle's) and the places as they lie (`bind`, with LandWorth's). The one
## price rule stays LandWorth's: it asks `price` last, so the stalls, the waystone, the map and the keepers all say one number.
## Data: data/themes/<theme>/towns/road_days.json.

const REL := "towns/road_days.json"
const _ThemeData = preload("res://themes/theme_data.gd")
const SALT := 0x7D00                   # RealmRng STREAM_TWN_LIFE, this part's keys

## The planted fault (tests): no carts ever come.
static var planted_none := false
static var _order: Array = []          # settlement ids, in the order the carts go round
static var _goods := {}                # settlement id -> the goods it lives by
static var _seed := 0
static var _made := {}                 # visit number -> the visit


static func doc() -> Dictionary:
	return _ThemeData.int_table(REL)


static func bind(by: Dictionary, seed_v: int) -> void:
	_seed = seed_v
	_goods = {}
	_made = {}
	var rows: Array = []
	for sid: int in by:
		_goods[sid] = ((by[sid] as Dictionary).get("goods", []) as Array).filter(func(g: Variant) -> bool: return _loads(String(g)))
		rows.append([RealmRng.draw_f01(seed_v, sid & 0x7fffffff, RealmRng.STREAM_TWN_LIFE, SALT, 0), sid])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]) if float(a[0]) != float(b[0]) else int(a[1]) < int(b[1]))
	_order = rows.map(func(r: Array) -> int: return r[1])


## A good that goes by the cart: one the stalls know, and no fine thing.
static func _loads(g: String) -> bool:
	return ValleySurfaces.BASE_PRICES.has(StringName(g)) and g != String(LandWorth.cfg().get("luxury", ""))


## The visit number `n`: {n, day, sid, buys: [goods], brings: [goods]}; {} without at least two places.
static func visit(n: int) -> Dictionary:
	if _order.size() < 2 or n < 0 or planted_none:
		return {}
	if not _made.has(n):
		var sid: int = _order[n % _order.size()]
		var near: Array = []
		var made := {}
		for o: int in _order:
			for g: String in _goods[o]:
				made[g] = true
				if o != sid and not g in (_goods[sid] as Array) and not near.has(g):
					near.append(g)
		var far: Array = ValleySurfaces.BASE_PRICES.keys().map(func(g2: StringName) -> String: return String(g2)).filter(func(g3: String) -> bool: return _loads(g3) and not made.has(g3))
		_made[n] = {"n": n, "day": int(doc().get("first", 3)) + n * maxi(1, int(doc().get("every", 5))), "sid": sid,
			"buys": _some(near, int((doc()["buys"] as Dictionary)["goods"]), n, 1), "brings": _some(far, int((doc()["brings"] as Dictionary)["goods"]), n, 2)}
	return _made[n]


static func _some(list: Array, k: int, n: int, what: int) -> Array:
	var rows: Array = []
	list.sort()
	for i in list.size():
		rows.append([RealmRng.draw_f01(_seed, n, RealmRng.STREAM_TWN_LIFE, SALT + what, i), list[i]])
	rows.sort()
	return rows.slice(0, k).map(func(r: Array) -> String: return r[1])


## The next visit on or after `day`; {} when none ever comes. The game's days are counted from the world's first, so the carts have gone
## round for years when a journey begins.
static func next(day: int) -> Dictionary:
	var every := maxi(1, int(doc().get("every", 5)))
	return visit(maxi(0, ceili(float(day - int(doc().get("first", 3))) / float(every))))


## The visit that stands in the place `sid` on `day`, {} for none.
static func here(sid: int, day: int) -> Dictionary:
	var v := next(day)
	return v if not v.is_empty() and int(v["day"]) == day and int(v["sid"]) == sid else {}


## The last visit before `day`, {} for none.
static func last(day: int) -> Dictionary:
	var v := next(day)
	return visit(int(v["n"]) - 1) if not v.is_empty() else {}


## LandWorth's last word on a price: `r` as the carts make it in the place `sid` on `day`.
static func price(sid: int, good: String, day: int, r: float) -> float:
	if _order.is_empty() or day < 0:
		return r
	var v := here(sid, day)
	if not v.is_empty():
		if good in (v["buys"] as Array):
			return maxf(r, float((doc()["buys"] as Dictionary)["at"]))
		if good in (v["brings"] as Array):
			return minf(r, float((doc()["brings"] as Dictionary)["at"]))
		return r
	var w := last(day)                 # the stalls are full of it for some days: who bought it there does not sell it back there for a gain
	var b: Dictionary = doc()["brings"]
	if not w.is_empty() and int(w["sid"]) == sid and day - int(w["day"]) <= int(b["after"]) and good in (w["brings"] as Array):
		return minf(r, float(b["after_at"]))
	return r


## The goods that go by the cartload there that day (LandWorth.load_share).
static func by_the_cart(sid: int, good: String, day: int) -> bool:
	var v := here(sid, day)
	return not v.is_empty() and (good in (v["buys"] as Array) or good in (v["brings"] as Array))


## Pieces of `good` the carts have put on the stalls there that day.
static func brought(sid: int, good: String, day: int) -> int:
	var v := here(sid, day)
	return int((doc()["brings"] as Dictionary)["stock"]) if not v.is_empty() and good in (v["brings"] as Array) else 0


## The market record `mk` (ValleySurfaces.open_market) of the place `sid` filled with what they bring and pay with, once a visit.
static func unload(mk: Dictionary, sid: int, day: int) -> void:
	var v := here(sid, day)
	if v.is_empty() or int(mk.get("visit_day", -1)) == day:
		return
	mk["visit_day"] = day
	mk["merchant_coin"] = mini(int(mk["merchant_coin"]) + int(doc().get("purse", 0)), ValleySurfaces.MAX_COIN)      # theme-lint: ok (a key of the market's record)
	for g: String in v["brings"]:
		mk["stock"][StringName(g)] = maxi(int(mk["stock"].get(StringName(g), 0)), brought(sid, g, day))


# ------------------------------------------------------------------ in words

static func word(key: String, args: Dictionary = {}) -> String:
	return VoiceWords.fill(String((doc().get("words", {}) as Dictionary).get(key, "")), args)


static func _list(goods: Array) -> String:
	var w: Array = goods.map(func(g: String) -> String: return ValleySurfaces.display_name(StringName(g)).to_lower())
	return "" if w.is_empty() else String(w[0]) if w.size() == 1 else word("and", {"a": ", ".join(PackedStringArray(w.slice(0, -1))), "b": w[-1]})


## What the board, the keepers and the road post say of the next visit, "" when it is still far off. `where`: the place he asks in;
## `hour`: a visit is over when the carts have gone. `name_of`: settlement id -> its name.
static func told(where: int, day: int, hour: float, name_of: Callable) -> String:
	var v := next(day)
	if not v.is_empty() and int(v["day"]) == day and hour >= float(doc().get("until", 18)):
		v = next(day + 1)
	if v.is_empty() or int(v["day"]) - day > int(doc().get("soon", 5)) or (v["buys"] as Array).is_empty():
		return ""
	var left := int(v["day"]) - day
	var args := {"place": String(name_of.call(int(v["sid"]))), "when": word("today" if left == 0 else ("tomorrow" if left == 1 else "in_days"), {"days": left}),
		"buys": _list(v["buys"]), "brings": word("brings", {"goods": _list(v["brings"])}) if not (v["brings"] as Array).is_empty() else ""}
	return word("here" if left == 0 and int(v["sid"]) == where else "told", args)


## Where the carts stand in the place `rec`: up to `stands` free spots round the middle of its square, [Vector2, ...]: clear of every
## house, of what stands on the square, and of the streets' middle line. `n`: that many instead (the carts' own come first).
static func spots(rec: Dictionary, n := 0) -> Array:
	var out: Array = []
	var c: Vector2 = rec["pos"]
	var gap := float(doc().get("gap_m", 3.2))
	for o: Array in doc().get("at", []):
		var p := c + Vector2(float(o[0]), float(o[1]))
		var free := not out.any(func(q: Vector2) -> bool: return q.distance_to(p) < gap * 1.5)
		for b: Dictionary in rec.get("buildings", []):
			if free:
				free = p.distance_to(b["pos"]) > (b["half"] as Vector2).length() + 1.2 and p.distance_to(b["door"]) > gap
		for q2: Dictionary in rec.get("centre_pieces", []):
			free = free and p.distance_to(q2["pos"]) > gap
		if free:
			out.append(p)
		if out.size() >= (n if n > 0 else int(doc().get("stands", 2))):
			break
	return out

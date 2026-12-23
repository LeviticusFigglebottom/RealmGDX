class_name TownVisitors
extends RefCounted
## Cloud CT, SP's order A110: every seventh day three traders from away stand on Belorgard's cross with goods nobody sells
## there otherwise, and the evening before they are named. The kinds are data (towns/visitors/<id>.json, the same shape as
## a kind of business, so a card, a shelf, two things to do, a thief's, a lord's and a friend's act are TownLife's own);
## town_life.json `visitors` says how many come, which there are, where they may stand and from when they are spoken of.
##
## Who comes is drawn by the week (`who`), so the same three stand there after a load and nothing is saved but what a slot
## did at a stall (TownLifeLog's business record). Nobody comes to a town under siege or with the plague (`stay_away`).
## On any other day there is no stall, no prompt and no body: TownLife.businesses() asks `today` for them.
## RNG: RealmRng STREAM_TWN_LIFE, keys 0x7300.. (this part's namespace).

const PART := "visitors"
const SALT := 0x7300
const NODE := "TownVisitors"

var _spots: Array = []          # Vector3, the free places round the cross
var _spots_key := ""
var _cache_key := ""
var _cache: Array = []
var _drawn := ""
var look: Dictionary = {}       # what stands now, for tests and the PC's pictures: {kind: {pos, yaw}}


static func cfg() -> Dictionary:
	return TownCatalog.top().get("visitors", {}) as Dictionary


static func words(key: String) -> String:
	return String((cfg().get("words", {}) as Dictionary).get(key, ""))


## The kinds that come on the market day of `week` (pure): `per_market` of the order's, another draw each week.
static func who(seed: int, week: int) -> Array[String]:
	var rows: Array = []
	var order: Array = cfg().get("order", []) as Array
	for i in order.size():
		rows.append([RealmRng.draw_f01(seed, 1, RealmRng.STREAM_TWN_LIFE, SALT + i, posmod(week, 1 << 20)), String(order[i])])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var out: Array[String] = []
	for r: Array in rows.slice(0, int(cfg().get("per_market", 3))):
		out.append(String(r[1]))
	return out


## Whether `day` is the walked town's market day (TownRhythm's own reckoning).
static func is_market(seed: int, town: Dictionary, day: int) -> bool:
	return bool(TownRhythm.day_of(seed, town, day, 12.0).get("market_day", false))


static func _week(day: int) -> int:
	return floori(float(day) / 7.0)


static func _kept_away(crises: Array) -> bool:
	return crises.any(func(c: Variant) -> bool: return c in (cfg().get("stay_away", []) as Array))


# ------------------------------------------------------------------ the stalls as businesses

## The visiting traders' business records on day `day` of the valley, [] when none come.
func on_day(tl: Object, lv: Node, day: int) -> Array:
	var town: Dictionary = tl.call(&"town_of", lv, TownLife.VALLEY_SID) as Dictionary
	if town.is_empty() or cfg().is_empty():
		return []
	var seed := TownLife._seed(lv.get(&"session"))
	var away := _kept_away(tl.call(&"crises_at", lv, TownLife.VALLEY_SID) as Array)
	var at := spots(tl, lv)
	var key := "%d:%d:%s:%s" % [seed, day, away, str(at)]
	if key == _cache_key:
		return _cache
	_cache_key = key
	_cache = []
	if not away and is_market(seed, town, day):
		for kid: String in who(seed, _week(day)):
			if _cache.size() < at.size() and not TownCatalog.kind(kid).is_empty():
				var b := TownModel._make(seed, town, kid, 700 + _cache.size(), "visit:" + kid, at[_cache.size()])
				b["visiting"] = true
				_cache.append(b)
	return _cache


## The traders who stand on the cross now: from `up_from` to `down_from` o'clock on market day.
func today(tl: Object, lv: Node) -> Array:
	var hour := TownLife.hour_of(lv)
	if hour < float(cfg().get("up_from", 6)) or hour >= float(cfg().get("down_from", 18)):
		return []
	return on_day(tl, lv, TownLife.today(lv))


## Where a stall can stand: the first of the data's offsets from the cross that no wall, stall or door takes, and apart
## from one another. The same for a journey: the town's boxes do not move.
func spots(tl: Object, lv: Node) -> Array:
	var w: Object = lv.get(&"world")
	var lm: Dictionary = w.call(&"get_landmarks") as Dictionary if w != null and w.has_method(&"get_landmarks") else {}
	var c: Variant = lm.get(String(cfg().get("landmark", "")), null)
	if not (c is Vector3):
		return []
	var ai: Variant = lv.get(&"ai_director")
	var nav: Variant = (ai as Object).get(&"nav") if ai is Object and is_instance_valid(ai) else null
	var key := "%s:%s" % [c, nav != null]
	if key == _spots_key:
		return _spots
	_spots_key = key
	_spots = []
	var taken: Array = ((tl.call(&"valley_town", lv) as Dictionary).get("places", []) as Array).map(func(p: Dictionary) -> Vector3: return p["pos"])
	var places: Object = lv.get(&"places")
	if places != null and places.has_method(&"has_anchor") and bool(places.call(&"has_anchor", "market", "stall_front")):
		for i in int(places.call(&"anchor_count", "market", "stall_front")):
			var f: Vector2 = places.call(&"anchor", "market", "stall_front", i)
			taken.append(Vector3(f.x, 0.0, f.y))
	var gap := float(cfg().get("gap_m", 4.0))
	for o: Array in (cfg().get("at", []) as Array):
		var p := (c as Vector3) + Vector3(float(o[0]), 0.0, float(o[1]))
		var near := func(q: Vector3) -> bool: return Vector2(q.x - p.x, q.z - p.z).length() < gap
		if (nav != null and int((nav as Object).call(&"box_index_at", Vector2(p.x, p.z), 1.5)) >= 0) or taken.any(near) or _spots.any(near):
			continue
		_spots.append(p)
	return _spots


# ------------------------------------------------------------------ the evening before

## "Tomorrow is market day ...", from `eve_from` on the day before one; "" else.
func eve_line(tl: Object, lv: Node) -> String:
	if TownLife.hour_of(lv) < float(cfg().get("eve_from", 16)):
		return ""
	var names := on_day(tl, lv, TownLife.today(lv) + 1).map(func(b: Dictionary) -> String: return "%s (%s)" % [b["name"], (TownCatalog.kind(String(b["kind"])).get("words", {}) as Dictionary).get("noun", "")])
	if names.is_empty():
		return ""
	var last := String(names.pop_back())
	return TownModel.fill(words("eve"), {"who": last if names.is_empty() else words("and") % [", ".join(PackedStringArray(names)), last]})


func extra_body(tl: Object, lv: Node, biz: Dictionary, _st: Dictionary) -> String:
	return eve_line(tl, lv) if String(biz.get("sid", "")) == TownLife.VALLEY_SID and not bool(biz.get("visiting", false)) else ""


# ------------------------------------------------------------------ what stands there

func tick(tl: Object, lv: Node, _dt: float) -> void:
	var here := today(tl, lv)
	var key := ",".join(PackedStringArray(here.map(func(b: Dictionary) -> String: return "%s@%s" % [b["bid"], b["pos"]])))
	if key == _drawn:
		return
	_drawn = key
	look = {}
	var old := lv.get_node_or_null(NODE)
	if old != null:
		old.name = NODE + "Gone"
		old.queue_free()
	if here.is_empty():
		return
	var h := StandIns.make(lv, NODE)
	var c: Vector3 = (lv.get(&"world").call(&"get_landmarks") as Dictionary)[String(cfg()["landmark"])]
	for b: Dictionary in here:
		var at := StandIns.low_ground(lv.get(&"world"), b["pos"], 0.6)
		var out := Vector3(c.x - at.x, 0.0, c.z - at.z).normalized()      # the stall looks at the cross; its keeper behind it
		var yaw := atan2(out.x, out.z)
		var side := Vector3(out.z, 0.0, -out.x)
		look[String(b["kind"])] = {"pos": at, "yaw": yaw}
		h.person(String(b["kind"]), {"role": &"merchant", "wealth": &"common"}, StandIns.low_ground(lv.get(&"world"), at - out * 1.1), yaw, &"idle_look")
		var props: Array = TownCatalog.kind(String(b["kind"])).get("stand", []) as Array
		var where := [Vector3.ZERO, side * 1.5, -side * 1.4, side * 1.6 - out * 1.0]
		for i in mini(props.size(), where.size()):
			h.prop(String(props[i]), StandIns.low_ground(lv.get(&"world"), at + (where[i] as Vector3)), yaw, i == 0)

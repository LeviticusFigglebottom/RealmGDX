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
var _centre := Vector3.ZERO     # the middle of the market square
var _cache_key := ""
var _cache: Array = []
var _drawn := ""
var look: Dictionary = {}       # what stands now, for tests and the PC's pictures: {kind: {pos, yaw}}


static func cfg() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return TownCatalog.top().get("visitors", {}) as Dictionary


static func words(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((cfg().get("words", {}) as Dictionary).get(key, ""))


## The kinds that come on the market day of `week` (pure): `per_market` of the order's, another draw each week.
static func who(seed: int, week: int, n := -1) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var rows: Array = []
	zzt = LoadTrace.zz(zzt, "town_visitors.gd who:37")
	var order: Array = cfg().get("order", []) as Array
	zzt = LoadTrace.zz(zzt, "town_visitors.gd who:38")
	for i in order.size():
		rows.append([RealmRng.draw_f01(seed, 1, RealmRng.STREAM_TWN_LIFE, SALT + i, posmod(week, 1 << 20)), String(order[i])])
	zzt = LoadTrace.zz(zzt, "town_visitors.gd who:40")
	rows.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	zzt = LoadTrace.zz(zzt, "town_visitors.gd who:41")
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "town_visitors.gd who:42")
	for r: Array in rows.slice(0, n if n >= 0 else int(cfg().get("per_market", 3))):
		out.append(String(r[1]))
	zzt = LoadTrace.zz(zzt, "town_visitors.gd who:44")
	return out


## Whether `day` is the walked town's market day (TownRhythm's own reckoning).
static func is_market(seed: int, town: Dictionary, day: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return bool(TownRhythm.day_of(seed, town, day, 12.0).get("market_day", false))


static func _week(day: int) -> int:
	var zzt := Time.get_ticks_usec()
	return floori(float(day) / 7.0)


static func _kept_away(crises: Array) -> bool:
	var zzt := Time.get_ticks_usec()
	return crises.any(func(c: Variant) -> bool: return c in (cfg().get("stay_away", []) as Array))


# ------------------------------------------------------------------ the stalls as businesses

## The visiting traders' business records on day `day` of the valley, [] when none come.
func on_day(tl: Object, lv: Node, day: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var town: Dictionary = tl.call(&"town_of", lv, TownLife.VALLEY_SID) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_visitors.gd on_day:65")
	if town.is_empty() or cfg().is_empty():
		return []
	zzt = LoadTrace.zz(zzt, "town_visitors.gd on_day:67")
	var seed := TownLife._seed(lv.get(&"session"))
	zzt = LoadTrace.zz(zzt, "town_visitors.gd on_day:68")
	var away := _kept_away(tl.call(&"crises_at", lv, TownLife.VALLEY_SID) as Array)
	zzt = LoadTrace.zz(zzt, "town_visitors.gd on_day:69")
	var at := spots(tl, lv)
	zzt = LoadTrace.zz(zzt, "town_visitors.gd on_day:70")
	var fair := TownFair.here_on(tl, lv, day)      # once a season: more of them, each with the one rare thing they own
	zzt = LoadTrace.zz(zzt, "town_visitors.gd on_day:71")
	var key := "%d:%d:%s:%s:%s" % [seed, day, away, str(at), not fair.is_empty()]
	zzt = LoadTrace.zz(zzt, "town_visitors.gd on_day:72")
	if key == _cache_key:
		return _cache
	zzt = LoadTrace.zz(zzt, "town_visitors.gd on_day:74")
	_cache_key = key
	zzt = LoadTrace.zz(zzt, "town_visitors.gd on_day:75")
	_cache = []
	zzt = LoadTrace.zz(zzt, "town_visitors.gd on_day:76")
	if not away and is_market(seed, town, day):
		for kid: String in who(seed, _week(day), int(TownFair.doc().get("traders", 4)) if not fair.is_empty() else -1):
			if _cache.size() < at.size() and not TownCatalog.kind(kid).is_empty():
				var b := TownModel._make(seed, town, kid, 700 + _cache.size(), "visit:" + kid, at[_cache.size()])
				b["visiting"] = true
				if not fair.is_empty():
					b["fair"] = true
				_cache.append(b)
	zzt = LoadTrace.zz(zzt, "town_visitors.gd on_day:84")
	return _cache


## The traders who stand on the cross now: from `up_from` to `down_from` o'clock on market day.
func today(tl: Object, lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var hour := TownLife.hour_of(lv)
	zzt = LoadTrace.zz(zzt, "town_visitors.gd today:90")
	if hour < float(cfg().get("up_from", 6)) or hour >= float(cfg().get("down_from", 18)):
		return []
	zzt = LoadTrace.zz(zzt, "town_visitors.gd today:92")
	return on_day(tl, lv, TownLife.today(lv))


## The fronts of the market's own stalls (the AI's place anchors), and the middle of the square they stand round.
static func _fronts(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "town_visitors.gd _fronts:98")
	var places: Variant = (ai as Object).get(&"places") if ai is Object and is_instance_valid(ai) else null
	zzt = LoadTrace.zz(zzt, "town_visitors.gd _fronts:99")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_visitors.gd _fronts:100")
	if places is Object and bool((places as Object).call(&"has_anchor", "market", "stall_front")):
		var w: Object = lv.get(&"world")
		for i in int((places as Object).call(&"anchor_count", "market", "stall_front")):
			var f: Vector2 = (places as Object).call(&"anchor", "market", "stall_front", i)
			out.append(Vector3(f.x, float(w.call(&"ground_y_at", f.x, f.y)) if w != null and w.has_method(&"ground_y_at") else 0.0, f.y))
	zzt = LoadTrace.zz(zzt, "town_visitors.gd _fronts:105")
	return out


static func _middle(fronts: Array) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var c := Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "town_visitors.gd _middle:110")
	for f: Vector3 in fronts:
		c += f / float(fronts.size())
	zzt = LoadTrace.zz(zzt, "town_visitors.gd _middle:112")
	return c


## Where a stall can stand: the first of the data's offsets from the square's middle that no wall, stall or door takes, and apart
## from one another. The same for a journey: the town's boxes do not move.
func spots(tl: Object, lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "town_visitors.gd spots:119")
	if not (ai is Object) or not is_instance_valid(ai):
		return []
	zzt = LoadTrace.zz(zzt, "town_visitors.gd spots:121")
	var nav: Variant = (ai as Object).get(&"nav")
	zzt = LoadTrace.zz(zzt, "town_visitors.gd spots:122")
	var key := "%d:%s" % [(ai as Object).get_instance_id(), nav != null]
	zzt = LoadTrace.zz(zzt, "town_visitors.gd spots:123")
	if key == _spots_key:
		return _spots
	zzt = LoadTrace.zz(zzt, "town_visitors.gd spots:125")
	var fronts := _fronts(lv)
	zzt = LoadTrace.zz(zzt, "town_visitors.gd spots:126")
	if fronts.is_empty():
		return []
	zzt = LoadTrace.zz(zzt, "town_visitors.gd spots:128")
	_spots_key = key
	zzt = LoadTrace.zz(zzt, "town_visitors.gd spots:129")
	_spots = []
	zzt = LoadTrace.zz(zzt, "town_visitors.gd spots:130")
	var c := _middle(fronts)
	zzt = LoadTrace.zz(zzt, "town_visitors.gd spots:131")
	_centre = c
	zzt = LoadTrace.zz(zzt, "town_visitors.gd spots:132")
	var taken: Array = ((tl.call(&"valley_town", lv) as Dictionary).get("places", []) as Array).map(func(p: Dictionary) -> Vector3: return p["pos"])
	zzt = LoadTrace.zz(zzt, "town_visitors.gd spots:133")
	taken.append_array(fronts)
	zzt = LoadTrace.zz(zzt, "town_visitors.gd spots:134")
	taken.append_array(TownOwn.valley_front(lv))      # a player's own stall may stand there
	zzt = LoadTrace.zz(zzt, "town_visitors.gd spots:135")
	var gap := float(cfg().get("gap_m", 4.0))
	zzt = LoadTrace.zz(zzt, "town_visitors.gd spots:136")
	for o: Array in (cfg().get("at", []) as Array):
		var p := c + Vector3(float(o[0]), 0.0, float(o[1]))
		var near := func(q: Vector3) -> bool: return Vector2(q.x - p.x, q.z - p.z).length() < gap
		if (nav != null and int((nav as Object).call(&"box_index_at", Vector2(p.x, p.z), 1.5)) >= 0) or taken.any(near) or _spots.any(near):
			continue
		_spots.append(p)
	zzt = LoadTrace.zz(zzt, "town_visitors.gd spots:142")
	return _spots


# ------------------------------------------------------------------ the evening before

## "Tomorrow is market day ...", from `eve_from` on the day before one; "" else.
func eve_line(tl: Object, lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	if TownLife.hour_of(lv) < float(cfg().get("eve_from", 16)):
		return ""
	zzt = LoadTrace.zz(zzt, "town_visitors.gd eve_line:151")
	var names := on_day(tl, lv, TownLife.today(lv) + 1).map(func(b: Dictionary) -> String: return "%s (%s)" % [b["name"], (TownCatalog.kind(String(b["kind"])).get("words", {}) as Dictionary).get("noun", "")])
	zzt = LoadTrace.zz(zzt, "town_visitors.gd eve_line:152")
	if names.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "town_visitors.gd eve_line:154")
	var last := String(names.pop_back())
	zzt = LoadTrace.zz(zzt, "town_visitors.gd eve_line:155")
	var who_words := last if names.is_empty() else words("and") % [", ".join(PackedStringArray(names)), last]
	zzt = LoadTrace.zz(zzt, "town_visitors.gd eve_line:156")
	var fair := TownFair.here_on(tl, lv, TownLife.today(lv) + 1)
	zzt = LoadTrace.zz(zzt, "town_visitors.gd eve_line:157")
	return TownFair.eve_words(fair, who_words) if not fair.is_empty() else TownModel.fill(words("eve"), {"who": who_words})


func extra_body(tl: Object, lv: Node, biz: Dictionary, _st: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return eve_line(tl, lv) if String(biz.get("sid", "")) == TownLife.VALLEY_SID and not bool(biz.get("visiting", false)) else ""


# ------------------------------------------------------------------ what stands there

func tick(tl: Object, lv: Node, _dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var here := today(tl, lv)
	zzt = LoadTrace.zz(zzt, "town_visitors.gd tick:168")
	var key := ",".join(PackedStringArray(here.map(func(b: Dictionary) -> String: return "%s@%s" % [b["bid"], b["pos"]])))
	zzt = LoadTrace.zz(zzt, "town_visitors.gd tick:169")
	if key == _drawn:
		return
	zzt = LoadTrace.zz(zzt, "town_visitors.gd tick:171")
	_drawn = key
	zzt = LoadTrace.zz(zzt, "town_visitors.gd tick:172")
	look = {}
	zzt = LoadTrace.zz(zzt, "town_visitors.gd tick:173")
	var old := lv.get_node_or_null(NODE)
	zzt = LoadTrace.zz(zzt, "town_visitors.gd tick:174")
	if old != null:
		old.name = NODE + "Gone"
		old.queue_free()
	zzt = LoadTrace.zz(zzt, "town_visitors.gd tick:177")
	if here.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "town_visitors.gd tick:179")
	var h := StandIns.make(lv, NODE)
	zzt = LoadTrace.zz(zzt, "town_visitors.gd tick:180")
	var c := _centre
	zzt = LoadTrace.zz(zzt, "town_visitors.gd tick:181")
	for b: Dictionary in here:
		var at := StandIns.low_ground(lv.get(&"world"), b["pos"], 0.6)
		var out := Vector3(at.x - c.x, 0.0, at.z - c.z).normalized()      # its back to the middle, the walk before it
		var yaw := atan2(out.x, out.z)
		var side := Vector3(out.z, 0.0, -out.x)
		look[String(b["kind"])] = {"pos": at, "yaw": yaw}
		h.person(String(b["kind"]), {"role": &"merchant", "wealth": &"common"}, StandIns.low_ground(lv.get(&"world"), at - out * 1.1), yaw, &"idle_look")
		var props: Array = TownCatalog.kind(String(b["kind"])).get("stand", []) as Array
		var where := [Vector3.ZERO, side * 1.5, -side * 1.4, side * 1.6 - out * 1.0]
		for i in mini(props.size(), where.size()):
			h.prop(String(props[i]), StandIns.low_ground(lv.get(&"world"), at + (where[i] as Vector3)), yaw, i == 0)

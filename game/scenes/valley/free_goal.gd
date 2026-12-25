extends RefCounted
## The goal line of a man with nothing in hand (QA audit 9: it sent him to the board by the market cross while he stood in
## Evebrook, 600 m from it). It knows where he is:
##   in a town of the country   whoever has something on the mind there (TownMatter: the teller, or the next one of the matter he
##                              has begun), else the house where one asks for work: its tavern, its inn, its hall
##   on the road                the nearest place that wants somebody, when it is nearer than home; else home's own line
##   at home, or no country     home's own line (hud.goal.free)
## read(valley) -> {words, at (Vector3, INF at home), sid}. The compass and the mark follow `at` (ValleyStories._wayfind).
## Reads only; asked anew when he comes to another place, the day turns, or the matter moves. Words: hud.goal.there.*

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const ASK_AT: Array[String] = ["tavern", "inn", "market_hall", "general_shop", "temple"]
const LOOK := 6                     # so many of the nearest places are asked whether they want somebody
const HOME := "home"

static var fault := ""              # tests only: "nowhere" = he is always told of home


static func read(lv: Node) -> Dictionary:
	var home := {"words": ScreenWords.w("hud.goal.free"), "at": Vector3.INF, "sid": HOME}
	var life := ValleyLife.of(lv)
	var tl := (life.provider("townlife") if life != null else null) as TownLife
	var pa: Variant = lv.get(&"player_actor")
	if fault == "nowhere" or tl == null or not WildEncounters.is_country(lv) or not (pa is Node3D) or not is_instance_valid(pa):
		return home
	var at := (pa as Node3D).global_position
	var here := WildEncounters.town_at(lv, at)
	var xz := Vector2(at.x, at.z)
	var rows: Array = tl.towns(lv).filter(func(e: Dictionary) -> bool: return bool((e["town"] as Dictionary).get("own_people", false)))
	if bool(here["in_town"]):
		for e: Dictionary in rows:
			if int((e["town"] as Dictionary)["settlement_id"]) == int(here["town_sid"]):
				var w := _wants(tl, lv, e)
				return w if not w.is_empty() else _ask(e, home)
		return home
	rows = rows.filter(func(e: Dictionary) -> bool: return (e["town"]["centre"] as Vector2).distance_to(xz) < xz.length())
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["town"]["centre"] as Vector2).distance_squared_to(xz) < (b["town"]["centre"] as Vector2).distance_squared_to(xz))
	for e: Dictionary in rows.slice(0, LOOK):
		var w := _wants(tl, lv, e)
		if not w.is_empty():
			var t: Dictionary = e["town"]
			w["words"] = ScreenWords.w("hud.goal.there.road", {"town": String(t["name"]), "who": w["who"], "house": w["house"], "way": way_words(xz, t["centre"])})
			return w
	return home


## Who in the town of `e` wants him now: {words, at, sid, who, house}, {} for nobody.
static func _wants(tl: TownLife, lv: Node, e: Dictionary) -> Dictionary:
	var sid := String((e["town"] as Dictionary)["sid"])
	var key := "%s:%d" % [sid, tl.today(lv)]
	var part := tl.handlers.get("matter", null) as TownMatter
	if part == null:
		return {}
	var rec := part.record(tl, lv, sid)
	var stage := String(rec.get("stage", ""))
	var on: Dictionary = rec
	if stage == "":
		if tl.today(lv) < int(rec.get("rest_until", 0)):
			return {}
		var kept: Dictionary = tl.get_meta(&"free_goal", {})
		if not kept.has(key):                                  # a town's offer follows from the day's world: asked once a day
			if kept.size() > 64:
				kept.clear()
			kept[key] = part._offer(tl, lv, sid)
			tl.set_meta(&"free_goal", kept)
		on = kept[key]
		stage = String(on["stage"])
	elif not TownMatter.ripe(rec, tl.today(lv)):
		return {}
	var bid := String(on.get({"offer": "teller", "taken": "stepper", "stepped": "ender"}.get(stage, ""), ""))
	for b: Dictionary in e["businesses"]:
		if String(b["bid"]) == bid:
			return _said(e, b, "hud.goal.there.wants")
	return {}


static func _ask(e: Dictionary, home: Dictionary) -> Dictionary:
	for kind: String in ASK_AT:
		for b: Dictionary in e["businesses"]:
			if String(b["kind"]) == kind:
				return _said(e, b, "hud.goal.there.ask")
	return home


static func _said(e: Dictionary, b: Dictionary, key: String) -> Dictionary:
	var t: Dictionary = e["town"]
	var p := {"town": String(t["name"]), "who": String(b["keeper"]), "house": String(b["name"])}
	return {"words": ScreenWords.w(key, p), "at": b["pos"], "sid": String(t["sid"]), "who": p["who"], "house": p["house"]}


## "north-west", as the map says it.
static func way_words(from: Vector2, to: Vector2) -> String:
	var d := to - from
	return ScreenWords.w("screen.map.way.%d" % posmod(roundi(rad_to_deg(atan2(d.x, -d.y)) / 45.0), 8))

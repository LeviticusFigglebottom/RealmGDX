extends RefCounted
## The goal line of a man with nothing in hand (QA audit 9: it sent him to the board by the market cross while he stood in
## Evebrook, 600 m from it). It knows where he is, and no more than he can know. The villages' own matters speak first
## (ValleyHamlets.free_goal, cloud MQ: the village the guided road and the board named to him, the matter of the one he is in);
## where they say nothing:
##   in a town of the country   whoever is looking for help there, when he has been told of it (TownMatter.heard, or the next one of the
##                              matter he has begun); else the house where one asks for work: its tavern, inn, hall. Only houses
##                              that are open now; when none is, that the town is shut till morning
##   on the road                the nearest town (their names stand on his map), when it is nearer than home; first one of them he
##                              knows to be looking for help
##   at home, or no country     home's own line (hud.goal.free)
## read(valley) -> {words, at (Vector3, INF at home), sid}. The compass and the mark follow `at` (ValleyStories._wayfind).
## Reads only. Words: hud.goal.there.*

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const ASK_AT: Array[String] = ["tavern", "inn", "market_hall", "general_shop", "temple"]
const LOOK := 6                     # so many of the nearest towns are gone through
const HOME := "home"

static var fault := ""              # tests only: "nowhere" = he is always told of home; "no_villages" = the villages' matters are silent


static func read(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var home := {"words": ScreenWords.w("hud.goal.free"), "at": Vector3.INF, "sid": HOME}
	zzt = LoadTrace.zz(zzt, "free_goal.gd read:25")
	var told := ValleyHamlets.free_goal(lv) if fault == "" else ""
	zzt = LoadTrace.zz(zzt, "free_goal.gd read:26")
	if told != "":
		return {"words": told, "at": ValleyHamlets.free_point(lv, told), "sid": "village"}
	zzt = LoadTrace.zz(zzt, "free_goal.gd read:28")
	var life := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "free_goal.gd read:29")
	var tl := (life.provider("townlife") if life != null else null) as TownLife
	zzt = LoadTrace.zz(zzt, "free_goal.gd read:30")
	var pa: Variant = lv.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "free_goal.gd read:31")
	if fault == "nowhere" or tl == null or not WildEncounters.is_country(lv) or not (pa is Node3D) or not is_instance_valid(pa):
		return home
	zzt = LoadTrace.zz(zzt, "free_goal.gd read:33")
	var at := (pa as Node3D).global_position
	zzt = LoadTrace.zz(zzt, "free_goal.gd read:34")
	var here := WildEncounters.town_at(lv, at)
	zzt = LoadTrace.zz(zzt, "free_goal.gd read:35")
	var xz := Vector2(at.x, at.z)
	zzt = LoadTrace.zz(zzt, "free_goal.gd read:36")
	var rows: Array = tl.towns(lv).filter(func(e: Dictionary) -> bool: return bool((e["town"] as Dictionary).get("own_people", false)))
	zzt = LoadTrace.zz(zzt, "free_goal.gd read:37")
	if bool(here["in_town"]):
		for e: Dictionary in rows:
			if int((e["town"] as Dictionary)["settlement_id"]) == int(here["town_sid"]):
				var w := _wants(tl, lv, e)
				return w if not w.is_empty() else _ask(tl, lv, e)
		return home
	zzt = LoadTrace.zz(zzt, "free_goal.gd read:43")
	rows = rows.filter(func(e: Dictionary) -> bool: return (e["town"]["centre"] as Vector2).distance_to(xz) < xz.length())
	zzt = LoadTrace.zz(zzt, "free_goal.gd read:44")
	if rows.is_empty():
		return home
	zzt = LoadTrace.zz(zzt, "free_goal.gd read:46")
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["town"]["centre"] as Vector2).distance_squared_to(xz) < (b["town"]["centre"] as Vector2).distance_squared_to(xz))
	zzt = LoadTrace.zz(zzt, "free_goal.gd read:47")
	for e: Dictionary in rows.slice(0, LOOK):
		var w := _wants(tl, lv, e)
		if not w.is_empty():
			w["words"] = ScreenWords.w("hud.goal.there.road_wants", {"town": String(e["town"]["name"]), "who": w["who"], "house": w["house"], "way": way_words(xz, e["town"]["centre"])})
			return w
	zzt = LoadTrace.zz(zzt, "free_goal.gd read:52")
	var t: Dictionary = rows[0]["town"]
	zzt = LoadTrace.zz(zzt, "free_goal.gd read:53")
	var c: Vector2 = t["centre"]
	zzt = LoadTrace.zz(zzt, "free_goal.gd read:54")
	return {"words": ScreenWords.w("hud.goal.there.road", {"town": String(t["name"]), "way": way_words(xz, c)}), "at": Vector3(c.x, at.y, c.y), "sid": String(t["sid"])}


## Who in the town of `e` wants him now, as far as he has been told, behind an open door: {words, at, sid, who, house}, {} for nobody.
static func _wants(tl: TownLife, lv: Node, e: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var part := tl.handlers.get("matter", null) as TownMatter
	zzt = LoadTrace.zz(zzt, "free_goal.gd _wants:60")
	if part == null:
		return {}
	zzt = LoadTrace.zz(zzt, "free_goal.gd _wants:62")
	var sid := String((e["town"] as Dictionary)["sid"])
	zzt = LoadTrace.zz(zzt, "free_goal.gd _wants:63")
	var rec := part.record(tl, lv, sid)
	zzt = LoadTrace.zz(zzt, "free_goal.gd _wants:64")
	var on := rec
	zzt = LoadTrace.zz(zzt, "free_goal.gd _wants:65")
	var stage := String(rec.get("stage", ""))
	zzt = LoadTrace.zz(zzt, "free_goal.gd _wants:66")
	if stage == "":
		on = part.heard(tl, lv, sid)
		stage = String(on.get("stage", ""))
	elif not TownMatter.ripe(rec, tl.today(lv)):
		return {}
	zzt = LoadTrace.zz(zzt, "free_goal.gd _wants:71")
	var bid := String(on.get({"offer": "teller", "taken": "stepper", "stepped": "ender"}.get(stage, ""), ""))
	zzt = LoadTrace.zz(zzt, "free_goal.gd _wants:72")
	for b: Dictionary in e["businesses"]:
		if String(b["bid"]) == bid and tl.is_open_now(lv, b):
			return _said(e, b, "hud.goal.there.wants")
	zzt = LoadTrace.zz(zzt, "free_goal.gd _wants:75")
	return {}


static func _ask(tl: TownLife, lv: Node, e: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for kind: String in ASK_AT:
		for b: Dictionary in e["businesses"]:
			if String(b["kind"]) == kind and tl.is_open_now(lv, b):
				return _said(e, b, "hud.goal.there.ask")
	zzt = LoadTrace.zz(zzt, "free_goal.gd _ask:83")
	return {"words": ScreenWords.w("hud.goal.there.shut", {"town": String(e["town"]["name"])}), "at": Vector3.INF, "sid": String(e["town"]["sid"])}


static func _said(e: Dictionary, b: Dictionary, key: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var t: Dictionary = e["town"]
	zzt = LoadTrace.zz(zzt, "free_goal.gd _said:88")
	var p := {"town": String(t["name"]), "who": String(b["keeper"]), "house": String(b["name"])}
	zzt = LoadTrace.zz(zzt, "free_goal.gd _said:89")
	return {"words": ScreenWords.w(key, p), "at": b["pos"], "sid": String(t["sid"]), "who": p["who"], "house": p["house"]}


## "north-west", as the map says it.
static func way_words(from: Vector2, to: Vector2) -> String:
	var zzt := Time.get_ticks_usec()
	var d := to - from
	zzt = LoadTrace.zz(zzt, "free_goal.gd way_words:95")
	return ScreenWords.w("screen.map.way.%d" % posmod(roundi(rad_to_deg(atan2(d.x, -d.y)) / 45.0), 8))

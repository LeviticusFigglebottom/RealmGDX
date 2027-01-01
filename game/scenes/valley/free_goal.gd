extends RefCounted
## The goal line of a man with nothing in hand (QA audit 9: it sent him to the board by the market cross while he stood in
## Evebrook, 600 m from it). It knows where he is, and no more than he can know. The villages' own matters speak first
## (ValleyHamlets.free_goal, cloud MQ: the village the guided road and the board named to him, the matter of the one he is in);
## where they say nothing:
##   in a town of the country   whoever is looking for help there, when he has been told of it (TownMatter.heard, or the next one of the
##                              matter he has begun); else a house whose own card pays for a job at this hour, and that job by its row's
##                              words (QA audit 14, 3: it sent him to a tavern, and no tavern has any); when nobody has one, so it says,
##                              and where people sit who know what goes on. Only houses that are open now; when none is, that the town
##                              is shut till morning
##   on the road                the nearest town (their names stand on his map), when it is nearer than home; first one of them he
##                              knows to be looking for help
##   at home, or no country     home's own line (hud.goal.free)
## read(valley) -> {words, at (Vector3, INF at home), sid}. The compass and the mark follow `at` (ValleyStories._wayfind).
## Reads only. Words: hud.goal.there.*

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const ASK_AT: Array[String] = ["tavern", "inn", "market_hall", "general_shop", "temple"]      # where one hears what goes on
const LOOK := 6                     # so many of the nearest towns are gone through
const HOME := "home"

static var fault := ""              # tests only: "nowhere" = he is always told of home; "no_villages" = the villages' matters are silent;
                                    # "by_kind" = as "no_villages", and work is promised by the kind of house, as it was


static func read(lv: Node) -> Dictionary:
	var home := {"words": ScreenWords.w("hud.goal.free"), "at": Vector3.INF, "sid": HOME}
	var told := ValleyHamlets.free_goal(lv) if fault == "" else ""
	if told != "":
		return {"words": told, "at": ValleyHamlets.free_point(lv, told), "sid": "village"}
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
				return w if not w.is_empty() else _ask(tl, lv, e)
		return home
	rows = rows.filter(func(e: Dictionary) -> bool: return (e["town"]["centre"] as Vector2).distance_to(xz) < xz.length())
	if rows.is_empty():
		return home
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["town"]["centre"] as Vector2).distance_squared_to(xz) < (b["town"]["centre"] as Vector2).distance_squared_to(xz))
	for e: Dictionary in rows.slice(0, LOOK):
		var w := _wants(tl, lv, e)
		if not w.is_empty():
			w["words"] = ScreenWords.w("hud.goal.there.road_wants", {"town": String(e["town"]["name"]), "who": w["who"], "house": w["house"], "way": way_words(xz, e["town"]["centre"])})
			return w
	var t: Dictionary = rows[0]["town"]
	var c: Vector2 = t["centre"]
	return {"words": ScreenWords.w("hud.goal.there.road", {"town": String(t["name"]), "way": way_words(xz, c)}), "at": Vector3(c.x, at.y, c.y), "sid": String(t["sid"])}


## Who in the town of `e` wants him now, as far as he has been told, behind an open door: {words, at, sid, who, house}, {} for nobody.
static func _wants(tl: TownLife, lv: Node, e: Dictionary) -> Dictionary:
	var part := tl.handlers.get("matter", null) as TownMatter
	if part == null:
		return {}
	var sid := String((e["town"] as Dictionary)["sid"])
	var rec := part.record(tl, lv, sid)
	var on := rec
	var stage := String(rec.get("stage", ""))
	if stage == "":
		on = part.heard(tl, lv, sid)
		stage = String(on.get("stage", ""))
	elif not TownMatter.ripe(rec, tl.today(lv)):
		return {}
	var bid := String(on.get({"offer": "teller", "taken": "stepper", "stepped": "ender"}.get(stage, ""), ""))
	for b: Dictionary in e["businesses"]:
		if String(b["bid"]) == bid and tl.is_open_now(lv, b):
			return _said(e, b, "hud.goal.there.wants")
	return {}


static func _ask(tl: TownLife, lv: Node, e: Dictionary) -> Dictionary:
	var best := {}
	var most := 0.0
	for b: Dictionary in (e["businesses"] if fault != "by_kind" else []):
		var offer := paid_job(tl, lv, b)
		if not offer.is_empty() and wage(offer) > most:      # (what pays best by the hour; the first of equals, so that the mark keeps still while he walks)
			best = b
			most = wage(offer)
	if not best.is_empty():
		var job := paid_job(tl, lv, best)
		return _said(e, best, "hud.goal.there.ask", TownIdentity.only_label(String(job["label"])) if bool(job.get("local", false)) else String(job["label"]))
	for kind: String in ASK_AT:
		for b2: Dictionary in e["businesses"]:
			if String(b2["kind"]) == kind and tl.is_open_now(lv, b2):
				return _said(e, b2, "hud.goal.there.ask" if fault == "by_kind" else "hud.goal.there.no_work")
	return {"words": ScreenWords.w("hud.goal.there.shut", {"town": String(e["town"]["name"])}), "at": Vector3.INF, "sid": String(e["town"]["sid"])}


## The job the house `b` pays him for if he asks now, {} for none: a row of its own card that he can choose at this hour, that costs nothing,
## is no wager and ends in coin.
static func paid_job(tl: TownLife, lv: Node, b: Dictionary) -> Dictionary:
	var may := func(a: Dictionary) -> bool: return wage(a) > 0.0
	if not (TownCatalog.kind(String(b["kind"])).get("acts", []) as Array).any(may) and not (b.get("local_acts", []) as Array).any(may):
		return {}
	if not tl.is_open_now(lv, b) or tl.manner_of(lv, b) == "refuse":
		return {}
	var st := TownLifeLog.of(lv.get(&"session")).biz(TownLife._slot(lv), String(b["bid"]))      # (as it stands: state_of would write)
	if tl.banned(st):
		return {}
	for r: Dictionary in TownModel.acts_for(b, tl.act_ctx(lv, b, st)):
		if bool(r["enabled"]) and String(r["role"]) == "acts" and wage(r["act"]) > 0.0:
			return r["act"]
	return {}


## What the act `a` pays by the hour, 0 for one that is no job.
static func wage(a: Dictionary) -> float:
	if int(a.get("cost", 0)) > 0 or a.has("chance") or a.has("handler") or int(a.get("minutes", 0)) <= 0:
		return 0.0
	var cp := 0
	for f: Dictionary in a.get("effects", []):
		if f.get("coin", null) is float or f.get("coin", null) is int:
			cp += int(f["coin"])
	return maxf(0.0, cp * 60.0 / float(a["minutes"]))


static func _said(e: Dictionary, b: Dictionary, key: String, job := "") -> Dictionary:
	var t: Dictionary = e["town"]
	var p := {"town": String(t["name"]), "who": String(b["keeper"]), "house": String(b["name"]), "job": job}
	return {"words": ScreenWords.w(key, p), "at": b["pos"], "sid": String(t["sid"]), "who": p["who"], "house": p["house"], "job": job}


## "north-west", as the map says it.
static func way_words(from: Vector2, to: Vector2) -> String:
	var d := to - from
	return ScreenWords.w("screen.map.way.%d" % posmod(roundi(rad_to_deg(atan2(d.x, -d.y)) / 45.0), 8))

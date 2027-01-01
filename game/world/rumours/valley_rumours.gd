class_name ValleyRumours
extends RefCounted
## Cloud U parts 4/5 (docs/cloud/u/RUMOURS.md, MAP.md): rumours that lead somewhere, and what the map knows. A
## ValleyLife provider ("rumours"); per LivingValley for its own player slot (lv.local_slot); no RNG of its own
## (RumourMill draws on RealmRng STREAM_TRV_NEWS), no player singletons.
##
##   tell(lv, teller)      a teller {kind, id, pos, name, from_place, to_place} says something about a real place near
##                         the town (Y's wild places, nests and grounds, Y's villains, what the player saw on the road);
##                         it is recorded for the slot: RumourBook, the journal, the quest log's rumours, a map mark in
##                         the teller's words (MapKnowledge), the road it lies along as told, danger as heard.
##                         Returns {} or {rumour_id, text, line, mark}. Parts 1 and 2 call it duck-typed.
##   hear_event(lv, ev)    something the player saw ({kind, pos, name?, level?, id?}) becomes a subject others talk of.
##   on the frame          walking reveals the fog round the player and the road underfoot; a high place reveals far;
##                         walking within resolve_m of an open rumour resolves it (true / exaggerated / false: a toast,
##                         a journal line, the mark reworded); unfollowed rumours fade after fade_days.
##   signposts             "[E] Read the signpost" at the junction signposts RoadTraffic's travellers stop at: the roads
##                         that meet there and the places along them go on the map.
##   talk                  ValleyTalk's "Rumours?" topic asks tell() too (talk_choice); a trader sells the valley's map
##                         and a traveller's book (talk_decorate / talk_choice).

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const PlaceBook := preload("res://ui/map/place_book.gd")      # the map's rows; he has been where he stands (the interface lane)
const PROVIDER := "rumours"
const CAND := "rumours:sign:"
const TICK_S := 0.5
const TICKS_PER_DAY := 1440
const ROAD_UNDERFOOT_M := 5.0
const SIGN_ROAD_M := 14.0
const ROAD_OF_TOWN_M := 160.0          # a road that comes this near a town's middle is one of its own
const SIGN_START_M := 40.0             # a road that starts this near the post (the square) is named on it too

var mill: RumourMill = null
var last_told: Dictionary = {}          # the last tell() answer (tests and the doc read it)
var last_resolved: Dictionary = {}      # the last resolved rumour {rid, outcome, words}
var toast_log: Array[String] = []
var subject_count := 0                  # subjects in the last gather (tests)
var journal_log: Array = []            # [{title, answer}]: what went to the journal (answer "" = queued), newest last
var last_sign: Dictionary = {}          # the last signpost read: {cells, marks, roads}

var _acc := 0.0
var _views: Dictionary = {}             # slot -> {cell key: true}: high places already looked out from (not saved)
var _town_y := NAN
var last_walk_m := 0.0                  # cloud SK: the last walk's reveal radius (36 m x scouting.walk_reveal_mult)
var last_lookout_m := 0.0               # cloud SK: the last high place's reveal radius (x scouting.lookout_mult)


func _init() -> void:
	mill = RumourMill.new()


# ------------------------------------------------------------------ readers

static func _session(lv: Node) -> Object:
	return lv.get(&"session") as Object if lv != null else null


static func _slot(lv: Node) -> int:
	return int(lv.get(&"local_slot")) if lv != null else 0


## Cloud SK: a scouting perk of the local slot (SkillBook.fx); 1.0 with no book.
static func scout_mult(lv: Node, key: String) -> float:
	var s := _session(lv)
	var bk := SkillBook.of(s) if s != null else null
	return bk.fx(_slot(lv), key) if bk != null else 1.0


## Cloud SK: the radius the map clears round the walker (`base` x scouting.walk_reveal_mult).
static func walk_m(lv: Node, base: float) -> float:
	return base * scout_mult(lv, "scouting.walk_reveal_mult")


## Cloud SK: a high place's reveal radius (`r` x scouting.lookout_mult).
static func lookout_m(lv: Node, r: float) -> float:
	return r * scout_mult(lv, "scouting.lookout_mult")


static func _tick(lv: Node) -> int:
	var s := _session(lv)
	var ch: Object = s.get(&"chronicle") as Object if s != null else null
	return int(ch.call(&"get_tick")) if ch != null else 0


static func today(lv: Node) -> int:
	return _tick(lv) / TICKS_PER_DAY


static func _seed(lv: Node) -> int:
	var s := _session(lv)
	return int(s.get(&"world_seed")) if s != null else 1


func book(lv: Node) -> RumourBook:
	return RumourBook.of(_session(lv))


func knowledge(lv: Node) -> MapKnowledge:
	return MapKnowledge.of(_session(lv))


func _reg(key: String, dflt: float) -> float:
	return float(mill.reg.get(key, dflt))


func _words(section: String) -> Dictionary:
	return mill.data.get(section, {})


static func _provider(lv: Node, name: String) -> Object:
	var vl := ValleyLife.of(lv)
	return vl.provider(name) if vl != null else null


## The valley's roads as RoadTraffic walks them: id -> {pts: PackedVector2Array, klass}.
static func roads(lv: Node) -> Dictionary:
	var out: Dictionary = {}
	var ad: Variant = lv.get(&"ai_director") if lv != null else null
	var tr: Variant = (ad as Object).get(&"traffic") if ad is Object and ad != null and is_instance_valid(ad) else null
	if tr is Object and tr != null and is_instance_valid(tr):
		var rd: Dictionary = (tr as Object).get(&"roads")
		for id: String in rd.keys():
			out[id] = {"pts": (rd[id] as Dictionary)["pts"], "klass": String((rd[id] as Dictionary).get("klass", "lane"))}
	return out


## The signposts a player can read: the junction signposts RoadTraffic's travellers stop at, the grammar's junction
## signpost vignettes, and the town's waypost where the highroad leaves the square (RealmTravelWaypost3D, when the
## launcher stands one). {pos, kind: signpost, anchor}.
static func signposts(lv: Node) -> Array:
	var out: Array = []
	var w: Variant = lv.get(&"world") if lv != null else null
	var ls: Variant = (w as Object).get(&"landscape") if w is Object and w != null else null
	var sp: Variant = (ls as Object).get(&"site_plan") if ls is Object and ls != null else null
	if sp is Object and sp != null:
		for site: Dictionary in (sp as Object).get(&"sites"):
			if String(site.get("type", "")) == "junction_signpost":
				var p2: Vector2 = site["pos"]
				out.append({"pos": Vector3(p2.x, float((ls as Object).call(&"ground_y_at", p2.x, p2.y)), p2.y), "kind": "signpost", "anchor": String(site.get("id", ""))})
	var n: Node = lv.get_parent() if lv != null else null
	while n != null and not n.has_method(&"get_realm_travel_waypost"):
		n = n.get_parent()
	var post: Variant = n.call(&"get_realm_travel_waypost") if n != null else null
	if post is Node3D and is_instance_valid(post):
		out.append({"pos": (post as Node3D).call(&"get_world_position"), "kind": "signpost", "anchor": "town_waypost"})
	var ad: Variant = lv.get(&"ai_director") if lv != null else null
	var tr: Variant = (ad as Object).get(&"traffic") if ad is Object and ad != null and is_instance_valid(ad) else null
	if tr is Object and tr != null and is_instance_valid(tr) and (tr as Object).has_method(&"stop_roster"):
		for st: Variant in (tr as Object).call(&"stop_roster"):
			if String((st as Dictionary).get("kind", "")) == "signpost":
				var dup := false
				for o: Dictionary in out:
					dup = dup or (o["pos"] as Vector3).distance_to((st as Dictionary)["pos"]) < 3.0
				if not dup:
					out.append(st)
	out.append_array(_country_posts(w as Object))
	return out


## The country's fingerposts (RegionRoadside), each with its item: its arms say what it names.
static func _country_posts(w: Object) -> Array:
	var rs: RegionRoadside = (w.get(&"region") as RegionPager).roadside if w != null and w.get(&"region") is RegionPager else null
	if rs == null:
		return []
	if not rs.has_meta(&"fingerposts") or int(rs.get_meta(&"fingerposts")[0]) != rs.items.size():
		var posts: Array = []
		for it: Dictionary in rs.items:
			if String(it["kind"]) == "signpost":
				var p: Vector2 = it["pos"]
				posts.append({"pos": Vector3(p.x, 0.0, p.y), "kind": "signpost", "anchor": "country", "post": it})
		rs.set_meta(&"fingerposts", [rs.items.size(), posts])
	return rs.get_meta(&"fingerposts")[1]


## The country's roads that come within the houses of `town`.
static func roads_of_town(lv: Node, town: String) -> Array:
	var rl := _provider(lv, "roadlife") as RoadLife
	var at := rl.place_named(town) if rl != null else {}
	var out: Array = []
	var cr := country_roads(lv)
	for id: String in cr:
		if not at.is_empty() and road_dist((cr[id] as Dictionary)["pts"], at["pos"]) < ROAD_OF_TOWN_M:
			out.append(id)
	out.sort()
	return out


static func road_dist(pts: PackedVector2Array, q: Vector2) -> float:
	var best := INF
	for i in range(1, pts.size()):
		best = minf(best, Geometry2D.get_closest_point_to_segment(q, pts[i - 1], pts[i]).distance_to(q))
	return best


static func nearest_road(rds: Dictionary, p: Vector3, within: float) -> String:
	var best := ""
	var bd := within
	var ids: Array = rds.keys()
	ids.sort()
	for id: String in ids:
		var d := road_dist((rds[id] as Dictionary)["pts"], Vector2(p.x, p.z))
		if d < bd:
			bd = d
			best = id
	return best


# ------------------------------------------------------------------ subjects: what is really out there

## Every subject near the town now, with its live truth: {id, topic, level, name, pos, road, source}.
func subjects(lv: Node) -> Array:
	var out: Array = []
	var topics: Dictionary = _words("topics")
	var rds := roads(lv)
	var near := float((_words("way")).get("road_near_m", 30.0))
	var pl: Object = _provider(lv, "places")
	if pl != null and pl.has_method(&"ensure_plan"):
		pl.call(&"ensure_plan", lv)
		var wp: Object = pl.get(&"wp")
		var places: Dictionary = wp.get(&"places") if wp != null else {}
		for p: Dictionary in pl.get(&"plan_list"):
			var e: Dictionary = places.get(String(p["poi"]), {})
			var t := String((topics.get("template", {}) as Dictionary).get(String(e.get("template", "")), ""))
			if t == "":
				continue
			var at: Vector3 = p["pos"]
			out.append({"id": "place:" + String(p["id"]), "topic": t, "level": _place_level(lv, pl, p, e, t), "name": String(e.get("title", p["poi"])),
				"pos": at, "road": nearest_road(rds, at, near), "source": "place"})
		var wn: Object = pl.get(&"wn")
		for n: Dictionary in pl.get(&"nest_list"):
			var id := String(n["id"])
			var kind := String(n["kind"])
			var at: Vector3 = n["pos"]
			var rec: Dictionary = wn.call(&"rec", id) if wn != null else {}
			out.append({"id": "nest:" + id, "topic": String(topics.get(kind, "beasts")), "level": _nest_level(lv, pl, wn, id, kind),
				"name": String((rec.get("words", {}) as Dictionary).get("name", id)), "pos": at, "road": nearest_road(rds, at, near), "source": kind})
	var vl: Object = _provider(lv, "villains")
	if vl != null and vl.has_method(&"spots"):
		var vt: Dictionary = topics.get("villain", {})
		var vnames: Dictionary = topics.get("villain_places", {})
		for sp: Dictionary in vl.call(&"spots", lv):
			if String(sp.get("spot", "")) != "lair":
				continue
			var vid := String(sp.get("vid", ""))
			var vkind := _villain_kind(lv, vid)
			if not vnames.has(vkind):
				continue                     # the outlaws' lair is the bandit camp place itself
			var at: Vector3 = sp["at"]
			out.append({"id": "villain:" + vkind, "topic": String(vt.get(vkind, "villain")), "level": 2, "name": String(vnames[vkind]),
				"pos": at, "road": nearest_road(rds, at, near), "source": "villain"})
	var b := book(lv)
	var d := today(lv)
	var hfade := int(_reg("heard_fade_days", 10))
	var hn := String(topics.get("heard_name", "{road}"))
	if b != null:
		for e: Dictionary in b.heard(_slot(lv), d, hfade):
			if not told_now(String(e.get("kind", "")), TownLife.hour_of(lv)):
				continue
			var at := Vector3(float(e["pos"][0]), 0.0, float(e["pos"][1]))
			var road := nearest_road(rds, at, near)
			var name := String(e.get("name", ""))
			if name == "":
				name = RumourMill.fill(hn, {"road": String((_words("way").get("roads", {}) as Dictionary).get(road, _words("way").get("road_word", "the road")))})
			out.append({"id": "heard:" + String(e["id"]), "topic": String((topics.get("heard", {}) as Dictionary).get(String(e.get("kind", "")), "seen")),
				"level": clampi(int(e.get("level", 2)), 1, 3), "name": name, "pos": at, "road": road, "source": "heard", "says": (topics.get("heard_says", {}) as Dictionary).get(String(e.get("kind", "")), [])})
	for tr: Dictionary in SpellTraces.of(lv).subjects():      # cloud SK magic: what a spell left lying
		tr["road"] = nearest_road(rds, tr["pos"], near)
		out.append(tr)
	out.append_array(_trade_subjects(lv))
	out.append_array(_beast_subjects(lv, rds, near))
	out.append_array(_made_subjects(lv, rds, near))
	_place_in_country(lv, out, near)
	subject_count = out.size()
	return out


## The places under the ground that SiteComposer laid out (SiteMade), at their mouths. The one of topics.made.first is what an innkeeper
## speaks of before anything else. Quiet ones (cleared) are no news.
func _made_subjects(lv: Node, rds: Dictionary, near: float) -> Array:
	var out: Array = []
	var w := lv.get(&"world") as Object
	var region: Object = w.get(&"region") if w != null else null
	var design: Object = region.get(&"design") if region != null else null
	if design == null:
		return out
	var mt: Dictionary = _words("topics").get("made", {})
	var words: Dictionary = {}
	for e: Dictionary in design.get(&"entrances"):
		if not e.has("made"):
			continue
		if words.is_empty():
			words = SiteComposer.data().get("words", {})
		var idea := String(e["made"]).trim_prefix(SiteComposer.HEAD)
		idea = idea.left(idea.rfind("_"))
		var topic := String((mt.get("ideas", {}) as Dictionary).get(idea, ""))
		var name := String((words.get(idea, {}) as Dictionary).get("name", ""))
		if topic == "" or name == "":
			continue
		var m: Vector2 = e["mouth"]
		var at := Vector3(m.x, 0.0, m.y)
		var save := ValleySiteDungeons.save_of(_session(lv))
		var done := save != null and int(save.site_state(String(e["plan_site"])).get("cleared", 0)) == 1
		out.append({"id": "made:" + String(e["plan_site"]), "topic": topic, "level": 0 if done else 2, "name": name, "pos": at,
			"road": nearest_road(rds, at, near), "source": "made", "first": idea == String(mt.get("first", ""))})
	return out


## Cloud U trade (RoadLife.trade_rows): a load that no longer leaves the place that makes it, and one that is dear where it is lacked. Each
## leads to that town's middle, and what he finds there is what its board says that hour.
func _trade_subjects(lv: Node) -> Array:
	var out: Array = []
	var rl := _provider(lv, "roadlife") as RoadLife
	var names: Dictionary = _words("topics").get("trade", {})
	var rows: Array = rl.trade_rows(lv).duplicate() if rl != null and not names.is_empty() else []
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:          # the loudest first: a load that has stopped, then the dearest
		var la := 9 if String(a["why"]) != "" else int(a["level"])
		var lb := 9 if String(b["why"]) != "" else int(b["level"])
		return la > lb or (la == lb and int(a["pair"]["i"]) < int(b["pair"]["i"])))
	for r: Dictionary in rows:
		if out.size() >= int(_words("topics").get("trade_most", 3)):
			break
		var pr: Dictionary = r["pair"]
		var shut := String(r["why"]) != ""
		var kind := "shut" if shut else "dear"
		var town: Dictionary = rl.place_named(String(pr["from_name" if shut else "to_name"]))
		if town.is_empty():
			continue                             # the journey's home: he is told no way to where he lives
		var at: Vector2 = town["pos"]
		out.append({"id": "trade:%s:%d:%s" % [kind, int(pr["to"]), String(pr["good"])], "topic": "trade_" + kind, "level": 2 if shut else int(r["level"]),
			"name": RumourMill.fill(String(names.get(kind, "")), {"ware": String(pr["ware"]), "from": String(pr["from_name"]), "to": String(pr["to_name"])}),
			"pos": Vector3(at.x, 0.0, at.y), "road": "", "source": "trade", "because": trade_because(names, r)})
	return out


## Why a load no longer comes, and who goes without it: the tail of the claim, "" for one that is only dear. Who goes without is said only
## where the board shows it (level).
static func trade_because(names: Dictionary, r: Dictionary) -> String:
	var why := String((names.get("because", {}) as Dictionary).get(String(r["why"]), ""))
	if why == "":
		return ""
	var pr: Dictionary = r["pair"]
	var place := String(r["place"])
	var v := {"there": String(names["there"]) if place == String(pr["from_name"]) else RumourMill.fill(String(names["at"]), {"place": place}), "to": String(pr["to_name"])}
	return RumourMill.fill(why + (String(names["without"]) if int(r["level"]) > 0 else ""), v)


var _where := {}                     # subject id and place -> {road, words, town}
var _where_for := ""


## With the country open: the country's own road each subject lies on, in its words, and the town it lies by.
func _place_in_country(lv: Node, subs: Array, near: float) -> void:
	var cr := country_roads(lv)
	if cr.is_empty():
		return
	var made := ",".join(cr.keys())
	if _where_for != made:
		_where_for = made
		_where.clear()
	for sb: Dictionary in subs:
		var key := "%s|%s" % [sb["id"], str(sb["pos"])]
		if not _where.has(key):                        # a place does not move: looked up once
			var id := nearest_road(cr, sb["pos"], near) if String(sb["road"]) == "" else ""
			_where[key] = {"road": id, "words": String((cr[id] as Dictionary)["words"]) if id != "" else "", "town": town_by(lv, sb["pos"])}
		var at: Dictionary = _where[key]
		if String(at["road"]) != "":
			sb["road"] = at["road"]
			sb["road_words"] = at["words"]
		sb["town"] = at["town"]


## The open country's own roads (RoadLife's records), {} without it.
static func country_roads(lv: Node) -> Dictionary:
	var rl := _provider(lv, "roadlife") as RoadLife
	var out := {}
	if rl == null:
		return out
	var all := rl.roads(lv)
	for id: String in all:
		if bool((all[id] as Dictionary).get("region", false)):
			out[id] = all[id]
	return out


## The town within NEAR_TOWN_M of `p`, by name; "" when none is (or the country is not open).
const NEAR_TOWN_M := 450.0
static func town_by(lv: Node, p: Vector3) -> String:
	var w: Variant = lv.get(&"world") if lv != null else null
	var reg: Variant = (w as Object).get(&"region") if w is Object and w != null else null
	if not (reg is Object) or not is_instance_valid(reg) or not ((reg as Object).get(&"design") is RegionDesign):
		return ""
	var best := ""
	var bd := NEAR_TOWN_M
	for h: Dictionary in ((reg as Object).get(&"design") as RegionDesign).plan.get("hamlets", []):
		var d := (h["pos"] as Vector2).distance_to(Vector2(p.x, p.z))
		if d < bd and String(h.get("name", "")) != "":
			bd = d
			best = String(h["name"])
	return best


const BEASTS_M := 900.0

## The lairs of the lands' own beasts within a walk of him (WildMonsters.plan: they are where they will be met), each with what people
## say of that kind (the theme's monsters/species.json `rumours`). Only of kinds a journey's country number brought.
func _beast_subjects(lv: Node, rds: Dictionary, near: float) -> Array:
	var out: Array = []
	var w: Variant = lv.get(&"world") if lv != null else null
	var wm := (w as Object).get(&"wild_monsters") as WildMonsters if w is Object and is_instance_valid(w) else null
	var who := lv.get(&"player_actor") as Node3D if lv != null else null
	if wm == null or who == null or not wm.enabled():
		return out
	var words: Dictionary = ThemeData.table("monsters/species.json").get("species", {})
	for pl: Dictionary in wm.lairs_about(Vector2(who.global_position.x, who.global_position.z), BEASTS_M):
		var said: Dictionary = words.get(String(pl.species), {})
		var talk := talk_of(said)
		var says: Array = talk.says
		if not wm.is_new_kind(String(pl.species)) or says.is_empty():
			continue
		var at := Vector3((pl.at as Vector2).x, 0.0, (pl.at as Vector2).y)
		out.append({"id": "beast:%d" % int(pl.id), "topic": "beasts", "level": 0 if wm.cleared.has(int(pl.id)) else (1 if int(pl.n) < 2 else 2),
			"name": RumourMill.fill(String((_words("topics")).get("beast_name", "{plural}")), {"plural": String(said.get("plural", said.get("name", ""))).to_lower()}),
			"pos": at, "road": nearest_road(rds, at, near), "source": "beast", "says": says, "plain": talk.plain, "press": talk.press})
	return out


## What people say of a kind of the open country (the theme's monsters/species.json): {says, plain, press}. Each lair is told of once: where
## there is a thing one must know to live through it (`first`), that is what is told, by whoever it is, truly, and before other news.
static func talk_of(said: Dictionary) -> Dictionary:
	var first := String(said.get("first", ""))
	if first != "":
		return {"says": [first], "plain": true, "press": 4.0}
	return {"says": (said.get("rumours", []) as Array).filter(func(l: String) -> bool: return not l.contains("{")), "plain": false, "press": 1.0}      # (one with a slot wants an event to fill it)


## What came in the night is not spoken of before it is light.
static func told_now(kind: String, hour: float) -> bool:
	return kind != "knock" or (hour >= 6.0 and hour < 20.0)


func _villain_kind(lv: Node, vid: String) -> String:
	var r: Object = VillainRoll.of(_session(lv)) if _session(lv) != null else null
	if r == null:
		return ""
	var rec: Dictionary = (r.get(&"villains") as Dictionary).get(vid, {})
	return String(rec.get("kind", ""))


func _place_level(lv: Node, pl: Object, p: Dictionary, e: Dictionary, topic: String) -> int:
	var st: Object = pl.call(&"store", lv)
	var pst: Dictionary = st.call(&"place", String(p["id"])) if st != null else {}
	var d := today(lv)
	var looted := int(pst.get("looted_until", -1)) > d
	var laid := int(pst.get("laid_until", -1)) > d
	match topic:
		"bandits":
			if int(pst.get("cleared_until", -1)) > d:
				return 0
			var occ: bool = bool(pl.call(&"_camp_occupied", lv)) if pl.has_method(&"_camp_occupied") else true
			return 2 if occ else 0
		"haunt":
			return 0 if laid else 1
		"battle":
			return 1 if (laid or looted) else 2
		"shrine":
			var wf: Dictionary = pl.call(&"world_facts", lv) if pl.has_method(&"world_facts") else {}
			return 2 if (int(pst.get("tended_until", -1)) > d or float(wf.get("prosperity", 1.0)) >= 0.35) else 1
		"ruin":
			return 1 if looted else 2
		"wonder":
			return 2 if String(e.get("ritual", "")) != "" else 1
		"work", "dweller":
			return 2
		"host":                                        # as many as really lie there
			var men := int((p.get("site", {}) as Dictionary).get("men", 0))
			return 3 if men >= 800 else (2 if men >= 200 else 1)
	return 1


func _nest_level(lv: Node, pl: Object, wn: Object, id: String, kind: String) -> int:
	if wn == null or not pl.has_method(&"nest_state"):
		return 1
	var ns: Dictionary = pl.call(&"nest_state", lv, id)
	if float(ns.get("n", 0.0)) <= 0.0:
		return 0
	var stage := int(wn.call(&"stage_of", id, ns))
	if kind == "ground":
		return 1 if stage <= 1 else (2 if stage <= 3 else 3)
	return 1 if stage <= 1 else (2 if stage == 2 else 3)


func subject_by_id(lv: Node, id: String) -> Dictionary:
	for sb: Dictionary in subjects(lv):
		if String(sb["id"]) == id:
			return sb
	return {}


# ------------------------------------------------------------------ the contract (PLAN.md)

## A teller says something new about a real place (or retells one, or has nothing). Records it for the slot.
func tell(lv: Node, teller: Dictionary) -> Dictionary:
	var b := book(lv)
	var mk := knowledge(lv)
	if b == null or mk == null:
		return {}
	var slot := _slot(lv)
	var d := today(lv)
	var seed := _seed(lv)
	var kind := String(teller.get("kind", "townsfolk"))
	var tid := String(teller.get("id", kind))
	var n := b.told_today(slot, tid, d)
	var t := teller.duplicate()
	t["kind"] = kind
	t["id"] = tid
	if not (t.get("pos") is Vector3):
		var pa: Variant = lv.get(&"player_actor")
		t["pos"] = (pa as Node3D).global_position if pa is Node3D else Vector3.ZERO
	t["country"] = not country_roads(lv).is_empty()
	t["town"] = town_by(lv, t["pos"])
	if n >= mill.per_day(kind) or not mill.may_tell(seed, tid, d, n, b.open_count(slot)):
		last_told = _retell(lv, b, slot, tid)
		return last_told
	var comp := mill.compose(seed, t, subjects(lv), b.known_subjects(slot), d, n)
	if comp.is_empty():
		last_told = _retell(lv, b, slot, tid)
		return last_told
	var sb: Dictionary = comp["subject"]
	var at: Vector3 = sb["pos"]
	var tick := _tick(lv)
	var row := {"subject": String(sb["id"]), "topic": String(sb["topic"]), "name": String(sb["name"]), "pos": [roundi(at.x), roundi(at.z)],
		"road": String(sb.get("road", "")), "claim_topic": String(comp["claim_topic"]), "claim_level": int(comp["claim_level"]),
		"intended": String(comp["intended"]), "teller_kind": kind, "teller_id": tid, "teller_name": String(teller.get("name", "")),
		"day": d, "tick": tick, "text": String(comp["text"]), "way": String(comp["way"]), "mark": String(comp["mark"])}
	var rid := b.add(slot, row, d, int(_reg("told_keep", 64)))
	mk.mark(slot, {"id": rid, "kind": "rumour", "pos": at, "words": String(comp["mark"]), "source": String(teller.get("name", kind)),
		"truth": String(comp["intended"]), "state": "rumoured", "tick": tick})
	var road := String(sb.get("road", ""))
	if road != "":
		var rds := roads(lv)
		mk.know_road(slot, road, String((rds.get(road, country_roads(lv).get(road, {})) as Dictionary).get("klass", "lane")), "told", tick)
	var dw := mill.danger_weight(String(comp["claim_topic"]))
	if dw > 0.0:
		mk.danger(slot, at, dw * float(comp["claim_level"]) / 3.0, tick, RumourMill.fill(String(_words("danger").get("words", "{claim}")), {"claim": String(comp["text"])}), tid)
	var told: Dictionary = _words("told")
	_journal(lv, RumourMill.cap(RumourMill.fill(String(told.get("journal_title", "{name}")), {"name": String(sb["name"])})), String(comp["line"]))
	_quest_rumour(lv, "rumour:%s" % rid, String(comp["line"]))
	if b.first_ever(slot) or planted_twice:      # he has just been told it: no notice says it again. Only the first time of all, that his map has it now
		_toast(lv, RumourMill.fill(String(told.get("toast_first", "")), {"mark": String(comp["mark"])}))
	last_told = {"rumour_id": rid, "text": String(comp["text"]), "line": String(comp["line"]), "mark": String(comp["mark"]),
		"honesty": String(comp["intended"]), "subject": String(sb["id"])}
	return last_told


## A rumour the player holds already: from the one who told it ("As I told you"), else from somebody else in words of their own.
## LineMemory keeps one wording from two mouths in a day.
func _retell(lv: Node, b: RumourBook, slot: int, tid: String) -> Dictionary:
	var open := b.open_rumours(slot)
	var told: Dictionary = _words("told")
	if open.is_empty():
		return {}
	var r: Dictionary = open[posmod(today(lv) + tid.hash(), open.size())]
	for o: Dictionary in open:
		if String(o.get("teller_id", "")) == tid:
			r = o
			break
	var pool := "retell" if String(r.get("teller_id", "")) == tid else "retell_other"
	var words: Array = told.get(pool, ["{claim}."])
	var lm := LineMemory.of(_session(lv))
	var said := String(lm.pick(slot, "rumour." + pool, words, {"speaker": tid.hash()}).get("text", "")) if lm != null else String(words[0])
	var line := RumourMill.fill(said, {"claim": String(r["text"]), "Way": RumourMill.cap(String(r.get("way", ""))), "way": String(r.get("way", ""))})
	return {"rumour_id": String(r["rid"]), "text": String(r["text"]), "line": line, "mark": String(r["mark"]), "retold": true}


## Something the player saw on the road, so that others can tell of it. True when it is new.
func hear_event(lv: Node, ev: Dictionary) -> bool:
	var b := book(lv)
	if b == null or not (ev.get("pos") is Vector3):
		return false
	var p: Vector3 = ev["pos"]
	var kind := String(ev.get("kind", "seen"))
	var id := String(ev.get("id", "%s:%d:%d:%d" % [kind, roundi(p.x), roundi(p.z), today(lv)]))
	var row := {"id": id, "kind": kind, "pos": [roundi(p.x), roundi(p.z)], "day": today(lv), "name": String(ev.get("name", "")), "level": int(ev.get("level", 2))}
	var fresh := b.hear(_slot(lv), row, int(_reg("heard_cap", 16)))
	var weight := mill.danger_weight(String(((_words("topics")).get("heard", {}) as Dictionary).get(kind, "seen")))
	if fresh and weight > 0.0:
		knowledge(lv).danger(_slot(lv), p, weight, _tick(lv), String(ev.get("words", ev.get("name", kind))), "seen")
	return fresh


# ------------------------------------------------------------------ the frame: walking, seeing, arriving

func on_valley_tick(lv: Node, dt: float) -> void:
	_acc += dt
	if _acc < TICK_S:
		return
	_acc = 0.0
	step(lv)


## One look round (the frame calls it every TICK_S; tests may call it after a walk).
func step(lv: Node) -> void:
	var actor := lv.get(&"player_actor") as Node3D
	var mk := knowledge(lv)
	var b := book(lv)
	if actor == null or not is_instance_valid(actor) or mk == null or b == null:
		return
	var slot := _slot(lv)
	var pos := actor.global_position
	var tick := _tick(lv)
	var view: Dictionary = _words("view")
	last_walk_m = walk_m(lv, float(view.get("walk_m", 36.0)))   # cloud SK: scouting.walk_reveal_mult
	mk.reveal(slot, pos, last_walk_m)
	var rds := roads(lv)
	var under := nearest_road(rds, pos, ROAD_UNDERFOOT_M)
	if under != "":
		mk.know_road(slot, under, String((rds[under] as Dictionary)["klass"]), "walked", tick)
	_look_out(lv, slot, pos)
	_arrive(lv, b, mk, slot, pos)
	_correct(lv, mk, slot, pos)
	PlaceBook.arrive(lv, slot, pos, tick)
	var d := today(lv)
	for rid: String in b.fade(slot, d, int(_reg("fade_days", 7)), int(_reg("resolved_keep", 24))):
		var r := b.rumour(slot, rid)
		mk.confirm(slot, rid, "faded", RumourMill.fill(String((_words("resolve").get("mark", {}) as Dictionary).get("faded", "{Name}")), {"Name": RumourMill.cap(String(r.get("name", ""))), "name": String(r.get("name", ""))}), tick)
	if d * TICKS_PER_DAY == tick or posmod(tick, 60) == 0:
		mk.prune(slot, tick)


static func _ground_y(lv: Node, x: float, z: float) -> float:
	var w: Variant = lv.get(&"world")
	if w is Object and w != null and (w as Object).get(&"region") != null:
		return float(((w as Object).get(&"region") as Object).call(&"ground_y", x, z))      # out there the landscape's height is not the ground
	if w is Object and w != null and (w as Object).get(&"landscape") != null:
		return float(((w as Object).get(&"landscape") as Object).call(&"ground_y_at", x, z))
	return 0.0


## A high place: the higher above the town's square, the farther you see (once per cell per slot a toast).
func _look_out(lv: Node, slot: int, pos: Vector3) -> void:
	if ValleyWorld.in_dungeon(pos) and not planted_deep_view:
		return                    # a dungeon is built far off the country: the height of the ground there is nobody's view (QA AUDIT_10 row 8)
	var view: Dictionary = _words("view")
	if is_nan(_town_y):
		_town_y = _ground_y(lv, 0.0, 0.0)
	var h := _ground_y(lv, pos.x, pos.z) - _town_y
	if h < float(view.get("high_above_m", 10.0)):
		return
	var r := lookout_m(lv, view_m(h))   # cloud SK: scouting.lookout_mult
	last_lookout_m = r
	var cm := float(view.get("cell_m", 32.0))
	var key := "%d:%d" % [floori(pos.x / cm), floori(pos.z / cm)]
	if not _views.has(slot):
		_views[slot] = {}
	if (_views[slot] as Dictionary).has(key):
		return
	(_views[slot] as Dictionary)[key] = true
	if knowledge(lv).reveal(slot, pos, r) > 0 and blind_why(lv, pos, view) == "":
		if new_height(_heights, slot, pos, float(view.get("height_m", 320.0))):
			ValleyFirstHour.tell(lv, String(view.get("toast", "")), "view")   # the map has it either way: paced


## Why nobody sees far from here, "" when one does (the lead: it was said in a dense wood in thick fog): "dark" or "air" (night, fog, rain:
## WeatherActs.sight), "wood" (trees stand round him), "land" (from his eyes the ground is not clear out to far_m in enough directions, or
## does not lie lower there).
static func blind_why(lv: Node, pos: Vector3, view: Dictionary) -> String:
	if planted_sees_all:
		return ""
	var s: Object = lv.get(&"session")
	var minute := RoadLife.now_min(lv)
	if WeatherActs.dark01(fposmod(minute, 1440.0)) > float(view.get("dark_most", 0.5)):
		return "dark"
	if WeatherActs.sight(s) < float(view.get("sight_least", 0.7)):
		return "air"
	if HungryNight.woods_at(lv, pos) > float(view.get("wood_most", 0.3)):
		return "wood"
	return "" if open_sides(func(x: float, z: float) -> float: return _ground_y(lv, x, z), pos, view) >= int(view.get("open_sides", 5)) else "land"


## Of sixteen directions, in how many the eye runs free over the ground out to far_m and the land there lies drop_m lower. Pure.
static func open_sides(ground: Callable, pos: Vector3, view: Dictionary) -> int:
	var eye := float(ground.call(pos.x, pos.z)) + 1.7
	var far := float(view.get("far_m", 240.0))
	var n := 0
	for i in 16:
		var d := Vector2.from_angle(TAU * float(i) / 16.0)
		var free := true
		for k in range(1, 7):
			free = free and float(ground.call(pos.x + d.x * far * k / 6.0, pos.z + d.y * far * k / 6.0)) < eye
		n += int(free and float(ground.call(pos.x + d.x * far, pos.z + d.y * far)) < eye - 1.7 - float(view.get("drop_m", 8.0)))
	return n


var _heights: Dictionary = {}        # slot -> [where he was told of the view]
## The planted fault (tests): true looks out from under the ground too.
static var planted_deep_view := false
## ... and this one asks neither fog, wood nor the lie of the land.
static var planted_sees_all := false


## Is this another height than those he was told of? One hill is told once, however long he walks along its back (QA AUDIT_8: eight times in
## one ride). Remembers it when it is.
static func new_height(told_at: Dictionary, slot: int, pos: Vector3, apart: float) -> bool:
	var at := Vector2(pos.x, pos.z)
	for q: Vector2 in told_at.get(slot, []):
		if q.distance_to(at) < apart:
			(told_at[slot] as Array).append(at)      # the hill goes on: as long as he follows it, it is the same one
			return false
	if not told_at.has(slot):
		told_at[slot] = []
	(told_at[slot] as Array).append(at)
	return true


## How far one sees who stops to look, `h` metres above the town's square (the map page's survey; a high place from high_above_m up).
func view_m(h: float) -> float:
	var view: Dictionary = _words("view")
	var above := float(view.get("high_above_m", 10.0))
	var base := float(view.get("radius_base_m", 90.0))
	if h < above:
		return lerpf(float(view.get("survey_m", 60.0)), base, clampf(h / above, 0.0, 1.0))
	return minf(float(view.get("radius_max_m", 260.0)), base + (h - above) * float(view.get("radius_per_m", 6.0)))


func _arrive(lv: Node, b: RumourBook, mk: MapKnowledge, slot: int, pos: Vector3) -> void:
	var rm := _reg("resolve_m", 22.0)
	var open := b.open_rumours(slot)
	if open.is_empty():
		return
	var subs: Dictionary = {}
	for r: Dictionary in open:
		var at := Vector3(float(r["pos"][0]), 0.0, float(r["pos"][1]))
		if Vector2(at.x - pos.x, at.z - pos.z).length() > rm:
			continue
		if subs.is_empty():
			for sb: Dictionary in subjects(lv):
				subs[String(sb["id"])] = sb
		resolve(lv, String(r["rid"]), subs.get(String(r["subject"]), {}))


## Resolves an open rumour against what is there now (sb: the live subject, {} when it is gone).
func resolve(lv: Node, rid: String, sb: Dictionary) -> String:
	var b := book(lv)
	var mk := knowledge(lv)
	var slot := _slot(lv)
	var r := b.rumour(slot, rid)
	if r.is_empty() or String(r["state"]) != "open":
		return ""
	var t_topic := String(sb.get("topic", r.get("topic", "")))
	var t_level := int(sb.get("level", 0))
	var out := RumourMill.outcome(String(r.get("claim_topic", "")), int(r.get("claim_level", 1)), t_topic, t_level)
	var name := String(r.get("name", ""))
	var truth := mill.truth_text(t_topic, t_level, name)
	var rs: Dictionary = _words("resolve")
	var who := String(r.get("teller_name", ""))
	if who == "":
		who = String(r.get("teller_kind", ""))
	var vars := {"claim": String(r.get("text", "")), "truth": truth, "Teller": RumourMill.cap(who), "teller": who, "name": name, "Name": RumourMill.cap(name)}
	var tick := _tick(lv)
	b.resolve(slot, rid, out, today(lv), int(_reg("resolved_keep", 24)))
	var words := RumourMill.fill(String((rs.get("mark", {}) as Dictionary).get(out, "{Name}")), vars)
	mk.confirm(slot, rid, out, words, tick)
	if mill.danger_weight(t_topic) > 0.0:
		mk.danger(slot, Vector3(float(r["pos"][0]), 0.0, float(r["pos"][1])), mill.danger_weight(t_topic) * float(t_level) / 3.0, tick, truth, "seen")
	_journal(lv, String((rs.get("journal_title", {}) as Dictionary).get(out, "")), RumourMill.fill(String((rs.get("journal_body", {}) as Dictionary).get(out, "")), vars))
	_toast(lv, RumourMill.cap(RumourMill.fill(String((rs.get("toast", {}) as Dictionary).get(out, "")), vars)))
	last_resolved = {"rid": rid, "outcome": out, "words": words, "truth": truth}
	return out


# ------------------------------------------------------------------ signposts (ValleyLife interact)

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var sg: Dictionary = _words("sign")
	var out: Array = []
	var i := 0
	for st: Dictionary in signposts(lv):
		var at: Vector3 = st["pos"]
		if Vector2(at.x - pos.x, at.z - pos.z).length() <= float(sg.get("near_m", 8.0)):
			out.append({"id": CAND + str(i), "pos": Vector3(at.x, pos.y, at.z), "reach": float(sg.get("reach_m", 3.0)), "fixed": true, "sign_pos": at})
		i += 1
	return out


func interact_prompt(_lv: Node, _t: Dictionary) -> String:
	return String(_words("sign").get("prompt", ""))


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	if not String(t.get("id", "")).begins_with(CAND):
		return false
	var at: Vector3 = t.get("sign_pos", t.get("pos", Vector3.ZERO))
	read_signpost(lv, at)
	ValleyWaysDown.at_the_post(lv, at)      # cloud PR: who knows of a way down that lies along these roads sees the page that takes him there
	return true


## Reading a signpost: the roads meeting there and the places along them go on the slot's map.
func read_signpost(lv: Node, at: Vector3) -> Dictionary:
	var sg: Dictionary = _words("sign")
	for st: Dictionary in _country_posts(lv.get(&"world")):
		if Vector2(st["pos"].x - at.x, st["pos"].z - at.z).length() < 0.5:
			return _read_fingerpost(lv, st["post"])
	var rds := roads(lv)
	var named: Array[String] = []
	var ids: Array = rds.keys()
	ids.sort()
	for id: String in ids:
		var pts: PackedVector2Array = (rds[id] as Dictionary)["pts"]
		if road_dist(pts, Vector2(at.x, at.z)) <= SIGN_ROAD_M or pts[0].distance_to(Vector2(at.x, at.z)) <= SIGN_START_M:
			named.append(id)
	var res := _reveal_roads(lv, named, "sign", float(sg.get("place_near_road_m", 40.0)), String(sg.get("mark", "{name}")), "sign")
	var words: Array[String] = []
	var rn: Dictionary = _words("way").get("roads", {})
	for id: String in named:
		words.append(String(rn.get(id, id)))
	var list := ", ".join(words)
	_toast(lv, RumourMill.fill(String(sg.get("toast", "")), {"roads": list}))
	_journal(lv, String(sg.get("journal_title", "")), RumourMill.fill(String(sg.get("journal_body", "")), {"roads": list}))
	res["roads"] = named
	last_sign = res
	return res


## A fingerpost out in the country: what its arms say, the way each points; the roads that meet there go on his map, and
## the places the arms name that are not towns (those the map has).
func _read_fingerpost(lv: Node, post: Dictionary) -> Dictionary:
	var sg: Dictionary = _words("sign")
	var rs: RegionRoadside = (lv.get(&"world") as ValleyWorld).region.roadside
	var mk := knowledge(lv)
	var slot := _slot(lv)
	var pl := _provider(lv, "places") as ValleyPlaces
	var dirs: Array = _words("way")["dir"]
	var said: Array[String] = []
	var roads_done := {}
	var marks := 0
	var cells := 0
	for a: Dictionary in post["arms"]:
		var d: Vector2 = a["dir"]
		var way := String(dirs[posmod(roundi(atan2(d.x, -d.y) / (TAU / 8.0)), 8)])
		if roads_done.has(String(a["road"])):               # one arm, two places
			said[-1] += String(sg["arm_more"]).format({"place": String(a["text"])})
		else:
			said.append(String(sg["arm"]).format({"dir": way, "place": String(a["text"])}))
			roads_done[String(a["road"])] = true
			cells += mk.reveal_line(slot, rs.road_poly[String(a["road"])], float(_words("talk").get("map_reveal_road_m", 40.0)) * 0.5)
		var site := rs.design.sites.find_custom(func(s: Dictionary) -> bool: return String(s["id"]) == String(a["ref"]))
		if site < 0:
			continue
		var p: Vector2 = rs.design.sites[site]["pos"]
		var id := "sign:" + String(a["ref"])
		for row: Dictionary in (pl.plan_list if pl != null else []):
			if Vector2(row["pos"].x, row["pos"].z).distance_to(p) < 15.0:
				id = "sign:" + String(row["id"])
		if mk.mark_of(slot, id).is_empty():
			mk.mark(slot, {"id": id, "kind": "sign", "pos": Vector3(p.x, 0.0, p.y), "words": String(a["place"]), "source": "sign", "state": "known", "tick": _tick(lv)})
			marks += 1
	var list := "; ".join(said)
	var small := SeatWays.post_line(lv, post)      # the seat of the realm and the nearest city, if a road from here goes there: read off now, not planned with the post
	_toast(lv, (RumourMill.fill(String(sg["post_toast"]), {"arms": list}) + " " + small).strip_edges())
	_journal(lv, String(sg.get("journal_title", "")), (RumourMill.fill(String(sg["post_body"]), {"arms": list}) + " " + small).strip_edges())
	last_sign = {"cells": cells, "marks": marks, "arms": said, "small": small}
	return last_sign


## Roads (and a band either side) onto the map, and the places along them as known marks.
func _reveal_roads(lv: Node, ids: Array, how: String, place_m: float, mark_tpl: String, kind: String) -> Dictionary:
	var mk := knowledge(lv)
	var slot := _slot(lv)
	var rds := roads(lv)
	rds.merge(country_roads(lv))
	var tick := _tick(lv)
	var cells := 0
	var marks := 0
	for id: String in ids:
		if not rds.has(id):
			continue
		mk.know_road(slot, id, String((rds[id] as Dictionary)["klass"]), how, tick)
		cells += mk.reveal_line(slot, (rds[id] as Dictionary)["pts"], float(_words("talk").get("map_reveal_road_m", 40.0)) * 0.5)
	for sb: Dictionary in subjects(lv):
		if String(sb["source"]) == "heard" or not (String(sb.get("road", "")) in ids):
			continue
		var p: Vector3 = sb["pos"]
		if road_dist((rds[String(sb["road"])] as Dictionary)["pts"], Vector2(p.x, p.z)) > place_m:
			continue
		var id := kind + ":" + String(sb["id"])
		if not mk.mark_of(slot, id).is_empty():
			continue
		mk.mark(slot, {"id": id, "kind": kind, "pos": p, "words": RumourMill.fill(mark_tpl, {"name": String(sb["name"])}), "source": kind, "state": "known", "tick": tick})
		marks += 1
	return {"cells": cells, "marks": marks}


# ------------------------------------------------------------------ talk (ValleyTalk: two listed one-line hooks)

## The resident in talk as a teller {kind, id, pos, name}. {} when the talk is not with a walked resident.
func teller_of_talk(talk: Object) -> Dictionary:
	var host: Node = talk.get(&"host") as Node
	var key := String(talk.get(&"talking_key"))
	if talk is SettlementTalk:
		return _land_teller(talk as SettlementTalk, key)
	var ai: Variant = host.get(&"ai_director") if host != null else null
	var res: Object = (ai as Object).get(&"residents") as Object if ai is Object and ai != null and is_instance_valid(ai) else null
	if res == null or key == "":
		return {}
	var a: Object = res.call(&"agent", key)
	if a == null:
		return {}
	var role := String((a.get(&"person") as Dictionary).get("role", ""))
	return {"kind": mill.teller_kind_of_role(role, String(a.get(&"age"))), "id": "resident:" + key, "pos": a.get(&"pos"), "name": String(a.get(&"speaker"))}


static var planted_mute_land := false    # op_lint: static ok, tests only (test_rumours_land): as it was, nobody outside Belorgard had a tale of a place

## The same for somebody of a town, village or hamlet of the country. Who keeps its inn is no thing of its card alone: asked in the street
## he has his tales too.
func _land_teller(talk: SettlementTalk, key: String) -> Dictionary:
	var cr := talk.crowd()
	var a := cr.agent(key) if cr != null and key != "" and not planted_mute_land else null
	if a == null:
		return {}
	return {"kind": mill.teller_kind_of_role(String(a.r.get("role", "")), a.age), "id": "land:" + key, "pos": a.pos, "name": a.name, "town": _land_town(talk)}


static func _land_town(talk: Object) -> String:
	return String((talk as SettlementTalk)._place_rec().get("name", "")) if talk is SettlementTalk else ""


static func of_talk(talk: Object) -> ValleyRumours:
	var host: Node = talk.get(&"host") as Node if talk != null else null
	return _provider(host, PROVIDER) as ValleyRumours if host != null else null


## ValleyTalk._scene_choice hook: "topic:rumours" adds the teller's rumour to the town's own rumours; "rumours:map"
## and "rumours:tales" buy from a trader. {} when this is not ours (the talk goes on as before).
static func talk_choice(talk: Object, choice: String) -> Dictionary:
	var self_r := of_talk(talk)
	if self_r == null:
		return {}
	return self_r._talk_choice(talk, choice)


static var planted_untold := false     # op_lint: static ok, tests only (test_rumours_journey RJ4): as it was, the menu knew nothing of these tales
var _tale_for := ""
var _tale := false

## ValleyTalk.menu_ctx "more_news": the one he speaks with has a place to tell him of now, so that the talk's menu asks for the news (the
## service knows only what has happened in the town). Nothing is told and nothing is drawn: RumourMill's draws count by day and teller.
static func has_tale(talk: Object) -> bool:
	var r := of_talk(talk)
	if r == null or planted_untold:
		return false
	var lv := talk.get(&"host") as Node
	var b := r.book(lv)
	var t := r.teller_of_talk(talk)
	if b == null or t.is_empty():
		return false
	var slot := _slot(lv)
	var d := today(lv)
	var tid := String(t["id"])
	var n := b.told_today(slot, tid, d)
	var open := b.open_count(slot)
	var key := "%d:%s:%d:%d:%d" % [slot, tid, d, n, open]
	if key != r._tale_for:                       # asked at every page of a talk; what is there to tell changes with what was told
		r._tale_for = key
		t["country"] = not country_roads(lv).is_empty()
		t["town"] = town_by(lv, t["pos"])
		r._tale = n < r.mill.per_day(String(t["kind"])) and r.mill.may_tell(_seed(lv), tid, d, n, open) and not r.mill.compose(_seed(lv), t, r.subjects(lv), b.known_subjects(slot), d, n).is_empty()
	return r._tale


static var planted_twice := false      # op_lint: static ok, tests only (test_rumour_ends RE1): a notice says it again, as it did
const ANSWER_DAYS := 14                # so long whoever told him of a place asks after it

## ValleyTalk, as a talk opens: he has been where this one sent him, and they hear from him how it was, once. (The rumour's end is told by
## somebody, not by a notice alone.) Nothing beside a graver word that somebody has for him today.
static func was_there(talk: Object, out: Dictionary, npc: int) -> Dictionary:
	var self_r := of_talk(talk)
	if self_r == null or bool(out.get("closed", false)) or OneVoice.spoken(out):
		return out
	var host := talk.get(&"host") as Node
	var b := self_r.book(host)
	var teller := self_r.teller_of_talk(talk)
	if b == null or teller.is_empty():
		return out
	var r := b.to_answer(_slot(host), String(teller["id"]), today(host), ANSWER_DAYS)
	if r.is_empty():
		return out
	r["answered"] = 1
	var pool: Array = (self_r._words("answer") as Dictionary).get(String(r["state"]), [])
	if pool.is_empty():
		return out
	var lines: Array = (out.get("lines", []) as Array).duplicate()
	lines.append({"who": npc, "text": RumourMill.fill(String(pool[posmod(String(r["rid"]).hash(), pool.size())]), {"name": String(r.get("name", "")), "claim": String(r.get("text", ""))}), "kind": "rumour_end"})
	out["lines"] = lines
	return out


func _talk_choice(talk: Object, choice: String) -> Dictionary:
	var host: Node = talk.get(&"host") as Node
	var svc: Object = talk.call(&"_service")
	var npc := int(talk.get(&"talking"))
	var pid := int(talk.call(&"_player_person"))
	if svc == null or npc == 0:
		return {}
	var teller := teller_of_talk(talk)
	var lines: Array = []
	var menu: Array = []
	if choice == "topic:rumours":
		var resp: Dictionary = svc.call(&"choose", pid, npc, choice)
		lines = (resp.get("lines", []) as Array).duplicate(true)
		menu = resp.get("menu", [])
		# No more than he can take in, and than the page holds (DialoguePanel.MAX_LINES): three pieces of news to an answer. What finds no
		# room is not told yet; he hears it when he asks again.
		var room := news_room(lines)
		if not teller.is_empty() and room > 0:
			var r := tell(host, teller)
			if not r.is_empty():
				lines.append({"who": npc, "text": String(r["line"]), "kind": "rumour"})
				room -= 1
		var claim := ValleyMatters.claim_news(host, String(talk.get(&"talking_key"))) if room > 0 and not (talk is SettlementTalk) else ""      # who wants the realm's chair, by name: after this he can ask what others think of them
		if claim != "":
			lines.append({"who": npc, "text": claim, "kind": "rumour"})
			room -= 1
		# cloud DB: what the town says of its bosses (a weakness heard is learnt; a dragon's raids; how one ended)
		var sess := _session(host)
		var bl := DbBossTalk.tell(sess, _slot(host), int(sess.get(&"active_settlement_id")) if sess != null else 0,
			String(teller.get("id", "talk:%d" % npc))) if sess != null and room > 0 else {}
		if not bl.is_empty() and String(bl.text) != "":
			lines.append({"who": npc, "text": String(bl.text), "kind": "rumour", "boss_site": String(bl.site_id)})
		return {"npc": npc, "player": pid, "speaker": _speaker_of(talk, npc), "lines": lines, "menu": menu, "closed": bool(resp.get("closed", false)), "outcome": "rumour"}
	if choice == "rumours:map" or choice == "rumours:tales" or choice == "rumours:" + OTHER_BOOK:
		var ware := choice.trim_prefix("rumours:")
		lines.append({"who": npc, "text": buy(host, ware, false, _land_town(talk)), "kind": "trade"})
		var c: Dictionary = DialogueContext.build(talk.call(&"_store"), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
		var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
		menu = svc.call(&"_menu", pid, npc, c, sess)
		return talk_decorate(talk, {"npc": npc, "player": pid, "speaker": _speaker_of(talk, npc), "lines": lines, "menu": menu, "closed": false, "outcome": "trade"}, npc)
	return {}


static func _speaker_of(talk: Object, npc: int) -> String:
	return String((talk.call(&"_store") as Object).call(&"display_name", npc))


## ValleyTalk._decorate hook: a teller who sells (the teller table's `sells`: the innkeeper, a trader) offers the
## valley's map and a traveller's book.
static func talk_decorate(talk: Object, out: Dictionary, _npc: int) -> Dictionary:
	var self_r := of_talk(talk)
	if self_r == null or bool(out.get("closed", false)):
		return out
	var teller := self_r.teller_of_talk(talk)
	if teller.is_empty() or not bool(self_r.mill.teller_row(String(teller.get("kind", ""))).get("sells", false)):
		return out
	var tk: Dictionary = self_r._words("talk")
	var town := _land_town(talk)
	var menu: Array = (out.get("menu", []) as Array).duplicate()
	for row: Dictionary in menu:
		if String(row.get("id", "")).begins_with("rumours:"):
			return out
	var at := menu.size()
	for i in menu.size():
		if String((menu[i] as Dictionary).get("id", "")) == "farewell":
			at = i
			break
	if town == "":                       # (the traveller's book is of Belorgard's valley)
		menu.insert(at, {"id": "rumours:tales", "label": RumourMill.fill(String(tk.get("tales_label", "")), {"price": int(tk.get("tales_price", 6))})})
	if town == "" or not (self_r.book(talk.get(&"host") as Node).slot(int(talk.get(&"player_slot")))["bought"] as Dictionary).has("map:" + town):
		menu.insert(at, {"id": "rumours:map", "label": RumourMill.fill(String(tk.get("map_label" if town == "" else "land_map_label", "")), {"price": int(tk.get("map_price", 12)), "town": town})})
	var other := _other_book(self_r, talk.get(&"host") as Node)   # cloud MQ G025: these years told by the other side
	if not other.is_empty():
		menu.insert(at + (2 if town == "" else 0), {"id": other["id"], "label": ScreenWords.w("talk.menu.other_book", {"price": VoiceWords.money(ChroniclerShelf.price())})})      # (he has not seen its title: it is in the journal when he has it)
	out["menu"] = menu
	return out


const OTHER_BOOK := "other_side"
const NEWS_MOST := 3
static var planted_all_at_once := false      # op_lint: static ok, tests only (test_news_asked_for NA1): everything there is, in one breath


## How much more news goes into an answer that has these lines already.
static func news_room(lines: Array) -> int:
	return 9 if planted_all_at_once else maxi(0, NEWS_MOST - lines.filter(func(l: Dictionary) -> bool: return String(l.get("kind", "")) == "rumour").size())


## Cloud MQ G025: the row that sells the other side's book of these years (ChroniclerShelf.offer). {} when there is none.
static func _other_book(self_r: ValleyRumours, lv: Node) -> Dictionary:
	var o := ChroniclerShelf.offer(_session(lv), _slot(lv))
	if o.is_empty():
		return {}
	var surf: Object = _session(lv).get(&"surfaces") as Object
	var broke := surf == null or int(surf.call(&"coin_of", _slot(lv))) < int(o["price"])  # theme-lint: ok (ValleySurfaces API name)
	var sale := ChroniclerVoice.section("sale")
	return {"id": "rumours:" + OTHER_BOOK, "text": String(sale.get("label", "")).format({"title": o["title"], "name": o["name"], "price": VoiceWords.money(int(o["price"]))}),
		"enabled": not broke, "hint": String(self_r._words("talk").get("broke", "")) if broke else String(sale.get("hint", ""))}


func _buy_other_book(lv: Node) -> String:
	var s := _session(lv)
	var slot := _slot(lv)
	var sale := ChroniclerVoice.section("sale")
	var surf: Object = s.get(&"surfaces") as Object if s != null else null
	if surf == null or int(surf.call(&"coin_of", slot)) < ChroniclerShelf.price():  # theme-lint: ok (ValleySurfaces API name)
		return String(_words("talk").get("broke", ""))
	var bk := ChroniclerShelf.take(s, slot)
	if bk.is_empty():
		return String(sale.get("owned", ""))
	surf.call(&"credit_coin", slot, -ChroniclerShelf.price())  # theme-lint: ok (ValleySurfaces API name)
	var wallet: Object = s.get(&"purse") as Object  # theme-lint: ok (ValleySession field name)
	if wallet != null:
		wallet.call(&"reconcile", slot)
	var args := {"title": String(bk["title"]), "name": String((bk["writer"] as Dictionary)["name"]), "home": String((bk["writer"] as Dictionary)["home"])}
	_journal(lv, String(sale.get("journal_title", "")).format(args), String(sale.get("journal_body", "")).format(args))
	_toast(lv, String(sale.get("toast", "")).format(args))
	return String(RealmRng.pick_from(sale.get("bought", [""]), _seed(lv), int((bk["writer"] as Dictionary)["id"]), RealmRng.STREAM_CNT_TEXT, today(lv), 5))


## The market stall's card (ValleyDeedsPresenter.open_stall): the row that sells the valley's map, at the innkeeper's
## price and under the same choice id. [] once this slot has it, or where nobody sells it.
static func stall_choices(lv: Node) -> Array:
	var self_r := _provider(lv, PROVIDER) as ValleyRumours
	if self_r == null or self_r.book(lv) == null or not bool(self_r.mill.teller_row("pedlar").get("sells", false)):
		return []
	var slot := _slot(lv)
	var more := _other_book(self_r, lv)
	var rows: Array = [more] if not more.is_empty() else []
	if (self_r.book(lv).slot(slot)["bought"] as Dictionary).has("map"):
		return rows
	var tk: Dictionary = self_r._words("talk")
	var price := int(tk.get("map_price", 12))
	var s := _session(lv)
	var surf: Object = s.get(&"surfaces") as Object if s != null else null
	var held := int(surf.call(&"coin_of", slot)) if surf != null else 0  # theme-lint: ok (ValleySurfaces API name)
	return [{"id": "rumours:map", "text": RumourMill.fill(String(tk.get("map_label", "")), {"price": price}), "enabled": held >= price,
		"hint": String(tk.get("map_hint" if held >= price else "broke", ""))}] + rows


## The same wares for a window with prices: [{id, name, price, about}].
static func stall_papers(lv: Node) -> Array:
	var self_r := _provider(lv, PROVIDER) as ValleyRumours
	var out: Array = []
	for c: Dictionary in stall_choices(lv):
		if String(c["id"]) == "rumours:map":
			out.append({"id": "rumours:map", "name": ScreenWords.w("items.stall.map"), "price": int(self_r._words("talk").get("map_price", 12)), "about": ScreenWords.w("items.stall.map_about"), "icon": "letter"})
		else:
			var o := ChroniclerShelf.offer(_session(lv), _slot(lv))
			out.append({"id": String(c["id"]), "name": String(o["title"]), "price": int(o["price"]), "about": ScreenWords.w("items.stall.book_about", {"name": String(o["name"])}), "icon": "book"})
	return out


## The stall card's choice pressed: the same sale as in talk (buy). Returns what the trader says.
static func stall_buy(lv: Node, choice: String) -> String:
	var self_r := _provider(lv, PROVIDER) as ValleyRumours
	return self_r.buy(lv, choice.trim_prefix("rumours:"), true) if self_r != null and choice in ["rumours:map", "rumours:" + OTHER_BOOK] else ""


## Buys a ware from a trader for this slot: "map" (the roads out of town and what lies along them) or "tales" (the
## farthest places, marked). `copied`: a stall's quick copy, with one place set down wrong (_misplace). Returns the
## trader's answer. `town`: sold in that town of the country, and then the sheet is of the roads that meet there; each town has its own.
func buy(lv: Node, ware: String, copied := false, town := "") -> String:
	if ware == OTHER_BOOK:
		return _buy_other_book(lv)
	var tk: Dictionary = _words("talk")
	var b := book(lv)
	var slot := _slot(lv)
	var bought: Dictionary = b.slot(slot)["bought"]
	var sheet := ware if town == "" else "%s:%s" % [ware, town]
	if bought.has(sheet):
		return String(tk.get(ware + "_owned", ""))
	var price := int(tk.get(ware + "_price", 10))
	var s := _session(lv)
	var surf: Object = s.get(&"surfaces") as Object if s != null else null
	if surf == null or int(surf.call(&"coin_of", slot)) < price:  # theme-lint: ok (ValleySurfaces API name)
		return String(tk.get("broke", ""))
	surf.call(&"credit_coin", slot, -price)  # theme-lint: ok (ValleySurfaces API name)
	var wallet: Object = s.get(&"purse") as Object  # theme-lint: ok (ValleySession field name)
	if wallet != null:
		wallet.call(&"reconcile", slot)
	bought[sheet] = today(lv)
	if ware == "map" and town != "":
		_reveal_roads(lv, roads_of_town(lv, town), "map", float(tk.get("map_reveal_road_m", 40.0)), String(tk.get("map_mark", "{name}")), "map")
		_journal(lv, RumourMill.fill(String(tk.get("land_map_journal_title", "")), {"town": town}), RumourMill.fill(String(tk.get("land_map_journal_body", "")), {"town": town}))
	elif ware == "map":
		var ids: Array = roads(lv).keys()
		ids.sort()
		_reveal_roads(lv, ids, "map", float(tk.get("map_reveal_road_m", 40.0)), String(tk.get("map_mark", "{name}")), "map")
		if copied:
			_misplace(lv)
		_journal(lv, String(tk.get("map_journal_title", "")), String(tk.get("map_journal_body", "")))
	else:
		var mk := knowledge(lv)
		var subs: Array = []
		for sb: Dictionary in subjects(lv):
			if String(sb["source"]) in ["place", "nest", "ground"] and mk.mark_of(slot, "tales:" + String(sb["id"])).is_empty():
				subs.append(sb)
		subs.sort_custom(func(a: Dictionary, c: Dictionary) -> bool:
			var da := Vector2((a["pos"] as Vector3).x, (a["pos"] as Vector3).z).length()
			var dc := Vector2((c["pos"] as Vector3).x, (c["pos"] as Vector3).z).length()
			return da > dc if not is_equal_approx(da, dc) else String(a["id"]) < String(c["id"]))
		var n := mini(int(tk.get("tales_places", 3)), subs.size())
		for i in n:
			var sb: Dictionary = subs[i]
			mk.mark(slot, {"id": "tales:" + String(sb["id"]), "kind": "tales", "pos": sb["pos"], "words": RumourMill.fill(String(tk.get("tales_mark", "{name}")), {"name": String(sb["name"])}),
				"source": "tales", "state": "known", "tick": _tick(lv)})
			mk.reveal(slot, sb["pos"], 24.0)
		_journal(lv, String(tk.get("tales_journal_title", "")), RumourMill.fill(String(tk.get("tales_journal_body", "")), {"n": n}))
	return String(tk.get(ware + ("_copied" if copied and ware == "map" else "_bought"), ""))


## A quick copy errs: one place of the map just bought stands map_err_m off where it is. The mark keeps the true spot
## in `truth` ("x:z", saved, never in the snapshot) until the player stands at either (_correct). Only a place that no
## other mark names, so the map never shows both.
func _misplace(lv: Node) -> void:
	var mk := knowledge(lv)
	var slot := _slot(lv)
	var marks: Dictionary = mk.slot(slot)["marks"]
	var ids: Array = marks.keys()
	ids.sort()
	var pool: Array = []
	for id: String in ids:
		var alone := String(marks[id]["kind"]) == "map"
		for other: String in ids:
			alone = alone and (other == id or _flat(marks[other]["pos"]).distance_to(_flat(marks[id]["pos"])) > _reg("resolve_m", 22.0))
		if alone:
			pool.append(id)
	if pool.is_empty():
		return
	var id := String(RealmRng.pick_from(pool, _seed(lv), slot, RumourMill.STREAM, today(lv) * 64 + 61, 0))
	var at := _flat(marks[id]["pos"])
	var way := RealmRng.draw_int_range(_seed(lv), slot, RumourMill.STREAM, today(lv) * 64 + 62, 0, 0, 7)
	var off := at + Vector2.from_angle(TAU * way / 8.0) * float(_words("talk").get("map_err_m", 55.0))
	mk.mark(slot, {"id": id, "pos": Vector3(off.x, 0.0, off.y), "truth": "%d:%d" % [roundi(at.x), roundi(at.y)]})


static func _flat(xz: Array) -> Vector2:
	return Vector2(float(xz[0]), float(xz[1]))


## Standing where a copied map says a place is, or where it truly is: the first shows it is not there, the second puts
## the mark right.
func _correct(lv: Node, mk: MapKnowledge, slot: int, pos: Vector3) -> void:
	var here := Vector2(pos.x, pos.z)
	var rm := _reg("resolve_m", 22.0)
	var tk: Dictionary = _words("talk")
	for m: Dictionary in (mk.slot(slot)["marks"] as Dictionary).values():
		if String(m["kind"]) != "map" or not String(m["truth"]).contains(":"):
			continue
		var t := String(m["truth"]).split(":")
		var at := Vector2(float(t[0]), float(t[1]))
		var name := String(m["words"])
		if here.distance_to(at) <= rm:
			mk.mark(slot, {"id": String(m["id"]), "pos": Vector3(at.x, 0.0, at.y), "truth": "", "state": "known",
				"words": RumourMill.fill(String(tk.get("map_right_mark", "{name}")), {"name": name.trim_suffix(String(tk.get("map_wrong_tail", "")))})})
			_toast(lv, String(tk.get("map_right_toast", "")))
		elif String(m["state"]) == "known" and here.distance_to(_flat(m["pos"])) <= rm:
			mk.mark(slot, {"id": String(m["id"]), "state": "false", "words": name + String(tk.get("map_wrong_tail", ""))})
			_toast(lv, RumourMill.cap(name) + String(tk.get("map_wrong_tail", "")))


# ------------------------------------------------------------------ surfaces

func _journal(lv: Node, title: String, body: String) -> void:
	var s := _session(lv)
	var surf: Object = s.get(&"surfaces") as Object if s != null else null
	if surf != null and title != "":
		var answer := String(surf.call(&"submit", _slot(lv), &"add_journal", {"kind": &"rumour", "title": title, "body": body}))
		journal_log.append({"title": title, "answer": answer})
		if journal_log.size() > 24:
			journal_log.remove_at(0)


func _quest_rumour(lv: Node, rid: String, text: String) -> void:
	var s := _session(lv)
	var ql: Object = s.get(&"quest_log") as Object if s != null else null
	if ql != null and text != "":
		ql.call(&"record_rumor", _slot(lv), {"rumor_id": rid, "settlement_id": int(s.get(&"active_settlement_id")), "tick": _tick(lv), "text": text})


func _toast(lv: Node, text: String) -> void:
	if text == "":
		return
	toast_log.append(text)
	if toast_log.size() > 24:
		toast_log.remove_at(0)
	var hud: Variant = lv.get(&"hud")
	if hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)

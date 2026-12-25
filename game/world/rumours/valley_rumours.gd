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

const PlaceBook := preload("res://ui/map/place_book.gd")      # the map's rows; he has been where he stands (the interface lane)
const PROVIDER := "rumours"
const CAND := "rumours:sign:"
const TICK_S := 0.5
const TICKS_PER_DAY := 1440
const ROAD_UNDERFOOT_M := 5.0
const SIGN_ROAD_M := 14.0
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
	var zzt := Time.get_ticks_usec()
	mill = RumourMill.new()


# ------------------------------------------------------------------ readers

static func _session(lv: Node) -> Object:
	var zzt := Time.get_ticks_usec()
	return lv.get(&"session") as Object if lv != null else null


static func _slot(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return int(lv.get(&"local_slot")) if lv != null else 0


## Cloud SK: a scouting perk of the local slot (SkillBook.fx); 1.0 with no book.
static func scout_mult(lv: Node, key: String) -> float:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd scout_mult:62")
	var bk := SkillBook.of(s) if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd scout_mult:63")
	return bk.fx(_slot(lv), key) if bk != null else 1.0


## Cloud SK: the radius the map clears round the walker (`base` x scouting.walk_reveal_mult).
static func walk_m(lv: Node, base: float) -> float:
	var zzt := Time.get_ticks_usec()
	return base * scout_mult(lv, "scouting.walk_reveal_mult")


## Cloud SK: a high place's reveal radius (`r` x scouting.lookout_mult).
static func lookout_m(lv: Node, r: float) -> float:
	var zzt := Time.get_ticks_usec()
	return r * scout_mult(lv, "scouting.lookout_mult")


static func _tick(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _tick:78")
	var ch: Object = s.get(&"chronicle") as Object if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _tick:79")
	return int(ch.call(&"get_tick")) if ch != null else 0


static func today(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return _tick(lv) / TICKS_PER_DAY


static func _seed(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _seed:88")
	return int(s.get(&"world_seed")) if s != null else 1


func book(lv: Node) -> RumourBook:
	var zzt := Time.get_ticks_usec()
	return RumourBook.of(_session(lv))


func knowledge(lv: Node) -> MapKnowledge:
	var zzt := Time.get_ticks_usec()
	return MapKnowledge.of(_session(lv))


func _reg(key: String, dflt: float) -> float:
	var zzt := Time.get_ticks_usec()
	return float(mill.reg.get(key, dflt))


func _words(section: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return mill.data.get(section, {})


static func _provider(lv: Node, name: String) -> Object:
	var zzt := Time.get_ticks_usec()
	var vl := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _provider:109")
	return vl.provider(name) if vl != null else null


## The valley's roads as RoadTraffic walks them: id -> {pts: PackedVector2Array, klass}.
static func roads(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd roads:115")
	var ad: Variant = lv.get(&"ai_director") if lv != null else null
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd roads:116")
	var tr: Variant = (ad as Object).get(&"traffic") if ad is Object and ad != null and is_instance_valid(ad) else null
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd roads:117")
	if tr is Object and tr != null and is_instance_valid(tr):
		var rd: Dictionary = (tr as Object).get(&"roads")
		for id: String in rd.keys():
			out[id] = {"pts": (rd[id] as Dictionary)["pts"], "klass": String((rd[id] as Dictionary).get("klass", "lane"))}
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd roads:121")
	return out


## The signposts a player can read: the junction signposts RoadTraffic's travellers stop at, the grammar's junction
## signpost vignettes, and the town's waypost where the highroad leaves the square (RealmTravelWaypost3D, when the
## launcher stands one). {pos, kind: signpost, anchor}.
static func signposts(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd signposts:129")
	var w: Variant = lv.get(&"world") if lv != null else null
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd signposts:130")
	var ls: Variant = (w as Object).get(&"landscape") if w is Object and w != null else null
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd signposts:131")
	var sp: Variant = (ls as Object).get(&"site_plan") if ls is Object and ls != null else null
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd signposts:132")
	if sp is Object and sp != null:
		for site: Dictionary in (sp as Object).get(&"sites"):
			if String(site.get("type", "")) == "junction_signpost":
				var p2: Vector2 = site["pos"]
				out.append({"pos": Vector3(p2.x, float((ls as Object).call(&"ground_y_at", p2.x, p2.y)), p2.y), "kind": "signpost", "anchor": String(site.get("id", ""))})
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd signposts:137")
	var n: Node = lv.get_parent() if lv != null else null
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd signposts:138")
	while n != null and not n.has_method(&"get_realm_travel_waypost"):
		n = n.get_parent()
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd signposts:140")
	var post: Variant = n.call(&"get_realm_travel_waypost") if n != null else null
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd signposts:141")
	if post is Node3D and is_instance_valid(post):
		out.append({"pos": (post as Node3D).call(&"get_world_position"), "kind": "signpost", "anchor": "town_waypost"})
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd signposts:143")
	var ad: Variant = lv.get(&"ai_director") if lv != null else null
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd signposts:144")
	var tr: Variant = (ad as Object).get(&"traffic") if ad is Object and ad != null and is_instance_valid(ad) else null
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd signposts:145")
	if tr is Object and tr != null and is_instance_valid(tr) and (tr as Object).has_method(&"stop_roster"):
		for st: Variant in (tr as Object).call(&"stop_roster"):
			if String((st as Dictionary).get("kind", "")) == "signpost":
				var dup := false
				for o: Dictionary in out:
					dup = dup or (o["pos"] as Vector3).distance_to((st as Dictionary)["pos"]) < 3.0
				if not dup:
					out.append(st)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd signposts:153")
	out.append_array(_country_posts(w as Object))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd signposts:154")
	return out


## The country's fingerposts (RegionRoadside), each with its item: its arms say what it names.
static func _country_posts(w: Object) -> Array:
	var zzt := Time.get_ticks_usec()
	var rs: RegionRoadside = (w.get(&"region") as RegionPager).roadside if w != null and w.get(&"region") is RegionPager else null
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _country_posts:160")
	if rs == null:
		return []
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _country_posts:162")
	if not rs.has_meta(&"fingerposts") or int(rs.get_meta(&"fingerposts")[0]) != rs.items.size():
		var posts: Array = []
		for it: Dictionary in rs.items:
			if String(it["kind"]) == "signpost":
				var p: Vector2 = it["pos"]
				posts.append({"pos": Vector3(p.x, 0.0, p.y), "kind": "signpost", "anchor": "country", "post": it})
		rs.set_meta(&"fingerposts", [rs.items.size(), posts])
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _country_posts:169")
	return rs.get_meta(&"fingerposts")[1]


static func road_dist(pts: PackedVector2Array, q: Vector2) -> float:
	var zzt := Time.get_ticks_usec()
	var best := INF
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd road_dist:174")
	for i in range(1, pts.size()):
		best = minf(best, Geometry2D.get_closest_point_to_segment(q, pts[i - 1], pts[i]).distance_to(q))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd road_dist:176")
	return best


static func nearest_road(rds: Dictionary, p: Vector3, within: float) -> String:
	var zzt := Time.get_ticks_usec()
	var best := ""
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd nearest_road:181")
	var bd := within
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd nearest_road:182")
	var ids: Array = rds.keys()
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd nearest_road:183")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd nearest_road:184")
	for id: String in ids:
		var d := road_dist((rds[id] as Dictionary)["pts"], Vector2(p.x, p.z))
		if d < bd:
			bd = d
			best = id
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd nearest_road:189")
	return best


# ------------------------------------------------------------------ subjects: what is really out there

## Every subject near the town now, with its live truth: {id, topic, level, name, pos, road, source}.
func subjects(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd subjects:197")
	var topics: Dictionary = _words("topics")
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd subjects:198")
	var rds := roads(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd subjects:199")
	var near := float((_words("way")).get("road_near_m", 30.0))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd subjects:200")
	var pl: Object = _provider(lv, "places")
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd subjects:201")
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
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd subjects:221")
	var vl: Object = _provider(lv, "villains")
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd subjects:222")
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
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd subjects:235")
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd subjects:236")
	var d := today(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd subjects:237")
	var hfade := int(_reg("heard_fade_days", 10))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd subjects:238")
	var hn := String(topics.get("heard_name", "{road}"))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd subjects:239")
	if b != null:
		for e: Dictionary in b.heard(_slot(lv), d, hfade):
			var at := Vector3(float(e["pos"][0]), 0.0, float(e["pos"][1]))
			var road := nearest_road(rds, at, near)
			var name := String(e.get("name", ""))
			if name == "":
				name = RumourMill.fill(hn, {"road": String((_words("way").get("roads", {}) as Dictionary).get(road, _words("way").get("road_word", "the road")))})
			out.append({"id": "heard:" + String(e["id"]), "topic": String((topics.get("heard", {}) as Dictionary).get(String(e.get("kind", "")), "seen")),
				"level": clampi(int(e.get("level", 2)), 1, 3), "name": name, "pos": at, "road": road, "source": "heard"})
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd subjects:248")
	_place_in_country(lv, out, near)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd subjects:249")
	subject_count = out.size()
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd subjects:250")
	return out


var _where := {}                     # subject id and place -> {road, words, town}
var _where_for := ""


## With the country open: the country's own road each subject lies on, in its words, and the town it lies by.
func _place_in_country(lv: Node, subs: Array, near: float) -> void:
	var zzt := Time.get_ticks_usec()
	var cr := country_roads(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _place_in_country:260")
	if cr.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _place_in_country:262")
	var made := ",".join(cr.keys())
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _place_in_country:263")
	if _where_for != made:
		_where_for = made
		_where.clear()
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _place_in_country:266")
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
	var zzt := Time.get_ticks_usec()
	var rl := _provider(lv, "roadlife") as RoadLife
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd country_roads:281")
	var out := {}
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd country_roads:282")
	if rl == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd country_roads:284")
	var all := rl.roads(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd country_roads:285")
	for id: String in all:
		if bool((all[id] as Dictionary).get("region", false)):
			out[id] = all[id]
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd country_roads:288")
	return out


## The town within NEAR_TOWN_M of `p`, by name; "" when none is (or the country is not open).
const NEAR_TOWN_M := 450.0
static func town_by(lv: Node, p: Vector3) -> String:
	var zzt := Time.get_ticks_usec()
	var w: Variant = lv.get(&"world") if lv != null else null
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd town_by:295")
	var reg: Variant = (w as Object).get(&"region") if w is Object and w != null else null
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd town_by:296")
	if not (reg is Object) or not is_instance_valid(reg) or not ((reg as Object).get(&"design") is RegionDesign):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd town_by:298")
	var best := ""
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd town_by:299")
	var bd := NEAR_TOWN_M
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd town_by:300")
	for h: Dictionary in ((reg as Object).get(&"design") as RegionDesign).plan.get("hamlets", []):
		var d := (h["pos"] as Vector2).distance_to(Vector2(p.x, p.z))
		if d < bd and String(h.get("name", "")) != "":
			bd = d
			best = String(h["name"])
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd town_by:305")
	return best


func _villain_kind(lv: Node, vid: String) -> String:
	var zzt := Time.get_ticks_usec()
	var r: Object = VillainRoll.of(_session(lv)) if _session(lv) != null else null
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _villain_kind:310")
	if r == null:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _villain_kind:312")
	var rec: Dictionary = (r.get(&"villains") as Dictionary).get(vid, {})
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _villain_kind:313")
	return String(rec.get("kind", ""))


func _place_level(lv: Node, pl: Object, p: Dictionary, e: Dictionary, topic: String) -> int:
	var zzt := Time.get_ticks_usec()
	var st: Object = pl.call(&"store", lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _place_level:318")
	var pst: Dictionary = st.call(&"place", String(p["id"])) if st != null else {}
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _place_level:319")
	var d := today(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _place_level:320")
	var looted := int(pst.get("looted_until", -1)) > d
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _place_level:321")
	var laid := int(pst.get("laid_until", -1)) > d
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _place_level:322")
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
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _place_level:344")
	return 1


func _nest_level(lv: Node, pl: Object, wn: Object, id: String, kind: String) -> int:
	var zzt := Time.get_ticks_usec()
	if wn == null or not pl.has_method(&"nest_state"):
		return 1
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _nest_level:350")
	var ns: Dictionary = pl.call(&"nest_state", lv, id)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _nest_level:351")
	if float(ns.get("n", 0.0)) <= 0.0:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _nest_level:353")
	var stage := int(wn.call(&"stage_of", id, ns))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _nest_level:354")
	if kind == "ground":
		return 1 if stage <= 1 else (2 if stage <= 3 else 3)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _nest_level:356")
	return 1 if stage <= 1 else (2 if stage == 2 else 3)


func subject_by_id(lv: Node, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for sb: Dictionary in subjects(lv):
		if String(sb["id"]) == id:
			return sb
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd subject_by_id:363")
	return {}


# ------------------------------------------------------------------ the contract (PLAN.md)

## A teller says something new about a real place (or retells one, or has nothing). Records it for the slot.
func tell(lv: Node, teller: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:371")
	var mk := knowledge(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:372")
	if b == null or mk == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:374")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:375")
	var d := today(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:376")
	var seed := _seed(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:377")
	var kind := String(teller.get("kind", "townsfolk"))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:378")
	var tid := String(teller.get("id", kind))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:379")
	var n := b.told_today(slot, tid, d)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:380")
	var t := teller.duplicate()
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:381")
	t["kind"] = kind
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:382")
	t["id"] = tid
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:383")
	if not (t.get("pos") is Vector3):
		var pa: Variant = lv.get(&"player_actor")
		t["pos"] = (pa as Node3D).global_position if pa is Node3D else Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:386")
	t["country"] = not country_roads(lv).is_empty()
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:387")
	t["town"] = town_by(lv, t["pos"])
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:388")
	if n >= mill.per_day(kind) or not mill.may_tell(seed, tid, d, n, b.open_count(slot)):
		last_told = _retell(lv, b, slot, tid)
		return last_told
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:391")
	var comp := mill.compose(seed, t, subjects(lv), b.known_subjects(slot), d, n)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:392")
	if comp.is_empty():
		last_told = _retell(lv, b, slot, tid)
		return last_told
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:395")
	var sb: Dictionary = comp["subject"]
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:396")
	var at: Vector3 = sb["pos"]
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:397")
	var tick := _tick(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:398")
	var row := {"subject": String(sb["id"]), "topic": String(sb["topic"]), "name": String(sb["name"]), "pos": [roundi(at.x), roundi(at.z)],
		"road": String(sb.get("road", "")), "claim_topic": String(comp["claim_topic"]), "claim_level": int(comp["claim_level"]),
		"intended": String(comp["intended"]), "teller_kind": kind, "teller_id": tid, "teller_name": String(teller.get("name", "")),
		"day": d, "tick": tick, "text": String(comp["text"]), "way": String(comp["way"]), "mark": String(comp["mark"])}
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:402")
	var rid := b.add(slot, row, d, int(_reg("told_keep", 64)))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:403")
	mk.mark(slot, {"id": rid, "kind": "rumour", "pos": at, "words": String(comp["mark"]), "source": String(teller.get("name", kind)),
		"truth": String(comp["intended"]), "state": "rumoured", "tick": tick})
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:405")
	var road := String(sb.get("road", ""))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:406")
	if road != "":
		var rds := roads(lv)
		mk.know_road(slot, road, String((rds.get(road, country_roads(lv).get(road, {})) as Dictionary).get("klass", "lane")), "told", tick)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:409")
	var dw := mill.danger_weight(String(comp["claim_topic"]))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:410")
	if dw > 0.0:
		mk.danger(slot, at, dw * float(comp["claim_level"]) / 3.0, tick, RumourMill.fill(String(_words("danger").get("words", "{claim}")), {"claim": String(comp["text"])}), tid)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:412")
	var told: Dictionary = _words("told")
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:413")
	_journal(lv, RumourMill.cap(RumourMill.fill(String(told.get("journal_title", "{name}")), {"name": String(sb["name"])})), String(comp["line"]))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:414")
	_quest_rumour(lv, "rumour:%s" % rid, String(comp["line"]))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:415")
	_toast(lv, RumourMill.fill(String(told.get("toast", "{mark}")), {"mark": String(comp["mark"])}))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:416")
	last_told = {"rumour_id": rid, "text": String(comp["text"]), "line": String(comp["line"]), "mark": String(comp["mark"]),
		"honesty": String(comp["intended"]), "subject": String(sb["id"])}
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd tell:418")
	return last_told


## A rumour the player holds already: from the one who told it ("As I told you"), else from somebody else in words of their own.
## LineMemory keeps one wording from two mouths in a day.
func _retell(lv: Node, b: RumourBook, slot: int, tid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var open := b.open_rumours(slot)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _retell:425")
	var told: Dictionary = _words("told")
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _retell:426")
	if open.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _retell:428")
	var r: Dictionary = open[posmod(today(lv) + tid.hash(), open.size())]
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _retell:429")
	for o: Dictionary in open:
		if String(o.get("teller_id", "")) == tid:
			r = o
			break
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _retell:433")
	var pool := "retell" if String(r.get("teller_id", "")) == tid else "retell_other"
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _retell:434")
	var words: Array = told.get(pool, ["{claim}."])
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _retell:435")
	var lm := LineMemory.of(_session(lv))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _retell:436")
	var said := String(lm.pick(slot, "rumour." + pool, words, {"speaker": tid.hash()}).get("text", "")) if lm != null else String(words[0])
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _retell:437")
	var line := RumourMill.fill(said, {"claim": String(r["text"]), "Way": RumourMill.cap(String(r.get("way", ""))), "way": String(r.get("way", ""))})
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _retell:438")
	return {"rumour_id": String(r["rid"]), "text": String(r["text"]), "line": line, "mark": String(r["mark"]), "retold": true}


## Something the player saw on the road, so that others can tell of it. True when it is new.
func hear_event(lv: Node, ev: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd hear_event:444")
	if b == null or not (ev.get("pos") is Vector3):
		return false
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd hear_event:446")
	var p: Vector3 = ev["pos"]
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd hear_event:447")
	var kind := String(ev.get("kind", "seen"))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd hear_event:448")
	var id := String(ev.get("id", "%s:%d:%d:%d" % [kind, roundi(p.x), roundi(p.z), today(lv)]))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd hear_event:449")
	var row := {"id": id, "kind": kind, "pos": [roundi(p.x), roundi(p.z)], "day": today(lv), "name": String(ev.get("name", "")), "level": int(ev.get("level", 2))}
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd hear_event:450")
	var fresh := b.hear(_slot(lv), row, int(_reg("heard_cap", 16)))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd hear_event:451")
	if fresh and mill.danger_weight("seen") > 0.0:
		knowledge(lv).danger(_slot(lv), p, mill.danger_weight("seen"), _tick(lv), String(ev.get("words", ev.get("name", kind))), "seen")
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd hear_event:453")
	return fresh


# ------------------------------------------------------------------ the frame: walking, seeing, arriving

func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_acc += dt
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd on_valley_tick:460")
	if _acc < TICK_S:
		return
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd on_valley_tick:462")
	_acc = 0.0
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd on_valley_tick:463")
	step(lv)


## One look round (the frame calls it every TICK_S; tests may call it after a walk).
func step(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var actor := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd step:469")
	var mk := knowledge(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd step:470")
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd step:471")
	if actor == null or not is_instance_valid(actor) or mk == null or b == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd step:473")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd step:474")
	var pos := actor.global_position
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd step:475")
	var tick := _tick(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd step:476")
	var view: Dictionary = _words("view")
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd step:477")
	last_walk_m = walk_m(lv, float(view.get("walk_m", 36.0)))   # cloud SK: scouting.walk_reveal_mult
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd step:478")
	mk.reveal(slot, pos, last_walk_m)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd step:479")
	var rds := roads(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd step:480")
	var under := nearest_road(rds, pos, ROAD_UNDERFOOT_M)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd step:481")
	if under != "":
		mk.know_road(slot, under, String((rds[under] as Dictionary)["klass"]), "walked", tick)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd step:483")
	_look_out(lv, slot, pos)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd step:484")
	_arrive(lv, b, mk, slot, pos)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd step:485")
	_correct(lv, mk, slot, pos)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd step:486")
	PlaceBook.arrive(lv, slot, pos, tick)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd step:487")
	var d := today(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd step:488")
	for rid: String in b.fade(slot, d, int(_reg("fade_days", 7)), int(_reg("resolved_keep", 24))):
		var r := b.rumour(slot, rid)
		mk.confirm(slot, rid, "faded", RumourMill.fill(String((_words("resolve").get("mark", {}) as Dictionary).get("faded", "{Name}")), {"Name": RumourMill.cap(String(r.get("name", ""))), "name": String(r.get("name", ""))}), tick)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd step:491")
	if d * TICKS_PER_DAY == tick or posmod(tick, 60) == 0:
		mk.prune(slot, tick)


func _ground_y(lv: Node, x: float, z: float) -> float:
	var zzt := Time.get_ticks_usec()
	var w: Variant = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _ground_y:497")
	if w is Object and w != null and (w as Object).get(&"region") != null:
		return float(((w as Object).get(&"region") as Object).call(&"ground_y", x, z))      # out there the landscape's height is not the ground
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _ground_y:499")
	if w is Object and w != null and (w as Object).get(&"landscape") != null:
		return float(((w as Object).get(&"landscape") as Object).call(&"ground_y_at", x, z))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _ground_y:501")
	return 0.0


## A high place: the higher above the town's square, the farther you see (once per cell per slot a toast).
func _look_out(lv: Node, slot: int, pos: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var view: Dictionary = _words("view")
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _look_out:507")
	if is_nan(_town_y):
		_town_y = _ground_y(lv, 0.0, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _look_out:509")
	var h := _ground_y(lv, pos.x, pos.z) - _town_y
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _look_out:510")
	if h < float(view.get("high_above_m", 10.0)):
		return
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _look_out:512")
	var r := lookout_m(lv, view_m(h))   # cloud SK: scouting.lookout_mult
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _look_out:513")
	last_lookout_m = r
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _look_out:514")
	var cm := float(view.get("cell_m", 32.0))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _look_out:515")
	var key := "%d:%d" % [floori(pos.x / cm), floori(pos.z / cm)]
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _look_out:516")
	if not _views.has(slot):
		_views[slot] = {}
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _look_out:518")
	if (_views[slot] as Dictionary).has(key):
		return
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _look_out:520")
	(_views[slot] as Dictionary)[key] = true
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _look_out:521")
	if knowledge(lv).reveal(slot, pos, r) > 0:
		if new_height(_heights, slot, pos, float(view.get("height_m", 320.0))):
			ValleyFirstHour.tell(lv, String(view.get("toast", "")), "view")   # the map has it either way: paced


var _heights: Dictionary = {}        # slot -> [where he was told of the view]


## Is this another height than those he was told of? One hill is told once, however long he walks along its back (QA AUDIT_8: eight times in
## one ride). Remembers it when it is.
static func new_height(told_at: Dictionary, slot: int, pos: Vector3, apart: float) -> bool:
	var zzt := Time.get_ticks_usec()
	var at := Vector2(pos.x, pos.z)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd new_height:533")
	for q: Vector2 in told_at.get(slot, []):
		if q.distance_to(at) < apart:
			(told_at[slot] as Array).append(at)      # the hill goes on: as long as he follows it, it is the same one
			return false
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd new_height:537")
	if not told_at.has(slot):
		told_at[slot] = []
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd new_height:539")
	(told_at[slot] as Array).append(at)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd new_height:540")
	return true


## How far one sees who stops to look, `h` metres above the town's square (the map page's survey; a high place from high_above_m up).
func view_m(h: float) -> float:
	var zzt := Time.get_ticks_usec()
	var view: Dictionary = _words("view")
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd view_m:546")
	var above := float(view.get("high_above_m", 10.0))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd view_m:547")
	var base := float(view.get("radius_base_m", 90.0))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd view_m:548")
	if h < above:
		return lerpf(float(view.get("survey_m", 60.0)), base, clampf(h / above, 0.0, 1.0))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd view_m:550")
	return minf(float(view.get("radius_max_m", 260.0)), base + (h - above) * float(view.get("radius_per_m", 6.0)))


func _arrive(lv: Node, b: RumourBook, mk: MapKnowledge, slot: int, pos: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var rm := _reg("resolve_m", 22.0)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _arrive:555")
	var open := b.open_rumours(slot)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _arrive:556")
	if open.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _arrive:558")
	var subs: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _arrive:559")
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
	var zzt := Time.get_ticks_usec()
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd resolve:572")
	var mk := knowledge(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd resolve:573")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd resolve:574")
	var r := b.rumour(slot, rid)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd resolve:575")
	if r.is_empty() or String(r["state"]) != "open":
		return ""
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd resolve:577")
	var t_topic := String(sb.get("topic", r.get("topic", "")))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd resolve:578")
	var t_level := int(sb.get("level", 0))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd resolve:579")
	var out := RumourMill.outcome(String(r.get("claim_topic", "")), int(r.get("claim_level", 1)), t_topic, t_level)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd resolve:580")
	var name := String(r.get("name", ""))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd resolve:581")
	var truth := mill.truth_text(t_topic, t_level, name)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd resolve:582")
	var rs: Dictionary = _words("resolve")
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd resolve:583")
	var who := String(r.get("teller_name", ""))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd resolve:584")
	if who == "":
		who = String(r.get("teller_kind", ""))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd resolve:586")
	var vars := {"claim": String(r.get("text", "")), "truth": truth, "Teller": RumourMill.cap(who), "teller": who, "name": name, "Name": RumourMill.cap(name)}
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd resolve:587")
	var tick := _tick(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd resolve:588")
	b.resolve(slot, rid, out, today(lv), int(_reg("resolved_keep", 24)))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd resolve:589")
	var words := RumourMill.fill(String((rs.get("mark", {}) as Dictionary).get(out, "{Name}")), vars)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd resolve:590")
	mk.confirm(slot, rid, out, words, tick)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd resolve:591")
	if mill.danger_weight(t_topic) > 0.0:
		mk.danger(slot, Vector3(float(r["pos"][0]), 0.0, float(r["pos"][1])), mill.danger_weight(t_topic) * float(t_level) / 3.0, tick, truth, "seen")
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd resolve:593")
	_journal(lv, String((rs.get("journal_title", {}) as Dictionary).get(out, "")), RumourMill.fill(String((rs.get("journal_body", {}) as Dictionary).get(out, "")), vars))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd resolve:594")
	_toast(lv, RumourMill.cap(RumourMill.fill(String((rs.get("toast", {}) as Dictionary).get(out, "")), vars)))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd resolve:595")
	last_resolved = {"rid": rid, "outcome": out, "words": words, "truth": truth}
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd resolve:596")
	return out


# ------------------------------------------------------------------ signposts (ValleyLife interact)

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var sg: Dictionary = _words("sign")
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd interact_candidates:603")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd interact_candidates:604")
	var i := 0
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd interact_candidates:605")
	for st: Dictionary in signposts(lv):
		var at: Vector3 = st["pos"]
		if Vector2(at.x - pos.x, at.z - pos.z).length() <= float(sg.get("near_m", 8.0)):
			out.append({"id": CAND + str(i), "pos": Vector3(at.x, pos.y, at.z), "reach": float(sg.get("reach_m", 3.0)), "fixed": true, "sign_pos": at})
		i += 1
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd interact_candidates:610")
	return out


func interact_prompt(_lv: Node, _t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return String(_words("sign").get("prompt", ""))


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	if not String(t.get("id", "")).begins_with(CAND):
		return false
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd use_interact_target:620")
	var at: Vector3 = t.get("sign_pos", t.get("pos", Vector3.ZERO))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd use_interact_target:621")
	read_signpost(lv, at)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd use_interact_target:622")
	ValleyWaysDown.at_the_post(lv, at)      # cloud PR: who knows of a way down that lies along these roads sees the page that takes him there
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd use_interact_target:623")
	return true


## Reading a signpost: the roads meeting there and the places along them go on the slot's map.
func read_signpost(lv: Node, at: Vector3) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sg: Dictionary = _words("sign")
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd read_signpost:629")
	for st: Dictionary in _country_posts(lv.get(&"world")):
		if Vector2(st["pos"].x - at.x, st["pos"].z - at.z).length() < 0.5:
			return _read_fingerpost(lv, st["post"])
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd read_signpost:632")
	var rds := roads(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd read_signpost:633")
	var named: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd read_signpost:634")
	var ids: Array = rds.keys()
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd read_signpost:635")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd read_signpost:636")
	for id: String in ids:
		var pts: PackedVector2Array = (rds[id] as Dictionary)["pts"]
		if road_dist(pts, Vector2(at.x, at.z)) <= SIGN_ROAD_M or pts[0].distance_to(Vector2(at.x, at.z)) <= SIGN_START_M:
			named.append(id)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd read_signpost:640")
	var res := _reveal_roads(lv, named, "sign", float(sg.get("place_near_road_m", 40.0)), String(sg.get("mark", "{name}")), "sign")
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd read_signpost:641")
	var words: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd read_signpost:642")
	var rn: Dictionary = _words("way").get("roads", {})
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd read_signpost:643")
	for id: String in named:
		words.append(String(rn.get(id, id)))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd read_signpost:645")
	var list := ", ".join(words)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd read_signpost:646")
	_toast(lv, RumourMill.fill(String(sg.get("toast", "")), {"roads": list}))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd read_signpost:647")
	_journal(lv, String(sg.get("journal_title", "")), RumourMill.fill(String(sg.get("journal_body", "")), {"roads": list}))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd read_signpost:648")
	res["roads"] = named
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd read_signpost:649")
	last_sign = res
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd read_signpost:650")
	return res


## A fingerpost out in the country: what its arms say, the way each points; the roads that meet there go on his map, and
## the places the arms name that are not towns (those the map has).
func _read_fingerpost(lv: Node, post: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sg: Dictionary = _words("sign")
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _read_fingerpost:657")
	var rs: RegionRoadside = (lv.get(&"world") as ValleyWorld).region.roadside
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _read_fingerpost:658")
	var mk := knowledge(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _read_fingerpost:659")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _read_fingerpost:660")
	var pl := _provider(lv, "places") as ValleyPlaces
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _read_fingerpost:661")
	var dirs: Array = _words("way")["dir"]
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _read_fingerpost:662")
	var said: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _read_fingerpost:663")
	var roads_done := {}
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _read_fingerpost:664")
	var marks := 0
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _read_fingerpost:665")
	var cells := 0
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _read_fingerpost:666")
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
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _read_fingerpost:686")
	var list := "; ".join(said)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _read_fingerpost:687")
	_toast(lv, RumourMill.fill(String(sg["post_toast"]), {"arms": list}))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _read_fingerpost:688")
	_journal(lv, String(sg.get("journal_title", "")), RumourMill.fill(String(sg["post_body"]), {"arms": list}))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _read_fingerpost:689")
	last_sign = {"cells": cells, "marks": marks, "arms": said}
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _read_fingerpost:690")
	return last_sign


## Roads (and a band either side) onto the map, and the places along them as known marks.
func _reveal_roads(lv: Node, ids: Array, how: String, place_m: float, mark_tpl: String, kind: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var mk := knowledge(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _reveal_roads:696")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _reveal_roads:697")
	var rds := roads(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _reveal_roads:698")
	var tick := _tick(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _reveal_roads:699")
	var cells := 0
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _reveal_roads:700")
	var marks := 0
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _reveal_roads:701")
	for id: String in ids:
		if not rds.has(id):
			continue
		mk.know_road(slot, id, String((rds[id] as Dictionary)["klass"]), how, tick)
		cells += mk.reveal_line(slot, (rds[id] as Dictionary)["pts"], float(_words("talk").get("map_reveal_road_m", 40.0)) * 0.5)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _reveal_roads:706")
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
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _reveal_roads:717")
	return {"cells": cells, "marks": marks}


# ------------------------------------------------------------------ talk (ValleyTalk: two listed one-line hooks)

## The resident in talk as a teller {kind, id, pos, name}. {} when the talk is not with a walked resident.
func teller_of_talk(talk: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var host: Node = talk.get(&"host") as Node
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd teller_of_talk:725")
	var key := String(talk.get(&"talking_key"))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd teller_of_talk:726")
	var ai: Variant = host.get(&"ai_director") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd teller_of_talk:727")
	var res: Object = (ai as Object).get(&"residents") as Object if ai is Object and ai != null and is_instance_valid(ai) else null
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd teller_of_talk:728")
	if res == null or key == "":
		return {}
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd teller_of_talk:730")
	var a: Object = res.call(&"agent", key)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd teller_of_talk:731")
	if a == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd teller_of_talk:733")
	var role := String((a.get(&"person") as Dictionary).get("role", ""))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd teller_of_talk:734")
	return {"kind": mill.teller_kind_of_role(role, String(a.get(&"age"))), "id": "resident:" + key, "pos": a.get(&"pos"), "name": String(a.get(&"speaker"))}


static func of_talk(talk: Object) -> ValleyRumours:
	var zzt := Time.get_ticks_usec()
	var host: Node = talk.get(&"host") as Node if talk != null else null
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd of_talk:739")
	return _provider(host, PROVIDER) as ValleyRumours if host != null else null


## ValleyTalk._scene_choice hook: "topic:rumours" adds the teller's rumour to the town's own rumours; "rumours:map"
## and "rumours:tales" buy from a trader. {} when this is not ours (the talk goes on as before).
static func talk_choice(talk: Object, choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var self_r := of_talk(talk)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd talk_choice:746")
	if self_r == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd talk_choice:748")
	return self_r._talk_choice(talk, choice)


func _talk_choice(talk: Object, choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var host: Node = talk.get(&"host") as Node
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _talk_choice:753")
	var svc: Object = talk.call(&"_service")
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _talk_choice:754")
	var npc := int(talk.get(&"talking"))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _talk_choice:755")
	var pid := int(talk.call(&"_player_person"))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _talk_choice:756")
	if svc == null or npc == 0:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _talk_choice:758")
	var teller := teller_of_talk(talk)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _talk_choice:759")
	var lines: Array = []
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _talk_choice:760")
	var menu: Array = []
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _talk_choice:761")
	if choice == "topic:rumours":
		var resp: Dictionary = svc.call(&"choose", pid, npc, choice)
		lines = (resp.get("lines", []) as Array).duplicate(true)
		menu = resp.get("menu", [])
		if not teller.is_empty():
			var r := tell(host, teller)
			if not r.is_empty():
				lines.append({"who": npc, "text": String(r["line"]), "kind": "rumour"})
		# cloud DB: what the town says of its bosses (a weakness heard is learnt; a dragon's raids; how one ended)
		var sess := _session(host)
		var bl := DbBossTalk.tell(sess, _slot(host), int(sess.get(&"active_settlement_id")) if sess != null else 0,
			String(teller.get("id", "talk:%d" % npc))) if sess != null else {}
		if not bl.is_empty() and String(bl.text) != "":
			lines.append({"who": npc, "text": String(bl.text), "kind": "rumour", "boss_site": String(bl.site_id)})
		return {"npc": npc, "player": pid, "speaker": talk.call(&"_giver_name", npc), "lines": lines, "menu": menu, "closed": bool(resp.get("closed", false)), "outcome": "rumour"}
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _talk_choice:776")
	if choice == "rumours:map" or choice == "rumours:tales" or choice == "rumours:" + OTHER_BOOK:
		var ware := choice.trim_prefix("rumours:")
		lines.append({"who": npc, "text": buy(host, ware), "kind": "trade"})
		var c: Dictionary = DialogueContext.build(talk.call(&"_store"), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
		var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
		menu = svc.call(&"_menu", pid, npc, c, sess)
		return talk_decorate(talk, {"npc": npc, "player": pid, "speaker": talk.call(&"_giver_name", npc), "lines": lines, "menu": menu, "closed": false, "outcome": "trade"}, npc)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _talk_choice:783")
	return {}


## ValleyTalk._decorate hook: a teller who sells (the teller table's `sells`: the innkeeper, a trader) offers the
## valley's map and a traveller's book.
static func talk_decorate(talk: Object, out: Dictionary, _npc: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var self_r := of_talk(talk)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd talk_decorate:790")
	if self_r == null or bool(out.get("closed", false)):
		return out
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd talk_decorate:792")
	var teller := self_r.teller_of_talk(talk)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd talk_decorate:793")
	if teller.is_empty() or not bool(self_r.mill.teller_row(String(teller.get("kind", ""))).get("sells", false)):
		return out
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd talk_decorate:795")
	var tk: Dictionary = self_r._words("talk")
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd talk_decorate:796")
	var menu: Array = (out.get("menu", []) as Array).duplicate()
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd talk_decorate:797")
	for row: Dictionary in menu:
		if String(row.get("id", "")).begins_with("rumours:"):
			return out
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd talk_decorate:800")
	var at := menu.size()
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd talk_decorate:801")
	for i in menu.size():
		if String((menu[i] as Dictionary).get("id", "")) == "farewell":
			at = i
			break
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd talk_decorate:805")
	menu.insert(at, {"id": "rumours:tales", "label": RumourMill.fill(String(tk.get("tales_label", "")), {"price": int(tk.get("tales_price", 6))})})
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd talk_decorate:806")
	menu.insert(at, {"id": "rumours:map", "label": RumourMill.fill(String(tk.get("map_label", "")), {"price": int(tk.get("map_price", 12))})})
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd talk_decorate:807")
	var other := _other_book(self_r, talk.get(&"host") as Node)   # cloud MQ G025: these years told by the other side
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd talk_decorate:808")
	if not other.is_empty():
		menu.insert(at + 2, {"id": other["id"], "label": other["text"]})
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd talk_decorate:810")
	out["menu"] = menu
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd talk_decorate:811")
	return out


const OTHER_BOOK := "other_side"


## Cloud MQ G025: the row that sells the other side's book of these years (ChroniclerShelf.offer). {} when there is none.
static func _other_book(self_r: ValleyRumours, lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var o := ChroniclerShelf.offer(_session(lv), _slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _other_book:820")
	if o.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _other_book:822")
	var surf: Object = _session(lv).get(&"surfaces") as Object
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _other_book:823")
	var broke := surf == null or int(surf.call(&"coin_of", _slot(lv))) < int(o["price"])  # theme-lint: ok (ValleySurfaces API name)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _other_book:824")
	var sale := ChroniclerVoice.section("sale")
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _other_book:825")
	return {"id": "rumours:" + OTHER_BOOK, "text": String(sale.get("label", "")).format({"title": o["title"], "name": o["name"], "price": VoiceWords.money(int(o["price"]))}),
		"enabled": not broke, "hint": String(self_r._words("talk").get("broke", "")) if broke else String(sale.get("hint", ""))}


func _buy_other_book(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _buy_other_book:831")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _buy_other_book:832")
	var sale := ChroniclerVoice.section("sale")
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _buy_other_book:833")
	var surf: Object = s.get(&"surfaces") as Object if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _buy_other_book:834")
	if surf == null or int(surf.call(&"coin_of", slot)) < ChroniclerShelf.price():  # theme-lint: ok (ValleySurfaces API name)
		return String(_words("talk").get("broke", ""))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _buy_other_book:836")
	var bk := ChroniclerShelf.take(s, slot)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _buy_other_book:837")
	if bk.is_empty():
		return String(sale.get("owned", ""))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _buy_other_book:839")
	surf.call(&"credit_coin", slot, -ChroniclerShelf.price())  # theme-lint: ok (ValleySurfaces API name)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _buy_other_book:840")
	var wallet: Object = s.get(&"purse") as Object  # theme-lint: ok (ValleySession field name)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _buy_other_book:841")
	if wallet != null:
		wallet.call(&"reconcile", slot)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _buy_other_book:843")
	var args := {"title": String(bk["title"]), "name": String((bk["writer"] as Dictionary)["name"]), "home": String((bk["writer"] as Dictionary)["home"])}
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _buy_other_book:844")
	_journal(lv, String(sale.get("journal_title", "")).format(args), String(sale.get("journal_body", "")).format(args))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _buy_other_book:845")
	_toast(lv, String(sale.get("toast", "")).format(args))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _buy_other_book:846")
	return String(RealmRng.pick_from(sale.get("bought", [""]), _seed(lv), int((bk["writer"] as Dictionary)["id"]), RealmRng.STREAM_CNT_TEXT, today(lv), 5))


## The market stall's card (ValleyDeedsPresenter.open_stall): the row that sells the valley's map, at the innkeeper's
## price and under the same choice id. [] once this slot has it, or where nobody sells it.
static func stall_choices(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var self_r := _provider(lv, PROVIDER) as ValleyRumours
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd stall_choices:853")
	if self_r == null or self_r.book(lv) == null or not bool(self_r.mill.teller_row("pedlar").get("sells", false)):
		return []
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd stall_choices:855")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd stall_choices:856")
	var more := _other_book(self_r, lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd stall_choices:857")
	var rows: Array = [more] if not more.is_empty() else []
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd stall_choices:858")
	if (self_r.book(lv).slot(slot)["bought"] as Dictionary).has("map"):
		return rows
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd stall_choices:860")
	var tk: Dictionary = self_r._words("talk")
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd stall_choices:861")
	var price := int(tk.get("map_price", 12))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd stall_choices:862")
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd stall_choices:863")
	var surf: Object = s.get(&"surfaces") as Object if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd stall_choices:864")
	var held := int(surf.call(&"coin_of", slot)) if surf != null else 0  # theme-lint: ok (ValleySurfaces API name)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd stall_choices:865")
	return [{"id": "rumours:map", "text": RumourMill.fill(String(tk.get("map_label", "")), {"price": price}), "enabled": held >= price,
		"hint": String(tk.get("map_hint" if held >= price else "broke", ""))}] + rows


## The stall card's choice pressed: the same sale as in talk (buy). Returns what the trader says.
static func stall_buy(lv: Node, choice: String) -> String:
	var zzt := Time.get_ticks_usec()
	var self_r := _provider(lv, PROVIDER) as ValleyRumours
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd stall_buy:872")
	return self_r.buy(lv, choice.trim_prefix("rumours:"), true) if self_r != null and choice in ["rumours:map", "rumours:" + OTHER_BOOK] else ""


## Buys a ware from a trader for this slot: "map" (the roads out of town and what lies along them) or "tales" (the
## farthest places, marked). `copied`: a stall's quick copy, with one place set down wrong (_misplace). Returns the
## trader's answer.
func buy(lv: Node, ware: String, copied := false) -> String:
	var zzt := Time.get_ticks_usec()
	if ware == OTHER_BOOK:
		return _buy_other_book(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd buy:881")
	var tk: Dictionary = _words("talk")
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd buy:882")
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd buy:883")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd buy:884")
	var bought: Dictionary = b.slot(slot)["bought"]
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd buy:885")
	if bought.has(ware):
		return String(tk.get(ware + "_owned", ""))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd buy:887")
	var price := int(tk.get(ware + "_price", 10))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd buy:888")
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd buy:889")
	var surf: Object = s.get(&"surfaces") as Object if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd buy:890")
	if surf == null or int(surf.call(&"coin_of", slot)) < price:  # theme-lint: ok (ValleySurfaces API name)
		return String(tk.get("broke", ""))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd buy:892")
	surf.call(&"credit_coin", slot, -price)  # theme-lint: ok (ValleySurfaces API name)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd buy:893")
	var wallet: Object = s.get(&"purse") as Object  # theme-lint: ok (ValleySession field name)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd buy:894")
	if wallet != null:
		wallet.call(&"reconcile", slot)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd buy:896")
	bought[ware] = today(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd buy:897")
	if ware == "map":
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
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd buy:921")
	return String(tk.get(ware + ("_copied" if copied and ware == "map" else "_bought"), ""))


## A quick copy errs: one place of the map just bought stands map_err_m off where it is. The mark keeps the true spot
## in `truth` ("x:z", saved, never in the snapshot) until the player stands at either (_correct). Only a place that no
## other mark names, so the map never shows both.
func _misplace(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var mk := knowledge(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _misplace:929")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _misplace:930")
	var marks: Dictionary = mk.slot(slot)["marks"]
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _misplace:931")
	var ids: Array = marks.keys()
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _misplace:932")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _misplace:933")
	var pool: Array = []
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _misplace:934")
	for id: String in ids:
		var alone := String(marks[id]["kind"]) == "map"
		for other: String in ids:
			alone = alone and (other == id or _flat(marks[other]["pos"]).distance_to(_flat(marks[id]["pos"])) > _reg("resolve_m", 22.0))
		if alone:
			pool.append(id)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _misplace:940")
	if pool.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _misplace:942")
	var id := String(RealmRng.pick_from(pool, _seed(lv), slot, RumourMill.STREAM, today(lv) * 64 + 61, 0))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _misplace:943")
	var at := _flat(marks[id]["pos"])
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _misplace:944")
	var way := RealmRng.draw_int_range(_seed(lv), slot, RumourMill.STREAM, today(lv) * 64 + 62, 0, 0, 7)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _misplace:945")
	var off := at + Vector2.from_angle(TAU * way / 8.0) * float(_words("talk").get("map_err_m", 55.0))
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _misplace:946")
	mk.mark(slot, {"id": id, "pos": Vector3(off.x, 0.0, off.y), "truth": "%d:%d" % [roundi(at.x), roundi(at.y)]})


static func _flat(xz: Array) -> Vector2:
	var zzt := Time.get_ticks_usec()
	return Vector2(float(xz[0]), float(xz[1]))


## Standing where a copied map says a place is, or where it truly is: the first shows it is not there, the second puts
## the mark right.
func _correct(lv: Node, mk: MapKnowledge, slot: int, pos: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var here := Vector2(pos.x, pos.z)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _correct:957")
	var rm := _reg("resolve_m", 22.0)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _correct:958")
	var tk: Dictionary = _words("talk")
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _correct:959")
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
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _journal:978")
	var surf: Object = s.get(&"surfaces") as Object if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _journal:979")
	if surf != null and title != "":
		var answer := String(surf.call(&"submit", _slot(lv), &"add_journal", {"kind": &"rumour", "title": title, "body": body}))
		journal_log.append({"title": title, "answer": answer})
		if journal_log.size() > 24:
			journal_log.remove_at(0)


func _quest_rumour(lv: Node, rid: String, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _quest_rumour:988")
	var ql: Object = s.get(&"quest_log") as Object if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _quest_rumour:989")
	if ql != null and text != "":
		ql.call(&"record_rumor", _slot(lv), {"rumor_id": rid, "settlement_id": int(s.get(&"active_settlement_id")), "tick": _tick(lv), "text": text})


func _toast(lv: Node, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	if text == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _toast:996")
	toast_log.append(text)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _toast:997")
	if toast_log.size() > 24:
		toast_log.remove_at(0)
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _toast:999")
	var hud: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "valley_rumours.gd _toast:1000")
	if hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)

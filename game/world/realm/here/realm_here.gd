class_name RealmHere
extends RefCounted
## Whose land the walked country is, step by step, and what tells a traveller that he has walked into another realm (cloud CT,
## docs/cloud/ct/REALM.md). The Chronicle's settlements know their owner now; the ground between them belongs to the realm of the
## nearest of them, by road for whoever is on a road, so that the land ends where the border post stands (WarPlaces: half way by road).
##
##   realm_at   pure: the settlement a point belongs to, and how far past the middle he is; `hold` keeps him where he was for a while
##   step       pure: from a reading to the next, whether that is a crossing to be told (once, not again for walking up and down a border)
##   changes    what is other over there: ruler, war between the two, one law that touches him, the tax
##
## ValleyLife provider "realm_here", for the frame alone (`_post_watch`: BorderDesk's guard). Nothing is saved: a journey opened stands
## where it stands, and is told of the next border. No draws. Per lv.local_slot.

const SUB := "realm/border_words.json"
const NOTICE := "realm_border"
const POLL_S := 0.5
const FACTS_S := 5.0
const ON_ROAD_M := 30.0
const HOLD_M := 24.0               # so much nearer the other side must be (twelve metres past the middle, on a road)
const AGAIN_M := 160.0             # and so much, before the same border is a border again
const TAX_FELT := 0.005            # half a copper in the hundred

var here := 0                      # the realm he is in, 0 nobody's
var town := 0                      # the settlement whose ground that is
var started := false
var told: Array = []               # every crossing told: {from, to, text, tick} (tests)
var facts: Dictionary = {}         # read(): {towns, realms}
var state: Dictionary = {}         # step()'s
var _t := 0.0
var _facts_t := 0.0
var _dist: Dictionary = {}         # town node -> {node: metres}
var _dist_of: Array = []
var _lean: Dictionary = {}
var _lean_of := ""
var _of := 0
static var planted := ""           # tests only: "deaf" tells no crossing, "wobble" tells every one, "stale" keeps the owners of the first reading


# ------------------------------------------------------------------ pure

## {towns: {sid: {pos, radius, name, owner}}, realms: {id: row of get_realms}}: the walked settlements of `plan` as the Chronicle has them now.
static func read(ch: Object, plan: Dictionary) -> Dictionary:
	var out := {"towns": {}, "realms": {}}
	if ch == null or not ch.has_method(&"get_realms") or not ch.has_method(&"get_settlements"):
		return out
	for r: Dictionary in ch.call(&"get_realms"):
		if bool(r.get("alive", true)):
			out["realms"][int(r["id"])] = r
	var at := {}
	for h: Dictionary in plan.get("hamlets", []):
		at[int(h.get("settlement_id", 0))] = h
	for st: Dictionary in ch.call(&"get_settlements"):
		var sid := int(st["id"])
		if sid != 0 and at.has(sid):
			var owner := int(st.get("owner", 0))
			out["towns"][sid] = {"pos": at[sid]["pos"], "radius": float((at[sid] as Dictionary).get("radius_m", 50.0)), "name": String(st.get("name", "")),
				"owner": owner if (out["realms"] as Dictionary).has(owner) else 0}
	return out


## Every way through the net from each settlement: {sid: {node: metres}}.
static func distances(net: Dictionary) -> Dictionary:
	var out := {}
	var ways: Dictionary = net.get("ways", {})
	for sid: int in (net.get("sids", {}) as Dictionary):
		var d := {String(net["sids"][sid]): 0.0}
		var open: Array = [String(net["sids"][sid])]
		while not open.is_empty():
			open.sort_custom(func(a: String, b: String) -> bool: return float(d[a]) < float(d[b]))
			var at: String = open.pop_front()
			for e: Dictionary in ways.get(at, []):
				var to := String(e["to"])
				var m := float(d[at]) + float(e["len"])
				if m < float(d.get(to, INF)):
					d[to] = m
					if not open.has(to):
						open.append(to)
		out[sid] = d
	return out


## Where `p` lies on the roads: {road, a, b, s, len, off}, {} further than `within` from every one of the net's.
static func on_road(p: Vector2, net: Dictionary, roads: Dictionary, within := ON_ROAD_M) -> Dictionary:
	var out := {}
	var best := within
	for a: String in net.get("ways", {}):
		for e: Dictionary in net["ways"][a]:
			if not bool(e["fwd"]) or not roads.has(e["road"]):
				continue
			var r: Dictionary = roads[e["road"]]
			if r.has("bbox") and not (r["bbox"] as Rect2).grow(best).has_point(p):
				continue
			var pts: PackedVector2Array = r["pts"]
			var at := 0.0
			for i in range(1, pts.size()):
				var q := Geometry2D.get_closest_point_to_segment(p, pts[i - 1], pts[i])
				var off := q.distance_to(p)
				if off < best:
					best = off
					out = {"road": String(e["road"]), "a": a, "b": String(e["to"]), "s": at + q.distance_to(pts[i - 1]), "len": float(e["len"]), "off": off}
				at += pts[i].distance_to(pts[i - 1])
	return out


## A post that found no room half way stands a little further along: on its road the land ends where the bar is. {road: [settlement, metres
## it is further from the post than the other one]}. `posts`: WarPlaces' rows, whose ids name their two settlements.
static func leans(posts: Array, towns: Dictionary, net: Dictionary, roads: Dictionary, dist: Dictionary) -> Dictionary:
	var out := {}
	for r: Dictionary in posts:
		var two := String(r["id"]).get_slice(":", 2).split("-")
		if two.size() == 2 and towns.has(int(two[0])) and towns.has(int(two[1])):
			var far := reach(Vector2((r["pos"] as Vector3).x, (r["pos"] as Vector3).z), towns, net, roads, dist)
			out[String(r["road"])] = [int(two[0]), float(far[int(two[0])]) - float(far[int(two[1])])]
	return out


## How far `p` is from each settlement: by road where he is on one (`dist`: distances()), else as the crow flies.
static func reach(p: Vector2, towns: Dictionary, net: Dictionary = {}, roads: Dictionary = {}, dist: Dictionary = {}, lean: Dictionary = {}) -> Dictionary:
	var out := {}
	var r := on_road(p, net, roads) if not net.is_empty() else {}
	for sid: int in towns:
		var d: Dictionary = dist.get(sid, {})
		out[sid] = minf(float(d.get(r["a"], INF)) + float(r["s"]), float(d.get(r["b"], INF)) + float(r["len"]) - float(r["s"])) if not r.is_empty() else INF
	if out.values().any(func(m: float) -> bool: return m == INF):          # off the roads, or a town no road leads to: one measure for all
		for sid: int in towns:
			out[sid] = (towns[sid]["pos"] as Vector2).distance_to(p)
	elif lean.has(r.get("road", "")) and out.has(int(lean[r["road"]][0])):
		out[int(lean[r["road"]][0])] -= float(lean[r["road"]][1])
	return out


## The settlement whose land `p` is, by `reach`: {town, realm, past}. `was`: the realm he was in, left only once another is HOLD_M nearer.
## `past`: how much nearer his realm's settlement is than the nearest of any other (INF in one realm's land).
static func realm_at(far: Dictionary, towns: Dictionary, was := -1) -> Dictionary:
	var by := {}                    # realm -> its nearest settlement
	var sids: Array = far.keys()
	sids.sort()
	for sid: int in sids:
		var o := int(towns[sid]["owner"])
		if not by.has(o) or float(far[sid]) < float(far[by[o]]):
			by[o] = sid
	if by.is_empty():
		return {}
	var best := -1
	for o: int in by:
		if best < 0 or float(far[by[o]]) < float(far[by[best]]):
			best = o
	if was != best and by.has(was) and float(far[by[was]]) - float(far[by[best]]) < HOLD_M:
		best = was
	var next := INF
	for o: int in by:
		if o != best:
			next = minf(next, float(far[by[o]]))
	return {"town": int(by[best]), "realm": best, "past": next - float(far[by[best]])}


## From `st` ({realm, town, said, quiet}, {} at first) with the reading `at` to the next: {.., tell: the realm he was last told of, or -1}.
## The land of a town that changed hands under him is no crossing: nobody walked anywhere, and the town itself speaks of it.
static func step(st: Dictionary, at: Dictionary) -> Dictionary:
	var out := {"realm": int(at["realm"]), "town": int(at["town"]), "said": int(st.get("said", at["realm"])), "quiet": bool(st.get("quiet", false)), "tell": -1}
	if st.is_empty():
		return out
	if int(st["town"]) == int(at["town"]) and int(st["realm"]) != int(at["realm"]):
		out["said"] = int(at["realm"])
	if float(at["past"]) >= AGAIN_M:
		out["quiet"] = false
	if int(out["said"]) != int(at["realm"]) and (not bool(out["quiet"]) or planted == "wobble"):
		out["tell"] = int(out["said"])
	return out


## What is other in the realm `b` for one who comes from `a`: {realm, ruler, from, war, law, law_side: "in"/"out"/"", tax: "harder"/"lighter"/""}.
static func changes(session: Object, realms: Dictionary, a: int, b: int, casts := true) -> Dictionary:
	var to: Dictionary = realms.get(b, {})
	var of: Dictionary = realms.get(a, {})
	var out := {"realm": String(to.get("name", "")), "ruler": String(to.get("leader_name", "")), "from": String(of.get("name", "")),
		"war": at_war(realms, a, b), "law": "", "law_side": "", "tax": ""}
	if to.is_empty():
		return out
	var book := RealmLawBook.of(session)
	if book != null:
		var ch := RealmLaws.change(_tags(book, a), _tags(book, b))
		for side: String in ["in", "out"]:
			for t: String in word_list("laws_order"):
				if out["law"] == "" and (ch[side] as Array).has(t) and (casts or t != RealmLaws.CASTING):
					out["law"] = t
					out["law_side"] = side
	var cr: Object = session.get(&"chronicle") if session != null else null
	if not of.is_empty() and cr != null and cr.has_method(&"get_realm_policy"):
		var more := float((cr.call(&"get_realm_policy", b) as Dictionary).get("tax_rate", 0.0)) - float((cr.call(&"get_realm_policy", a) as Dictionary).get("tax_rate", 0.0))
		out["tax"] = "harder" if more >= TAX_FELT else ("lighter" if more <= -TAX_FELT else "")
	return out


static func _tags(book: RealmLawBook, rid: int) -> Array:
	return book.laws_of(rid).map(func(l: Dictionary) -> String: return String(l["tag"])) if rid != 0 else []


static func at_war(realms: Dictionary, a: int, b: int) -> bool:
	return a != 0 and b != 0 and Array((realms.get(b, {}) as Dictionary).get("at_war_with", [])).any(func(x: Variant) -> bool: return int(x) == a)


## The notice: whose land and who rules it (or the war), then one thing that is other: a law, else the tax.
static func line(c: Dictionary, home := false) -> String:
	if String(c["realm"]) == "":
		return word("enter_none")
	var key := "enter_war" if bool(c["war"]) else ("enter_home" if home else ("enter" if String(c["ruler"]) != "" else "enter_empty"))
	var more := ""
	if String(c["law"]) != "":
		more = String((words().get("laws_" + String(c["law_side"]), {}) as Dictionary).get(c["law"], ""))
	elif String(c["tax"]) != "":
		more = word("tax_" + String(c["tax"]), c)
	return (word(key, c) + " " + more).strip_edges()


# ------------------------------------------------------------------ words

static func words() -> Dictionary:
	return ThemeData.table(SUB)


static func word_list(key: String) -> Array:
	return words().get(key, []) as Array


static func word(key: String, vars: Dictionary = {}) -> String:
	return RealmLaws.fill(String(words().get(key, "")), vars)


# ------------------------------------------------------------------ the frame

static func of(lv: Node) -> RealmHere:
	var vl := ValleyLife.of(lv)
	return vl.provider("realm_here") as RealmHere if vl != null else null


func on_loaded(_lv: Node) -> void:
	started = false
	state = {}
	facts = {}
	_dist = {}
	_dist_of = []


func on_valley_tick(lv: Node, dt: float) -> void:
	_t -= dt
	_facts_t -= dt
	if _t > 0.0:
		return
	_t = POLL_S
	look(lv)


## The settlements and realms now, read again every few seconds and whenever asked for `fresh`.
func now(lv: Node, fresh := false) -> Dictionary:
	var s: Object = lv.get(&"session")
	var id := s.get_instance_id() if s != null else 0
	if id != _of:
		_of = id
		on_loaded(lv)
	if facts.is_empty() or ((fresh or _facts_t <= 0.0) and planted != "stale"):
		_facts_t = FACTS_S
		facts = read(s.get(&"chronicle") as Object if s != null else null, RoadLife.plan_of(lv))
	return facts


## The realm whose land `p` is ({} without the open country): realm_at of the living world.
func at(lv: Node, p: Vector2, was := -1) -> Dictionary:
	var f := now(lv)
	if (f["towns"] as Dictionary).is_empty():
		return {}
	var rl := ValleyLife.of(lv).provider("roadlife") as RoadLife
	var roads := rl.roads(lv) if rl != null else {}
	var net := rl.net() if rl != null else {}
	if _dist_of.is_empty() or not is_same(_dist_of[0], net):
		_dist_of = [net]
		_dist = distances(net)
		_lean_of = ""
	var posts := BorderDesk.posts(lv)
	var key := str(posts.map(func(q: Dictionary) -> String: return "%s@%s" % [q["id"], q["pos"]]))
	if key != _lean_of:
		_lean_of = key
		_lean = leans(posts, f["towns"], net, roads, _dist)
	return realm_at(reach(p, f["towns"], net, roads, _dist, _lean), f["towns"], was)


func look(lv: Node) -> void:
	var a: Variant = lv.get(&"player_actor")
	if not (a is Node3D) or not is_instance_valid(a) or not (a as Node3D).is_inside_tree() or bool(lv.get(&"_in_dungeon")) or RoadLife.plan_of(lv).is_empty():
		return
	var p := Vector2((a as Node3D).global_position.x, (a as Node3D).global_position.z)
	var r := at(lv, p, here if started else -1)
	if r.is_empty():
		return
	if started and (facts["towns"] as Dictionary).has(town) and int(facts["towns"][town]["owner"]) != here:      # taken under his feet
		here = int(facts["towns"][town]["owner"])
		state["realm"] = here
		state["said"] = here
		r = at(lv, p, here)
	state = step(state, r)
	var was := here
	here = int(r["realm"])
	town = int(r["town"])
	if started and was != here:
		BorderDesk.crossed(lv, self, p, was, here)
	started = true
	if int(state["tell"]) >= 0 and planted != "deaf":
		_tell(lv, int(state["tell"]))
	BorderDesk.watch(lv, self, p)


## Told when the notices have room (ValleyFirstHour); until then it waits here, where it is dropped if he goes back first.
func _tell(lv: Node, from: int) -> void:
	var s: Object = lv.get(&"session")
	var f := now(lv, true)
	var c := changes(s, f["realms"], from, here, _casts(s, int(lv.get(&"local_slot"))))
	var home := int((f["towns"] as Dictionary).get(ValleyPlaces.home_sid(s as ValleySession), {}).get("owner", 0))
	var text := line(c, here == home and here != 0)
	var fh := lv.get_node_or_null(ValleyFirstHour.NODE_NAME) as ValleyFirstHour
	if fh != null and not fh.may_show(text, NOTICE):
		return
	state["said"] = here
	state["quiet"] = true
	told.append({"from": from, "to": here, "text": text, "tick": int((s.get(&"chronicle") as Object).call(&"get_tick"))})
	ValleyFirstHour.tell(lv, text, NOTICE, 6.0)


static func _casts(s: Object, slot: int) -> bool:
	var c := SpellCraft.of(s)
	return c != null and not c.known(slot, "schools").is_empty()

class_name PlaceTroubles
extends RefCounted
## Cloud Y (ledger G128; docs/cloud/y/ENTERING.md): whoever comes into a town of the country finds what is really wrong there. The
## ValleyLife provider "entering": when the player crosses the edge of a region town, on foot, in the saddle or set down by a trip,
## the town's live crises are read from the Chronicle (TownLife.crises_at) and one of them is opened as a Situation by the
## density director itself, under its caps and cooldowns. No crisis, no Situation.
##
##   somebody calls to him in the street (AmbientBarkGate); whoever he first talks to there says what it is and who can tell more
##   (SettlementTalk); that keeper's card has the town's matter (cloud CT, TownMatter: two sides, a choice that costs, an end that
##   is felt in the town's prices and friendships). When the matter is done the Situation is resolved, when it went badly or
##   passed without him it is moot, and the board and the townsfolk say so.
##
## One of these at a time for a slot; a town that opened one is left alone for again_days. Off with quests.director_strength "off" or
## quests.density 0. No draw: which crisis, which kind and which words follow from the Chronicle, the day and the town.
## Per slot (lv.local_slot); what is kept is EnteringLog's.

const REL := "surfacing/entering.json"

static var _doc: Dictionary = {}

var last := {}                   # why the last entering came out as it did (tests, the F3 page): {town, opened, why}
var _at := 0                     # the settlement he is in, 0 on the road
var _t := 0.0
var _tries := 0
var _circles: Dictionary = {}    # settlement id -> [centre, radius]
var _circles_of := 0


static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _doc.is_empty():
		var v: Variant = DataRoot.load_json(REL)
		_doc = v if v is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "place_troubles.gd doc:33")
	return _doc


static func rule(key: String, dflt: float) -> float:
	var zzt := Time.get_ticks_usec()
	return float((doc().get("rules", {}) as Dictionary).get(key, dflt))


static func word(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((doc().get("words", {}) as Dictionary).get(key, ""))


# ------------------------------------------------------------------ the rules (pure)

## Which of the data's rows is opened: the first whose crisis the town has and whose crisis the town's own matter is about. {} for none.
static func choose(crises: Array, matter_needs: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for t_v: Variant in (doc().get("troubles", []) as Array):
		var t: Dictionary = t_v
		if (String(t["crisis"]) in crises) and (String(t["crisis"]) in matter_needs):
			return t
	zzt = LoadTrace.zz(zzt, "place_troubles.gd choose:52")
	return {}


## Inside the town now? He is in from `r + in_m`, and out again only past `r + out_m`, so nobody enters twice on its edge.
static func is_inside(was_in: bool, dist: float, r: float) -> bool:
	var zzt := Time.get_ticks_usec()
	return dist <= r + (rule("out_m", 45.0) if was_in else rule("in_m", 14.0))


## Asks the director for the one Situation: {ok, quest, why}. `row` is the Chronicle's settlement.
static func open_one(density: Object, row: Dictionary, trouble: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if density == null or float(density.get(&"director_strength")) <= 0.0 or float(density.get(&"density_knob")) <= 0.0:
		return {"ok": false, "why": "off"}
	zzt = LoadTrace.zz(zzt, "place_troubles.gd open_one:64")
	var sid := int(row.get("id", 0))
	zzt = LoadTrace.zz(zzt, "place_troubles.gd open_one:65")
	for q: Dictionary in (density.get(&"beat_engine") as Object).call(&"get_quests_by_state", "active"):
		if int(q.get("settlement_id", 0)) == sid and String(q.get("situation_kind", "")) in (trouble["kinds"] as Array):
			return {"ok": true, "quest": String(q["quest_id"]), "why": "stood open"}      # it is there already: he hears of that one
	zzt = LoadTrace.zz(zzt, "place_troubles.gd open_one:68")
	density.call(&"know_settlement", row)
	zzt = LoadTrace.zz(zzt, "place_troubles.gd open_one:69")
	var why := "no kind"
	zzt = LoadTrace.zz(zzt, "place_troubles.gd open_one:70")
	for k: Variant in (trouble["kinds"] as Array):
		var r: Dictionary = density.call(&"try_spawn_situation", String(k), sid)
		if bool(r.get("ok", false)):
			return {"ok": true, "quest": String((r["quest"] as Dictionary)["quest_id"]), "why": "opened"}
		why = String(r.get("blocked_by", why))
	zzt = LoadTrace.zz(zzt, "place_troubles.gd open_one:75")
	return {"ok": false, "why": why}


## One of `lines`, the same for the same town on the same day.
static func line_of(lines: Array, sid: int, day: int) -> String:
	var zzt := Time.get_ticks_usec()
	return String(lines[posmod(sid * 7 + day, lines.size())]) if not lines.is_empty() else ""


# ------------------------------------------------------------------ in the world

static func _life(lv: Node) -> TownLife:
	var zzt := Time.get_ticks_usec()
	var vl := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _life:87")
	return vl.provider("townlife") as TownLife if vl != null else null


static func _matter(tl: TownLife) -> TownMatter:
	var zzt := Time.get_ticks_usec()
	return tl.handlers.get("matter", null) as TownMatter if tl != null else null


static func _of(lv: Node) -> PlaceTroubles:
	var zzt := Time.get_ticks_usec()
	var vl := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _of:96")
	return vl.provider("entering") as PlaceTroubles if vl != null else null


func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_t += dt
	zzt = LoadTrace.zz(zzt, "place_troubles.gd on_valley_tick:101")
	if _t < rule("poll_s", 1.0):
		return
	zzt = LoadTrace.zz(zzt, "place_troubles.gd on_valley_tick:103")
	_t = 0.0
	zzt = LoadTrace.zz(zzt, "place_troubles.gd on_valley_tick:104")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "place_troubles.gd on_valley_tick:105")
	var body := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "place_troubles.gd on_valley_tick:106")
	if s == null or body == null or not is_instance_valid(body) or s.get(&"chronicle") == null or SettlementServices.design_of(lv) == null:
		return
	zzt = LoadTrace.zz(zzt, "place_troubles.gd on_valley_tick:108")
	var tl := _life(lv)
	zzt = LoadTrace.zz(zzt, "place_troubles.gd on_valley_tick:109")
	if tl == null:
		return
	zzt = LoadTrace.zz(zzt, "place_troubles.gd on_valley_tick:111")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "place_troubles.gd on_valley_tick:112")
	_follow(lv, tl, slot)
	zzt = LoadTrace.zz(zzt, "place_troubles.gd on_valley_tick:113")
	var town := _town_at(lv, tl, Vector2(body.global_position.x, body.global_position.z))
	zzt = LoadTrace.zz(zzt, "place_troubles.gd on_valley_tick:114")
	var now := int(town.get("settlement_id", 0))
	zzt = LoadTrace.zz(zzt, "place_troubles.gd on_valley_tick:115")
	if now != _at:
		_at = now
		_tries = int(rule("bark_tries", 40.0))
		if now != 0:
			last = _enter(lv, tl, slot, town)
	elif now != 0 and _tries > 0:
		_call_out(lv, tl, slot, town, body)


## The region town he stands in, {} on the road.
func _town_at(lv: Node, tl: TownLife, at: Vector2) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var list := tl.towns(lv)
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _town_at:127")
	var key := SettlementServices.design_of(lv).get_instance_id()
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _town_at:128")
	if key != _circles_of:
		_circles_of = key
		_circles.clear()
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _town_at:131")
	var best: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _town_at:132")
	var best_d := INF
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _town_at:133")
	for e: Dictionary in list:
		var t: Dictionary = e["town"]
		var sid := int(t.get("settlement_id", 0))
		if sid == 0 or not bool(t.get("own_people", false)):
			continue
		if not _circles.has(sid):
			_circles[sid] = circle_of(t)
		var c: Array = _circles[sid]
		var d := at.distance_to(c[0])
		if is_inside(sid == _at, d, float(c[1])) and d - float(c[1]) < best_d:
			best_d = d - float(c[1])
			best = t
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _town_at:145")
	return best


## [centre, radius] of a town record: its centre and its outermost house.
static func circle_of(town: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var c: Vector2 = town.get("centre", Vector2.ZERO)
	zzt = LoadTrace.zz(zzt, "place_troubles.gd circle_of:151")
	var r := 10.0
	zzt = LoadTrace.zz(zzt, "place_troubles.gd circle_of:152")
	for b: Dictionary in (town.get("buildings", []) as Array):
		var p: Vector3 = b["pos"]
		r = maxf(r, c.distance_to(Vector2(p.x, p.z)))
	zzt = LoadTrace.zz(zzt, "place_troubles.gd circle_of:155")
	return [c, r]


static func _row(lv: Node, sid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ch: Object = (lv.get(&"session") as Object).get(&"chronicle")
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _row:160")
	for r: Variant in (ch.call(&"get_settlements") as Array):
		if r is Dictionary and int((r as Dictionary).get("id", 0)) == sid:
			return r
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _row:163")
	return {}


func _enter(lv: Node, tl: TownLife, slot: int, town: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sid := int(town["settlement_id"])
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _enter:168")
	var log := EnteringLog.of(lv.get(&"session"))
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _enter:169")
	var day := tl.today(lv)
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _enter:170")
	var out := {"town": String(town["name"]), "sid": sid, "opened": false, "why": ""}
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _enter:171")
	var had: Dictionary = log.towns(slot).get(str(sid), {})
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _enter:172")
	if not had.is_empty() and (bool(had["open"]) or day - int(had["day"]) < int(rule("again_days", 12.0))):
		out["why"] = "known"
		return out
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _enter:175")
	if log.open_at(slot) != 0:
		out["why"] = "one at a time"
		return out
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _enter:178")
	var crises := tl.crises_at(lv, String(town["sid"]))
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _enter:179")
	if crises.is_empty():
		out["why"] = "calm"
		return out
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _enter:182")
	var tm := _matter(tl)
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _enter:183")
	var on: Dictionary = tm.state(tl, lv, String(town["sid"])) if tm != null else {}
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _enter:184")
	var needs: Array = (TownMatter.matter(String(on.get("id", ""))).get("needs", {}) as Dictionary).get("crises_any", []) if String(on.get("stage", "")) == "offer" else []
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _enter:185")
	var tr := choose(crises, needs)
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _enter:186")
	if tr.is_empty():
		out["why"] = "nobody to put it to him"
		return out
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _enter:189")
	var board: Object = (lv.get(&"session") as Object).get(&"quest_board")
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _enter:190")
	var got := open_one(board.call(&"ensure_density") if board != null else null, _row(lv, sid), tr)
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _enter:191")
	out["why"] = got["why"]
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _enter:192")
	if not bool(got["ok"]):
		return out
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _enter:194")
	out["opened"] = true
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _enter:195")
	out["crisis"] = String(tr["crisis"])
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _enter:196")
	out["quest"] = String(got["quest"])
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _enter:197")
	log.put(slot, sid, {"day": day, "crisis": String(tr["crisis"]), "quest": String(got["quest"]), "matter": String(on["id"]),
		"n": int(tm.record(tl, lv, String(town["sid"])).get("n", 0)), "heard": false, "took": false, "open": true}, int(rule("towns_cap", 24.0)))
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _enter:199")
	return out


static func _trouble(crisis: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for t_v: Variant in (doc().get("troubles", []) as Array):
		if String((t_v as Dictionary)["crisis"]) == crisis:
			return t_v
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _trouble:206")
	return {}


## Who can tell more: the words' {town}, {teller}, {shop}; {} when the matter is not to be had any more.
static func _names(lv: Node, tl: TownLife, sid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var tm := _matter(tl)
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _names:212")
	var key := "s%d" % sid
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _names:213")
	var on: Dictionary = tm.state(tl, lv, key) if tm != null else {}
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _names:214")
	if String(on.get("stage", "")) != "offer":
		return {}
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _names:216")
	var b := tl.business(lv, String(on["teller"]))
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _names:217")
	return {"town": String(tl.town_of(lv, key).get("name", "")), "teller": String(b.get("keeper", "")), "shop": String(b.get("name", ""))} if not b.is_empty() else {}


## Somebody near him in the street calls out, once, while he has not heard it yet.
func _call_out(lv: Node, tl: TownLife, slot: int, town: Dictionary, body: Node3D) -> void:
	var zzt := Time.get_ticks_usec()
	_tries -= 1
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _call_out:223")
	var sid := int(town["settlement_id"])
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _call_out:224")
	var rec: Dictionary = EnteringLog.of(lv.get(&"session")).towns(slot).get(str(sid), {})
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _call_out:225")
	if rec.is_empty() or not bool(rec["open"]) or bool(rec["heard"]):
		_tries = 0
		return
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _call_out:228")
	var sc := SettlementTalk.crowd_of(lv)
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _call_out:229")
	var ai: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _call_out:230")
	var gate: AmbientBarkGate = (ai as Object).get(&"gate") as AmbientBarkGate if ai is Object and is_instance_valid(ai) else null
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _call_out:231")
	if sc == null or gate == null:
		return
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _call_out:233")
	var near: Array[SettlementCrowd.Agent] = []
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _call_out:234")
	for a: SettlementCrowd.Agent in sc.drawn_agents():
		if a.pos.distance_to(body.global_position) < rule("hear_m", 11.5):
			near.append(a)
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _call_out:237")
	near.sort_custom(func(a: SettlementCrowd.Agent, b: SettlementCrowd.Agent) -> bool:
		return a.pos.distance_squared_to(body.global_position) < b.pos.distance_squared_to(body.global_position))
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _call_out:239")
	var lines: Array = _trouble(String(rec["crisis"])).get("bark", [])
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _call_out:240")
	var yaw := float(body.get(&"face_yaw")) if body.get(&"face_yaw") != null else 0.0
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _call_out:241")
	for a: SettlementCrowd.Agent in near:
		for k in lines.size():
			var line := line_of(lines, sid, tl.today(lv) + k)
			if a.name.length() + line.length() + 2 <= gate.max_chars and gate.say(a.name, line, {"speaker_pos": a.pos, "listener_pos": body.global_position,
					"listener_forward": Vector3(sin(yaw), 0.0, cos(yaw)), "priority": AmbientBarkGate.PRIORITY_BARK, "head_node": a.rig, "head_height": a.rig.height if a.rig != null else 1.7}):
				_tries = 0
				return


## SettlementTalk, as a talk opens in settlement `sid`: the first person he speaks to tells him ([] when there is nothing to tell).
static func talk_lines(lv: Node, slot: int, sid: int) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "place_troubles.gd talk_lines:253")
	if lv == null or not is_instance_valid(lv) or _of(lv) == null:
		return out
	zzt = LoadTrace.zz(zzt, "place_troubles.gd talk_lines:255")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "place_troubles.gd talk_lines:256")
	var rec: Dictionary = EnteringLog.of(s).towns(slot).get(str(sid), {}) if s != null else {}
	zzt = LoadTrace.zz(zzt, "place_troubles.gd talk_lines:257")
	if rec.is_empty() or not bool(rec["open"]) or bool(rec["heard"]):
		return out
	zzt = LoadTrace.zz(zzt, "place_troubles.gd talk_lines:259")
	var tl := _life(lv)
	zzt = LoadTrace.zz(zzt, "place_troubles.gd talk_lines:260")
	var v := _names(lv, tl, sid)
	zzt = LoadTrace.zz(zzt, "place_troubles.gd talk_lines:261")
	if v.is_empty():
		return out
	zzt = LoadTrace.zz(zzt, "place_troubles.gd talk_lines:263")
	out.append(TownModel.fill(line_of(_trouble(String(rec["crisis"])).get("say", []), sid, tl.today(lv)), v))
	zzt = LoadTrace.zz(zzt, "place_troubles.gd talk_lines:264")
	rec["heard"] = true
	zzt = LoadTrace.zz(zzt, "place_troubles.gd talk_lines:265")
	var sf: Object = s.get(&"surfaces")
	zzt = LoadTrace.zz(zzt, "place_troubles.gd talk_lines:266")
	if sf != null:
		sf.call(&"submit", slot, &"add_journal", {"kind": &"rumour", "title": TownModel.fill(word("journal"), v), "body": TownModel.fill(word("journal_body"), v)})
	zzt = LoadTrace.zz(zzt, "place_troubles.gd talk_lines:268")
	SettlementReasons.pin(s, slot, TownModel.fill(word("pin"), v), sid)
	zzt = LoadTrace.zz(zzt, "place_troubles.gd talk_lines:269")
	return out


## How the town's matter goes, told to the director: taken up is accepted, carried through is resolved, anything else is moot.
func _follow(lv: Node, tl: TownLife, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _follow:275")
	var log := EnteringLog.of(s)
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _follow:276")
	var sid := log.open_at(slot)
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _follow:277")
	if sid == 0:
		return
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _follow:279")
	var rec: Dictionary = log.towns(slot)[str(sid)]
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _follow:280")
	var board: Object = s.get(&"quest_board")
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _follow:281")
	var density: Object = board.call(&"ensure_density") if board != null else null
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _follow:282")
	var tm := _matter(tl)
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _follow:283")
	if density == null or tm == null:
		return
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _follow:285")
	var key := "s%d" % sid
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _follow:286")
	var on := tm.state(tl, lv, key)          # brings the town's record up to today
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _follow:287")
	var tr := tm.record(tl, lv, key)
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _follow:288")
	var qid := String(rec["quest"])
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _follow:289")
	var begun := int(tr.get("n", 0)) > int(rec["n"])
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _follow:290")
	if begun and String(tr.get("stage", "")) != "":
		if not bool(rec["took"]):
			rec["took"] = true
			rec["heard"] = true
			board.call(&"_ensure_density_slot", slot)
			density.call(&"accept_quest", slot, qid)
		return
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _follow:297")
	var town_name := String(tl.town_of(lv, key).get("name", ""))
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _follow:298")
	var about := word("over").format({"town": town_name})
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _follow:299")
	if begun:
		rec["open"] = false
		var lo := tl.last_outcome
		about = String(TownMatter.mark_on(tr, tl.today(lv)).get("about", ""))      # the town's own words for how it came out
		if about == "":
			about = word("lapsed").format({"town": town_name})
		if String(lo.get("beat", "")) == "end" and String(lo.get("matter", "")) == String(rec["matter"]) and bool(rec["took"]):
			if bool(lo.get("won", false)):
				_resolve(density, slot, qid)
			else:
				density.call(&"resolve_quest_moot", qid, town_name, about)
		else:
			density.call(&"resolve_quest_moot", qid, town_name, about)
		_tell_board(board, density, qid, about.format({"town": town_name}))
	elif not (String(rec["crisis"]) in tl.crises_at(lv, key)) or String(on.get("stage", "")) != "offer":
		rec["open"] = false                   # the carts are back, the siege is lifted: nobody needed him
		density.call(&"resolve_quest_moot", qid, town_name, about)
		_tell_board(board, density, qid, about.format({"town": town_name}))


## The director's own way of a quest that was done: the choice of the best name among those it offers.
static func _resolve(density: Object, slot: int, qid: String) -> void:
	var zzt := Time.get_ticks_usec()
	var q: Dictionary = (density.get(&"beat_engine") as Object).call(&"get_quest", qid)
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _resolve:322")
	var best := ""
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _resolve:323")
	var best_v := -INF
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _resolve:324")
	for o: Dictionary in (q.get("resolution_options", []) as Array):
		var v := float(o.get("fame_delta", 0.0)) - 2.0 * float(o.get("infamy_delta", 0.0)) + 0.01 * float(o.get("reputation_delta", 0))
		if v > best_v:
			best_v = v
			best = String(o["choice_id"])
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _resolve:329")
	density.call(&"resolve_quest_branch", slot, qid, best)


## The board and the townsfolk say what really came of it, not the director's stock words for a quest that others settled.
static func _tell_board(board: Object, density: Object, qid: String, about: String) -> void:
	var zzt := Time.get_ticks_usec()
	var q: Dictionary = (density.get(&"beat_engine") as Object).call(&"get_quest", qid)
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _tell_board:335")
	var st := String(q.get("state", ""))
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _tell_board:336")
	if st == "" or st == "active":
		return
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _tell_board:338")
	board.call(&"_proclaim", q, st, "m5")
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _tell_board:339")
	var rows: Array = board.get(&"proclamations")
	zzt = LoadTrace.zz(zzt, "place_troubles.gd _tell_board:340")
	if not rows.is_empty() and String((rows[0] as Dictionary)["quest_id"]) == qid:
		(rows[0] as Dictionary)["text"] = about

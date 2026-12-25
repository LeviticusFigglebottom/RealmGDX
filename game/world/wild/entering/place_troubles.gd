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
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = doc_q115()
	ValleyLife.QE("place_troubles.doc", _qt)
	return _qr


static func doc_q115() -> Dictionary:
	if _doc.is_empty():
		var v: Variant = DataRoot.load_json(REL)
		_doc = v if v is Dictionary else {}
	return _doc


static func rule(key: String, dflt: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = rule_q115(key, dflt)
	ValleyLife.QE("place_troubles.rule", _qt)
	return _qr


static func rule_q115(key: String, dflt: float) -> float:
	return float((doc().get("rules", {}) as Dictionary).get(key, dflt))


static func word(key: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = word_q115(key)
	ValleyLife.QE("place_troubles.word", _qt)
	return _qr


static func word_q115(key: String) -> String:
	return String((doc().get("words", {}) as Dictionary).get(key, ""))


# ------------------------------------------------------------------ the rules (pure)

## Which of the data's rows is opened: the first whose crisis the town has and whose crisis the town's own matter is about. {} for none.
static func choose(crises: Array, matter_needs: Array) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = choose_q115(crises, matter_needs)
	ValleyLife.QE("place_troubles.choose", _qt)
	return _qr


static func choose_q115(crises: Array, matter_needs: Array) -> Dictionary:
	for t_v: Variant in (doc().get("troubles", []) as Array):
		var t: Dictionary = t_v
		if (String(t["crisis"]) in crises) and (String(t["crisis"]) in matter_needs):
			return t
	return {}


## Inside the town now? He is in from `r + in_m`, and out again only past `r + out_m`, so nobody enters twice on its edge.
static func is_inside(was_in: bool, dist: float, r: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_inside_q115(was_in, dist, r)
	ValleyLife.QE("place_troubles.is_inside", _qt)
	return _qr


static func is_inside_q115(was_in: bool, dist: float, r: float) -> bool:
	return dist <= r + (rule("out_m", 45.0) if was_in else rule("in_m", 14.0))


## Asks the director for the one Situation: {ok, quest, why}. `row` is the Chronicle's settlement.
static func open_one(density: Object, row: Dictionary, trouble: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_one_q115(density, row, trouble)
	ValleyLife.QE("place_troubles.open_one", _qt)
	return _qr


static func open_one_q115(density: Object, row: Dictionary, trouble: Dictionary) -> Dictionary:
	if density == null or float(density.get(&"director_strength")) <= 0.0 or float(density.get(&"density_knob")) <= 0.0:
		return {"ok": false, "why": "off"}
	var sid := int(row.get("id", 0))
	for q: Dictionary in (density.get(&"beat_engine") as Object).call(&"get_quests_by_state", "active"):
		if int(q.get("settlement_id", 0)) == sid and String(q.get("situation_kind", "")) in (trouble["kinds"] as Array):
			return {"ok": true, "quest": String(q["quest_id"]), "why": "stood open"}      # it is there already: he hears of that one
	density.call(&"know_settlement", row)
	var why := "no kind"
	for k: Variant in (trouble["kinds"] as Array):
		var r: Dictionary = density.call(&"try_spawn_situation", String(k), sid)
		if bool(r.get("ok", false)):
			return {"ok": true, "quest": String((r["quest"] as Dictionary)["quest_id"]), "why": "opened"}
		why = String(r.get("blocked_by", why))
	return {"ok": false, "why": why}


## One of `lines`, the same for the same town on the same day.
static func line_of(lines: Array, sid: int, day: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = line_of_q115(lines, sid, day)
	ValleyLife.QE("place_troubles.line_of", _qt)
	return _qr


static func line_of_q115(lines: Array, sid: int, day: int) -> String:
	return String(lines[posmod(sid * 7 + day, lines.size())]) if not lines.is_empty() else ""


# ------------------------------------------------------------------ in the world

static func _life(lv: Node) -> TownLife:
	var _qt := ValleyLife.QB()
	var _qr: TownLife = _life_q115(lv)
	ValleyLife.QE("place_troubles._life", _qt)
	return _qr


static func _life_q115(lv: Node) -> TownLife:
	var vl := ValleyLife.of(lv)
	return vl.provider("townlife") as TownLife if vl != null else null


static func _matter(tl: TownLife) -> TownMatter:
	var _qt := ValleyLife.QB()
	var _qr: TownMatter = _matter_q115(tl)
	ValleyLife.QE("place_troubles._matter", _qt)
	return _qr


static func _matter_q115(tl: TownLife) -> TownMatter:
	return tl.handlers.get("matter", null) as TownMatter if tl != null else null


static func _of(lv: Node) -> PlaceTroubles:
	var _qt := ValleyLife.QB()
	var _qr: PlaceTroubles = _of_q115(lv)
	ValleyLife.QE("place_troubles._of", _qt)
	return _qr


static func _of_q115(lv: Node) -> PlaceTroubles:
	var vl := ValleyLife.of(lv)
	return vl.provider("entering") as PlaceTroubles if vl != null else null


func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q115(lv, dt)
	ValleyLife.QE("place_troubles.on_valley_tick", _qt)


func on_valley_tick_q115(lv: Node, dt: float) -> void:
	_t += dt
	if _t < rule("poll_s", 1.0):
		return
	_t = 0.0
	var s: Object = lv.get(&"session")
	var body := lv.get(&"player_actor") as Node3D
	if s == null or body == null or not is_instance_valid(body) or s.get(&"chronicle") == null or SettlementServices.design_of(lv) == null:
		return
	var tl := _life(lv)
	if tl == null:
		return
	var slot := int(lv.get(&"local_slot"))
	_follow(lv, tl, slot)
	var town := _town_at(lv, tl, Vector2(body.global_position.x, body.global_position.z))
	var now := int(town.get("settlement_id", 0))
	if now != _at:
		_at = now
		_tries = int(rule("bark_tries", 40.0))
		if now != 0:
			last = _enter(lv, tl, slot, town)
	elif now != 0 and _tries > 0:
		_call_out(lv, tl, slot, town, body)


## The region town he stands in, {} on the road.
func _town_at(lv: Node, tl: TownLife, at: Vector2) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _town_at_q115(lv, tl, at)
	ValleyLife.QE("place_troubles._town_at", _qt)
	return _qr


func _town_at_q115(lv: Node, tl: TownLife, at: Vector2) -> Dictionary:
	var list := tl.towns(lv)
	var key := SettlementServices.design_of(lv).get_instance_id()
	if key != _circles_of:
		_circles_of = key
		_circles.clear()
	var best: Dictionary = {}
	var best_d := INF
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
	return best


## [centre, radius] of a town record: its centre and its outermost house.
static func circle_of(town: Dictionary) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = circle_of_q115(town)
	ValleyLife.QE("place_troubles.circle_of", _qt)
	return _qr


static func circle_of_q115(town: Dictionary) -> Array:
	var c: Vector2 = town.get("centre", Vector2.ZERO)
	var r := 10.0
	for b: Dictionary in (town.get("buildings", []) as Array):
		var p: Vector3 = b["pos"]
		r = maxf(r, c.distance_to(Vector2(p.x, p.z)))
	return [c, r]


static func _row(lv: Node, sid: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _row_q115(lv, sid)
	ValleyLife.QE("place_troubles._row", _qt)
	return _qr


static func _row_q115(lv: Node, sid: int) -> Dictionary:
	var ch: Object = (lv.get(&"session") as Object).get(&"chronicle")
	for r: Variant in (ch.call(&"get_settlements") as Array):
		if r is Dictionary and int((r as Dictionary).get("id", 0)) == sid:
			return r
	return {}


func _enter(lv: Node, tl: TownLife, slot: int, town: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _enter_q115(lv, tl, slot, town)
	ValleyLife.QE("place_troubles._enter", _qt)
	return _qr


func _enter_q115(lv: Node, tl: TownLife, slot: int, town: Dictionary) -> Dictionary:
	var sid := int(town["settlement_id"])
	var log := EnteringLog.of(lv.get(&"session"))
	var day := tl.today(lv)
	var out := {"town": String(town["name"]), "sid": sid, "opened": false, "why": ""}
	var had: Dictionary = log.towns(slot).get(str(sid), {})
	if not had.is_empty() and (bool(had["open"]) or day - int(had["day"]) < int(rule("again_days", 12.0))):
		out["why"] = "known"
		return out
	if log.open_at(slot) != 0:
		out["why"] = "one at a time"
		return out
	var crises := tl.crises_at(lv, String(town["sid"]))
	if crises.is_empty():
		out["why"] = "calm"
		return out
	var tm := _matter(tl)
	var on: Dictionary = tm.state(tl, lv, String(town["sid"])) if tm != null else {}
	var needs: Array = (TownMatter.matter(String(on.get("id", ""))).get("needs", {}) as Dictionary).get("crises_any", []) if String(on.get("stage", "")) == "offer" else []
	var tr := choose(crises, needs)
	if tr.is_empty():
		out["why"] = "nobody to put it to him"
		return out
	var board: Object = (lv.get(&"session") as Object).get(&"quest_board")
	var got := open_one(board.call(&"ensure_density") if board != null else null, _row(lv, sid), tr)
	out["why"] = got["why"]
	if not bool(got["ok"]):
		return out
	out["opened"] = true
	out["crisis"] = String(tr["crisis"])
	out["quest"] = String(got["quest"])
	log.put(slot, sid, {"day": day, "crisis": String(tr["crisis"]), "quest": String(got["quest"]), "matter": String(on["id"]),
		"n": int(tm.record(tl, lv, String(town["sid"])).get("n", 0)), "heard": false, "took": false, "open": true}, int(rule("towns_cap", 24.0)))
	return out


static func _trouble(crisis: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _trouble_q115(crisis)
	ValleyLife.QE("place_troubles._trouble", _qt)
	return _qr


static func _trouble_q115(crisis: String) -> Dictionary:
	for t_v: Variant in (doc().get("troubles", []) as Array):
		if String((t_v as Dictionary)["crisis"]) == crisis:
			return t_v
	return {}


## Who can tell more: the words' {town}, {teller}, {shop}; {} when the matter is not to be had any more.
static func _names(lv: Node, tl: TownLife, sid: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _names_q115(lv, tl, sid)
	ValleyLife.QE("place_troubles._names", _qt)
	return _qr


static func _names_q115(lv: Node, tl: TownLife, sid: int) -> Dictionary:
	var tm := _matter(tl)
	var key := "s%d" % sid
	var on: Dictionary = tm.state(tl, lv, key) if tm != null else {}
	if String(on.get("stage", "")) != "offer":
		return {}
	var b := tl.business(lv, String(on["teller"]))
	return {"town": String(tl.town_of(lv, key).get("name", "")), "teller": String(b.get("keeper", "")), "shop": String(b.get("name", ""))} if not b.is_empty() else {}


## Somebody near him in the street calls out, once, while he has not heard it yet.
func _call_out(lv: Node, tl: TownLife, slot: int, town: Dictionary, body: Node3D) -> void:
	var _qt := ValleyLife.QB()
	_call_out_q115(lv, tl, slot, town, body)
	ValleyLife.QE("place_troubles._call_out", _qt)


func _call_out_q115(lv: Node, tl: TownLife, slot: int, town: Dictionary, body: Node3D) -> void:
	_tries -= 1
	var sid := int(town["settlement_id"])
	var rec: Dictionary = EnteringLog.of(lv.get(&"session")).towns(slot).get(str(sid), {})
	if rec.is_empty() or not bool(rec["open"]) or bool(rec["heard"]):
		_tries = 0
		return
	var sc := SettlementTalk.crowd_of(lv)
	var ai: Variant = lv.get(&"ai_director")
	var gate: AmbientBarkGate = (ai as Object).get(&"gate") as AmbientBarkGate if ai is Object and is_instance_valid(ai) else null
	if sc == null or gate == null:
		return
	var near: Array[SettlementCrowd.Agent] = []
	for a: SettlementCrowd.Agent in sc.drawn_agents():
		if a.pos.distance_to(body.global_position) < rule("hear_m", 11.5):
			near.append(a)
	near.sort_custom(func(a: SettlementCrowd.Agent, b: SettlementCrowd.Agent) -> bool:
		return a.pos.distance_squared_to(body.global_position) < b.pos.distance_squared_to(body.global_position))
	var lines: Array = _trouble(String(rec["crisis"])).get("bark", [])
	var yaw := float(body.get(&"face_yaw")) if body.get(&"face_yaw") != null else 0.0
	for a: SettlementCrowd.Agent in near:
		for k in lines.size():
			var line := line_of(lines, sid, tl.today(lv) + k)
			if a.name.length() + line.length() + 2 <= gate.max_chars and gate.say(a.name, line, {"speaker_pos": a.pos, "listener_pos": body.global_position,
					"listener_forward": Vector3(sin(yaw), 0.0, cos(yaw)), "priority": AmbientBarkGate.PRIORITY_BARK, "head_node": a.rig, "head_height": a.rig.height if a.rig != null else 1.7}):
				_tries = 0
				return


## SettlementTalk, as a talk opens in settlement `sid`: the first person he speaks to tells him ([] when there is nothing to tell).
static func talk_lines(lv: Node, slot: int, sid: int) -> Array[String]:
	var _qt := ValleyLife.QB()
	var _qr: Array[String] = talk_lines_q115(lv, slot, sid)
	ValleyLife.QE("place_troubles.talk_lines", _qt)
	return _qr


static func talk_lines_q115(lv: Node, slot: int, sid: int) -> Array[String]:
	var out: Array[String] = []
	if lv == null or not is_instance_valid(lv) or _of(lv) == null:
		return out
	var s: Object = lv.get(&"session")
	var rec: Dictionary = EnteringLog.of(s).towns(slot).get(str(sid), {}) if s != null else {}
	if rec.is_empty() or not bool(rec["open"]) or bool(rec["heard"]):
		return out
	var tl := _life(lv)
	var v := _names(lv, tl, sid)
	if v.is_empty():
		return out
	out.append(TownModel.fill(line_of(_trouble(String(rec["crisis"])).get("say", []), sid, tl.today(lv)), v))
	rec["heard"] = true
	var sf: Object = s.get(&"surfaces")
	if sf != null:
		sf.call(&"submit", slot, &"add_journal", {"kind": &"rumour", "title": TownModel.fill(word("journal"), v), "body": TownModel.fill(word("journal_body"), v)})
	SettlementReasons.pin(s, slot, TownModel.fill(word("pin"), v), sid)
	return out


## How the town's matter goes, told to the director: taken up is accepted, carried through is resolved, anything else is moot.
func _follow(lv: Node, tl: TownLife, slot: int) -> void:
	var _qt := ValleyLife.QB()
	_follow_q115(lv, tl, slot)
	ValleyLife.QE("place_troubles._follow", _qt)


func _follow_q115(lv: Node, tl: TownLife, slot: int) -> void:
	var s: Object = lv.get(&"session")
	var log := EnteringLog.of(s)
	var sid := log.open_at(slot)
	if sid == 0:
		return
	var rec: Dictionary = log.towns(slot)[str(sid)]
	var board: Object = s.get(&"quest_board")
	var density: Object = board.call(&"ensure_density") if board != null else null
	var tm := _matter(tl)
	if density == null or tm == null:
		return
	var key := "s%d" % sid
	var on := tm.state(tl, lv, key)          # brings the town's record up to today
	var tr := tm.record(tl, lv, key)
	var qid := String(rec["quest"])
	var begun := int(tr.get("n", 0)) > int(rec["n"])
	if begun and String(tr.get("stage", "")) != "":
		if not bool(rec["took"]):
			rec["took"] = true
			rec["heard"] = true
			board.call(&"_ensure_density_slot", slot)
			density.call(&"accept_quest", slot, qid)
		return
	var town_name := String(tl.town_of(lv, key).get("name", ""))
	var about := word("over").format({"town": town_name})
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
	var _qt := ValleyLife.QB()
	_resolve_q115(density, slot, qid)
	ValleyLife.QE("place_troubles._resolve", _qt)


static func _resolve_q115(density: Object, slot: int, qid: String) -> void:
	var q: Dictionary = (density.get(&"beat_engine") as Object).call(&"get_quest", qid)
	var best := ""
	var best_v := -INF
	for o: Dictionary in (q.get("resolution_options", []) as Array):
		var v := float(o.get("fame_delta", 0.0)) - 2.0 * float(o.get("infamy_delta", 0.0)) + 0.01 * float(o.get("reputation_delta", 0))
		if v > best_v:
			best_v = v
			best = String(o["choice_id"])
	density.call(&"resolve_quest_branch", slot, qid, best)


## The board and the townsfolk say what really came of it, not the director's stock words for a quest that others settled.
static func _tell_board(board: Object, density: Object, qid: String, about: String) -> void:
	var _qt := ValleyLife.QB()
	_tell_board_q115(board, density, qid, about)
	ValleyLife.QE("place_troubles._tell_board", _qt)


static func _tell_board_q115(board: Object, density: Object, qid: String, about: String) -> void:
	var q: Dictionary = (density.get(&"beat_engine") as Object).call(&"get_quest", qid)
	var st := String(q.get("state", ""))
	if st == "" or st == "active":
		return
	board.call(&"_proclaim", q, st, "m5")
	var rows: Array = board.get(&"proclamations")
	if not rows.is_empty() and String((rows[0] as Dictionary)["quest_id"]) == qid:
		(rows[0] as Dictionary)["text"] = about

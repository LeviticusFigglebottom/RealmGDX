class_name TownRiot
extends RefCounted
## Cloud PR (the lead, 30 December; SIM_CONTRACT 20.27, 20.28): a hungry town whose ruler sent nothing has risen, and stands before its granary
## for three days. The Chronicle makes it (EK_RIOT) and ends it by itself; here one hears of it, meets it, and can make an end of it.
##   told    in the town itself and in the next ones, by whoever is spoken with, once each; on the town's board; on the map
##   met     from seven to six its people before the door and three of the watch between (RiotCrew, SettlementCrowd.set_to_work)
##   bread   sacks of grain out of his pack, or bought there dear, one at a time by the key; with the last they go home
##   word    he carries it to the ruler, and may answer for some of the price: whether a cart sets out is the Chronicle's to say, and a real cart
##   side    with the crowd to the door, or with the watch before it: blows with fists and staves, till one side sits on the ground. Nobody dies of
##           it (they are townspeople: ValleyCombatEncounters.TOWNSMAN). He falls, kneels or goes away: his side has lost
##   after   for three weeks they speak of how it came out, in other words when it was he
## The Chronicle decides everything (submit_riot, riot_state); what is kept here is only what he has been told and how many sacks he has given:
## TownLifeLog part "riot" {told: {key: day}, id, given}. With an older library nobody rises and nobody says anything.
## In the player's own town the cast by name keeps its posts, and others of its people stand there (RiotHome).
## Whoever speaks for them is the Chronicle's own (riot_state.voice, SIM_CONTRACT 20.30), one body more, who may stand before the bench for it afterwards (TownTrial).

const PART := "riot"
const DATA_SUB := "towns/riot.json"
const KIND := 64                   # EK_RIOT
const T_PERSON := 1                 # an actor's `type` (chronicle/src/ids.h)
const ROSE := 1
const ENDS := {2: "heard", 3: "unheard", 4: "fed", 5: "given", 6: "opened", 7: "cleared"}
const WAY_BREAD := 1
const WAY_WORD := 2
const WAY_CROWD := 3
const WAY_WATCH := 4
const WHY := {1: "empty", 2: "barns", 3: "untold"}
const LASTS := 3
const LOOK_S := 1.0
const LOOK_BACK := 6000            # events
const TALK_MIN := 110              # what the way to the ruler and back takes of his day

var _wait := 0.0
var _read := {}
var last_end := ""
var _home := {}                     # {id, folk, up}: who stands before the own town's granary (RiotHome), and whether it is their hour
var _bodies: StandIns = null
var _voices := {}                   # rising id -> the Chronicle's voice of it, {} where the library has none
var _voice_body: StandIns = null    # whoever speaks for them in a country town, the nearest
var _voice_of := ""
var _left: StandIns = null         # what stays to be seen of a granary that was opened
var _left_of := ""
var fight := {}                    # {sid, way, foes: [fighter ids], keys, at, fall}; a save in the middle of it keeps the town as it stood before


static func doc() -> Dictionary:
	return ThemeData.table(DATA_SUB)


static func _ch(lv: Node) -> Object:
	var s: Variant = lv.get(&"session") if lv != null else null
	var ch: Variant = (s as Object).get(&"chronicle") if s is Object else null
	return ch as Object if ch is Object and (ch as Object).has_method(&"riot_state") else null


# ------------------------------------------------------------------ what there is of it

## The risings of the last weeks out of `evs`, the newest last: [{id, sid, day, ruler, why, price, end ("" while it lasts), end_day, by (the persons in its end: the ruler, and whose doing it was)}].
static func rows(evs: Array, today: int) -> Array:
	var out: Array = []
	for e: Dictionary in evs:
		if int(e["kind"]) != KIND:
			continue
		var day := int(e["tick"]) / StoryEngine.TICKS_PER_DAY
		var step := int(e.get("subkind", 0))
		var act: Array = (e.get("actors", []) as Array).filter(func(a: Dictionary) -> bool: return int(a["type"]) == T_PERSON).map(func(a: Dictionary) -> int: return int(a["id"]))      # the ruler (none in a town without), then whose doing it was
		if step == ROSE:
			out.append({"id": int(e["id"]), "sid": int(e.get("place", 0)), "day": day, "ruler": act[0] if not act.is_empty() else 0, "why": String(WHY.get(int(e.get("payload1", 0)), "untold")),
				"price": int(e.get("payload0", 0)), "end": "", "end_day": -1, "by": []})
		elif ENDS.has(step):
			for k in range(out.size() - 1, -1, -1):
				if int(out[k]["sid"]) == int(e.get("place", 0)) and String(out[k]["end"]) == "":
					out[k]["end"] = String(ENDS[step])
					out[k]["end_day"] = day
					out[k]["by"] = act
					break
	return out.filter(func(r: Dictionary) -> bool: return (String(r["end"]) == "" and today <= int(r["day"]) + LASTS) or (String(r["end"]) != "" and today - int(r["end_day"]) <= int(doc().get("after_days", 21))))


func risings(lv: Node) -> Array:
	var ch := _ch(lv)
	if ch == null or doc().is_empty():
		return []
	var n := int(ch.call(&"event_count"))
	var today := TownLife.today(lv)
	if int(_read.get("of", 0)) != ch.get_instance_id() or n != int(_read["count"]) or today != int(_read["day"]):
		_read = {"of": ch.get_instance_id(), "count": n, "day": today, "rows": rows(ch.call(&"events_since", maxi(0, n - LOOK_BACK), 0.03, false), today)}
	return _read["rows"]


## The one of the town `sid` now: while it lasts, else the last that ended; {} for none.
func of_town(lv: Node, sid: int) -> Dictionary:
	var l := risings(lv).filter(func(r: Dictionary) -> bool: return int(r["sid"]) == sid)
	return l.back() if not l.is_empty() else {}


static func part_of(lv: Node) -> TownRiot:
	var life := ValleyLife.of(lv)
	var tl := life.provider("townlife") as TownLife if life != null else null
	return tl.handlers.get(PART) as TownRiot if tl != null else null


static func lasts(r: Dictionary) -> bool:
	return not r.is_empty() and String(r["end"]) == ""


static func _ruler(lv: Node, r: Dictionary) -> String:
	var ch := _ch(lv)
	for t: Dictionary in (ch.call(&"get_notables", 0) as Array if ch != null and int(r["ruler"]) != 0 else []):
		if int(t.get("id", 0)) == int(r["ruler"]):
			return String(t.get("name", "")).get_slice(" of ", 0)
	return String(doc().get("no_ruler", ""))


static func _town_name(lv: Node, sid: int) -> String:
	return String((lv.get(&"session") as Object).call(&"settlement_name", sid))


static func _pick(pool: Array, n: int) -> String:
	return String(pool[posmod(n, pool.size())]) if not pool.is_empty() else ""


# ------------------------------------------------------------------ what one is told

static func book(lv: Node) -> Dictionary:
	var b := TownLifeLog.of(lv.get(&"session")).part(TownLife._slot(lv), PART)
	if not b.get("told") is Dictionary:
		b["told"] = {}
	return b


## What somebody in the town `here` (whose place is `at`) says of a rising, unasked: of his own town's first, then of the nearest within
## `near_m`; each once, and its end once more. "" for nothing. `seed_n`: whose choice of words. Marks the place on the map.
func word_of(lv: Node, here: int, at: Vector2, seed_n: int) -> String:
	var told: Dictionary = book(lv)["told"]
	var today := TownLife.today(lv)
	var best := {}
	var far := float(doc().get("near_m", 0.0))
	for r: Dictionary in risings(lv):
		var own := int(r["sid"]) == here
		var key := "%d%s" % [int(r["id"]), "" if lasts(r) else "e"]
		if told.has(key) or (not own and not lasts(r)):
			continue
		var pos := _pos_of(lv, int(r["sid"]))
		var d := 0.0 if own else (at.distance_to(pos) if pos.is_finite() else INF)
		if d <= far:
			far = d
			best = {"r": r, "own": own, "key": key, "pos": pos}
	if best.is_empty():
		return ""
	var row: Dictionary = best["r"]
	told[best["key"]] = today
	for k: String in told.keys():
		if today - int(told[k]) > 60:
			told.erase(k)
	var name_ := _town_name(lv, int(row["sid"]))
	if lasts(row) and (best["pos"] as Vector2).is_finite():
		var p: Vector2 = best["pos"]
		MapKnowledge.of(lv.get(&"session")).mark(TownLife._slot(lv), {"id": "%s:%d" % [PART, int(row["id"])], "kind": "rumour", "pos": Vector3(p.x, 0.0, p.y), "words": "%s: %s" % [name_, String(doc()["mark"])],
			"source": "", "truth": "true", "state": "rumoured", "tick": ValleyRumours._tick(lv)})
	return fill(lv, row, _pick(pool_of(lv, row, bool(best["own"])), seed_n))


static func pool_of(lv: Node, r: Dictionary, own: bool) -> Array:
	if lasts(r):
		return doc()["here" if own else "there"]
	var mine := person_of(lv) != 0 and (r["by"] as Array).has(person_of(lv))
	return doc().get("end_%s%s" % [r["end"], "_you" if mine else ""], [])


static func fill(lv: Node, r: Dictionary, text: String, more := {}) -> String:
	var a := {"town": _town_name(lv, int(r["sid"])), "ruler": _ruler(lv, r)}.merged(more, true)
	return StoryEngine.begin_well(text, a).format(a)


static func _pos_of(lv: Node, sid: int) -> Vector2:
	var sc := SettlementTalk.crowd_of(lv)
	for tw: SettlementCrowd.Town in sc.towns if sc != null else []:
		if int(tw.rec.get("settlement_id", 0)) == sid:
			return tw.rec.get("arrival", tw.rec["pos"])
	return Vector2.INF


## What `a` says first as he speaks with him (SettlementTalk): who stands before the granary, of that; anybody else, the town's news of it.
static func talk_line(lv: Node, a: SettlementCrowd.Agent) -> String:
	var me := part_of(lv)
	if me == null or a == null or a.age == "child":
		return ""
	var sid := int(a.town.rec.get("settlement_id", 0))
	var r := me.of_town(lv, sid)
	if lasts(r) and a.place_kind == WorksCrew.KIND and String(a.town.working.get("work", "")) == RiotCrew.RISEN:
		var on_watch := (a.town.working["watch"] as Array).has(String(a.r["id"]))
		var row: Array = (a.town.working["who"] as Dictionary).keys().filter(func(id: String) -> bool: return (a.town.working["watch"] as Array).has(id) == on_watch)
		return fill(lv, r, _pick(doc()["watch" if on_watch else "crowd"], row.find(String(a.r["id"]))), {"who": first(me.voice(lv, TownCity.sid_of(a.town)))})      # neighbours do not say the same
	return me.word_of(lv, sid, a.town.rec["pos"], a.eid)


func about_more(_tl: Object, lv: Node, sid: String) -> Array:
	var r := of_town(lv, _sid(lv, sid))
	return [fill(lv, r, String(doc()["board"]))] if lasts(r) else []


# ------------------------------------------------------------------ those who stand there

func tick(tl: Object, lv: Node, dt: float) -> void:
	if not fight.is_empty():
		_watch_fight(tl as TownLife, lv)
	_wait -= dt
	if _wait > 0.0 or lv == null:
		return
	_wait = LOOK_S
	look(lv)


## Each country town whose day is known is told who stands before its granary, or that nobody does any more. TownWorks leaves a risen town alone.
func look(lv: Node) -> void:
	var sc := SettlementTalk.crowd_of(lv)
	if sc == null or _ch(lv) == null or RiotCrew.rules().is_empty():
		return
	_look_home(lv)
	if StandIns.shown():
		_draw_left(lv, sc)
		_draw_voice(lv, sc)
	for tw: SettlementCrowd.Town in sc.towns:
		if tw.day.is_empty() or tw.ctx.is_empty() or not (CityDay.has_day(tw.rec) or VillageDay.has_day(tw.rec)):
			continue
		var r := of_town(lv, int(tw.rec.get("settlement_id", 0)))
		var want := "riot:%d" % int(r["id"]) if lasts(r) else ""
		var has := String(tw.working.get("id", ""))
		if want != "" and has != want:
			sc.set_to_work(tw.idx, RiotCrew.of(tw.rec, tw.cast, tw.ctx, int(r["id"]), sc.seed_val, String(own_voice(lv, r).get("name", "")).get_slice(" ", 0)))
		elif want == "" and has.begins_with("riot:"):
			sc.set_to_work(tw.idx, {})


## The own town's crowd: there while it lasts, in its hours; drawn where there is a picture.
func _look_home(lv: Node) -> void:
	var r := of_town(lv, _sid(lv, TownLife.VALLEY_SID))
	var hr := TownLife.hour_of(lv)
	if not lasts(r):
		_home = {}
	elif int(_home.get("id", 0)) != int(r["id"]) or (_home["folk"] as Array).is_empty():
		_home = {"id": int(r["id"]), "folk": RiotHome.folk(lv, int(r["sid"]), int(r["id"]), own_voice(lv, r))}
	var up := not _home.is_empty() and (RiotCrew.rules()["hours"] as Array).any(func(h: Array) -> bool: return hr >= float(h[0]) and hr < float(h[1]))
	if not _home.is_empty():
		_home["up"] = up
	if not StandIns.shown():
		return
	if up and (_bodies == null or not is_instance_valid(_bodies)):
		_bodies = StandIns.make(lv, "TownRiotCrowd")
		for f: Dictionary in _home["folk"]:
			_bodies.person(String(f["key"]), RiotHome.person(f), StandIns.low_ground(lv.get(&"world"), Vector3((f["pos"] as Vector2).x, 0.0, (f["pos"] as Vector2).y)), float(f["yaw"]), f["pose"], &"staff" if bool(f["watch"]) and AiProps.mesh_for(&"staff") != null else &"")
	elif not up and _bodies != null and is_instance_valid(_bodies):
		_bodies.queue_free()
		_bodies = null


## Who of the crowd of `sid` (TownLife's) stands there now, the watch first: [{key, name, watch, age, pos (Vector2)}].
func folk_at(lv: Node, sid: String) -> Array:
	if sid == TownLife.VALLEY_SID:
		return (_home["folk"] as Array).filter(func(f: Dictionary) -> bool: return not bool(f.get("in_arms", false))) if bool(_home.get("up", false)) else []
	var tw := _town(lv, sid)
	if tw == null:
		return []
	var out := there(tw).map(func(a: SettlementCrowd.Agent) -> Dictionary:
		return {"key": a.key, "name": a.name, "watch": (tw.working["watch"] as Array).has(String(a.r["id"])), "age": a.age, "pos": a.pos2, "speaks": String(a.r["id"]) == String(tw.working["speaker"])})
	var own := own_voice(lv, of_town(lv, _sid(lv, sid)))
	if not own.is_empty() and out.any(func(f: Dictionary) -> bool: return not bool(f["watch"])):      # one body more, before the others, for as long as they are there
		for f: Dictionary in out:
			f["speaks"] = false
		var pl := RiotCrew.place(tw.rec)
		var o: Vector2 = pl["face"]
		out.append(own.merged({"watch": false, "speaks": true, "own": true, "pos": (pl["at"] as Vector2) + o * 2.75, "yaw": atan2(-o.x, -o.y)}))
	return out


## The Chronicle's own voice of the rising `r`: {id, key, name, age, sex, seed}, and `call` where a first name would be somebody else's of the town's cast. {} without one.
func own_voice(lv: Node, r: Dictionary) -> Dictionary:
	if not lasts(r):
		return {}
	var id := int(r["id"])
	if not _voices.has(id) or _cast(lv, int(r["sid"])).is_empty():
		var vo: Dictionary = (_ch(lv).call(&"riot_state", int(r["sid"]), 0) as Dictionary).get("voice", {})
		_voices[id] = {} if vo.is_empty() else as_person(lv, int(r["sid"]), int(vo["id"]), String(vo["name"]), int(vo["age"]), int(vo["sex"]))
	return _voices[id]


## Somebody of the Chronicle's as these parts draw and call them. `sex`: 1 a woman.
static func as_person(lv: Node, sid: int, id: int, name_: String, age: int, sex: int) -> Dictionary:
	return {"id": id, "key": "riot_home:%d" % id, "name": name_, "call": call_name(lv, sid, name_), "age": "elder" if age >= 60 else ("youth" if age < 20 else "adult"), "sex": TownFolk.sex_by_name(name_, "f" if sex == 1 else "m"), "seed": id % 1000003 + 1}


## What one calls them there: the first name, or the whole of it where somebody of the town's cast has the same first name.
static func call_name(lv: Node, sid: int, full: String) -> String:
	var one := full.get_slice(" ", 0)
	return full if _cast(lv, sid).any(func(n: String) -> bool: return n != full and n.get_slice(" ", 0) == one) else one


## The names of the town's cast; [] where nobody has come near it yet.
static func _cast(lv: Node, sid: int) -> Array:
	if sid == _sid(lv, TownLife.VALLEY_SID):
		var ai: Variant = lv.get(&"ai_director")
		var res: Variant = (ai as Object).get(&"residents") if ai is Object and is_instance_valid(ai) else null
		return (res as ValleyResidents).agents.map(func(a: ValleyResidents.Agent) -> String: return a.speaker) if res is ValleyResidents else []
	var tw := _town(lv, "s%d" % sid)
	return (tw.cast.get("residents", []) as Array).map(func(x: Dictionary) -> String: return String(x["name"])) if tw != null else []


## Whoever speaks for them: the Chronicle's own, else whom the crew has for it while he is there, else the first of the crowd; {} when nobody is there.
func voice(lv: Node, sid: String) -> Dictionary:
	var l := folk_at(lv, sid).filter(func(f: Dictionary) -> bool: return not bool(f["watch"]))
	for f: Dictionary in l:
		if bool(f.get("speaks", false)):
			return f
	return l[0] if not l.is_empty() else {}


static func first(f: Dictionary) -> String:
	return String(f.get("call", String(f.get("name", "")).get_slice(" ", 0)))


static func _sid(lv: Node, sid: String) -> int:
	return AwayTown.home_of(lv) if sid == TownLife.VALLEY_SID else int(sid.trim_prefix("s"))      # (the session's active one is the place he stands in)


## Beside the door of a granary that was opened lie its old planks, for as long as it is spoken of; those of the nearest place.
func _draw_left(lv: Node, sc: SettlementCrowd) -> void:
	var body := lv.get(&"player_actor") as Node3D
	if body == null or not body.is_inside_tree():
		return
	var me := Vector2(body.global_position.x, body.global_position.z)
	var k: Dictionary = doc()["left"]
	var best: SettlementCrowd.Town = null
	for tw: SettlementCrowd.Town in sc.towns:
		if me.distance_to(tw.rec["pos"]) < (me.distance_to(best.rec["pos"]) if best != null else float(k["draw_m"])) and String(of_town(lv, int(tw.rec.get("settlement_id", 0))).get("end", "")) == "opened":
			best = tw
	var key := String(best.rec["id"]) if best != null else ""
	if key == _left_of and (key == "" or is_instance_valid(_left)):
		return
	_left_of = key
	if _left != null and is_instance_valid(_left):
		_left.queue_free()
	_left = null
	if best == null:
		return
	_left = StandIns.make(lv, "TownRiotLeft")
	var pl := RiotCrew.place(best.rec)
	var out: Vector2 = pl["face"]
	var side := Vector2(-out.y, out.x)
	for i in int(k["n"]):
		var p: Vector2 = (pl["at"] as Vector2) + out * (0.7 + 0.35 * i) + side * (1.9 + 0.2 * i)
		_left.prop(String(k["model"]), StandIns.low_ground(lv.get(&"world"), Vector3(p.x, 0.0, p.y), 0.5), atan2(side.x, side.y) + 0.35 * i)


## Whoever speaks for the nearest risen town of the country, drawn beside its crew.
func _draw_voice(lv: Node, sc: SettlementCrowd) -> void:
	var body := lv.get(&"player_actor") as Node3D
	var best := {}
	var far := float((doc()["left"] as Dictionary)["draw_m"])
	for tw: SettlementCrowd.Town in sc.towns if body != null and body.is_inside_tree() else []:
		var d := Vector2(body.global_position.x, body.global_position.z).distance_to(tw.rec["pos"])
		if d < far and String(tw.working.get("work", "")) == RiotCrew.RISEN:
			var f := voice(lv, TownCity.sid_of(tw))
			if bool(f.get("own", false)):
				far = d
				best = f
	var key := String(best.get("key", ""))
	if key == _voice_of and (key == "" or is_instance_valid(_voice_body)):
		return
	_voice_of = key
	if _voice_body != null and is_instance_valid(_voice_body):
		_voice_body.queue_free()
	_voice_body = null
	if key != "":
		_voice_body = StandIns.make(lv, "TownRiotVoice")
		_voice_body.person(key, RiotHome.person(best), StandIns.low_ground(lv.get(&"world"), Vector3((best["pos"] as Vector2).x, 0.0, (best["pos"] as Vector2).y)), float(best["yaw"]), &"talk")


static func there(tw: SettlementCrowd.Town) -> Array:
	return tw.agents.filter(func(a: SettlementCrowd.Agent) -> bool: return a.place_kind == WorksCrew.KIND and a.phase == SettlementCrowd.PH_AT and not a.in_arms) if tw.live and String(tw.working.get("work", "")) == RiotCrew.RISEN else []


# ------------------------------------------------------------------ the key

static func _town(lv: Node, sid: String) -> SettlementCrowd.Town:
	return TownWorks._town(lv, sid)


func part_candidates(_tl: Object, lv: Node, pos: Vector3) -> Array:
	var sc := SettlementTalk.crowd_of(lv)
	if sc == null or doc().is_empty() or not fight.is_empty():
		return []
	var reach := float(doc()["reach_m"])
	var near := {}                                     # in the own town nobody else answers for them: the nearest of them does, the speaker first
	for f: Dictionary in folk_at(lv, TownLife.VALLEY_SID):
		var d := (f["pos"] as Vector2).distance_to(Vector2(pos.x, pos.z)) - (0.8 if f == voice(lv, TownLife.VALLEY_SID) else 0.0)
		if d <= reach and (near.is_empty() or d < float(near["d"])):
			near = {"d": d, "f": f}
	if not near.is_empty():
		var at: Vector2 = near["f"]["pos"]
		return [{"id": String(near["f"]["key"]), "pos": Vector3(at.x, pos.y, at.y), "reach": reach, "bias_deg": 0.0}]
	for tw: SettlementCrowd.Town in sc.towns:
		var f := voice(lv, TownCity.sid_of(tw)) if String(tw.working.get("work", "")) == RiotCrew.RISEN else {}
		if not f.is_empty() and (f["pos"] as Vector2).distance_to(Vector2(pos.x, pos.z)) <= reach:
			return [{"id": TownCity.sid_of(tw), "pos": Vector3((f["pos"] as Vector2).x, pos.y, (f["pos"] as Vector2).y), "reach": reach, "bias_deg": 0.0}]
	return []


func part_prompt(_tl: Object, lv: Node, id: String) -> String:
	return String(doc()["prompt"]).format({"who": first(_home_one(id) if id.begins_with("riot_home:") else voice(lv, id))})


func _home_one(key: String) -> Dictionary:
	for f: Dictionary in _home.get("folk", []):
		if String(f["key"]) == key:
			return f
	return {}


func part_open(tl: Object, lv: Node, id: String) -> void:
	if not id.begins_with("riot_home:"):
		page(tl as TownLife, lv, id, "")
		return
	var f := _home_one(id)
	var who := voice(lv, TownLife.VALLEY_SID)
	if f == who:
		page(tl as TownLife, lv, TownLife.VALLEY_SID, "")
		return
	var same := folk_at(lv, TownLife.VALLEY_SID).filter(func(x: Dictionary) -> bool: return bool(x["watch"]) == bool(f["watch"]))      # another of them: a word, and no more
	_show(tl as TownLife, lv, TownLife.VALLEY_SID, of_town(lv, _sid(lv, TownLife.VALLEY_SID)), String(f["name"]), "\"%s\"" % _pick(doc()["watch" if bool(f["watch"]) else "crowd"], same.find(f)),
		[{"id": "leave", "text": String(doc()["leave"]), "enabled": true, "hint": ""}], first(who))


static func person_of(lv: Node) -> int:
	return int(_row(lv).get("person", 0))


static func _row(lv: Node) -> Dictionary:
	var ch := _ch(lv)
	for r: Dictionary in (ch.call(&"players") as Array if ch != null else []):
		if int(r.get("slot", -1)) == TownLife._slot(lv) and bool(r.get("active", false)):
			return r
	return {}


## How many sacks he has given at the rising `r`.
static func given(lv: Node, r: Dictionary) -> int:
	var b := book(lv)
	return int(b.get("given", 0)) if String(b.get("id", "")) == str(int(r["id"])) else 0


static func _have(lv: Node) -> int:
	return int((lv.get(&"session") as Object).get(&"surfaces").call(&"goods_of", TownLife._slot(lv), &"grain"))


static func dear(lv: Node) -> int:
	return maxi(1, int((lv.get(&"session") as Object).get(&"surfaces").call(&"buy_price", &"grain")) * int((doc()["food"] as Dictionary)["dear"]) / 100)


## A small number in words; TownYear.age_words has none for one (nobody of that age is spoken of in years).
static func many(n: int) -> String:
	return String(doc()["one"]) if n == 1 else (TownYear.age_words(n) if n >= 2 and n < 100 else str(n))


static func days_words(n: int) -> String:
	var d: Dictionary = doc()["days"]
	return String(d["one" if n <= 1 else "more"]).format({"n": many(n)})


func page(tl: TownLife, lv: Node, sid: String, said: String) -> void:
	var d := doc()
	var r := of_town(lv, _sid(lv, sid))
	var choices: Array = []
	var body := said
	var who := first(voice(lv, sid))
	if not lasts(r) or who == "":
		body = said if said != "" else String(d["over"])
	else:
		book(lv)["seen"] = str(int(r["id"]))                  # he was there: they may ask him to say so (TownTrial)
		if said == "":
			var since := clampi(TownLife.today(lv) - int(r["day"]), 0, (d["day"] as Array).size() - 1)      # by when, and what else
			body = "%s\n\n%s\n\n%s" % [d["body"], (d["why"] as Dictionary)[r["why"]], (d["day"] as Array)[since]]
		var left := int((d["food"] as Dictionary)["sacks"]) - given(lv, r)
		var have := _have(lv)
		var price := dear(lv)
		var money := TownLife.money_of(lv.get(&"session"), TownLife._slot(lv))
		choices.append({"id": PART + ":food", "text": String(d["row_food"]), "enabled": have > 0, "hint": String(d["hint_food" if have > 0 else "none_food"]).format({"have": many(have), "left": many(left)})})
		choices.append({"id": PART + ":buy", "text": String(d["row_buy"]), "enabled": money >= price, "hint": String(d["hint_buy" if money >= price else "word_short"]).format({"price": price, "sum": price})})
		choices.append({"id": PART + ":word", "text": fill(lv, r, String(d["row_word"])), "enabled": true, "hint": String(d["hint_word"])})
		if not _side(lv, sid, true).is_empty():                    # a village has no watch, and so no sides
			choices.append({"id": PART + ":stand", "text": String(d["row_stand"]), "enabled": true, "hint": String(d["hint_stand"]), "harm": true})
			choices.append({"id": PART + ":clear", "text": String(d["row_clear"]), "enabled": true, "hint": String(d["hint_clear"]), "harm": true})
	choices.append({"id": "leave", "text": String(d["leave"]), "enabled": true, "hint": ""})
	_show(tl, lv, sid, r, String(d["title"]), body, choices, who)


func _show(tl: TownLife, lv: Node, sid: String, r: Dictionary, title: String, body: String, choices: Array, who: String) -> void:
	var name_ := _town_name(lv, _sid(lv, sid))
	tl.open_part_page(lv, {"bid": PART + ":" + sid, "sid": sid, "kind": "", "name": "", "keeper": ""}, PART,
		{"title": fill(lv, r, title) if not r.is_empty() else title, "subtitle": name_, "body": fill(lv, r, body, {"who": who}) if not r.is_empty() else body, "facts": [], "choices": choices, "show_hints": true})


## What each sum he could answer for would move, asked of the Chronicle itself.
func _word_page(tl: TownLife, lv: Node, sid: String, r: Dictionary, who: String) -> void:
	var d := doc()
	var money := TownLife.money_of(lv.get(&"session"), TownLife._slot(lv))
	var choices: Array = []
	for coin: Variant in (d["word"] as Dictionary)["pledges"]:
		var cp := int(coin)
		var st: Dictionary = _ch(lv).call(&"riot_state", int(r["sid"]), cp)
		var goes := int(st.get("load", 0)) > 0
		var hint := String(d["word_yes" if goes else "word_no"]).format({"from": _town_name(lv, int(st.get("from", 0))) if goes else "", "days": days_words(int(st.get("days", 0)))})
		if money < cp:
			hint = String(d["word_short"]).format({"sum": cp})
		choices.append({"id": "%s:say%d" % [PART, cp], "text": String(d["word_free" if cp == 0 else "word_pay"]).format({"sum": cp}), "enabled": goes and money >= cp, "hint": hint})
	choices.append({"id": PART + ":back", "text": String(d["word_back"]), "enabled": true, "hint": ""})
	_show(tl, lv, sid, r, String(d["word_title"]), String(d["word_body"]), choices, who)


func choose(tl: Object, lv: Node, biz: Dictionary, id: String) -> Dictionary:
	var t := tl as TownLife
	var d := doc()
	var sid := String(biz["sid"])
	var r := of_town(lv, _sid(lv, sid))
	var who := first(voice(lv, sid))
	var what := id.get_slice(":", 1)
	if not lasts(r) or who == "" or what == "back":
		page(t, lv, sid, "")
		return {"ok": what == "back", "text": ""}
	if what == "word":
		_word_page(t, lv, sid, r, who)
		return {"ok": true, "text": ""}
	if what in ["stand", "clear"]:
		return _begin_fight(t, lv, sid, r, who, WAY_CROWD if what == "stand" else WAY_WATCH)
	if what.begins_with("say"):
		return _say(t, lv, sid, r, who, int(what.trim_prefix("say")))
	var price := dear(lv)
	if (what == "food" and _have(lv) < 1) or (what == "buy" and TownLife.money_of(lv.get(&"session"), TownLife._slot(lv)) < price) or not what in ["food", "buy"]:
		page(t, lv, sid, "")
		return {"ok": false, "text": ""}
	return _give(t, lv, sid, r, who, price if what == "buy" else 0)


## One sack more. With the last the Chronicle hears of it, and they go home.
func _give(t: TownLife, lv: Node, sid: String, r: Dictionary, who: String, price: int) -> Dictionary:
	var d := doc()
	var b := book(lv)
	var n := given(lv, r) + 1
	var need := int((d["food"] as Dictionary)["sacks"])
	if n >= need:
		var got := send(lv, int(r["sid"]), WAY_BREAD, need * int((d["food"] as Dictionary)["measures"]))
		if not bool(got["ok"]):
			page(t, lv, sid, "")
			return {"ok": false, "text": String(got["reason"])}
	if price > 0:
		t.pay(lv, -price)
	else:
		(lv.get(&"session") as Object).get(&"surfaces").call(&"credit_goods", TownLife._slot(lv), &"grain", -1)
	b["id"] = str(int(r["id"]))
	b["given"] = n
	var pool: Array = d["gave"]
	var text := String(d["gave_last"]) if n >= need else String(pool[(n - 1) % pool.size()])
	text = fill(lv, r, text, {"who": who, "left": many(need - n)})
	if n >= need:
		_ended(lv, int(r["sid"]))
	page(t, lv, sid, text)
	return {"ok": true, "text": text, "given": n}


func _say(t: TownLife, lv: Node, sid: String, r: Dictionary, who: String, coin: int) -> Dictionary:
	var d := doc()
	if not coin in ((d["word"] as Dictionary)["pledges"] as Array).map(func(c: Variant) -> int: return int(c)) or TownLife.money_of(lv.get(&"session"), TownLife._slot(lv)) < coin:
		page(t, lv, sid, "")
		return {"ok": false, "text": ""}
	var st: Dictionary = _ch(lv).call(&"riot_state", int(r["sid"]), coin)
	var got := send(lv, int(r["sid"]), WAY_WORD, coin)
	var text := String(d["word_failed"])
	if bool(got["ok"]):
		t.pay(lv, -coin)
		text = fill(lv, r, String(d["word_done"]), {"who": who, "from": _town_name(lv, int(st.get("from", 0))), "days": days_words(int(st.get("days", 0)))})
		_ended(lv, int(r["sid"]))
	t._pass_time(lv, TALK_MIN)
	page(t, lv, sid, text)
	return {"ok": bool(got["ok"]), "text": text, "reason": got["reason"]}


## What the whole town keeps of him (TownMemory `helped`), and the crowd goes home at once.
func _ended(lv: Node, sid: int) -> void:
	TownMemory.note(lv.get(&"session"), TownLife._slot(lv), sid, TownMemory.ALL, "helped", String(doc()["helped"]))
	_read = {}
	look(lv)


# ------------------------------------------------------------------ a side

## Those who stand there at `sid`: the watch, or the crowd's grown ones who are no elders.
func _side(lv: Node, sid: String, watch: bool) -> Array:
	return folk_at(lv, sid).filter(func(f: Dictionary) -> bool: return bool(f["watch"]) == watch and not bool(f.get("own", false)) and (watch or String(f["age"]) == "adult"))


## He is out of the crowd's own picture while he stands in a fighting body, or back in it.
func _in_arms(lv: Node, key: String, on: bool) -> void:
	var f := _home_one(key)
	if not f.is_empty():
		f["in_arms"] = on
		if _bodies != null and is_instance_valid(_bodies):
			_bodies.set_person_shown(key, not on)
		return
	var sc := SettlementTalk.crowd_of(lv)
	var a := sc.agent(key) if sc != null else null
	if a != null:
		a.in_arms = on
		sc.hold(key, on)


func _begin_fight(t: TownLife, lv: Node, sid: String, r: Dictionary, who: String, way: int) -> Dictionary:
	var enc := lv.get(&"combat_encounters") as ValleyCombatEncounters
	var against := _side(lv, sid, way == WAY_CROWD)
	if enc == null or against.is_empty() or _side(lv, sid, true).is_empty():
		page(t, lv, sid, "")
		return {"ok": false, "text": ""}
	var k: Dictionary = doc()["fight"]
	var foes: Array = []
	var keys: Array = []
	var sc := SettlementTalk.crowd_of(lv)
	for a: Dictionary in against.slice(0, int(k["foes"])):
		var ag := sc.agent(String(a["key"])) if sc != null else null
		var at: Vector2 = a["pos"]
		var look := NpcAssembler.look_for(sc._look_person(ag), sc._look_ctx(ag)) if ag != null else NpcAssembler.look_for(RiotHome.person(a), {"culture": &"hearthfolk" if _bodies == null or not is_instance_valid(_bodies) else _bodies._culture(), "wealth": &"common", "variety": 1.0, "gore": "off"})
		var guard := way == WAY_CROWD
		var id := "riot_%s" % a["key"]
		var hp := float(k["watch_hp" if guard else "hp"])
		var f := enc.spawn_battle_fighter({"id": id, "brain_id": "townsman", "kind": ValleyCombatEncounters.TOWNSMAN, "display_name": a["name"], "faction": "riot", "side": "b",
			"pos": StandIns.low_ground(lv.get(&"world"), Vector3(at.x, 0.0, at.y)), "look": look, "archetype": String((k["watch_arms"] as Array)[1]) if guard else "unarmed", "weapon_id": String((k["watch_arms"] as Array)[0]) if guard else "",
			"hostile": true, "hp": hp, "poise": 24.0, "attack_damage": float(k["watch_damage" if guard else "damage"]), "attack_poise": 8.0, "move_speed": 3.0,
			"armor_type": "leather" if guard else "cloth", "armor_dr": 0.1 if guard else 0.0, "person_key": a["key"]})      # theme-lint: ok (combat spec keys)
		if f.is_empty():
			continue
		f["meant"] = true
		f["aggro"] = true
		f["state"] = "chase"
		_in_arms(lv, String(a["key"]), true)
		foes.append(id)
		keys.append(a["key"])
	if foes.is_empty():
		page(t, lv, sid, "")
		return {"ok": false, "text": ""}
	fight = {"sid": sid, "way": way, "who": who, "foes": foes, "keys": keys, "at": (lv.get(&"player_actor") as Node3D).global_position, "fall": lv.get(&"last_defeat")}
	var text := fill(lv, r, String(doc()["stand_go" if way == WAY_CROWD else "clear_go"]), {"who": who})
	t.put_down()
	ValleyFirstHour.tell(lv, text, "story")
	return {"ok": true, "text": text}


func _watch_fight(t: TownLife, lv: Node) -> void:
	var enc := lv.get(&"combat_encounters") as ValleyCombatEncounters
	var hero := lv.get(&"player_actor") as RigActor
	if enc == null or hero == null:
		return
	var up := (fight["foes"] as Array).filter(func(id: String) -> bool:
		var st := enc.get_target_status(id)
		return not st.is_empty() and bool(st["alive"]) and String(st["state"]) != "floored")
	var lost := hero.is_down() or hero.yielded or not is_same(lv.get(&"last_defeat"), fight["fall"]) or hero.global_position.distance_to(fight["at"]) > float((doc()["fight"] as Dictionary)["leave_m"])
	if not up.is_empty() and not lost:
		return
	var was := fight
	fight = {}
	for id: String in was["foes"]:
		enc.remove_battle_fighter(id)
	for key: String in was["keys"]:
		_in_arms(lv, key, false)
	var town_id := _sid(lv, String(was["sid"]))
	var r := of_town(lv, town_id)
	if not lasts(r):
		return
	var got := send(lv, town_id, int(was["way"]), 0 if lost else 1)
	if not bool(got["ok"]):
		push_warning("TownRiot: the end of the fight did not reach the Chronicle: %s" % got["reason"])
		return
	var with_them := int(was["way"]) == WAY_CROWD
	last_end = fill(lv, r, String(doc()["%s_%s" % ["stand" if with_them else "clear", "lost" if lost else "won"]]), {"who": was["who"]})
	if with_them:
		TownMemory.note(lv.get(&"session"), TownLife._slot(lv), town_id, TownMemory.ALL, "helped", String(doc()["helped"]))
	_read = {}
	look(lv)
	ValleyFirstHour.tell(lv, last_end, "story")


# ------------------------------------------------------------------ to the Chronicle

## His answer goes into the history (OP_P_RIOT), and the Chronicle runs on until it has it, at most an hour, as RealmBattle: {ok, reason}.
static func send(lv: Node, sid: int, way: int, amount: int) -> Dictionary:
	var ch := _ch(lv)
	var me := person_of(lv)
	if ch == null or me == 0:
		return {"ok": false, "reason": "no_slot"}
	var why := String(ch.call(&"riot_check", me, sid, way, amount))
	if why != "ok":
		return {"ok": false, "reason": why}
	var seq := int(_row(lv).get("last_client_seq", 0)) + 1
	ch.call(&"submit_riot", me, TownLife._slot(lv), sid, way, amount, seq)
	var t0 := int(ch.call(&"get_tick"))
	for k: int in [1, 2, 5, 15, 30, 60]:
		ch.call(&"run_to_tick", t0 + k)
		if int(_row(lv).get("last_client_seq", 0)) >= seq:
			break
	var quiet := (ch.call(&"riot_state", sid, 0) as Dictionary).is_empty()
	return {"ok": quiet, "reason": "" if quiet else "pending"}

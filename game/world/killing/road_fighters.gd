class_name RoadFighters
extends TownFighters
## Whoever is met on the roads when somebody raises a hand to them (cloud U, docs/cloud/u/KILLING.md). The rules are TownFighters' (who is
## warned, who strikes back, who runs, who goes down and by which blow they die), the people are RoadFolk's; what is here is what is otherwise
## on the road: a meant blow that lands scatters the whole party, and it is remembered as scattered (RoadDead); its armed and its bold stand by
## the one who was struck, the others run till they are out of sight and are gone from it for good; no watch is near: what they saw is
## known where the first of them gets to; and the dead lie a day, then there is a cairn.

const GONE_M := 75.0                    # whoever has got so far from him has got away, seen or not
const SAW_M := 45.0                     # another party this near has seen it
const BOOK_EVERY_S := 1.0
const GRAVE_NEAR_M := 90.0
const GRAVE_REACH_M := 1.8

var folk: RoadFolk = null
var _book_s := 0.0
var _cairns: Dictionary = {}            # "x:z" -> Node3D
var _new: Dictionary = {}               # "x:z" of those raised in this very journey while he may be looking on
static var _makes: RegionRoadside = null     # op_lint: static ok, main thread only: grows the cairn once

static var planted_strolls_on := false  # op_lint: static ok, tests only (test_road_killed RK3): the others walk on, as if nothing had happened
static var planted_tells_dead := false  # op_lint: static ok, tests only (test_road_killed RK8): the word goes to town though nobody is left to carry it


class Bodies extends TownDead:
	func _road() -> RoadFighters:
		return _tf as RoadFighters

	func _lives() -> Dictionary:
		var b := _road().book()
		return {"fallen": b.fallen} if b != null else {}

	func _in_the_book(_key: String) -> void:
		pass

	func _home(a: ValleyResidents.Agent) -> void:
		_road().folk.is_gone(a)

	func needed_by(_key: String) -> String:
		return ""                        # whom a story needs is no wall here: they get away (RoadFighters.needed)

	func search(key: String) -> bool:
		return _road().search(key)

	func candidates(pos: Vector3) -> Array:
		var out := super.candidates(pos)
		var graves := _road().book().graves
		for i in graves.size():
			var p: Array = graves[i]["pos"]
			if Vector2(float(p[0]) - pos.x, float(p[2]) - pos.z).length() <= GRAVE_REACH_M and absf(float(p[1]) - pos.y) < 1.5:
				out.append({"id": KIND + ":grave:" + RoadFolk.KEY + str(i), "kind": KIND, "ref": "grave:" + RoadFolk.KEY + str(i), "pos": Vector3(float(p[0]), pos.y, float(p[2])),
					"reach": GRAVE_REACH_M, "fixed": true})
		return out

	func prompt_for(t: Dictionary) -> String:
		return "[@interact] " + RoadDead.words("grave") if String(t["ref"]).begins_with("grave:") else super.prompt_for(t)

	func use(t: Dictionary) -> bool:
		if not String(t["ref"]).begins_with("grave:"):
			return super.use(t)
		var i := String(t["ref"]).trim_prefix("grave:" + RoadFolk.KEY).to_int()
		if i >= _road().book().graves.size():
			return false
		var g: Dictionary = _road().book().graves[i]
		_tf.valley().hud.show_toast(RoadDead.words("grave_says", {"name": g["name"], "to": g["to"]}))
		return true


func _init(lv: Node) -> void:
	super._init(lv)
	beasts = null                        # the road's parties run by their own hand (cloud WE)
	dead = Bodies.new(self)


static func of_the_road(key: String) -> bool:
	return key.begins_with(RoadFolk.KEY)


func book() -> RoadDead:
	var lv := valley()
	return LandDead.of(lv.session).road if lv != null and lv.session != null else null


func life() -> RoadLife:
	var vl := ValleyLife.of(valley())
	return vl.provider("roadlife") as RoadLife if vl != null else null


func _res() -> ValleyResidents:
	return folk if folk != null and is_instance_valid(folk) and folk.alive() else null


# ------------------------------------------------------------------ every tick

func tick(dt: float) -> void:
	var lv := valley()
	if lv == null or lv.player_actor == null or book() == null:
		return
	if folk != null and _res() == null:
		_leave()
	_keep_book(lv, dt)
	var rl := life()
	if rl == null or rl.view == null or not is_instance_valid(rl.view) or rl.view._rigs == null:
		return
	if folk == null:
		if rl.view.body_count() == 0 and book().fallen.is_empty() and not _traffic_near(lv):
			return
		folk = RoadFolk.make(rl, book(), lv)
		lv.add_child(folk)
	folk.read(lv.player_actor.global_position)
	super.tick(dt)
	_scatter(rl)
	folk.write(dt)


func _traffic_near(lv: LivingValley) -> bool:
	var tr: RoadTraffic = lv.ai_director.traffic if lv.ai_director != null else null
	var ws: RoadsideTravellerView = lv.ai_director.roadside_travellers if lv.ai_director != null else null
	return tr != null and tr.groups.any(func(g: RoadTraffic.Group) -> bool: return g.drawn and g.dist < RoadFolk.NEAR_M) \
		or ws != null and is_instance_valid(ws) and ws.drawn.any(func(e: Array) -> bool: return float(e[1]) < RoadFolk.NEAR_M)


## Those who go the same way every day and were struck down go no road for some days, then others go in their place.
func _keep_traffic(lv: LivingValley) -> void:
	if lv.ai_director == null:
		return
	var b := book()
	var now := TownMemory.tick_of(lv.session)
	var tr: RoadTraffic = lv.ai_director.traffic
	var ws: RoadsideTravellerView = lv.ai_director.roadside_travellers
	if tr != null:
		tr.gone = {}
		for group: String in b.daily_gone(RoadDead.VALLEY, now):
			tr.gone[int(group)] = true
	if ws != null and is_instance_valid(ws):
		ws.gone = b.daily_gone(RoadDead.WAYSIDE, now)
	for key: String in b.turns:
		if key.begins_with(RoadDead.VALLEY) and tr != null:
			tr.others(int(key.trim_prefix(RoadDead.VALLEY)), int(b.turns[key]))
		elif key.begins_with(RoadDead.WAYSIDE) and ws != null and is_instance_valid(ws):
			ws.others(key.trim_prefix(RoadDead.WAYSIDE), int(b.turns[key]))


func is_broken(sid: String) -> bool:
	return folk.scattered.has(sid) if RoadDead.daily(sid) else life().broken.has(sid)


func _leave() -> void:
	var enc := _enc()
	for e: int in rows:
		if enc != null:
			enc.remove_battle_fighter(String(rows[e]["f"]["id"]))
	for key: String in dead.bodies:
		if enc != null:
			enc.remove_battle_fighter(String((dead.bodies[key] as Dictionary)["id"]))
	rows.clear()
	runs.clear()
	dead.bodies.clear()
	_wait = {}
	_eyed = null
	if folk != null and is_instance_valid(folk):
		folk.queue_free()
	folk = null


## The scattered: nobody of them stands about, whoever is far enough or out of sight has got away, and when the last is gone so is the
## party, with its beasts, as soon as he looks elsewhere.
func _scatter(rl: RoadLife) -> void:
	for a: ValleyResidents.Agent in folk.agents.duplicate():
		var sid := String(folk.refs[a.key]["sid"])
		if folk.gone.has(a.key) or not is_broken(sid):
			continue
		if folk.refs[a.key]["body"] == null:
			_got_away(a)
		elif not rows.has(a.eid) and not runs.has(a.eid) and not planted_strolls_on:
			_flee(a)
	for all: Dictionary in [rl.broken, folk.scattered]:
		for sid: String in all.keys():
			var p: Dictionary = all[sid]
			if folk.company(sid).is_empty() and (_unseen(p["pos"]) or (p["pos"] as Vector3).distance_to(folk.hero) > GONE_M):
				all.erase(sid)


func _flee(a: ValleyResidents.Agent) -> void:
	_run(a, folk.away_from_him(a), "home")


func _run_on(x: Dictionary, res: ValleyResidents, hero: RigActor, dt: float) -> void:
	var a: ValleyResidents.Agent = x["a"]
	super._run_on(x, res, hero, dt)
	if runs.has(a.eid) or not is_broken(_sid(a)) or rows.has(a.eid):
		return
	if _is_away(a):
		_got_away(a)
	else:
		_flee(a)


func _is_away(a: ValleyResidents.Agent) -> bool:
	return a.pos.distance_to(folk.hero) > GONE_M or (a.pos.distance_to(folk.hero) > RoadFolk.LEG_M * 0.6 and super._unseen(a.pos))


func _got_away(a: ValleyResidents.Agent) -> void:
	runs.erase(a.eid)
	if rows.has(a.eid):
		_enc().remove_battle_fighter(String(rows[a.eid]["f"]["id"]))
		rows.erase(a.eid)
	folk.is_gone(a)


func _step_out(r: Dictionary, indoors: bool) -> void:
	var a: ValleyResidents.Agent = r["a"]
	if not is_broken(_sid(a)):
		super._step_out(r, false)              # a fright, and nothing came of it: back among the others
	elif not _is_away(a):
		_run_home(r, WALK_MPS if float((r["f"] as Dictionary).get("way_mps", FLEE_MPS)) < 2.0 else FLEE_MPS)
	else:
		super._step_out(r, indoors)
		_got_away(a)


## Whoever was only frightened goes back to being one of the party where they stand: it is the same face in the same place.
func _unseen(at: Vector3) -> bool:
	for r: Dictionary in rows.values():
		var f: Dictionary = r["f"]
		if String(r["going"]) == "place" and (f["pos"] as Vector3) == at and int(f.get("way_i", 0)) >= (f.get("way", PackedVector2Array()) as PackedVector2Array).size():
			return true
	return super._unseen(at)


func _sid(a: ValleyResidents.Agent) -> String:
	return String(folk.refs[a.key]["sid"])


func _party(a: ValleyResidents.Agent) -> Dictionary:
	return folk.refs[a.key]["p"]


# ------------------------------------------------------------------ what is otherwise here

func _is_guard(a: ValleyResidents.Agent) -> bool:
	return String(_party(a).get("kind", "")) in (RoadDead.rules()["guards"] as Array)


## Who strikes back, and stands by the one who was struck: the armed, and the bold among the others.
func stands(a: ValleyResidents.Agent) -> bool:
	return a.age != "child" and (String(_party(a).get("kind", "")) in (RoadDead.rules()["fights"] as Array)
		or RealmRng.draw_f01(folk.world_seed, a.eid, RealmRng.STREAM_GEN_TRAITS, 0, 0) < float(RoadDead.rules()["bold_p"]))


## Nobody on the road is one of Belorgard's people, so TownFighters' own entering of whoever is struck is left out: they live in RoadDead.
func _new_body(a: ValleyResidents.Agent, made: Dictionary) -> Dictionary:
	var was := planted_unentered
	planted_unentered = true
	var r := super._new_body(a, made)
	planted_unentered = was
	if not r.is_empty():
		r["guard"] = false               # (that is the town's watch, with a warrant and an ear for it)
		r["told"] = true                 # and the deed is written here (on_hit)
	return r


func _in_hall(_at: Vector3) -> bool:
	return false


func _lifted_against(a: ValleyResidents.Agent, r: Dictionary, sure: bool, with := "", deadly := true) -> void:
	if String(r["f"]["state"]) == "floored" and not TownDead.young(a.age) and (deadly if with != "" else valley().fight_archetype(0) != "unarmed") and needed(a):
		var f: Dictionary = r["f"]           # the blow that would have been their death finds them rolled aside
		f["meant"] = false
		(f["actor"] as EncounterActor).set(&"mortal", false)
		f["state_t"] = maxf(float(f["state_t"]), DOWN_S)
		r["last_at"] = _t
		r["wounded"] = true
		valley().hud.show_toast(ScreenWords.w("valley.land_dead.gets_away", {"name": a.speaker}))
		return
	super._lifted_against(a, r, sure, with, deadly)


## Does a story still need them: a matter of the wider world that they carry (WorldErrands), or something in his journal that names them?
func needed(a: ValleyResidents.Agent) -> bool:
	if _party(a).has("errand"):
		return true
	var ql: Variant = valley().session.quest_log
	if ql == null or a.speaker == "":
		return false
	for slot: int in ql.slot_ids():
		if (ql.get_entries(slot, "active") as Array).any(func(e: Dictionary) -> bool: return TownDead._names(e, a.speaker)):
			return true
	return false


func on_hit(hit: Dictionary) -> void:
	var r: Dictionary = {}
	for e: int in rows:
		if _id(e) == String(hit.get("target_id", "")):
			r = rows[e]
	if r.is_empty():
		return
	var a: ValleyResidents.Agent = r["a"]
	var first := not is_broken(_sid(a))
	if first:
		_break_up(a)
	r["guard"] = stands(a)                   # who strikes back is asked there as of the watch
	super.on_hit(hit)
	r["guard"] = false
	if first:
		_alarm(deed(&"Assault", a.key), a)


# ------------------------------------------------------------------ a party no more

## The town that hears of what is done here: the nearest that has a watch. {sid (0 for home), name, pos}
func _town(at: Vector3) -> Dictionary:
	var lv := valley()
	var best := {"sid": 0, "name": lv.session.settlement_name(), "pos": Vector2.ZERO}
	var dz := SettlementServices.design_of(lv)
	for rec: Dictionary in dz.settlement_recs if dz != null else []:
		if int(rec.get("settlement_id", 0)) != 0 and String(rec.get("tier", "")) in (RoadDead.rules()["town_tiers"] as Array) \
				and (rec["pos"] as Vector2).distance_to(Vector2(at.x, at.z)) < (best["pos"] as Vector2).distance_to(Vector2(at.x, at.z)):
			best = {"sid": int(rec["settlement_id"]), "name": SettlementServices.place_name(rec), "pos": rec["pos"]}
	return best


func _break_up(a: ValleyResidents.Agent) -> void:
	var lv := valley()
	var rl := life()
	var sid := _sid(a)
	var p := _party(a)
	var saw := {}
	for x: ValleyResidents.Agent in folk.company(sid):
		if not TownDead.young(x.age):
			saw[str(int(folk.refs[x.key]["i"]))] = x.speaker
	var T := RoadLife.now_min(lv)
	for q: Dictionary in rl.near().duplicate():          # whoever else is on the road there turns and runs
		var qp := rl._body_pos(q)
		if String(q["sid"]) == sid or String(q["state"]) in ["flee", "broken"] or qp.distance_to(a.pos) > SAW_M or not lv._deeds_presenter()._los(qp + Vector3.UP * 1.6, a.pos):
			continue
		saw["o:" + String(q["sid"])] = String((q.get("names", []) as Array)[0]) if not (q.get("names", []) as Array).is_empty() else ""
		rl.flee(lv, q, T, "player", "struck:" + sid)
	var town := _town(a.pos)
	var walk := (town["pos"] as Vector2).distance_to(Vector2(a.pos.x, a.pos.z)) / RoadLifeMix.m_per_game_min(1.4)
	var tick := TownMemory.tick_of(lv.session)
	book().break_up(p, tick, lv.local_slot, saw, int(town["sid"]), tick + clampi(roundi(walk), 30, 1440))
	var b: RoadLifeView.Body = folk.refs[a.key]["body"]
	var row := p.duplicate()
	row["state"] = "broken"
	row["vel"] = Vector3.ZERO
	if b != null:
		row["pos"] = b.pos
		row["yaw"] = b.yaw
	(folk.scattered if RoadDead.daily(sid) else rl.broken)[sid] = row
	for i in range(rl._near.size() - 1, -1, -1):
		if String(rl._near[i]["sid"]) == sid:
			rl._near[i] = row
	if rl._card_open() and String(rl._talk.get("sid", "")) == sid:
		rl._card.dismiss()
	RoadLifeLog.of(lv.session).add_danger(lv.local_slot, {"road": String(p["road"]), "s": float(p.get("s", 0.0)), "x": a.pos.x, "z": a.pos.z, "t": T, "level": 1.0, "what": "player"},
		int((RoadLifeMix.doc()["talk"] as Dictionary).get("danger_cap", 24)))


## `victim`'s party: whoever stands by them comes for him, the others run.
func _alarm(_rec: Dictionary, victim: ValleyResidents.Agent, killing := false) -> void:
	var lv := valley()
	var sid := _sid(victim)
	if killing:
		var f: Dictionary = _party(victim)
		book().died(sid, str(int(folk.refs[victim.key]["i"])), victim.key, victim.speaker, {"sid": sid, "i": int(folk.refs[victim.key]["i"]), "id": str(int(f.get("id", 0))),
			"role": String(f.get("role", "commoner")), "kind": String(f.get("kind", "")), "to": String(f.get("to", "")), "tick": TownMemory.tick_of(lv.session)})
		_say_who_tells(sid)
	if planted_strolls_on:
		return
	var cried := false
	for x: ValleyResidents.Agent in folk.company(sid):
		if x == victim or runs.has(x.eid):
			continue
		if rows.has(x.eid):                  # only frightened till now, or in it already
			var up: Dictionary = rows[x.eid]
			if not bool(up["f"]["aggro"]) and String(up["f"]["state"]) != "floored" and String(up["going"]) != "home":
				if stands(x):
					_turn_on_him(up)
				else:
					_run_home(up, FLEE_MPS)
			continue
		if stands(x) and rows.size() < MOST:
			var r := _step_in(x)
			if not r.is_empty():
				_turn_on_him(r)
				_say(x, "helps", 2)
				continue
		if not cried and x.age != "child":
			cried = true
			_call_out(x, "flees", 2)
		_flee(x)


## He is told where he stands: who is on the way to town with his face, or that nobody is.
func _say_who_tells(sid: String) -> void:
	var row: Dictionary = book().broken[sid]
	var away: Dictionary = row["away"]
	var text := RoadDead.words("alone")
	if not away.is_empty():
		var with := {"name": away.values()[0], "town": _town_name(int(String(row["town"]))), "when": by_when(TownMemory.tick_of(valley().session), int(row["due"]))}
		if away.size() > 1:
			with["count"] = VoiceWords.count(away.size() - 1, RoadDead.words("other"))
		text = RoadDead.words("runs" if away.size() == 1 else "run", with)
	valley().hud.show_toast(text)


## When it is known there, in words: he can be there first, and has to know how long he has.
static func by_when(now: int, due: int) -> String:
	if due - now <= 75:
		return RoadDead.words("within_the_hour")
	@warning_ignore("integer_division")
	if due / RoadDead.DAY > now / RoadDead.DAY:
		return RoadDead.words("by_tomorrow")
	return RoadDead.words("before_evening" if posmod(due, RoadDead.DAY) <= 18 * RoadDead.HOUR else "before_midnight")


func _town_name(sid: int) -> String:
	var dz := SettlementServices.design_of(valley())
	for rec: Dictionary in dz.settlement_recs if dz != null else []:
		if sid != 0 and int(rec.get("settlement_id", 0)) == sid:
			return SettlementServices.place_name(rec)
	return valley().session.settlement_name()


func _cry_down(victim: ValleyResidents.Agent) -> void:
	for x: ValleyResidents.Agent in folk.company(_sid(victim)):
		if x != victim and x.age != "child" and not x.hidden_as_duelist and x.pos.distance_to(victim.pos) <= SEEN_NEAR_M * 1.5:
			_call_out(x, "struck_down", 2, {"name": victim.speaker.get_slice(" ", 0)})
			return


# ------------------------------------------------------------------ the deed, and the word of it

## Written down as done, for the town that will hear of it. Only who is no traveller is asked for having seen it (Belorgard's own by its walls).
func deed(kind: StringName, key: String) -> Dictionary:
	var lv := valley()
	var dp := lv._deeds_presenter()
	var sid := String(folk.refs[key]["sid"])
	if dp == null or not book().broken.has(sid):
		return {}
	var a := folk.agent(key)
	var town := int(String(book().broken[sid]["town"]))
	var towns := ValleyLawLife.of(lv).towns_of(lv)
	var tw := towns.town(town)
	if tw != null:
		towns.place_of(_store(), tw)
	var rec := dp.road_deed(kind, a.speaker, a.pos, ValleyLawTowns.PLACE_KEY + str(town) if tw != null else "market", {&"Assault": 0.6, &"Kill": 1.0}.get(kind, 0.4))
	if kind != &"Theft":
		book().deed(sid, int(rec.get("event", 0)), bool(rec.get("identified", true)))
	return rec


func _keep_book(lv: LivingValley, dt: float) -> void:
	_book_s -= dt
	if _book_s > 0.0:
		return
	_book_s = BOOK_EVERY_S
	var b := book()
	_keep_traffic(lv)
	if planted_tells_dead:
		for d: Dictionary in b.broken.values():
			if (d["away"] as Dictionary).is_empty():
				d["away"]["0"] = String(d["dead"][0])
	for x: Dictionary in b.advance(TownMemory.tick_of(lv.session)):
		if String(x["what"]) == "word" and _word(String(x["sid"]), x["d"]):
			x["d"]["told"] = true
		elif String(x["what"]) == "taken":
			_new[_cairn_id(x["pos"])] = true
	_raise_cairns(b)


## The first of them has got to `d.town`: from now on its watch knows what they saw, and whose face it was. False while nobody can be told.
func _word(sid: String, d: Dictionary) -> bool:
	var lv := valley()
	var law := ValleyLaw.of(lv.session)
	var s := _store()
	if law == null or s == null or ValleyLawLife.of(lv) == null:
		return false
	var evs: Array = (d["evs"] as Array).filter(func(e: Array) -> bool: return bool(e[1]) and (s.get(&"events") as Dictionary).has(int(String(e[0]))))
	if evs.is_empty():
		return true                      # nobody knew the face under the hood: it is a story, and no charge
	var slot := int(d["slot"])
	var town := int(String(d["town"]))
	var towns := ValleyLawLife.of(lv).towns_of(lv)
	var tw := towns.town(town)
	var who := String((d["away"] as Dictionary).keys()[0])
	var name := String(d["away"][who])
	var row := {"id": RoadFolk.key_of(sid, 0) + "_" + who.replace(":", "-"), "name": name if name != "" else RoadDead.words("other"), "role": "commoner", "sex": "x", "age_band": "adult"}
	if tw == null and town != 0:
		return false
	var teller := towns.enrol(s, tw, row) if tw != null else _stranger(s, row)
	for e: Array in evs:
		var ev := int(String(e[0]))
		if town == 0:
			law.inform(slot, ev, teller)
			continue
		s.call(&"add_info", teller, ev, 0, 230, 0, 0, 230)
		law.post_bounty(slot, ev)
		var watch := towns.watch_key(town)
		if watch != "":
			law.fetch(slot, watch, ev, teller)
	return true


## A traveller who tells it in Belorgard is none of its people: a stranger (PersonStore.is_visitor) of the road.
func _stranger(s: Object, row: Dictionary) -> int:
	var id := int(s.call(&"person_by_key", StringName(String(row["id"]))))
	if id != 0:
		return id
	var place := int(s.call(&"place_by_key", &"the_road"))
	if place == 0:
		place = int(s.call(&"add_place", ValleyDeeds.E.T_SETTLEMENT, &"settlement", "the road", 0, &"the_road"))
	var name := String(row["name"])
	id = int(s.call(&"add_person", {"key": row["id"], "name": name, "first": name.get_slice(" ", 0), "sex": "x", "role": "role.laborer", "job": "traveller", "home": place, "location": place}))
	((s.get(&"persons") as Dictionary)[id] as Dictionary)["residence"] = place
	return id


# ------------------------------------------------------------------ what is on them, and the cairn

## Once: what is in the purse, and of whoever carried wares one of them.
func search(key: String) -> bool:
	var f: Dictionary = book().fallen.get(key, {})
	if f.is_empty() or bool(f["searched"]):
		return false
	f["searched"] = true
	var lv := valley()
	var s := lv.session
	var on: Array = RoadDead.rules()["on_them"]
	var eid := AiData.key_id(key)
	var got := RealmRng.draw_int_range(RoadLife._seed(s), eid, RealmRng.STREAM_TRV_ENCOUNTER, 0x44454144, 0, int(on[0]), int(on[1]))
	life()._pay(s, lv.local_slot, got)
	var text := RoadDead.words("took", {"money": VoiceWords.money(got), "name": String(f["name"])})
	if int(f["i"]) == 0 and String(f["kind"]) in ["pedlar", "caravan", "carter"] and s.surfaces != null:
		var pack := RoadParties.pack_of(RoadLifeMix.doc(), RoadLife._seed(s), absi(int(String(f["id"]))), {})
		if not pack.is_empty() and int(s.surfaces.credit_goods(lv.local_slot, StringName(String(pack[0]["id"])), 1)) > 0:
			text += " " + RoadDead.words("took_ware", {"ware": String(pack[0]["words"]), "name": String(f["name"]).get_slice(" ", 0)})
	lv.hud.show_toast(text)
	deed(&"Theft", key)
	return true


## The stones by the wayside, for whoever is buried near him; never set down before his eyes.
func _raise_cairns(b: RoadDead) -> void:
	var lv := valley()
	var at := lv.player_actor.global_position
	var want := {}
	for g: Dictionary in b.graves:
		var p := Vector3(float(g["pos"][0]), float(g["pos"][1]), float(g["pos"][2]))
		if Vector2(p.x - at.x, p.z - at.z).length() > GRAVE_NEAR_M:
			continue
		var id := _cairn_id(g["pos"])
		want[id] = true
		if not _cairns.has(id) and (not _new.has(id) or super._unseen(p)):
			_new.erase(id)
			_cairns[id] = _cairn(p, float(g["yaw"]))
			if _cairns[id] != null:
				lv.add_child(_cairns[id])
	for id: String in _cairns.keys():
		if not want.has(id):
			if _cairns[id] != null and is_instance_valid(_cairns[id]):
				(_cairns[id] as Node).queue_free()
			_cairns.erase(id)


static func _cairn_id(at: Array) -> String:
	return "%d:%d" % [roundi(float(at[0]) * 10.0), roundi(float(at[2]) * 10.0)]


func _cairn(p: Vector3, yaw: float) -> Node3D:
	if _makes == null:
		_makes = RegionRoadside.new()
	_makes.items = [{"kind": "cairn", "pos": Vector2.ZERO, "face": Vector2(sin(yaw), cos(yaw)), "radius": 0.9, "prefab": "cairn|1", "text": ""}]
	var w := valley().world
	var made := _makes.build_block(Rect2(-1, -1, 2, 2), func(_x: float, _z: float) -> float: return 0.0, true, w._npc_mat, w._npc_glow)
	if made.is_empty():
		return null
	var n := made["node"] as Node3D
	n.name = "RoadCairn"
	n.add_child(made["body"] as Node)
	n.position = p
	return n


## Whoever is near him on the road may be locked on, as a townsman may: no child, and whoever stands in a fighter's body has that body's row.
func lock_rows(at: Vector3) -> Array:
	var out: Array = []
	for a: ValleyResidents.Agent in folk.agents if _res() != null else []:
		if a.age != "child" and a.phase != ValleyResidents.PH_INDOORS and not a.hidden_as_duelist and a.pos.distance_to(at) <= LockOnTargeter.BREAK_RANGE_M:
			out.append({"id": _id(a.eid), "name": a.speaker, "point": a.pos + Vector3(0.0, 1.35, 0.0), "feet": a.pos, "height": 1.7, "radius": RigActor.RADIUS,
				"valid": true, "bystander": true, "hostile": false, "aggro": false})
	return out


## (Nobody is read while no such people are near him: then a shot has met none of them.)
func by_eid(eid: int) -> ValleyResidents.Agent:
	return super.by_eid(eid) if _res() != null else null

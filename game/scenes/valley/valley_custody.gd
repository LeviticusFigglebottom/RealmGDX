class_name ValleyCustody
extends RefCounted
## Cloud X, the night (docs/cloud/x/night.md): whoever is sentenced is there and nowhere else until it has run. Reads the
## law's one record (ValleyLaw.sentenced) and keeps the resident's own body in the stocks on the green or in the lock-up
## behind the checkpoint; at the empty post E says who is away, till when, who judged and who stands in; a stall, a shop or
## a lesson asks `away_line`. When the sentence has run (or they are let out) their day has them back.
##
## The people lane's court day (ValleyCourtDay, a `day` on ValleyCourt) holds the bodies and speaks at the post itself, from
## the same record: where it is, this one only answers questions. Bodies are never saved; the record is. Provider "custody"
## of ValleyLife. Nothing here is a player slot's but the card.

const META := &"valley_custody"
const TICK_S := 0.5
const POST_REACH_M := 2.6
const CHAIN_M := 1.3                      # the next one in the stocks kneels so far beside the first

## Tests only (test_life_sentence, the planted fault): true leaves everybody at their post, as before.
static var planted_no_effect := false

var _kept: Dictionary = {}                # person -> ValleyResidents.Agent
var _acc := 0.0
var _card: InteractionCardPresenter = null
var _host: WeakRef = null
var last_line := ""


static func of(lv: Node) -> ValleyCustody:
	return ValleyLife.of(lv).provider("custody") as ValleyCustody if lv != null else null


static func residents_of(lv: Node) -> ValleyResidents:
	var d: Variant = lv.get(&"ai_director") if lv != null and is_instance_valid(lv) else null
	if d == null or not is_instance_valid(d):
		return null
	var r: Variant = (d as Object).get(&"residents")
	return r as ValleyResidents if r != null and is_instance_valid(r) else null


static func law_of(lv: Node) -> ValleyLaw:
	return ValleyLaw.of(lv.get(&"session")) if lv != null and is_instance_valid(lv) else null


## The people lane's court day has the bodies.
static func theirs(lv: Node) -> bool:
	return ValleyCourt.of(lv).get(&"day") != null


# ------------------------------------------------------------------ questions

## Where `person`'s own body is kept now, Vector3.INF when it is not.
static func body_of(lv: Node, person: int) -> Vector3:
	var c := of(lv)
	return (c._kept[person] as ValleyResidents.Agent).pos if c != null and c._kept.has(person) else Vector3.INF


static func in_person(lv: Node, person: int) -> bool:
	return body_of(lv, person) != Vector3.INF


## What is said at the post, the shop or the lesson of the resident `key` while they are away ("" when they are not): where
## they are, till when, who judged and who stands in.
static func away_line(lv: Node, key: String) -> String:
	var law := law_of(lv)
	var r := law.sentence_of_key(key) if law != null and not planted_no_effect else {}
	if r.is_empty():
		return ""
	var a := {"name": String(r.name), "until": ValleyNight.when(int(r.until)), "judge": String(r.judge_name), "other": stand_in(lv, r)}
	var out := ValleyNight.word("away_" + String(r.what), a)
	if String(r.judge_name) != "":
		out += " " + ValleyNight.word("away_judge", a)
	return out + " " + ValleyNight.word("stands_in" if String(a.other) != "" else "nobody_stands_in", a)


## Who does their work meanwhile: one of their trade, else one of their kin, who is not away too ("" when nobody).
static func stand_in(lv: Node, rec: Dictionary) -> String:
	var law := law_of(lv)
	var res := residents_of(lv)
	var a := res.agent(String(rec.key)) if res != null else null
	if a == null:
		return ""
	var s: Object = law.store()
	var kin := ""
	for o: ValleyResidents.Agent in res.agents:
		if o == a or o.age == "child" or res.table.absent.has(o.key) or not law.sentence_of_key(o.key).is_empty():
			continue
		if String(o.person.get("role", "")) == String(a.person.get("role", "")):
			return o.speaker
		var id := int(s.person_by_key(StringName(o.key)))
		if kin == "" and id != 0 and (int(s.bonds(id, int(rec.person))) & (PeopleEnums.B_KIN | PeopleEnums.B_SPOUSE)) != 0:
			kin = o.speaker
	return kin


## The line of the market's empty stalls: every keeper under a sentence, "" when none.
static func stall_line(lv: Node) -> String:
	var law := law_of(lv)
	if law == null:
		return ""
	var out: PackedStringArray = []
	for r: Dictionary in law.sentenced():
		if String((law.store().extra.get(int(r.person), {}) as Dictionary).get("job", "")) in ["merchant", "weaver", "broker", "caravaner", "carter"]:
			var line := away_line(lv, String(r.key))
			if line != "":
				out.append(line)
	return " ".join(out)


# ------------------------------------------------------------------ the bodies

func on_valley_tick(lv: Node, dt: float) -> void:
	_host = weakref(lv)
	if theirs(lv):
		return
	_acc += dt
	if _acc >= TICK_S:
		_acc = 0.0
		_look(lv)
	_hold(lv)


func _look(lv: Node) -> void:
	var law := law_of(lv)
	var res := residents_of(lv)
	if law == null:
		return
	for r: Dictionary in law.served_out():
		if String(r.what) != ValleyLaw.HELD:
			_say_near(lv, ValleyNight.word("back", {"name": String(r.name)}), int(r.person))
	if res == null:
		_kept.clear()
		return
	var want: Dictionary = {}
	if not planted_no_effect:
		for r: Dictionary in law.sentenced(int((lv.get(&"session") as Object).get(&"active_settlement_id"))):
			want[int(r.person)] = r
	for id: int in _kept.keys():
		var a := _kept[id] as ValleyResidents.Agent
		if not want.has(id) or res.agent(a.key) != a or a.kept != kind_of(want[id]):
			_free(res, a)
			_kept.erase(id)
	for id: int in want:
		if _kept.has(id):
			continue
		var a := res.agent(String(want[id].key))
		if a == null or a.summoned or (res.external_hold.has(a.eid) and not a.phase == ValleyResidents.PH_INDOORS):
			continue                    # somebody else walks them just now (the watch leads them in, a talk): the next look
		_keep(res, a, kind_of(want[id]))
		_kept[id] = a
	ValleyCourt.of(lv).refresh_visuals()


static func kind_of(rec: Dictionary) -> StringName:
	return &"stocks" if String(rec.what) == ValleyLaw.STOCKS else &"gaol"


func _keep(res: ValleyResidents, a: ValleyResidents.Agent, kind: StringName) -> void:
	res.places.release_seat(a.key)
	res._slot_release(a)
	res.external_hold[a.eid] = true
	a.seat_id = ""
	a.summoned = true
	a.kept = kind
	a.seated = false
	a.act = {}
	a.activity = "in_custody"
	a.prop = &""
	a.prop_l = &""
	a.glide_to = Vector3.INF
	a.vel = Vector2.ZERO


static func _free(res: ValleyResidents, a: ValleyResidents.Agent) -> void:
	a.summoned = false
	a.kept = &""
	a.speed_now = 0.0
	a.pose_kind = &""
	a.zone = ""                        # the schedule plans them again on its next pass
	a.activity = ""
	res.external_hold.erase(a.eid)
	if not res._torn_down:
		a.phase = ValleyResidents.PH_WALK
		res._route(a, Vector2(a.pos.x, a.pos.z))


## Every frame: they are where the law has them.
func _hold(lv: Node) -> void:
	if _kept.is_empty():
		return
	var res := residents_of(lv)
	if res == null:
		return
	var n := {&"stocks": 0, &"gaol": 0}
	var ids := _kept.keys()
	ids.sort()
	for id: int in ids:
		var a := _kept[id] as ValleyResidents.Agent
		var at := spot(lv, a.kept, int(n[a.kept]))
		n[a.kept] = int(n[a.kept]) + 1
		a.pos = res.places.ground(Vector2(at.x, at.z))
		a.yaw = at.w
		a.speed_now = 0.0
		a.phase = ValleyResidents.PH_AT
		a.pose_kind = &"kneel" if a.kept == &"stocks" else &"idle_look"


## Where the `i`-th of them is kept, and which way they look (w).
static func spot(lv: Node, kind: StringName, i: int) -> Vector4:
	var lp := ValleyLordPlaces.find_lord(lv)
	if kind == &"stocks" and lp != null and lp.placed.has("stocks"):
		var yaw := float(lp.placed["stocks"]["yaw"])
		var p: Vector3 = (lp.placed["stocks"]["pos"] as Vector3) + Basis(Vector3.UP, yaw) * Vector3(CHAIN_M * float(i), 0.0, 0.38)
		return Vector4(p.x, p.y, p.z, yaw + PI)
	var pl := ValleyLawLife.of(lv).places(lv)
	var c: Vector3 = pl.get("cell", Vector3.ZERO)
	var d: Vector3 = pl.get("cell_door", c)
	var out := Vector2(d.x - c.x, d.z - c.z).normalized()
	var side := Vector2(-out.y, out.x) * (0.7 if i % 2 == 0 else -0.7)
	return Vector4(c.x + side.x, c.y, c.z + side.y, atan2(out.x, out.y))


func release_all(lv: Node) -> void:
	var res := residents_of(lv)
	for id: int in _kept:
		if res != null:
			_free(res, _kept[id] as ValleyResidents.Agent)
	_kept.clear()


# ------------------------------------------------------------------ the empty post (ValleyLife provider)

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var out: Array = []
	if theirs(lv):
		return out
	for id: int in _kept:
		var a := _kept[id] as ValleyResidents.Agent
		var post := post_of(lv, a)
		if post != Vector2.INF and Vector2(post.x - pos.x, post.y - pos.z).length() <= POST_REACH_M + 1.0:
			out.append({"id": "custody:" + a.key, "pos": Vector3(post.x, pos.y, post.y), "reach": POST_REACH_M, "fixed": true, "key": a.key, "name": a.speaker})
	return out


## Where they stand at their work at this hour, whether they are there or not (INF: indoors, on the round).
static func post_of(lv: Node, a: ValleyResidents.Agent) -> Vector2:
	var r := residents_of(lv)
	var plan := r.table.at_person(a.person, r.clock.minute_of_day(), r.clock.is_market_day())
	var act: Dictionary = r.places.activities.get(String(plan.get("activity", "")), {})
	var zone := String(plan.get("zone", ""))
	var anchor := String(act.get("anchor", ""))
	if bool(act.get("indoors", false)) or anchor == "" or not r.places.has_anchor(zone, anchor):
		return Vector2.INF
	return r.places.anchor(zone, anchor, posmod(a.eid, maxi(1, r.places.anchor_count(zone, anchor))))


func interact_prompt(_lv: Node, t: Dictionary) -> String:
	return "[@interact] " + ValleyNight.word("away_prompt", t)


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	last_line = away_line(lv, String(t.get("key", "")))
	if last_line == "":
		return false
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "CustodyCard"
		lv.add_child(_card)
		_card.choice_selected.connect(func(_id: String) -> void: _card.dismiss())
	_card.bind(lv.get(&"hud_orchestrator"), int(lv.get(&"local_slot")))
	_card.present({"title": ValleyNight.word("away_title", t), "subtitle": String((lv.get(&"session") as Object).call(&"settlement_name")), "body": last_line, "facts": [],
		"choices": [{"id": "leave", "text": ValleyNight.word("leave"), "enabled": true}], "realm_material": "forge_iron"})
	return true


## Said on the HUD when the player is by, or when he had to do with it (he judged, he told).
func _say_near(lv: Node, line: String, person: int) -> void:
	last_line = line
	var p: Variant = lv.get(&"player_actor")
	var at := body_of(lv, person)
	var hud: Variant = lv.get(&"hud")
	if p is Node3D and at != Vector3.INF and (p as Node3D).global_position.distance_to(at) <= 40.0 and hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", line)

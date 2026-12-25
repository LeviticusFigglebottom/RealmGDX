class_name TownCouncilHall
extends RefCounted
## Cloud CT (V91, A52): the chamber where a town's council sits, as a ValleyLife provider ("council_hall"). The room is
## CouncilRoom, under the hall's own door (its card, ValleyFactionHall, has the way in); the council, its motions and its
## votes are ValleyCouncil's; the words are data (towns/council_hall.json). Who stands where is AssemblyFloor's.
##
##   any day       the keeper stands by the door and says when it sits next and what is on the table
##   the evening   the councillors sit at the speakers' places, those for a motion on the head's left hand, those against
##                 on his right, the undecided standing; townspeople listen. At the listening place the key tells who is for and
##                 against and lets each of them speak; a step further, on the carpet's end, anyone may speak once
##                 (ValleyCouncil.speak: whoever is won crosses the floor) and a member with a seat casts his ballot
##   the vote      when the player stays for it, else at the closing hour: said by the head of the council, with what the
##                 player's word did; then ValleyCouncil's own effect in town
##
## Per player slot (lv.local_slot). No singletons; no RNG.

const NAME := "council_hall"
const WAY_IN := "council_chamber"
const _ThemeData := preload("res://themes/theme_data.gd")
const KEEPER_ID := "keeper"
const FILL_M := 16.0               # the room's people stand there while the player is this near its door, or in it
const WALK_MPS := 1.1
const STEP_OUT_M := 1.5
const SIDE := {"aye": 1, "nay": -1, "abstain": 0}

static var _doc: Dictionary = {}

var last_card: Dictionary = {}
var last_text := ""
var seats: Dictionary = {}         # who is in the room -> {place, side, pos, yaw, sit}
var _people: StandIns = null
var _stools: Array[Node3D] = []
var _card: InteractionCardPresenter = null
var _lv: Node = null
var _acc := 0.0
var _said := 0
var _motion := 0


static func cfg() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = cfg_q134()
	ValleyLife.QE("council_hall.cfg", _qt)
	return _qr


static func cfg_q134() -> Dictionary:
	if _doc.is_empty():
		var raw: Variant = _ThemeData.load_json("towns/council_hall.json")
		_doc = (raw as Dictionary) if raw is Dictionary else {}
	return _doc


static func W(key: String, v: Dictionary = {}) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = W_q134(key, v)
	ValleyLife.QE("council_hall.W", _qt)
	return _qr


static func W_q134(key: String, v: Dictionary = {}) -> String:
	return VoiceWords.fill(String((cfg().get("words", {}) as Dictionary).get(key, "")), v)


static func room(lv: Node) -> CouncilRoom:
	var _qt := ValleyLife.QB()
	var _qr: CouncilRoom = room_q134(lv)
	ValleyLife.QE("council_hall.room", _qt)
	return _qr


static func room_q134(lv: Node) -> CouncilRoom:
	return CouncilRoom.of(lv.get(&"world") as Node) if lv != null else null


static func is_inside(lv: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_inside_q134(lv)
	ValleyLife.QE("council_hall.is_inside", _qt)
	return _qr


static func is_inside_q134(lv: Node) -> bool:
	var pc := lv.get(&"player_actor") as Node3D if lv != null else null
	var r := room(lv)
	return pc != null and r != null and r.holds(pc.global_position)


static func council(lv: Node) -> ValleyCouncil:
	var _qt := ValleyLife.QB()
	var _qr: ValleyCouncil = council_q134(lv)
	ValleyLife.QE("council_hall.council", _qt)
	return _qr


static func council_q134(lv: Node) -> ValleyCouncil:
	var s := lv.get(&"session") as Object if lv != null else null
	return ValleyCouncil.of(s) if s != null else null


## "sitting" (the evening it sits, until it has voted), "risen" (that evening, after the vote), "open" or "shut".
static func state_of(lv: Node) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = state_of_q134(lv)
	ValleyLife.QE("council_hall.state_of", _qt)
	return _qr


static func state_of_q134(lv: Node) -> String:
	var c := council(lv)
	if c == null or room(lv) == null:
		return "shut"
	var hour := TownLife.hour_of(lv)
	if posmod(c.today() + 1, ValleyCouncil.sits_every()) == 0 and hour >= float(cfg().get("from_hour", 17)):
		if c.sits_in_days() != 1:
			return "risen"
		if hour < float(cfg().get("to_hour", 22)):
			return "sitting"
	var open: Array = cfg().get("open", [8, 22])
	return "open" if hour >= float(open[0]) and hour < float(open[1]) else "shut"


## The hall card's choice that leads down to the chamber.
static func way_in(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = way_in_q134(lv)
	ValleyLife.QE("council_hall.way_in", _qt)
	return _qr


static func way_in_q134(lv: Node) -> Dictionary:
	var st := state_of(lv)
	var hint := W("way_in_sits") if st == "sitting" else (W("way_in_shut", {"hour": int((cfg().get("open", [8, 22]) as Array)[0])}) if st == "shut" else W("way_in_open", {"when": council(lv).sits_when()}))
	return {"id": WAY_IN, "text": W("way_in"), "hint": hint, "enabled": st != "shut"}


## Down the stairs into the chamber, facing its head, or up again before the hall's door.
static func step(lv: Node, inward: bool) -> void:
	var _qt := ValleyLife.QB()
	step_q134(lv, inward)
	ValleyLife.QE("council_hall.step", _qt)


static func step_q134(lv: Node, inward: bool) -> void:
	var r := room(lv)
	var w := lv.get(&"world") as ValleyWorld
	var pc := lv.get(&"player_actor") as RigActor
	if r == null or pc == null:
		return
	var to := r.at(CouncilRoom.ENTER)
	var face := Vector3(0, 0, -1)
	if not inward:
		var hv := ValleyLife.of(lv).provider("home_visits") as HomeVisits
		var h: Dictionary = hv.homes(lv).get(String(cfg().get("door", "")), {}) if hv != null else {}
		face = h.get("out", Vector3(0, 0, 1))
		to = (h.get("door", r.at(CouncilRoom.DOOR)) as Vector3) + face * STEP_OUT_M
		to.y = float(w.ground_y_at(to.x, to.z))
	w.teleport_player(pc, to + Vector3(0.0, 0.1, 0.0))
	pc.velocity = Vector3.ZERO
	pc.face_yaw = atan2(face.x, face.z)
	var ctrl: Variant = lv.get(&"player_ctrl")
	if ctrl is Object and is_instance_valid(ctrl) and (ctrl as Object).get(&"cam_yaw") != null:
		(ctrl as Object).set(&"cam_yaw", wrapf(pc.face_yaw + PI, -PI, PI))


# ------------------------------------------------------------------ ValleyLife provider

## While the player is in the chamber nothing of the street above it answers the key (ValleyLife.room_of).
func holds_player(lv: Node, pos: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = holds_player_q134(lv, pos)
	ValleyLife.QE("council_hall.holds_player", _qt)
	return _qr


func holds_player_q134(lv: Node, pos: Vector3) -> bool:
	var r := room(lv)
	return r != null and r.holds(pos)


func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q134(lv, pos, _fwd)
	ValleyLife.QE("council_hall.interact_candidates", _qt)
	return _qr


func interact_candidates_q134(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var out: Array = []
	if not holds_player(lv, pos):
		return out
	var r := room(lv)
	var st := state_of(lv)
	var floor_at := AssemblyFloor.places("council", "", 0, 0)
	out.append(_spot("out", r.at(CouncilRoom.DOOR), 1.2, pos))
	if st != "shut":
		out.append(_spot(KEEPER_ID, r.at(CouncilRoom.KEEPER), 2.3, pos))
	if st == "sitting" or st == "risen":
		out.append(_spot("listen", r.at((floor_at["player_listen"] as Dictionary)["pos"]), 1.3, pos))
	if st == "sitting" and _motion_now(lv) != {}:
		out.append(_spot("speak", r.at((floor_at["player_step_in"] as Dictionary)["pos"]), 1.2, pos))
	return out


static func _spot(id: String, at: Vector3, reach: float, pos: Vector3) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _spot_q134(id, at, reach, pos)
	ValleyLife.QE("council_hall._spot", _qt)
	return _qr


static func _spot_q134(id: String, at: Vector3, reach: float, pos: Vector3) -> Dictionary:
	return {"id": "council:" + id, "pos": Vector3(at.x, pos.y, at.z), "reach": reach, "fixed": true}


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = interact_prompt_q134(lv, t)
	ValleyLife.QE("council_hall.interact_prompt", _qt)
	return _qr


func interact_prompt_q134(lv: Node, t: Dictionary) -> String:
	match String(t.get("id", "")).trim_prefix("council:"):
		"out": return W("prompt_out")
		KEEPER_ID: return W("prompt_keeper")
		"listen": return W("prompt_listen" if state_of(lv) == "sitting" else "prompt_heard")
		"speak": return W("prompt_speak")
	return ""


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q134(lv, t)
	ValleyLife.QE("council_hall.use_interact_target", _qt)
	return _qr


func use_interact_target_q134(lv: Node, t: Dictionary) -> bool:
	_lv = lv
	match String(t.get("id", "")).trim_prefix("council:"):
		"out": step(lv, false)
		KEEPER_ID: ask_keeper(lv)
		"listen":
			_said = 0
			listen(lv)
		"speak": floor_card(lv)
		_: return false
	return true


func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q134(lv, dt)
	ValleyLife.QE("council_hall.on_valley_tick", _qt)


func on_valley_tick_q134(lv: Node, dt: float) -> void:
	_lv = lv
	_move(dt)
	_acc += dt
	if _acc < 0.25:
		return
	_acc = 0.0
	var r := room(lv)
	var pc := lv.get(&"player_actor") as Node3D
	var c := council(lv)
	if r == null or pc == null or c == null:
		return
	var here := r.holds(pc.global_position)
	var st := state_of(lv)
	if here and st == "sitting":
		c.open_sitting()
	elif here and c.sits_in_days() == 1 and TownLife.hour_of(lv) >= float(cfg().get("to_hour", 22)) and not c.open_motions(c.town_faction()).is_empty():
		c.sit_tonight()        # with nobody down here to see it, it is the turn of the day's: no frame decides its date
		result(lv)
	fill(lv, here or pc.global_position.distance_to(r.at(CouncilRoom.DOOR) + Vector3.UP * CouncilRoom.DEPTH_M) < FILL_M)


# ------------------------------------------------------------------ the people in the room

func _motions(lv: Node) -> Array[Dictionary]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Dictionary] = _motions_q134(lv)
	ValleyLife.QE("council_hall._motions", _qt)
	return _qr


func _motions_q134(lv: Node) -> Array[Dictionary]:
	var c := council(lv)
	return c.open_motions(c.town_faction()) if c.town_faction() != "" else ([] as Array[Dictionary])


func _motion_now(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _motion_now_q134(lv)
	ValleyLife.QE("council_hall._motion_now", _qt)
	return _qr


func _motion_now_q134(lv: Node) -> Dictionary:
	var ms := _motions(lv)
	return ms[posmod(_motion, ms.size())] if not ms.is_empty() else {}


func _councillors(lv: Node) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _councillors_q134(lv)
	ValleyLife.QE("council_hall._councillors", _qt)
	return _qr


func _councillors_q134(lv: Node) -> Array:
	var c := council(lv)
	var fid := c.town_faction()
	return (c.ledger().factions[fid] as Dictionary).get("councillors", []) as Array if fid != "" else []


## councillor id -> how he votes on what the room is about now (the open motion, or what was decided); {} for nothing.
func _minds(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _minds_q134(lv)
	ValleyLife.QE("council_hall._minds", _qt)
	return _qr


func _minds_q134(lv: Node) -> Dictionary:
	var c := council(lv)
	var out: Dictionary = {}
	var m := _motion_now(lv)
	if not m.is_empty():
		for b: Dictionary in c.ledger().council_ballots(c.town_faction(), String(m["motion_id"]))["ballots"]:
			out[str(int(b["id"]))] = String(b["vote"])
	elif state_of(lv) == "risen" and not c.last_outcomes().is_empty():
		for v: Array in (c.last_outcomes()[-1] as Dictionary).get("votes", []):
			out[String(v[0])] = String(v[2])
	return out


## Who has which place now: AssemblyFloor's, the councillors on the side of what they think.
func plan(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = plan_q134(lv)
	ValleyLife.QE("council_hall.plan", _qt)
	return _qr


func plan_q134(lv: Node) -> Dictionary:
	var st := state_of(lv)
	var out: Dictionary = {}
	if st == "shut":
		return out
	out[KEEPER_ID] = {"place": "keeper", "side": 0, "pos": CouncilRoom.KEEPER, "yaw": PI * 0.5, "sit": &"", "role": cfg().get("keeper_look", "official")}
	if st == "open":
		return out
	var minds := _minds(lv)
	var cs := _councillors(lv)
	var free: Array = AssemblyFloor.places("council", _folk(lv), 8, int(cfg().get("hearers", 8)))["rows"].duplicate()
	var looks: Dictionary = cfg().get("looks", {})
	for i in cs.size():
		var id := str(int((cs[i] as Dictionary)["id"]))
		var mind := String(minds.get(id, "abstain"))
		var want: String = "judge" if i == 0 else "speaker"
		var pick := -1
		for k in free.size():                                     # his own side's next place; the undecided take what is left
			if String(free[k]["place"]) == want and (i == 0 or pick < 0 or (int(free[pick]["side"]) != int(SIDE[mind]) and int(free[k]["side"]) == int(SIDE[mind]))):
				pick = k
				if i == 0 or int(free[k]["side"]) == int(SIDE[mind]):
					break
		if pick < 0:
			continue
		var row: Dictionary = free.pop_at(pick)
		out["c:" + id] = {"place": want, "side": int(SIDE[mind]), "pos": row["pos"], "yaw": row["yaw"], "sit": row["sit"] if mind != "abstain" or i == 0 else &"",
			"role": looks.get(String((cs[i] as Dictionary).get("role", "")), looks.get("other", "commoner")), "resident": _resident(cs[i])}
	var hl: Array = cfg().get("hearer_looks", ["commoner"])
	var n := 0
	for row: Dictionary in free:
		if String(row["place"]) == "hearer":
			out["h:%d" % n] = {"place": "hearer", "side": 0, "pos": row["pos"], "yaw": row["yaw"], "sit": &"", "role": hl[n % hl.size()]}
			n += 1
	return out


## The resident of the town who sits as councillor `cd` ("" for the realm's own people).
static func _resident(cd: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _resident_q134(cd)
	ValleyLife.QE("council_hall._resident", _qt)
	return _qr


static func _resident_q134(cd: Dictionary) -> String:
	return TownElection.resident_of(int(cd["id"])) if int(cd.get("town", 0)) != 0 else ""


## The resident who is in the chamber this evening as the town's chosen councillor ("" on any other), so that he is not at his bench as well.
static func seated_resident(lv: Node) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = seated_resident_q134(lv)
	ValleyLife.QE("council_hall.seated_resident", _qt)
	return _qr


static func seated_resident_q134(lv: Node) -> String:
	if not (state_of(lv) in ["sitting", "risen"]):
		return ""
	var c := council(lv)
	for cd: Dictionary in (c.ledger().factions.get(c.town_faction(), {}) as Dictionary).get("councillors", []):
		if _resident(cd) != "":
			return _resident(cd)
	return ""


## How a person of the room looks: the town's resident as he is in the street, anybody else by his role.
func _looks(lv: Node, s: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _looks_q134(lv, s)
	ValleyLife.QE("council_hall._looks", _qt)
	return _qr


func _looks_q134(lv: Node, s: Dictionary) -> Dictionary:
	var d := lv.get(&"ai_director") as Object
	var rs := d.get(&"residents") as ValleyResidents if d != null else null
	if String(s.get("resident", "")) != "" and rs != null:
		for a: ValleyResidents.Agent in rs.agents:
			if a.key == String(s["resident"]):
				return a.person
	return {"role": StringName(String(s["role"])), "culture": StringName(_folk(lv))}


func _folk(lv: Node) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _folk_q134(lv)
	ValleyLife.QE("council_hall._folk", _qt)
	return _qr


func _folk_q134(lv: Node) -> String:
	return String((lv.get(&"world") as Object).get(&"culture_id"))


## Sets the room's people where `plan` has them; whoever has changed his mind walks over (`_move`).
func fill(lv: Node, on: bool) -> void:
	var _qt := ValleyLife.QB()
	fill_q134(lv, on)
	ValleyLife.QE("council_hall.fill", _qt)


func fill_q134(lv: Node, on: bool) -> void:
	var want := plan(lv) if on else {}
	if want.is_empty() and seats.is_empty():
		return
	if _people == null or not is_instance_valid(_people):
		_people = StandIns.make(lv, "CouncilPeople")
	var r := room(lv)
	for id: String in seats.keys():
		if not want.has(id):
			_people.drop_person(id)
			seats.erase(id)
	for id: String in want:
		var s: Dictionary = want[id]
		if not _people.has_person(id):
			_people.person(id, _looks(lv, s), r.at(s["pos"]), float(s["yaw"]), &"idle_look")
		seats[id] = s
	var sitting := want.values().any(func(s: Dictionary) -> bool: return s["place"] == "speaker")
	if sitting and _stools.is_empty():
		for row: Dictionary in AssemblyFloor.places("council", _folk(lv), 8, 0)["rows"]:
			var stool := _people.prop("stool", r.at(row["pos"]), float(row["yaw"])) if String(row["place"]) == "speaker" else null
			if stool != null:
				_stools.append(stool)
	elif not sitting:
		for n: Node3D in _stools:
			if is_instance_valid(n):
				n.queue_free()
		_stools.clear()


## Walks whoever is not at his place to it, across the floor, and seats him there.
func _move(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_move_q134(dt)
	ValleyLife.QE("council_hall._move", _qt)


func _move_q134(dt: float) -> void:
	if _people == null or not is_instance_valid(_people) or seats.is_empty():
		return
	var r := room(_lv)
	if r == null:
		return
	for id: String in seats:
		var w: Dictionary = _people._people.get(id, {})
		if w.is_empty():
			continue
		var to := r.at(seats[id]["pos"])
		var at: Vector3 = w["pos"]
		var going := at.distance_to(to) > 0.02
		w["pos"] = at.move_toward(to, WALK_MPS * dt)
		w["yaw"] = atan2(to.x - at.x, to.z - at.z) if going else float(seats[id]["yaw"])
		var rig := _people.rig_of(id)
		if rig != null and w["anim"] != null:
			rig.global_position = w["pos"]
			rig.rotation.y = lerp_angle(rig.rotation.y, float(w["yaw"]), minf(1.0, dt * 8.0))
			var an := w["anim"] as RigAnimator
			an.speed = WALK_MPS if going else 0.0
			an.local_vel = Vector3(0, 0, an.speed)
			an.sit = &"" if going else StringName(seats[id]["sit"])
			w["kind"] = &"" if going or an.sit != &"" else &"idle_look"


# ------------------------------------------------------------------ the cards

func card_open() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = card_open_q134()
	ValleyLife.QE("council_hall.card_open", _qt)
	return _qr


func card_open_q134() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


func _present(lv: Node, spec: Dictionary, notice := "") -> void:
	var _qt := ValleyLife.QB()
	_present_q134(lv, spec, notice)
	ValleyLife.QE("council_hall._present", _qt)


func _present_q134(lv: Node, spec: Dictionary, notice := "") -> void:
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "CouncilHallCard"
		lv.add_child(_card)
		_card.choice_selected.connect(func(id: String) -> void: choose(_lv, id))
		_card.dismissed.connect(func() -> void:
			if _lv != null and _lv.has_method(&"sync_modal_input_state"):
				_lv.call(&"sync_modal_input_state", true))
	_card.bind(lv.get(&"hud_orchestrator"), int(lv.get(&"local_slot")))
	(spec["choices"] as Array).append({"id": "leave", "text": W("leave"), "enabled": true})
	spec.merge({"show_hints": true, "realm_material": "manuscript", "notice": {"title": "", "text": notice} if notice != "" else {}})
	last_card = spec
	last_text = String(spec["body"])
	_card.present(spec)
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func ask_keeper(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	ask_keeper_q134(lv)
	ValleyLife.QE("council_hall.ask_keeper", _qt)


func ask_keeper_q134(lv: Node) -> void:
	var c := council(lv)
	var ms := _motions(lv)
	var item := c.next_item()
	var kind := String(ms[0]["motion_kind"]) if not ms.is_empty() else item
	var facts: Array = []
	var body := W("keeper_sitting") if state_of(lv) == "sitting" else W("keeper_body" if kind != "" else "keeper_nothing", {"when": c.sits_when()})
	if ms.is_empty() and item != "":
		body += " " + W("keeper_waits")
		facts.append({"k": W("fact_table"), "v": _title(item)})
	for m: Dictionary in ms:
		facts.append({"k": W("fact_table"), "v": String(m["title"])})
	if kind != "":
		facts.append({"k": W("fact_does"), "v": c.motion_summary(kind)})
	for o: Dictionary in c.last_outcomes():
		facts.append({"k": W("fact_last"), "v": W("last_v", {"title": o["title"], "verdict": ValleyCouncil.word("verdict_passed" if bool(o["passed"]) else "verdict_failed"),
			"ayes": o["ayes"], "nays": o["nays"]})})
	_present(lv, {"title": W("keeper_title"), "subtitle": W("keeper_sub"), "body": body, "facts": facts,
		"choices": [{"id": "business", "text": W("business"), "hint": W("business_hint"), "enabled": true}]})


static func _title(kind: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _title_q134(kind)
	ValleyLife.QE("council_hall._title", _qt)
	return _qr


static func _title_q134(kind: String) -> String:
	return String((FactionLedger.MOTION_CATALOG.get(kind, {}) as Dictionary).get("title", kind))


static func names(rows: Array) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = names_q134(rows)
	ValleyLife.QE("council_hall.names", _qt)
	return _qr


static func names_q134(rows: Array) -> String:
	return ", ".join(PackedStringArray(rows.map(func(b: Variant) -> String: return String((b as Dictionary)["name"]) if b is Dictionary else String(b)))) if not rows.is_empty() else W("nobody")


func _sides(lv: Node, m: Dictionary) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _sides_q134(lv, m)
	ValleyLife.QE("council_hall._sides", _qt)
	return _qr


func _sides_q134(lv: Node, m: Dictionary) -> Array:
	var c := council(lv)
	var v := c.standing_vote(c.town_faction(), String(m["motion_id"]))
	for sd: String in SIDE:
		for b: Dictionary in v[sd]:
			b["name"] = ValleyCouncil.voter_name(str(b["id"]), String(b["name"]), int(lv.get(&"local_slot")))
	var facts: Array = [{"k": W("fact_for", {"n": v["ayes"]}), "v": names(v["aye"])}, {"k": W("fact_against", {"n": v["nays"]}), "v": names(v["nay"])}]
	if not (v["abstain"] as Array).is_empty():
		facts.append({"k": W("fact_open", {"n": (v["abstain"] as Array).size()}), "v": names(v["abstain"])})
	var mine := c.spoken_side(int(lv.get(&"local_slot")), String(m["motion_id"]))
	if mine != "":
		facts.append({"k": W("fact_you"), "v": W("you_for" if mine == "aye" else "you_against")})
	return facts


## The listening place: what is being decided, who is for it and who against, and one of them speaking.
func listen(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	listen_q134(lv)
	ValleyLife.QE("council_hall.listen", _qt)


func listen_q134(lv: Node) -> void:
	if state_of(lv) != "sitting":
		result(lv)
		return
	var c := council(lv)
	c.open_sitting()
	var m := _motion_now(lv)
	if m.is_empty():
		_present(lv, {"title": W("keeper_title"), "subtitle": "", "body": W("keeper_nothing", {"when": c.sits_when()}), "facts": [], "choices": []})
		return
	var facts := _sides(lv, m)
	facts.append({"k": W("fact_does"), "v": c.motion_summary(String(m["motion_kind"]))})
	var choices: Array = [{"id": "hear", "text": W("hear_next"), "enabled": true}, {"id": "stay", "text": W("stay"), "hint": W("stay_hint"), "enabled": true}]
	var ms := _motions(lv)
	if ms.size() > 1:
		choices.append({"id": "other", "text": W("other_motion", {"title": ms[posmod(_motion + 1, ms.size())]["title"]}), "enabled": true})
	_present(lv, {"title": String(m["title"]), "subtitle": W("listen_sub", {"who": c.sponsor_of(m, int(lv.get(&"local_slot")))}),
		"body": _speech(c, m), "facts": facts, "choices": choices})


## The words of the speaker whose turn it is: by his side, and no two of one side with the same line.
func _speech(c: ValleyCouncil, m: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _speech_q134(c, m)
	ValleyLife.QE("council_hall._speech", _qt)
	return _qr


func _speech_q134(c: ValleyCouncil, m: Dictionary) -> String:
	var bs: Array = c.ledger().council_ballots(c.town_faction(), String(m["motion_id"]))["ballots"]
	if bs.is_empty():
		return ""
	var i := posmod(_said, bs.size())
	var mind := String(bs[i]["vote"])
	var lines: Array = ((cfg().get("speakers", {}) as Dictionary).get(String(m["motion_kind"]), {}) as Dictionary).get(mind, [])
	var before := bs.slice(0, i).filter(func(b: Dictionary) -> bool: return String(b["vote"]) == mind).size()
	return W("says_" + mind, {"name": bs[i]["name"], "line": lines[before % lines.size()] if not lines.is_empty() else ""})


## The step in: a word for or against, once a motion, whom it would win said on the button; a seated member's ballot.
func floor_card(lv: Node, notice := "") -> void:
	var _qt := ValleyLife.QB()
	floor_card_q134(lv, notice)
	ValleyLife.QE("council_hall.floor_card", _qt)


func floor_card_q134(lv: Node, notice := "") -> void:
	var c := council(lv)
	var m := _motion_now(lv)
	if m.is_empty():
		return
	var slot := int(lv.get(&"local_slot"))
	var mid := String(m["motion_id"])
	var fid := c.town_faction()
	var choices: Array = []
	var spoken := c.has_spoken(slot, mid)
	if not spoken:
		for side: String in ["aye", "nay"]:
			var won := c.would_win(slot, mid, side)
			choices.append({"id": "speak:" + side, "text": W("speak_for" if side == "aye" else "speak_against"), "enabled": true,
				"hint": W("speak_wins", {"names": names(won)}) if not won.is_empty() else W("speak_wins_none")})
	if c.home(slot) == fid and c.ledger().has_ballot(slot, fid) and not (m.get("player_votes", {}) as Dictionary).has(str(slot)):
		for side: String in ["aye", "nay"]:
			choices.append({"id": "ballot:" + side, "text": W("ballot_" + side), "hint": W("ballot_hint"), "enabled": true})
	_present(lv, {"title": W("speak_title"), "subtitle": String(m["title"]), "body": W("speak_done") if spoken else W("speak_body", {"title": m["title"]}),
		"facts": _sides(lv, m), "choices": choices}, notice)


## What was decided, said by the head of the council, and what the player's word did.
func result(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	result_q134(lv)
	ValleyLife.QE("council_hall.result", _qt)


func result_q134(lv: Node) -> void:
	var c := council(lv)
	var outs := c.last_outcomes() if c.sits_in_days() != 1 else []
	if outs.is_empty() or int(outs[0]["day"]) != c.today():
		_present(lv, {"title": W("keeper_title"), "subtitle": "", "body": W("result_none"), "facts": [], "choices": []})
		return
	var slot := int(lv.get(&"local_slot"))
	var chair := String((_councillors(lv)[0] as Dictionary)["name"]) if not _councillors(lv).is_empty() else W("keeper_title")
	var body := PackedStringArray()
	var facts: Array = []
	for o: Dictionary in outs:
		var passed := bool(o["passed"])
		var votes: Array = (o.get("votes", []) as Array).map(func(v: Array) -> Array: return [v[0], ValleyCouncil.voter_name(String(v[0]), String(v[1]), slot), v[2]])
		body.append(W("result_says_aye" if passed else "result_says_nay", {"chair": chair, "title": o["title"]}))
		for w: Dictionary in o.get("words", []):
			if int(w["slot"]) == slot:
				var won := votes.filter(func(v: Array) -> bool: return (w["won"] as Array).has(v[0]) and String(v[2]) == String(w["side"])).map(func(v: Array) -> String: return String(v[1]))
				body.append(W("counted_nobody" if won.is_empty() else ("counted" if bool(w["counted"]) else "counted_not"), {"names": names(won)}))
		for sd: Array in [["fact_for", "aye"], ["fact_against", "nay"]]:
			var on := votes.filter(func(v: Array) -> bool: return String(v[2]) == sd[1]).map(func(v: Array) -> String: return String(v[1]))
			facts.append({"k": W(sd[0], {"n": on.size()}), "v": names(on)})
		facts.append({"k": W("fact_town"), "v": c.motion_summary(String(o["motion_kind"])) if passed else W("fact_town_none")})
	var last: Dictionary = outs[-1]
	var tie := int(last["ayes"]) == int(last["nays"])
	_present(lv, {"title": W("result_tie" if tie else ("result_aye" if bool(last["passed"]) else "result_nay"), {"ayes": last["ayes"], "nays": last["nays"]}),
		"subtitle": String(last["title"]) if outs.size() == 1 else "", "body": "\n".join(body), "facts": facts, "choices": []})


func choose(lv: Node, id: String) -> void:
	var _qt := ValleyLife.QB()
	choose_q134(lv, id)
	ValleyLife.QE("council_hall.choose", _qt)


func choose_q134(lv: Node, id: String) -> void:
	var c := council(lv)
	var slot := int(lv.get(&"local_slot"))
	var m := _motion_now(lv)
	match id:
		"hear":
			_said += 1
			listen(lv)
		"other":
			_motion += 1
			_said = 0
			listen(lv)
		"stay":
			ValleyOrientation.pass_minutes(lv, int(cfg().get("vote_minutes", 30)))
			c.sit_tonight()
			result(lv)
		"business":
			_card.dismiss()
			var fh := ValleyLife.of(lv).provider(ValleyFactionHall.NAME) as ValleyFactionHall
			fh.use_interact_target(lv, {})
		"speak:aye", "speak:nay":
			if m.is_empty():
				_card.dismiss()
				return
			var r := c.speak(slot, String(m["motion_id"]), id.trim_prefix("speak:"))
			var won: Array = r.get("won", [])
			fill(lv, true)
			floor_card(lv, W("won_none" if won.is_empty() else ("won" if won.size() == 1 else "won_many"), {"names": names(won)}) if bool(r["ok"]) else "")
		"ballot:aye", "ballot:nay":
			var side := id.trim_prefix("ballot:")
			var v := c.vote(slot, String(m.get("motion_id", "")), side)
			floor_card(lv, W("voted_" + side) if bool(v.get("ok", false)) else String(v.get("text", "")))
		_:
			_card.dismiss()

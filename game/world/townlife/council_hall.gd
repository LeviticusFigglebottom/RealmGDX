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
	var zzt := Time.get_ticks_usec()
	if _doc.is_empty():
		var raw: Variant = _ThemeData.load_json("towns/council_hall.json")
		_doc = (raw as Dictionary) if raw is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "council_hall.gd cfg:44")
	return _doc


static func W(key: String, v: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	return VoiceWords.fill(String((cfg().get("words", {}) as Dictionary).get(key, "")), v)


static func room(lv: Node) -> CouncilRoom:
	var zzt := Time.get_ticks_usec()
	return CouncilRoom.of(lv.get(&"world") as Node) if lv != null else null


static func is_inside(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var pc := lv.get(&"player_actor") as Node3D if lv != null else null
	zzt = LoadTrace.zz(zzt, "council_hall.gd is_inside:57")
	var r := room(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd is_inside:58")
	return pc != null and r != null and r.holds(pc.global_position)


static func council(lv: Node) -> ValleyCouncil:
	var zzt := Time.get_ticks_usec()
	var s := lv.get(&"session") as Object if lv != null else null
	zzt = LoadTrace.zz(zzt, "council_hall.gd council:63")
	return ValleyCouncil.of(s) if s != null else null


## "sitting" (the evening it sits, until it has voted), "risen" (that evening, after the vote), "open" or "shut".
static func state_of(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	var c := council(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd state_of:69")
	if c == null or room(lv) == null:
		return "shut"
	zzt = LoadTrace.zz(zzt, "council_hall.gd state_of:71")
	var hour := TownLife.hour_of(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd state_of:72")
	if posmod(c.today() + 1, ValleyCouncil.sits_every()) == 0 and hour >= float(cfg().get("from_hour", 17)):
		if c.sits_in_days() != 1:
			return "risen"
		if hour < float(cfg().get("to_hour", 22)):
			return "sitting"
	zzt = LoadTrace.zz(zzt, "council_hall.gd state_of:77")
	var open: Array = cfg().get("open", [8, 22])
	zzt = LoadTrace.zz(zzt, "council_hall.gd state_of:78")
	return "open" if hour >= float(open[0]) and hour < float(open[1]) else "shut"


## The hall card's choice that leads down to the chamber.
static func way_in(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := state_of(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd way_in:84")
	var hint := W("way_in_sits") if st == "sitting" else (W("way_in_shut", {"hour": int((cfg().get("open", [8, 22]) as Array)[0])}) if st == "shut" else W("way_in_open", {"when": council(lv).sits_when()}))
	zzt = LoadTrace.zz(zzt, "council_hall.gd way_in:85")
	return {"id": WAY_IN, "text": W("way_in"), "hint": hint, "enabled": st != "shut"}


## Down the stairs into the chamber, facing its head, or up again before the hall's door.
static func step(lv: Node, inward: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var r := room(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd step:91")
	var w := lv.get(&"world") as ValleyWorld
	zzt = LoadTrace.zz(zzt, "council_hall.gd step:92")
	var pc := lv.get(&"player_actor") as RigActor
	zzt = LoadTrace.zz(zzt, "council_hall.gd step:93")
	if r == null or pc == null:
		return
	zzt = LoadTrace.zz(zzt, "council_hall.gd step:95")
	var to := r.at(CouncilRoom.ENTER)
	zzt = LoadTrace.zz(zzt, "council_hall.gd step:96")
	var face := Vector3(0, 0, -1)
	zzt = LoadTrace.zz(zzt, "council_hall.gd step:97")
	if not inward:
		var hv := ValleyLife.of(lv).provider("home_visits") as HomeVisits
		var h: Dictionary = hv.homes(lv).get(String(cfg().get("door", "")), {}) if hv != null else {}
		face = h.get("out", Vector3(0, 0, 1))
		to = (h.get("door", r.at(CouncilRoom.DOOR)) as Vector3) + face * STEP_OUT_M
		to.y = float(w.ground_y_at(to.x, to.z))
	zzt = LoadTrace.zz(zzt, "council_hall.gd step:103")
	w.teleport_player(pc, to + Vector3(0.0, 0.1, 0.0))
	zzt = LoadTrace.zz(zzt, "council_hall.gd step:104")
	pc.velocity = Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "council_hall.gd step:105")
	pc.face_yaw = atan2(face.x, face.z)
	zzt = LoadTrace.zz(zzt, "council_hall.gd step:106")
	var ctrl: Variant = lv.get(&"player_ctrl")
	zzt = LoadTrace.zz(zzt, "council_hall.gd step:107")
	if ctrl is Object and is_instance_valid(ctrl) and (ctrl as Object).get(&"cam_yaw") != null:
		(ctrl as Object).set(&"cam_yaw", wrapf(pc.face_yaw + PI, -PI, PI))


# ------------------------------------------------------------------ ValleyLife provider

## While the player is in the chamber nothing of the street above it answers the key (ValleyLife.room_of).
func holds_player(lv: Node, pos: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	var r := room(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd holds_player:116")
	return r != null and r.holds(pos)


func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "council_hall.gd interact_candidates:121")
	if not holds_player(lv, pos):
		return out
	zzt = LoadTrace.zz(zzt, "council_hall.gd interact_candidates:123")
	var r := room(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd interact_candidates:124")
	var st := state_of(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd interact_candidates:125")
	var floor_at := AssemblyFloor.places("council", "", 0, 0)
	zzt = LoadTrace.zz(zzt, "council_hall.gd interact_candidates:126")
	out.append(_spot("out", r.at(CouncilRoom.DOOR), 1.2, pos))
	zzt = LoadTrace.zz(zzt, "council_hall.gd interact_candidates:127")
	if st != "shut":
		out.append(_spot(KEEPER_ID, r.at(CouncilRoom.KEEPER), 2.3, pos))
	zzt = LoadTrace.zz(zzt, "council_hall.gd interact_candidates:129")
	if st == "sitting" or st == "risen":
		out.append(_spot("listen", r.at((floor_at["player_listen"] as Dictionary)["pos"]), 1.3, pos))
	zzt = LoadTrace.zz(zzt, "council_hall.gd interact_candidates:131")
	if st == "sitting" and _motion_now(lv) != {}:
		out.append(_spot("speak", r.at((floor_at["player_step_in"] as Dictionary)["pos"]), 1.2, pos))
	zzt = LoadTrace.zz(zzt, "council_hall.gd interact_candidates:133")
	return out


static func _spot(id: String, at: Vector3, reach: float, pos: Vector3) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"id": "council:" + id, "pos": Vector3(at.x, pos.y, at.z), "reach": reach, "fixed": true}


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	match String(t.get("id", "")).trim_prefix("council:"):
		"out": return W("prompt_out")
		KEEPER_ID: return W("prompt_keeper")
		"listen": return W("prompt_listen" if state_of(lv) == "sitting" else "prompt_heard")
		"speak": return W("prompt_speak")
	zzt = LoadTrace.zz(zzt, "council_hall.gd interact_prompt:146")
	return ""


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	_lv = lv
	zzt = LoadTrace.zz(zzt, "council_hall.gd use_interact_target:151")
	match String(t.get("id", "")).trim_prefix("council:"):
		"out": step(lv, false)
		KEEPER_ID: ask_keeper(lv)
		"listen":
			_said = 0
			listen(lv)
		"speak": floor_card(lv)
		_: return false
	zzt = LoadTrace.zz(zzt, "council_hall.gd use_interact_target:159")
	return true


func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_lv = lv
	zzt = LoadTrace.zz(zzt, "council_hall.gd on_valley_tick:164")
	_move(dt)
	zzt = LoadTrace.zz(zzt, "council_hall.gd on_valley_tick:165")
	_acc += dt
	zzt = LoadTrace.zz(zzt, "council_hall.gd on_valley_tick:166")
	if _acc < 0.25:
		return
	zzt = LoadTrace.zz(zzt, "council_hall.gd on_valley_tick:168")
	_acc = 0.0
	zzt = LoadTrace.zz(zzt, "council_hall.gd on_valley_tick:169")
	var r := room(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd on_valley_tick:170")
	var pc := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "council_hall.gd on_valley_tick:171")
	var c := council(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd on_valley_tick:172")
	if r == null or pc == null or c == null:
		return
	zzt = LoadTrace.zz(zzt, "council_hall.gd on_valley_tick:174")
	var here := r.holds(pc.global_position)
	zzt = LoadTrace.zz(zzt, "council_hall.gd on_valley_tick:175")
	var st := state_of(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd on_valley_tick:176")
	if here and st == "sitting":
		c.open_sitting()
	elif here and c.sits_in_days() == 1 and TownLife.hour_of(lv) >= float(cfg().get("to_hour", 22)) and not c.open_motions(c.town_faction()).is_empty():
		c.sit_tonight()        # with nobody down here to see it, it is the turn of the day's: no frame decides its date
		result(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd on_valley_tick:181")
	fill(lv, here or pc.global_position.distance_to(r.at(CouncilRoom.DOOR) + Vector3.UP * CouncilRoom.DEPTH_M) < FILL_M)


# ------------------------------------------------------------------ the people in the room

func _motions(lv: Node) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var c := council(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd _motions:188")
	return c.open_motions(c.town_faction()) if c.town_faction() != "" else ([] as Array[Dictionary])


func _motion_now(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ms := _motions(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd _motion_now:193")
	return ms[posmod(_motion, ms.size())] if not ms.is_empty() else {}


func _councillors(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var c := council(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd _councillors:198")
	var fid := c.town_faction()
	zzt = LoadTrace.zz(zzt, "council_hall.gd _councillors:199")
	return (c.ledger().factions[fid] as Dictionary).get("councillors", []) as Array if fid != "" else []


## councillor id -> how he votes on what the room is about now (the open motion, or what was decided); {} for nothing.
func _minds(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := council(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd _minds:205")
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "council_hall.gd _minds:206")
	var m := _motion_now(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd _minds:207")
	if not m.is_empty():
		for b: Dictionary in c.ledger().council_ballots(c.town_faction(), String(m["motion_id"]))["ballots"]:
			out[str(int(b["id"]))] = String(b["vote"])
	elif state_of(lv) == "risen" and not c.last_outcomes().is_empty():
		for v: Array in (c.last_outcomes()[-1] as Dictionary).get("votes", []):
			out[String(v[0])] = String(v[2])
	zzt = LoadTrace.zz(zzt, "council_hall.gd _minds:213")
	return out


## Who has which place now: AssemblyFloor's, the councillors on the side of what they think.
func plan(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := state_of(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd plan:219")
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "council_hall.gd plan:220")
	if st == "shut":
		return out
	zzt = LoadTrace.zz(zzt, "council_hall.gd plan:222")
	out[KEEPER_ID] = {"place": "keeper", "side": 0, "pos": CouncilRoom.KEEPER, "yaw": PI * 0.5, "sit": &"", "role": cfg().get("keeper_look", "official")}
	zzt = LoadTrace.zz(zzt, "council_hall.gd plan:223")
	if st == "open":
		return out
	zzt = LoadTrace.zz(zzt, "council_hall.gd plan:225")
	var minds := _minds(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd plan:226")
	var cs := _councillors(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd plan:227")
	var free: Array = AssemblyFloor.places("council", _folk(lv), 8, int(cfg().get("hearers", 8)))["rows"].duplicate()
	zzt = LoadTrace.zz(zzt, "council_hall.gd plan:228")
	var looks: Dictionary = cfg().get("looks", {})
	zzt = LoadTrace.zz(zzt, "council_hall.gd plan:229")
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
	zzt = LoadTrace.zz(zzt, "council_hall.gd plan:244")
	var hl: Array = cfg().get("hearer_looks", ["commoner"])
	zzt = LoadTrace.zz(zzt, "council_hall.gd plan:245")
	var n := 0
	zzt = LoadTrace.zz(zzt, "council_hall.gd plan:246")
	for row: Dictionary in free:
		if String(row["place"]) == "hearer":
			out["h:%d" % n] = {"place": "hearer", "side": 0, "pos": row["pos"], "yaw": row["yaw"], "sit": &"", "role": hl[n % hl.size()]}
			n += 1
	zzt = LoadTrace.zz(zzt, "council_hall.gd plan:250")
	return out


## The resident of the town who sits as councillor `cd` ("" for the realm's own people).
static func _resident(cd: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return TownElection.resident_of(int(cd["id"])) if int(cd.get("town", 0)) != 0 else ""


## The resident who is in the chamber this evening as the town's chosen councillor ("" on any other), so that he is not at his bench as well.
static func seated_resident(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	if not (state_of(lv) in ["sitting", "risen"]):
		return ""
	zzt = LoadTrace.zz(zzt, "council_hall.gd seated_resident:262")
	var c := council(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd seated_resident:263")
	for cd: Dictionary in (c.ledger().factions.get(c.town_faction(), {}) as Dictionary).get("councillors", []):
		if _resident(cd) != "":
			return _resident(cd)
	zzt = LoadTrace.zz(zzt, "council_hall.gd seated_resident:266")
	return ""


## How a person of the room looks: the town's resident as he is in the street, anybody else by his role.
func _looks(lv: Node, s: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d := lv.get(&"ai_director") as Object
	zzt = LoadTrace.zz(zzt, "council_hall.gd _looks:272")
	var rs := d.get(&"residents") as ValleyResidents if d != null else null
	zzt = LoadTrace.zz(zzt, "council_hall.gd _looks:273")
	if String(s.get("resident", "")) != "" and rs != null:
		for a: ValleyResidents.Agent in rs.agents:
			if a.key == String(s["resident"]):
				return a.person
	zzt = LoadTrace.zz(zzt, "council_hall.gd _looks:277")
	return {"role": StringName(String(s["role"])), "culture": StringName(_folk(lv))}


func _folk(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	return String((lv.get(&"world") as Object).get(&"culture_id"))


## Sets the room's people where `plan` has them; whoever has changed his mind walks over (`_move`).
func fill(lv: Node, on: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var want := plan(lv) if on else {}
	zzt = LoadTrace.zz(zzt, "council_hall.gd fill:287")
	if want.is_empty() and seats.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "council_hall.gd fill:289")
	if _people == null or not is_instance_valid(_people):
		_people = StandIns.make(lv, "CouncilPeople")
	zzt = LoadTrace.zz(zzt, "council_hall.gd fill:291")
	var r := room(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd fill:292")
	for id: String in seats.keys():
		if not want.has(id):
			_people.drop_person(id)
			seats.erase(id)
	zzt = LoadTrace.zz(zzt, "council_hall.gd fill:296")
	for id: String in want:
		var s: Dictionary = want[id]
		if not _people.has_person(id):
			_people.person(id, _looks(lv, s), r.at(s["pos"]), float(s["yaw"]), &"idle_look")
		seats[id] = s
	zzt = LoadTrace.zz(zzt, "council_hall.gd fill:301")
	var sitting := want.values().any(func(s: Dictionary) -> bool: return s["place"] == "speaker")
	zzt = LoadTrace.zz(zzt, "council_hall.gd fill:302")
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
	var zzt := Time.get_ticks_usec()
	if _people == null or not is_instance_valid(_people) or seats.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "council_hall.gd _move:318")
	var r := room(_lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd _move:319")
	if r == null:
		return
	zzt = LoadTrace.zz(zzt, "council_hall.gd _move:321")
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
	var zzt := Time.get_ticks_usec()
	return _card != null and is_instance_valid(_card) and _card.is_open()


func _present(lv: Node, spec: Dictionary, notice := "") -> void:
	var zzt := Time.get_ticks_usec()
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "CouncilHallCard"
		lv.add_child(_card)
		_card.choice_selected.connect(func(id: String) -> void: choose(_lv, id))
		_card.dismissed.connect(func() -> void:
			if _lv != null and _lv.has_method(&"sync_modal_input_state"):
				_lv.call(&"sync_modal_input_state", true))
	zzt = LoadTrace.zz(zzt, "council_hall.gd _present:356")
	_card.bind(lv.get(&"hud_orchestrator"), int(lv.get(&"local_slot")))
	zzt = LoadTrace.zz(zzt, "council_hall.gd _present:357")
	(spec["choices"] as Array).append({"id": "leave", "text": W("leave"), "enabled": true})
	zzt = LoadTrace.zz(zzt, "council_hall.gd _present:358")
	spec.merge({"show_hints": true, "realm_material": "manuscript", "notice": {"title": "", "text": notice} if notice != "" else {}})
	zzt = LoadTrace.zz(zzt, "council_hall.gd _present:359")
	last_card = spec
	zzt = LoadTrace.zz(zzt, "council_hall.gd _present:360")
	last_text = String(spec["body"])
	zzt = LoadTrace.zz(zzt, "council_hall.gd _present:361")
	_card.present(spec)
	zzt = LoadTrace.zz(zzt, "council_hall.gd _present:362")
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func ask_keeper(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var c := council(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd ask_keeper:368")
	var ms := _motions(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd ask_keeper:369")
	var item := c.next_item()
	zzt = LoadTrace.zz(zzt, "council_hall.gd ask_keeper:370")
	var kind := String(ms[0]["motion_kind"]) if not ms.is_empty() else item
	zzt = LoadTrace.zz(zzt, "council_hall.gd ask_keeper:371")
	var facts: Array = []
	zzt = LoadTrace.zz(zzt, "council_hall.gd ask_keeper:372")
	var body := W("keeper_sitting") if state_of(lv) == "sitting" else W("keeper_body" if kind != "" else "keeper_nothing", {"when": c.sits_when()})
	zzt = LoadTrace.zz(zzt, "council_hall.gd ask_keeper:373")
	if ms.is_empty() and item != "":
		body += " " + W("keeper_waits")
		facts.append({"k": W("fact_table"), "v": _title(item)})
	zzt = LoadTrace.zz(zzt, "council_hall.gd ask_keeper:376")
	for m: Dictionary in ms:
		facts.append({"k": W("fact_table"), "v": String(m["title"])})
	zzt = LoadTrace.zz(zzt, "council_hall.gd ask_keeper:378")
	if kind != "":
		facts.append({"k": W("fact_does"), "v": c.motion_summary(kind)})
	zzt = LoadTrace.zz(zzt, "council_hall.gd ask_keeper:380")
	for o: Dictionary in c.last_outcomes():
		facts.append({"k": W("fact_last"), "v": W("last_v", {"title": o["title"], "verdict": ValleyCouncil.word("verdict_passed" if bool(o["passed"]) else "verdict_failed"),
			"ayes": o["ayes"], "nays": o["nays"]})})
	zzt = LoadTrace.zz(zzt, "council_hall.gd ask_keeper:383")
	_present(lv, {"title": W("keeper_title"), "subtitle": W("keeper_sub"), "body": body, "facts": facts,
		"choices": [{"id": "business", "text": W("business"), "hint": W("business_hint"), "enabled": true}]})


static func _title(kind: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((FactionLedger.MOTION_CATALOG.get(kind, {}) as Dictionary).get("title", kind))


static func names(rows: Array) -> String:
	var zzt := Time.get_ticks_usec()
	return ", ".join(PackedStringArray(rows.map(func(b: Variant) -> String: return String((b as Dictionary)["name"]) if b is Dictionary else String(b)))) if not rows.is_empty() else W("nobody")


func _sides(lv: Node, m: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var c := council(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd _sides:397")
	var v := c.standing_vote(c.town_faction(), String(m["motion_id"]))
	zzt = LoadTrace.zz(zzt, "council_hall.gd _sides:398")
	for sd: String in SIDE:
		for b: Dictionary in v[sd]:
			b["name"] = ValleyCouncil.voter_name(str(b["id"]), String(b["name"]), int(lv.get(&"local_slot")))
	zzt = LoadTrace.zz(zzt, "council_hall.gd _sides:401")
	var facts: Array = [{"k": W("fact_for", {"n": v["ayes"]}), "v": names(v["aye"])}, {"k": W("fact_against", {"n": v["nays"]}), "v": names(v["nay"])}]
	zzt = LoadTrace.zz(zzt, "council_hall.gd _sides:402")
	if not (v["abstain"] as Array).is_empty():
		facts.append({"k": W("fact_open", {"n": (v["abstain"] as Array).size()}), "v": names(v["abstain"])})
	zzt = LoadTrace.zz(zzt, "council_hall.gd _sides:404")
	var mine := c.spoken_side(int(lv.get(&"local_slot")), String(m["motion_id"]))
	zzt = LoadTrace.zz(zzt, "council_hall.gd _sides:405")
	if mine != "":
		facts.append({"k": W("fact_you"), "v": W("you_for" if mine == "aye" else "you_against")})
	zzt = LoadTrace.zz(zzt, "council_hall.gd _sides:407")
	return facts


## The listening place: what is being decided, who is for it and who against, and one of them speaking.
func listen(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	if state_of(lv) != "sitting":
		result(lv)
		return
	zzt = LoadTrace.zz(zzt, "council_hall.gd listen:415")
	var c := council(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd listen:416")
	c.open_sitting()
	zzt = LoadTrace.zz(zzt, "council_hall.gd listen:417")
	var m := _motion_now(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd listen:418")
	if m.is_empty():
		_present(lv, {"title": W("keeper_title"), "subtitle": "", "body": W("keeper_nothing", {"when": c.sits_when()}), "facts": [], "choices": []})
		return
	zzt = LoadTrace.zz(zzt, "council_hall.gd listen:421")
	var facts := _sides(lv, m)
	zzt = LoadTrace.zz(zzt, "council_hall.gd listen:422")
	facts.append({"k": W("fact_does"), "v": c.motion_summary(String(m["motion_kind"]))})
	zzt = LoadTrace.zz(zzt, "council_hall.gd listen:423")
	var choices: Array = [{"id": "hear", "text": W("hear_next"), "enabled": true}, {"id": "stay", "text": W("stay"), "hint": W("stay_hint"), "enabled": true}]
	zzt = LoadTrace.zz(zzt, "council_hall.gd listen:424")
	var ms := _motions(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd listen:425")
	if ms.size() > 1:
		choices.append({"id": "other", "text": W("other_motion", {"title": ms[posmod(_motion + 1, ms.size())]["title"]}), "enabled": true})
	zzt = LoadTrace.zz(zzt, "council_hall.gd listen:427")
	_present(lv, {"title": String(m["title"]), "subtitle": W("listen_sub", {"who": c.sponsor_of(m, int(lv.get(&"local_slot")))}),
		"body": _speech(c, m), "facts": facts, "choices": choices})


## The words of the speaker whose turn it is: by his side, and no two of one side with the same line.
func _speech(c: ValleyCouncil, m: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var bs: Array = c.ledger().council_ballots(c.town_faction(), String(m["motion_id"]))["ballots"]
	zzt = LoadTrace.zz(zzt, "council_hall.gd _speech:434")
	if bs.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "council_hall.gd _speech:436")
	var i := posmod(_said, bs.size())
	zzt = LoadTrace.zz(zzt, "council_hall.gd _speech:437")
	var mind := String(bs[i]["vote"])
	zzt = LoadTrace.zz(zzt, "council_hall.gd _speech:438")
	var lines: Array = ((cfg().get("speakers", {}) as Dictionary).get(String(m["motion_kind"]), {}) as Dictionary).get(mind, [])
	zzt = LoadTrace.zz(zzt, "council_hall.gd _speech:439")
	var before := bs.slice(0, i).filter(func(b: Dictionary) -> bool: return String(b["vote"]) == mind).size()
	zzt = LoadTrace.zz(zzt, "council_hall.gd _speech:440")
	return W("says_" + mind, {"name": bs[i]["name"], "line": lines[before % lines.size()] if not lines.is_empty() else ""})


## The step in: a word for or against, once a motion, whom it would win said on the button; a seated member's ballot.
func floor_card(lv: Node, notice := "") -> void:
	var zzt := Time.get_ticks_usec()
	var c := council(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd floor_card:446")
	var m := _motion_now(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd floor_card:447")
	if m.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "council_hall.gd floor_card:449")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "council_hall.gd floor_card:450")
	var mid := String(m["motion_id"])
	zzt = LoadTrace.zz(zzt, "council_hall.gd floor_card:451")
	var fid := c.town_faction()
	zzt = LoadTrace.zz(zzt, "council_hall.gd floor_card:452")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "council_hall.gd floor_card:453")
	var spoken := c.has_spoken(slot, mid)
	zzt = LoadTrace.zz(zzt, "council_hall.gd floor_card:454")
	if not spoken:
		for side: String in ["aye", "nay"]:
			var won := c.would_win(slot, mid, side)
			choices.append({"id": "speak:" + side, "text": W("speak_for" if side == "aye" else "speak_against"), "enabled": true,
				"hint": W("speak_wins", {"names": names(won)}) if not won.is_empty() else W("speak_wins_none")})
	zzt = LoadTrace.zz(zzt, "council_hall.gd floor_card:459")
	if c.home(slot) == fid and c.ledger().has_ballot(slot, fid) and not (m.get("player_votes", {}) as Dictionary).has(str(slot)):
		for side: String in ["aye", "nay"]:
			choices.append({"id": "ballot:" + side, "text": W("ballot_" + side), "hint": W("ballot_hint"), "enabled": true})
	zzt = LoadTrace.zz(zzt, "council_hall.gd floor_card:462")
	_present(lv, {"title": W("speak_title"), "subtitle": String(m["title"]), "body": W("speak_done") if spoken else W("speak_body", {"title": m["title"]}),
		"facts": _sides(lv, m), "choices": choices}, notice)


## What was decided, said by the head of the council, and what the player's word did.
func result(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var c := council(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd result:469")
	var outs := c.last_outcomes() if c.sits_in_days() != 1 else []
	zzt = LoadTrace.zz(zzt, "council_hall.gd result:470")
	if outs.is_empty() or int(outs[0]["day"]) != c.today():
		_present(lv, {"title": W("keeper_title"), "subtitle": "", "body": W("result_none"), "facts": [], "choices": []})
		return
	zzt = LoadTrace.zz(zzt, "council_hall.gd result:473")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "council_hall.gd result:474")
	var chair := String((_councillors(lv)[0] as Dictionary)["name"]) if not _councillors(lv).is_empty() else W("keeper_title")
	zzt = LoadTrace.zz(zzt, "council_hall.gd result:475")
	var body := PackedStringArray()
	zzt = LoadTrace.zz(zzt, "council_hall.gd result:476")
	var facts: Array = []
	zzt = LoadTrace.zz(zzt, "council_hall.gd result:477")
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
	zzt = LoadTrace.zz(zzt, "council_hall.gd result:489")
	var last: Dictionary = outs[-1]
	zzt = LoadTrace.zz(zzt, "council_hall.gd result:490")
	var tie := int(last["ayes"]) == int(last["nays"])
	zzt = LoadTrace.zz(zzt, "council_hall.gd result:491")
	_present(lv, {"title": W("result_tie" if tie else ("result_aye" if bool(last["passed"]) else "result_nay"), {"ayes": last["ayes"], "nays": last["nays"]}),
		"subtitle": String(last["title"]) if outs.size() == 1 else "", "body": "\n".join(body), "facts": facts, "choices": []})


func choose(lv: Node, id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var c := council(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd choose:497")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "council_hall.gd choose:498")
	var m := _motion_now(lv)
	zzt = LoadTrace.zz(zzt, "council_hall.gd choose:499")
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

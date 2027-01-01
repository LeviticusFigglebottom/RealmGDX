class_name ValleyWaysDown
extends RefCounted
## Cloud PR: the ValleyLife provider "ways_down". In a land thick with old places the player meets people who live by them
## (WaysDown says who and how far each has come; data/themes/<theme>/quests/ways_down.json):
##   the board   their notices, first among the town's own (ValleyQuestBoard); taken off it, the journal says who to hear out
##   the town    each stands where the notice says; E opens their card; a job taken on puts the door on the map and in the
##               goal line, and the compass points to it
##   below       in the barrow E takes up the lamp, or reads the stone (BarrowEnd's own); the Sunken Vault counts when he is
##               home from it (VaultJourney.come_home)
##   the end     a choice before the one who asked; pay, the realm's regard, the board proclaims it, and for two weeks the
##               townsfolk speak of it: three of them on the first days, then one a day
##   without him who has not gone by the noon she named finds that she went herself; what comes of an end comes a day later
##               (WaysDown.overdue): on the screen, in the journal, on the board
##   folk        the others the work concerns: by the door on the way in, and in the town afterwards; E, and an answer
##   the talk    "Are there old places under these hills?" (TownWorld `deep` 2 and more): one way down from each person, with the
##               way there; it goes on the map
## Nothing of this is met where the world's rules make old places no more than usual. Per player slot (lv.local_slot);
## no RNG of its own.

const NAME := "ways_down"
const REACH_M := 2.6
const POLL_S := 1.0
const ASK := "below:ask"
const ASK_DEEP := 2
const HOME_M := 300.0             # so near the map's middle one is in Belorgard, whose own old places are told of in its own words ("on the south road")
const TOLD_N := 3

static var planted_middle := false      # a test's fault: the old order, by the distance from the map's middle
const LAMP_REACH_M := 2.2
const LAMP_META := &"ways_down_lamp"
const SEEN_N := 2
const SEEN_WAY_M := 21.0           # less than a body's leash by the way it goes (DungeonBestiary.LEASH_M): further off it gives up at once
const LAMP_ALONG := 0.4            # how far along the way from the stair to the hero's room the lamp stands

var last_text := ""                # the last words a card or the dark told him (tests read it)
var seen: Array[String] = []       # who saw the light he took up below (their ids, DungeonBestiary)
var _poll_t := 0.0
var _card: InteractionCardPresenter = null
var _lv_ref: WeakRef = null
var _job := ""                     # the open card's job
var _folk := ""                    # and which of its folk speaks ("" = the one who asked)
var _after := {}                   # {title, body}: what was answered, shown before the card goes
var _bodies: StandIns = null
var _told_marked := 0        # how many of the mouths he was told of are on his map
var _sig := ""
var _lamp: Node3D = null
var _goal := Vector3.INF
var _spot_cache: Dictionary = {}
var _spot_world_id := 0
var _spot_rev := -1                   # EarthLedger.ground_rev they were asked at
var _deep_sid := 0
var _deep_val := 0


static func of(lv: Node) -> ValleyWaysDown:
	return ValleyLife.of(lv).provider(NAME) as ValleyWaysDown if lv != null else null


static func _session(lv: Node) -> Object:
	return lv.get(&"session") as Object if lv != null else null


static func _slot(lv: Node) -> int:
	return int(lv.get(&"local_slot"))


# ------------------------------------------------------------------ the frame

func on_valley_tick(lv: Node, dt: float) -> void:
	_lv_ref = weakref(lv)
	_poll_t -= dt
	if _poll_t <= 0.0:
		_poll_t = POLL_S
		sync(lv)
	var hud: Variant = lv.get(&"hud")
	if _goal != Vector3.INF and hud is Object and is_instance_valid(hud):
		(hud as Object).set(&"goal_point", _goal)


## The journal, the map and the people as the record has them now.
func sync(lv: Node) -> void:
	var s := _session(lv)
	if WaysDown.state(s, _slot(lv)).is_empty():
		_goal = Vector3.INF
		return
	if not bool(lv.get(&"_in_dungeon")) and not AwayTown.is_away(lv) and not (_card != null and is_instance_valid(_card) and _card.is_open()):      # what comes, comes when he can hear of it
		for e: Dictionary in WaysDown.overdue(s, _slot(lv), TownWorld.deep_of(s)):
			last_text = String(e["toast"])
			WildEncounters._toast_to(lv, last_text, 7.0)
			_proclaim(s, String(e["job"]), String(e["told"]))
			ValleyTownSights._journal(s, _slot(lv), last_text, String(e["journal"]))
	WaysDown.write_journal(s, _slot(lv))
	_marks(lv)
	_stand(lv)


static func spot(lv: Node, id: String) -> Vector3:
	var a: Array = WaysDown.job(id)["at"]
	return StandIns.low_ground(lv.get(&"world"), Vector3(float(a[0]), 0.0, float(a[1])))


func _deep_of(s: Object) -> int:
	if s == null:
		return 0
	var sid := s.get_instance_id()
	if sid != _deep_sid:
		_deep_sid = sid
		_deep_val = TownWorld.deep_of(s)
	return _deep_val


func _spot_cached(lv: Node, id: String) -> Vector3:
	var w: Variant = lv.get(&"world")
	var wid := (w as Object).get_instance_id() if w is Object and is_instance_valid(w) else 0
	if wid != _spot_world_id or _spot_rev != EarthLedger.ground_rev:
		_spot_world_id = wid
		_spot_rev = EarthLedger.ground_rev
		_spot_cache.clear()
	if wid != 0 and _spot_cache.has(id):
		return _spot_cache[id] as Vector3
	var p := spot(lv, id)
	if wid != 0:
		_spot_cache[id] = p
	return p


## Who stands in the town now: [{id, pos}].
func spots(lv: Node) -> Array:
	var s := _session(lv)
	if s == null or AwayTown.is_away(lv):
		return []
	var deep := _deep_of(s)
	var out: Array = []
	for id: String in WaysDown.out(s, _slot(lv), deep):
		out.append({"id": id, "pos": _spot_cached(lv, id)})
	return out


## The others who stand about because of a job now: [{id, folk, pos, row}]. By a door they stand at its mouth, `door` metres
## aside and out.
func folk(lv: Node) -> Array:
	var s := _session(lv)
	if s == null or AwayTown.is_away(lv):
		return []
	var out: Array = []
	var w: Object = lv.get(&"world")
	for f: Dictionary in WaysDown.folk(s, _slot(lv), WildEncounters.hour_of(lv)):
		var at := Vector3.ZERO
		if (f["row"] as Dictionary).has("door"):
			var way: Vector3 = (w as ValleyWorld).barrow_out()
			at = door_pos(lv, String(WaysDown.job(String(f["job"]))["door"])) + way.cross(Vector3.UP) * float(f["row"]["door"][0]) + way * float(f["row"]["door"][1])
		else:
			at = Vector3(float(f["row"]["at"][0]), 0.0, float(f["row"]["at"][1]))
		out.append({"id": String(f["job"]), "folk": String(f["id"]), "pos": StandIns.low_ground(w, at), "row": f["row"]})
	return out


## Where a door is above ground: the barrow's arch, or the signpost that shows the Vault's road.
static func door_pos(lv: Node, id: String) -> Vector3:
	var known := String(WaysDown.door(id).get("spot", ""))      # a place the walked world knows by name
	if known != "":
		return lv.get(&"world").get(StringName(known))
	return Vector3(RealmTravelWaypost3D.VALLEY_POST_XZ.x, 0.0, RealmTravelWaypost3D.VALLEY_POST_XZ.y)


## ValleyRumours hook: the town's post has been read. He who knows of a way down that is reached by road (a door without a
## `spot` in the valley) gets the travel page with it, as the notice and the map promised him.
static func at_the_post(lv: Node, at: Vector3) -> bool:
	var s := _session(lv)
	var slot := _slot(lv)
	var post := RealmTravelWaypost3D.VALLEY_POST_XZ
	var st := WaysDown.state(s, slot)
	if st.is_empty() or AwayTown.is_away(lv) or Vector2(at.x, at.z).distance_to(post) > REACH_M:
		return false
	var doors: Array = (st["known"] as Array).duplicate()
	for j: Dictionary in WaysDown.jobs():
		if WaysDown.job_state(s, slot, String(j["id"])) == "taken":
			doors.append(String(j["door"]))
	if not doors.any(func(d: String) -> bool: return not WaysDown.door(d).is_empty() and String(WaysDown.door(d).get("spot", "")) == ""):
		return false
	var n := lv.get_parent()
	while n != null and not n.has_method(&"open_realm_travel"):
		n = n.get_parent()
	if n == null:
		return false
	n.call_deferred(&"open_realm_travel", slot)
	return true


func _marks(lv: Node) -> void:
	var s := _session(lv)
	var slot := _slot(lv)
	var mk := MapKnowledge.of(s)
	var tick := int(s.get(&"chronicle").call(&"get_tick"))
	var hud: Variant = lv.get(&"hud")
	var goal := String((hud as Object).call(&"goal_text")) if hud is Object and is_instance_valid(hud) else ""
	var point := Vector3.INF
	var st := WaysDown.state(s, slot)
	for j: Dictionary in WaysDown.jobs():
		var id := String(j["id"])
		var state := WaysDown.job_state(s, slot, id)
		var mid := WaysDown.quest_id(id)
		if not (state in ["heard", "taken", "found"]):
			if not mk.mark_of(slot, mid).is_empty() and String(mk.mark_of(slot, mid).get("state", "")) != "faded":
				mk.confirm(slot, mid, "faded", "", tick)
			continue
		var at := door_pos(lv, String(j["door"])) if state == "taken" else spot(lv, id)
		_mark(mk, slot, mid, at, WaysDown.word({"heard": "pin_hear", "taken": "pin_go", "found": "pin_back"}[state], WaysDown.args_of(s, id)), tick)
		if goal != "" and goal.begins_with(String(j["title"])):
			point = at
	for d: String in st["known"]:
		if not WaysDown.door(d).is_empty():
			_mark(mk, slot, "below_door:" + d, door_pos(lv, d), WaysDown.word("pin_door", {"place": String(WaysDown.door(d)["place"])}), tick)
	var told := (st["known"] as Array).filter(func(d: String) -> bool: return d.begins_with("site:"))
	if not told.is_empty() and told.size() != _told_marked:      # (the region's own mouths: they were told of and never on his map)
		_told_marked = told.size()
		for e: Dictionary in SettlementEntrances.entrances_of(lv):
			if told.has("site:" + String(e["id"])):
				_mark(mk, slot, "below_door:site:" + String(e["id"]), Vector3((e["mouth"] as Vector2).x, 0.0, (e["mouth"] as Vector2).y), WaysDown.word("pin_door", {"place": SettlementEntrances.place_name(lv, e)}), tick)
	if point == Vector3.INF and _goal != Vector3.INF and hud is Object and is_instance_valid(hud) and (hud as Object).get(&"goal_point") == _goal:
		(hud as Object).set(&"goal_point", Vector3.INF)
	_goal = point


static func _mark(mk: MapKnowledge, slot: int, id: String, at: Vector3, words: String, tick: int) -> void:
	var m := mk.mark_of(slot, id)
	if m.is_empty() or String(m.get("words", "")) != words or String(m.get("state", "")) == "faded" or (m.get("pos", []) as Array) != [roundi(at.x), roundi(at.z)]:
		mk.mark(slot, {"id": id, "kind": "story", "pos": at, "words": words, "source": NAME, "state": "known", "tick": tick})


func _stand(lv: Node) -> void:
	if not StandIns.shown():
		return
	var sp := spots(lv) + folk(lv)
	var sig := str(sp)
	if sig == _sig:
		return
	_sig = sig
	if _bodies != null and is_instance_valid(_bodies):
		_bodies.queue_free()
	_bodies = StandIns.make(lv, "WaysDownPeople")
	for p: Dictionary in sp:
		var j: Dictionary = p.get("row", WaysDown.job(String(p["id"])))
		var look := {}
		for k: String in (j["look"] as Dictionary):
			look[StringName(k)] = StringName(String(j["look"][k]))
		_bodies.person(String(p["id"]) + String(p.get("folk", "")), look, p["pos"], StandIns.yaw_to(p["pos"], Vector3(0.0, 0.0, -2.5)), &"idle_look", StringName(String(j.get("holds", ""))))


# ------------------------------------------------------------------ the interact key above ground

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var s := _session(lv)
	if s == null or AwayTown.is_away(lv):
		return []
	var slot := _slot(lv)
	if WaysDown.state(s, slot).is_empty() and _deep_of(s) < ASK_DEEP:
		return []
	var out: Array = []
	var lim2 := (REACH_M * 3.0) * (REACH_M * 3.0)
	var px := pos.x
	var py := pos.y
	var pz := pos.z
	for p: Dictionary in spots(lv) + folk(lv):
		var at: Vector3 = p["pos"]
		var dx := at.x - px
		var dz := at.z - pz
		if dx * dx + dz * dz <= lim2:
			out.append({"id": "ways_down:" + String(p["id"]) + (":" + String(p["folk"]) if p.has("folk") else ""), "job": String(p["id"]), "folk": String(p.get("folk", "")), "pos": Vector3(at.x, py, at.z), "reach": REACH_M, "fixed": true})
	return out


func interact_prompt(lv: Node, t: Dictionary) -> String:
	if String(t.get("folk", "")) != "":
		return WaysDown.say(_session(lv), String(t["job"]), String(WaysDown.folk_row(String(t["job"]), String(t["folk"])).get("prompt", "")))
	return WaysDown.word("prompt", WaysDown.args_of(_session(lv), String(t.get("job", ""))))


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	_lv_ref = weakref(lv)
	_job = String(t.get("job", ""))
	_folk = String(t.get("folk", ""))
	_after = {}
	if WaysDown.job(_job).is_empty():
		return false
	_present(lv)
	return true


# ------------------------------------------------------------------ the card

func card_spec(lv: Node) -> Dictionary:
	var s := _session(lv)
	var slot := _slot(lv)
	var j := WaysDown.job(_job)
	if _folk != "":
		return _folk_spec(s, slot)
	var a := WaysDown.args_of(s, _job, slot)
	var state := WaysDown.job_state(s, slot, _job)
	var close := {"id": "close", "text": WaysDown.word("leave" if not _after.is_empty() or state == "taken" else "later"), "hint": "", "enabled": true}
	var out := {"subtitle": String(j["title"]), "show_hints": true, "realm_material": "manuscript"}
	if not _after.is_empty():
		return out.merged({"title": String(_after["title"]), "body": String(_after["body"]), "choices": [close]})
	var facts := [{"k": WaysDown.word("fact_who"), "v": String(a["who"])}, {"k": WaysDown.word("fact_place"), "v": String(a["place"])},
		{"k": WaysDown.word("fact_way"), "v": String(WaysDown.door(String(j["door"]))["way"])}, {"k": WaysDown.word("fact_pay"), "v": VoiceWords.money(int(a["pay"]))}]
	var part: Dictionary = j["back"] if state == "found" else j["start"]
	var choices: Array = []
	if state != "taken":
		for c: Dictionary in (WaysDown.back_choices(s, slot, _job) if state == "found" else part["choices"]):
			choices.append({"id": String(c["id"]), "text": String(c["text"]), "hint": WaysDown.say(s, _job, String(c.get("hint", "")), slot), "enabled": true})
	choices.append(close)
	return out.merged({"title": String(part["title"]), "body": WaysDown.say(s, _job, String(part["body"])) if state != "taken" else WaysDown.objective(s, slot, _job),
		"facts": facts, "choices": choices})


func _folk_spec(s: Object, slot: int) -> Dictionary:
	var out := {"title": WaysDown.say(s, _job, String(WaysDown.folk_row(_job, _folk)["title"])), "subtitle": String(WaysDown.job(_job)["title"]), "show_hints": true, "realm_material": "manuscript"}
	var choices: Array = []
	if _after.is_empty():
		for c: Dictionary in WaysDown.folk_choices(s, slot, _job, _folk):
			choices.append({"id": String(c["id"]), "text": String(c["text"]), "hint": WaysDown.say(s, _job, String(c["hint"])), "enabled": true})
	choices.append({"id": "close", "text": WaysDown.word("later" if not choices.is_empty() else "leave"), "hint": "", "enabled": true})
	return out.merged({"body": String(_after["body"]) if not _after.is_empty() else WaysDown.folk_body(s, slot, _job, _folk), "choices": choices})


func _present(lv: Node) -> void:
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "WaysDownCard"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice)
		_card.dismissed.connect(_on_dismissed)
	_card.bind(lv.get(&"hud_orchestrator"), _slot(lv))
	_card.present(card_spec(lv))
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func _on_dismissed() -> void:
	_after = {}


func _on_choice(id: String) -> void:
	var lv: Node = _lv_ref.get_ref() as Node if _lv_ref != null else null
	if lv != null:
		choose(lv, id)


## One choice of the card for the local slot.
func choose(lv: Node, id: String) -> Dictionary:
	var s := _session(lv)
	var slot := _slot(lv)
	if id == "close":
		_after = {}
		_card.dismiss()
		if lv.has_method(&"sync_modal_input_state"):
			lv.call(&"sync_modal_input_state", false)
		return {"ok": true}
	if _folk != "":
		var said := WaysDown.folk_answer(s, slot, _job, _folk, id)
		if bool(said["ok"]):
			last_text = String(said["text"])
			_after = {"title": "", "body": last_text}
			if String(said["journal"]) != "":
				ValleyTownSights._journal(s, slot, WaysDown.say(s, _job, String(WaysDown.folk_row(_job, _folk)["title"])), String(said["journal"]))
			_present(lv)
		return said
	var back := WaysDown.job_state(s, slot, _job) == "found"
	var r := WaysDown.settle(s, slot, _job, id) if back else WaysDown.answer(s, slot, _job, id)
	if not bool(r.get("ok", false)):
		return r
	last_text = String(r["text"])
	if back:
		var mn := ValleyManor.of(s)
		if mn != null:
			mn.purse_move(slot, int(r["pay"]))
		if float(r["standing"]) > 0.0:
			WildEncounters.new()._standing(s, slot, "civic_service", float(r["standing"]))
		_proclaim(s, _job, String(r["told"]))
	_after = {"title": String((WaysDown.job(_job)["back" if back else "start"] as Dictionary)["title"]), "body": last_text}
	sync(lv)
	_present(lv)
	if back and lv.has_method(&"request_valley_autosave"):
		lv.call(&"request_valley_autosave", AutosaveManager.TRIGGER_DEED_MAJOR, String(WaysDown.job(_job)["title"]), false)
	return r


func _proclaim(s: Object, id: String, text: String) -> void:
	var bd: Variant = s.get(&"quest_board")
	if not (bd is ValleyQuestBoard):
		return
	var tick := int(s.get(&"chronicle").call(&"get_tick"))
	var procs: Array = (bd as ValleyQuestBoard).proclamations
	procs.push_front({"quest_id": WaysDown.quest_id(id), "kind": "below", "source": NAME, "title": String(WaysDown.job(id)["title"]), "text": text, "tick": tick,
		"date": ChronicleFormat.format_calendar_tick(tick), "settlement_id": int(s.get(&"active_settlement_id"))})
	if procs.size() > ValleyQuestBoard.MAX_PROCLAMATIONS:
		procs.resize(ValleyQuestBoard.MAX_PROCLAMATIONS)


# ------------------------------------------------------------------ below (LivingValley asks these two in the barrow)

## Where the lamp stands: on the way from the stair to the hero's room, on ground a man can stand on.
static func lamp_pos(world: ValleyWorld) -> Vector3:
	var built: Dictionary = world.dungeon_built
	var b := world.dungeon_bestiary
	if built.is_empty() or b == null or b.paths == null:
		return Vector3.INF
	if world.has_meta(LAMP_META) and is_same((world.get_meta(LAMP_META) as Array)[0], b.paths):      # asked every frame for the prompt; the ways do not move
		return (world.get_meta(LAMP_META) as Array)[1]
	var at := _lamp_on_the_way(world, built, b)
	world.set_meta(LAMP_META, [b.paths, at])
	return at


static func _lamp_on_the_way(world: ValleyWorld, built: Dictionary, b: DungeonBestiary) -> Vector3:
	var pts := b.paths.way(Vector3(built["entrance_pos"] as Vector3i), Vector3(built["hero_room_pos"] as Vector3i))
	if pts.size() < 2:
		return Vector3.INF
	var want := DungeonPaths.length_of(pts) * LAMP_ALONG
	for i in range(1, pts.size()):
		want -= pts[i - 1].distance_to(pts[i])
		if want <= 0.0:
			return world.dungeon_world_pos(pts[i] + Vector3(0.5, 0.0, 0.5))
	return Vector3.INF


## The prompt in the barrow when the lamp is in reach ("" otherwise: the barrow's own words stand). Being here is being here.
static func below_prompt(lv: LivingValley) -> String:
	var self_w := of(lv)
	var s := _session(lv)
	TownSights.went_below(s, _slot(lv))          # his knot on the rail (nothing of ValleyLife ticks down here)
	if self_w == null or WaysDown.state(s, _slot(lv)).is_empty() or lv.site_dungeon_slot_here() >= 0:
		return ""
	var here := String(WaysDown.job("lamp")["door"])
	if not (WaysDown.state(s, _slot(lv))["been"] as Dictionary).has(here):
		WaysDown.been(s, _slot(lv), here)
	if WaysDown.job_state(s, _slot(lv), "lamp") != "taken":
		self_w._show_lamp(lv, false)
		return ""
	self_w._show_lamp(lv, true)
	return String((WaysDown.job("lamp")["below"] as Dictionary)["prompt"]) if lamp_pos(lv.world).distance_to(lv.player_actor.global_position) <= LAMP_REACH_M else ""


static var planted_only_out := false      # tests: as it was, below the mark is the way out whatever he came for


## Where job `id` leads him now: to whoever asks or waits, to the door, and in the barrow to the thing he came for. Vector3.INF
## when it leads nowhere.
static func goal_of(lv: Node, id: String) -> Vector3:
	var state := WaysDown.job_state(_session(lv), _slot(lv), id)
	if state in ["heard", "found"]:
		return spot(lv, id)
	if state != "taken":
		return Vector3.INF
	var w := lv.get(&"world") as ValleyWorld
	var hero: Variant = lv.get(&"player_actor")
	var door := String(WaysDown.job(id)["door"])
	if not planted_only_out and door_pos(lv, door) == w.barrow_pos and is_instance_valid(hero) and ValleyWorld.dungeon_slot_at((hero as Node3D).global_position) == 0:
		match String(WaysDown.job(id)["goal"]):
			"lamp":
				return lamp_pos(w)
			"stone":
				return w.barrow_end.stone_at if w.barrow_end != null else Vector3.INF
	return door_pos(lv, door)


## True when the key took up the lamp. The stone and the chest stay the barrow's own: that he stood there is remembered.
static func below_use(lv: LivingValley) -> bool:
	var s := _session(lv)
	var slot := _slot(lv)
	if below_prompt(lv) != "":
		var self_w := of(lv)
		self_w.last_text = WaysDown.take_up(s, slot, "lamp")
		self_w.seen = seen_by(lv, slot)
		if not self_w.seen.is_empty():
			self_w.last_text += " " + WaysDown.say(s, "lamp", String((WaysDown.job("lamp")["below"] as Dictionary).get("seen", "")))
		self_w._show_lamp(lv, false)
		WaysDown.write_journal(s, slot)
		lv.hud.show_toast(self_w.last_text, 9.0)
		return true
	if not WaysDown.state(s, slot).is_empty() and lv.world.barrow_end != null and lv.site_dungeon_slot_here() < 0 and lv.world.barrow_end.use_at(lv.player_actor.global_position) in ["stone", "chest"]:
		WaysDown.been(s, slot, "stone")
		WaysDown.write_journal(s, slot)
	return false


## Who takes up a light down there is seen by it: the nearest who live in the rooms about (never the lord of the place or his
## leaders, who keep to their halls), SEEN_N at most and no further off than SEEN_WAY_M by the way they must go, come for him.
## Their ids ([] = nobody was near).
static func seen_by(lv: LivingValley, slot: int) -> Array[String]:
	var out: Array[String] = []
	var b: DungeonBestiary = lv.world.dungeon_bestiary
	if b == null or b.paths == null:
		return out
	var at := b.world_to_cell(lv.player_actor.global_position)
	var near: Array = []
	for rec: Dictionary in b.occupants:
		if not bool(rec.alive) or bool(rec.get("dormant", false)) or bool(rec.get("lurk", false)) or bool(rec.get("leads", false)) or rec.has("db_boss") or rec.has("post") \
				or (rec.cell as Vector3).distance_to(at) * DungeonBestiary.S > SEEN_WAY_M:
			continue
		var way := b.paths.way(rec.cell, at)
		if not way.is_empty() and way[-1].distance_to(at) * DungeonBestiary.S < 2.0 and DungeonPaths.length_of(way) * DungeonBestiary.S <= SEEN_WAY_M:
			near.append([DungeonPaths.length_of(way), String(rec.id), rec])
	near.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0] if x[0] != y[0] else x[1] < y[1])
	for n: Array in near.slice(0, SEEN_N):
		(n[2] as Dictionary)["called_slot"] = slot
		out.append(String(n[1]))
	return out


func _show_lamp(lv: LivingValley, on: bool) -> void:
	if on == (_lamp != null and is_instance_valid(_lamp)):
		return
	if not on:
		_lamp.queue_free()
		_lamp = null
	elif StandIns.shown():
		var si := StandIns.make(lv, "BrassLamp")
		si.prop("lantern", lamp_pos(lv.world), 0.4)
		_lamp = si


# ------------------------------------------------------------------ the talk

## ValleyTalk._decorate hook: what the town says of what he brought up (once a day, as a talk opens), and the question.
static func talk_decorate(talk: Object, out: Dictionary, npc: int, opening: bool) -> Dictionary:
	var lv: Node = talk.get(&"host") as Node
	var s := _session(lv)
	if s == null or bool(out.get("closed", false)) or WaysDown.state(s, _slot(lv)).is_empty() or AwayTown.is_away(lv):
		return out
	if opening:
		var t := WaysDown.town_line(s, _slot(lv), npc)
		if t != "":
			var at := 0                                       # said first, straight after the greeting: it is what he is known for today
			for i in (out["lines"] as Array).size():
				if String((out["lines"][i] as Dictionary).get("kind", "")) == "greet":
					at = i + 1
			(out["lines"] as Array).insert(at, {"who": npc, "text": t, "kind": "town"})
	if TownWorld.deep_of(s) >= ASK_DEEP or not SettlementEntrances.entrances_of(lv).is_empty():      # (in a land with few of them there are mouths all the same)
		out["menu"] = _with_ask(out.get("menu", []), (WaysDown.state(s, _slot(lv))["known"] as Array).size() > 0)
	return out


## InnEvening hook: at the inn it is spoken of as well, by whoever he greets there (the same count of voices a day).
static func inn_decorate(inn: Node, resp: Dictionary) -> Dictionary:
	var lv := ValleyStories._behind_the_door(inn)
	if lv == null or bool(resp.get("closed", false)) or AwayTown.is_away(lv) or not (resp.get("lines", []) as Array).any(func(l: Dictionary) -> bool: return String(l.get("kind", "")) == "greet"):
		return resp
	var npc := int(resp.get("npc", 0))
	var t := WaysDown.town_line(_session(lv), int(inn.get(&"local_slot")), npc)
	if t == "":
		return resp
	var out := resp.duplicate(true)
	(out["lines"] as Array).append({"who": npc, "text": t, "kind": "town"})
	return out


static func _with_ask(menu_in: Array, again: bool) -> Array:
	var menu := menu_in.duplicate()
	var at := menu.size()
	for i in menu.size():
		var id := String((menu[i] as Dictionary).get("id", ""))
		if id == ASK:
			return menu
		if id == "farewell":
			at = i
			break
	menu.insert(at, {"id": ASK, "label": WaysDown.word("ask_again" if again else "ask")})
	return menu


## The ways down that can be told of where he stands, nearest first: the region's own mouths, and before them the walked
## ones of Belorgard for whoever is there. (They were the nearest to the map's middle wherever he asked.)
static func doors_near(lv: Node) -> Array:
	var at := _stands(lv)
	var out: Array = (WaysDown.doc()["doors"] as Dictionary).keys()
	var ents := SettlementEntrances.entrances_of(lv).duplicate()
	if not planted_middle and not ents.is_empty() and (at.length() > HOME_M or TownWorld.deep_of(_session(lv)) < ASK_DEEP):
		out = []
	ents.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["mouth"] as Vector2).distance_squared_to(at) < (b["mouth"] as Vector2).distance_squared_to(at))
	for e: Dictionary in ents.slice(0, TOLD_N):
		out.append("site:" + String(e["id"]))
	return out


## Where the one who asks stands on the map (its middle when nobody does).
static func _stands(lv: Node) -> Vector2:
	var p: Variant = lv.get(&"player_actor") if lv != null else null
	if planted_middle or not (p is Node3D) or not is_instance_valid(p) or not (p as Node3D).is_inside_tree():
		return Vector2.ZERO
	return Vector2((p as Node3D).global_position.x, (p as Node3D).global_position.z)


## SettlementTalk._decorate hook: anybody grown, in any town of the country, can be asked as in Belorgard.
static func far_ask(lv: Node, resp: Dictionary) -> Dictionary:
	var s := _session(lv)
	if s == null or bool(resp.get("closed", false)) or WaysDown.state(s, _slot(lv)).is_empty() or SettlementEntrances.entrances_of(lv).is_empty():
		return resp
	resp["menu"] = _with_ask(resp.get("menu", []), doors_near(lv).any(func(d: String) -> bool: return (WaysDown.state(s, _slot(lv))["known"] as Array).has(d)))
	return resp


## SettlementTalk._scene_choice hook: the answer to it.
static func far_answer(lv: Node, npc: int, last: Dictionary) -> Dictionary:
	var out := last.duplicate(true)
	out["lines"] = [{"who": npc, "text": _tell_next(lv, npc), "kind": "topic"}]
	out["menu"] = _with_ask((out.get("menu", []) as Array).filter(func(r: Dictionary) -> bool: return String(r.get("id", "")) != ASK), true)
	out["outcome"] = "ways_down"
	return out


## The nearest way down he has not been told of, in this person's words: from then on it is on his map and in the Ledger.
static func _tell_next(lv: Node, npc: int) -> String:
	var s := _session(lv)
	var slot := _slot(lv)
	var known: Array = WaysDown.state(s, slot)["known"]
	var said := WaysDown.word("ask_none")
	for d: String in doors_near(lv):
		if known.has(d):
			continue
		said = _told(lv, d, npc)
		WaysDown.know(s, slot, d)
		DelveLive.heard_of_site(lv, d.trim_prefix("site:"))
		break
	of(lv).sync(lv)
	return said


## ValleyTalk._scene_choice hook: one way down he has not been told of, in this person's words. {} when it is not ours.
static func talk_choice(talk: Object, choice: String) -> Dictionary:
	if choice != ASK:
		return {}
	var lv: Node = talk.get(&"host") as Node
	var npc := int(talk.get(&"talking"))
	var pid := int(talk.call(&"_player_person"))
	var svc: Object = talk.call(&"_service")
	var said := _tell_next(lv, npc)
	var c: Dictionary = DialogueContext.build(talk.call(&"_store"), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
	return {"npc": npc, "player": pid, "speaker": talk.call(&"_giver_name", npc), "lines": [{"who": npc, "text": said, "kind": "topic"}],
		"menu": _with_ask(svc.call(&"_menu", pid, npc, c, sess), true), "closed": false, "outcome": "ways_down"}


static func _told(lv: Node, d: String, npc: int) -> String:
	if not d.begins_with("site:"):
		var pool: Array = WaysDown.door(d)["said"]
		return String(pool[posmod(npc, pool.size())])
	for e: Dictionary in SettlementEntrances.entrances_of(lv):
		if "site:" + String(e["id"]) == d:
			var pool: Array = WaysDown.doc()["site_said"]
			var m: Vector2 = e["mouth"]
			var way := (ValleyLife.of(lv).provider(ValleyRumours.PROVIDER) as ValleyRumours).mill.way_text(Vector3(_stands(lv).x, 0.0, _stands(lv).y), Vector3(m.x, 0.0, m.y), "")
			return WaysDown.begin_well(String(pool[posmod(npc, pool.size())]), {"place": SettlementEntrances.place_name(lv, e), "way": way.left(1).to_lower() + way.substr(1)})
	return WaysDown.word("ask_none")

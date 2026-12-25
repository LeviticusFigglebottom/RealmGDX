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
##               townsfolk speak of it, a line a day
##   the talk    "Are there old places under these hills?" (TownWorld `deep` 2 and more): one way down from each person, with the
##               way there; it goes on the map
## Nothing of this is met where the world's rules make old places no more than usual. Per player slot (lv.local_slot);
## no RNG of its own.

const NAME := "ways_down"
const REACH_M := 2.6
const POLL_S := 1.0
const ASK := "below:ask"
const ASK_DEEP := 2
const LAMP_REACH_M := 2.2
const LAMP_META := &"ways_down_lamp"
const LAMP_ALONG := 0.4            # how far along the way from the stair to the hero's room the lamp stands

var last_text := ""                # the last words a card or the dark told him (tests read it)
var _poll_t := 0.0
var _card: InteractionCardPresenter = null
var _lv_ref: WeakRef = null
var _job := ""                     # the open card's job
var _after := {}                   # {title, body}: what was answered, shown before the card goes
var _bodies: StandIns = null
var _sig := ""
var _lamp: Node3D = null
var _goal := Vector3.INF


static func of(lv: Node) -> ValleyWaysDown:
	var _qt := ValleyLife.QB()
	var _qr: ValleyWaysDown = of_q140(lv)
	ValleyLife.QE("valley_ways_down.of", _qt)
	return _qr


static func of_q140(lv: Node) -> ValleyWaysDown:
	return ValleyLife.of(lv).provider(NAME) as ValleyWaysDown if lv != null else null


static func _session(lv: Node) -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = _session_q140(lv)
	ValleyLife.QE("valley_ways_down._session", _qt)
	return _qr


static func _session_q140(lv: Node) -> Object:
	return lv.get(&"session") as Object if lv != null else null


static func _slot(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _slot_q140(lv)
	ValleyLife.QE("valley_ways_down._slot", _qt)
	return _qr


static func _slot_q140(lv: Node) -> int:
	return int(lv.get(&"local_slot"))


# ------------------------------------------------------------------ the frame

func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q140(lv, dt)
	ValleyLife.QE("valley_ways_down.on_valley_tick", _qt)


func on_valley_tick_q140(lv: Node, dt: float) -> void:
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
	var _qt := ValleyLife.QB()
	sync_q140(lv)
	ValleyLife.QE("valley_ways_down.sync", _qt)


func sync_q140(lv: Node) -> void:
	var s := _session(lv)
	if WaysDown.state(s, _slot(lv)).is_empty():
		_goal = Vector3.INF
		return
	WaysDown.write_journal(s, _slot(lv))
	_marks(lv)
	_stand(lv)


static func spot(lv: Node, id: String) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = spot_q140(lv, id)
	ValleyLife.QE("valley_ways_down.spot", _qt)
	return _qr


static func spot_q140(lv: Node, id: String) -> Vector3:
	var a: Array = WaysDown.job(id)["at"]
	return StandIns.low_ground(lv.get(&"world"), Vector3(float(a[0]), 0.0, float(a[1])))


## Who stands in the town now: [{id, pos}].
func spots(lv: Node) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = spots_q140(lv)
	ValleyLife.QE("valley_ways_down.spots", _qt)
	return _qr


func spots_q140(lv: Node) -> Array:
	var s := _session(lv)
	if s == null or AwayTown.is_away(lv):
		return []
	return Array(WaysDown.out(s, _slot(lv), TownWorld.deep_of(s))).map(func(id: String) -> Dictionary: return {"id": id, "pos": spot(lv, id)})


## Where a door is above ground: the barrow's arch, or the signpost that shows the Vault's road.
static func door_pos(lv: Node, id: String) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = door_pos_q140(lv, id)
	ValleyLife.QE("valley_ways_down.door_pos", _qt)
	return _qr


static func door_pos_q140(lv: Node, id: String) -> Vector3:
	var known := String(WaysDown.door(id).get("spot", ""))      # a place the walked world knows by name
	if known != "":
		return lv.get(&"world").get(StringName(known))
	return Vector3(RealmTravelWaypost3D.VALLEY_POST_XZ.x, 0.0, RealmTravelWaypost3D.VALLEY_POST_XZ.y)


## ValleyRumours hook: the town's post has been read. He who knows of a way down that is reached by road (a door without a
## `spot` in the valley) gets the travel page with it, as the notice and the map promised him.
static func at_the_post(lv: Node, at: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = at_the_post_q140(lv, at)
	ValleyLife.QE("valley_ways_down.at_the_post", _qt)
	return _qr


static func at_the_post_q140(lv: Node, at: Vector3) -> bool:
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
	var _qt := ValleyLife.QB()
	_marks_q140(lv)
	ValleyLife.QE("valley_ways_down._marks", _qt)


func _marks_q140(lv: Node) -> void:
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
	if point == Vector3.INF and _goal != Vector3.INF and hud is Object and is_instance_valid(hud) and (hud as Object).get(&"goal_point") == _goal:
		(hud as Object).set(&"goal_point", Vector3.INF)
	_goal = point


static func _mark(mk: MapKnowledge, slot: int, id: String, at: Vector3, words: String, tick: int) -> void:
	var _qt := ValleyLife.QB()
	_mark_q140(mk, slot, id, at, words, tick)
	ValleyLife.QE("valley_ways_down._mark", _qt)


static func _mark_q140(mk: MapKnowledge, slot: int, id: String, at: Vector3, words: String, tick: int) -> void:
	var m := mk.mark_of(slot, id)
	if m.is_empty() or String(m.get("words", "")) != words or String(m.get("state", "")) == "faded" or (m.get("pos", []) as Array) != [roundi(at.x), roundi(at.z)]:
		mk.mark(slot, {"id": id, "kind": "story", "pos": at, "words": words, "source": NAME, "state": "known", "tick": tick})


func _stand(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_stand_q140(lv)
	ValleyLife.QE("valley_ways_down._stand", _qt)


func _stand_q140(lv: Node) -> void:
	if not StandIns.shown():
		return
	var sp := spots(lv)
	var sig := str(sp)
	if sig == _sig:
		return
	_sig = sig
	if _bodies != null and is_instance_valid(_bodies):
		_bodies.queue_free()
	_bodies = StandIns.make(lv, "WaysDownPeople")
	for p: Dictionary in sp:
		var j := WaysDown.job(String(p["id"]))
		var look := {}
		for k: String in (j["look"] as Dictionary):
			look[StringName(k)] = StringName(String(j["look"][k]))
		_bodies.person(String(p["id"]), look, p["pos"], StandIns.yaw_to(p["pos"], Vector3(0.0, 0.0, -2.5)), &"idle_look", StringName(String(j.get("holds", ""))))


# ------------------------------------------------------------------ the interact key above ground

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q140(lv, pos, _fwd)
	ValleyLife.QE("valley_ways_down.interact_candidates", _qt)
	return _qr


func interact_candidates_q140(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var out: Array = []
	for p: Dictionary in spots(lv):
		var at: Vector3 = p["pos"]
		if Vector2(at.x - pos.x, at.z - pos.z).length() <= REACH_M * 3.0:
			out.append({"id": "ways_down:" + String(p["id"]), "job": String(p["id"]), "pos": Vector3(at.x, pos.y, at.z), "reach": REACH_M, "fixed": true})
	return out


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = interact_prompt_q140(lv, t)
	ValleyLife.QE("valley_ways_down.interact_prompt", _qt)
	return _qr


func interact_prompt_q140(lv: Node, t: Dictionary) -> String:
	return WaysDown.word("prompt", WaysDown.args_of(_session(lv), String(t.get("job", ""))))


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q140(lv, t)
	ValleyLife.QE("valley_ways_down.use_interact_target", _qt)
	return _qr


func use_interact_target_q140(lv: Node, t: Dictionary) -> bool:
	_lv_ref = weakref(lv)
	_job = String(t.get("job", ""))
	_after = {}
	if WaysDown.job(_job).is_empty():
		return false
	_present(lv)
	return true


# ------------------------------------------------------------------ the card

func card_spec(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = card_spec_q140(lv)
	ValleyLife.QE("valley_ways_down.card_spec", _qt)
	return _qr


func card_spec_q140(lv: Node) -> Dictionary:
	var s := _session(lv)
	var slot := _slot(lv)
	var j := WaysDown.job(_job)
	var a := WaysDown.args_of(s, _job)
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
		for c: Dictionary in part["choices"]:
			choices.append({"id": String(c["id"]), "text": String(c["text"]), "hint": WaysDown.say(s, _job, String(c.get("hint", ""))), "enabled": true})
	choices.append(close)
	return out.merged({"title": String(part["title"]), "body": WaysDown.say(s, _job, String(part["body"])) if state != "taken" else WaysDown.objective(s, slot, _job),
		"facts": facts, "choices": choices})


func _present(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_present_q140(lv)
	ValleyLife.QE("valley_ways_down._present", _qt)


func _present_q140(lv: Node) -> void:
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
	var _qt := ValleyLife.QB()
	_on_dismissed_q140()
	ValleyLife.QE("valley_ways_down._on_dismissed", _qt)


func _on_dismissed_q140() -> void:
	_after = {}


func _on_choice(id: String) -> void:
	var _qt := ValleyLife.QB()
	_on_choice_q140(id)
	ValleyLife.QE("valley_ways_down._on_choice", _qt)


func _on_choice_q140(id: String) -> void:
	var lv: Node = _lv_ref.get_ref() as Node if _lv_ref != null else null
	if lv != null:
		choose(lv, id)


## One choice of the card for the local slot.
func choose(lv: Node, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = choose_q140(lv, id)
	ValleyLife.QE("valley_ways_down.choose", _qt)
	return _qr


func choose_q140(lv: Node, id: String) -> Dictionary:
	var s := _session(lv)
	var slot := _slot(lv)
	if id == "close":
		_after = {}
		_card.dismiss()
		if lv.has_method(&"sync_modal_input_state"):
			lv.call(&"sync_modal_input_state", false)
		return {"ok": true}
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
		_proclaim(s, String(r["told"]))
	_after = {"title": String((WaysDown.job(_job)["back" if back else "start"] as Dictionary)["title"]), "body": last_text}
	sync(lv)
	_present(lv)
	if back and lv.has_method(&"request_valley_autosave"):
		lv.call(&"request_valley_autosave", AutosaveManager.TRIGGER_DEED_MAJOR, String(WaysDown.job(_job)["title"]), false)
	return r


func _proclaim(s: Object, text: String) -> void:
	var _qt := ValleyLife.QB()
	_proclaim_q140(s, text)
	ValleyLife.QE("valley_ways_down._proclaim", _qt)


func _proclaim_q140(s: Object, text: String) -> void:
	var bd: Variant = s.get(&"quest_board")
	if not (bd is ValleyQuestBoard):
		return
	var tick := int(s.get(&"chronicle").call(&"get_tick"))
	var procs: Array = (bd as ValleyQuestBoard).proclamations
	procs.push_front({"quest_id": WaysDown.quest_id(_job), "kind": "below", "source": NAME, "title": String(WaysDown.job(_job)["title"]), "text": text, "tick": tick,
		"date": ChronicleFormat.format_calendar_tick(tick), "settlement_id": int(s.get(&"active_settlement_id"))})
	if procs.size() > ValleyQuestBoard.MAX_PROCLAMATIONS:
		procs.resize(ValleyQuestBoard.MAX_PROCLAMATIONS)


# ------------------------------------------------------------------ below (LivingValley asks these two in the barrow)

## Where the lamp stands: on the way from the stair to the hero's room, on ground a man can stand on.
static func lamp_pos(world: ValleyWorld) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = lamp_pos_q140(world)
	ValleyLife.QE("valley_ways_down.lamp_pos", _qt)
	return _qr


static func lamp_pos_q140(world: ValleyWorld) -> Vector3:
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
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _lamp_on_the_way_q140(world, built, b)
	ValleyLife.QE("valley_ways_down._lamp_on_the_way", _qt)
	return _qr


static func _lamp_on_the_way_q140(world: ValleyWorld, built: Dictionary, b: DungeonBestiary) -> Vector3:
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
	var _qt := ValleyLife.QB()
	var _qr: String = below_prompt_q140(lv)
	ValleyLife.QE("valley_ways_down.below_prompt", _qt)
	return _qr


static func below_prompt_q140(lv: LivingValley) -> String:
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


## True when the key took up the lamp. The stone and the chest stay the barrow's own: that he stood there is remembered.
static func below_use(lv: LivingValley) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = below_use_q140(lv)
	ValleyLife.QE("valley_ways_down.below_use", _qt)
	return _qr


static func below_use_q140(lv: LivingValley) -> bool:
	var s := _session(lv)
	var slot := _slot(lv)
	if below_prompt(lv) != "":
		var self_w := of(lv)
		self_w.last_text = WaysDown.take_up(s, slot, "lamp")
		self_w._show_lamp(lv, false)
		WaysDown.write_journal(s, slot)
		lv.hud.show_toast(self_w.last_text, 9.0)
		return true
	if not WaysDown.state(s, slot).is_empty() and lv.world.barrow_end != null and lv.site_dungeon_slot_here() < 0 and lv.world.barrow_end.use_at(lv.player_actor.global_position) in ["stone", "chest"]:
		WaysDown.been(s, slot, "stone")
		WaysDown.write_journal(s, slot)
	return false


func _show_lamp(lv: LivingValley, on: bool) -> void:
	var _qt := ValleyLife.QB()
	_show_lamp_q140(lv, on)
	ValleyLife.QE("valley_ways_down._show_lamp", _qt)


func _show_lamp_q140(lv: LivingValley, on: bool) -> void:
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
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = talk_decorate_q140(talk, out, npc, opening)
	ValleyLife.QE("valley_ways_down.talk_decorate", _qt)
	return _qr


static func talk_decorate_q140(talk: Object, out: Dictionary, npc: int, opening: bool) -> Dictionary:
	var lv: Node = talk.get(&"host") as Node
	var s := _session(lv)
	if s == null or bool(out.get("closed", false)) or WaysDown.state(s, _slot(lv)).is_empty() or AwayTown.is_away(lv):
		return out
	if opening:
		var t := WaysDown.town_line(s, _slot(lv), npc)
		if t != "":
			(out["lines"] as Array).append({"who": npc, "text": t, "kind": "town"})
	if TownWorld.deep_of(s) >= ASK_DEEP:
		out["menu"] = _with_ask(out.get("menu", []), (WaysDown.state(s, _slot(lv))["known"] as Array).size() > 0)
	return out


static func _with_ask(menu_in: Array, again: bool) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _with_ask_q140(menu_in, again)
	ValleyLife.QE("valley_ways_down._with_ask", _qt)
	return _qr


static func _with_ask_q140(menu_in: Array, again: bool) -> Array:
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


## The ways down that can be told of here: the walked ones, and with the country on the region's own mouths, nearest first.
static func doors_near(lv: Node) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = doors_near_q140(lv)
	ValleyLife.QE("valley_ways_down.doors_near", _qt)
	return _qr


static func doors_near_q140(lv: Node) -> Array:
	var out: Array = (WaysDown.doc()["doors"] as Dictionary).keys()
	var ents := SettlementEntrances.entrances_of(lv).duplicate()
	ents.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["mouth"] as Vector2).length() < (b["mouth"] as Vector2).length())
	for e: Dictionary in ents.slice(0, 3):
		out.append("site:" + String(e["id"]))
	return out


## ValleyTalk._scene_choice hook: one way down he has not been told of, in this person's words. {} when it is not ours.
static func talk_choice(talk: Object, choice: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = talk_choice_q140(talk, choice)
	ValleyLife.QE("valley_ways_down.talk_choice", _qt)
	return _qr


static func talk_choice_q140(talk: Object, choice: String) -> Dictionary:
	if choice != ASK:
		return {}
	var lv: Node = talk.get(&"host") as Node
	var s := _session(lv)
	var slot := _slot(lv)
	var npc := int(talk.get(&"talking"))
	var pid := int(talk.call(&"_player_person"))
	var svc: Object = talk.call(&"_service")
	var known: Array = WaysDown.state(s, slot)["known"]
	var said := WaysDown.word("ask_none")
	for d: String in doors_near(lv):
		if known.has(d):
			continue
		said = _told(lv, d, npc)
		WaysDown.know(s, slot, d)
		break
	of(lv).sync(lv)
	var c: Dictionary = DialogueContext.build(talk.call(&"_store"), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
	return {"npc": npc, "player": pid, "speaker": talk.call(&"_giver_name", npc), "lines": [{"who": npc, "text": said, "kind": "topic"}],
		"menu": _with_ask(svc.call(&"_menu", pid, npc, c, sess), true), "closed": false, "outcome": "ways_down"}


static func _told(lv: Node, d: String, npc: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _told_q140(lv, d, npc)
	ValleyLife.QE("valley_ways_down._told", _qt)
	return _qr


static func _told_q140(lv: Node, d: String, npc: int) -> String:
	if not d.begins_with("site:"):
		var pool: Array = WaysDown.door(d)["said"]
		return String(pool[posmod(npc, pool.size())])
	for e: Dictionary in SettlementEntrances.entrances_of(lv):
		if "site:" + String(e["id"]) == d:
			var pool: Array = WaysDown.doc()["site_said"]
			var m: Vector2 = e["mouth"]
			var way := (ValleyLife.of(lv).provider(ValleyRumours.PROVIDER) as ValleyRumours).mill.way_text(Vector3.ZERO, Vector3(m.x, 0.0, m.y), "")
			return WaysDown.begin_well(String(pool[posmod(npc, pool.size())]), {"place": SettlementEntrances.place_name(lv, e), "way": way.left(1).to_lower() + way.substr(1)})
	return WaysDown.word("ask_none")

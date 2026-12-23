class_name ValleyErrandLife
extends RefCounted
## Cloud MQ, order V88: the ValleyLife provider "errands", the half of the errands' shelf a player sees (ErrandShelf keeps it,
## ValleyErrands does it; docs/QUESTS.md "Errands"). The board posts what is written down (ValleyQuestBoard); this is the rest:
##   in a resident's own talk   what they ask, what he can answer, what an answer costs, what they think of it days later
##   at a stall                 the same on a card, with the stall one button away (a keeper at the counter has no talk)
##   at a place                 a thing to look at, a watch to keep (an hour or so by the clock; the wait key passes it too)
##   on the map                 one pin for each errand taken and for each person who has a word for him
## Nothing here is saved or drawn by lot. For lv.local_slot.

const NAME := "errands"
const PREFIX := "errands:"
const POLL_S := 1.0
const PLACE_M := 2.8
const KEEPER_M := 2.6
const POST_M := 14.0             # farther than this from the spot he has left his post
const PIN_MOVE_M := 14.0         # a pin follows the one it names only so finely

var last: Dictionary = {}        # the last move's result (tests)
var _poll := 0.0
var _card: InteractionCardPresenter = null
var _open: Dictionary = {}       # the card that is up: {key: resident} or {id: errand at a place} or {text: only words}
var _lv_ref: WeakRef = null
var _pins: Dictionary = {}       # errand id -> Vector2 last pinned


static func _session(lv: Node) -> ValleySession:
	return lv.get(&"session") as ValleySession if lv != null else null


static func _slot(lv: Node) -> int:
	return int(lv.get(&"local_slot"))


static func book(lv: Node) -> ValleyErrands:
	var s := _session(lv)
	return s.quest_board.errand_book() if s != null and s.quest_board != null and s.chronicle != null else null


static func _res(lv: Node) -> ValleyResidents:
	var ai: Variant = lv.get(&"ai_director") if lv != null else null
	return (ai as Object).get(&"residents") as ValleyResidents if ai is Object and is_instance_valid(ai) else null


static func _pos(lv: Node) -> Vector3:
	var p := lv.get(&"player_actor") as Node3D
	return p.global_position if p != null and is_instance_valid(p) else Vector3.INF


## The minute he sees, counted on from the Chronicle's last whole step.
static func _now(lv: Node) -> int:
	var c := int(_session(lv).chronicle.call(&"get_tick"))
	var ahead := posmod(ValleyOrientation.visible_minute(lv) - posmod(c, 1440), 1440)
	return c + (ahead if ahead <= 720 else 0)


static func _in_hours(lv: Node, hours: Array) -> bool:
	var h := posmod(_now(lv), 1440) / 60
	return h >= int(hours[0]) and h < int(hours[1])


# ------------------------------------------------------------------ the frame

func on_valley_tick(lv: Node, dt: float) -> void:
	_lv_ref = weakref(lv)
	_poll -= dt
	if _poll > 0.0:
		return
	_poll = POLL_S
	var b := book(lv)
	if b == null or not _pos(lv).is_finite() or bool(lv.get(&"_in_dungeon")):
		return
	for e: Dictionary in b.sync(_slot(lv)):
		if e.has("due"):
			var r := b.row(String(e["due"]))
			var l := ErrandShelf.later_of(r, b.shelf().run_of(_slot(lv), String(e["due"])))
			ValleyFirstHour.tell(lv, b.word("due", {"who": b.name_of(r, String(l["who"]))}), "story")
	_watch(lv, b)
	_pin(lv, b)


## The watch he keeps: it runs from when he took his post, stops when he walks off, and is over by the clock.
func _watch(lv: Node, b: ValleyErrands) -> void:
	for p: Dictionary in b.places(_slot(lv)):
		if String(p["do"]) != "guard" or int(p["guard"]) < 0:
			continue
		var run := b.shelf().run_of(_slot(lv), String(p["id"]))
		var at := _pos(lv)
		if Vector2(at.x, at.z).distance_to(p["at"]) > POST_M:
			run["guard"] = -1
			ValleyFirstHour.tell(lv, b.word("left_post"), "story")
		elif _now(lv) >= int(p["guard"]) + int(p["minutes"]):
			last = b.do(_slot(lv), String(p["id"]), "step")
			_open = {"text": String(last["text"]), "title": String(p["title"])}
			_present(lv)


## One pin for each errand taken (where the next thing is, or whoever it is with, now) and for each one who has a word for him.
func _pin(lv: Node, b: ValleyErrands) -> void:
	var mk := MapKnowledge.of(_session(lv))
	var slot := _slot(lv)
	if mk == null:
		return
	var want := pins(lv)
	for id: String in _pins.keys():
		if not want.has(id):
			mk.confirm(slot, PREFIX + id, "faded", "", _now(lv))
			_pins.erase(id)
	for id: String in want.keys():
		var at: Vector2 = want[id]["at"]
		var m := mk.mark_of(slot, PREFIX + id)
		if m.is_empty() or String(m.get("state", "")) == "faded" or String(m.get("words", "")) != String(want[id]["words"]) or not _pins.has(id) or (_pins[id] as Vector2).distance_to(at) > PIN_MOVE_M:
			mk.mark(slot, {"id": PREFIX + id, "kind": "story", "pos": Vector3(at.x, 0.0, at.y), "words": want[id]["words"], "source": NAME, "state": "known", "tick": _now(lv)})
			_pins[id] = at


## {errand id: {at: Vector2, words}} now.
func pins(lv: Node) -> Dictionary:
	var out := {}
	var b := book(lv)
	var res := _res(lv)
	var slot := _slot(lv)
	if b == null or not b.at_home(slot):
		return out
	for p: Dictionary in b.places(slot):
		out[p["id"]] = {"at": p["at"], "words": String(p["title"])}
	for id: Variant in (b.shelf().slot(slot)["runs"] as Dictionary).keys():
		var r := b.row(String(id))
		if r.is_empty() or res == null or out.has(id):
			continue
		var run := b.shelf().run_of(slot, String(id))
		var g := ErrandShelf.stage(r, run)
		var who := String(g.get("who", ""))
		if bool(g.get("choice", false)) and who == "":
			who = String(((g["ways"] as Dictionary).values()[0] as Dictionary).get("who", ""))
		var due := g.is_empty() and String((run["later"] as Dictionary).get("state", "")) == "due"
		if due:
			who = String(ErrandShelf.later_of(r, run)["who"])
		var a := res.agent(String((r["cast"] as Dictionary).get(who, "")))
		if a != null:
			out[String(id)] = {"at": Vector2(a.pos.x, a.pos.z), "words": b.word("pin_due" if due else "pin", {"who": b.name_of(r, who), "title": String(r["title"])})}
	return out


## The compass follows the goal line: the point of the errand whose task it shows, Vector3.INF for any other goal.
static func goal_point(lv: Node, goal: String) -> Vector3:
	var b := book(lv)
	var me := ValleyLife.of(lv).provider(NAME) as ValleyErrandLife
	if b == null or me == null or goal == "" or not b.at_home(_slot(lv)):
		return Vector3.INF
	for id: Variant in (b.shelf().slot(_slot(lv))["runs"] as Dictionary).keys():
		var r := b.row(String(id))
		if not r.is_empty() and String(b.shelf().run_of(_slot(lv), String(id))["state"]) == "taken" and b.goal_text(_slot(lv), r).left(60) == goal.left(60):
			var p: Dictionary = me.pins(lv).get(String(id), {})
			return Vector3((p["at"] as Vector2).x, 0.0, (p["at"] as Vector2).y) if not p.is_empty() else Vector3.INF
	return Vector3.INF


## Somebody with a favour to ask, or a word for him, says so as he goes by ("" when they have none).
static func town_bark(lv: Node, key: String, max_chars: int) -> String:
	var b := book(lv)
	if b == null:
		return ""
	for w: Dictionary in b.with(_slot(lv), key):
		var t := b.word("bark_due" if bool(w.get("later", false)) else "bark_ask") if String(w["say"]) != "" else ""
		if t != "" and t.length() <= max_chars:
			return t
	return ""


# ------------------------------------------------------------------ the interact key: a keeper at the stall, a place

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var out: Array = []
	var b := book(lv)
	var res := _res(lv)
	if b == null or not b.at_home(_slot(lv)):
		return out
	for p: Dictionary in b.places(_slot(lv)):
		var at: Vector2 = p["at"]
		if int(p["guard"]) < 0 and Vector2(pos.x, pos.z).distance_to(at) <= PLACE_M + 1.0:
			out.append({"id": PREFIX + String(p["id"]), "what": "place", "ref": p, "pos": Vector3(at.x, pos.y, at.y), "reach": PLACE_M, "fixed": true, "bias_deg": 60.0})
	if res == null or ValleySiegeLook.stalls_shut(_session(lv)):
		return out
	for a: ValleyResidents.Agent in res.agents:
		if a.activity != "stall_front" or a.phase != ValleyResidents.PH_AT or a.pos.distance_to(pos) > 6.0 or b.with(_slot(lv), a.key).is_empty():
			continue
		out.append({"id": PREFIX + "keeper:" + a.key, "what": "keeper", "key": a.key, "who": a.speaker, "pos": Vector3(a.pos.x, pos.y, a.pos.z), "reach": ValleyDeedsPresenter.KEEPER_REACH_M, "fixed": true, "bias_deg": 30.0})
	return out


func interact_prompt(lv: Node, c: Dictionary) -> String:
	if String(c.get("what", "")) == "keeper":
		return "[@interact] " + book(lv).word("speak", {"who": String(c["who"])})
	return "[@interact] " + String((c["ref"] as Dictionary)["label"])


func use_interact_target(lv: Node, c: Dictionary) -> bool:
	_lv_ref = weakref(lv)
	var b := book(lv)
	if String(c.get("what", "")) == "keeper":
		_open = {"key": String(c["key"]), "who": String(c["who"]), "said": ""}
		_present(lv)
		return true
	var p: Dictionary = c["ref"]
	if String(p["do"]) == "guard":
		if not _in_hours(lv, p["hours"]):
			(lv.get(&"hud") as Object).call(&"show_toast", b.word("not_now", {"from": int(p["hours"][0]), "to": int(p["hours"][1])}))
			return true
		b.shelf().run_of(_slot(lv), String(p["id"]))["guard"] = _now(lv)
		(lv.get(&"hud") as Object).call(&"show_toast", b.word("on_post", {"n": int(p["minutes"])}))
		return true
	last = b.do(_slot(lv), String(p["id"]), "step")
	_open = {"text": String(last["text"]), "title": String(p["title"])}
	_present(lv)
	return bool(last["ok"])


# ------------------------------------------------------------------ the card

func card_spec(lv: Node) -> Dictionary:
	var b := book(lv)
	var choices: Array = []
	if _open.has("text"):
		choices.append({"id": "close", "text": b.word("go_on"), "hint": "", "enabled": true})
		return {"title": String(_open["title"]), "body": String(_open["text"]), "choices": choices, "show_hints": true}
	var says: PackedStringArray = []
	if String(_open["said"]) != "":
		says.append(String(_open["said"]))
	var title := ""
	for w: Dictionary in b.with(_slot(lv), String(_open["key"])):
		title = String(b.row(String(w["id"]))["title"]) if title == "" else title
		if String(w["say"]) != "":
			says.append(String(w["say"]))
			if (w["moves"] as Array).is_empty():
				last = b.do(_slot(lv), String(w["id"]), "hear")          # nothing to answer: it is told
		for m: Dictionary in w["moves"]:
			choices.append({"id": String(m["act"]) + "@" + String(w["id"]), "text": String(m["label"]), "hint": String(m["hint"]) if bool(m["ok"]) else String(m["why"]), "enabled": bool(m["ok"])})
	choices.append({"id": "stall", "text": b.word("stall"), "hint": "", "enabled": true})
	choices.append({"id": "close", "text": b.word("leave"), "hint": "", "enabled": true})
	return {"title": String(_open["who"]), "subtitle": title, "body": "\n\n".join(says) if not says.is_empty() else b.word("well"),
		"facts": [{"k": b.word("fact_money"), "v": VoiceWords.money(int(_session(lv).surfaces.coin_of(_slot(lv))))}],   # theme-lint: ok (ValleySurfaces API name)
		"choices": choices, "show_hints": true}


func _present(lv: Node) -> void:
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "ErrandCard"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice)
		_card.dismissed.connect(func() -> void: _open = {})
	_card.bind(lv.get(&"hud_orchestrator"), _slot(lv))
	_card.present(card_spec(lv))
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func _on_choice(id: String) -> void:
	var lv: Node = _lv_ref.get_ref() as Node if _lv_ref != null else null
	if lv == null or _open.is_empty():
		return
	if id == "close" or id == "stall":
		var key := String(_open.get("key", ""))
		_card.dismiss()
		_open = {}
		if lv.has_method(&"sync_modal_input_state"):
			lv.call(&"sync_modal_input_state", false)
		if id == "stall":
			var pid := _session(lv).deeds.person_by_key(key)
			if pid != 0:
				(lv.call(&"_deeds_presenter") as ValleyDeedsPresenter).open_stall(pid)
		return
	last = book(lv).do(_slot(lv), id.get_slice("@", 1), id.get_slice("@", 0))
	_open["said"] = String(last["text"])
	_present(lv)


# ------------------------------------------------------------------ in a resident's own talk

## ValleyTalk._decorate: what they ask or have to tell, said once as the talk opens, and his answers as rows (with their price).
static func talk_decorate(talk: Object, out: Dictionary, npc: int, opening: bool) -> Dictionary:
	var lv := talk.get(&"host") as Node
	var b := book(lv)
	if b == null or bool(out.get("closed", false)):
		return out
	var ws := b.with(_slot(lv), String(talk.get(&"talking_key")))
	if ws.is_empty():
		return out
	if opening:
		var lines: Array = out.get("lines", [])
		for w: Dictionary in ws:
			if String(w["say"]) != "":
				lines.append({"who": npc, "text": _spoken(String(w["say"])), "kind": "errand"})
				if (w["moves"] as Array).is_empty():
					b.do(_slot(lv), String(w["id"]), "hear")
		out["lines"] = lines
	out["menu"] = _with_rows(out.get("menu", []), ws)
	return out


## The speech panel says who speaks: words that are nothing but speech lose their marks.
static func _spoken(t: String) -> String:
	return t.trim_prefix("\"").trim_suffix("\"") if t.count("\"") == 2 and t.begins_with("\"") and t.ends_with("\"") else t


static func _with_rows(menu_in: Array, ws: Array) -> Array:
	var menu := menu_in.filter(func(r: Dictionary) -> bool: return not String(r.get("id", "")).begins_with(PREFIX))
	var at := 0                                          # his own business with them comes before the small talk
	for w: Dictionary in ws:
		for m: Dictionary in w["moves"]:
			var bill := String(m["bill"]) if bool(m["ok"]) else String(m["why"])
			menu.insert(at, {"id": PREFIX + String(m["act"]) + "@" + String(w["id"]), "label": String(m["label"]) + (" (%s)" % bill.trim_suffix(".") if bill != "" else "")})
			at += 1
	return menu


## ValleyTalk._scene_choice: one of the rows above. {} when it is not ours.
static func talk_choice(talk: Object, choice: String) -> Dictionary:
	var lv := talk.get(&"host") as Node
	var b := book(lv)
	var svc: Object = talk.call(&"_service")
	var npc := int(talk.get(&"talking"))
	if b == null or svc == null or npc == 0 or not choice.begins_with(PREFIX):
		return {}
	var act := choice.trim_prefix(PREFIX)
	var res := b.do(_slot(lv), act.get_slice("@", 1), act.get_slice("@", 0))
	var me := ValleyLife.of(lv).provider(NAME) as ValleyErrandLife
	me.last = res
	var pid := int(talk.call(&"_player_person"))
	var lines: Array = [{"who": npc, "text": _spoken(String(res["text"])), "kind": "errand"}]
	var ws := b.with(_slot(lv), String(talk.get(&"talking_key")))
	for w: Dictionary in ws:                             # the same one asks on: what they gave him to choose
		if String(w["id"]) == act.get_slice("@", 1) and String(w["say"]) != "" and bool(res["ok"]):
			lines.append({"who": npc, "text": _spoken(String(w["say"])), "kind": "errand"})
	var c: Dictionary = DialogueContext.build(talk.call(&"_store"), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
	return {"npc": npc, "player": pid, "speaker": talk.call(&"_giver_name", npc), "lines": lines,
		"menu": _with_rows(svc.call(&"_menu", pid, npc, c, sess), ws), "closed": false, "outcome": "errand"}

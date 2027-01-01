class_name ValleyEnvoyAnswer
extends RefCounted
## Cloud MQ: the ValleyLife provider "envoy_answer", the walked half of EnvoyAnswer (who waits for what answer, and what came of it):
##   the hall    whoever of data/quests/envoy_answer.json `askers` is about asks him: a line that he is wanted, a pin on them, a call as he
##               comes by, and the asking itself in their own talk, with two rows to answer
##   the envoy   stands outside the Flagon by day, from the day he comes to the day he rides; E opens his card, whatever the player knows
##   the card    once the player has the answer: as it was given, kinder, ruder, out of his own purse, or later
##   afterwards  from the next day somebody names it as he goes by, and a month on whoever he talks to has one sentence about it
## The journal, the goal line and the mark go by EnvoyAnswer.QUEST (QuestWhere asks `spot`). Per player slot (lv.local_slot); what lasts
## is EnvoyAnswer's; no draws.

const NAME := "envoy_answer"
const ENVOY_ID := "envoy_answer:envoy"
const ROW := "envoy:"
const PIN_ASK := "envoy_ask"
const KIND := "envoy"                 # of a line in a talk
const REACH_M := 2.6
const HEAR_M := 8.0
const POLL_S := 1.0
const PIN_STEP_M := 6.0               # the pin goes after whoever asks when they have gone this far
const GONE_M := 20.0                  # answered, he is seen about until the player is this far off
const FIRST_DEG := 25.0               # he who has business with the player goes before a passer-by

## Planted fault (tests/war/test_envoy_answer.gd): the card does not look into his purse.
static var planted_blind := false

var last_text := ""                   # the last words he was told here (tests read it)
var barked: Array[String] = []        # what was said in passing (tests)
var _t := 0.0
var _lv_ref: WeakRef = null
var _card: InteractionCardPresenter = null
var _after := ""                      # what the envoy has just answered, shown before the card goes
var _before := ""                     # what he said to a question, over the same choices
var _shown := {}                      # the matter the open card is about
var _goal := Vector3.INF
var _bodies: StandIns = null
var _sig := ""
var _going := {}                      # {m}: answered, and not yet out of sight


static func of(lv: Node) -> ValleyEnvoyAnswer:
	var vl := ValleyLife.of(lv) if lv != null else null
	return vl.provider(NAME) as ValleyEnvoyAnswer if vl != null and ThemeTown.runs("life:" + NAME) else null


static func _session(lv: Node) -> ValleySession:
	return lv.get(&"session") as ValleySession if lv != null else null


static func _slot(lv: Node) -> int:
	return int(lv.get(&"local_slot"))


static func _log(lv: Node) -> EnvoyAnswer:
	var s := _session(lv)
	return EnvoyAnswer.of(s) if s != null and s.chronicle != null else null


# ------------------------------------------------------------------ who stands where

static func spot(lv: Node) -> Vector3:
	var row: Dictionary = EnvoyAnswer.doc().get("spot", {})
	var by: Array = row.get("door", [4.0, 6.0])
	var e := FlagonDoor.of(lv).entry() if lv is LivingValley and (lv as LivingValley).world != null else {}
	var at := Vector3(float(row["at"][0]), 0.0, float(row["at"][1]))
	if e.has("door"):
		var od: Vector3 = e["out_dir"]
		at = (e["door"] as Vector3) + od.cross(Vector3.UP).normalized() * float(by[0]) + od * float(by[1])
	return StandIns.low_ground(lv.get(&"world"), Vector3(at.x, 0.0, at.z))


## The matter of the envoy who stands there now, {} when none does.
static func stands(lv: Node) -> Dictionary:
	var log := _log(lv)
	if log == null or AwayTown.is_away(_session(lv)):
		return {}
	var m := log.now_of(_slot(lv))
	if m.is_empty() or String(EnvoyBearer.waiting(_session(lv), _slot(lv)).get("key", "")) != String(m["key"]):
		return {}
	var h := WildEncounters.hour_of(lv)
	return m if h >= float(EnvoyAnswer.hours()[0]) and h < float(EnvoyAnswer.hours()[1]) else {}


static func _residents(lv: Node) -> ValleyResidents:
	var ai := lv.get(&"ai_director") as AiDirector
	return ai.residents if ai != null and is_instance_valid(ai) else null


## Who of the hall asks him: the first of the list who is out and about, null when none is.
static func asker(lv: Node) -> ValleyResidents.Agent:
	var res := _residents(lv)
	for key: String in EnvoyAnswer.doc().get("askers", []):
		var a := res.agent(key) if res != null else null
		if a != null and not (a.phase in [ValleyResidents.PH_AWAY, ValleyResidents.PH_INDOORS]):
			return a
	return null


# ------------------------------------------------------------------ the frame

func on_loaded(lv: Node) -> void:
	_t = 0.0
	_goal = Vector3.INF
	_going = {}
	_sig = ""
	if _card != null and is_instance_valid(_card) and _card.is_open():
		_close(lv)


func on_valley_tick(lv: Node, dt: float) -> void:
	_lv_ref = weakref(lv)
	_t -= dt
	if _t <= 0.0:
		_t = POLL_S
		sync(lv)
	var hud: Variant = lv.get(&"hud")
	if _goal != Vector3.INF and hud is Object and is_instance_valid(hud):
		(hud as Object).set(&"goal_point", _goal)


func sync(lv: Node) -> void:
	var log := _log(lv)
	if log == null:
		return
	log.look(_session(lv), _slot(lv))
	_ask(lv, log)
	_mark(lv, log)
	_stand(lv)
	_name_it(lv, log)


func _free(lv: Node) -> bool:
	return not bool(lv.get(&"_in_dungeon")) and not AwayTown.is_away(_session(lv)) and not (lv.has_method(&"_is_any_modal_open") and bool(lv.call(&"_is_any_modal_open")))


## Somebody of the hall wants him: told once, a pin that goes with them, and their call when he comes by.
func _ask(lv: Node, log: EnvoyAnswer) -> void:
	var s := _session(lv)
	var slot := _slot(lv)
	var mk := MapKnowledge.of(s)
	var a := asker(lv) if log.may_ask(s, slot) and not AwayTown.is_away(s) else null
	var pin := mk.mark_of(slot, PIN_ASK)
	if a == null:
		if not log.may_ask(s, slot) and not pin.is_empty() and String(pin.get("state", "")) != "faded":
			mk.confirm(slot, PIN_ASK, "faded", "", EnvoyAnswer._tick(s))
		return
	var words := EnvoyAnswer.word("pin.ask", {"who": a.speaker})
	var was: Array = pin.get("pos", [])
	if was.size() < 2 or String(pin.get("state", "")) == "faded" or String(pin.get("words", "")) != words or Vector2(float(was[0]) - a.pos.x, float(was[1]) - a.pos.z).length() > PIN_STEP_M:
		mk.mark(slot, {"id": PIN_ASK, "kind": "story", "pos": a.pos, "words": words, "source": NAME, "state": "known", "tick": EnvoyAnswer._tick(s)})
	var m := log.now_of(slot)
	var body := lv.get(&"player_actor") as Node3D
	if body == null or bool(m["called"]) or not _free(lv):
		return
	if String(m["who"]) == "":                         # told once, whoever of them it is later
		m["who"] = a.speaker
		ValleyFirstHour.tell(lv, EnvoyAnswer.word("called", {"who": a.speaker}), "story")
	if a.pos.distance_to(body.global_position) <= float(EnvoyAnswer.doc().get("call_m", 11.0)):
		m["called"] = _say(lv, a, EnvoyAnswer.word("call"))


static func _say(lv: Node, a: ValleyResidents.Agent, text: String) -> bool:
	return _residents(lv).gate.say(a.speaker.get_slice(" ", 0), text, {"exchange": true, "speaker_pos": a.pos, "listener_pos": (lv.get(&"player_actor") as Node3D).global_position,
		"head_node": a.rig if (a.drawn and a.rig != null) else null, "head_height": a.rig.height if a.rig != null else 1.7})


## The pin at the Flagon and the goal line's point, while he has the answer in hand.
func _mark(lv: Node, log: EnvoyAnswer) -> void:
	var s := _session(lv)
	var slot := _slot(lv)
	var mk := MapKnowledge.of(s)
	var tick := EnvoyAnswer._tick(s)
	var was := _goal
	_goal = Vector3.INF
	for e: Dictionary in s.quest_log.get_entries(slot):
		var qid := String(e.get("quest_id", ""))
		if not qid.begins_with(EnvoyAnswer.QUEST):
			continue
		if String(e.get("status", "")) == "active" and not AwayTown.is_away(s):
			var at := spot(lv)
			var words := EnvoyAnswer.word("pin.go", EnvoyAnswer.args_of(log.now_of(slot))) if not log.now_of(slot).is_empty() else String(e["title"])
			var pin := mk.mark_of(slot, qid)
			if pin.is_empty() or String(pin.get("state", "")) == "faded" or String(pin.get("words", "")) != words or (pin.get("pos", []) as Array) != [roundi(at.x), roundi(at.z)]:
				mk.mark(slot, {"id": qid, "kind": "story", "pos": at, "words": words, "source": NAME, "state": "known", "tick": tick})
			if String(s.quest_log.get_pinned_quest_id(slot)) == qid:
				_goal = at
		elif String(e.get("status", "")) != "active" and not mk.mark_of(slot, qid).is_empty() and String(mk.mark_of(slot, qid).get("state", "")) != "faded":
			mk.confirm(slot, qid, "faded", "", tick)
	var h: Variant = lv.get(&"hud")
	if _goal == Vector3.INF and was != Vector3.INF and h is Object and is_instance_valid(h) and (h as Object).get(&"goal_point") == was:
		(h as Object).set(&"goal_point", Vector3.INF)


func _stand(lv: Node) -> void:
	if not StandIns.shown():
		return
	var m := stands(lv)
	var body := lv.get(&"player_actor") as Node3D
	if m.is_empty() and not _going.is_empty() and body != null and body.global_position.distance_to(spot(lv)) < GONE_M:
		m = _going
	elif not _going.is_empty():
		_going = {}
	var sig := String(m.get("key", ""))
	if sig == _sig and (sig == "" or (_bodies != null and is_instance_valid(_bodies))):
		return
	_sig = sig
	if _bodies != null and is_instance_valid(_bodies):
		_bodies.queue_free()
	_bodies = null
	if sig == "":
		return
	_bodies = StandIns.make(lv, "EnvoyAtTheFlagon")
	var look := {}
	for k: String in (EnvoyAnswer.doc().get("look", {}) as Dictionary):
		look[StringName(k)] = StringName(String(EnvoyAnswer.doc()["look"][k]))
	var at := spot(lv)
	var out: Variant = FlagonDoor.of(lv).entry().get("out_dir") if lv is LivingValley else null
	_bodies.person(sig, look, at, StandIns.yaw_to(at, at + (out as Vector3) if out is Vector3 else Vector3.ZERO), &"idle_look", StringName(String(EnvoyAnswer.doc().get("holds", ""))))


## The day after, and for a week: somebody he did not ask names what he did, as he goes by.
func _name_it(lv: Node, log: EnvoyAnswer) -> void:
	var s := _session(lv)
	var w := log.word_of(s, _slot(lv))
	var body := lv.get(&"player_actor") as Node3D
	var res := _residents(lv)
	if w.is_empty() or String(w["part"]) != "said" or body == null or res == null or not _free(lv):
		return
	for a: ValleyResidents.Agent in res.agents:
		if (a.phase != ValleyResidents.PH_AT and a.phase != ValleyResidents.PH_WALK) or a.age == "child" or res.external_hold.has(a.eid) or a.pos.distance_to(body.global_position) > HEAR_M:
			continue
		if _say(lv, a, String(w["text"])):
			EnvoyAnswer.heard(w)
			barked.append(String(w["text"]))
			return


# ------------------------------------------------------------------ in the talk

## ValleyTalk._decorate hook: whoever of the hall asks says what it is about, with the rows to answer; anybody has the month's sentence,
## and what he did if nobody has named it yet.
static func talk_decorate(talk: Object, out: Dictionary, npc: int, opening: bool) -> Dictionary:
	var lv := talk.get(&"host") as Node
	var self_e := of(lv)
	var log := _log(lv) if self_e != null else null
	if log == null or bool(out.get("closed", false)) or AwayTown.is_away(_session(lv)):
		return out
	var s := _session(lv)
	var slot := _slot(lv)
	log.look(s, slot)
	var lines: Array = out.get("lines", [])
	if _is_asker(lv, String(talk.get(&"talking_key"))):
		var m := log.now_of(slot)
		if opening and log.may_ask(s, slot):
			for t: String in asking(m):
				lines.append({"who": npc, "text": t, "kind": KIND})
			m["called"] = true
		elif opening and String(m.get("state", "")) == "told":
			lines.append({"who": npc, "text": EnvoyAnswer.word("remind", EnvoyAnswer.args_of(m)), "kind": KIND})
		out["menu"] = rows(s, slot, log, out.get("menu", []))
	if opening and not OneVoice.spoken(out) and not lines.any(func(l: Dictionary) -> bool: return String(l.get("kind", "")) == KIND):
		var w := log.word_of(s, slot)
		if not w.is_empty():
			EnvoyAnswer.heard(w)
			lines.append({"who": npc, "text": String(w["text"]), "kind": KIND})
	out["lines"] = lines
	return out


static func _is_asker(lv: Node, key: String) -> bool:
	var log := _log(lv)
	var a := asker(lv)
	var m := log.now_of(_slot(lv))
	var told_by := String(m.get("who", "")) if String(m.get("state", "")) in ["told", "refused"] else ""
	if told_by != "":
		var b := _residents(lv).agent(key) if _residents(lv) != null and key != "" else null
		return b != null and b.speaker == told_by
	return a != null and a.key == key


## What he is told and asked: who wants what, what the answer is and why nobody of the hall goes, until when.
static func asking(m: Dictionary) -> Array[String]:
	var a := EnvoyAnswer.args_of(m)
	return [EnvoyAnswer.word("ask.what", a), EnvoyAnswer.word("ask." + EnvoyAnswer.yes_no(m), a), EnvoyAnswer.word("ask.when", a)]


static func rows(s: ValleySession, slot: int, log: EnvoyAnswer, menu_in: Array) -> Array:
	var menu: Array = []
	if log.may_ask(s, slot):
		menu = [{"id": ROW + "take", "label": EnvoyAnswer.word("row.take")}, {"id": ROW + "no", "label": EnvoyAnswer.word("row.no")}]
	elif log.may_think_better(s, slot):
		menu = [{"id": ROW + "after", "label": EnvoyAnswer.word("row.after_all")}]
	menu.append_array(menu_in.filter(func(r: Dictionary) -> bool: return not String(r.get("id", "")).begins_with(ROW)))
	return menu


## ValleyTalk._scene_choice hook: the rows above. {} when it is not ours.
static func talk_choice(talk: Object, choice: String) -> Dictionary:
	var lv := talk.get(&"host") as Node
	var self_e := of(lv)
	var svc: Object = talk.call(&"_service")
	var npc := int(talk.get(&"talking"))
	if self_e == null or svc == null or npc == 0 or not choice.begins_with(ROW):
		return {}
	var s := _session(lv)
	var slot := _slot(lv)
	var log := _log(lv)
	var m := log.now_of(slot)
	if m.is_empty():
		return {}
	var who := _residents(lv).agent(String(talk.get(&"talking_key")))
	var speaker := who.speaker if who != null else String(talk.call(&"_giver_name", npc))
	var text := ""
	if choice in [ROW + "take", ROW + "after"] and log.take(s, slot, speaker):
		text = EnvoyAnswer.word("taken." + EnvoyAnswer.yes_no(m), EnvoyAnswer.args_of(m))
	elif choice == ROW + "no":
		m["who"] = speaker
		log.refuse(slot)
		text = EnvoyAnswer.word("refused")
	else:
		text = EnvoyAnswer.word("gone", EnvoyAnswer.args_of(m))
	self_e.sync(lv)
	var pid := int(talk.call(&"_player_person"))
	var c: Dictionary = DialogueContext.build(talk.call(&"_store"), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
	return {"npc": npc, "player": pid, "speaker": talk.call(&"_giver_name", npc), "lines": [{"who": npc, "text": text, "kind": KIND}],
		"menu": svc.call(&"_menu", pid, npc, c, sess), "closed": false, "outcome": NAME}


# ------------------------------------------------------------------ the interact key

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var m := stands(lv)
	if m.is_empty():
		return []
	var at := spot(lv)
	if Vector2(at.x - pos.x, at.z - pos.z).length() > REACH_M * 3.0:
		return []
	return [{"id": ENVOY_ID, "pos": Vector3(at.x, pos.y, at.z), "reach": REACH_M, "fixed": true, "person": true, "bias_deg": FIRST_DEG if String(m["state"]) == "told" else 0.0}]


func interact_prompt(lv: Node, _t_row: Dictionary) -> String:
	var m := stands(lv)
	return EnvoyAnswer.word("prompt", EnvoyAnswer.args_of(m)) if not m.is_empty() else ""


func use_interact_target(lv: Node, _t_row: Dictionary) -> bool:
	_lv_ref = weakref(lv)
	_shown = stands(lv)
	_after = ""
	_before = ""
	if _shown.is_empty():
		return false
	_present(lv)
	return true


# ------------------------------------------------------------------ the card

static func _choice(id: String, text: String, hint := "", enabled := true) -> Dictionary:
	return {"id": id, "text": text, "hint": hint, "enabled": enabled}


func card_spec(lv: Node) -> Dictionary:
	var m := _shown
	var a := EnvoyAnswer.args_of(m)
	var out := {"title": EnvoyAnswer.word("card.title", a), "subtitle": EnvoyAnswer.word("card.subtitle"), "show_hints": true, "realm_material": "manuscript"}
	if _after != "":
		return out.merged({"body": _after, "choices": [_choice("close", EnvoyAnswer.word("close"))]})
	var told := String(m["state"]) == "told"
	var facts := [{"k": EnvoyAnswer.word("fact.sum"), "v": String(a["price"])}, {"k": EnvoyAnswer.word("fact.from"), "v": String(a["our_ruler"])},
		{"k": EnvoyAnswer.word("fact.last"), "v": EnvoyAnswer.word("fact.last_v", a)}]
	if told:
		facts.append({"k": EnvoyAnswer.word("fact.told"), "v": EnvoyAnswer.word("fact.told_" + EnvoyAnswer.yes_no(m), a)})
	var choices: Array = ways(lv, m) if told else ([] if _before != "" else [_choice("ask", EnvoyAnswer.word("ask_him"))])
	choices.append(_choice("close", EnvoyAnswer.word("later" if told else "leave")))
	return out.merged({"body": _before if _before != "" else EnvoyAnswer.word("card.ready" if told else "card.waits", a), "facts": facts, "choices": choices})


## The ways to say it, each with what may come of it.
static func ways(lv: Node, m: Dictionary) -> Array:
	var out: Array = []
	var a := EnvoyAnswer.args_of(m)
	var yn := EnvoyAnswer.yes_no(m)
	for w: String in EnvoyBearer.WAYS:
		var key := "way.%s.%s" % [w, yn]
		if w == EnvoyBearer.PAID:
			if yn == "yes":
				continue                                      # the hall pays: there is nothing for him to pay
			var have := _session(lv).purse.reconcile(_slot(lv))      # theme-lint: ok (ValleySession member name)
			var short := have < int(m["price_cp"]) and not planted_blind      # theme-lint: ok (the bearer's own key)
			out.append(_choice(w, EnvoyAnswer.word(key, a), EnvoyAnswer.word("way.bear_paid.short", a.merged({"have": VoiceWords.money(have)})) if short else EnvoyAnswer.word(key + ".hint", a), not short))
		else:
			out.append(_choice(w, EnvoyAnswer.word(key, a), EnvoyAnswer.word(key + ".hint", a)))
	return out


func _present(lv: Node) -> void:
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "EnvoyAnswerCard"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice)
		_card.dismissed.connect(_on_dismissed)
	_card.bind(lv.get(&"hud_orchestrator"), _slot(lv))
	_card.present(card_spec(lv))
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func _on_dismissed() -> void:
	_after = ""
	_before = ""


func _close(lv: Node) -> void:
	_after = ""
	_before = ""
	_card.dismiss()
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", false)


func _on_choice(id: String) -> void:
	var lv: Node = _lv_ref.get_ref() as Node if _lv_ref != null else null
	if lv != null:
		choose(lv, id)


## One choice of the card for the local slot.
func choose(lv: Node, id: String) -> Dictionary:
	if id == "close":
		_close(lv)
		return {"ok": true}
	if id == "ask":
		_before = EnvoyAnswer.word("ask_him_a", EnvoyAnswer.args_of(_shown))
		_present(lv)
		return {"ok": true}
	if not id in EnvoyBearer.WAYS:
		return {"ok": false}
	var m := _shown
	var r := _log(lv).give(_session(lv), _slot(lv), id)
	last_text = String(r["text"])
	if bool(r["ok"]):
		_going = m
	elif last_text == "":                                     # the purse is lighter than it was when the card was drawn
		_present(lv)
		return r
	_after = last_text
	sync(lv)
	_present(lv)
	if bool(r["ok"]) and lv.has_method(&"request_valley_autosave"):
		lv.call(&"request_valley_autosave", AutosaveManager.TRIGGER_DEED_MAJOR, EnvoyAnswer.word("journal.title"), false)
	return r

class_name ValleyErrandTalk
extends RefCounted
## A resident's errand in his or her own talk (cloud MQ, docs/cloud/mq/GENERATED.md): on opening, whoever wants something says so,
## or tells what came of what he did for them; the rows ask, take, and say what there is to say to this person for the errands
## in hand. The rules and the state are ValleyErrands' (data/quests/errands.json). Per player slot; no state of its own.

const PREFIX := "errand:"
const ScreenWords := preload("res://ui/kit/screen_words.gd")


static func _book(talk: Object) -> ValleyErrands:
	var s: Object = talk.call(&"_session")
	var bd: Variant = s.get(&"quest_board") if s != null else null
	return (bd as ValleyQuestBoard).errand_book() if bd is ValleyQuestBoard else null


## ValleyTalk._decorate.
static func decorate(talk: Object, out: Dictionary, npc: int, opening: bool) -> Dictionary:
	var book := _book(talk)
	var key := String(talk.get(&"talking_key"))
	if book == null or key == "" or bool(out.get("closed", false)):
		return out
	return PlaceAskerTalk.decorate(book.session, int(talk.get(&"player_slot")), key, _decorated(book, int(talk.get(&"player_slot")), key, out, npc, opening), opening, "errand", talk.get(&"host") as Node)


static func _decorated(book: ValleyErrands, slot: int, key: String, out: Dictionary, npc: int, opening: bool) -> Dictionary:
	if opening:
		var sequel := book.sequel(slot, key)
		var say := String(sequel.get("text", ""))
		var came := say != ""
		var r := book.asks(slot, key)
		if say == "" and not r.is_empty():
			say = book.named(String(r["hook"]))
		if say != "":
			var lines: Array = out.get("lines", [])
			# What came of what he did for them is told to his face, as any deed of his (TalkMenu): it is not their next wish.
			# It goes before the town's general word of his deeds, which is made anew at every talk.
			var line := {"who": npc, "text": _bare(say), "kind": "errand"}.merged({"his": true, "deed": "errand:" + String(sequel["id"])} if came else {})
			var at := lines.find_custom(func(l: Dictionary) -> bool: return bool(l.get("his", false))) if came else -1
			lines.insert(at if at >= 0 else lines.size(), line)
			out["lines"] = lines
	if not (out.get("menu", []) as Array).any(func(r: Dictionary) -> bool: return String(r.get("id", "")).begins_with(PREFIX)):       # `choose` has put its own there
		out["menu"] = _rows(book, slot, key, out.get("menu", []), "")
	return out


## The talk panel puts the speaker's words in quotes itself: a line that is all speech goes without its own.
static func _bare(t: String) -> String:
	return t.trim_prefix("\"").trim_suffix("\"") if t.count("\"") == 2 and t.begins_with("\"") and t.ends_with("\"") else t


## The menu with this person's errand rows first. `asked`: the errand just explained, to be taken or not.
static func _rows(book: ValleyErrands, slot: int, key: String, menu_in: Array, asked: String) -> Array:
	var menu: Array = []
	for x: Dictionary in book.sayings(slot, key):
		menu.append({"id": PREFIX + "say:" + String(x["id"]), "label": String(x["label"])})
	if asked != "":
		menu.append({"id": PREFIX + "take:" + asked, "label": book.words("take")})
		menu.append({"id": PREFIX + "no", "label": book.words("no")})
	elif not book.asks(slot, key).is_empty():
		menu.append({"id": PREFIX + "ask", "label": String(book.asks(slot, key).get("reply", book.words("what")))})
	menu.append_array(menu_in.filter(func(r: Dictionary) -> bool: return not String(r.get("id", "")).begins_with(PREFIX)))
	return menu


## ValleyTalk._scene_choice.
static func choose(talk: Object, choice: String) -> Dictionary:
	var book := _book(talk)
	var svc: Object = talk.call(&"_service")
	var npc := int(talk.get(&"talking"))
	if book == null or svc == null or npc == 0:
		return {}
	var slot := int(talk.get(&"player_slot"))
	var key := String(talk.get(&"talking_key"))
	var of_place := PlaceAskerTalk.said(book.session, slot, key, choice, talk.get(&"host") as Node) if choice.begins_with(PlaceAskerTalk.PREFIX) else {}
	var got := of_place if choice.begins_with(PlaceAskerTalk.PREFIX) else _answer(book, slot, key, choice, talk.get(&"host") as Node)
	var text := String(got.get("text", ""))
	if text == "":
		return {}
	var pid := int(talk.call(&"_player_person"))
	var c: Dictionary = DialogueContext.build(talk.call(&"_store"), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
	return {"npc": npc, "player": pid, "speaker": talk.call(&"_giver_name", npc), "lines": [{"who": npc, "text": _bare(text), "kind": "errand"}],
		"menu": _rows(book, slot, key, svc.call(&"_menu", pid, npc, c, sess), String(got["asked"])) if of_place.is_empty() else PlaceAskerTalk.rows(book.session, slot, key, svc.call(&"_menu", pid, npc, c, sess), String(got["asked"])),
		"closed": false, "outcome": "errand"}


## What the errand row `choice` is answered with: {text, asked: the errand just explained}.
static func _answer(book: ValleyErrands, slot: int, key: String, choice: String, lv: Node) -> Dictionary:
	var what := choice.trim_prefix(PREFIX)
	if what == "ask":
		var r := book.asks(slot, key)
		return {"text": book.named(String(r.get("ask", ""))), "asked": String(r.get("id", ""))}
	if what == "no":
		return {"text": book.words("refused"), "asked": ""}
	if what.begins_with("take:"):
		return {"text": book.words("taken" if book.take_asked(slot, what.trim_prefix("take:")) else "refused"), "asked": ""}
	var dp: Variant = lv.get(&"deeds_presenter") if lv != null else null
	var body := lv.get(&"player_actor") as Node3D if lv != null else null
	return {"asked": "", "text": String(book.say(slot, key, what.trim_prefix("say:"), {"pos": body.global_position if body != null and body.is_inside_tree() else Vector3.ZERO,
		"observers": (dp as ValleyDeedsPresenter).observers() if dp is ValleyDeedsPresenter and is_instance_valid(dp) else []}).get("text", ""))}


# ------------------------------------------------------------------ inside the Flagon (InnEvening: its own people, the valley parked behind the door)

const HOSTESS := "marta_quillfeather"
## Residents who appear both in the Sunken Flagon cast and in Belorgard's valley cast.
const INN_VALLEY_KEYS := {
	"marta": "marta_quillfeather",
	"wendel": "wendel_marsh",
	"odile": "odile_vane",
	"harl": "harl_tenpenny",
}
const SLATE_HINT_CHOICE := PREFIX + "inn_hint:the_slate:rusk"

static var _inn_said: Dictionary = {}          # the inn talk's last answer, for its menu


static func _inn_book_any(inn: Node) -> ValleyErrands:
	var lv := ValleyStories._behind_the_door(inn)
	if lv == null and inn != null and inn.has_meta(&"_parked_valley_override"):
		lv = inn.get_meta(&"_parked_valley_override") as Node
	if lv == null:
		return null
	var sess: Object = lv.get(&"session")
	var bd: Variant = sess.get(&"quest_board") if sess != null else null
	return (bd as ValleyQuestBoard).errand_book() if bd is ValleyQuestBoard else null


static func _inn_npc_key(inn: Node, npc: int) -> String:
	var bubble: Object = inn.get(&"bubble")
	var st: Object = bubble.get(&"store") if bubble != null else null
	if st == null or npc == 0:
		return ""
	return String((st.get(&"extra") as Dictionary).get(npc, {}).get("key", ""))


static func _inn_book(inn: Node, npc: int) -> ValleyErrands:
	var book := _inn_book_any(inn)
	if book == null:
		return null
	var ikey := _inn_npc_key(inn, npc)
	return book if INN_VALLEY_KEYS.has(ikey) else null


## Mirrors active valley errands (e.g. Marta's "A Slate at the Flagon") into the inn scene's own PlayerQuestLog so the
## Journal (J) and HUD tracker show them immediately inside the Flagon as well as back in Belorgard (D3).
static func sync_inn_quest_log(inn: Node) -> void:
	if inn == null:
		return
	var book := _inn_book_any(inn)
	var ql: PlayerQuestLog = inn.get(&"quest_log") as PlayerQuestLog
	if book == null or ql == null or book.session == null or book.session.quest_log == null:
		return
	var slot := int(inn.get(&"local_slot"))
	ql.ensure_slot(slot)
	var vql: PlayerQuestLog = book.session.quest_log
	var tick := int(inn.bubble.store.tick) if inn.get(&"bubble") != null and inn.bubble.get(&"store") != null else 0
	for r: Dictionary in book.asked_rows():
		var eid := String(r.get("id", ""))
		var st := book.asked_state(slot, eid)
		if st.is_empty() or st.has("done"):
			continue
		var qid := ValleyErrands.quest_id_of(eid)
		var qrec := book.quest_of(r)
		var ve := vql.get_entry(slot, qid)
		var obj := String(ve.get("objective", book.named(String(r.get("objective", "")))))
		var surfs: Dictionary = (qrec.get("surfaces", {}) as Dictionary).duplicate(true)
		surfs["objective"] = obj
		qrec["surfaces"] = surfs
		if ql.get_entry(slot, qid).is_empty():
			ql.accept_quest(slot, qrec, tick)
			ql.set_objective(slot, qid, obj)
		else:
			ql.set_objective(slot, qid, obj)


static func _rusk_slate_active(book: ValleyErrands, slot: int) -> bool:
	if book == null:
		return false
	var st := book.asked_state(slot, "the_slate")
	return not st.is_empty() and not st.has("done")


## A regular's answer `resp` in the Flagon, with their resident errand (Marta, Wendel, Odile, Harl) or Watchman Rusk's
## contextual pointer for Marta's unpaid watch slate ("the_slate").
static func inn_decorate(inn: Node, resp: Dictionary) -> Dictionary:
	var npc := int(resp.get("npc", 0))
	if bool(resp.get("closed", false)):
		return resp
	var ikey := _inn_npc_key(inn, npc)
	var slot := int(inn.get(&"local_slot"))
	var book := _inn_book_any(inn)
	if book == null:
		return resp
	if ikey == "rusk" and _rusk_slate_active(book, slot):
		var out := resp.duplicate(true)
		var menu: Array = (out.get("menu", []) as Array).duplicate(true)
		if not menu.any(func(r: Dictionary) -> bool: return String(r.get("id", "")) == SLATE_HINT_CHOICE):
			var garren := book.named("{garren_pike}")
			menu.push_front({"id": SLATE_HINT_CHOICE, "label": ScreenWords.w("valley.errand.rusk_ask_slate", {"garren": garren})})
			out["menu"] = menu
		_inn_said = out
		return out
	if not INN_VALLEY_KEYS.has(ikey):
		return resp
	var vkey := String(INN_VALLEY_KEYS[ikey])
	var greets := (resp.get("lines", []) as Array).any(func(l: Dictionary) -> bool: return String(l.get("kind", "")) == "greet")
	_inn_said = PlaceAskerTalk.decorate(book.session, slot, vkey, _decorated(book, slot, vkey, resp.duplicate(true), npc, greets), greets)
	return _inn_said


static func inn_answer(inn: Node, npc: int, choice: String) -> Dictionary:
	var book := _inn_book_any(inn)
	if book == null:
		return _inn_said
	var slot := int(inn.get(&"local_slot"))
	var ikey := _inn_npc_key(inn, npc)
	if choice == SLATE_HINT_CHOICE and ikey == "rusk":
		var garren := book.named("{garren_pike}")
		var reply := ScreenWords.w("valley.errand.rusk_reply_slate", {"garren": garren})
		var ql: PlayerQuestLog = inn.get(&"quest_log") as PlayerQuestLog
		if ql != null:
			var entry := ql.accepted_entry(slot, ValleyErrands.quest_id_of("the_slate"))
			if not entry.is_empty():
				var note := ScreenWords.w("valley.errand.rusk_note_slate", {"garren": garren})
				var notes: Array = entry.get("notes", [])
				if not (note in notes):
					notes.append(note)
		var out_r := _inn_said.duplicate(true)
		out_r["lines"] = [{"who": npc, "text": reply, "kind": "errand"}]
		out_r["menu"] = (out_r.get("menu", []) as Array).filter(func(r: Dictionary) -> bool: return String(r.get("id", "")) != SLATE_HINT_CHOICE)
		_inn_said = out_r
		return out_r
	if not INN_VALLEY_KEYS.has(ikey):
		return _inn_said
	var vkey := String(INN_VALLEY_KEYS[ikey])
	if choice.begins_with(PlaceAskerTalk.PREFIX):
		var said := PlaceAskerTalk.said(book.session, slot, vkey, choice)
		if not said.is_empty():
			_inn_said = _inn_said.duplicate(true)
			_inn_said["lines"] = [{"who": npc, "text": said["text"], "kind": "errand"}]
			_inn_said["menu"] = PlaceAskerTalk.rows(book.session, slot, vkey, _inn_said.get("menu", []), String(said["asked"]))
		return _inn_said
	var got := _answer(book, slot, vkey, choice, null)
	if choice.begins_with(PREFIX + "take:"):
		var eid := choice.trim_prefix(PREFIX + "take:")
		if not book.asked_state(slot, eid).is_empty():
			sync_inn_quest_log(inn)
			var ql2: PlayerQuestLog = inn.get(&"quest_log") as PlayerQuestLog
			var qid := ValleyErrands.quest_id_of(eid)
			if ql2 != null:
				ql2.pin_quest(slot, qid)
			var r := book.row(eid)
			var hud_v: Variant = inn.get(&"hud")
			if hud_v != null and is_instance_valid(hud_v) and hud_v.has_method(&"add_caption"):
				hud_v.call(&"add_caption", "%s — %s" % [String(r.get("title", ScreenWords.w("valley.errand.default_title"))), book.named(String(r.get("objective", "")))], "deed")
	var out := _inn_said.duplicate(true)
	out["lines"] = [{"who": npc, "text": _bare(String(got["text"])), "kind": "errand"}]
	out["menu"] = _rows(book, slot, vkey, out.get("menu", []), String(got["asked"]))
	_inn_said = out
	return out

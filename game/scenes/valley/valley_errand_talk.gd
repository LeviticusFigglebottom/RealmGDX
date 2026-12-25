class_name ValleyErrandTalk
extends RefCounted
## A resident's errand in his or her own talk (cloud MQ, docs/cloud/mq/GENERATED.md): on opening, whoever wants something says so,
## or tells what came of what he did for them; the rows ask, take, and say what there is to say to this person for the errands
## in hand. The rules and the state are ValleyErrands' (data/quests/errands.json). Per player slot; no state of its own.

const PREFIX := "errand:"


static func _book(talk: Object) -> ValleyErrands:
	var zzt := Time.get_ticks_usec()
	var s: Object = talk.call(&"_session")
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd _book:12")
	var bd: Variant = s.get(&"quest_board") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd _book:13")
	return (bd as ValleyQuestBoard).errand_book() if bd is ValleyQuestBoard else null


## ValleyTalk._decorate.
static func decorate(talk: Object, out: Dictionary, npc: int, opening: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var book := _book(talk)
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd decorate:19")
	var key := String(talk.get(&"talking_key"))
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd decorate:20")
	if book == null or key == "" or bool(out.get("closed", false)):
		return out
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd decorate:22")
	return _decorated(book, int(talk.get(&"player_slot")), key, out, npc, opening)


static func _decorated(book: ValleyErrands, slot: int, key: String, out: Dictionary, npc: int, opening: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if opening:
		var say := String(book.sequel(slot, key).get("text", ""))
		var r := book.asks(slot, key)
		if say == "" and not r.is_empty():
			say = book.named(String(r["hook"]))
		if say != "":
			var lines: Array = out.get("lines", [])
			lines.append({"who": npc, "text": _bare(say), "kind": "errand"})
			out["lines"] = lines
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd _decorated:35")
	if not (out.get("menu", []) as Array).any(func(r: Dictionary) -> bool: return String(r.get("id", "")).begins_with(PREFIX)):       # `choose` has put its own there
		out["menu"] = _rows(book, slot, key, out.get("menu", []), "")
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd _decorated:37")
	return out


## The talk panel puts the speaker's words in quotes itself: a line that is all speech goes without its own.
static func _bare(t: String) -> String:
	var zzt := Time.get_ticks_usec()
	return t.trim_prefix("\"").trim_suffix("\"") if t.count("\"") == 2 and t.begins_with("\"") and t.ends_with("\"") else t


## The menu with this person's errand rows first. `asked`: the errand just explained, to be taken or not.
static func _rows(book: ValleyErrands, slot: int, key: String, menu_in: Array, asked: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var menu: Array = []
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd _rows:48")
	for x: Dictionary in book.sayings(slot, key):
		menu.append({"id": PREFIX + "say:" + String(x["id"]), "label": String(x["label"])})
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd _rows:50")
	if asked != "":
		menu.append({"id": PREFIX + "take:" + asked, "label": book.words("take")})
		menu.append({"id": PREFIX + "no", "label": book.words("no")})
	elif not book.asks(slot, key).is_empty():
		menu.append({"id": PREFIX + "ask", "label": book.words("what")})
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd _rows:55")
	menu.append_array(menu_in.filter(func(r: Dictionary) -> bool: return not String(r.get("id", "")).begins_with(PREFIX)))
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd _rows:56")
	return menu


## ValleyTalk._scene_choice.
static func choose(talk: Object, choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var book := _book(talk)
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd choose:62")
	var svc: Object = talk.call(&"_service")
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd choose:63")
	var npc := int(talk.get(&"talking"))
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd choose:64")
	if book == null or svc == null or npc == 0:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd choose:66")
	var slot := int(talk.get(&"player_slot"))
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd choose:67")
	var key := String(talk.get(&"talking_key"))
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd choose:68")
	var got := _answer(book, slot, key, choice, talk.get(&"host") as Node)
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd choose:69")
	var text := String(got["text"])
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd choose:70")
	if text == "":
		return {}
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd choose:72")
	var pid := int(talk.call(&"_player_person"))
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd choose:73")
	var c: Dictionary = DialogueContext.build(talk.call(&"_store"), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd choose:74")
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd choose:75")
	return {"npc": npc, "player": pid, "speaker": talk.call(&"_giver_name", npc), "lines": [{"who": npc, "text": _bare(text), "kind": "errand"}],
		"menu": _rows(book, slot, key, svc.call(&"_menu", pid, npc, c, sess), String(got["asked"])), "closed": false, "outcome": "errand"}


## What the errand row `choice` is answered with: {text, asked: the errand just explained}.
static func _answer(book: ValleyErrands, slot: int, key: String, choice: String, lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var what := choice.trim_prefix(PREFIX)
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd _answer:82")
	if what == "ask":
		var r := book.asks(slot, key)
		return {"text": book.named(String(r.get("ask", ""))), "asked": String(r.get("id", ""))}
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd _answer:85")
	if what == "no":
		return {"text": book.words("refused"), "asked": ""}
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd _answer:87")
	if what.begins_with("take:"):
		return {"text": book.words("taken" if book.take_asked(slot, what.trim_prefix("take:")) else "refused"), "asked": ""}
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd _answer:89")
	var dp: Variant = lv.get(&"deeds_presenter") if lv != null else null
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd _answer:90")
	var body := lv.get(&"player_actor") as Node3D if lv != null else null
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd _answer:91")
	return {"asked": "", "text": String(book.say(slot, key, what.trim_prefix("say:"), {"pos": body.global_position if body != null and body.is_inside_tree() else Vector3.ZERO,
		"observers": (dp as ValleyDeedsPresenter).observers() if dp is ValleyDeedsPresenter and is_instance_valid(dp) else []}).get("text", ""))}


# ------------------------------------------------------------------ inside the Flagon (InnEvening: its own people, the valley parked behind the door)

const HOSTESS := "marta_quillfeather"

static var _inn_said: Dictionary = {}          # the inn talk's last answer, for its menu


static func _inn_book(inn: Node, npc: int) -> ValleyErrands:
	var zzt := Time.get_ticks_usec()
	var lv := ValleyStories._behind_the_door(inn)
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd _inn_book:104")
	var bubble: Object = inn.get(&"bubble")
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd _inn_book:105")
	if lv == null or bubble == null or npc != int(bubble.get(&"store").call(&"person_by_key", &"marta")):
		return null
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd _inn_book:107")
	return (lv.get(&"session").quest_board as ValleyQuestBoard).errand_book()


## The hostess's answer `resp` in her own house, with her errand on it. She says it on the greeting.
static func inn_decorate(inn: Node, resp: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var npc := int(resp.get("npc", 0))
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd inn_decorate:113")
	var book := _inn_book(inn, npc)
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd inn_decorate:114")
	if book == null or bool(resp.get("closed", false)):
		return resp
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd inn_decorate:116")
	var greets := (resp.get("lines", []) as Array).any(func(l: Dictionary) -> bool: return String(l.get("kind", "")) == "greet")
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd inn_decorate:117")
	_inn_said = _decorated(book, int(inn.get(&"local_slot")), HOSTESS, resp.duplicate(true), npc, greets)
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd inn_decorate:118")
	return _inn_said


static func inn_answer(inn: Node, npc: int, choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var book := _inn_book(inn, npc)
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd inn_answer:123")
	if book == null:
		return _inn_said
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd inn_answer:125")
	var slot := int(inn.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd inn_answer:126")
	var got := _answer(book, slot, HOSTESS, choice, null)
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd inn_answer:127")
	var out := _inn_said.duplicate()
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd inn_answer:128")
	out["lines"] = [{"who": npc, "text": _bare(String(got["text"])), "kind": "errand"}]
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd inn_answer:129")
	out["menu"] = _rows(book, slot, HOSTESS, out.get("menu", []), String(got["asked"]))
	zzt = LoadTrace.zz(zzt, "valley_errand_talk.gd inn_answer:130")
	return out

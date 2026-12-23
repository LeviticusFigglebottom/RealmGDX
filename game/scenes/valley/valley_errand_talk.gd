class_name ValleyErrandTalk
extends RefCounted
## A resident's errand in his or her own talk (cloud MQ, docs/cloud/mq/GENERATED.md): on opening, whoever wants something says so,
## or tells what came of what he did for them; the rows ask, take, and say what there is to say to this person for the errands
## in hand. The rules and the state are ValleyErrands' (data/quests/errands.json). Per player slot; no state of its own.

const PREFIX := "errand:"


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
	return _decorated(book, int(talk.get(&"player_slot")), key, out, npc, opening)


static func _decorated(book: ValleyErrands, slot: int, key: String, out: Dictionary, npc: int, opening: bool) -> Dictionary:
	if opening:
		var say := String(book.sequel(slot, key).get("text", ""))
		var r := book.asks(slot, key)
		var greater := (out.get("menu", []) as Array).any(func(x: Dictionary) -> bool: return String(x.get("id", "")).begins_with(WishPleas.ROW)) \
			or (out.get("lines", []) as Array).any(func(l: Dictionary) -> bool: return l.has("wish"))      # one thing asked in a greeting: the row stays
		if say == "" and not r.is_empty() and not greater:
			say = book.named(String(r["hook"]))
		if say != "":
			var lines: Array = out.get("lines", [])
			lines.append({"who": npc, "text": _bare(say), "kind": "errand"})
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
		menu.append({"id": PREFIX + "ask", "label": book.words("what")})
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
	var got := _answer(book, slot, key, choice, talk.get(&"host") as Node)
	var text := String(got["text"])
	if text == "":
		return {}
	var pid := int(talk.call(&"_player_person"))
	var c: Dictionary = DialogueContext.build(talk.call(&"_store"), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
	return {"npc": npc, "player": pid, "speaker": talk.call(&"_giver_name", npc), "lines": [{"who": npc, "text": _bare(text), "kind": "errand"}],
		"menu": _rows(book, slot, key, svc.call(&"_menu", pid, npc, c, sess), String(got["asked"])), "closed": false, "outcome": "errand"}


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

static var _inn_said: Dictionary = {}          # the inn talk's last answer, for its menu


static func _inn_book(inn: Node, npc: int) -> ValleyErrands:
	var lv := ValleyStories._behind_the_door(inn)
	var bubble: Object = inn.get(&"bubble")
	if lv == null or bubble == null or npc != int(bubble.get(&"store").call(&"person_by_key", &"marta")):
		return null
	return (lv.get(&"session").quest_board as ValleyQuestBoard).errand_book()


## The hostess's answer `resp` in her own house, with her errand on it. She says it on the greeting.
static func inn_decorate(inn: Node, resp: Dictionary) -> Dictionary:
	var npc := int(resp.get("npc", 0))
	var book := _inn_book(inn, npc)
	if book == null or bool(resp.get("closed", false)):
		return resp
	var greets := (resp.get("lines", []) as Array).any(func(l: Dictionary) -> bool: return String(l.get("kind", "")) == "greet")
	_inn_said = _decorated(book, int(inn.get(&"local_slot")), HOSTESS, resp.duplicate(true), npc, greets)
	return _inn_said


static func inn_answer(inn: Node, npc: int, choice: String) -> Dictionary:
	var book := _inn_book(inn, npc)
	if book == null:
		return _inn_said
	var slot := int(inn.get(&"local_slot"))
	var got := _answer(book, slot, HOSTESS, choice, null)
	var out := _inn_said.duplicate()
	out["lines"] = [{"who": npc, "text": _bare(String(got["text"])), "kind": "errand"}]
	out["menu"] = _rows(book, slot, HOSTESS, out.get("menu", []), String(got["asked"]))
	return out

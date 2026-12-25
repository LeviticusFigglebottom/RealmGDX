class_name ValleyTeachers
extends RefCounted
## Cloud SK (docs/cloud/sk/reach/teachers.md): the townspeople who teach a skill, asked in their own talk, and the books
## that teach one, read from the pack or where they stand. The rules are SkillTeachers' and SkillBook's; this is the row
## in the talk, the card, the purse and the clock. Nothing tells of them: a player who talks to people finds them.
## A ValleyLife provider ("teachers") only so that a valley has one of it. Per player slot (lv.local_slot).

const PROVIDER := "teachers"
const ASK := "teach:"
const SEEN_M := 5.0

var last_line := ""                # tests: the last thing said to the player
var _card: InteractionCardPresenter = null
var _step := ""                    # "lesson" | "book"
var _key := ""
var _skill := ""
var _book := ""


static func of(lv: Node) -> ValleyTeachers:
	var _qt := ValleyLife.QB()
	var _qr: ValleyTeachers = of_q66(lv)
	ValleyLife.QE("valley_teachers.of", _qt)
	return _qr


static func of_q66(lv: Node) -> ValleyTeachers:
	var vl := ValleyLife.of(lv)
	return vl.provider(PROVIDER) as ValleyTeachers if vl != null else null


static func _session(lv: Node) -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = _session_q66(lv)
	ValleyLife.QE("valley_teachers._session", _qt)
	return _qr


static func _session_q66(lv: Node) -> Object:
	return lv.get(&"session") as Object if lv != null else null


static func _book_of(lv: Node) -> SkillBook:
	var _qt := ValleyLife.QB()
	var _qr: SkillBook = _book_of_q66(lv)
	ValleyLife.QE("valley_teachers._book_of", _qt)
	return _qr


static func _book_of_q66(lv: Node) -> SkillBook:
	var b := LoreSk.book(_session(lv))
	return b if b != null and b.has_slot(int(lv.get(&"local_slot"))) else null


static func _store(lv: Node) -> PersonStore:
	var _qt := ValleyLife.QB()
	var _qr: PersonStore = _store_q66(lv)
	ValleyLife.QE("valley_teachers._store", _qt)
	return _qr


static func _store_q66(lv: Node) -> PersonStore:
	var d: ValleyDeeds = _session(lv).get(&"deeds") as ValleyDeeds
	return d.ensure() as PersonStore if d != null else null


# ------------------------------------------------------------------ who they are to him

## Alive, and not gone to the war with the levy (RealmWatch writes `away` on the person).
static func _here(st: PersonStore, key: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _here_q66(st, key)
	ValleyLife.QE("valley_teachers._here", _qt)
	return _qr


static func _here_q66(st: PersonStore, key: String) -> bool:
	var id := int(st.person_by_key(StringName(key)))
	var p: Dictionary = st.persons.get(id, {})
	return not p.is_empty() and (int(p["flags"]) & PersonStore.E.P_ALIVE) != 0 and not (st.extra.get(id, {}) as Dictionary).has("away")


## How `key` stands to this player for a lesson out of `row`, as SkillTeachers.check asks it.
static func _terms(lv: Node, key: String, row: Dictionary, level: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _terms_q66(lv, key, row, level)
	ValleyLife.QE("valley_teachers._terms", _qt)
	return _qr


static func _terms_q66(lv: Node, key: String, row: Dictionary, level: int) -> Dictionary:
	var s := _session(lv)
	var slot := int(lv.get(&"local_slot"))
	var st := _store(lv)
	var law := ValleyLaw.of(s)
	var f: Dictionary = row.get("favour", {})
	return {"key": key, "level": level, "wanted": law != null and bool(law.record(slot)["wanted"]),
		"regard": st.opinion(int(st.person_by_key(StringName(key))), ValleyTalk.of(lv)._player_person()),
		"day": SkillTeachers.day_of(int((s.get(&"chronicle") as Object).call(&"get_tick"))), "coin": _coin(lv),
		"goods": StationCraft.flora_count(s, slot, String(f["flora"])) if not f.is_empty() else 0}


static func _coin(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _coin_q66(lv)
	ValleyLife.QE("valley_teachers._coin", _qt)
	return _qr


static func _coin_q66(lv: Node) -> int:
	return int((_session(lv).get(&"surfaces") as Object).call(&"coin_of", int(lv.get(&"local_slot"))))


## The rows of a menu for what `key` can still teach him: [{id, text}].
static func _asks(lv: Node, key: String) -> Array[Dictionary]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Dictionary] = _asks_q66(lv, key)
	ValleyLife.QE("valley_teachers._asks", _qt)
	return _qr


static func _asks_q66(lv: Node, key: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var b := _book_of(lv)
	var st := _store(lv) if b != null else null
	if st == null:
		return out
	for t: Dictionary in SkillTeachers.taught_by(key, func(k: String) -> bool: return _here(st, k)):
		var row: Dictionary = t["row"]
		var skill := String(row["skill"])
		if float(b.lesson_would(int(lv.get(&"local_slot")), skill, int(t["level"]), float(row["xp"]))["gained"]) > 0.0:
			out.append({"id": ASK + skill, "text": SkillTeachers.word("skills.%s.ask" % skill)})
	return out


# ------------------------------------------------------------------ the talk

## ValleyTalk._decorate's hook: before the farewell, what this person can still teach him.
static func talk_decorate(talk: ValleyTalk, out: Dictionary, npc: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = talk_decorate_q66(talk, out, npc)
	ValleyLife.QE("valley_teachers.talk_decorate", _qt)
	return _qr


static func talk_decorate_q66(talk: ValleyTalk, out: Dictionary, npc: int) -> Dictionary:
	if npc == 0 or bool(out.get("closed", false)):
		return out
	var menu: Array = (out.get("menu", []) as Array).duplicate()
	if menu.any(func(r: Dictionary) -> bool: return String(r["id"]) == "family:back" or String(r["id"]).begins_with(ASK)):
		return out
	var at := menu.size()
	for i in menu.size():
		if String((menu[i] as Dictionary).get("id", "")) == "farewell":
			at = i
			break
	for r: Dictionary in _asks(talk.host, talk._resident_key(npc)):
		menu.insert(at, {"id": r["id"], "label": r["text"]})
		at += 1
	out["menu"] = menu
	return out


## ValleyTalk._scene_choice's hook: the talk closes and the lesson's card opens in its place.
static func talk_choice(talk: ValleyTalk, choice: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = talk_choice_q66(talk, choice)
	ValleyLife.QE("valley_teachers.talk_choice", _qt)
	return _qr


static func talk_choice_q66(talk: ValleyTalk, choice: String) -> Dictionary:
	var key := talk._resident_key(talk.talking)
	(func() -> void:
		talk.close()
		open_lesson(talk.host, key, choice.trim_prefix(ASK))).call_deferred()
	return {"npc": talk.talking, "player": talk._player_person(), "speaker": talk._giver_name(talk.talking), "lines": [], "menu": [], "closed": true, "outcome": "lesson"}


## The healer's own card (ValleyNeeds) has the interact key as often as her talk: the same rows there while she stands
## before him (her door's card opens without her too).
static func healer_rows(lv: Node, key: String) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = healer_rows_q66(lv, key)
	ValleyLife.QE("valley_teachers.healer_rows", _qt)
	return _qr


static func healer_rows_q66(lv: Node, key: String) -> Array:
	var ai: Variant = lv.get(&"ai_director") if lv != null else null
	var res: ValleyResidents = (ai as Object).get(&"residents") as ValleyResidents if ai != null and is_instance_valid(ai) else null
	var a := res.agent(key) if res != null else null
	var me: Variant = lv.get(&"player_actor") if lv != null else null
	if a == null or not a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] or me == null or (me as Node3D).global_position.distance_to(a.pos) > SEEN_M:
		return []
	return _asks(lv, key).map(func(r: Dictionary) -> Dictionary: return {"id": r["id"], "text": r["text"], "enabled": true, "hint": ""})


# ------------------------------------------------------------------ the lesson's card

static func open_lesson(lv: Node, key: String, skill: String) -> void:
	var _qt := ValleyLife.QB()
	open_lesson_q66(lv, key, skill)
	ValleyLife.QE("valley_teachers.open_lesson", _qt)


static func open_lesson_q66(lv: Node, key: String, skill: String) -> void:
	var me := of(lv)
	if me == null or _book_of(lv) == null:
		return
	me._key = key
	me._skill = skill
	me._show_lesson(lv)


## {row, level, terms, check} of the lesson the card is about; {} when nobody gives it (any more).
func _offer(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _offer_q66(lv)
	ValleyLife.QE("valley_teachers._offer", _qt)
	return _qr


func _offer_q66(lv: Node) -> Dictionary:
	var st := _store(lv)
	for t: Dictionary in SkillTeachers.taught_by(_key, func(k: String) -> bool: return _here(st, k)):
		var row: Dictionary = t["row"]
		if String(row["skill"]) == _skill:
			var p := _terms(lv, _key, row, int(t["level"]))
			return {"row": row, "terms": p, "check": SkillTeachers.check(_book_of(lv), int(lv.get(&"local_slot")), row, p)}
	return {}


func _show_lesson(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_show_lesson_q66(lv)
	ValleyLife.QE("valley_teachers._show_lesson", _qt)


func _show_lesson_q66(lv: Node) -> void:
	var o := _offer(lv)
	if o.is_empty():
		return
	var b := _book_of(lv)
	var c: Dictionary = o["check"]
	var row: Dictionary = o["row"]
	var why := String(c["reason"])
	var own := "skills.%s." % _skill
	var body := SkillTeachers.word(own + "says")
	if not why in ["", "broke"]:
		body = SkillTeachers.word(own + why)
		body = body if body != "" else SkillTeachers.word("refuse." + why)
	var time := SkillTeachers.time_words(int(c["minutes"]))
	var choices: Array = []
	if why in ["", "broke"]:
		var cost := SkillTeachers.word("cost", {"price": c["price_cp"], "coin": SkillTeachers.word("coin"), "time": time})
		choices.append({"id": "learn", "text": SkillTeachers.word("learn"), "enabled": bool(c["ok"]),
			"hint": cost.substr(0, 1).to_upper() + cost.substr(1) + (" " + SkillTeachers.word("refuse.broke") if why == "broke" else "")})
		var f: Dictionary = row.get("favour", {})
		if not f.is_empty():
			choices.append({"id": "favour", "enabled": bool(c["in_kind"]),
				"text": SkillTeachers.word("favour", {"count": int(f["count"]), "goods": SkillTeachers.word("goods." + String(f["flora"]))}),
				"hint": SkillTeachers.word("favour_hint", {"time": time.substr(0, 1).to_upper() + time.substr(1)}) if bool(c["in_kind"]) else SkillTeachers.word("favour_short", {"have": (o["terms"] as Dictionary)["goods"], "count": int(f["count"])})})
	choices.append({"id": "leave", "text": SkillTeachers.word("leave"), "enabled": true, "hint": ""})
	var top := int(c["top"])
	var facts: Array = [{"k": SkillTeachers.word("regard"), "v": String((SkillTeachers.words()["bands"] as Array)[SkillTeachers.band_of(int((o["terms"] as Dictionary)["regard"]))])},
		{"k": SkillTeachers.word("reach"), "v": SkillTeachers.word("reach_v" if top >= int((o["terms"] as Dictionary)["level"]) else "reach_limit", {"top": top, "level": c["now"]})}]
	if why in ["", "broke"]:
		facts.append({"k": SkillTeachers.word("after"), "v": SkillTeachers.word("after_v", {"level": c["after"]})})
	facts.append({"k": SkillTeachers.word("purse"), "v": "%d %s" % [_coin(lv), SkillTeachers.word("coin")]})
	_present(lv, "lesson", {"title": _name_of(lv), "subtitle": SkillTeachers.word("subtitle", {"skill": b.word("skills", _skill)}), "body": body, "choices": choices, "facts": facts})


func _name_of(lv: Node) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _name_of_q66(lv)
	ValleyLife.QE("valley_teachers._name_of", _qt)
	return _qr


func _name_of_q66(lv: Node) -> String:
	var st := _store(lv)
	return String(st.display_name(int(st.person_by_key(StringName(_key)))))


## Paid, taught, and the hours gone. The offer is asked for again: a card stands open while the day moves.
func _learn(lv: Node, in_kind: bool) -> void:
	var _qt := ValleyLife.QB()
	_learn_q66(lv, in_kind)
	ValleyLife.QE("valley_teachers._learn", _qt)


func _learn_q66(lv: Node, in_kind: bool) -> void:
	var o := _offer(lv)
	if o.is_empty() or not bool((o["check"] as Dictionary)["in_kind" if in_kind else "ok"]):
		_show_lesson(lv)
		return
	var s := _session(lv)
	var slot := int(lv.get(&"local_slot"))
	var row: Dictionary = o["row"]
	if in_kind:
		StationCraft.take_flora(s, slot, String(row["favour"]["flora"]), int(row["favour"]["count"]))
	else:
		(s.get(&"surfaces") as Object).call(&"credit_coin", slot, -int((o["check"] as Dictionary)["price_cp"]))
		(s.get(&"purse") as Object).call(&"reconcile", slot)
	SkillTeachers.give(_book_of(lv), slot, row, o["terms"])
	ValleyLawLife.pass_minutes(lv, int(row["minutes"]))
	_say(lv, SkillTeachers.word("skills.%s.done" % _skill, {"name": _name_of(lv)}))


# ------------------------------------------------------------------ books

## The page of a book that teaches a skill, out of the pack, off a quick key or (`on_shelf`) where it stands. False when
## `book_id` is none.
static func open_book(lv: Node, book_id: String, on_shelf := false) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = open_book_q66(lv, book_id, on_shelf)
	ValleyLife.QE("valley_teachers.open_book", _qt)
	return _qr


static func open_book_q66(lv: Node, book_id: String, on_shelf := false) -> bool:
	var me := of(lv)
	if me == null or book_id == "" or _book_of(lv) == null:
		return false
	var orch: Variant = lv.get(&"hud_orchestrator")      # the pack he took it from is put away
	if orch != null and is_instance_valid(orch) and bool((orch as Object).call(&"is_any_modal_open")):
		(orch as Object).call(&"close_screens")
	me._show_book(lv, book_id, on_shelf)
	return true


static func shelf_prompt(book_id: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = shelf_prompt_q66(book_id)
	ValleyLife.QE("valley_teachers.shelf_prompt", _qt)
	return _qr


static func shelf_prompt_q66(book_id: String) -> String:
	return SkillTeachers.word("book.prompt", {"title": SkillTeachers.word("book.names." + book_id)})


## The first book on `shelf` ("<home>:<piece>", HomeVisits asks) that he has not read, "" when there is none.
static func shelf_book(lv: Node, shelf: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = shelf_book_q66(lv, shelf)
	ValleyLife.QE("valley_teachers.shelf_book", _qt)
	return _qr


static func shelf_book_q66(lv: Node, shelf: String) -> String:
	var b := _book_of(lv)
	if b != null and not AwayTown.is_away(lv):
		for id: String in SkillTeachers.shelf(shelf):
			if not String(b.check_book(int(lv.get(&"local_slot")), id)["reason"]) in ["read_before", "unknown"]:
				return id
	return ""


func _show_book(lv: Node, book_id: String, on_shelf: bool) -> void:
	var _qt := ValleyLife.QB()
	_show_book_q66(lv, book_id, on_shelf)
	ValleyLife.QE("valley_teachers._show_book", _qt)


func _show_book_q66(lv: Node, book_id: String, on_shelf: bool) -> void:
	var b := _book_of(lv)
	var r := b.check_book(int(lv.get(&"local_slot")), book_id)
	if String(r["reason"]) == "unknown":
		return
	_book = book_id
	var asks := {"attr": b.word("attributes", String(r["attr"])), "min": int(r["min"]), "have": b.attr(int(lv.get(&"local_slot")), String(r["attr"]))}
	var no := ValleyMagicLife._no_reading(lv) if bool(r["ok"]) else String(r["reason"])
	_present(lv, "book", {"title": SkillTeachers.word("book.names." + _book), "subtitle": SkillTeachers.word("book.subtitle"),
		"body": SkillTeachers.word("book.pages." + _book),
		"facts": [{"k": SkillTeachers.word("book.teaches"), "v": b.word("skills", String(r["skill"]))}, {"k": SkillTeachers.word("book.asks"), "v": SkillTeachers.word("book.asks_v", asks)}],
		"choices": [{"id": "read", "text": SkillTeachers.word("book.read"), "enabled": no == "",
				"hint": SkillTeachers.word("book." + no, asks) if no != "" else SkillTeachers.word("book.shelf_hint" if on_shelf else "book.read_hint", {"time": SkillTeachers.time_words(int(r["minutes"]))})},
			{"id": "leave", "text": SkillTeachers.word("book.close"), "enabled": true, "hint": ""}]})


func _read(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_read_q66(lv)
	ValleyLife.QE("valley_teachers._read", _qt)


func _read_q66(lv: Node) -> void:
	var b := _book_of(lv)
	if ValleyMagicLife._no_reading(lv) != "":
		return
	var slot := int(lv.get(&"local_slot"))
	var c := b.check_book(slot, _book)
	if not bool(b.read_book(slot, _book)["ok"]):
		return
	ValleyLawLife.pass_minutes(lv, int(c["minutes"]))
	_say(lv, SkillTeachers.word("book.learned", {"work": b.word("skills", String(c["skill"]), "work")}))


# ------------------------------------------------------------------ the card

func _present(lv: Node, step: String, spec: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_present_q66(lv, step, spec)
	ValleyLife.QE("valley_teachers._present", _qt)


func _present_q66(lv: Node, step: String, spec: Dictionary) -> void:
	_step = step
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "TeachersCardPresenter"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice.bind(weakref(lv)))
		_card.dismissed.connect(func() -> void: _step = "")
	var orch: Variant = lv.get(&"hud_orchestrator")
	_card.bind(orch if orch != null and is_instance_valid(orch) else null, int(lv.get(&"local_slot")))
	spec["show_hints"] = true
	spec["realm_material"] = "manuscript"
	_card.present(spec)


func close_card() -> void:
	var _qt := ValleyLife.QB()
	close_card_q66()
	ValleyLife.QE("valley_teachers.close_card", _qt)


func close_card_q66() -> void:
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	_step = ""


func card() -> InteractionCardPresenter:
	var _qt := ValleyLife.QB()
	var _qr: InteractionCardPresenter = card_q66()
	ValleyLife.QE("valley_teachers.card", _qt)
	return _qr


func card_q66() -> InteractionCardPresenter:
	return _card if _card != null and is_instance_valid(_card) and _card.is_open() else null


func step() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = step_q66()
	ValleyLife.QE("valley_teachers.step", _qt)
	return _qr


func step_q66() -> String:
	return _step


func _on_choice(id: String, lv_ref: WeakRef) -> void:
	var _qt := ValleyLife.QB()
	_on_choice_q66(id, lv_ref)
	ValleyLife.QE("valley_teachers._on_choice", _qt)


func _on_choice_q66(id: String, lv_ref: WeakRef) -> void:
	var lv: Node = lv_ref.get_ref() as Node
	if lv == null or not is_instance_valid(lv):
		return
	close_card()
	match id:
		"learn", "favour":
			_learn(lv, id == "favour")
		"read":
			_read(lv)


func _say(lv: Node, line: String) -> void:
	var _qt := ValleyLife.QB()
	_say_q66(lv, line)
	ValleyLife.QE("valley_teachers._say", _qt)


func _say_q66(lv: Node, line: String) -> void:
	last_line = line
	var hud: Variant = lv.get(&"hud")
	if line != "" and hud != null and is_instance_valid(hud) and hud.has_method(&"show_toast"):
		hud.call(&"show_toast", line)

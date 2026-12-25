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
	var zzt := Time.get_ticks_usec()
	var vl := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd of:22")
	return vl.provider(PROVIDER) as ValleyTeachers if vl != null else null


static func _session(lv: Node) -> Object:
	var zzt := Time.get_ticks_usec()
	return lv.get(&"session") as Object if lv != null else null


static func _book_of(lv: Node) -> SkillBook:
	var zzt := Time.get_ticks_usec()
	var b := LoreSk.book(_session(lv))
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _book_of:31")
	return b if b != null and b.has_slot(int(lv.get(&"local_slot"))) else null


static func _store(lv: Node) -> PersonStore:
	var zzt := Time.get_ticks_usec()
	var d: ValleyDeeds = _session(lv).get(&"deeds") as ValleyDeeds
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _store:36")
	return d.ensure() as PersonStore if d != null else null


# ------------------------------------------------------------------ who they are to him

## Alive, and not gone to the war with the levy (RealmWatch writes `away` on the person).
static func _here(st: PersonStore, key: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var id := int(st.person_by_key(StringName(key)))
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _here:44")
	var p: Dictionary = st.persons.get(id, {})
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _here:45")
	return not p.is_empty() and (int(p["flags"]) & PersonStore.E.P_ALIVE) != 0 and not (st.extra.get(id, {}) as Dictionary).has("away")


## How `key` stands to this player for a lesson out of `row`, as SkillTeachers.check asks it.
static func _terms(lv: Node, key: String, row: Dictionary, level: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _terms:51")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _terms:52")
	var st := _store(lv)
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _terms:53")
	var law := ValleyLaw.of(s)
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _terms:54")
	var f: Dictionary = row.get("favour", {})
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _terms:55")
	return {"key": key, "level": level, "wanted": law != null and bool(law.record(slot)["wanted"]),
		"regard": st.opinion(int(st.person_by_key(StringName(key))), ValleyTalk.of(lv)._player_person()),
		"day": SkillTeachers.day_of(int((s.get(&"chronicle") as Object).call(&"get_tick"))), "coin": _coin(lv),
		"goods": StationCraft.flora_count(s, slot, String(f["flora"])) if not f.is_empty() else 0}


static func _coin(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return int((_session(lv).get(&"surfaces") as Object).call(&"coin_of", int(lv.get(&"local_slot"))))


## The rows of a menu for what `key` can still teach him: [{id, text}].
static func _asks(lv: Node, key: String) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _asks:68")
	var b := _book_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _asks:69")
	var st := _store(lv) if b != null else null
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _asks:70")
	if st == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _asks:72")
	for t: Dictionary in SkillTeachers.taught_by(key, func(k: String) -> bool: return _here(st, k)):
		var row: Dictionary = t["row"]
		var skill := String(row["skill"])
		if float(b.lesson_would(int(lv.get(&"local_slot")), skill, int(t["level"]), float(row["xp"]))["gained"]) > 0.0:
			out.append({"id": ASK + skill, "text": SkillTeachers.word("skills.%s.ask" % skill)})
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _asks:77")
	return out


# ------------------------------------------------------------------ the talk

## ValleyTalk._decorate's hook: before the farewell, what this person can still teach him.
static func talk_decorate(talk: ValleyTalk, out: Dictionary, npc: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if npc == 0 or bool(out.get("closed", false)):
		return out
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd talk_decorate:86")
	var menu: Array = (out.get("menu", []) as Array).duplicate()
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd talk_decorate:87")
	if menu.any(func(r: Dictionary) -> bool: return String(r["id"]) == "family:back" or String(r["id"]).begins_with(ASK)):
		return out
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd talk_decorate:89")
	var at := menu.size()
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd talk_decorate:90")
	for i in menu.size():
		if String((menu[i] as Dictionary).get("id", "")) == "farewell":
			at = i
			break
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd talk_decorate:94")
	for r: Dictionary in _asks(talk.host, talk._resident_key(npc)):
		menu.insert(at, {"id": r["id"], "label": r["text"]})
		at += 1
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd talk_decorate:97")
	out["menu"] = menu
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd talk_decorate:98")
	return out


## ValleyTalk._scene_choice's hook: the talk closes and the lesson's card opens in its place.
static func talk_choice(talk: ValleyTalk, choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var key := talk._resident_key(talk.talking)
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd talk_choice:104")
	(func() -> void:
		talk.close()
		open_lesson(talk.host, key, choice.trim_prefix(ASK))).call_deferred()
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd talk_choice:107")
	return {"npc": talk.talking, "player": talk._player_person(), "speaker": talk._giver_name(talk.talking), "lines": [], "menu": [], "closed": true, "outcome": "lesson"}


## The healer's own card (ValleyNeeds) has the interact key as often as her talk: the same rows there while she stands
## before him (her door's card opens without her too).
static func healer_rows(lv: Node, key: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = lv.get(&"ai_director") if lv != null else null
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd healer_rows:114")
	var res: ValleyResidents = (ai as Object).get(&"residents") as ValleyResidents if ai != null and is_instance_valid(ai) else null
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd healer_rows:115")
	var a := res.agent(key) if res != null else null
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd healer_rows:116")
	var me: Variant = lv.get(&"player_actor") if lv != null else null
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd healer_rows:117")
	if a == null or not a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] or me == null or (me as Node3D).global_position.distance_to(a.pos) > SEEN_M:
		return []
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd healer_rows:119")
	return _asks(lv, key).map(func(r: Dictionary) -> Dictionary: return {"id": r["id"], "text": r["text"], "enabled": true, "hint": ""})


# ------------------------------------------------------------------ the lesson's card

static func open_lesson(lv: Node, key: String, skill: String) -> void:
	var zzt := Time.get_ticks_usec()
	var me := of(lv)
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd open_lesson:126")
	if me == null or _book_of(lv) == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd open_lesson:128")
	me._key = key
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd open_lesson:129")
	me._skill = skill
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd open_lesson:130")
	me._show_lesson(lv)


## {row, level, terms, check} of the lesson the card is about; {} when nobody gives it (any more).
func _offer(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := _store(lv)
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _offer:136")
	for t: Dictionary in SkillTeachers.taught_by(_key, func(k: String) -> bool: return _here(st, k)):
		var row: Dictionary = t["row"]
		if String(row["skill"]) == _skill:
			var p := _terms(lv, _key, row, int(t["level"]))
			return {"row": row, "terms": p, "check": SkillTeachers.check(_book_of(lv), int(lv.get(&"local_slot")), row, p)}
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _offer:141")
	return {}


func _show_lesson(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var o := _offer(lv)
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _show_lesson:146")
	if o.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _show_lesson:148")
	var b := _book_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _show_lesson:149")
	var c: Dictionary = o["check"]
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _show_lesson:150")
	var row: Dictionary = o["row"]
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _show_lesson:151")
	var why := String(c["reason"])
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _show_lesson:152")
	var own := "skills.%s." % _skill
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _show_lesson:153")
	var body := SkillTeachers.word(own + "says")
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _show_lesson:154")
	if not why in ["", "broke"]:
		body = SkillTeachers.word(own + why)
		body = body if body != "" else SkillTeachers.word("refuse." + why)
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _show_lesson:157")
	var time := SkillTeachers.time_words(int(c["minutes"]))
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _show_lesson:158")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _show_lesson:159")
	if why in ["", "broke"]:
		var cost := SkillTeachers.word("cost", {"price": c["price_cp"], "coin": SkillTeachers.word("coin"), "time": time})
		choices.append({"id": "learn", "text": SkillTeachers.word("learn"), "enabled": bool(c["ok"]),
			"hint": cost.substr(0, 1).to_upper() + cost.substr(1) + (" " + SkillTeachers.word("refuse.broke") if why == "broke" else "")})
		var f: Dictionary = row.get("favour", {})
		if not f.is_empty():
			choices.append({"id": "favour", "enabled": bool(c["in_kind"]),
				"text": SkillTeachers.word("favour", {"count": int(f["count"]), "goods": SkillTeachers.word("goods." + String(f["flora"]))}),
				"hint": SkillTeachers.word("favour_hint", {"time": time.substr(0, 1).to_upper() + time.substr(1)}) if bool(c["in_kind"]) else SkillTeachers.word("favour_short", {"have": (o["terms"] as Dictionary)["goods"], "count": int(f["count"])})})
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _show_lesson:168")
	choices.append({"id": "leave", "text": SkillTeachers.word("leave"), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _show_lesson:169")
	var top := int(c["top"])
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _show_lesson:170")
	var facts: Array = [{"k": SkillTeachers.word("regard"), "v": String((SkillTeachers.words()["bands"] as Array)[SkillTeachers.band_of(int((o["terms"] as Dictionary)["regard"]))])},
		{"k": SkillTeachers.word("reach"), "v": SkillTeachers.word("reach_v" if top >= int((o["terms"] as Dictionary)["level"]) else "reach_limit", {"top": top, "level": c["now"]})}]
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _show_lesson:172")
	if why in ["", "broke"]:
		facts.append({"k": SkillTeachers.word("after"), "v": SkillTeachers.word("after_v", {"level": c["after"]})})
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _show_lesson:174")
	facts.append({"k": SkillTeachers.word("purse"), "v": "%d %s" % [_coin(lv), SkillTeachers.word("coin")]})
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _show_lesson:175")
	_present(lv, "lesson", {"title": _name_of(lv), "subtitle": SkillTeachers.word("subtitle", {"skill": b.word("skills", _skill)}), "body": body, "choices": choices, "facts": facts})


func _name_of(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	var st := _store(lv)
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _name_of:180")
	return String(st.display_name(int(st.person_by_key(StringName(_key)))))


## Paid, taught, and the hours gone. The offer is asked for again: a card stands open while the day moves.
func _learn(lv: Node, in_kind: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var o := _offer(lv)
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _learn:186")
	if o.is_empty() or not bool((o["check"] as Dictionary)["in_kind" if in_kind else "ok"]):
		_show_lesson(lv)
		return
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _learn:189")
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _learn:190")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _learn:191")
	var row: Dictionary = o["row"]
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _learn:192")
	if in_kind:
		StationCraft.take_flora(s, slot, String(row["favour"]["flora"]), int(row["favour"]["count"]))
	else:
		(s.get(&"surfaces") as Object).call(&"credit_coin", slot, -int((o["check"] as Dictionary)["price_cp"]))
		(s.get(&"purse") as Object).call(&"reconcile", slot)
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _learn:197")
	SkillTeachers.give(_book_of(lv), slot, row, o["terms"])
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _learn:198")
	ValleyLawLife.pass_minutes(lv, int(row["minutes"]))
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _learn:199")
	_say(lv, SkillTeachers.word("skills.%s.done" % _skill, {"name": _name_of(lv)}))


# ------------------------------------------------------------------ books

## The page of a book that teaches a skill, out of the pack, off a quick key or (`on_shelf`) where it stands. False when
## `book_id` is none.
static func open_book(lv: Node, book_id: String, on_shelf := false) -> bool:
	var zzt := Time.get_ticks_usec()
	var me := of(lv)
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd open_book:208")
	if me == null or book_id == "" or _book_of(lv) == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd open_book:210")
	var orch: Variant = lv.get(&"hud_orchestrator")      # the pack he took it from is put away
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd open_book:211")
	if orch != null and is_instance_valid(orch) and bool((orch as Object).call(&"is_any_modal_open")):
		(orch as Object).call(&"close_screens")
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd open_book:213")
	me._show_book(lv, book_id, on_shelf)
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd open_book:214")
	return true


static func shelf_prompt(book_id: String) -> String:
	var zzt := Time.get_ticks_usec()
	return SkillTeachers.word("book.prompt", {"title": SkillTeachers.word("book.names." + book_id)})


## The first book on `shelf` ("<home>:<piece>", HomeVisits asks) that he has not read, "" when there is none.
static func shelf_book(lv: Node, shelf: String) -> String:
	var zzt := Time.get_ticks_usec()
	var b := _book_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd shelf_book:224")
	if b != null and not AwayTown.is_away(lv):
		for id: String in SkillTeachers.shelf(shelf):
			if not String(b.check_book(int(lv.get(&"local_slot")), id)["reason"]) in ["read_before", "unknown"]:
				return id
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd shelf_book:228")
	return ""


func _show_book(lv: Node, book_id: String, on_shelf: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var b := _book_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _show_book:233")
	var r := b.check_book(int(lv.get(&"local_slot")), book_id)
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _show_book:234")
	if String(r["reason"]) == "unknown":
		return
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _show_book:236")
	_book = book_id
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _show_book:237")
	var asks := {"attr": b.word("attributes", String(r["attr"])), "min": int(r["min"]), "have": b.attr(int(lv.get(&"local_slot")), String(r["attr"]))}
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _show_book:238")
	var no := ValleyMagicLife._no_reading(lv) if bool(r["ok"]) else String(r["reason"])
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _show_book:239")
	_present(lv, "book", {"title": SkillTeachers.word("book.names." + _book), "subtitle": SkillTeachers.word("book.subtitle"),
		"body": SkillTeachers.word("book.pages." + _book),
		"facts": [{"k": SkillTeachers.word("book.teaches"), "v": b.word("skills", String(r["skill"]))}, {"k": SkillTeachers.word("book.asks"), "v": SkillTeachers.word("book.asks_v", asks)}],
		"choices": [{"id": "read", "text": SkillTeachers.word("book.read"), "enabled": no == "",
				"hint": SkillTeachers.word("book." + no, asks) if no != "" else SkillTeachers.word("book.shelf_hint" if on_shelf else "book.read_hint", {"time": SkillTeachers.time_words(int(r["minutes"]))})},
			{"id": "leave", "text": SkillTeachers.word("book.close"), "enabled": true, "hint": ""}]})


func _read(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var b := _book_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _read:249")
	if ValleyMagicLife._no_reading(lv) != "":
		return
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _read:251")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _read:252")
	var c := b.check_book(slot, _book)
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _read:253")
	if not bool(b.read_book(slot, _book)["ok"]):
		return
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _read:255")
	ValleyLawLife.pass_minutes(lv, int(c["minutes"]))
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _read:256")
	_say(lv, SkillTeachers.word("book.learned", {"work": b.word("skills", String(c["skill"]), "work")}))


# ------------------------------------------------------------------ the card

func _present(lv: Node, step: String, spec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	_step = step
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _present:263")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "TeachersCardPresenter"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice.bind(weakref(lv)))
		_card.dismissed.connect(func() -> void: _step = "")
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _present:269")
	var orch: Variant = lv.get(&"hud_orchestrator")
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _present:270")
	_card.bind(orch if orch != null and is_instance_valid(orch) else null, int(lv.get(&"local_slot")))
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _present:271")
	spec["show_hints"] = true
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _present:272")
	spec["realm_material"] = "manuscript"
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _present:273")
	_card.present(spec)


func close_card() -> void:
	var zzt := Time.get_ticks_usec()
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd close_card:279")
	_step = ""


func card() -> InteractionCardPresenter:
	var zzt := Time.get_ticks_usec()
	return _card if _card != null and is_instance_valid(_card) and _card.is_open() else null


func step() -> String:
	var zzt := Time.get_ticks_usec()
	return _step


func _on_choice(id: String, lv_ref: WeakRef) -> void:
	var zzt := Time.get_ticks_usec()
	var lv: Node = lv_ref.get_ref() as Node
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _on_choice:292")
	if lv == null or not is_instance_valid(lv):
		return
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _on_choice:294")
	close_card()
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _on_choice:295")
	match id:
		"learn", "favour":
			_learn(lv, id == "favour")
		"read":
			_read(lv)


func _say(lv: Node, line: String) -> void:
	var zzt := Time.get_ticks_usec()
	last_line = line
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _say:304")
	var hud: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "valley_teachers.gd _say:305")
	if line != "" and hud != null and is_instance_valid(hud) and hud.has_method(&"show_toast"):
		hud.call(&"show_toast", line)

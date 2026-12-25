class_name ValleyCompanionHeart
extends RefCounted
## What lies between a companion and the player (docs/cloud/x/companions.md, ledger P18, P19; LIFE_GAPS gap 5). Owned by
## ValleyCompanionLife (`heart`); numbers and words in data/progression/companion_friends.json, notes in
## CompanionParty.heart(slot) and the member's "grudge" (saved with the party, PROG).
##
##   - A wish: some days apart one companion asks for a thing that fits their nature (a measure for the granary, a purse
##     lifted, a night by a fire). One at a time. Yes gives his word and some days; the deed done raises the bond, the word
##     forgotten lowers it, no costs nothing, and what nobody answers is dropped.
##   - A grudge: each deed of his they cannot stomach and each word he broke is counted. One with the nature for it (the
##     honest who saw a crime nobody has named, the greedy who owe him no loyalty) shows it twice, a day apart: in their
##     own words, then on their card and from another companion's mouth. Until the night after he can have it out with
##     them, make it good, please them, or part ways. Then they go: to the captain of the watch with what they truly saw
##     (ValleyLaw.inform), or down the road with a share of his purse. They are in their old place again some days later.

const E := preload("res://people/people_enums.gd")
const TICK_S := 0.5

## Tests only, the planted faults: a grudge turns without a sign given; a kept word is not noticed.
static var planted_no_signs := false
static var planted_deaf := false

var _life: WeakRef = null
var life: ValleyCompanionLife:
	get:
		return _life.get_ref() as ValleyCompanionLife if _life != null else null
## What happened here: {kind, cid, ...}. Tests read it.
var events: Array = []


static func _num(section: String, key: String) -> int:
	var zzt := Time.get_ticks_usec()
	return ValleyFriends.num(section, key)


func _pick(lv: Node, slot: int, pool: String, lines: Array, cid: String, vars := {}) -> String:
	var zzt := Time.get_ticks_usec()
	return String(life.memory(lv).pick(slot, "heart." + pool, lines, {"speaker": cid.hash(), "tags": LineMemory.moment_of(lv)}).get("text", "")).format(vars)


## A line from one of the wish or grudge pools, said aloud by `cid`.
func _speak(lv: Node, slot: int, cid: String, nm: String, kind: String, section: String, key: String, vars := {}, sub := "") -> String:
	var zzt := Time.get_ticks_usec()
	var v: Variant = ValleyFriends.sec(section).get(key, [])
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _speak:42")
	var lines: Array = (v as Dictionary).get(sub, []) if v is Dictionary else v
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _speak:43")
	var said := _pick(lv, slot, "%s.%s%s" % [section, key, "." + sub if sub != "" else ""], lines, cid, vars)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _speak:44")
	life._say(lv, slot, cid, nm, kind, life._line("reaction_toast", "%s: \"%s\"") % [nm, said], null, said)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _speak:45")
	return said


static func _first(nm: String) -> String:
	var zzt := Time.get_ticks_usec()
	for w: String in nm.split(" ", false):
		if not (w in ["Ser", "Sister", "Brother", "Mistress", "Broker", "Caravaner", "Sergeant", "Warden", "Watchman", "Captain", "Goodwife"]):
			return w
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _first:52")
	return nm


func _note(lv: Node, slot: int, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	life._say(lv, slot, "", "", "heart", text, null)


func _journal(lv: Node, slot: int, title: String, body: String) -> void:
	var zzt := Time.get_ticks_usec()
	var law := ValleyLaw.of(lv.get(&"session") as Object)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _journal:61")
	if law != null:
		law._journal(slot, title, body)


static func pole(traits: Dictionary, name: String) -> int:
	var zzt := Time.get_ticks_usec()
	return roundi(CompanionParty._pole_strength(traits, name))


# ------------------------------------------------------------------ a wish

static func wish_row(id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for w: Dictionary in ValleyFriends.doc().get("wishes", []):
		if String(w["id"]) == id:
			return w
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd wish_row:75")
	return {}


## The wishes that fit somebody of these traits: one of its poles as strong as it asks (none named: anybody's).
static func fitting(traits: Dictionary) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd fitting:81")
	for w: Dictionary in ValleyFriends.doc().get("wishes", []):
		var poles: Dictionary = w["poles"]
		var fits := poles.is_empty()
		for p: String in poles:
			fits = fits or pole(traits, p) >= int(poles[p])
		if fits:
			out.append(String(w["id"]))
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd fitting:88")
	return out


## Whether a valley deed answers one of `wants` ("Kind" or "Kind:subkind prefix"): the one matching of a deed to a wish.
static func deed_fits(wants: Array, kind: String, sub: String) -> bool:
	var zzt := Time.get_ticks_usec()
	for w_v: Variant in wants:
		var w := String(w_v).split(":")
		if w[0] == kind and (w.size() < 2 or sub.begins_with(w[1])):
			return true
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd deed_fits:97")
	return false


func wish(cp: CompanionParty, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return cp.heart(slot).get("wish", {}) if cp != null else {}


func _can(lv: Node, row: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	if String(row.get("needs", "")) != "bandit":
		return true
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _can:107")
	var ce: Variant = lv.get(&"combat_encounters")
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _can:108")
	return ce is ValleyCombatEncounters and is_instance_valid(ce) and ((ce as ValleyCombatEncounters)._fighters as Array).any(
		func(f: Dictionary) -> bool: return String(f.get("kind", "")) == "bandit" and bool(f.get("alive", false)))


## Once in a while, by day and in peace, one of those beside him asks for something.
func _maybe_ask(lv: Node, cp: CompanionParty, slot: int, day: int, minute: int) -> void:
	var zzt := Time.get_ticks_usec()
	var h := cp.heart(slot, true)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _maybe_ask:115")
	if not h.has("wish_from"):
		h["wish_from"] = day + _num("wish", "first_day")
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _maybe_ask:117")
	if day < int(h["wish_from"]) or minute < _num("wish", "from_min") or minute > _num("wish", "to_min") or not _quiet(lv, slot):
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _maybe_ask:119")
	var wb := ValleyWarBand.of(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _maybe_ask:120")
	var who: Array = cp.get_party(slot).filter(func(m: Dictionary) -> bool:
		return ValleyCompanionLife.beside(wb, slot, String(m["companion_id"])) and int(m["approval"]) > CompanionParty.STRAINED_THRESHOLD \
			and int((m.get("grudge", {}) as Dictionary).get("stage", 0)) == 0)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _maybe_ask:123")
	if who.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _maybe_ask:125")
	if who.size() > 1:                          # not the same one twice running
		who = who.filter(func(m: Dictionary) -> bool: return String(m["companion_id"]) != String(h.get("wish_by", "")))
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _maybe_ask:127")
	var seed := int((lv.get(&"session") as Object).get(&"world_seed"))
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _maybe_ask:128")
	var m: Dictionary = who[RealmRng.draw_int_range(seed, slot + 1, RealmRng.STREAM_CNT_TEXT, day, 0x71, 0, who.size() - 1)]
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _maybe_ask:129")
	var ids: Array = fitting(m["traits"]).filter(func(id: String) -> bool: return id != String(h.get("wish_last", "")) and _can(lv, wish_row(id)))
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _maybe_ask:130")
	if ids.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _maybe_ask:132")
	ask(lv, cp, slot, m, String(ids[RealmRng.draw_int_range(seed, String(m["companion_id"]).hash(), RealmRng.STREAM_CNT_TEXT, day, 0x72, 0, ids.size() - 1)]), day)


func ask(lv: Node, cp: CompanionParty, slot: int, m: Dictionary, id: String, day: int) -> void:
	var zzt := Time.get_ticks_usec()
	var cid := String(m["companion_id"])
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd ask:137")
	var nm := String(m["name"])
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd ask:138")
	var row := wish_row(id)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd ask:139")
	var lesson := life.lessons_taken(lv, slot)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd ask:140")
	var h := cp.heart(slot, true)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd ask:141")
	var said := _pick(lv, slot, "wish." + id, row["ask"], cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd ask:142")
	h["wish"] = {"cid": cid, "id": id, "day": day, "yes": false, "due": day + _num("wish", "open_days"), "lessons": lesson, "line": said}
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd ask:143")
	h["wish_last"] = id
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd ask:144")
	h["wish_by"] = cid
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd ask:145")
	life._say(lv, slot, cid, nm, "wish", life._line("reaction_toast", "%s: \"%s\"") % [nm, said], null, said)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd ask:146")
	_note(lv, slot, ValleyFriends.word("wish", "asked_toast", {"name": nm, "title": _title(row)}))
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd ask:147")
	_journal(lv, slot, ValleyFriends.word("wish", "journal", {"name": nm, "title": _title(row)}), said)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd ask:148")
	events.append({"kind": "wish", "cid": cid, "id": id, "day": day})


static func _title(row: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var t := String(row.get("title", ""))
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _title:153")
	return t.left(1).to_lower() + t.substr(1)


## His answer on the card. Yes: his word, and some days to keep it. No: said, and done with.
func answer_wish(lv: Node, slot: int, cid: String, yes: bool) -> String:
	var zzt := Time.get_ticks_usec()
	var cp := life.party(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd answer_wish:159")
	var w := wish(cp, slot)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd answer_wish:160")
	var m := cp.get_companion(slot, cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd answer_wish:161")
	if String(w.get("cid", "")) != cid or m.is_empty() or bool(w.get("yes", false)):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd answer_wish:163")
	var said := _speak(lv, slot, cid, String(m["name"]), "wish_answer", "wish", "said_yes" if yes else "said_no")
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd answer_wish:164")
	if yes:
		w["yes"] = true
		w["due"] = ValleyFriends._day(lv) + int(wish_row(String(w["id"])).get("days", 3))
	else:
		_close_wish(cp, slot, ValleyFriends._day(lv))
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd answer_wish:169")
	events.append({"kind": "wish_yes" if yes else "wish_no", "cid": cid})
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd answer_wish:170")
	return said


func _close_wish(cp: CompanionParty, slot: int, day: int) -> void:
	var zzt := Time.get_ticks_usec()
	var h := cp.heart(slot, true)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _close_wish:175")
	h.erase("wish")
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _close_wish:176")
	h["wish_from"] = day + _num("wish", "gap_days")


func _mind_wish(lv: Node, cp: CompanionParty, slot: int, day: int) -> void:
	var zzt := Time.get_ticks_usec()
	var w := wish(cp, slot)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _mind_wish:181")
	if w.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _mind_wish:183")
	var cid := String(w["cid"])
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _mind_wish:184")
	var m := cp.get_companion(slot, cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _mind_wish:185")
	if m.is_empty():                             # they went, and took it with them
		_close_wish(cp, slot, day)
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _mind_wish:188")
	if life.lessons_taken(lv, slot) > int(w.get("lessons", 0)):
		w["lessons"] = life.lessons_taken(lv, slot)
		did(lv, slot, "Lesson", "")  # l10n: ok (a deed's kind in the rules)
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _mind_wish:192")
	if day <= int(w["due"]):
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _mind_wish:194")
	var nm := String(m["name"])
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _mind_wish:195")
	if bool(w["yes"]):
		cp.move_approval(slot, cid, _num("wish", "forgot"))
		_speak(lv, slot, cid, nm, "wish_forgot", "wish", "said_forgot")
		_note(lv, slot, ValleyFriends.word("wish", "forgot_toast", {"name": nm}))
		_wronged(cp, slot, cid)
	else:
		_speak(lv, slot, cid, nm, "wish_dropped", "wish", "said_dropped")
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _mind_wish:202")
	events.append({"kind": "wish_forgot" if bool(w["yes"]) else "wish_dropped", "cid": cid})
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _mind_wish:203")
	_close_wish(cp, slot, day)


## Something he did (a ValleyDeeds record's kind, or "Camp", "Lesson"): is it what was asked of him?
func did(lv: Node, slot: int, kind: String, sub: String) -> void:
	var zzt := Time.get_ticks_usec()
	var cp := life.party(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd did:209")
	var w := wish(cp, slot)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd did:210")
	if w.is_empty() or planted_deaf or not deed_fits(wish_row(String(w["id"])).get("wants", []), kind, sub):
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd did:212")
	var cid := String(w["cid"])
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd did:213")
	var m := cp.get_companion(slot, cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd did:214")
	if m.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd did:216")
	cp.move_approval(slot, cid, _num("wish", "kept"))
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd did:217")
	_speak(lv, slot, cid, String(m["name"]), "wish_kept", "wish", "said_kept")
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd did:218")
	_note(lv, slot, ValleyFriends.word("wish", "kept_toast", {"name": String(m["name"])}))
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd did:219")
	_eased(cp, slot, cid, 1)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd did:220")
	events.append({"kind": "wish_kept", "cid": cid})
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd did:221")
	_close_wish(cp, slot, ValleyFriends._day(lv))


# ------------------------------------------------------------------ a grudge

func _grudge(cp: CompanionParty, slot: int, cid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (cp.get_companion(slot, cid).get("grudge", {}) as Dictionary).duplicate(true)


func _wronged(cp: CompanionParty, slot: int, cid: String) -> void:
	var zzt := Time.get_ticks_usec()
	var g := _grudge(cp, slot, cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _wronged:232")
	g["n"] = int(g.get("n", 0)) + 1
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _wronged:233")
	cp.note_member(slot, cid, "grudge", g)


## Something mended a little of it; when little is left the signs are taken back.
func _eased(cp: CompanionParty, slot: int, cid: String, by: int) -> void:
	var zzt := Time.get_ticks_usec()
	var g := _grudge(cp, slot, cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _eased:239")
	if g.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _eased:241")
	g["n"] = maxi(0, int(g.get("n", 0)) - by)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _eased:242")
	if int(g["n"]) < _num("grudge", "wrongs") - 1:
		g["stage"] = 0
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _eased:244")
	cp.note_member(slot, cid, "grudge", g if int(g["n"]) > 0 or g.has("talked") else {})


## A deed judged (a line of CompanionParty's log): what they could not stomach is counted, what they liked takes one away.
func judged(lv: Node, slot: int, e: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if not e.has("delta"):
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd judged:251")
	var cp := life.party(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd judged:252")
	var cid := String(e.get("companion_id", ""))
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd judged:253")
	if cp.get_companion(slot, cid).is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd judged:255")
	if int(e["delta"]) <= _num("grudge", "wrong_delta"):
		_wronged(cp, slot, cid)
	elif int(e["delta"]) > 0:
		_eased(cp, slot, cid, 1)


## A crime of his done with companions beside him: they were there, whoever else was not.
func saw(lv: Node, slot: int, rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var ev := int(rec.get("event", 0))
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd saw:264")
	var cp := life.party(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd saw:265")
	if ev == 0 or not ValleyLaw.Judge.is_crime(StringName(String(rec.get("kind", "")))):
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd saw:267")
	var h := cp.heart(slot, true)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd saw:268")
	var all: Dictionary = h.get("saw", {})
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd saw:269")
	for m: Dictionary in cp.get_party(slot):
		var cid := String(m["companion_id"])
		if not ValleyCompanionLife.beside(ValleyWarBand.of(lv), slot, cid, 18.0):
			continue
		var list: Array = all.get(cid, [])
		list.append(ev)
		all[cid] = list.slice(-8)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd saw:276")
	h["saw"] = all


## The gravest crime `cid` saw that nobody has yet put to his name, 0 for none.
func unsaid(lv: Node, cp: CompanionParty, slot: int, cid: String) -> int:
	var zzt := Time.get_ticks_usec()
	var law := ValleyLaw.of(lv.get(&"session") as Object)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd unsaid:282")
	var st: Object = ValleyFriends._deeds(lv).store
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd unsaid:283")
	if law == null or st == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd unsaid:285")
	var open := law.open_charges(slot).map(func(c: Dictionary) -> int: return int(c["ev"]))
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd unsaid:286")
	var best := 0
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd unsaid:287")
	var worth := 0
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd unsaid:288")
	for ev_v: Variant in (cp.heart(slot).get("saw", {}) as Dictionary).get(cid, []):
		var ev := int(ev_v)
		if ev in open or law.is_answered(slot, ev) or not st.events.has(ev):
			continue
		if PeopleSim._actor(st.events[ev], E.R_AGENT) != 0 and law.watch_told(ev):      # (the watch may know of a theft and not whose it was)
			continue
		if law.fine_for(ev) > worth:
			worth = law.fine_for(ev)
			best = ev
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd unsaid:297")
	return best


## How somebody of this nature would turn: "watch", "purse", or "" (they only leave).
static func way(traits: Dictionary, has_unsaid: bool) -> String:
	var zzt := Time.get_ticks_usec()
	var g := ValleyFriends.sec("grudge")
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd way:303")
	if has_unsaid and int(traits.get("honest", 0)) >= int((g["watch"] as Dictionary)["honest"]) and int(traits.get("loyal", 0)) <= int((g["watch"] as Dictionary)["loyal"]):
		return "watch"
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd way:305")
	if int(traits.get("greedy", 0)) >= int((g["purse"] as Dictionary)["greedy"]) and int(traits.get("loyal", 0)) <= int((g["purse"] as Dictionary)["loyal"]):
		return "purse"
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd way:307")
	return ""


func stage(m: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	return int((m.get("grudge", {}) as Dictionary).get("stage", 0))


func _mind_grudges(lv: Node, cp: CompanionParty, slot: int, day: int, minute: int) -> void:
	var zzt := Time.get_ticks_usec()
	var tick := life._tick(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _mind_grudges:316")
	for m: Dictionary in cp.get_party(slot):
		var cid := String(m["companion_id"])
		var g: Dictionary = (m.get("grudge", {}) as Dictionary).duplicate(true)
		if g.is_empty():
			continue
		var st := int(g.get("stage", 0))
		var how := way(m["traits"], unsaid(lv, cp, slot, cid) != 0)
		if st > 0 and how == "":                 # what they knew is known and answered: nothing left to carry anywhere
			g["stage"] = 0
			cp.note_member(slot, cid, "grudge", g)
			_note(lv, slot, ValleyFriends.word("grudge", "mended_toast", {"name": String(m["name"])}))
			continue
		if how == "" or int(g.get("n", 0)) < _num("grudge", "wrongs") and st == 0 or int(m["approval"]) > _num("grudge", "shows_at") and st == 0:
			continue
		if planted_no_signs:
			_turn(lv, cp, slot, m, how)
			return
		var awake := minute >= _num("wish", "from_min") and minute <= _num("wish", "to_min") and _quiet(lv, slot)
		if st == 0 and awake:
			g["stage"] = 1
			g["day"] = day
			g["how"] = how
			cp.note_member(slot, cid, "grudge", g)
			_speak(lv, slot, cid, String(m["name"]), "sign", "grudge", "sign_1", {}, how)
			_note(lv, slot, ValleyFriends.word("grudge", "sign_1_toast", {"name": String(m["name"])}))
			events.append({"kind": "sign", "n": 1, "cid": cid, "day": day, "how": how})
		elif st == 1 and awake and day > int(g["day"]):
			g["stage"] = 2
			g["day"] = day
			g["due"] = _next_small_hours(tick + _num("grudge", "warn_h") * 60)
			cp.note_member(slot, cid, "grudge", g)
			_second_sign(lv, cp, slot, m, how)
			events.append({"kind": "sign", "n": 2, "cid": cid, "day": day, "how": how})
		elif st == 2 and tick >= int(g["due"]):
			_turn(lv, cp, slot, m, how)
			return


## Two in the morning, the first one at or after `t`.
static func _next_small_hours(t: int) -> int:
	var zzt := Time.get_ticks_usec()
	return ceili(float(t - 120) / 1440.0) * 1440 + 120


## Another companion speaks of it; with nobody else along, they give themselves away.
func _second_sign(lv: Node, cp: CompanionParty, slot: int, m: Dictionary, how: String) -> void:
	var zzt := Time.get_ticks_usec()
	var cid := String(m["companion_id"])
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _second_sign:362")
	for o: Dictionary in cp.get_party(slot):
		if String(o["companion_id"]) != cid and ValleyCompanionLife.beside(ValleyWarBand.of(lv), slot, String(o["companion_id"]), 60.0):
			_speak(lv, slot, String(o["companion_id"]), String(o["name"]), "hint", "grudge", "hint", {"other": _first(String(m["name"]))}, how)
			_note(lv, slot, ValleyFriends.word("grudge", "sign_2_toast", {"name": String(m["name"])}))
			return
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _second_sign:367")
	_speak(lv, slot, cid, String(m["name"]), "hint", "grudge", "alone", {}, how)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _second_sign:368")
	_note(lv, slot, ValleyFriends.word("grudge", "sign_2_toast", {"name": String(m["name"])}))


## The night they do it.
func _turn(lv: Node, cp: CompanionParty, slot: int, m: Dictionary, how: String) -> void:
	var zzt := Time.get_ticks_usec()
	var cid := String(m["companion_id"])
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _turn:374")
	var nm := String(m["name"])
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _turn:375")
	var dl := ValleyFriends._deeds(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _turn:376")
	var pid := ValleyWarBand.of(lv).member_person(slot, ValleyWarBand.of(lv).band().member(slot, cid))
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _turn:377")
	var coin := 0
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _turn:378")
	var line := ""
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _turn:379")
	var what := ""
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _turn:380")
	if how == "watch":
		var law := ValleyLaw.of(lv.get(&"session") as Object)
		var ev := unsaid(lv, cp, slot, cid)
		var e: Dictionary = dl.store.event(ev)
		what = ValleyLaw._crime_word(String(E.DEED_KINDS[int(e["deed_kind"])]), String(dl.store.token(int(e["subkind"]))) if int(e["subkind"]) != 0 else "")
		law.inform(slot, ev, pid)
		line = ValleyFriends.word("grudge", "watch_toast", {"name": nm, "what": what, "fine": VoiceWords.money(law.fine_due(slot))})
	else:
		coin = clampi(life._purse(lv, slot) / maxi(1, _num("grudge", "share")), 0, _num("grudge", "take_max"))
		if coin > 0:
			dl.reconcile_purse(slot)
			PeopleSim._move_coin(dl.store, dl.join_slot(slot), pid, coin)       # out of the one purse, into theirs
			dl.reconcile_purse(slot)
		line = ValleyFriends.word("grudge", "purse_toast" if coin > 0 else "bare_toast", {"name": nm, "coin": VoiceWords.money(coin)})
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _turn:394")
	var h := cp.heart(slot, true)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _turn:395")
	var met_all: Dictionary = h.get("met", {})
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _turn:396")
	met_all[cid] = {"how": how, "coin": coin, "day": ValleyFriends._day(lv), "name": nm, "told": false}
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _turn:397")
	h["met"] = met_all
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _turn:398")
	(h.get("saw", {}) as Dictionary).erase(cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _turn:399")
	cp.dismiss_companion(slot, cid, "betrayed_" + how, "walked_out")
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _turn:400")
	_journal(lv, slot, ValleyFriends.word("grudge", "journal", {"name": nm}), line)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _turn:401")
	events.append({"kind": "turned", "cid": cid, "how": how, "coin": coin, "what": what})
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _turn:402")
	_note(lv, slot, line)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd _turn:403")
	life._reconcile_departures(lv, cp, slot)


# ------------------------------------------------------------------ what he can do about it (their card)

func card_facts(m: Dictionary, wish_now: Dictionary, day: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd card_facts:410")
	if String(wish_now.get("cid", "")) == String(m["companion_id"]):
		var n := int(wish_now["due"]) - day
		out.append({"k": ValleyFriends.word("wish", "fact"), "v": ValleyFriends.word("wish", "fact_yes" if bool(wish_now["yes"]) else "fact_open", {"title": String(wish_row(String(wish_now["id"]))["title"]),
			"left": ValleyFriends.word("words", "left", {"days": VoiceWords.count(n, "day")}) if n > 0 else ValleyFriends.word("wish", "last_day")})})
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd card_facts:414")
	var st := stage(m)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd card_facts:415")
	if st > 0:
		out.append({"k": ValleyFriends.word("grudge", "fact"), "v": ValleyFriends.word("grudge", "fact_1" if st == 1 else "fact_2_" + String((m["grudge"] as Dictionary)["how"]))})
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd card_facts:417")
	return out


func card_choices(lv: Node, slot: int, m: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd card_choices:422")
	var cp := life.party(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd card_choices:423")
	var first := _first(String(m["name"]))
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd card_choices:424")
	var w := wish(cp, slot)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd card_choices:425")
	if String(w.get("cid", "")) == String(m["companion_id"]) and not bool(w["yes"]):
		out.append({"id": "wish_yes", "text": ValleyFriends.word("wish", "yes", {"first": first}), "hint": String(w.get("line", "")), "enabled": true})
		out.append({"id": "wish_no", "text": ValleyFriends.word("wish", "no", {"first": first}), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd card_choices:428")
	if stage(m) > 0:
		var fresh := ValleyFriends._day(lv) - int((m["grudge"] as Dictionary).get("talked", -9999)) >= _num("grudge", "talk_again_days")
		var cost := _num("grudge", "mend_cost")
		var words := {"first": first, "cost": VoiceWords.money(cost)}
		out.append({"id": "grudge_talk", "text": ValleyFriends.word("grudge", "row_talk", words), "hint": "" if fresh else ValleyFriends.word("grudge", "row_talk_shut"), "enabled": fresh})
		out.append({"id": "grudge_gift", "text": ValleyFriends.word("grudge", "row_gift", words), "hint": "" if life._purse(lv, slot) >= cost else ValleyFriends.word("grudge", "row_gift_shut", words),
			"enabled": life._purse(lv, slot) >= cost})
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd card_choices:435")
	return out


## A row of theirs pressed; what they say to it ("" when it was not one of these).
func choose(lv: Node, slot: int, cid: String, id: String) -> String:
	var zzt := Time.get_ticks_usec()
	var cp := life.party(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd choose:441")
	var m := cp.get_companion(slot, cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd choose:442")
	match id:
		"wish_yes", "wish_no":
			return answer_wish(lv, slot, cid, id == "wish_yes")
		"grudge_talk", "grudge_gift":
			if stage(m) == 0:
				return ""
			var g := _grudge(cp, slot, cid)
			var by_word := id == "grudge_talk"
			if by_word:
				if ValleyFriends._day(lv) - int(g.get("talked", -9999)) < _num("grudge", "talk_again_days"):
					return ""
				g["talked"] = ValleyFriends._day(lv)
			elif not life._debit(lv, slot, _num("grudge", "mend_cost")):
				return ""
			g["stage"] = 0
			g["n"] = maxi(0, _num("grudge", "wrongs") - 2) if by_word else 0      # sorry said once: two wrongs more undo it
			cp.note_member(slot, cid, "grudge", g if g.has("talked") else {})
			cp.move_approval(slot, cid, _num("grudge", "talk_approval" if by_word else "mend_approval"), 0)
			var said := _speak(lv, slot, cid, String(m["name"]), "mended", "grudge", "said_talk" if by_word else "said_gift")
			_note(lv, slot, ValleyFriends.word("grudge", "mended_toast", {"name": String(m["name"])}))
			events.append({"kind": "mended", "cid": cid, "by": id})
			return said
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd choose:464")
	return ""


# ------------------------------------------------------------------ met again

## What stands open with one who turned on him and is about again; {} for nobody, or while they keep away.
func met(cp: CompanionParty, slot: int, cid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var r: Dictionary = (cp.heart(slot).get("met", {}) as Dictionary).get(cid, {})
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd met:472")
	return r if not r.is_empty() and ValleyFriends._day(life._lv) >= int(r["day"]) + _num("grudge", "meet_after_days") else {}


func met_rows(lv: Node, cid: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var r := met(life.party(lv), life._slot(lv), cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd met_rows:477")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd met_rows:478")
	if int(r.get("coin", 0)) / maxi(1, _num("grudge", "back_share")) > 0:
		out.append({"id": "met_back", "text": ValleyFriends.word("grudge", "met_row_back"), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd met_rows:480")
	out.append({"id": "met_forgive", "text": ValleyFriends.word("grudge", "met_row_forgive"), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd met_rows:481")
	return out


func met_greeting(lv: Node, cid: String) -> String:
	var zzt := Time.get_ticks_usec()
	var how := String(met(life.party(lv), life._slot(lv), cid).get("how", "purse"))
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd met_greeting:486")
	return _pick(lv, life._slot(lv), "met." + how, (ValleyFriends.sec("grudge")["met"] as Dictionary)[how], cid)


## Half of it back, once; or let it lie, and they may be asked again as before.
func met_choice(lv: Node, cid: String, id: String) -> String:
	var zzt := Time.get_ticks_usec()
	var slot := life._slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd met_choice:492")
	var cp := life.party(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd met_choice:493")
	var r := met(cp, slot, cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd met_choice:494")
	if r.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd met_choice:496")
	var nm := String(r["name"])
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd met_choice:497")
	if id == "met_back":
		var back := int(r["coin"]) / maxi(1, _num("grudge", "back_share"))
		var law := ValleyLaw.of(lv.get(&"session") as Object)
		if back <= 0 or law == null:
			return ""
		(cp.heart(slot)["met"][cid] as Dictionary)["coin"] = 0
		law.pay(slot, back)
		_note(lv, slot, ValleyFriends.word("grudge", "met_back_toast", {"name": nm, "coin": VoiceWords.money(back)}))
		events.append({"kind": "met_back", "cid": cid, "coin": back})
		return _pick(lv, slot, "met_back", ValleyFriends.sec("grudge")["met_back"], cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd met_choice:507")
	cp.forgive(slot, cid, 0)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd met_choice:508")
	(cp.heart(slot)["met"] as Dictionary).erase(cid)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd met_choice:509")
	_note(lv, slot, ValleyFriends.word("grudge", "met_forgive_toast", {"name": nm}))
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd met_choice:510")
	events.append({"kind": "met_forgive", "cid": cid})
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd met_choice:511")
	return _pick(lv, slot, "met_forgive", ValleyFriends.sec("grudge")["met_forgive"], cid)


# ------------------------------------------------------------------ twice a second

## Whether he can hear them: nobody to fight, no card or talk open.
func _quiet(lv: Node, slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return not ValleyBandView.foes_engaged(lv, slot) and not bool(lv.get(&"_in_dungeon")) and not (lv.has_method(&"_is_any_modal_open") and bool(lv.call(&"_is_any_modal_open")))


func tick(lv: Node, cp: CompanionParty, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var day := ValleyFriends._day(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd tick:523")
	var minute := FlagonDoor.valley_minute_of_day(lv)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd tick:524")
	for cid: String in cp.heart(slot).get("met", {}):
		var r: Dictionary = cp.heart(slot)["met"][cid]
		if not bool(r["told"]) and not met(cp, slot, cid).is_empty():
			r["told"] = true
			_note(lv, slot, ValleyFriends.word("grudge", "told_note", {"name": String(r["name"])}))
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd tick:529")
	if cp.get_party(slot).is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd tick:531")
	_mind_wish(lv, cp, slot, day)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd tick:532")
	if wish(cp, slot).is_empty():
		_maybe_ask(lv, cp, slot, day, minute)
	zzt = LoadTrace.zz(zzt, "valley_companion_heart.gd tick:534")
	_mind_grudges(lv, cp, slot, day, minute)

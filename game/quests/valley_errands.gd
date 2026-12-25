class_name ValleyErrands
extends RefCounted
## Errands: small authored quests that data packs post on the notice board (docs/MODDING.md, B8 modding kit), and the
## town's own work (cloud MQ, docs/cloud/mq/GENERATED.md).
##
## A pack's rows live in data/quests/errands.json, read through DataRoot (so the layered loader adds them). A row
## carries its own words (the pack's), a goal and a reward (money, a
## loot hoard rolled into the player's inventory, a spell the player learns). Nothing in a row is executed.
##
## The game's own rows there are asked by residents in talk (`giver`; ValleyErrandTalk): each has two ways to end it and
## something that comes of it days later, naming what he did.
##
## The town's work: when the world posts little that can be done, up to three rows ask for goods the town is short of, by the
## Chronicle's stock and demand (`refresh`, themes/<theme>/quests/town_work.json). They are drawn with RealmRng every few
## days, kept in ValleyQuestBoard.town_work (saved with the board), and what is handed in goes into the Chronicle's stock.
##
## A goal is of one of four kinds (`goal.kind`; data/packs/registries.json `choices` refuses any other), each one a thing
## the valley already keeps in the save, so an errand adds no state of its own:
##   bring  {good, count}  the goods in the player's pack (the kind a row without `kind` is)
##   word   {to, say}      the player spoke to that townsman since taking it (a mark on the journal entry)
##   look   {place}        the place is one the player has found (WildPlacesStore `discovered`)
##   clear  {den}          the den is empty (WildPlacesStore `nests`, shared: whoever cleared it)
## All four are handed in at the board.
##
## Work that one person gives (the theme's quests/giver_work.json: the guild's clerk, the temple's sister, the lord) is a
## row with a `giver`: asked for, taken and handed in by talk with them, never on the board (ValleyTalk).
##
## The state is the player's journal: an accepted errand is a PlayerQuestLog entry (quest id ERRAND_PREFIX + row id,
## quest kind "errand"), a finished one is that entry completed. So Continue, the autosave ring and travel keep it
## with no save field of its own, and `learned_spells` is worked out from the journal.
## Per player slot; no singletons (the hoard roll is the ItemLedger's own seeded stream).

const REL := "quests/errands.json"
const ERRAND_PREFIX := "errand_"
const QUEST_KIND := "errand"
const DEFAULT_DAYS := 7
const BRING := "bring"
const WORD := "word"
const LOOK := "look"
const CLEAR := "clear"
const TOLD := "errand_told"          # on the journal entry: the tick the word was given
const TOWN_REL := "quests/town_work.json"
const TOWN_PREFIX := "town_"
const TICKS_PER_DAY := 1440
const STOCK_PER_UNIT := 50          # the Chronicle's stock behind one unit at the stall (ValleySession._sync_market_prices_from_chronicle)
const GIVER_SUB := "quests/giver_work.json"
const _ThemeData := preload("res://themes/theme_data.gd")

var _session_ref: WeakRef = null
var _rows: Array = []
var _loaded := false
var _words: Dictionary = {}

var session: Object:
	get:
		return _session_ref.get_ref() if _session_ref != null else null
	set(v):
		_session_ref = weakref(v) if v != null else null


func _init(p_session: Object = null) -> void:
	var zzt := Time.get_ticks_usec()
	session = p_session


## Every errand row, in registry order (pack rows after the game's own). Rows without an id, a goal or a reward
## are skipped.
func rows() -> Array:
	var zzt := Time.get_ticks_usec()
	if not _loaded:
		_loaded = true
		_rows.clear()
		var doc: Variant = DataRoot.load_json(REL)
		if doc is Dictionary:
			_words = (doc as Dictionary).get("words", {})
			for r: Variant in (doc as Dictionary).get("errands", []):
				if r is Dictionary and String((r as Dictionary).get("id", "")) != "" \
						and (r as Dictionary).get("goal") is Dictionary and (r as Dictionary).get("reward") is Dictionary:
					_rows.append((r as Dictionary).duplicate(true))
		for g: Variant in (giver_doc().get("errands", []) as Array):      # work one person gives in talk, never on the board
			if g is Dictionary and String((g as Dictionary).get("giver", "")) != "" and (g as Dictionary).get("goal") is Dictionary:
				_rows.append((g as Dictionary).duplicate(true))
	zzt = LoadTrace.zz(zzt, "valley_errands.gd rows:81")
	return _rows


# ------------------------------------------------------------------ work one person gives (giver_work.json)

static func giver_doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var v: Variant = _ThemeData.load_json(GIVER_SUB)
	zzt = LoadTrace.zz(zzt, "valley_errands.gd giver_doc:88")
	return v if v is Dictionary else {}


static func giver_word(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((giver_doc().get("words", {}) as Dictionary).get(key, ""))


## The work of giver_work.json alone: a row with `ways` is a resident's errand (asked_rows), though the same person may ask both.
func _giver_rows(giver: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var for_him := acting_for(giver)
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _giver_rows:98")
	return rows().filter(func(r: Dictionary) -> bool: return giver != "" and String(r.get("giver", "")) in [giver, for_him] and not r.has("ways"))


## Why a person of the town is not there: "levy" (marched with the host), "fell", or "" for one who is (RealmWatch).
func away(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	var rw: Variant = session.get(&"realm_watch") if session != null and key != "" else null
	zzt = LoadTrace.zz(zzt, "valley_errands.gd away:104")
	return String((rw as RealmWatch).absent_keys.get(key, "")) if rw is RealmWatch else ""


## Who hands out `giver`'s work now: themselves, or while they are away the first of their deputies who is in town.
func stands_for(giver: String) -> String:
	var zzt := Time.get_ticks_usec()
	if away(giver) == "":
		return giver
	zzt = LoadTrace.zz(zzt, "valley_errands.gd stands_for:111")
	for k: Variant in ((giver_doc().get("deputies", {}) as Dictionary).get(giver, {}) as Dictionary).get("keys", []):
		if away(String(k)) == "":
			return String(k)
	zzt = LoadTrace.zz(zzt, "valley_errands.gd stands_for:114")
	return giver


## The absent giver whose list `key` holds, "" for nobody's.
func acting_for(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	for g: String in (giver_doc().get("deputies", {}) as Dictionary):
		if g != key and stands_for(g) == key:
			return g
	zzt = LoadTrace.zz(zzt, "valley_errands.gd acting_for:122")
	return ""


## `t` as it is said now: by the giver, or by the deputy who reads it from their list (`how`: "levy", "fell" or "done").
func _said(giver: String, how: String, t: String) -> String:
	var zzt := Time.get_ticks_usec()
	var w := String(((giver_doc().get("deputies", {}) as Dictionary).get(giver, {}) as Dictionary).get(how, "")) if stands_for(giver) != giver else ""
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _said:128")
	if w == "":
		return t
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _said:130")
	var words := _name_of(giver).split(" ", false)
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _said:131")
	return w.replace("{first}", words[maxi(0, words.size() - 2)] if not words.is_empty() else "").replace("{offer}", t)


## Whether `giver` (a cast key) has work of their own to give, now or ever.
func is_giver(giver: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return not _giver_rows(giver).is_empty()


func only_own(giver: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return giver in (giver_doc().get("only_own", []) as Array)


## What `slot` has in hand from `giver`: the row, {} when nothing. One whose days have run out lapses here.
func in_hand(slot: int, giver: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for r: Dictionary in _giver_rows(giver):
		var e := _entry(slot, String(r["id"]))
		if String(e.get("status", "")) != "active":
			continue
		if _tick() - int(e.get("accepted_tick", 0)) > int(r.get("days", DEFAULT_DAYS)) * 1440:
			session.quest_log.fail_quest(slot, quest_id_of(String(r["id"])), _tick(), giver_word("lapsed"))
			continue
		return r
	zzt = LoadTrace.zz(zzt, "valley_errands.gd in_hand:153")
	return {}


## The work `giver` asks `slot` for now, as a quest record: the first not yet taken, `gap_days` after the last was
## settled; {} while one is in hand and when all are done.
func offer_of(slot: int, giver: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not in_hand(slot, giver).is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_errands.gd offer_of:161")
	var last := -1000000000
	zzt = LoadTrace.zz(zzt, "valley_errands.gd offer_of:162")
	var next: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_errands.gd offer_of:163")
	for r: Dictionary in _giver_rows(giver):
		var e := _entry(slot, String(r["id"]))
		if not e.is_empty():
			last = maxi(last, int(e.get("closed_tick", 0)))
		elif next.is_empty() and away(String((r["goal"] as Dictionary).get("tell", ""))) == "":
			next = r
	zzt = LoadTrace.zz(zzt, "valley_errands.gd offer_of:169")
	return quest_of(next) if not next.is_empty() and _tick() - last >= int(giver_doc().get("gap_days", 1)) * 1440 else {}


## `slot` speaks with `key`: word they were to carry to them is told now. The person's answers, one per job.
func tell(slot: int, key: String) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_errands.gd tell:175")
	for r: Dictionary in rows():
		if String((r["goal"] as Dictionary).get("tell", "")) != key or key == "" or in_hand(slot, String(r["giver"])) != r or _told(slot, r):
			continue
		(session.quest_log.accepted_entry(slot, quest_id_of(String(r["id"])))["notes"] as Array).append(String(r["told_note"]))
		out.append(String(r.get("heard", "")))
	zzt = LoadTrace.zz(zzt, "valley_errands.gd tell:180")
	return out


func _told(slot: int, r: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return String(r.get("told_note", "")) in (_entry(slot, String(r["id"])).get("notes", []) as Array)


func row(errand_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for r: Dictionary in rows() + town_rows():
		if String(r["id"]) == errand_id:
			return r
	zzt = LoadTrace.zz(zzt, "valley_errands.gd row:191")
	return {}


static func quest_id_of(errand_id: String) -> String:
	var zzt := Time.get_ticks_usec()
	return ERRAND_PREFIX + errand_id


static func is_errand_quest(quest_id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return quest_id.begins_with(ERRAND_PREFIX)


func _settlement_of(r: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _settlement_of:204")
	if r.has("town_id"):
		return int(r["town_id"])
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _settlement_of:206")
	var key := String(r.get("settlement", ""))
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _settlement_of:207")
	if key != "" and s != null and s.get(&"valley_map") != null:
		for h: Dictionary in s.valley_map.hamlets:
			if String(h.get("key", "")) == key:
				return int(h.get("settlement_id", 0))
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _settlement_of:211")
	return int(s.active_settlement_id) if s != null else 0


## The errand as a quest record (the shape QuestDirector's quests have, so the journal and the board read it alike).
func quest_of(r: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var goal: Dictionary = r["goal"]
	zzt = LoadTrace.zz(zzt, "valley_errands.gd quest_of:217")
	var giver := String(r.get("giver", ""))
	zzt = LoadTrace.zz(zzt, "valley_errands.gd quest_of:218")
	var who := _name_of(stands_for(giver))
	zzt = LoadTrace.zz(zzt, "valley_errands.gd quest_of:219")
	var offer := _said(giver, away(giver), String(r.get("offer", "")))
	zzt = LoadTrace.zz(zzt, "valley_errands.gd quest_of:220")
	var objective := String(r.get("objective", "")).replace(_name_of(giver), who) if who != "" else String(r.get("objective", ""))
	zzt = LoadTrace.zz(zzt, "valley_errands.gd quest_of:221")
	return {
		"quest_id": quest_id_of(String(r["id"])), "giver_name": who, "state": "active", "state_token": "open", "quest_kind": QUEST_KIND,
		"situation_kind": QUEST_KIND, "settlement_id": _settlement_of(r), "template_id": String(r["id"]),
		"surfaces": {"title": String(r.get("title", r["id"])), "notice": offer,
			"objective": objective, "journal_full": offer if offer != "" else objective},
		"clock": {"days_remaining": maxi(1, int(r.get("days", DEFAULT_DAYS))) if not r.has("until") else maxi(0, int(r["until"]) - _tick() / TICKS_PER_DAY), "stage": "simmer", "clock_kind": "standard"},
		"goal": {"good": String(goal.get("good", "")), "count": maxi(0, int(goal.get("count", 0)))},
	}


func _name_of(giver: String) -> String:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _name_of:233")
	var d: Object = s.get(&"deeds") if s != null and giver != "" else null
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _name_of:234")
	if d == null:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _name_of:236")
	var id := int(d.call(&"person_by_key", giver))
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _name_of:237")
	return String((d.call(&"ensure") as Object).call(&"display_name", id)) if id != 0 else ""


func _entry(slot: int, errand_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _entry:242")
	if s == null or s.get(&"quest_log") == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _entry:244")
	return s.quest_log.get_entry(slot, quest_id_of(errand_id))


## The errands on the board for `slot`: those not finished, each as a quest record plus `accepted` and `ready`
## (accepted and the goal is in the player's pack). The town's own work fills the board up to its `max` beside the
## `world_n` notices the world posted; what is taken stays.
func open_for(slot: int, world_n: int = 0) -> Array:
	var zzt := Time.get_ticks_usec()
	refresh()
	zzt = LoadTrace.zz(zzt, "valley_errands.gd open_for:252")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_errands.gd open_for:253")
	var room := int(_rules().get("max", 0)) - world_n
	zzt = LoadTrace.zz(zzt, "valley_errands.gd open_for:254")
	for r: Dictionary in rows() + town_rows():
		if r.has("giver"):
			continue                                     # asked in talk, not on the board (the residents' errands below)
		var e := _entry(slot, String(r["id"]))
		if r.has("giver") or not e.is_empty() and String(e.get("status", "")) != "active":
			continue
		if bool(r.get("town", false)):
			if int(r["town_id"]) != int(session.active_settlement_id):
				continue
			room -= 1
			if e.is_empty() and room < 0:
				continue
		var q := quest_of(r)
		q["accepted"] = not e.is_empty()
		q["ready"] = not e.is_empty() and goal_met(slot, String(r["id"]))
		out.append(q)
	zzt = LoadTrace.zz(zzt, "valley_errands.gd open_for:270")
	return out


func goal_met(slot: int, errand_id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var r := row(errand_id)
	zzt = LoadTrace.zz(zzt, "valley_errands.gd goal_met:275")
	var s := session
	zzt = LoadTrace.zz(zzt, "valley_errands.gd goal_met:276")
	if r.is_empty() or s == null or s.get(&"surfaces") == null or not s.surfaces.has_player(slot):
		return false
	zzt = LoadTrace.zz(zzt, "valley_errands.gd goal_met:278")
	var g: Dictionary = r["goal"]
	zzt = LoadTrace.zz(zzt, "valley_errands.gd goal_met:279")
	match kind_of(r):
		WORD:
			return _entry(slot, errand_id).has(TOLD)
		LOOK:
			var wild := WildPlacesStore.of(s)
			return wild != null and (wild.slot(slot)["discovered"] as Dictionary).has("wp:" + String(g.get("place", "")))
		CLEAR:
			var dens := WildPlacesStore.of(s)
			var den: Dictionary = dens.nests.get(String(g.get("den", "")), {}) if dens != null else {}
			return den.has("n") and float(den["n"]) <= 0.0
	zzt = LoadTrace.zz(zzt, "valley_errands.gd goal_met:289")
	if g.has("tell"):
		return _told(slot, r)
	zzt = LoadTrace.zz(zzt, "valley_errands.gd goal_met:291")
	var good := String(g.get("good", ""))
	zzt = LoadTrace.zz(zzt, "valley_errands.gd goal_met:292")
	return good == "" or s.surfaces.goods_of(slot, StringName(good)) >= maxi(0, int(g.get("count", 0)))


static func kind_of(r: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return String((r["goal"] as Dictionary).get("kind", BRING))


## Gives the word an errand of `slot`'s carries to the townsman `key`: the words said, [] when there are none for them.
func give_word(slot: int, key: String) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_errands.gd give_word:302")
	for r: Dictionary in rows():
		var g: Dictionary = r["goal"]
		var e := _entry(slot, String(r["id"]))
		if kind_of(r) == WORD and String(g.get("to", "")) == key and String(e.get("status", "")) == "active" and not e.has(TOLD):
			if bool(session.quest_log.mark_entry(slot, quest_id_of(String(r["id"])), TOLD, _tick())):
				out.append(String(g.get("say", "")))
	zzt = LoadTrace.zz(zzt, "valley_errands.gd give_word:308")
	return out


## ResidentTalk._show's hook: on opening, the player gives the word an errand of theirs carries to this person.
static func talk_decorate(talk: Object, out: Dictionary, opening: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not opening or bool(out.get("closed", false)) or String(talk.get(&"talking_key")) == "":
		return out
	zzt = LoadTrace.zz(zzt, "valley_errands.gd talk_decorate:315")
	var host: Variant = talk.call(&"host_node") if talk.has_method(&"host_node") else null
	zzt = LoadTrace.zz(zzt, "valley_errands.gd talk_decorate:316")
	var s: Variant = (host as Object).get(&"session") if host is Object and is_instance_valid(host) else null
	zzt = LoadTrace.zz(zzt, "valley_errands.gd talk_decorate:317")
	if not (s is Object) or not (s.get(&"quest_board") is Object):
		return out
	zzt = LoadTrace.zz(zzt, "valley_errands.gd talk_decorate:319")
	var lines: Array = out.get("lines", [])
	zzt = LoadTrace.zz(zzt, "valley_errands.gd talk_decorate:320")
	for said: String in s.quest_board.errand_book().give_word(int(talk.get(&"player_slot")), String(talk.get(&"talking_key"))):
		lines.append({who = int(out.get("npc", 0)), text = said, kind = "errand_word"})
	zzt = LoadTrace.zz(zzt, "valley_errands.gd talk_decorate:322")
	out["lines"] = lines
	zzt = LoadTrace.zz(zzt, "valley_errands.gd talk_decorate:323")
	return out


func _tick() -> int:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _tick:328")
	if s != null and s.get(&"chronicle") != null:
		return int(s.chronicle.call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _tick:330")
	return 0


## Takes the errand into `slot`'s journal. {ok, quest_id, error?}
func accept(slot: int, errand_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var r := row(errand_id)
	zzt = LoadTrace.zz(zzt, "valley_errands.gd accept:336")
	if r.is_empty():
		return {"ok": false, "error": "no such errand", "quest_id": quest_id_of(errand_id)}
	zzt = LoadTrace.zz(zzt, "valley_errands.gd accept:338")
	var s := session
	zzt = LoadTrace.zz(zzt, "valley_errands.gd accept:339")
	if s == null or s.get(&"quest_log") == null:
		return {"ok": false, "error": "no session"}
	zzt = LoadTrace.zz(zzt, "valley_errands.gd accept:341")
	if not _entry(slot, errand_id).is_empty():
		return {"ok": false, "error": "already taken", "quest_id": quest_id_of(errand_id)}
	zzt = LoadTrace.zz(zzt, "valley_errands.gd accept:343")
	var ok: bool = s.quest_log.accept_quest(slot, quest_of(r), _tick())
	zzt = LoadTrace.zz(zzt, "valley_errands.gd accept:344")
	return {"ok": ok, "quest_id": quest_id_of(errand_id), "error": "" if ok else "the journal refused it"}


## Hands the goal in at the board: takes the goods, pays the reward money, rolls the hoard into the player's inventory,
## teaches the spell, and closes the journal entry. {ok, quest_id, pay, item_ids, spell, line, error?}
func turn_in(slot: int, errand_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var r := row(errand_id)
	zzt = LoadTrace.zz(zzt, "valley_errands.gd turn_in:351")
	var qid := quest_id_of(errand_id)
	zzt = LoadTrace.zz(zzt, "valley_errands.gd turn_in:352")
	if r.is_empty():
		return {"ok": false, "error": "no such errand", "quest_id": qid}
	zzt = LoadTrace.zz(zzt, "valley_errands.gd turn_in:354")
	var e := _entry(slot, errand_id)
	zzt = LoadTrace.zz(zzt, "valley_errands.gd turn_in:355")
	if e.is_empty() or String(e.get("status", "")) != "active":
		return {"ok": false, "error": "not taken", "quest_id": qid}
	zzt = LoadTrace.zz(zzt, "valley_errands.gd turn_in:357")
	if not goal_met(slot, errand_id):
		return {"ok": false, "error": "goal not met", "quest_id": qid}
	zzt = LoadTrace.zz(zzt, "valley_errands.gd turn_in:359")
	var s := session
	zzt = LoadTrace.zz(zzt, "valley_errands.gd turn_in:360")
	var g: Dictionary = r["goal"]
	zzt = LoadTrace.zz(zzt, "valley_errands.gd turn_in:361")
	var good := String(g.get("good", ""))
	zzt = LoadTrace.zz(zzt, "valley_errands.gd turn_in:362")
	var rw: Dictionary = r["reward"]
	zzt = LoadTrace.zz(zzt, "valley_errands.gd turn_in:363")
	var pay := maxi(0, int(rw.get("pay", 0)))
	zzt = LoadTrace.zz(zzt, "valley_errands.gd turn_in:364")
	if good != "" and kind_of(r) == BRING:
		if bool(rw.get("worth", false)):          # what the goods cost at the town's stalls today, before they leave the pack
			pay += s.surfaces.buy_price(StringName(good)) * maxi(0, int(g.get("count", 0)))
		s.surfaces.credit_goods(slot, StringName(good), -maxi(0, int(g.get("count", 0))))
	zzt = LoadTrace.zz(zzt, "valley_errands.gd turn_in:368")
	if pay > 0:
		s.surfaces.credit_coin(slot, pay)   # theme-lint: ok (ValleySurfaces API name)
	zzt = LoadTrace.zz(zzt, "valley_errands.gd turn_in:370")
	var item_ids: Array = []
	zzt = LoadTrace.zz(zzt, "valley_errands.gd turn_in:371")
	var hoard := String(rw.get("hoard", ""))
	zzt = LoadTrace.zz(zzt, "valley_errands.gd turn_in:372")
	var led: Object = s.m9_world.item_ledger if s.get(&"m9_world") != null else null
	zzt = LoadTrace.zz(zzt, "valley_errands.gd turn_in:373")
	if hoard != "" and led != null and led.is_slot_active(slot):
		var got: Dictionary = led.submit_command(slot, "add_loot_hoard", {"hoard_id": hoard,
			"lair_id": absi(RealmRng.hash_string(qid)) & 0x7FFFFFFF, "found_place": String(r.get("title", errand_id))})
		item_ids = (got.get("item_ids", []) as Array).duplicate()
	zzt = LoadTrace.zz(zzt, "valley_errands.gd turn_in:377")
	if String(rw.get("good", "")) != "":                  # a town that trades goods for goods pays in them
		s.surfaces.credit_goods(slot, StringName(String(rw["good"])), int(rw.get("count", 0)))
	zzt = LoadTrace.zz(zzt, "valley_errands.gd turn_in:379")
	if s.get(&"purse") != null:   # theme-lint: ok (ValleySession member name)
		s.purse.reconcile(slot)   # theme-lint: ok (ValleySession member name)
	zzt = LoadTrace.zz(zzt, "valley_errands.gd turn_in:381")
	if bool(r.get("town", false)) and s.get(&"quest_director") != null:      # it is in the town's stores now, by the Chronicle's own deed
		s.quest_director.deed_deliver_goods(s.chronicle, slot, int(s.active_settlement_id), good, int(g.get("count", 0)) * STOCK_PER_UNIT, s.quest_log)
	zzt = LoadTrace.zz(zzt, "valley_errands.gd turn_in:383")
	var line := _said(String(r.get("giver", "")), "done", String(r.get("done_line", "")))
	zzt = LoadTrace.zz(zzt, "valley_errands.gd turn_in:384")
	s.quest_log.complete_quest(slot, qid, _tick(), line)
	zzt = LoadTrace.zz(zzt, "valley_errands.gd turn_in:385")
	return {"ok": true, "quest_id": qid, "pay": pay, "item_ids": item_ids, "spell": String(rw.get("spell", "")), "line": line}


## The spells `slot` has learned from finished errands, in registry order.
func learned_spells(slot: int) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_errands.gd learned_spells:391")
	for r: Dictionary in rows():
		var sp := String((r["reward"] as Dictionary).get("spell", ""))
		if sp == "" or out.has(sp):
			continue
		if String(_entry(slot, String(r["id"])).get("status", "")) == "completed":
			out.append(sp)
	zzt = LoadTrace.zz(zzt, "valley_errands.gd learned_spells:397")
	return out


# ------------------------------------------------------------------ the town's own work

func _rules() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ThemeData.table(TOWN_REL).get("rules", {})


func _work() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _work:408")
	var bd: Variant = s.get(&"quest_board") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _work:409")
	return (bd as Object).get(&"town_work") if bd is Object and bd != null else {}


## The town's rows as they were drawn, in the shape of a pack's row plus {town: true, town_id, until: the day it falls due}.
func town_rows() -> Array:
	var zzt := Time.get_ticks_usec()
	return _work().get("rows", [])


## Draws the town's work when it is due: every `period_days`, in another town, or when the Chronicle stands before the last
## draw (another save). Rows somebody has taken stay until they are done or due; an overdue one is closed in the journal.
func refresh() -> void:
	var zzt := Time.get_ticks_usec()
	_tend_asked()
	zzt = LoadTrace.zz(zzt, "valley_errands.gd refresh:421")
	var s := session
	zzt = LoadTrace.zz(zzt, "valley_errands.gd refresh:422")
	if s == null or s.get(&"chronicle") == null or s.get(&"quest_board") == null or not s.has_method(&"price_board") or _rules().is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_errands.gd refresh:424")
	var day := _tick() / TICKS_PER_DAY
	zzt = LoadTrace.zz(zzt, "valley_errands.gd refresh:425")
	var work := _work()
	zzt = LoadTrace.zz(zzt, "valley_errands.gd refresh:426")
	var drawn := int(work.get("day", -1))
	zzt = LoadTrace.zz(zzt, "valley_errands.gd refresh:427")
	var town := int(s.active_settlement_id)
	zzt = LoadTrace.zz(zzt, "valley_errands.gd refresh:428")
	var fresh := drawn >= 0 and day >= drawn and day < drawn + int(_rules()["period_days"]) and int(work.get("town_id", 0)) == town
	zzt = LoadTrace.zz(zzt, "valley_errands.gd refresh:429")
	if fresh and int(work.get("seen", -1)) == day:
		return
	zzt = LoadTrace.zz(zzt, "valley_errands.gd refresh:431")
	work["seen"] = day
	zzt = LoadTrace.zz(zzt, "valley_errands.gd refresh:432")
	var keep: Array = []
	zzt = LoadTrace.zz(zzt, "valley_errands.gd refresh:433")
	for r: Dictionary in work.get("rows", []):
		var held := false
		for slot: int in s.quest_log.slot_ids():
			if String(_entry(slot, String(r["id"])).get("status", "")) != "active":
				continue
			if day > int(r["until"]):
				s.quest_log.fail_quest(slot, quest_id_of(String(r["id"])), _tick(), String(r.get("late_line", "")))
			else:
				held = true
				s.quest_log.update_active_quest_snapshot(slot, quest_of(r))      # the journal counts the days too
		if held or (fresh and day <= int(r["until"])):
			keep.append(r)
	zzt = LoadTrace.zz(zzt, "valley_errands.gd refresh:445")
	work["rows"] = keep
	zzt = LoadTrace.zz(zzt, "valley_errands.gd refresh:446")
	if fresh:
		return
	zzt = LoadTrace.zz(zzt, "valley_errands.gd refresh:448")
	work["day"] = day
	zzt = LoadTrace.zz(zzt, "valley_errands.gd refresh:449")
	work["town_id"] = town
	zzt = LoadTrace.zz(zzt, "valley_errands.gd refresh:450")
	(work["rows"] as Array).append_array(_draw(day, keep))


## Up to `max` rows less those kept: the shorter the town is of a good, the likelier it asks for it.
func _draw(day: int, keep: Array) -> Array:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _draw:456")
	var doc := ThemeData.table(TOWN_REL)
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _draw:457")
	var rules := _rules()
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _draw:458")
	var board: Dictionary = s.price_board()
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _draw:459")
	var stock := {}
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _draw:460")
	for g: Dictionary in board.get("goods", []):
		stock[String(g["theme_id"])] = g
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _draw:462")
	var defs: Array = []
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _draw:463")
	var weights: Array = []
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _draw:464")
	for cap: bool in [true, false]:                         # dear goods are asked for only when there is nothing else
		for w: Dictionary in doc.get("work", []):
			var g: Dictionary = stock.get(String(w["good"]), {})
			if g.is_empty() or keep.any(func(r: Dictionary) -> bool: return String((r["goal"] as Dictionary)["good"]) == String(w["good"])):
				continue
			var days := _days_of(g)
			if (cap and int(g["shop_buy_cp"]) > int(rules["price_max"])) or (bool(w.get("only_short", false)) and days >= int(rules["short_days"])):
				continue
			defs.append(w)
			weights.append(6.0 if days < 1 else (4.0 if days < int(rules["short_days"]) else 1.0))
		if not defs.is_empty():
			break
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _draw:476")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _draw:477")
	var town := int(s.active_settlement_id)
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _draw:478")
	while not defs.is_empty() and keep.size() + out.size() < int(rules["max"]):
		var i := RealmRng.pick_weighted_index(weights, int(s.world_seed), town, RealmRng.STREAM_QST_DIRECTOR, day, 700 + out.size())
		var w: Dictionary = defs[i]
		out.append(_town_row(doc, w, stock[String(w["good"])], day))
		defs.remove_at(i)
		weights.remove_at(i)
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _draw:484")
	return out


## Days the town's stock of a good lasts at its demand.
static func _days_of(g: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var need := float(g["demand"])
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _days_of:490")
	return int(float(g["stock"]) * 30.0 / need) if need > 0.0 else 9999


func _town_row(doc: Dictionary, w: Dictionary, g: Dictionary, day: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _town_row:495")
	var rules: Dictionary = doc["rules"]
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _town_row:496")
	var words: Dictionary = doc["words"]
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _town_row:497")
	var price := int(g["shop_buy_cp"])
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _town_row:498")
	var n := 1
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _town_row:499")
	for step: Array in rules["count_by_price"]:
		if price <= int(step[0]):
			n = int(step[1])
			break
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _town_row:503")
	var cost := price * n
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _town_row:504")
	var fee := maxi(int(rules["fee_min"]), cost * int(rules["fee_pct"]) / 100)
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _town_row:505")
	var pay: int = cost + int(s.quest_director.scale_reward_coin(fee))  # theme-lint: ok (QuestDirector API name)
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _town_row:506")
	var reward := {"pay": pay}
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _town_row:507")
	var pay_words := VoiceWords.money(pay)
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _town_row:508")
	if s.surfaces.get(&"exchange") != null:                 # goods for goods: the pay is food of the same worth
		var measures := clampi(ceili(float(pay) / float(maxi(1, s.surfaces.buy_price(&"grain")))), 1, 40)
		reward = {"good": "grain", "count": measures}
		pay_words = String(words["pay_goods"]).format({"n": measures})
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _town_row:512")
	var days := _days_of(g)
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _town_row:513")
	var unit: Array = w["unit"]
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _town_row:514")
	var has := String(w["none"] if days < 1 else (w["short"] if days < int(rules["short_days"]) else w["steady"]))
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _town_row:515")
	has = has.format({"days": String(words["days_one"]) if days == 1 else String(words["days_many"]).format({"n": days})})
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _town_row:516")
	var ask := String(w["ask"]).format({"n": VoiceWords.count(n, String(unit[0]), String(unit[1])), "pay": pay_words})
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _town_row:517")
	return {"id": "%s%d_%d_%s" % [TOWN_PREFIX, int(s.active_settlement_id) & 0xFFFF, day, String(w["id"])], "town": true, "town_id": int(s.active_settlement_id), "until": day + int(rules["term_days"]), "title": String(w["title"]),
		"offer": "%s %s %s" % [has, ask, String(words["where"])], "objective": "%s %s" % [ask, String(words["where"])], "done_line": String(w["done"]),
		"late_line": String(words["late"]), "goal": {"good": String(w["good"]), "count": n}, "reward": reward}


# ------------------------------------------------------------------ the residents' own errands (asked in talk)

const MAX_ASKED := 3                # so many of them in hand at once; the rest wait

var _tended := -1


func words(key: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	rows()
	zzt = LoadTrace.zz(zzt, "valley_errands.gd words:531")
	return String(_words.get(key, "")).format(args)


func asked_rows() -> Array:
	var zzt := Time.get_ticks_usec()
	return rows().filter(func(r: Dictionary) -> bool: return r.has("ways") and String(r.get("theme", ThemeData.active_id())) == ThemeData.active_id())


## What became of a resident's errand in `slot`'s hands: {taken: day, step: bool, way, done: day, told} ({} when not taken).
func asked_state(slot: int, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (session.quest_board.asked_state as Dictionary).get("%d:%s" % [slot, id], {})


## `text` with every {resident_key} as that resident's name.
func named(text: String) -> String:
	var zzt := Time.get_ticks_usec()
	var d: ValleyDeeds = session.deeds
	zzt = LoadTrace.zz(zzt, "valley_errands.gd named:546")
	var args := {}
	zzt = LoadTrace.zz(zzt, "valley_errands.gd named:547")
	for r: Dictionary in rows():
		if r.has("giver"):
			args[String(r["giver"])] = String(d.store.first_name(d.person_by_key(String(r["giver"]))))
	zzt = LoadTrace.zz(zzt, "valley_errands.gd named:550")
	return text.format(args)


## The errand resident `key` would ask of `slot` now, {} when none.
func asks(slot: int, key: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var open := 0
	zzt = LoadTrace.zz(zzt, "valley_errands.gd asks:556")
	var out := {}
	zzt = LoadTrace.zz(zzt, "valley_errands.gd asks:557")
	for r: Dictionary in asked_rows():
		var st := asked_state(slot, String(r["id"]))
		if not st.is_empty() and not st.has("done"):
			open += 1
		elif st.is_empty() and String(r["giver"]) == key:
			out = r
	zzt = LoadTrace.zz(zzt, "valley_errands.gd asks:563")
	return out if open < MAX_ASKED else {}


func take_asked(slot: int, id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	if not asked_state(slot, id).is_empty() or not bool(accept(slot, id).get("ok", false)):
		return false
	zzt = LoadTrace.zz(zzt, "valley_errands.gd take_asked:569")
	session.quest_board.asked_state["%d:%s" % [slot, id]] = {"taken": _tick() / TICKS_PER_DAY, "step": false, "told": false}
	zzt = LoadTrace.zz(zzt, "valley_errands.gd take_asked:570")
	session.quest_log.set_objective(slot, quest_id_of(id), named(String(row(id)["objective"])))
	zzt = LoadTrace.zz(zzt, "valley_errands.gd take_asked:571")
	return true


## What `slot` can say to resident `key` for the errands he has in hand: [{id: "<errand>:step" | "<errand>:<way>", label, enabled}].
func sayings(slot: int, key: String) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_errands.gd sayings:577")
	for r: Dictionary in asked_rows():
		var st := asked_state(slot, String(r["id"]))
		if st.is_empty() or st.has("done"):
			continue
		var step: Dictionary = r.get("step", {})
		if not step.is_empty() and not bool(st["step"]):
			if String(step["at"]) == key:
				out.append({"id": "%s:step" % r["id"], "label": named(String(step["label"]))})
			continue
		for w: Dictionary in r["ways"]:
			if String(w["at"]) == key:
				out.append({"id": "%s:%s" % [r["id"], w["id"]], "label": named(String(w["label"]))})
	zzt = LoadTrace.zz(zzt, "valley_errands.gd sayings:589")
	return out


## Says one of `sayings`. {ok, text, ended}: the answer in words; a way ends the errand, with its pay and its deed.
func say(slot: int, key: String, saying: String, opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not sayings(slot, key).any(func(x: Dictionary) -> bool: return x["id"] == saying):
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "valley_errands.gd say:596")
	var s := session
	zzt = LoadTrace.zz(zzt, "valley_errands.gd say:597")
	var id := saying.get_slice(":", 0)
	zzt = LoadTrace.zz(zzt, "valley_errands.gd say:598")
	var r := row(id)
	zzt = LoadTrace.zz(zzt, "valley_errands.gd say:599")
	var st := asked_state(slot, id)
	zzt = LoadTrace.zz(zzt, "valley_errands.gd say:600")
	if saying.get_slice(":", 1) == "step":
		st["step"] = true
		s.quest_log.set_objective(slot, quest_id_of(id), named(String(r["step"]["objective"])))
		return {"ok": true, "text": named(String(r["step"]["says"])), "ended": false}
	zzt = LoadTrace.zz(zzt, "valley_errands.gd say:604")
	var w: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_errands.gd say:605")
	for x: Dictionary in r["ways"]:
		if String(x["id"]) == saying.get_slice(":", 1):
			w = x
	zzt = LoadTrace.zz(zzt, "valley_errands.gd say:608")
	if s.surfaces.coin_of(slot) < int(w.get("cost", 0)):  # theme-lint: ok (ValleySurfaces API name)
		return {"ok": false, "text": words("poor")}
	zzt = LoadTrace.zz(zzt, "valley_errands.gd say:610")
	_purse_by(slot, int(w.get("pay", 0)) - int(w.get("cost", 0)))
	zzt = LoadTrace.zz(zzt, "valley_errands.gd say:611")
	st["way"] = String(w["id"])
	zzt = LoadTrace.zz(zzt, "valley_errands.gd say:612")
	st["done"] = _tick() / TICKS_PER_DAY
	zzt = LoadTrace.zz(zzt, "valley_errands.gd say:613")
	s.quest_log.complete_quest(slot, quest_id_of(id), _tick(), named(String(w["did"])))
	zzt = LoadTrace.zz(zzt, "valley_errands.gd say:614")
	if w.has("deed"):                                    # the town remembers it as what it was, a good turn or a lie
		s.deeds.record(slot, StringName(String(w["deed"]["kind"])), opts.merged({"victim_key": String(w["deed"]["to"]), "subkind": "errand", "magnitude": 0.6}))
	zzt = LoadTrace.zz(zzt, "valley_errands.gd say:616")
	return {"ok": true, "text": named(String(w["says"])), "ended": true}


func _purse_by(slot: int, delta: int) -> void:
	var zzt := Time.get_ticks_usec()
	if delta != 0:
		session.surfaces.credit_coin(slot, delta)  # theme-lint: ok (ValleySurfaces API name)
		if session.get(&"purse") != null:  # theme-lint: ok (ValleySession member name)
			session.purse.reconcile(slot)  # theme-lint: ok (ValleySession member name)


## What came of the errand `slot` ended some days ago, as resident `key` tells it ("" for anybody), late by `late` days; it
## is told once, and what goes with it changes hands. {} when nothing is due.
func sequel(slot: int, key: String, late := 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var day := _tick() / TICKS_PER_DAY
	zzt = LoadTrace.zz(zzt, "valley_errands.gd sequel:630")
	for r: Dictionary in asked_rows():
		var st := asked_state(slot, String(r["id"]))
		if not st.has("done") or bool(st["told"]):
			continue
		for w: Dictionary in r["ways"]:
			var a: Dictionary = w["after"]
			if String(w["id"]) != String(st["way"]) or day < int(st["done"]) + int(a["days"]) + late or (key != "" and String(a["who"]) != key):
				continue
			st["told"] = true
			_purse_by(slot, int(a.get("pay", 0)))
			if a.has("good"):
				session.surfaces.credit_goods(slot, StringName(String(a["good"][0])), int(a["good"][1]))
				if session.get(&"purse") != null:  # theme-lint: ok (ValleySession member name)
					session.purse.reconcile(slot)  # theme-lint: ok (ValleySession member name)
			return {"id": String(r["id"]), "who": String(a["who"]), "text": named(String(a["text"])), "title": String(r["title"]), "way": String(w["id"])}
	zzt = LoadTrace.zz(zzt, "valley_errands.gd sequel:645")
	return {}


## Once a day: an errand left too long is over; what came of one is sent after him when he has not been by to hear it.
func _tend_asked() -> void:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _tend_asked:651")
	var day := _tick() / TICKS_PER_DAY if s != null else -1
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _tend_asked:652")
	if day < 0 or day == _tended or s.get(&"quest_board") == null or s.get(&"deeds") == null or s.quest_log == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _tend_asked:654")
	_tended = day
	zzt = LoadTrace.zz(zzt, "valley_errands.gd _tend_asked:655")
	for slot: int in s.quest_log.slot_ids():
		for r: Dictionary in asked_rows():
			var st := asked_state(slot, String(r["id"]))
			if st.is_empty() or st.has("done"):
				continue
			var left := int(st["taken"]) + int(r["days"]) - day
			if left < 0:
				st["done"] = day
				st["told"] = true
				s.quest_log.fail_quest(slot, quest_id_of(String(r["id"])), _tick(), words("late"))
			else:
				s.quest_log.update_active_quest_snapshot(slot, quest_of(r.merged({"until": day + left}, true)))
		var q := sequel(slot, "", 1)
		var tm := TownMatters.of(s)
		if not q.is_empty() and tm != null:
			tm.add_word(slot, words("title", {"title": q["title"]}), words("sends", {"who": named("{%s}" % q["who"]), "text": q["text"]}))

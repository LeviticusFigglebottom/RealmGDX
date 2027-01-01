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
var sky := Callable()               # the minute by the sky (ValleyFirstHour.now_min): the Chronicle goes by whole hours. Not saved
var _waits: Dictionary = {}       # "rules": how long the residents keep their errands back (`too_early`)

var session: Object:
	get:
		return _session_ref.get_ref() if _session_ref != null else null
	set(v):
		_session_ref = weakref(v) if v != null else null


func _init(p_session: Object = null) -> void:
	session = p_session


## Every errand row, in registry order (pack rows after the game's own). Rows without an id, a goal or a reward
## are skipped.
func rows() -> Array:
	if not _loaded:
		_loaded = true
		_rows.clear()
		var doc: Variant = DataRoot.load_json(REL)
		if doc is Dictionary:
			_words = (doc as Dictionary).get("words", {})
			_waits = (doc as Dictionary).get("rules", {})
			for r: Variant in (doc as Dictionary).get("errands", []):
				if r is Dictionary and String((r as Dictionary).get("id", "")) != "" \
						and (r as Dictionary).get("goal") is Dictionary and (r as Dictionary).get("reward") is Dictionary:
					_rows.append((r as Dictionary).duplicate(true))
		for g: Variant in (giver_doc().get("errands", []) as Array):      # work one person gives in talk, never on the board
			if g is Dictionary and String((g as Dictionary).get("giver", "")) != "" and (g as Dictionary).get("goal") is Dictionary:
				_rows.append((g as Dictionary).duplicate(true))
	return _rows


# ------------------------------------------------------------------ work one person gives (giver_work.json)

static func giver_doc() -> Dictionary:
	var v: Variant = _ThemeData.load_json(GIVER_SUB)
	return v if v is Dictionary else {}


static func giver_word(key: String) -> String:
	return String((giver_doc().get("words", {}) as Dictionary).get(key, ""))


## The work of giver_work.json alone: a row with `ways` is a resident's errand (asked_rows), though the same person may ask both.
## A notice with no giver (a mod pack's, for the board) is nobody's own work, though whoever stands in for nobody asks for "" too.
func _giver_rows(giver: String) -> Array:
	var for_him := acting_for(giver)
	return rows().filter(func(r: Dictionary) -> bool: return giver != "" and String(r.get("giver", "")) in ([giver] if for_him == "" and not planted_nobodys else [giver, for_him]) and not r.has("ways"))


## Why a person of the town is not there: "levy" (marched with the host), "fell", or "" for one who is (RealmWatch).
func away(key: String) -> String:
	var rw: Variant = session.get(&"realm_watch") if session != null and key != "" else null
	var gone := String((rw as RealmWatch).absent_keys.get(key, "")) if rw is RealmWatch else ""
	return "fell" if gone == "" and _post_empty(key) else gone


## Dead of a blade or a sickness, and nobody in their place yet (TownLives).
func _post_empty(key: String) -> bool:
	if planted_undying or session == null or key == "" or session.get(&"deeds") == null or session.deeds.store == null:
		return false
	var st: Dictionary = session.deeds.store.lives
	return (st.get("empty", {}) as Dictionary).has(key) or (st.get("fallen", {}) as Dictionary).has(key)


## Since when the days of a work in hand count: from the hour he took it, or, when its giver died over it, from the day the
## post had somebody again (whoever comes after them holds him to the work, not to days in which nobody could be told).
func _counts_from(slot: int, r: Dictionary) -> int:
	var from := int(_entry(slot, String(r["id"])).get("accepted_tick", 0))
	var giver := String(r["giver"])
	if planted_undying:
		return from
	if stands_for(giver) == giver and _post_empty(giver):
		return _tick()
	var st: Dictionary = session.deeds.store.lives if session.get(&"deeds") != null and session.deeds.store != null else {}
	return maxi(from, int(((st.get("posts", {}) as Dictionary).get(giver, {}) as Dictionary).get("since", 0)) * 1440)


## Who hands out `giver`'s work now: themselves, or while they are away the first of their deputies who is in town.
func stands_for(giver: String) -> String:
	if away(giver) == "":
		return giver
	for k: Variant in ((giver_doc().get("deputies", {}) as Dictionary).get(giver, {}) as Dictionary).get("keys", []):
		if away(String(k)) == "":
			return String(k)
	return giver


## The absent giver whose list `key` holds, "" for nobody's.
func acting_for(key: String) -> String:
	for g: String in (giver_doc().get("deputies", {}) as Dictionary):
		if g != key and stands_for(g) == key:
			return g
	return ""


## `t` as it is said now: by the giver, or by the deputy who reads it from their list (`how`: "levy", "fell" or "done").
func _said(giver: String, how: String, t: String) -> String:
	var w := String(((giver_doc().get("deputies", {}) as Dictionary).get(giver, {}) as Dictionary).get(how, "")) if stands_for(giver) != giver else ""
	if w == "":
		return t
	var words := _name_of(giver).split(" ", false)
	return w.replace("{first}", words[maxi(0, words.size() - 2)] if not words.is_empty() else "").replace("{offer}", t)


## The work as its giver speaks of it in a talk: `first` what it is about, `reply` what he may ask then, `ask` the work itself. A deputy
## says first whose list it is.
func asked_aloud(giver: String, quest_id: String) -> Dictionary:
	var r := row(quest_id.trim_prefix(ERRAND_PREFIX))
	var whose := _said(String(r["giver"]), away(String(r["giver"])), "").strip_edges()
	var out := {"first": (whose.trim_prefix("\"").trim_suffix("\"") + " " + String(r.get("first", ""))).strip_edges(), "ask": String(r["offer"])}
	if r.has("reply"):                   # (a pack's row may leave both out: the common words stand for them)
		out["reply"] = String(r["reply"])
	return out


## Whether `giver` (a cast key) has work of their own to give, now or ever.
func is_giver(giver: String) -> bool:
	return not _giver_rows(giver).is_empty()


func only_own(giver: String) -> bool:
	return giver in (giver_doc().get("only_own", []) as Array)


## What `slot` has in hand from `giver`: the row, {} when nothing. One whose days have run out lapses here.
func in_hand(slot: int, giver: String) -> Dictionary:
	for r: Dictionary in _giver_rows(giver):
		var e := _entry(slot, String(r["id"]))
		if String(e.get("status", "")) != "active":
			continue
		if _tick() - _counts_from(slot, r) > int(r.get("days", DEFAULT_DAYS)) * 1440:
			session.quest_log.fail_quest(slot, quest_id_of(String(r["id"])), _tick(), giver_word("lapsed"))
			continue
		return r
	return {}


## The work `giver` asks `slot` for now, as a quest record: the first not yet taken, `gap_days` after the last was
## settled; {} while one is in hand and when all are done.
func offer_of(slot: int, giver: String) -> Dictionary:
	if not in_hand(slot, giver).is_empty():
		return {}
	var last := -1000000000
	var next: Dictionary = {}
	for r: Dictionary in _giver_rows(giver):
		var e := _entry(slot, String(r["id"]))
		if not e.is_empty():
			last = maxi(last, int(e.get("closed_tick", 0)))
		elif next.is_empty() and away(String((r["goal"] as Dictionary).get("tell", ""))) == "":
			next = r
	return quest_of(next) if not next.is_empty() and _tick() - last >= int(giver_doc().get("gap_days", 1)) * 1440 else {}


## `slot` speaks with `key`: word they were to carry to them is told now. The person's answers, one per job.
func tell(slot: int, key: String) -> Array[String]:
	var out: Array[String] = []
	for r: Dictionary in rows():
		if String((r["goal"] as Dictionary).get("tell", "")) != key or key == "" or in_hand(slot, String(r["giver"])) != r or _told(slot, r):
			continue
		(session.quest_log.accepted_entry(slot, quest_id_of(String(r["id"])))["notes"] as Array).append(String(r["told_note"]))
		out.append(String(r.get("heard", "")))
	return out


func _told(slot: int, r: Dictionary) -> bool:
	return String(r.get("told_note", "")) in (_entry(slot, String(r["id"])).get("notes", []) as Array)


func row(errand_id: String) -> Dictionary:
	for r: Dictionary in rows() + town_rows():
		if String(r["id"]) == errand_id:
			return r
	return {}


static func quest_id_of(errand_id: String) -> String:
	return ERRAND_PREFIX + errand_id


static func is_errand_quest(quest_id: String) -> bool:
	return quest_id.begins_with(ERRAND_PREFIX)


func _settlement_of(r: Dictionary) -> int:
	var s := session
	if r.has("town_id"):
		return int(r["town_id"])
	var key := String(r.get("settlement", ""))
	if key != "" and s != null and s.get(&"valley_map") != null:
		for h: Dictionary in s.valley_map.hamlets:
			if String(h.get("key", "")) == key:
				return int(h.get("settlement_id", 0))
	return int(s.active_settlement_id) if s != null else 0


## The errand as a quest record (the shape QuestDirector's quests have, so the journal and the board read it alike).
func quest_of(r: Dictionary) -> Dictionary:
	var goal: Dictionary = r["goal"]
	var giver := String(r.get("giver", ""))
	var who := _name_of(stands_for(giver))
	var offer := _said(giver, away(giver), String(r.get("offer", "")))
	if r.has("ways"):                                   # a resident's errand: the journal keeps why they asked, in their words
		offer = named(String(r.get("ask", "")))
	var objective := String(r.get("objective", "")).replace(_name_of(giver), who) if who != "" else String(r.get("objective", ""))
	return {
		"quest_id": quest_id_of(String(r["id"])), "giver_name": who, "state": "active", "state_token": "open", "quest_kind": QUEST_KIND,
		"situation_kind": QUEST_KIND, "settlement_id": _settlement_of(r), "template_id": String(r["id"]),
		"surfaces": {"title": named(String(r.get("title", r["id"]))), "notice": named(offer),      # the card tells it the moment it is taken
			"objective": named(objective), "journal_full": named(offer if offer != "" else objective)},
		"clock": {"days_remaining": maxi(1, int(r.get("days", DEFAULT_DAYS))) if not r.has("until") else maxi(0, int(r["until"]) - _tick() / TICKS_PER_DAY), "stage": "simmer", "clock_kind": "standard"},
		"goal": {"good": String(goal.get("good", "")), "count": maxi(0, int(goal.get("count", 0)))},
	}


func _name_of(giver: String) -> String:
	var s := session
	var d: Object = s.get(&"deeds") if s != null and giver != "" else null
	if d == null:
		return ""
	var id := int(d.call(&"person_by_key", giver))
	return String((d.call(&"ensure") as Object).call(&"display_name", id)) if id != 0 else ""


func _entry(slot: int, errand_id: String) -> Dictionary:
	var s := session
	if s == null or s.get(&"quest_log") == null:
		return {}
	return s.quest_log.get_entry(slot, quest_id_of(errand_id))


## The errands on the board for `slot`: those not finished, each as a quest record plus `accepted` and `ready`
## (accepted and the goal is in the player's pack). The town's own work fills the board up to its `max` beside the
## `world_n` notices the world posted; what is taken stays.
func open_for(slot: int, world_n: int = 0) -> Array:
	refresh()
	var out: Array = []
	var room := int(_rules().get("max", 0)) - world_n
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
	return out


func goal_met(slot: int, errand_id: String) -> bool:
	var r := row(errand_id)
	var s := session
	if r.is_empty() or s == null or s.get(&"surfaces") == null or not s.surfaces.has_player(slot):
		return false
	var g: Dictionary = r["goal"]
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
	if g.has("tell"):
		return _told(slot, r)
	var good := String(g.get("good", ""))
	return good == "" or s.surfaces.goods_of(slot, StringName(good)) >= maxi(0, int(g.get("count", 0)))


## The good that the errand behind the journal entry `quest_id` still wants bought, "" when none.
func still_wanted(slot: int, quest_id: String) -> String:
	if not is_errand_quest(quest_id):
		return ""
	var r := row(quest_id.trim_prefix(ERRAND_PREFIX))
	if r.is_empty() or kind_of(r) != BRING or goal_met(slot, String(r["id"])):
		return ""
	return String((r["goal"] as Dictionary).get("good", ""))


## How many of `good` the errands in `slot`'s hands want together: at the counter he is told what he has of it.
func asked_of(slot: int, good: String) -> int:
	var n := 0
	for e: Dictionary in session.quest_log.get_entries(slot, "active"):
		var qid := String(e.get("quest_id", ""))
		var r := row(qid.trim_prefix(ERRAND_PREFIX)) if is_errand_quest(qid) else {}
		if not r.is_empty() and kind_of(r) == BRING and String((r["goal"] as Dictionary).get("good", "")) == good:
			n += maxi(0, int((r["goal"] as Dictionary).get("count", 0)))
	return n


## What the goal line says of the town's own work now: what is still to be bought and where, or where to hand it in ("" for any other
## errand, whose objective says it). The objective itself is the notice's sentence, too long for the line, and says "here" (S32).
func line_now(slot: int, errand_id: String) -> String:
	var r := row(errand_id)
	if r.is_empty() or planted_notice_line:
		return ""
	if r.has("giver") and not r.has("ways"):               # done but for telling whoever gave it: the mark is theirs, and so is the line
		return giver_word("goal_told" if (r["goal"] as Dictionary).has("tell") else "goal_give").format({"name": _name_of(stands_for(String(r["giver"])))}) if goal_met(slot, errand_id) else ""
	if not bool(r.get("town", false)):
		return ""
	var good := String((r["goal"] as Dictionary).get("good", ""))
	var n := int((r["goal"] as Dictionary).get("count", 0))
	var met := goal_met(slot, errand_id)
	var doc := ThemeData.table(TOWN_REL)
	for w: Dictionary in doc.get("work", []):
		if String(w["good"]) == good:
			var left := n if met else n - int(session.surfaces.goods_of(slot, StringName(good)))
			var key := "goal_hand" if met else "goal_buy"
			if int(r["town_id"]) != AwayTown.home_of(session):      # another town's board: the line names the town
				key += "_far" if met or r.has("from") else "_in"
			return String((doc["words"] as Dictionary).get(key, "")).format({"n": VoiceWords.count(left, String(w["unit"][0]), String(w["unit"][1])),
				"place": session.settlement_name(int(r["town_id"])), "from": String(r.get("from_name", ""))})
	return ""


static func kind_of(r: Dictionary) -> String:
	return String((r["goal"] as Dictionary).get("kind", BRING))


## Gives the word an errand of `slot`'s carries to the townsman `key`: the words said, [] when there are none for them.
func give_word(slot: int, key: String) -> Array[String]:
	var out: Array[String] = []
	for r: Dictionary in rows():
		var g: Dictionary = r["goal"]
		var e := _entry(slot, String(r["id"]))
		if kind_of(r) == WORD and String(g.get("to", "")) == key and String(e.get("status", "")) == "active" and not e.has(TOLD):
			if bool(session.quest_log.mark_entry(slot, quest_id_of(String(r["id"])), TOLD, _tick())):
				out.append(String(g.get("say", "")))
	return out


## ResidentTalk._show's hook: on opening, the player gives the word an errand of theirs carries to this person.
static func talk_decorate(talk: Object, out: Dictionary, opening: bool) -> Dictionary:
	if not opening or bool(out.get("closed", false)) or String(talk.get(&"talking_key")) == "":
		return out
	var host: Variant = talk.call(&"host_node") if talk.has_method(&"host_node") else null
	var s: Variant = (host as Object).get(&"session") if host is Object and is_instance_valid(host) else null
	if not (s is Object) or not (s.get(&"quest_board") is Object):
		return out
	var lines: Array = out.get("lines", [])
	for said: String in s.quest_board.errand_book().give_word(int(talk.get(&"player_slot")), String(talk.get(&"talking_key"))):
		lines.append({who = int(out.get("npc", 0)), text = said, kind = "errand_word"})
	out["lines"] = lines
	return out


func _tick() -> int:
	var s := session
	if s != null and s.get(&"chronicle") != null:
		return int(s.chronicle.call(&"get_tick"))
	return 0


## Takes the errand into `slot`'s journal. {ok, quest_id, error?}
func accept(slot: int, errand_id: String) -> Dictionary:
	var r := row(errand_id)
	if r.is_empty():
		return {"ok": false, "error": "no such errand", "quest_id": quest_id_of(errand_id)}
	var s := session
	if s == null or s.get(&"quest_log") == null:
		return {"ok": false, "error": "no session"}
	if not _entry(slot, errand_id).is_empty():
		return {"ok": false, "error": "already taken", "quest_id": quest_id_of(errand_id)}
	var q := quest_of(r)
	var ok: bool = s.quest_log.accept_quest(slot, q, _tick())
	if ok:
		var of_town := bool(r.get("town", false))
		s.quest_log.set_task(slot, quest_id_of(errand_id), {"who": String(q["giver_name"]) if String(q["giver_name"]) != "" else String(s.settlement_name(int(q["settlement_id"]))), "why": String(q["surfaces"]["journal_full"]),
			"scale": PlayerQuestLog.SCALE_TOWN if of_town else PlayerQuestLog.SCALE_ERRAND, "due": _tick() / TICKS_PER_DAY + int(q["clock"]["days_remaining"]),
			"if_late": String((ThemeData.table(TOWN_REL).get("words", {}) as Dictionary).get("if_late", "")) if of_town else (words("if_late") if r.has("ways") else giver_word("if_late"))})
	return {"ok": ok, "quest_id": quest_id_of(errand_id), "error": "" if ok else "the journal refused it"}


## Hands the goal in at the board: takes the goods, pays the reward money, rolls the hoard into the player's inventory,
## teaches the spell, and closes the journal entry. {ok, quest_id, pay, item_ids, spell, line, error?}
func turn_in(slot: int, errand_id: String) -> Dictionary:
	var r := row(errand_id)
	var qid := quest_id_of(errand_id)
	if r.is_empty():
		return {"ok": false, "error": "no such errand", "quest_id": qid}
	var e := _entry(slot, errand_id)
	if e.is_empty() or String(e.get("status", "")) != "active":
		return {"ok": false, "error": "not taken", "quest_id": qid}
	if not goal_met(slot, errand_id):
		return {"ok": false, "error": "goal not met", "quest_id": qid}
	var s := session
	var g: Dictionary = r["goal"]
	var good := String(g.get("good", ""))
	var rw: Dictionary = r["reward"]
	var pay := maxi(0, int(rw.get("pay", 0)))
	if good != "" and kind_of(r) == BRING:
		if bool(rw.get("worth", false)):          # what the goods cost at the town's stalls today, before they leave the pack
			pay += s.surfaces.buy_price(StringName(good)) * maxi(0, int(g.get("count", 0)))
		s.surfaces.credit_goods(slot, StringName(good), -maxi(0, int(g.get("count", 0))))
	if pay > 0:
		s.surfaces.credit_coin(slot, pay)   # theme-lint: ok (ValleySurfaces API name)
	var item_ids: Array = []
	var hoard := String(rw.get("hoard", ""))
	var led: Object = s.m9_world.item_ledger if s.get(&"m9_world") != null else null
	if hoard != "" and led != null and led.is_slot_active(slot):
		var got: Dictionary = led.submit_command(slot, "add_loot_hoard", {"hoard_id": hoard,
			"lair_id": absi(RealmRng.hash_string(qid)) & 0x7FFFFFFF, "found_place": String(r.get("title", errand_id))})
		item_ids = (got.get("item_ids", []) as Array).duplicate()
	if String(rw.get("good", "")) != "":                  # a town that trades goods for goods pays in them
		s.surfaces.credit_goods(slot, StringName(String(rw["good"])), int(rw.get("count", 0)))
	if s.get(&"purse") != null:   # theme-lint: ok (ValleySession member name)
		s.purse.reconcile(slot)   # theme-lint: ok (ValleySession member name)
	if bool(r.get("town", false)) and s.get(&"quest_director") != null:      # it is in the town's stores now, by the Chronicle's own deed
		s.quest_director.deed_deliver_goods(s.chronicle, slot, int(r["town_id"]), good, int(g.get("count", 0)) * STOCK_PER_UNIT, s.quest_log)
	var line := _said(String(r.get("giver", "")), "done", String(r.get("done_line", "")))
	s.quest_log.complete_quest(slot, qid, _tick(), line)
	return {"ok": true, "quest_id": qid, "pay": pay, "item_ids": item_ids, "spell": String(rw.get("spell", "")), "line": line}


## The spells `slot` has learned from finished errands, in registry order.
func learned_spells(slot: int) -> Array[String]:
	var out: Array[String] = []
	for r: Dictionary in rows():
		var sp := String((r["reward"] as Dictionary).get("spell", ""))
		if sp == "" or out.has(sp):
			continue
		if String(_entry(slot, String(r["id"])).get("status", "")) == "completed":
			out.append(sp)
	return out


# ------------------------------------------------------------------ the town's own work

func _rules() -> Dictionary:
	return ThemeData.table(TOWN_REL).get("rules", {})


func _work() -> Dictionary:
	var s := session
	var bd: Variant = s.get(&"quest_board") if s != null else null
	return (bd as Object).get(&"town_work") if bd is Object and bd != null else {}


## The town's rows as they were drawn, in the shape of a pack's row plus {town: true, town_id, until: the day it falls due}.
func town_rows() -> Array:
	return _work().get("rows", [])


## Draws the town's work when it is due: every `period_days`, in another town, or when the Chronicle stands before the last
## draw (another save). Rows somebody has taken stay until they are done or due; an overdue one is closed in the journal.
func refresh() -> void:
	_tend_asked()
	_tend_asleep()
	var s := session
	if s == null or s.get(&"chronicle") == null or s.get(&"quest_board") == null or not s.has_method(&"price_board") or _rules().is_empty():
		return
	var day := _tick() / TICKS_PER_DAY
	var work := _work()
	var town := int(s.active_settlement_id)
	var towns: Dictionary = work.get_or_add("towns", {})      # every town its own days: who walks out and comes back finds the same notices
	if int(work.get("town_id", 0)) != 0 and not towns.has(str(int(work["town_id"]))):
		towns[str(int(work["town_id"]))] = int(work.get("day", -1))      # a journey from before
	var period := int(_rules()["period_days"])
	for k: String in towns.keys():
		if day < int(towns[k]) or day >= int(towns[k]) + period:
			towns.erase(k)
	var fresh := towns.has(str(town))
	if fresh and int(work.get("seen", -1)) == day and int(work.get("town_id", 0)) == town:
		return
	work["seen"] = day
	var keep: Array = []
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
		if held or (towns.has(str(int(r["town_id"]))) and day <= int(r["until"])):
			keep.append(r)
	work["rows"] = keep
	work["town_id"] = town
	if fresh:
		work["day"] = int(towns[str(town)])
		return
	work["day"] = day
	towns[str(town)] = day
	(work["rows"] as Array).append_array(_draw(day, keep.filter(func(r: Dictionary) -> bool: return int(r["town_id"]) == town)))


## Up to `max` rows less those kept: the shorter the town is of a good, the likelier it asks for it.
func _draw(day: int, keep: Array) -> Array:
	var s := session
	var doc := ThemeData.table(TOWN_REL)
	var rules := _rules()
	var board: Dictionary = s.price_board()
	var stock := {}
	for g: Dictionary in board.get("goods", []):
		stock[String(g["theme_id"])] = g
	var defs: Array = []
	var weights: Array = []
	var town := int(s.active_settlement_id)
	var away: bool = town != AwayTown.home_of(s)
	if away and not TownWorkPlace.country(s, town):
		return []                                         # no board on its square
	var market := TownWorkPlace.market(s, town) if away else &""
	for cap: bool in [true, false]:                         # dear goods are asked for only when there is nothing else
		for w: Dictionary in doc.get("work", []):
			var g: Dictionary = stock.get(String(w["good"]), {})
			if g.is_empty() or keep.any(func(r: Dictionary) -> bool: return String((r["goal"] as Dictionary)["good"]) == String(w["good"])):
				continue
			var days := _days_of(g)
			if away:                                      # a town of the country: what runs short and its own stalls sell, or what nobody there sells
				g = g.duplicate()
				var from := {} if TownWorkPlace.sells(s, town, String(w["good"])) else TownWorkPlace.seller(s, town, String(w["good"]))
				var at := market if from.is_empty() else TownWorkPlace.market(s, int(from["sid"]))
				if from.is_empty() and (days >= int(rules["short_days"]) or not TownWorkPlace.sells(s, town, String(w["good"]))):
					continue
				g["shop_buy_cp"] = maxi(s.surfaces.buy_price(StringName(String(w["good"])), market), s.surfaces.buy_price(StringName(String(w["good"])), at))
				if int((s.surfaces.market_of(at).get("stock", {}) as Dictionary).get(StringName(String(w["good"])), 0)) < _count_at(int(g["shop_buy_cp"])):
					continue
				if not from.is_empty():
					g["from"] = from
				stock[String(w["good"])] = g
			elif not planted_no_stock and int(s.surfaces.market.stock.get(StringName(String(w["good"])), 0)) < _count_at(int(g["shop_buy_cp"])):
				continue                                  # the stalls have not so many: nobody could bring them (S32)
			if (cap and int(g["shop_buy_cp"]) > int(rules["price_max"])) or (bool(w.get("only_short", false)) and days >= int(rules["short_days"])):
				continue
			defs.append(w)
			weights.append(6.0 if days < 1 else (4.0 if days < int(rules["short_days"]) else 1.0))
		if not defs.is_empty():
			break
	var out: Array = []
	while not defs.is_empty() and keep.size() + out.size() < int(rules["max"]):
		var i := RealmRng.pick_weighted_index(weights, int(s.world_seed), town, RealmRng.STREAM_QST_DIRECTOR, day, 700 + out.size())
		var w: Dictionary = defs[i]
		out.append(_town_row(doc, w, stock[String(w["good"])], day))
		defs.remove_at(i)
		weights.remove_at(i)
	return out


## Days the town's stock of a good lasts at its demand.
static func _days_of(g: Dictionary) -> int:
	var need := float(g["demand"])
	return int(float(g["stock"]) * 30.0 / need) if need > 0.0 else 9999


func _count_at(price: int) -> int:
	for step: Array in _rules()["count_by_price"]:
		if price <= int(step[0]):
			return int(step[1])
	return 1


func _town_row(doc: Dictionary, w: Dictionary, g: Dictionary, day: int) -> Dictionary:
	var s := session
	var rules: Dictionary = doc["rules"]
	var words: Dictionary = doc["words"]
	var price := int(g["shop_buy_cp"])
	var n := _count_at(price)
	var cost := price * n
	var from: Dictionary = g.get("from", {})                 # another town's stalls have it: a day's way, and paid as one
	var fee := maxi(int(rules["fee_min"]), cost * int(rules["fee_pct"]) / 100) if from.is_empty() else maxi(int(rules["fee_far_min"]), cost * int(rules["fee_far_pct"]) / 100)
	var pay: int = cost + int(s.quest_director.scale_reward_coin(fee))  # theme-lint: ok (QuestDirector API name)
	var reward := {"pay": pay}
	var pay_words := VoiceWords.money(pay)
	if s.surfaces.get(&"exchange") != null:                 # goods for goods: the pay is food of the same worth
		var measures := clampi(ceili(float(pay) / float(maxi(1, s.surfaces.buy_price(&"grain")))), 1, 40)
		reward = {"good": "grain", "count": measures}
		pay_words = String(words["pay_goods"]).format({"n": measures})
	var days := _days_of(g)
	var unit: Array = w["unit"]
	var has := String(w["none"] if days < 1 else (w["short"] if days < int(rules["short_days"]) else w["steady"]))
	has = has.format({"days": String(words["days_one"]) if days == 1 else String(words["days_many"]).format({"n": days})})
	var ask := String(w["ask"]).format({"n": VoiceWords.count(n, String(unit[0]), String(unit[1])), "pay": pay_words})
	var where := String(words["where"])
	if not from.is_empty():
		has = String(w["nowhere"])
		where = String(words["where_far"]).format({"place": from["name"]})
	var out := {"id": "%s%d_%d_%s" % [TOWN_PREFIX, int(s.active_settlement_id) & 0xFFFF, day, String(w["id"])], "town": true, "town_id": int(s.active_settlement_id), "until": day + int(rules["term_days"]), "title": String(w["title"]),
		"offer": "%s %s %s" % [has, ask, where], "objective": "%s %s" % [ask, where], "done_line": String(w["done"]),
		"late_line": String(words["late"]), "goal": {"good": String(w["good"]), "count": n}, "reward": reward}
	if not from.is_empty():
		out["from"] = int(from["sid"])
		out["from_name"] = String(from["name"])
	return out


# ------------------------------------------------------------------ the residents' own errands (asked in talk)

const MAX_ASKED := 3                # so many of them in hand at once; the rest wait

var _tended := -1


func words(key: String, args: Dictionary = {}) -> String:
	rows()
	return String(_words.get(key, "")).format(args)


func asked_rows() -> Array:
	return rows().filter(func(r: Dictionary) -> bool: return r.has("ways") and String(r.get("theme", ThemeData.active_id())) == ThemeData.active_id())


## What became of a resident's errand in `slot`'s hands: {taken: day, step: bool, way, done: day, told} ({} when not taken).
func asked_state(slot: int, id: String) -> Dictionary:
	return (session.quest_board.asked_state as Dictionary).get("%d:%s" % [slot, id], {})


## `text` with every {resident_key} as that resident's name; `st` (asked_state): as they were called when he took the errand.
func named(text: String, st := {}) -> String:
	var d: ValleyDeeds = session.deeds
	var args := {}
	for r: Dictionary in rows():
		if r.has("giver"):
			args[String(r["giver"])] = String(d.store.first_name(d.person_by_key(String(r["giver"]))))
	for key: String in st.get("who", {}):
		args[key] = String(st["who"][key][1])
	return text.format(args)


# ---- when somebody in it dies (TownLives fills their post within days, and an heir knows nothing of a favour)

## Everybody the errand needs: who asks, who is asked, who is told.
static func people_of(r: Dictionary) -> Array[String]:
	var out: Array[String] = [String(r["giver"])]
	if r.has("step"):
		out.append(String(r["step"]["at"]))
	for w: Dictionary in r["ways"]:
		out.append(String(w["at"]))
		out.append(String(w["after"]["who"]))
	return out


## Writes down who they are, once: the errand is these people's, not whoever keeps their post later.
func _know(st: Dictionary, r: Dictionary) -> void:
	if st.has("who"):
		return
	var d: ValleyDeeds = session.deeds
	st["who"] = {}
	for key: String in people_of(r):
		var pid := d.person_by_key(key)
		st["who"][key] = [pid, String(d.store.first_name(pid))]


## Tests only, the planted fault: nobody notices who died.
static var planted_undying := false
static var planted_all_at_once := false       # tests: as it was, whoever he came to see for another asked him something of their own first
static var planted_nobodys := false           # tests: as it was, a notice nobody gives was everybody's own work
static var planted_no_stock := false          # tests: as it was, it asked for what no stall has
static var planted_notice_line := false      # tests: as it was, the notice's own sentence on the goal line


## Is this one dead since he took the errand?
func lost(st: Dictionary, key: String) -> bool:
	var was: Array = (st.get("who", {}) as Dictionary).get(key, [])
	return not planted_undying and not was.is_empty() and int(was[0]) != 0 and not _lives(int(was[0]))


func _lives(pid: int) -> bool:
	var s: Object = session.deeds.store
	return s.persons.has(pid) and (int(s.persons[pid].flags) & ValleyDeeds.E.P_ALIVE) != 0


## Did `slot` kill them himself (the people's own record of it, seen or unseen)?
func _slew(slot: int, pid: int) -> bool:
	var s: Object = session.deeds.store
	var me := int(session.deeds.join_slot(slot))
	var kill := ValleyDeeds.E.deed_kind(&"Kill")
	for e: Dictionary in s.events.values():
		if int(e["deed_kind"]) == kill and [me, ValleyDeeds.E.R_AGENT] in e["actors"] and (e["actors"] as Array).any(func(a: Array) -> bool: return int(a[0]) == pid):
			return true
	return false


## Whose death leaves the errand without an end ("" while there is a way): who must be asked first, or all who could be told.
func dead_end(st: Dictionary, r: Dictionary) -> String:
	if r.has("step") and not bool(st["step"]) and lost(st, String(r["step"]["at"])):
		return String(r["step"]["at"])
	if (r["ways"] as Array).all(func(w: Dictionary) -> bool: return lost(st, String(w["at"]))):
		return String(r["ways"][0]["at"])
	return ""


## Does the town still leave him alone with its errands (the lead, 1 January)? A newcomer on the first line until his first evening is done (he has
## spoken with Marta or slept in her house, and it is morning) or two days have gone by, whichever comes first: Wilkin's matter must not shut the
## town's mouth for whoever goes his own way. Everybody else for the first ten minutes alone.
func too_early(slot: int) -> bool:
	var l := OrientationLine.of(session)
	if l == null or not l.has_slot(slot) or OrientationLine.planted_all_at_once:
		return false
	rows()                                           # (reads the numbers)
	var began := int(l.state(slot).get("offered_tick", 0))
	if not l.holds_others(slot):
		return (int(sky.call()) if sky.is_valid() else _tick()) - began < int(_waits.get("first_minutes", 0))
	var dawn := began - posmod(began - WilkinLine.LATE_UNTIL, TICKS_PER_DAY) + TICKS_PER_DAY
	var evening_over := _tick() >= dawn and l.marta_knows(slot) != OrientationLine.MARTA_NEW
	return not evening_over and _tick() - began < int(_waits.get("newcomer_days", 0)) * TICKS_PER_DAY


## The errand resident `key` would ask of `slot` now, {} when none.
func asks(slot: int, key: String) -> Dictionary:
	if too_early(slot):
		return {}
	var most := 1 if OrientationLine.holds(session, slot) else MAX_ASKED      # while Wilkin is still missing one at a time
	var open := 0
	var out := {}
	for r: Dictionary in asked_rows():
		var st := asked_state(slot, String(r["id"]))
		if not st.is_empty() and not st.has("done"):
			open += 1
		elif st.is_empty() and String(r["giver"]) == key and people_of(r).all(_as_ever):
			out = r
	if not planted_all_at_once and not sayings(slot, key).is_empty():
		return {}                                        # he has come with somebody else's business: one thing at a time
	return out if open < most else {}


## Is this resident alive and the one the errands were written of, not an heir under the same key?
func _as_ever(key: String) -> bool:
	var pid := int(session.deeds.person_by_key(key))
	return planted_undying or pid == 0 or not TownLives.first_gone(session.deeds.store, key)


func take_asked(slot: int, id: String) -> bool:
	if not asked_state(slot, id).is_empty() or not bool(accept(slot, id).get("ok", false)):
		return false
	session.quest_board.asked_state["%d:%s" % [slot, id]] = {"taken": _tick() / TICKS_PER_DAY, "step": false, "told": false}
	_know(asked_state(slot, id), row(id))
	session.quest_log.set_objective(slot, quest_id_of(id), named(String(row(id)["objective"])))
	return true


## What `slot` can say to resident `key` for the errands he has in hand: [{id: "<errand>:step" | "<errand>:<way>", label, enabled}].
func sayings(slot: int, key: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r: Dictionary in asked_rows():
		var st := asked_state(slot, String(r["id"]))
		if st.is_empty() or st.has("done"):
			continue
		var step: Dictionary = r.get("step", {})
		if not step.is_empty() and not bool(st["step"]):
			if String(step["at"]) == key and not lost(st, key):
				out.append({"id": "%s:step" % r["id"], "label": named(String(step["label"]), st)})
			continue
		for w: Dictionary in r["ways"]:
			if String(w["at"]) == key and not lost(st, key):
				out.append({"id": "%s:%s" % [r["id"], w["id"]], "label": named(String(w["label"]), st)})
	return out


## Says one of `sayings`. {ok, text, ended}: the answer in words; a way ends the errand, with its pay and its deed.
func say(slot: int, key: String, saying: String, opts: Dictionary = {}) -> Dictionary:
	if not sayings(slot, key).any(func(x: Dictionary) -> bool: return x["id"] == saying):
		return {"ok": false, "text": ""}
	var s := session
	var id := saying.get_slice(":", 0)
	var r := row(id)
	var st := asked_state(slot, id)
	if saying.get_slice(":", 1) == "step":
		st["step"] = true
		s.quest_log.set_objective(slot, quest_id_of(id), named(String(r["step"]["objective"]), st))
		s.quest_log.turn_aim(slot, quest_id_of(id))
		return {"ok": true, "text": named(String(r["step"]["says"]), st), "ended": false}
	var w: Dictionary = {}
	for x: Dictionary in r["ways"]:
		if String(x["id"]) == saying.get_slice(":", 1):
			w = x
	if s.surfaces.coin_of(slot) < int(w.get("cost", 0)):  # theme-lint: ok (ValleySurfaces API name)
		return {"ok": false, "text": words("poor")}
	_purse_by(slot, int(w.get("pay", 0)) - int(w.get("cost", 0)))
	st["way"] = String(w["id"])
	st["done"] = _tick() / TICKS_PER_DAY
	s.quest_log.complete_quest(slot, quest_id_of(id), _tick(), named(String(w["did"]), st))
	if w.has("deed"):                                    # the town remembers it as what it was, a good turn or a lie
		s.deeds.record(slot, StringName(String(w["deed"]["kind"])), opts.merged({"victim_key": String(w["deed"]["to"]), "subkind": "errand", "magnitude": 0.6}))
	return {"ok": true, "text": named(String(w["says"]), st), "ended": true}


func _purse_by(slot: int, delta: int) -> void:
	if delta != 0:
		session.surfaces.credit_coin(slot, delta)  # theme-lint: ok (ValleySurfaces API name)
		if session.get(&"purse") != null:  # theme-lint: ok (ValleySession member name)
			session.purse.reconcile(slot)  # theme-lint: ok (ValleySession member name)


## What came of the errand `slot` ended some days ago, as resident `key` tells it ("" for anybody), late by `late` days; it
## is told once, and what goes with it changes hands. {} when nothing is due.
func sequel(slot: int, key: String, late := 0) -> Dictionary:
	var day := _tick() / TICKS_PER_DAY
	for r: Dictionary in asked_rows():
		var st := asked_state(slot, String(r["id"]))
		if not st.has("done") or bool(st["told"]):
			continue
		for w: Dictionary in r["ways"]:
			var a: Dictionary = w["after"]
			if String(w["id"]) != String(st["way"]) or day < int(st["done"]) + int(a["days"]) + late or (key != "" and String(a["who"]) != key):
				continue
			var dead := lost(st, String(a["who"]))
			var owed := int(a.get("pay", 0)) > 0 or a.has("good")
			if dead and (not owed or _slew(slot, int(st["who"][a["who"]][0]))):      # no words from the dead; and nothing for whoever killed them
				st["told"] = true
				continue
			if dead and late == 0 and not _lives(int(session.deeds.person_by_key(String(a["who"])))):
				continue                              # their house still mourns: it sends what was earned
			st["told"] = true
			_purse_by(slot, int(a.get("pay", 0)))
			if a.has("good"):
				session.surfaces.credit_goods(slot, StringName(String(a["good"][0])), int(a["good"][1]))
				if session.get(&"purse") != null:  # theme-lint: ok (ValleySession member name)
					session.purse.reconcile(slot)  # theme-lint: ok (ValleySession member name)
			if dead:
				var late_one := String(st["who"][a["who"]][1])
				return {"id": String(r["id"]), "who": String(a["who"]), "name": words("house_of", {"who": late_one}), "text": words("kept_word", {"who": late_one}),
					"title": String(r["title"]), "way": String(w["id"])}
			return {"id": String(r["id"]), "who": String(a["who"]), "text": named(String(a["text"]), st), "title": String(r["title"]), "way": String(w["id"])}
	return {}


## An errand in the journal that no row here knows came with a mod that is off now: it waits, and the journal says so. With the
## mod on again it has its own words back and goes on.
func _tend_asleep() -> void:
	var s := session
	if s == null or s.quest_log == null:
		return
	rows()
	var asleep := words("asleep")
	for slot: int in s.quest_log.slot_ids():
		for e: Dictionary in s.quest_log.get_entries(slot, "active"):
			var qid := String(e.get("quest_id", ""))
			if String(e.get("quest_kind", "")) != QUEST_KIND or not is_errand_quest(qid):
				continue
			var r := row(qid.trim_prefix(ERRAND_PREFIX))
			if r.is_empty():
				s.quest_log.set_objective(slot, qid, asleep)
			elif String(e.get("objective", "")) == asleep:
				s.quest_log.set_objective(slot, qid, String(quest_of(r)["surfaces"]["objective"]))


## Once a day: an errand left too long is over; what came of one is sent after him when he has not been by to hear it.
func _tend_asked() -> void:
	var s := session
	var day := _tick() / TICKS_PER_DAY if s != null else -1
	if day < 0 or day == _tended or s.get(&"quest_board") == null or s.get(&"deeds") == null or s.quest_log == null:
		return
	_tended = day
	for slot: int in s.quest_log.slot_ids():
		for r: Dictionary in asked_rows():
			var st := asked_state(slot, String(r["id"]))
			if st.is_empty() or st.has("done"):
				continue
			_know(st, r)                          # (an errand taken before this was written down)
			var gone := dead_end(st, r)
			if gone != "":
				st["done"] = day
				st["told"] = true
				var how := "dead_by_him" if _slew(slot, int(st["who"][gone][0])) else "dead"
				s.quest_log.fail_quest(slot, quest_id_of(String(r["id"])), _tick(), words(how, {"who": st["who"][gone][1]}))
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
			tm.add_word(slot, words("title", {"title": q["title"]}), words("sends", {"who": q.get("name", named("{%s}" % q["who"])), "text": q["text"]}))

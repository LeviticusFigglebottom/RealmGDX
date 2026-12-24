class_name ValleyErrands
extends RefCounted
## Errands: small authored quests that data packs post on the notice board (docs/MODDING.md, B8 modding kit).
##
## The rows live in data/quests/errands.json, read through DataRoot (so the layered loader adds a pack's rows); the
## game ships none, so with no pack enabled this class offers nothing and changes nothing. A row carries its own
## words (the pack's), a goal and a reward (money, a loot hoard rolled into the
## player's inventory, a spell the player learns). Nothing in a row is executed.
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
## Per player slot; no singletons; no RNG (the hoard roll is the ItemLedger's own seeded stream).

const REL := "quests/errands.json"
const ERRAND_PREFIX := "errand_"
const QUEST_KIND := "errand"
const DEFAULT_DAYS := 7
const BRING := "bring"
const WORD := "word"
const LOOK := "look"
const CLEAR := "clear"
const TOLD := "errand_told"          # on the journal entry: the tick the word was given
const GIVER_SUB := "quests/giver_work.json"
const _ThemeData := preload("res://themes/theme_data.gd")

var _session_ref: WeakRef = null
var _rows: Array = []
var _loaded := false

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


func _giver_rows(giver: String) -> Array:
	var for_him := acting_for(giver)
	return rows().filter(func(r: Dictionary) -> bool: return giver != "" and String(r.get("giver", "")) in [giver, for_him])


## Why a person of the town is not there: "levy" (marched with the host), "fell", or "" for one who is (RealmWatch).
func away(key: String) -> String:
	var rw: Variant = session.get(&"realm_watch") if session != null and key != "" else null
	return String((rw as RealmWatch).absent_keys.get(key, "")) if rw is RealmWatch else ""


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
		if _tick() - int(e.get("accepted_tick", 0)) > int(r.get("days", DEFAULT_DAYS)) * 1440:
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
	for r: Dictionary in rows():
		if String(r["id"]) == errand_id:
			return r
	return {}


static func quest_id_of(errand_id: String) -> String:
	return ERRAND_PREFIX + errand_id


static func is_errand_quest(quest_id: String) -> bool:
	return quest_id.begins_with(ERRAND_PREFIX)


func _settlement_of(r: Dictionary) -> int:
	var s := session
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
	var objective := String(r.get("objective", "")).replace(_name_of(giver), who) if who != "" else String(r.get("objective", ""))
	return {
		"quest_id": quest_id_of(String(r["id"])), "giver_name": who, "state": "active", "state_token": "open", "quest_kind": QUEST_KIND,
		"situation_kind": QUEST_KIND, "settlement_id": _settlement_of(r), "template_id": String(r["id"]),
		"surfaces": {"title": String(r.get("title", r["id"])), "notice": offer,
			"objective": objective, "journal_full": offer if offer != "" else objective},
		"clock": {"days_remaining": maxi(1, int(r.get("days", DEFAULT_DAYS))), "stage": "simmer", "clock_kind": "standard"},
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
## (accepted and the goal is in the player's pack).
func open_for(slot: int) -> Array:
	var out: Array = []
	for r: Dictionary in rows():
		var e := _entry(slot, String(r["id"]))
		if r.has("giver") or not e.is_empty() and String(e.get("status", "")) != "active":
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
	var ok: bool = s.quest_log.accept_quest(slot, quest_of(r), _tick())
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
	if s.get(&"purse") != null:   # theme-lint: ok (ValleySession member name)
		s.purse.reconcile(slot)   # theme-lint: ok (ValleySession member name)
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

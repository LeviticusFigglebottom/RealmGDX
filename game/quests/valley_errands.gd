class_name ValleyErrands
extends RefCounted
## Errands: small authored quests that data packs post on the notice board (docs/MODDING.md, B8 modding kit).
##
## The rows live in data/quests/errands.json, read through DataRoot (so the layered loader adds a pack's rows); the
## game ships none, so with no pack enabled this class offers nothing and changes nothing. A row carries its own
## words (the pack's), a goal (a market good brought to the board) and a reward (money, a loot hoard rolled into the
## player's inventory, a spell the player learns). Nothing in a row is executed.
##
## The state is the player's journal: an accepted errand is a PlayerQuestLog entry (quest id ERRAND_PREFIX + row id,
## quest kind "errand"), a finished one is that entry completed. So Continue, the autosave ring and travel keep it
## with no save field of its own, and `learned_spells` is worked out from the journal.
## Per player slot; no singletons; no RNG (the hoard roll is the ItemLedger's own seeded stream).
##
## A row with "steps" (cloud MQ, order V88) is one of the shelf's errands: given by a resident, done step by step, with a choice
## and somebody who speaks of it days later. When it is offered and how far each slot is with it is ErrandShelf's; this class
## says what can be done with it now (`moves`) and does it (`do`): purse, goods, a person's mind, standing, a price.
## ValleyErrandLife is the half the player sees. In another theme its words come from themes/<theme>/quests/errands.json.

const REL := "quests/errands.json"
const ERRAND_PREFIX := "errand_"
const QUEST_KIND := "errand"
const DEFAULT_DAYS := 7

## Tests only (test_errand_shelf, the planted fault): true lets every word be said and nothing be done.
static var planted_only_words := false

var _session_ref: WeakRef = null
var _rows: Array = []
var _words: Dictionary = {}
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
		var top: Variant = DataRoot.load_json(ThemeData.rel(REL)) if ThemeData.active_id() != ThemeData.DEFAULT_ID else null
		if not (top is Dictionary):
			top = {}
		if doc is Dictionary:
			_words = StoryEngine.over_words((doc as Dictionary).get("words", {}), (top as Dictionary).get("words", {}), "", true)
			for r: Variant in (doc as Dictionary).get("errands", []):
				if r is Dictionary and String((r as Dictionary).get("id", "")) != "" \
						and (r as Dictionary).get("goal") is Dictionary and (r as Dictionary).get("reward") is Dictionary:
					var bad := ErrandShelf.row_faults(r, _people().keys()) if ErrandShelf.stepped(r) else ([] as Array[String])
					if not bad.is_empty():
						push_warning("errands: %s is left out: %s" % [r["id"], bad[0]])
						continue
					_rows.append(StoryEngine.over_words((r as Dictionary).duplicate(true), ((top as Dictionary).get("errands", {}) as Dictionary).get(String(r["id"]), {}), "", true))
	return _rows


func word(key: String, args: Dictionary = {}) -> String:
	rows()
	return String(_words.get(key, "")).format(args)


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
	return {
		"quest_id": quest_id_of(String(r["id"])), "state": "active", "state_token": "open", "quest_kind": QUEST_KIND,
		"situation_kind": QUEST_KIND, "settlement_id": _settlement_of(r), "template_id": String(r["id"]),
		"surfaces": {"title": String(r.get("title", r["id"])), "notice": String(r.get("offer", "")),
			"objective": String(r.get("objective", "")), "journal_full": String(r.get("offer", r.get("objective", "")))},
		"clock": {"days_remaining": maxi(1, int(r.get("days", DEFAULT_DAYS))), "stage": "simmer", "clock_kind": "standard"},
		"goal": {"good": String(goal.get("good", "")), "count": maxi(0, int(goal.get("count", 0)))},
	}


func _entry(slot: int, errand_id: String) -> Dictionary:
	var s := session
	if s == null or s.get(&"quest_log") == null:
		return {}
	return s.quest_log.get_entry(slot, quest_id_of(errand_id))


## The errands on the board for `slot`: those not finished, each as a quest record plus `accepted` and `ready`
## (accepted and the goal is in the player's pack).
func open_for(slot: int) -> Array:
	var out: Array = []
	sync(slot)
	for r: Dictionary in rows():
		if ErrandShelf.stepped(r):
			out.append_array(_on_board(slot, r))
			continue
		var e := _entry(slot, String(r["id"]))
		if not e.is_empty() and String(e.get("status", "")) != "active":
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
	var good := String(g.get("good", ""))
	return good == "" or s.surfaces.goods_of(slot, StringName(good)) >= maxi(0, int(g.get("count", 0)))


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
	if ErrandShelf.stepped(r):
		return take(slot, r)
	if not _entry(slot, errand_id).is_empty():
		return {"ok": false, "error": "already taken", "quest_id": quest_id_of(errand_id)}
	var ok: bool = s.quest_log.accept_quest(slot, quest_of(r), _tick())
	return {"ok": ok, "quest_id": quest_id_of(errand_id), "error": "" if ok else "the journal refused it"}


## Hands the goal in at the board: takes the goods, pays the reward money, rolls the hoard into the player's inventory,
## teaches the spell, and closes the journal entry. {ok, quest_id, pay, item_ids, spell, line, error?}
func turn_in(slot: int, errand_id: String) -> Dictionary:
	var r := row(errand_id)
	var qid := quest_id_of(errand_id)
	if r.is_empty() or ErrandShelf.stepped(r):       # a shelf errand ends with its people, not at the board
		return {"ok": false, "error": "no such errand", "quest_id": qid}
	var e := _entry(slot, errand_id)
	if e.is_empty() or String(e.get("status", "")) != "active":
		return {"ok": false, "error": "not taken", "quest_id": qid}
	if not goal_met(slot, errand_id):
		return {"ok": false, "error": "goal not met", "quest_id": qid}
	var s := session
	var g: Dictionary = r["goal"]
	var good := String(g.get("good", ""))
	if good != "":
		s.surfaces.credit_goods(slot, StringName(good), -maxi(0, int(g.get("count", 0))))
	var got := _reward(slot, r)
	var line := String(r.get("done_line", ""))
	s.quest_log.complete_quest(slot, qid, _tick(), line)
	return {"ok": true, "quest_id": qid, "pay": got["pay"], "item_ids": got["item_ids"], "spell": String((r["reward"] as Dictionary).get("spell", "")), "line": line}


## A row's reward: the money, the hoard rolled into the inventory. (The spell is read off the journal: learned_spells.)
func _reward(slot: int, r: Dictionary) -> Dictionary:
	var s := session
	var errand_id := String(r["id"])
	var qid := quest_id_of(errand_id)
	var rw: Dictionary = r["reward"]
	var pay := maxi(0, int(rw.get("pay", 0)))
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
	return {"pay": pay, "item_ids": item_ids}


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


# ------------------------------------------------------------------ the shelf (rows with steps)

func shelf() -> ErrandShelf:
	return ErrandShelf.of(session)


func _day() -> int:
	return _tick() / ErrandShelf.TICKS_PER_DAY


## Is the town he stands in the one the errands are of? (With the country closed another town stands on the same ground.)
func at_home(slot: int) -> bool:
	var s := session
	var sh := shelf()
	if sh == null or s.get(&"chronicle") == null or AwayTown.is_away(s):
		return false
	var home := String(sh.slot(slot)["home"])
	return home == "" or home == str(int(s.active_settlement_id))


## What must be true to offer an errand, read from the Chronicle and the town today.
func snapshot() -> Dictionary:
	var s := session
	var bands := {}
	for g: Dictionary in (s.chronicle.call(&"get_settlement_prices", int(s.active_settlement_id)) as Dictionary).get("goods", []):
		bands[String(g.get("theme_id", ""))] = String(g.get("band", ""))
	var owner := 0
	for st: Dictionary in s.chronicle.call(&"get_settlements"):
		if int(st["id"]) == int(s.active_settlement_id):
			owner = int(st.get("owner", 0))
	var war := false
	for r: Dictionary in s.chronicle.call(&"get_realms"):
		war = war or (owner != 0 and int(r["id"]) == owner and not (r.get("enemies", []) as Array).is_empty())
	var rw: Variant = s.get(&"realm_watch")
	return {"bands": bands, "war": war, "siege": ValleySiegeLook.besieged(s), "away": (rw as RealmWatch).absent_keys.keys() if rw is RealmWatch else []}


## The slot's shelf on today's day (ErrandShelf.roll), with the journal kept in step. Returns what happened.
func sync(slot: int) -> Array:
	var sh := shelf()
	if sh == null or not at_home(slot):
		return []
	var st := sh.slot(slot)
	if String(st["home"]) == "":
		st["home"] = str(int(session.active_settlement_id))
	if int(st["day"]) >= _day():
		return []
	var out := sh.roll(slot, rows(), _day(), int(session.world_seed), snapshot())
	for e: Dictionary in out:
		var id := String(e.values()[0])
		if e.has("lapsed"):
			session.quest_log.fail_quest(slot, quest_id_of(id), _tick(), word("lapsed", {"who": name_of(row(id), "")}))
			_settle(slot, row(id), {"eff": row(id).get("lapse", {"mind": {row(id)["giver"]: -20}})})
		elif e.has("moot"):
			session.quest_log.mark_moot(slot, quest_id_of(id), _tick(), "", word("moot"))
	return out


func _on_board(slot: int, r: Dictionary) -> Array:
	var sh := shelf()
	if sh == null or not at_home(slot):
		return []
	var id := String(r["id"])
	var run := sh.run_of(slot, id)
	var taken := String(run.get("state", "")) == "taken"
	if not taken and not (sh.offered(slot, id) and String(r.get("ask", "board")) == "board"):
		return []
	var q := quest_of(r)
	q["surfaces"] = {"title": String(r["title"]), "notice": fill(r, String(r["offer"])), "objective": goal_text(slot, r), "journal_full": fill(r, String(r["offer"]))}
	q["clock"]["days_remaining"] = maxi(0, (int(run["day"]) + int(r.get("take_days", ErrandShelf.TAKE_DAYS)) if taken
		else int(sh.slot(slot)["offers"][id]) + int(r.get("days", ErrandShelf.OFFER_DAYS)) - 1) - _day())
	q["giver_name"] = name_of(r, "")
	q["accepted"] = taken
	q["ready"] = false
	return [q]


## The first name of cast member `alias` ("" is the giver), as the town says it (the theme's own names).
func name_of(r: Dictionary, alias: String) -> String:
	var key := String((r.get("cast", {}) as Dictionary).get(alias if alias != "" else String(r.get("giver", "")), ""))
	var d: Variant = session.get(&"deeds") if session != null else null
	if d is ValleyDeeds:
		var pid := (d as ValleyDeeds).person_by_key(key)
		if pid != 0:
			return String((d as ValleyDeeds).ensure().call(&"first_name", pid))
	var full := String(_people().get(key, key))                     # a townsman born with this world, not yet spoken with
	return full.get_slice(" ", 0)


var _drawn: Dictionary = {}


func _people() -> Dictionary:
	if _drawn.is_empty():
		for p: Dictionary in ResidentScheduleTable.new(int(session.get(&"world_seed")) if session != null and session.get(&"world_seed") != null else 1).people:
			_drawn[String(p["key"])] = String(p["speaker"])
	return _drawn


func fill(r: Dictionary, text: String) -> String:
	var args := {}
	for a: Variant in (r.get("cast", {}) as Dictionary).keys():
		if text.contains("{%s}" % a):
			args[String(a)] = name_of(r, String(a))
	return text.format(args)


## What he is to do now, for the journal and the goal line.
func goal_text(slot: int, r: Dictionary) -> String:
	var g := ErrandShelf.stage(r, shelf().run_of(slot, String(r["id"])))
	return fill(r, String(g.get("goal", r.get("objective", ""))))


func take(slot: int, r: Dictionary) -> Dictionary:
	var id := String(r["id"])
	var sh := shelf()
	if sh == null or session.get(&"quest_log") == null or not at_home(slot):
		return {"ok": false, "error": "no session", "quest_id": quest_id_of(id)}
	sync(slot)
	if not sh.take(slot, id, _day()):
		return {"ok": false, "error": "not on offer", "quest_id": quest_id_of(id)}
	var q := quest_of(r)
	q["giver_name"] = name_of(r, "")
	q["surfaces"] = {"title": String(r["title"]), "objective": goal_text(slot, r), "journal_full": fill(r, String(r["offer"]))}
	q["clock"]["days_remaining"] = int(r.get("take_days", ErrandShelf.TAKE_DAYS))
	session.quest_log.accept_quest(slot, q, _tick())
	_settle(slot, r, {"gives": r.get("with_it", {})})
	return {"ok": true, "quest_id": quest_id_of(id), "error": "", "text": word("taken")}


# ------------------------------------------------------------------ what can be done now

## What resident `key` has for the slot's player, and he for them: [{id, say: what they say of their own accord ("" for nothing),
## moves: [{act, label, hint, ok, why}]}], in the rows' order.
func with(slot: int, key: String) -> Array:
	var out: Array = []
	var sh := shelf()
	if sh == null or not at_home(slot):
		return out
	for r: Dictionary in rows():
		if not ErrandShelf.stepped(r) or not (key in (r["cast"] as Dictionary).values()):
			continue
		var id := String(r["id"])
		var run := sh.run_of(slot, id)
		if run.is_empty():
			if sh.offered(slot, id) and String(r.get("ask", "board")) == "talk" and _is(r, r["giver"], key):
				out.append({"id": id, "say": fill(r, String(r["asked"])), "moves": [_move(slot, r, "take", {"label": word("take"), "hint": ""})]})
			continue
		var g := ErrandShelf.stage(r, run)
		if bool(g.get("choice", false)):
			var ms := _ways(slot, r, g, key, String(g.get("who", "")), "way:")
			if not ms.is_empty():
				out.append({"id": id, "say": fill(r, String(g.get("ask", ""))) if _is(r, g.get("who", ""), key) else "", "moves": ms})
		elif String(g.get("do", "")) == "talk" and _is(r, g["who"], key):
			out.append({"id": id, "say": "", "moves": [_move(slot, r, "step", g)]})
		elif String((run["later"] as Dictionary).get("state", "")) == "due":
			var l := ErrandShelf.later_of(r, run)
			if _is(r, l["who"], key):
				out.append({"id": id, "say": fill(r, String(l["say"])), "moves": _ways(slot, r, l, key, String(l["who"]), "later:"), "later": true})
	return out


## The place he is to look at or to keep a watch at: [{id, do, at: Vector2, label, say...}] (the step itself, words filled).
func places(slot: int) -> Array:
	var out: Array = []
	var sh := shelf()
	if sh == null or not at_home(slot):
		return out
	for id: Variant in (sh.slot(slot)["runs"] as Dictionary).keys():
		var r := row(String(id))
		var g := ErrandShelf.stage(r, sh.run_of(slot, String(id))) if not r.is_empty() else {}
		if g.has("at"):
			out.append({"id": String(id), "do": String(g["do"]), "at": Vector2(float(g["at"][0]), float(g["at"][1])), "label": fill(r, String(g["label"])),
				"hours": g.get("hours", [0, 24]), "minutes": int(g.get("minutes", 0)), "title": String(r["title"]), "guard": int(sh.run_of(slot, String(id))["guard"])})
	return out


static func _is(r: Dictionary, alias: Variant, key: String) -> bool:
	return String((r["cast"] as Dictionary).get(String(alias), "")) == key


func _ways(slot: int, r: Dictionary, c: Dictionary, key: String, who: String, prefix: String) -> Array:
	var out: Array = []
	var ways: Dictionary = c.get("ways", {})
	for w: String in ErrandShelf._sorted(ways):
		if _is(r, (ways[w] as Dictionary).get("who", who), key):
			out.append(_move(slot, r, prefix + w, ways[w]))
	return out


func _move(slot: int, r: Dictionary, act: String, what: Dictionary) -> Dictionary:
	var lack := lack_of(slot, what)
	var bill := bill_words(what)
	return {"act": act, "label": fill(r, String(what["label"])), "bill": bill, "hint": (bill + " " + fill(r, String(what.get("hint", "")))).strip_edges(), "ok": lack == "",
		"why": word("lack", {"what": lack}) if lack != "" else ""}


## A side's costs and what it brings, said beforehand from the numbers themselves.
func bill_words(what: Dictionary) -> String:
	var out := ""
	var c := amount_words(what.get("costs", {}))
	var g := amount_words(what.get("gives", {}))
	if c != "":
		out = word("costs", {"what": c})
	if g != "":
		out = (out + " " + word("gives", {"what": g})).strip_edges()
	return out


func amount_words(d: Dictionary) -> String:
	var parts: PackedStringArray = []
	if int(d.get("money", 0)) > 0:
		parts.append(VoiceWords.money(int(d["money"])))
	for g: Variant in (d.get("goods", {}) as Dictionary).keys():
		parts.append("%d %s" % [int(d["goods"][g]), ValleySurfaces.display_name(StringName(String(g))).to_lower()])
	for g: Variant in (d.get("flora", {}) as Dictionary).keys():
		parts.append("%d %s" % [int(d["flora"][g]), String(g)])
	if d.has("made"):
		parts.append(word("made_" + String(d["made"])) if _words.has("made_" + String(d["made"])) else String(d["made"]))
	return ", ".join(parts)


func lack_of(slot: int, what: Dictionary) -> String:
	var n := lacks(slot, what.get("needs", {}))
	return n if n != "" else lacks(slot, what.get("costs", {}))


## What he has too little of for `costs`, in words; "" when he can pay.
func lacks(slot: int, costs: Dictionary) -> String:
	var short := {}
	if int(costs.get("money", 0)) > int(session.surfaces.coin_of(slot)):   # theme-lint: ok (ValleySurfaces API name)
		short["money"] = costs["money"]
	for g: Variant in (costs.get("goods", {}) as Dictionary).keys():
		if session.surfaces.goods_of(slot, StringName(String(g))) < int(costs["goods"][g]):
			short["goods"] = {g: costs["goods"][g]}
	for g: Variant in (costs.get("flora", {}) as Dictionary).keys():
		if StationCraft.flora_count(session, slot, String(g)) < int(costs["flora"][g]):
			short["flora"] = {g: costs["flora"][g]}
	if costs.has("made") and _made(slot, String(costs["made"])) == 0:
		short["made"] = costs["made"]
	return amount_words(short)


func _ledger(slot: int) -> ItemLedger:
	var m: Variant = session.get(&"m9_world") if session != null else null
	var led: Variant = (m as Object).get(&"item_ledger") if m is Object else null
	return led as ItemLedger if led is ItemLedger and (led as ItemLedger).is_slot_active(slot) else null


## The item id of the newest `recipe` he made at a station with his own hands and still carries, 0 for none.
func _made(slot: int, recipe: String) -> int:
	var led := _ledger(slot)
	var out := 0
	if led != null:
		for it: ItemModel in led.list_items(slot):
			if String((it.craft_profile.get("w_station", {}) as Dictionary).get("recipe", "")) == recipe:
				out = maxi(out, it.item_id)
	return out


# ------------------------------------------------------------------ doing it

## One move of `with`, or a place's step: {ok, text (what is said or seen), why, done}. Everything it costs, brings and moves
## happens here, at once, with the run's own step; what cannot be paid changes nothing.
func do(slot: int, id: String, act: String) -> Dictionary:
	var r := row(id)
	var sh := shelf()
	if r.is_empty() or sh == null or not at_home(slot):
		return {"ok": false, "why": "none", "text": ""}
	if act == "take":
		return take(slot, r)
	var run := sh.run_of(slot, id)
	var what := {}
	var later := false
	match act.get_slice(":", 0):
		"step":
			what = ErrandShelf.stage(r, run)
			if bool(what.get("choice", false)):
				what = {}
		"way":
			if bool(ErrandShelf.stage(r, run).get("choice", false)):
				what = ErrandShelf.way_of(r, act.get_slice(":", 1))
		"later", "hear":
			later = String((run.get("later", {}) as Dictionary).get("state", "")) == "due"
			what = ErrandShelf.later_of(r, run) if later else {}
			if later and act != "hear":
				what = (what.get("ways", {}) as Dictionary).get(act.get_slice(":", 1), {})
			elif what.has("ways"):
				what = {}                                    # it waits for his answer
	if what.is_empty():
		return {"ok": false, "why": "none", "text": ""}
	var lack := lack_of(slot, what)
	if lack != "":
		return {"ok": false, "why": "cost", "text": word("lack", {"what": lack})}
	var done := false
	if later:
		run["later"]["state"] = "told"
		run["later"]["way"] = act.get_slice(":", 1) if act != "hear" else ""
	else:
		if act.begins_with("way:"):
			run["way"] = act.get_slice(":", 1)
		done = sh.step_on(slot, r, _day())
	_settle(slot, r, what)
	var text := fill(r, String(what["say"]))
	if done:
		_reward(slot, r)
		session.quest_log.complete_quest(slot, quest_id_of(id), _tick(), text)
	elif later:
		session.surfaces.submit(slot, &"add_journal", {"kind": &"deed", "title": String(r["title"]), "body": text})
		session.surfaces.flush()
	else:
		session.quest_log.set_objective(slot, quest_id_of(id), goal_text(slot, r))
	return {"ok": true, "text": text, "why": "", "done": done}


## What a move costs and brings, and whom it moves: the one purse and the one ledger, minds, standing, the town's price.
func _settle(slot: int, r: Dictionary, what: Dictionary) -> void:
	if planted_only_words:
		return
	var s := session
	var sf: ValleySurfaces = s.surfaces
	for sign_v: int in [-1, 1]:
		var d: Dictionary = what.get("costs" if sign_v < 0 else "gives", {})
		if int(d.get("money", 0)) != 0:
			sf.credit_coin(slot, sign_v * int(d["money"]))   # theme-lint: ok (ValleySurfaces API name)
		for g: Variant in (d.get("goods", {}) as Dictionary).keys():
			sf.credit_goods(slot, StringName(String(g)), sign_v * int(d["goods"][g]))
		for g: Variant in (d.get("flora", {}) as Dictionary).keys():
			if sign_v < 0:
				StationCraft.take_flora(s, slot, String(g), int(d["flora"][g]))
			elif _ledger(slot) != null:
				_ledger(slot).add_goods(slot, String(g), int(d["flora"][g]), {"unit_kg": StationCraft.FLORA_UNIT_KG, "src": "mq_errand"})
		if d.has("made") and _ledger(slot) != null:
			_ledger(slot).remove_item(slot, _made(slot, String(d["made"])))
	if s.get(&"purse") != null:   # theme-lint: ok (ValleySession member name)
		s.purse.reconcile(slot)   # theme-lint: ok (ValleySession member name)
	var dl: Variant = s.get(&"deeds")
	if dl is ValleyDeeds and (dl as ValleyDeeds).ensure() != null:
		(dl as ValleyDeeds).reconcile_purse(slot)
	var e: Dictionary = what.get("eff", {})
	for a: Variant in (e.get("mind", {}) as Dictionary).keys():
		if dl is ValleyDeeds:
			var pid := (dl as ValleyDeeds).person_by_key(String((r["cast"] as Dictionary)[a]))
			(dl as ValleyDeeds).store.call(&"nudge_rel", pid, (dl as ValleyDeeds).join_slot(slot), int(e["mind"][a]), 12)
	var pw: Variant = s.get(&"progression")
	if e.has("standing") and pw is ProgressionWorld and (pw as ProgressionWorld).has_slot(slot):
		(pw as ProgressionWorld).dispatch_deed(slot, ValleyRankVerbs.of(s).home_faction(slot), String(e["standing"]), 0, 1.0)
	if e.has("price"):
		var p: Dictionary = e["price"]
		shelf().add_price(slot, String(p["good"]), int(p["bp"]), _day(), int(p["days"]))
		s._sync_market_prices_from_chronicle(int(s.active_settlement_id))

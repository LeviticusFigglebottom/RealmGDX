class_name BoardEnds
extends RefCounted
## How a matter on the notice board is ended by the player in the walked town (docs/cloud/mq/ENDS.md; data:
## themes/<theme>/quests/board_ends.json). The Chronicle has a deed that closes each kind of Situation it opens, and the M5
## beat engine a choice for each of its quests; this is what stands between them and the player: for a matter taken from
## the board, the people and places to go to, one after the other, and the deed or the choice at the end.
##   ends(q)    can this quest be ended here today? (the board posts nothing else, ValleyQuestBoard.doable)
##   way(q)     how, in words, with the places named: on the notice and in the journal
##   open(slot) the stops of the slot's taken matters that wait now; pick() makes a stop's choice
## The scene glue (bodies, cards, the fight) is ValleyBoardEnds. State: ValleyQuestBoard.ends_state, saved with the board.
## Per player slot; draws are RealmRng, keyed by the quest.

const REL := "quests/board_ends.json"
const DEN_ID := "deepwood_wolf_den"          # surfacing/wild_nests.json: the walked valley's own wolves
const DRAW_KEY := 900
const TICKS_PER_DAY := 1440

var _board_ref: WeakRef = null

var board: Object:
	get:
		return _board_ref.get_ref() if _board_ref != null else null
var session: Object:
	get:
		return board.session if board != null else null


func _init(p_board: Object) -> void:
	_board_ref = weakref(p_board)


static func cfg() -> Dictionary:
	return ThemeData.table(REL)


static func kind_cfg(kind: String) -> Dictionary:
	return (cfg().get("kinds", {}) as Dictionary).get(kind, {})


static func word(key: String, args: Dictionary = {}) -> String:
	return String((cfg().get("words", {}) as Dictionary).get(key, key)).format(args)


## A quest of the M5 beat engine (not the Chronicle's).
static func is_m5(q: Dictionary) -> bool:
	return q.has("frame_template_id")


static func _kind(q: Dictionary) -> String:
	return String(q.get("situation_kind", ""))


# ------------------------------------------------------------------ can it be ended, and how

## Can the player end `q` in the town he walks in today?
func ends(q: Dictionary) -> bool:
	var k := _kind(q)
	if is_m5(q):
		if k in (cfg().get("world_kinds", []) as Array) or kind_cfg(k).is_empty():
			return false
		return k != "threat" or threat_mode(q) != ""
	match k:
		"shortage":
			return true                                  # grain at the granary (ValleyDeeds.deliver_grain)
		"threat":
			return threat_mode(q) != ""
		"caravan_missing":
			return home_cart(q) != 0
		"debt", "missing_person":
			return (q.get("subject_names", []) as Array).size() >= (2 if k == "debt" else 1)
		"feud":
			return (q.get("subject_names", []) as Array).size() >= 2
	return false


## Who the threat is and so where it ends: "captain" (the outlaws at the crag, while their captain lives), "den" (the
## deepwood wolves, while there are any), "camp" (a band of their own, met once taken); "" when it is not here.
func threat_mode(q: Dictionary) -> String:
	var s := session
	if s == null:
		return ""
	var sid := int(q.get("situation_id", 0))
	var sub := 0
	if is_m5(q):
		var c: Dictionary = q.get("clock", {})
		sub = RealmRng.draw_int_range(int(board.density.world_seed) if board.density != null else 1, sid, RealmRng.STREAM_QST_DETECT, int(q.get("materialized_tick", c.get("created_tick", 0))), 0, 0, 1)
		if sub == 1 and not String((q.get("surfaces", {}) as Dictionary).get("notice", "")).to_lower().contains("wolves"):
			return ""                                    # goblins, a troll: there are none in the valley to send him to
	else:
		sub = int((s.chronicle.call(&"view").call(&"situation", sid) as Dictionary).get("subkind", 0))
	if sub == 1:
		return "" if den_cleared() else "den"
	return "captain" if s.deeds != null and s.deeds.captain_alive() else "camp"


func den_cleared() -> bool:
	var st := WildPlacesStore.of(session)
	var ns: Dictionary = st.nests.get(DEN_ID, {}) if st != null else {}
	return not ns.is_empty() and float(ns.get("n", 0.0)) <= 0.0


## The cart on the road that ends a missing-caravan Situation here: its own when it is still on the way, else another
## bound for this town (DEED_ESCORT_CARAVAN closes the town's Situation with either). 0 when none is on the road.
func home_cart(q: Dictionary) -> int:
	var s := session
	if s == null:
		return 0
	var subj: Array = q.get("subject_ids", [])
	var town := int(q.get("settlement_id", 0))
	var own := 0
	var other := 0
	for c_v: Variant in s.chronicle.call(&"view").call(&"get_active_caravans"):
		var c: Dictionary = c_v
		if int(c.get("destination", 0)) == 0 or not String(c.get("order_token", "")) in ["trade", "return"]:
			continue
		if int(c["id"]) in subj:
			own = int(c["id"])
		elif other == 0 and int(c["destination"]) == town:
			other = int(c["id"])
	return own if own != 0 else other


## The words' names: {a} and {b} the two it is about, {giver} who posted it, {item} what is lost.
func names(q: Dictionary) -> Dictionary:
	var out := {"a": "", "b": "", "giver": String(q.get("giver_name", "")), "item": ""}
	if is_m5(q):
		if board.density != null:
			var c: Dictionary = q.get("clock", {})
			var town := String(q.get("settlement_name", ""))
			var b: Dictionary = board.density.beat_engine._build_bindings({"id": int(q.get("situation_id", 0)), "giver_name": out["giver"]}, _kind(q),
				int(q.get("settlement_id", 0)), town, "", 0, int(c.get("due_tick", 0)), 1, "simmer", 0.5, {}, {})
			out["a"] = String(b.get("subject0", ""))
			out["b"] = String(b.get("subject1", ""))
			out["item"] = String(b.get("item", ""))
	else:
		var sn: Array = q.get("subject_names", [])
		out["a"] = String(sn[0]) if sn.size() > 0 else ""
		out["b"] = String(sn[1]) if sn.size() > 1 else ""
	return out


## The way to its end, in words that name the people and the places. "" when there is none to tell.
func way(slot: int, q: Dictionary, here: bool) -> String:
	var ways: Dictionary = cfg().get("ways", {})
	var k := _kind(q)
	if k == "shortage":
		if is_m5(q):
			return ""
		return String(ways.get("grain_here", "")) if here else ValleyCarters.way_words(bool(board.roads_shut))
	if not here or not ends(q):
		return ""
	var mode := threat_mode(q) if k == "threat" else ""
	if mode in ["captain", "den"]:
		return String(ways.get(mode, "")).format({"captain": _captain_name()})
	return String(kind_cfg(k).get("way", "")).format(_args(slot, q))


func _captain_name() -> String:
	var d: ValleyDeeds = session.deeds
	var id := d.person_by_key(ValleyDeeds.CAPTAIN_KEY)
	return String(d.store.call(&"display_name", id)) if id != 0 else "the captain"


func _args(slot: int, q: Dictionary) -> Dictionary:
	var a := names(q)
	var at := _places(slot, q)
	for st: String in at:
		a["at_" + st] = String(_anchor(at[st]).get("name", ""))
	return a


# ------------------------------------------------------------------ where

static func _anchor(ref: Variant) -> Dictionary:
	var r: Array = ref
	var g: Array = (cfg().get("anchors", {}) as Dictionary).get(String(r[0]), [])
	return g[int(r[1]) % g.size()] if not g.is_empty() else {}


static func _key(slot: int, qid: String) -> String:
	return "%d:%s" % [slot, qid]


## stop id -> [group, index]: drawn by the quest, passing over the places other taken matters use.
func _places(slot: int, q: Dictionary) -> Dictionary:
	var have: Dictionary = board.ends_state.get(_key(slot, String(q.get("quest_id", ""))), {})
	if have.has("at"):
		return have["at"]
	var used := {}
	for k: String in board.ends_state:
		for r: Array in ((board.ends_state[k] as Dictionary).get("at", {}) as Dictionary).values():
			used["%s:%d" % [r[0], int(r[1])]] = true
	var out := {}
	var n := 0
	for st: Dictionary in kind_cfg(_kind(q)).get("stops", []):
		if st.has("same_as"):
			out[String(st["id"])] = out[String(st["same_as"])]
			continue
		var g := String(st["group"])
		var size := ((cfg()["anchors"] as Dictionary)[g] as Array).size()
		var i := RealmRng.draw_int_range(int(session.world_seed), int(q.get("situation_id", 0)), RealmRng.STREAM_QST_DIRECTOR, DRAW_KEY, n, 0, size - 1)
		n += 1
		for step in size:
			if not used.has("%s:%d" % [g, (i + step) % size]):
				i = (i + step) % size
				break
		used["%s:%d" % [g, i]] = true
		out[String(st["id"])] = [g, i]
	return out


# ------------------------------------------------------------------ taken, met, ended

func _quest(qid: String) -> Dictionary:
	var q: Dictionary = session.quest_director.get_quest(qid)
	if q.is_empty() and board.density != null:
		q = board.density.beat_engine.get_quest(qid)
	return q


## The matter `q` is taken by `slot`: its places are settled, and the journal says the way.
func begin(slot: int, q: Dictionary) -> void:
	var here := int(q.get("settlement_id", 0)) == int(session.active_settlement_id)
	var w := way(slot, q, here)
	if w != "":
		session.quest_log.set_objective(slot, String(q["quest_id"]), w)
	if not here or kind_cfg(_kind(q)).is_empty() or not ends(q):
		return
	board.ends_state[_key(slot, String(q["quest_id"]))] = {"at": _places(slot, q), "done": [],
		"mode": threat_mode(q) if _kind(q) == "threat" else ""}


## The slot's taken matters of this town that still stand: [{qid, kind, q, mode, args, stops}], a stop {id, pos, face, name,
## who, prompt, title, body, look, prop, choices: [{id, text, hint, do, cost, enabled}]}. A matter that closed is forgotten.
func open(slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for key: String in board.ends_state.keys():
		if not key.begins_with("%d:" % slot):
			continue
		var qid := key.trim_prefix("%d:" % slot)
		var q := _quest(qid)
		if String(q.get("state", "")) != "active" or String(session.quest_log.get_entry(slot, qid).get("status", "")) != "active":
			board.ends_state.erase(key)
			continue
		if int(q.get("settlement_id", 0)) != int(session.active_settlement_id):
			continue
		var st: Dictionary = board.ends_state[key]
		var m := {"qid": qid, "kind": _kind(q), "q": q, "mode": String(st.get("mode", "")), "args": _args(slot, q), "stops": []}
		if m["mode"] in ["", "camp"]:
			m["stops"] = _stops(slot, m, st)
		out.append(m)
	return out


func _stops(slot: int, m: Dictionary, st: Dictionary) -> Array:
	var out: Array = []
	var done: Array = st.get("done", [])
	var args: Dictionary = m["args"]
	var money: int = session.surfaces.coin_of(slot)  # theme-lint: ok (ValleySurfaces API name)
	for s: Dictionary in kind_cfg(m["kind"]).get("stops", []):
		var id := String(s["id"])
		if id in done or not (s.get("after", []) as Array).all(func(x: String) -> bool: return x in done) \
				or (s.get("gone_after", []) as Array).any(func(x: String) -> bool: return x in done):
			continue
		var a := _anchor((st["at"] as Dictionary)[id])
		var row := {"id": id, "pos": Vector3(float(a["at"][0]), 0.0, float(a["at"][1])), "face": Vector3(float(a["face"][0]), 0.0, float(a["face"][1])),
			"name": String(a["name"]), "prop": s.get("prop", []), "look": s.get("look", {}), "choices": []}
		for k: String in ["who", "prompt", "title", "body"]:
			row[k] = String(s.get(k, "")).format(args)
		for c: Dictionary in s.get("choices", []):
			if bool(c.get("own_only", false)) and not is_m5(m["q"]):
				continue
			var cost := int(c.get("cost", 0))
			var a2 := args.merged({"cost": VoiceWords.money(cost)})
			var ready := (c.get("after", []) as Array).all(func(x: String) -> bool: return x in done)
			var hint := String(c.get("hint", "")).format(a2)
			if ready and money < cost:
				hint = word("cannot_pay")
			row["choices"].append({"id": String(c["id"]), "do": String(c["do"]), "cost": cost, "text": String(c["text"]).format(a2),
				"hint": hint, "enabled": ready and money >= cost})
		out.append(row)
	return out


## The slot makes choice `choice_id` at stop `stop_id` of its matter `qid`.
## {ok, do, text, closed, status, fight: true when the scene must start the fight}
func pick(slot: int, qid: String, stop_id: String, choice_id: String, opts: Dictionary = {}) -> Dictionary:
	for m: Dictionary in open(slot):
		if String(m["qid"]) != qid:
			continue
		for st: Dictionary in m["stops"]:
			for c: Dictionary in st["choices"]:
				if String(st["id"]) != stop_id or String(c["id"]) != choice_id:
					continue
				if not bool(c["enabled"]):
					return {"ok": false, "why": "shut", "text": String(c["hint"])}
				var def := _choice_def(String(m["kind"]), stop_id, choice_id)
				var text := String(def.get("result", "")).format(m["args"])
				if String(c["do"]) == "fight" and not bool(opts.get("won", false)):
					return {"ok": true, "do": "fight", "fight": true, "text": text, "closed": false}
				if int(c["cost"]) > 0:
					_money(slot, -int(c["cost"]))
				if String(c["do"]) == "step":
					(board.ends_state[_key(slot, qid)]["done"] as Array).append(stop_id)
					return {"ok": true, "do": "step", "text": text, "closed": false}
				if String(c["do"]) == "fight":
					text = String(def.get("won", "")).format(m["args"])
				return finish(slot, m["q"], String(def.get("branch", "")), text, bool(def.get("unpaid", false)), opts)
	return {"ok": false, "why": "no such stop", "text": ""}


static func _choice_def(kind: String, stop_id: String, choice_id: String) -> Dictionary:
	for s: Dictionary in kind_cfg(kind).get("stops", []):
		for c: Dictionary in s.get("choices", []):
			if String(s["id"]) == stop_id and String(c["id"]) == choice_id:
				return c
	return {}


## Matters that end by what the player did elsewhere in the valley: the outlaws' captain dead, the wolf den empty.
## Called now and then by the scene. The quest ids it ended.
func sweep(slot: int) -> Array[String]:
	var out: Array[String] = []
	for m: Dictionary in open(slot):
		var over: bool = (m["mode"] == "captain" and not session.deeds.captain_alive()) or (m["mode"] == "den" and den_cleared())
		if over and bool(finish(slot, m["q"], "slay_captain", "", false).get("ok", false)):
			out.append(String(m["qid"]))
	return out


## Ends `q` for `slot`: the Chronicle's own deed for its kind, or the beat engine's branch; then the pay, the journal and the
## town's memory of it.
func finish(slot: int, q: Dictionary, branch: String, text: String, unpaid := false, opts: Dictionary = {}) -> Dictionary:
	var s := session
	var qid := String(q["quest_id"])
	var k := kind_cfg(_kind(q))
	var ok := _end_own(slot, q, branch, text) if is_m5(q) else _end_chronicle(slot, q, String(k.get("deed", "")))
	var status := String(s.quest_log.get_entry(slot, qid).get("status", ""))
	if not ok or status != "completed":
		return {"ok": false, "why": "the deed did not close it", "text": "", "status": status}
	board.ends_state.erase(_key(slot, qid))
	var paid := 0
	if not unpaid:
		paid = int(s.quest_director.scale_reward_coin(int(k.get("pay", 0))))  # theme-lint: ok (QuestDirector API name)
		_money(slot, paid)
		if paid > 0:
			text = (text + " " + word("paid", {"pay": VoiceWords.money(paid)})).strip_edges()
	var rec := String(k.get("record", ""))
	if rec != "" and s.deeds != null:
		s.deeds.record(slot, StringName(rec), {"pos": opts.get("pos", Vector3.ZERO), "observers": opts.get("observers", []), "subkind": "matter", "magnitude": 0.6})
	return {"ok": true, "do": "end", "closed": true, "text": text, "status": status, "paid": paid}


func _money(slot: int, delta: int) -> void:
	session.surfaces.credit_coin(slot, delta)  # theme-lint: ok (ValleySurfaces API name)
	if session.get(&"purse") != null:  # theme-lint: ok (ValleySession member name)
		session.purse.reconcile(slot)  # theme-lint: ok (ValleySession member name)


func _end_chronicle(slot: int, q: Dictionary, deed: String) -> bool:
	var s := session
	var qd: QuestDirector = s.quest_director
	var ch: Object = s.chronicle
	var sid := int(q["settlement_id"])
	var sit := int(q["situation_id"])
	var res := {}
	match deed:
		"mediate_feud":
			res = qd.deed_mediate_feud(ch, slot, sid, sit, s.quest_log)
		"settle_debt":
			res = qd.deed_settle_debt(ch, slot, sid, sit, s.quest_log)
		"rescue_missing":
			res = qd.deed_rescue_missing(ch, slot, sid, sit, s.quest_log)
		"kill_bandit_captain":
			var live: Dictionary = ch.call(&"view").call(&"situation", sit)
			var about: Array = Array(live.get("subjects", []))
			var beast := int(about[1]) if int(live.get("subkind", 0)) == 1 and about.size() > 1 else 0      # the pack, by its Chronicle id
			res = qd.deed_kill_bandit_captain(ch, slot, sid, beast, s.quest_log)
		"escort_caravan":
			res = s.perform_deed(slot, "escort_caravan", {"caravan_id": home_cart(q), "advance_days": 0})
	if not bool(res.get("ok", false)):
		return false
	ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 1)        # the Chronicle applies a deed at its next tick (as ValleyDeeds)
	s.sync_all()
	return true


func _end_own(slot: int, q: Dictionary, branch: String, text: String) -> bool:
	var den: Object = board.density
	var opts: Array = q.get("resolution_options", [])
	if den == null or opts.is_empty():
		return false
	if not opts.any(func(o: Dictionary) -> bool: return String(o["choice_id"]) == branch):
		branch = String((opts[0] as Dictionary)["choice_id"])      # a theme's own branches
	var res: Dictionary = den.resolve_quest_branch(slot, String(q["quest_id"]), branch)
	if not bool(res.get("ok", false)):
		return false
	board.close_own(den.beat_engine.get_quest(String(q["quest_id"])), "resolved", text, slot)
	return true

class_name QuestGoalTracker
extends RefCounted
## Opens a quest's goal from data and checks it against the world (docs/quests/DYNAMIC_QUESTS.md §2).
##
## - open_goal(): picks the goal row from data/quests/quest_kinds_m4.json (`goal`, or `goal_variants[variant]`),
##   falling back to the Situation kind's `resolves_when` in situation_kinds.json; binds the Situation's roles;
##   compiles it; keeps a copy of the world as it was at opening (for "k * original" and progress).
## - check(): evaluates the goal on a newer snapshot. "met" only when the goal definitely holds; "unknown"
##   when the world cannot answer yet (a missing fact never resolves a quest).
## - credit(): when met, reads the approach from the deciding Event's causal chain (QuestApproachCredit).
##
## Plugs in beside QuestDirector and M5BeatEngine without changing them: they keep their clocks and text,
## and can ask this tracker whether the goal holds instead of a menu choice or a text match.

const _Predicate = preload("res://quests/dynamic/quest_predicate.gd")
const _Facts = preload("res://quests/dynamic/quest_world_facts.gd")
const _Credit = preload("res://quests/dynamic/quest_approach_credit.gd")
const _DataRoot = preload("res://core/data_root.gd")

var predicate: _Predicate = _Predicate.new()
var approach_credit: _Credit = _Credit.new()
var situation_kinds: Dictionary = {}     # id -> kind dict
var quest_kinds: Dictionary = {}         # id -> quest kind dict
var quest_kind_by_situation: Dictionary = {}
var loaded := false
var load_errors: Array[String] = []


func load_data(base_data_dir := "") -> bool:
	var zzt := Time.get_ticks_usec()
	load_errors.clear()
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd load_data:31")
	if not predicate.load_vocab(base_data_dir):
		load_errors.append_array(predicate.load_errors)
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd load_data:33")
	if not approach_credit.load_from_data(base_data_dir):
		load_errors.append("quests/approaches.json missing or empty")
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd load_data:35")
	var sk: Variant = _read(base_data_dir, "quests/situation_kinds.json")
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd load_data:36")
	var qk: Variant = _read(base_data_dir, "quests/quest_kinds_m4.json")
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd load_data:37")
	if not (sk is Dictionary) or not (qk is Dictionary):
		load_errors.append("situation_kinds.json or quest_kinds_m4.json missing")
	else:
		load_dicts(sk, qk)
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd load_data:41")
	loaded = load_errors.is_empty()
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd load_data:42")
	return loaded


func load_dicts(situation_kinds_raw: Dictionary, quest_kinds_raw: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	situation_kinds.clear()
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd load_dicts:47")
	quest_kinds.clear()
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd load_dicts:48")
	quest_kind_by_situation.clear()
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd load_dicts:49")
	for k in situation_kinds_raw.get("kinds", []):
		if k is Dictionary and k.has("id"):
			situation_kinds[String(k["id"])] = k
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd load_dicts:52")
	for q in quest_kinds_raw.get("kinds", []):
		if q is Dictionary and q.has("id"):
			quest_kinds[String(q["id"])] = q
			var sk := String(q.get("situation_kind", ""))
			if not sk.is_empty():
				quest_kind_by_situation[sk] = String(q["id"])


static func _read(base: String, rel: String) -> Variant:
	var zzt := Time.get_ticks_usec()
	if base.is_empty():
		return _DataRoot.load_json(rel)
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd _read:63")
	var p := base.path_join(rel)
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd _read:64")
	return JSON.parse_string(FileAccess.get_file_as_string(p)) if FileAccess.file_exists(p) else null


## Situation roles as slot bindings: a Chronicle `situation(id)` dict, or the same shape from a test.
## $place, $situation, $subject0..2, $wanting0..2, $giver (wanting0 unless given), $tag (from `tag`).
static func bindings_from_situation(sit: Dictionary, extra: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var b := {}
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd bindings_from_situation:71")
	if int(sit.get("place", 0)) > 0:
		b["$place"] = int(sit["place"])
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd bindings_from_situation:73")
	if int(sit.get("id", 0)) > 0:
		b["$situation"] = int(sit["id"])
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd bindings_from_situation:75")
	var subj: Variant = sit.get("subjects", [])
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd bindings_from_situation:76")
	for i in mini(3, subj.size()):
		if int(subj[i]) > 0:
			b["$subject%d" % i] = int(subj[i])
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd bindings_from_situation:79")
	var want: Variant = sit.get("wanting", [])
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd bindings_from_situation:80")
	for i in mini(3, want.size()):
		if int(want[i]) > 0:
			b["$wanting%d" % i] = int(want[i])
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd bindings_from_situation:83")
	if b.has("$wanting0"):
		b["$giver"] = b["$wanting0"]
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd bindings_from_situation:85")
	if sit.has("tag") and not String(sit["tag"]).is_empty():
		b["$tag"] = String(sit["tag"])
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd bindings_from_situation:87")
	for k in extra.keys():
		b[k] = extra[k]
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd bindings_from_situation:89")
	return b


## The raw goal row for a Situation kind (and goal variant, for end_feud / settle_debt).
func raw_goal(sit_kind: String, variant := "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var qk_id := String(quest_kind_by_situation.get(sit_kind, ""))
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd raw_goal:95")
	if not qk_id.is_empty():
		var qk: Dictionary = quest_kinds[qk_id]
		if qk.has("goal") and qk["goal"] is Dictionary:
			return {"source": "quest_kinds_m4.%s.goal" % qk_id, "raw": qk["goal"]}
		var gv: Variant = qk.get("goal_variants", {})
		if gv is Dictionary and not (gv as Dictionary).is_empty():
			var keys: Array = (gv as Dictionary).keys()
			var v := variant if gv.has(variant) else String(keys[0])
			return {"source": "quest_kinds_m4.%s.goal_variants.%s" % [qk_id, v], "raw": gv[v], "variant": v}
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd raw_goal:104")
	var sk: Dictionary = situation_kinds.get(sit_kind, {})
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd raw_goal:105")
	if sk.get("resolves_when") is Dictionary:
		return {"source": "situation_kinds.%s.resolves_when" % sit_kind, "raw": sk["resolves_when"]}
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd raw_goal:107")
	return {}


## Opens a goal record. Returns {ok, source, variant, node, errors, missing_slots, symbols, bindings,
## opened_tick, baseline (a QuestWorldFacts copy)}.
func open_goal(sit_kind: String, bindings: Dictionary, facts: Object, variant := "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var g := raw_goal(sit_kind, variant)
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd open_goal:114")
	if g.is_empty():
		return {"ok": false, "errors": ["no goal for situation kind '%s'" % sit_kind] as Array[String]}
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd open_goal:116")
	var c := predicate.compile(g["raw"], bindings)
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd open_goal:117")
	_stamp_event_since(c["node"], int(facts.tick) if facts != null else 0)
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd open_goal:118")
	return {
		"ok": bool(c["ok"]),
		"source": g["source"],
		"variant": String(g.get("variant", "")),
		"node": c["node"],
		"errors": c["errors"],
		"missing_slots": c["missing_slots"],
		"symbols": c["symbols"],
		"bindings": bindings.duplicate(),
		"opened_tick": int(facts.tick) if facts != null else 0,
		"baseline": facts.duplicate_snapshot() if facts != null and facts.has_method("duplicate_snapshot") else null,
	}


## event.exists counts only events after the quest opened (predicates.json: "exists after the quest opened").
static func _stamp_event_since(node: Dictionary, tick: int) -> void:
	var zzt := Time.get_ticks_usec()
	if String(node.get("op", "")) == "row":
		if String(node.get("field", "")) == "event.exists" and node.get("arg") is Dictionary:
			(node["arg"] as Dictionary)["since"] = tick
		return
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd _stamp_event_since:138")
	for k in node.get("children", []):
		if k is Dictionary:
			_stamp_event_since(k, tick)


## {state: "met"|"open"|"unknown"|"invalid", value, unknown: Array[String], progress: float}
func check(goal: Dictionary, facts: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not bool(goal.get("ok", false)):
		return {"state": "invalid", "value": null, "unknown": [] as Array[String], "progress": -1.0}
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd check:147")
	var node: Dictionary = goal["node"]
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd check:148")
	var baseline: Object = goal.get("baseline")
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd check:149")
	var r := _Predicate.evaluate(node, facts, baseline)
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd check:150")
	var state := "unknown"
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd check:151")
	if r["value"] == true:
		state = "met"
	elif r["value"] == false:
		state = "open"
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd check:155")
	return {"state": state, "value": r["value"], "unknown": r["unknown"],
		"progress": _Predicate.progress(node, baseline, facts)}


## Credit once the goal is met: see QuestApproachCredit.credit.
func credit(goal: Dictionary, deciding_event_id: int, facts: Object, player_ids: Array,
		player_progress: float = 0.0, milestone := "M4") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var fields := _Credit.goal_fields(goal.get("node", {}))
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd credit:163")
	var qk_id := String(goal.get("source", "")).get_slice(".", 1)
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd credit:164")
	var suggested: Array = []
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd credit:165")
	var qk: Dictionary = quest_kinds.get(qk_id, {})
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd credit:166")
	for s in qk.get("suggested", []):
		suggested.append(String(s.get("approach", s)) if s is Dictionary else String(s))
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd credit:168")
	return approach_credit.credit(deciding_event_id, facts, player_ids, fields, player_progress, suggested, milestone)


## Audits every goal and detector predicate in the data: which compile, which slots they need, which
## named symbols the world must supply. Feeds the coverage table in DYNAMIC_QUESTS.md and the data test.
func audit_all() -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var rows: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd audit_all:175")
	var sk_ids: Array = situation_kinds.keys()
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd audit_all:176")
	sk_ids.sort()
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd audit_all:177")
	for sid in sk_ids:
		var sk: Dictionary = situation_kinds[sid]
		if sk.get("resolves_when") is Dictionary:
			rows.append(_audit_row("situation_kinds.%s.resolves_when" % sid, sk["resolves_when"]))
		var det: Variant = sk.get("detector", {})
		if det is Dictionary and (det as Dictionary).get("predicate") is Dictionary:
			rows.append(_audit_row("situation_kinds.%s.detector" % sid, det["predicate"]))
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd audit_all:184")
	var qk_ids: Array = quest_kinds.keys()
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd audit_all:185")
	qk_ids.sort()
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd audit_all:186")
	for qid in qk_ids:
		var qk: Dictionary = quest_kinds[qid]
		if qk.get("goal") is Dictionary:
			rows.append(_audit_row("quest_kinds_m4.%s.goal" % qid, qk["goal"]))
		var gv: Variant = qk.get("goal_variants", {})
		if gv is Dictionary:
			var vk: Array = (gv as Dictionary).keys()
			vk.sort()
			for v in vk:
				rows.append(_audit_row("quest_kinds_m4.%s.goal_variants.%s" % [qid, v], gv[v]))
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd audit_all:196")
	return rows


func _audit_row(source: String, raw: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var a := predicate.audit(raw)
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd _audit_row:201")
	a["source"] = source
	zzt = LoadTrace.zz(zzt, "quest_goal_tracker.gd _audit_row:202")
	return a

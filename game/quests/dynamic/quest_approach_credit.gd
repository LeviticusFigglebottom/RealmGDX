class_name QuestApproachCredit
extends RefCounted
## Who solved it, and how (docs/QUESTS.md §5; data/quests/approaches.json `approach_detection`).
##
## The quest never asks how; it checks the predicate. Afterwards the approach is read from the causal chain:
## walk causes[] of the deciding Event up to 6 hops (breadth first, in cause order). The first Deed whose
## agent is a player or a companion names the approach. With no player Deed in the chain the outcome is
## moot, or shared when the player's Deeds moved the predicate at least 50 % of the way.
##
## A Deed kind can belong to several approaches (Kill: fight, duel, ambush, elemental). They are ranked by:
## 1. the Deed's subkind names the approach (kind+subkind, approaches.json); 2. the approach moves a field the
## goal predicate checks; 3. it is one of the quest kind's suggested approaches; 4. the Deed is the approach's
## first listed Deed (Trade -> deliver, Gift -> pay); 5. it is live at the current milestone; 6. file order.
## Pure and deterministic; reads events through a QuestWorldFacts (get_event).

const _DataRoot = preload("res://core/data_root.gd")

const MAX_HOPS := 6
const SHARED_THRESHOLD := 0.5

var approaches: Array[Dictionary] = []      # file order
var by_id: Dictionary = {}
var loaded := false


func load_from_data(base_data_dir := "") -> bool:
	var raw: Variant = null
	if base_data_dir.is_empty():
		raw = _DataRoot.load_json("quests/approaches.json")
	else:
		var p := base_data_dir.path_join("quests").path_join("approaches.json")
		if FileAccess.file_exists(p):
			raw = JSON.parse_string(FileAccess.get_file_as_string(p))
	return load_dict(raw) if raw is Dictionary else false


func load_dict(d: Dictionary) -> bool:
	approaches.clear()
	by_id.clear()
	for a in d.get("approaches", []):
		if a is Dictionary and a.has("id"):
			approaches.append(a)
			by_id[String(a["id"])] = a
	loaded = not approaches.is_empty()
	return loaded


## Every field a compiled QuestPredicate node checks (for ranking approaches).
static func goal_fields(node: Dictionary) -> Array[String]:
	var out: Array[String] = []
	_collect_fields(node, out)
	return out


static func _collect_fields(node: Dictionary, out: Array[String]) -> void:
	if String(node.get("op", "")) == "row":
		var f := String(node.get("field", ""))
		if not f.is_empty() and not (f in out):
			out.append(f)
		return
	for k in node.get("children", []):
		if k is Dictionary:
			_collect_fields(k, out)


## Approaches that produce this Deed kind, best first (see the ranking in the header).
## `milestone` like "M4": approaches whose live_from starts with a later milestone rank lower.
func approaches_for_deed(deed_name: String, fields_checked: Array = [], suggested: Array = [], milestone := "",
		subkind := "") -> Array[String]:
	var scored: Array = []
	var i := 0
	for a: Dictionary in approaches:
		i += 1
		if not (deed_name in a.get("deeds", [])):
			continue
		var moves: Array = a.get("moves", [])
		var s := 0
		if not subkind.is_empty() and subkind == String(a["id"]):
			s += 1000
		for f in fields_checked:
			if f in moves:
				s += 100
				break
		if String(a["id"]) in suggested:
			s += 10
		if (a.get("deeds", []) as Array).find(deed_name) == 0:
			s += 5
		if not milestone.is_empty() and _live_by(String(a.get("live_from", "")), milestone):
			s += 1
		scored.append([-s, i, String(a["id"])])
	scored.sort()
	var out: Array[String] = []
	for row in scored:
		out.append(String(row[2]))
	return out


## "M4" <= "M5 (duel rules ...)" by milestone number.
static func _live_by(live_from: String, milestone: String) -> bool:
	var a := _milestone_num(live_from)
	var b := _milestone_num(milestone)
	return a >= 0 and b >= 0 and a <= b


static func _milestone_num(s: String) -> int:
	var t := s.strip_edges()
	if not t.begins_with("M"):
		return -1
	var digits := ""
	for ch in t.substr(1):
		if ch >= "0" and ch <= "9":
			digits += ch
		else:
			break
	return digits.to_int() if not digits.is_empty() else -1


static func is_player_deed(ev: Dictionary, player_ids: Array) -> bool:
	if not bool(ev.get("deed", false)):
		return false
	var actor := int(ev.get("actor", 0))
	if actor != 0:
		return actor in player_ids
	return bool(ev.get("player_involved", false))


## The causal chain of `deciding_event_id`, breadth first, up to MAX_HOPS: [{id, hops}], each event once.
static func causal_chain(deciding_event_id: int, facts: Object, max_hops: int = MAX_HOPS) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen := {}
	var frontier: Array[int] = [deciding_event_id]
	var hops := 0
	while not frontier.is_empty() and hops <= max_hops:
		var next: Array[int] = []
		for eid in frontier:
			if eid <= 0 or seen.has(eid):
				continue
			seen[eid] = true
			var ev: Dictionary = facts.get_event(eid)
			if ev.is_empty():
				continue
			out.append({"id": eid, "hops": hops})
			for c in ev.get("causes", []):
				if int(c) > 0 and not seen.has(int(c)):
					next.append(int(c))
		frontier = next
		hops += 1
	return out


## Credit for a quest whose predicate just flipped.
## player_ids: the players' and companions' person ids. fields_checked: goal_fields(compiled goal).
## player_progress: how far the player's own Deeds moved the predicate (0..1, from QuestPredicate.progress on
## the player's contributions; the caller measures it). Returns
## {outcome: "solved"|"shared"|"moot", approach: String, alternatives: Array[String], deed_event: int,
##  deed: String, hops: int, chain: Array[Dictionary]}
func credit(deciding_event_id: int, facts: Object, player_ids: Array, fields_checked: Array = [],
		player_progress: float = 0.0, suggested: Array = [], milestone := "") -> Dictionary:
	var chain := causal_chain(deciding_event_id, facts)
	for link: Dictionary in chain:
		var ev: Dictionary = facts.get_event(int(link["id"]))
		if is_player_deed(ev, player_ids):
			var deed := String(ev.get("tag", ""))
			var ranked := approaches_for_deed(deed, fields_checked, suggested, milestone, String(ev.get("subkind", "")))
			return {
				"outcome": "solved",
				"approach": ranked[0] if not ranked.is_empty() else "",
				"alternatives": ranked.slice(1),
				"deed_event": int(link["id"]),
				"deed": deed,
				"hops": int(link["hops"]),
				"chain": chain,
			}
	var shared := player_progress >= SHARED_THRESHOLD
	return {
		"outcome": "shared" if shared else "moot",
		"approach": "",
		"alternatives": [] as Array[String],
		"deed_event": 0,
		"deed": "",
		"hops": -1,
		"chain": chain,
	}

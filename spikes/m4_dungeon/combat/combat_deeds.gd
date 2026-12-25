class_name CombatDeeds
extends RefCounted
## The Bubble's combat DeedResolver (SIM_CONTRACT §10): turns what happened in a fight into Deed records
## and hands them to a sink. The integrator sets `sink` to `chronicle.submit_deed` (§17.3); tests read
## `records`. Deeds are the ONLY way combat reaches the sim (MULTIPLAYER_READY rule 3).
##
## Record shape (SIM_CONTRACT §10.1, Dictionary for Chronicle.submit_deed):
##   {kind: int, kind_name, subkind: StringName, agent: int, targets: [int], instruments: [int],
##    place: {pos: Vector3}, magnitude: float, payload: [i64, i64], witnesses: [int], witness_count,
##    trace: 0|1|2, attribution: StringName, slot: int, bubble_seq: int}
## payload[1] carries the deed flags (dishonour 1, false_accusation 2, aiding_fugitive 4, public 8,
## self_defence 16). Defeat: subkind = victor kind (defeat.json victor_kinds), payload = [yielded, overkill].

signal deed(d: Dictionary)

## DeedKind (SIM_CONTRACT §10.1, append-only) - the ones combat emits.
const KILL := 1
const WOUND := 2
const ASSAULT := 3
const HEAL := 9
const IMPRISON := 18
const DEATH := 23
const SPARED := 24
const DEFEAT := 33
const YIELD := 34
const NAMES := {1: "Kill", 2: "Wound", 3: "Assault", 9: "Heal", 18: "Imprison", 23: "Death", 24: "Spared", 33: "Defeat", 34: "Yield"}
const FLAG_DISHONOUR := 1
const FLAG_PUBLIC := 8
const FLAG_SELF_DEFENCE := 16
const WITNESS_RANGE := 20.0

var sink: Callable                    # Callable(deed: Dictionary) -> void (Chronicle.submit_deed)
var records: Array[Dictionary] = []
var slot_of: Callable                 # Callable(actor_id) -> slot (-1 = not a player); set by the host
var default_slot := 0                 # the reporting Bubble's slot when no player is involved
var _seq := {}                        # slot -> bubble_seq
var _assaulted := {}                  # "agent:target" -> true (one Assault per pair per encounter)


func emit(kind: int, agent: int, targets: Array, at: Vector3, extra := {}) -> Dictionary:
	var slot := default_slot
	if slot_of.is_valid():
		for who: int in [agent] + targets:
			var s: int = slot_of.call(who)
			if s >= 0:
				slot = s
				break
	_seq[slot] = int(_seq.get(slot, 0)) + 1
	var witnesses: Array = extra.get("witnesses", [])
	var d := {kind = kind, kind_name = NAMES.get(kind, str(kind)), subkind = extra.get("subkind", &""), agent = agent,
		targets = targets.slice(0, 3), instruments = extra.get("instruments", []), place = {pos = at},
		magnitude = float(extra.get("magnitude", 0.0)), payload = extra.get("payload", [0, 0]),
		witnesses = witnesses.slice(0, 8), witness_count = mini(witnesses.size(), 8),
		trace = 2 if not witnesses.is_empty() else 1, attribution = extra.get("attribution", &"Direct"),
		slot = slot, bubble_seq = _seq[slot]}
	records.append(d)
	if sink.is_valid():
		sink.call(d)
	deed.emit(d)
	return d


## The first damaging blow of `agent` on `target` (once per pair until reset_encounter()).
func assault(agent: int, target: int, at: Vector3, witnesses: Array, flags := 0) -> void:
	var k := "%d:%d" % [agent, target]
	if _assaulted.has(k) or agent == 0:
		return
	_assaulted[k] = true
	emit(ASSAULT, agent, [target], at, {witnesses = witnesses, payload = [0, flags]})


func reset_encounter(a: int, b: int) -> void:
	_assaulted.erase("%d:%d" % [a, b])
	_assaulted.erase("%d:%d" % [b, a])


## The number of deeds of a kind in the log (tests).
func count(kind: int) -> int:
	var n := 0
	for d in records:
		if int(d.kind) == kind:
			n += 1
	return n


func last(kind: int) -> Dictionary:
	for i in range(records.size() - 1, -1, -1):
		if int(records[i].kind) == kind:
			return records[i]
	return {}

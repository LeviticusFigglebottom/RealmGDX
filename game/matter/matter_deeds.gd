class_name MatterDeeds
extends RefCounted
## The Bubble's DeedResolver for matter and magic (SIM_CONTRACT §10.1 shape, §10.4 rules). Physical facts
## arrive here already attributed (BlameTable / direct); this turns them into Deed dictionaries and hands them
## to `sink` (the integrator binds `Chronicle.submit_deed`), or keeps them in `log` when no sink is bound.
##
## Deed dict: {kind:int, kind_name, subkind:StringName (act tag), agent:int, targets:[ids<=3], instruments:[ids],
##   place:Vector3 (world m), magnitude:float, payload:[i64,i64], witnesses:[ids<=8], trace:int, attribution:String,
##   slot:int, bubble_seq:int, tick:int}
## `instruments` is the DamageShare/combo "instrument" list (§10.2); payload[0] also carries the first one.

signal deed_emitted(deed: Dictionary)
signal event_emitted(event: Dictionary)   # environment facts that are Events, not Deeds (FireStarted, ...)

## DeedKind (SIM_CONTRACT §10.1, append-only).
enum Kind { NONE = 0, KILL = 1, WOUND = 2, ASSAULT = 3, THEFT = 4, ARSON = 5, VANDALISM = 6, TRESPASS = 7,
	RESCUE = 8, HEAL = 9, GIFT = 10, EXTINGUISH = 19, BUILD = 20, REPAIR = 21, BUILDING_DAMAGED = 22, DEATH = 23,
	DESECRATE = 15, CONSECRATE = 16, FREE = 17, BEWITCH = 31, ILLEGAL_CASTING = 32 }
const NAMES := {0: "None", 1: "Kill", 2: "Wound", 3: "Assault", 4: "Theft", 5: "Arson", 6: "Vandalism",
	7: "Trespass", 8: "Rescue", 9: "Heal", 10: "Gift", 15: "Desecrate", 16: "Consecrate", 17: "Free",
	19: "Extinguish", 20: "Build", 21: "Repair", 22: "BuildingDamaged", 23: "Death", 31: "Bewitch",
	32: "IllegalCasting"}
enum Trace { CLEAN = 0, EVIDENCE = 1, CAUGHT = 2 }
const FLAG_PUBLIC := 8

var sink: Callable                 # (deed: Dictionary) -> void; e.g. chronicle.submit_deed
var event_sink: Callable           # (event: Dictionary) -> void
var actors: MatterActors = null    # witnesses come from here
var slot := 0                      # the PlayerSlot owning this Bubble (merged bubbles: lowest slot)
var seq := 0                       # bubble_seq, monotonic per slot
var tick := 0
var log: Array[Dictionary] = []
var events: Array[Dictionary] = []


func emit(kind: int, subkind: StringName, agent: int, targets: Array, place: Vector3, magnitude: float = 1.0,
		instruments: Array = [], attribution := "Blame", witness_radius_m := 25.0, flags := 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var tg: Array = targets.slice(0, 3)
	zzt = LoadTrace.zz(zzt, "matter_deeds.gd emit:39")
	var ins: Array = []
	zzt = LoadTrace.zz(zzt, "matter_deeds.gd emit:40")
	for i in instruments:
		if int(i) != 0 and int(i) != agent and not ins.has(int(i)):
			ins.append(int(i))
	zzt = LoadTrace.zz(zzt, "matter_deeds.gd emit:43")
	var wit: Array = []
	zzt = LoadTrace.zz(zzt, "matter_deeds.gd emit:44")
	if is_instance_valid(actors):
		wit = actors.witnesses(place, witness_radius_m, [agent] + tg, 8)
	zzt = LoadTrace.zz(zzt, "matter_deeds.gd emit:46")
	var caught := agent != 0 and wit.size() > 0
	zzt = LoadTrace.zz(zzt, "matter_deeds.gd emit:47")
	seq += 1
	zzt = LoadTrace.zz(zzt, "matter_deeds.gd emit:48")
	var d := {kind = kind, kind_name = NAMES.get(kind, str(kind)), subkind = subkind, agent = agent, targets = tg,
		instruments = ins, place = place, magnitude = magnitude,
		payload = [ins[0] if not ins.is_empty() else 0, flags | (FLAG_PUBLIC if wit.size() > 0 else 0)],
		witnesses = wit, trace = Trace.CAUGHT if caught else Trace.EVIDENCE, attribution = attribution,
		slot = slot, bubble_seq = seq, tick = tick}
	zzt = LoadTrace.zz(zzt, "matter_deeds.gd emit:53")
	log.append(d)
	zzt = LoadTrace.zz(zzt, "matter_deeds.gd emit:54")
	if sink.is_valid():
		sink.call(d)
	zzt = LoadTrace.zz(zzt, "matter_deeds.gd emit:56")
	deed_emitted.emit(d)
	zzt = LoadTrace.zz(zzt, "matter_deeds.gd emit:57")
	return d


func emit_event(kind: StringName, place: Vector3, data: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var e := {kind = kind, place = place, tick = tick, slot = slot}
	zzt = LoadTrace.zz(zzt, "matter_deeds.gd emit_event:62")
	e.merge(data)
	zzt = LoadTrace.zz(zzt, "matter_deeds.gd emit_event:63")
	events.append(e)
	zzt = LoadTrace.zz(zzt, "matter_deeds.gd emit_event:64")
	if event_sink.is_valid():
		event_sink.call(e)
	zzt = LoadTrace.zz(zzt, "matter_deeds.gd emit_event:66")
	event_emitted.emit(e)
	zzt = LoadTrace.zz(zzt, "matter_deeds.gd emit_event:67")
	return e


## Harm from matter (fire, heat, shock) becomes Wound once a (target, agent) pair passes `WOUND_HP` within
## `WOUND_WINDOW_S`, and Kill/Death when MatterActors reports the body dead (DamageShare attribution).
const WOUND_HP := 5.0
const WOUND_WINDOW_S := 10.0
var _harm_acc: Dictionary = {}     # "target:agent" -> {hp, since, reported}


func watch_harm(p_actors: MatterActors) -> void:
	var zzt := Time.get_ticks_usec()
	actors = p_actors
	zzt = LoadTrace.zz(zzt, "matter_deeds.gd watch_harm:79")
	p_actors.harmed.connect(_on_harm)


func _on_harm(target: int, amount: float, kind: StringName, agent: int, act: StringName, instruments: Array) -> void:
	var zzt := Time.get_ticks_usec()
	var b := actors.body(target)
	zzt = LoadTrace.zz(zzt, "matter_deeds.gd _on_harm:84")
	var key := "%d:%d" % [target, agent]
	zzt = LoadTrace.zz(zzt, "matter_deeds.gd _on_harm:85")
	var acc: Dictionary = _harm_acc.get(key, {hp = 0.0, since = actors.time, reported = false})
	zzt = LoadTrace.zz(zzt, "matter_deeds.gd _on_harm:86")
	if actors.time - float(acc.since) > WOUND_WINDOW_S:
		acc = {hp = 0.0, since = actors.time, reported = false}
	zzt = LoadTrace.zz(zzt, "matter_deeds.gd _on_harm:88")
	acc.hp = float(acc.hp) + amount
	zzt = LoadTrace.zz(zzt, "matter_deeds.gd _on_harm:89")
	_harm_acc[key] = acc
	zzt = LoadTrace.zz(zzt, "matter_deeds.gd _on_harm:90")
	var pos := actors.position_of(target)
	zzt = LoadTrace.zz(zzt, "matter_deeds.gd _on_harm:91")
	if bool(b.get("dead", false)) and not bool(b.get("death_reported", false)):
		b.death_reported = true
		var at := actors.attribution_for(target)
		if int(at.get("agent", 0)) != 0:
			emit(Kind.KILL, at.act, int(at.agent), [target], pos, 1.0, at.instruments, "DamageShare", 25.0)
		else:
			emit(Kind.DEATH, at.get("act", &"environment"), 0, [target], pos, 1.0, [], "Environment", 25.0)
		return
	zzt = LoadTrace.zz(zzt, "matter_deeds.gd _on_harm:99")
	if not bool(acc.reported) and float(acc.hp) >= WOUND_HP and float(agent) != 0:
		acc.reported = true
		emit(Kind.WOUND, act, agent, [target], pos, acc.hp, instruments, "Blame", 25.0)


## Deeds in the log matching kind (and agent when != -1).
func find(kind: int, agent: int = -1) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "matter_deeds.gd find:107")
	for d in log:
		if int(d.kind) == kind and (agent == -1 or int(d.agent) == agent):
			out.append(d)
	zzt = LoadTrace.zz(zzt, "matter_deeds.gd find:110")
	return out

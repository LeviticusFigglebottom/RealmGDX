class_name BarkDirector
extends RefCounted
## Ambient barks (DIALOGUE.md §8, data/dialogue/barks.json): priorities, per-speaker and per-symbol cooldowns, a
## hearing radius and at most `max_concurrent_audible` lines at once. Pure presentation on the Bubble's
## `bubble.local` RNG; a bark never changes sim state (the crime bark is the audible face of a witness Deed that was
## already journaled).
##
## Feed it every frame with `update(dt, hearers, speakers)`:
##   hearers  = [{id: player Person id, pos: Vector3}]   (one per active slot in this Bubble; no singleton)
##   speakers = {person_id: Vector3 head position}        (NPCs present and awake)
## and call `on_deed(deed)` when the Bubble submits a witnessed Deed. Listen to `bark` (show a Label3D) and `tell`
## (a visible quirk cue the presenter may animate: hum, count_coins, whittle...).
##
## P4 gate: every notable's visible quirk is shown to each player within 30 s of first coming into earshot: a `tell`
## at once and a quirk bark within FIRST_SIGHT_MAX_S.

signal bark(speaker_id: int, text: String, priority: int, kind: String, duration: float)
signal tell(speaker_id: int, cue: String)

const R := preload("res://people/people_rng.gd")
const D := preload("res://people/people_data.gd")
const E := preload("res://people/people_enums.gd")
const Ctx := preload("res://dialogue/dialogue_context.gd")
const Grammar := preload("res://dialogue/text_grammar.gd")
const Town := preload("res://dialogue/town_talk.gd")
const TownStory := preload("res://people/town_story.gd")
## An idle bark is about the town's troubles this often (by the stage of its most pressing matter; "" = quiet).
const TOWN_IDLE := {"here": 0.6, "coming": 0.45, "easing": 0.4, "over": 0.25, "": 0.0}
const TOWN_SYMBOL := "@town"

const FIRST_SIGHT_MAX_S := 14.0
const QUIRK_BARK_S := 2.5
const BARK_S := 3.5
## So long after a blow, a threat or a killing nobody about talks of the day or shows a habit (QA T2: "Watch! ...Could murder a pint.").
const GRAVE_S := 20.0
const FRIGHT_S := 7.0              # so long after a blow somebody still screams over it: later they are out of the door and round the corner
static var planted_tail := false    # tests only: a cry has its asides again ("Help! Fetch the watch! And nobody's paid me for saying so.")

var store: Object
var grammar: Object
var t := 0.0
var max_audible := 2
var speaker_cd := 25.0
var symbol_cd := 40.0
var hearing := 14.0
var overrides: Dictionary = {}
var player_knobs: Dictionary = {}   # hearer id -> {knob: value}: per-player knobs (content.gore) from their prefs
var _active: Array = []            # [{speaker, until}]
var _queue: Array = []             # [{speaker, symbol, priority, kind, due, hearer, ttl, ctx_extra}]
var _speaker_last: Dictionary = {} # speaker -> t
var _symbol_last: Dictionary = {}  # symbol -> t
var _seen: Dictionary = {}         # "hearer:speaker" -> t first in earshot
var _next_idle: Dictionary = {}    # speaker -> t
var _grave_until := -1.0
var log: Array = []                # [{t, speaker, text, kind, priority, hearer}] (tests, captions)
## The hearer's DialogueMemory (hearer id -> object with set_day/note_fragment/heard_today), so a bark is not said to
## the same player twice in a game day (docs/cloud/x/VOICE.md); none: barks as before.
var memory_of: Callable = Callable()


var planted_old_fight := false     # tests only: what was still to be cried of the fight is cried over the dead too, as it was
var planted_dead_cry := false      # tests only: whoever died with a cry on his lips still utters it, as it was (QA AUDIT_13, H1)


func _init(p_store: Object, p_grammar: Object = null) -> void:
	store = p_store
	grammar = p_grammar if is_instance_valid(p_grammar) else Grammar.shared()
	var b: Variant = D.data("dialogue/barks.json")
	if b is Dictionary:
		var g: Dictionary = (b as Dictionary).get("global", {})
		max_audible = int(g.get("max_concurrent_audible", 2))
		speaker_cd = float(g.get("speaker_cooldown_s", 25))
		symbol_cd = float(g.get("same_symbol_cooldown_s", 40))
		hearing = float(g.get("hearing_radius_m", 14))


func update(dt: float, hearers: Array, speakers: Dictionary) -> void:
	t += dt
	_active = _active.filter(func(a): return float(a.until) > t)
	var rate := float(store.knob("dialogue.bark_rate", 1.0))
	var ids := speakers.keys()
	ids.sort()
	for h: Dictionary in hearers:
		var hp: Vector3 = h.pos
		for sid: int in ids:
			var sp: Vector3 = speakers[sid]
			if sp.distance_to(hp) > hearing:
				continue
			var k := "%d:%d" % [int(h.id), sid]
			if not _seen.has(k):
				_seen[k] = t
				_first_sight(int(h.id), sid)
			# idle / place barks
			if rate > 0.0 and not store.is_visitor(sid):          # another town's people do not talk of ours
				if not _next_idle.has(sid):
					_next_idle[sid] = t + _jitter(sid, 6.0, 30.0) / rate
				elif t >= float(_next_idle[sid]):
					_next_idle[sid] = t + _jitter(sid, 25.0, 70.0) / rate
					_queue.append({"speaker": sid, "symbol": _idle_symbol(sid), "priority": 20, "kind": "idle", "due": t,
						"hearer": int(h.id), "ttl": t + 6.0})
	_drain(hearers, speakers)


func _jitter(sid: int, lo: float, hi: float) -> float:
	var r := R.Local.new(sid ^ R.hash_str("bark") ^ int(t * 10.0))
	return lo + r.unit() * (hi - lo)


func _first_sight(hearer: int, sid: int) -> void:
	var p: Dictionary = store.persons.get(sid, {})
	if p.is_empty() or (int(p.flags) & E.P_NOTABLE) == 0:
		return
	var cue := ""
	for q in store.quirk_tokens(sid):
		var e: Dictionary = store.quirk_reg[store.quirk_index(q)]
		if bool(e.get("visible", false)):
			cue = String(e.get("tell", {}).get("cue", ""))
			break
	if cue == "":
		return
	tell.emit(sid, cue)
	var r := R.Local.new(R.mix64(sid ^ (hearer << 1)))
	var due := t + 0.5 + r.unit() * (FIRST_SIGHT_MAX_S - 0.5)
	_queue.append({"speaker": sid, "symbol": "bark.quirk", "priority": 55, "kind": "quirk", "due": due, "hearer": hearer,
		"ttl": t + 29.0, "force": true})


func _idle_symbol(sid: int) -> String:
	var role := String(store.token(int(store.persons[sid].role)))
	var st: Variant = store.get(&"town_story")
	var ms: Array = TownStory.live_matters(st, int(store.tick)) if st is Dictionary else []
	if not ms.is_empty():
		var r := R.Local.new(sid ^ R.hash_str("town") ^ int(t))
		if r.unit() < float(TOWN_IDLE.get(String((ms[0] as Dictionary).stage), 0.0)):
			return TOWN_SYMBOL
	var act := String(store.schedule.get(sid, {}).get("activity", ""))
	if role == "role.guard":
		return "bark.guard.patrol"
	if act in ["drink", "dice", "talk"] and grammar.has_symbol("bark.tavern"):
		var r := R.Local.new(sid ^ int(t))
		if r.unit() < 0.5:
			return "bark.tavern"
	var sym := "bark.idle.%s" % role.trim_prefix("role.")
	return sym if grammar.has_symbol(sym) else "bark.idle.any"


## A witnessed Deed: witnesses shout (crime_theft/assault/kill 85–92), then call the guard or look away.
func on_deed(deed: Dictionary) -> void:
	var kind := String(deed.get("kind", ""))
	if typeof(deed.get("kind")) == TYPE_INT:
		kind = String(E.DEED_KINDS[int(deed.kind)])
	var sym := ""
	var pri := 85
	match kind:
		"Theft", "Pickpocket":
			sym = "bark.crime.theft"
		"Assault", "Wound", "Threaten":
			sym = "bark.crime.assault"
			pri = 88
		"Kill":
			sym = "bark.crime.kill"
			pri = 92
		"Desecrate":
			sym = "bark.crime.desecrate"
			pri = 87
		"Rescue", "Heal", "Extinguish":
			sym = "bark.witness.good_deed"
			pri = 75
		"Gift":
			sym = "bark.witness.gift"
			pri = 40
	if sym == "":
		return
	if kind in ["Assault", "Wound", "Threaten", "Kill"]:
		_grave_until = t + GRAVE_S
	var far := kind in ["Assault", "Wound", "Threaten", "Kill"]      # over blood they scream: it carries (`log`), a "Thief!" at a stall does not
	var agent := int(deed.get("agent", 0))
	var ws: Array = deed.get("witnesses", []).duplicate()
	var tg: Array = deed.get("targets", [])
	if tg.size() > 0 and int(tg[0]) != 0 and not (int(tg[0]) in ws) and pri >= 85:
		ws.push_front(int(tg[0]))          # the victim shouts first
	if kind == "Kill" and not planted_old_fight and ws.any(func(w: Variant) -> bool: return store.persons.has(int(w)) and not store.is_player(int(w)) and _alive(int(w)) and not (tg.size() > 0 and int(w) == int(tg[0]))):
		_queue = _queue.filter(func(q: Dictionary) -> bool: return String(q.symbol) != "bark.crime.assault")      # one is dead, and it is cried: nobody goes on calling "Fight!"
	var i := 0
	for w in ws:
		var wid := int(w)
		if not store.persons.has(wid) or store.is_player(wid) or not _alive(wid):
			continue
		var own := tg.size() > 0 and wid == int(tg[0])      # it was done to them: "Leave them alone!" is for the others to shout
		if own and kind == "Kill":
			continue                         # the dead cry nothing
		var tr: Array = store.persons[wid].traits
		var looks_away := String(store.token(int(store.persons[wid].role))) == "role.criminal" or E.pole(tr, &"fickle") >= 60
		if pri >= 85 and looks_away and i > 0:
			_queue.append({"speaker": wid, "symbol": "bark.crime.look_away", "priority": 70, "kind": "crime", "due": t + 0.4 * i,
				"hearer": agent, "ttl": t + 12.0, "force": true})
		else:
			_queue.append({"speaker": wid, "symbol": _own_cry(kind, sym) if own else sym, "priority": pri, "kind": "crime", "due": t + 0.4 * i,
				"hearer": agent, "ttl": t + (FRIGHT_S if far else 12.0), "force": true, "far": far})
			if pri >= 85 and E.pole(tr, &"bold") < 60 and i < 2:
				_queue.append({"speaker": wid, "symbol": "bark.crime.call_guard", "priority": 89, "kind": "crime",
					"due": t + 1.6 + 0.4 * i, "hearer": agent, "ttl": t + 2.0 + (FRIGHT_S if far else 12.0), "force": true, "far": far})
		i += 1


## What the one it is done to cries.
func _own_cry(kind: String, sym: String) -> String:
	var cry := "bark.combat.hurt" if kind in ["Assault", "Wound"] else ("bark.crime.call_guard" if kind == "Threaten" else sym)
	return cry if grammar.has_symbol(cry) else sym


## The dead are not heard: not what they were about to cry when they fell, nor as somebody who saw the next deed.
func _alive(id: int) -> bool:
	var p: Dictionary = store.persons.get(id, {})
	return p.is_empty() or (int(p.get("flags", E.P_ALIVE)) & E.P_ALIVE) != 0 or planted_dead_cry


## Speak `symbol` now if allowed (for scripted beats: a guard's challenge, a greeting from across the room).
func say(speaker: int, symbol: String, priority: int = 60, hearer: int = 0, kind: String = "scripted") -> void:
	_queue.append({"speaker": speaker, "symbol": symbol, "priority": priority, "kind": kind, "due": t, "hearer": hearer,
		"ttl": t + 10.0, "force": true})


func _drain(hearers: Array, speakers: Dictionary) -> void:
	_queue = _queue.filter(func(q): return float(q.ttl) > t and _alive(int(q.speaker)))
	_queue.sort_custom(func(a, b):
		if int(a.priority) != int(b.priority):
			return int(a.priority) > int(b.priority)
		if float(a.due) != float(b.due):
			return float(a.due) < float(b.due)
		return int(a.speaker) < int(b.speaker))
	if t < _grave_until:                     # (what was to be said of the day or as a habit is dropped, not kept for later)
		_queue = _queue.filter(func(q: Dictionary) -> bool: return not (String(q.kind) in ["idle", "quirk"]))
	var keep: Array = []
	for q: Dictionary in _queue:
		if float(q.due) > t:
			keep.append(q)
			continue
		var sid := int(q.speaker)
		var busy := false
		for a in _active:
			if int(a.speaker) == sid:
				busy = true
		var lowest := 1 << 30
		for a in _active:
			lowest = mini(lowest, int(a.priority))
		if busy or (_active.size() >= max_audible and int(q.priority) <= lowest):
			keep.append(q)
			continue
		if not bool(q.get("force", false)):
			if t - float(_speaker_last.get(sid, -1e9)) < speaker_cd or t - float(_symbol_last.get(q.symbol, -1e9)) < symbol_cd:
				continue
		if _active.size() >= max_audible:
			# a higher-priority bark interrupts the lowest one
			_active.sort_custom(func(a, b): return int(a.priority) < int(b.priority))
			_active.pop_front()
		var ov := overrides
		if player_knobs.has(int(q.hearer)):
			ov = overrides.duplicate()
			var kn: Dictionary = (ov.get("knobs", {}) as Dictionary).duplicate()
			kn.merge(player_knobs[int(q.hearer)], true)
			ov["knobs"] = kn
		var ctx: Dictionary = Ctx.bark_ctx(store, sid, int(q.hearer), ov)
		var seed := R.mix64(sid ^ R.hash_str(String(q.symbol)) ^ int(t * 4.0))
		var text := ""
		var mem: Object = memory_of.call(int(q.hearer)) if memory_of.is_valid() and int(q.hearer) != 0 else null
		if mem != null and mem.has_method(&"set_day"):
			mem.call(&"set_day", int(store.day_of(int(store.tick))))
		if String(q.symbol) == TOWN_SYMBOL:
			text = String(Town.line(store, grammar, sid, int(q.hearer), "bark", seed, mem, ov).get("text", ""))
		else:
			text = grammar.realise(String(q.symbol), ctx, seed, {"quirk_tics": not (q.kind in ["quirk", "crime"]) and t >= _grave_until, "address": false,
				"bare": (String(q.kind) == "crime" or t < _grave_until) and not planted_tail, "memory": mem})
		if text == "":
			continue
		var dur := QUIRK_BARK_S if q.kind == "quirk" else BARK_S
		_active.append({"speaker": sid, "until": t + dur, "priority": int(q.priority)})
		_speaker_last[sid] = t
		_symbol_last[q.symbol] = t
		log.append({"t": t, "speaker": sid, "text": text, "kind": String(q.kind), "priority": int(q.priority), "hearer": int(q.hearer), "far": bool(q.get("far", false))})
		bark.emit(sid, text, int(q.priority), String(q.kind), dur)
	_queue = keep

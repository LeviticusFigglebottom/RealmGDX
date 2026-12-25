class_name PeopleSim
extends RefCounted
## The people systems of the M2 stub, run by PersonStore.advance_ticks as SIM_CONTRACT §8.1 passes:
##   INTENT (read-only, per issuer, counter RNG) -> SORT (order_key, issuer, seq) -> APPLY (serial).
## Hourly: needs + mood, schedules (PPL_Schedule, the inn evening), rumour exchange at shared tables (PPL_Rumour,
## PPL_Lie distortion carried in the command), guard decisions (PPL_Decision -> arrest goals).
## Nightly (03:00): witnesses and victims report crimes to the watch, and the town's market/road mingling
## spreads facts one hop (the "Night: PPL_Rumour" step of DIALOGUE §6).
## Inbox: Deeds (Event + Info rows for agent, targets and witnesses, judgement-driven opinion) and player commands.

const E := preload("res://people/people_enums.gd")
const R := preload("res://people/people_rng.gd")
const D := preload("res://people/people_data.gd")
const Judge := preload("res://people/deed_judge.gd")

const BASE_NEEDS := [-3, 0, -6, -4, 0, -2]
const RUMOUR_DECAY := 35         # confidence lost per hop
const ARREST_CONFIDENCE := 100   # a guard acts on a crime fact at least this sure
const OP_SCHED := 1
const OP_TELL := 2
const OP_GOAL := 3


# ------------------------------------------------------------------ hourly

static func hourly(s: Object) -> void:
	var zzt := Time.get_ticks_usec()
	var h: int = s.hour_of(s.tick)
	zzt = LoadTrace.zz(zzt, "people_sim.gd hourly:28")
	var ids: Array = s.persons.keys()
	zzt = LoadTrace.zz(zzt, "people_sim.gd hourly:29")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "people_sim.gd hourly:30")
	var cmds: Array = []
	# INTENT: schedules
	zzt = LoadTrace.zz(zzt, "people_sim.gd hourly:32")
	for id: int in ids:
		if not _npc_active(s, id) or s.is_visitor(id):       # another town's people keep their own day
			continue
		var c := _schedule_intent(s, id, h)
		if not c.is_empty():
			cmds.append(c)
	zzt = LoadTrace.zz(zzt, "people_sim.gd hourly:38")
	_sort_apply(s, cmds)
	# the town's felt mood eases toward its pressure (TownPressure: a crisis lands fast, lifts slowly)
	zzt = LoadTrace.zz(zzt, "people_sim.gd hourly:40")
	s.town_mood = TownPressure.ease(int(s.town_mood), int(s.town_pressure) * 10)
	# needs + mood (per person, order-free)
	zzt = LoadTrace.zz(zzt, "people_sim.gd hourly:42")
	for id: int in ids:
		if (int(s.persons[id].flags) & E.P_ALIVE) == 0 or s.is_visitor(id):
			continue
		_needs_and_mood(s, id)
	# INTENT: rumour exchange at shared tables, guard decisions
	zzt = LoadTrace.zz(zzt, "people_sim.gd hourly:47")
	cmds = []
	zzt = LoadTrace.zz(zzt, "people_sim.gd hourly:48")
	var groups := _social_groups(s)
	zzt = LoadTrace.zz(zzt, "people_sim.gd hourly:49")
	for gk: String in groups.keys():
		var members: Array = groups[gk]
		for sp: int in members:
			var c2 := _tell_intent(s, sp, members, 420)
			if not c2.is_empty():
				cmds.append(c2)
	zzt = LoadTrace.zz(zzt, "people_sim.gd hourly:55")
	for id: int in ids:
		if _is_guard(s, id) and _npc_active(s, id):
			var g := _guard_intent(s, id)
			if not g.is_empty():
				cmds.append(g)
	zzt = LoadTrace.zz(zzt, "people_sim.gd hourly:60")
	_sort_apply(s, cmds)


static func nightly(s: Object) -> void:
	var zzt := Time.get_ticks_usec()
	var ids: Array = s.persons.keys()
	zzt = LoadTrace.zz(zzt, "people_sim.gd nightly:65")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "people_sim.gd nightly:66")
	var cmds: Array = []
	zzt = LoadTrace.zz(zzt, "people_sim.gd nightly:67")
	var guards: Array = []
	zzt = LoadTrace.zz(zzt, "people_sim.gd nightly:68")
	for id: int in ids:
		if _is_guard(s, id) and (int(s.persons[id].flags) & E.P_ALIVE):
			guards.append(id)
	# Reports: victims, honest or kind witnesses tell the watch (one hop, named source).
	zzt = LoadTrace.zz(zzt, "people_sim.gd nightly:72")
	for id: int in ids:
		if not _npc_active(s, id) or _is_guard(s, id):
			continue
		var t: Array = s.persons[id].traits
		for r: Dictionary in s.info.get(id, []):
			var ev: Dictionary = s.events.get(int(r.event), {})
			if not _is_crime_event(ev, s):
				continue
			var agent := _actor(ev, E.R_AGENT)
			if agent == id:
				continue
			var victim := _actor(ev, E.R_VICTIM)
			var keen := victim == id or E.pole(t, &"honest") >= 30 or E.pole(t, &"kind") >= 40 or E.pole(t, &"loyal") >= 50
			if E.pole(t, &"fickle") >= 60 or s.token(int(s.persons[id].role)) == &"role.criminal":
				keen = false
			if not keen or keeps_quiet(s, id, int(r.event)):
				continue
			for g: int in guards:
				if int(s.persons[g].residence) != int(s.persons[id].residence):
					continue                                   # each town's people tell their own watch
				if s.info_row(g, int(r.event)).is_empty():
					cmds.append({"op": OP_TELL, "order": OP_TELL, "issuer": id, "seq": int(r.event) & 0xFFFF, "target": g,
						"event": int(r.event), "extra_dist": 0, "salience": 230})
	# Mingling: everyone passes their best fact to their most familiar acquaintance in town.
	zzt = LoadTrace.zz(zzt, "people_sim.gd nightly:96")
	for id: int in ids:
		if not _npc_active(s, id):
			continue
		var best := 0
		var bf := -1
		var m: Dictionary = s.rels.get(id, {})
		var keys := m.keys()
		keys.sort()
		for to: int in keys:
			if s.is_player(to) or not s.persons.has(to) or (int(s.persons[to].flags) & E.P_ALIVE) == 0:
				continue
			if int(m[to].familiarity) > bf:
				bf = int(m[to].familiarity)
				best = to
		if best != 0:
			var c := _tell_intent(s, id, [id, best], 650)
			if not c.is_empty():
				cmds.append(c)
	zzt = LoadTrace.zz(zzt, "people_sim.gd nightly:114")
	_sort_apply(s, cmds)
	zzt = LoadTrace.zz(zzt, "people_sim.gd nightly:115")
	_fade_opinions_of_players(s, ids)
	zzt = LoadTrace.zz(zzt, "people_sim.gd nightly:116")
	for k: Variant in s.silenced.keys():
		if int(s.silenced[k]) > 0 and int(s.silenced[k]) <= int(s.tick) and not planted_fear_forever:
			s.silenced.erase(k)                        # the fear has worn off
	zzt = LoadTrace.zz(zzt, "people_sim.gd nightly:119")
	s.forget_events()


## Opinions of a player fade (owner decision 2026-12-21, docs/VISION.md section 2.1): each night an NPC's opinion of a
## player moves FADE_DIV-th of the way back toward a floor, so a petty grudge or a small kindness wears off over a
## couple of months. Big deeds stay: while the NPC still remembers one of the player's deeds of a kind that cannot be
## undone (SEVERE_DEEDS: a killing, a wounding, a fire set, a rescue, a healing...), half of the opinion that deed
## gave them is the floor the opinion will not fade past. Nothing fades for a week after the NPC learns of a new deed
## of that player's while it is still news (PersonStore.is_news). Integer maths, ascending ids and keys (deterministic).
const FADE_DIV := 90
const SEVERE_DEEDS: Array[StringName] = [&"Kill", &"Wound", &"Arson", &"Poison", &"Betray", &"Imprison", &"Desecrate",
	&"Rescue", &"Heal", &"Free", &"Spared"]
const FADE_QUIET_TICKS := 7 * 1440


static func _fade_opinions_of_players(s: Object, ids: Array) -> void:
	var zzt := Time.get_ticks_usec()
	for id: int in ids:
		if not _npc_active(s, id):
			continue
		var m: Dictionary = s.rels.get(id, {})
		if m.is_empty():
			continue
		var keys := m.keys()
		keys.sort()
		for to: int in keys:
			if not s.is_player(to):
				continue
			var op := int(m[to].opinion)
			if op == 0:
				continue
			var floor_pm := 0
			var recent := false
			for r: Dictionary in s.info.get(id, []):
				var ev: Dictionary = s.events.get(int(r.event), {})
				if ev.is_empty() or (int(ev.get("flags", 0)) & E.E_DEED) == 0 or _actor(ev, E.R_AGENT) != to:
					continue
				if int(s.tick) - int(r.learned) < FADE_QUIET_TICKS and s.is_news(ev):
					recent = true
					break
				var dk := int(ev.get("deed_kind", 0))
				if dk > 0 and dk < E.DEED_KINDS.size() and E.DEED_KINDS[dk] in SEVERE_DEEDS:
					floor_pm += Judge.opinion_delta(s, id, ev, int(r.hops)) / 2
			if recent:
				continue
			floor_pm = clampi(floor_pm, -1000, 1000)
			if (op > 0 and floor_pm >= op) or (op < 0 and floor_pm <= op):
				continue
			var step := (op - floor_pm) / FADE_DIV
			if step == 0:
				step = 1 if op > floor_pm else -1
			s.set_rel(id, to, op - step, int(m[to].familiarity), int(m[to].bonds))


static func _sort_apply(s: Object, cmds: Array) -> void:
	var zzt := Time.get_ticks_usec()
	cmds.sort_custom(func(a, b):
		if int(a.order) != int(b.order):
			return int(a.order) < int(b.order)
		if int(a.issuer) != int(b.issuer):
			return int(a.issuer) < int(b.issuer)
		return int(a.seq) < int(b.seq))
	zzt = LoadTrace.zz(zzt, "people_sim.gd _sort_apply:179")
	for c: Dictionary in cmds:
		var op := int(c.op)                    # if, not match: workers run this (tools/op_lint)
		if op == OP_SCHED:
			_apply_sched(s, c)
		elif op == OP_TELL:
			_apply_tell(s, c)
		elif op == OP_GOAL:
			_apply_goal(s, c)


static func _npc_active(s: Object, id: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var p: Dictionary = s.persons[id]
	zzt = LoadTrace.zz(zzt, "people_sim.gd _npc_active:191")
	var f := int(p.flags)
	# Outlaws keep their own camp: they take no part in the town's evening, its gossip or its watch.
	zzt = LoadTrace.zz(zzt, "people_sim.gd _npc_active:193")
	return (f & E.P_ALIVE) != 0 and (f & E.P_PLAYER) == 0 and (f & E.P_CAPTIVE) == 0 and (f & E.P_OUTLAW) == 0


static func _is_guard(s: Object, id: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return StringName(s.token(int(s.persons[id].role))) == &"role.guard"


static func _actor(ev: Dictionary, role: int) -> int:
	var zzt := Time.get_ticks_usec()
	for a: Array in ev.get("actors", []):
		if int(a[1]) == role:
			return int(a[0])
	zzt = LoadTrace.zz(zzt, "people_sim.gd _actor:204")
	return 0


## Tests only (test_life_silence, the planted faults): the mark is ignored by whoever tells; fear never ends.
static var planted_mark_ignored := false
static var planted_fear_forever := false
const FEAR_MIN_DAYS := 1
const FEAR_MAX_DAYS := 7


## `who` says nothing of crime `ev_id`: they took coin over it, or are still afraid to speak (PersonStore.silence).
## They neither tell it, nor act on it, nor stand up in court with it; what they know they still know.
static func keeps_quiet(s: Object, who: int, ev_id: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if Judge.took_bribe(s, who, s.events.get(ev_id, {})):
		return true
	zzt = LoadTrace.zz(zzt, "people_sim.gd keeps_quiet:219")
	if planted_mark_ignored:
		return false
	zzt = LoadTrace.zz(zzt, "people_sim.gd keeps_quiet:221")
	var until := int(s.silenced.get("%d:%d" % [who, ev_id], -1))
	zzt = LoadTrace.zz(zzt, "people_sim.gd keeps_quiet:222")
	return until == 0 or until > int(s.tick) or (until > 0 and planted_fear_forever)


## How long a threat keeps this one quiet, in days: the timid longer, the bold hardly at all.
static func fear_days(traits: Array) -> int:
	var zzt := Time.get_ticks_usec()
	return clampi(2 + maxi(E.pole(traits, &"timid"), 0) / 20 - maxi(E.pole(traits, &"bold"), 0) / 50, FEAR_MIN_DAYS, FEAR_MAX_DAYS)


static func _is_crime_event(ev: Dictionary, s: Object = null) -> bool:
	var zzt := Time.get_ticks_usec()
	if ev.is_empty() or int(ev.kind) != E.event_kind(&"Deed"):
		return false
	zzt = LoadTrace.zz(zzt, "people_sim.gd _is_crime_event:233")
	if not Judge.is_crime(E.DEED_KINDS[int(ev.deed_kind)], s.token(int(ev.get("subkind", 0))) if is_instance_valid(s) else &""):
		return false
	# A blow against an outlaw is no crime: nobody reports it and the watch does not act on it.
	zzt = LoadTrace.zz(zzt, "people_sim.gd _is_crime_event:236")
	if is_instance_valid(s):
		var victim := _actor(ev, E.R_VICTIM)
		if victim != 0 and s.persons.has(victim) and (int(s.persons[victim].flags) & E.P_OUTLAW) != 0:
			return false
	# Nor is a blow in self-defence, when the deed says so (lane N): the road's toll-takers are no Persons of the town, so
	# the rule above never saw them, and the watch hunted the traveller they had set upon.
	zzt = LoadTrace.zz(zzt, "people_sim.gd _is_crime_event:242")
	var pay: Variant = ev.get("payload", [])
	zzt = LoadTrace.zz(zzt, "people_sim.gd _is_crime_event:243")
	if pay is Array and (pay as Array).size() > 1 and (int((pay as Array)[1]) & E.DF_SELF_DEFENCE) != 0:
		return false
	zzt = LoadTrace.zz(zzt, "people_sim.gd _is_crime_event:245")
	return true


# ------------------------------------------------------------------ schedules

static func _in_hours(h: int, win: Array) -> bool:
	var zzt := Time.get_ticks_usec()
	var a := int(win[0])
	zzt = LoadTrace.zz(zzt, "people_sim.gd _in_hours:252")
	var b := int(win[1])
	zzt = LoadTrace.zz(zzt, "people_sim.gd _in_hours:253")
	if a == 0 and b == 24:
		return true
	zzt = LoadTrace.zz(zzt, "people_sim.gd _in_hours:255")
	if a < b:
		return h >= a and h < b
	zzt = LoadTrace.zz(zzt, "people_sim.gd _in_hours:257")
	return h >= a or h < b


static func _schedule_intent(s: Object, id: int, h: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var p: Dictionary = s.persons[id]
	zzt = LoadTrace.zz(zzt, "people_sim.gd _schedule_intent:262")
	var ex: Dictionary = s.extra.get(id, {})
	zzt = LoadTrace.zz(zzt, "people_sim.gd _schedule_intent:263")
	var job: StringName = ex.get("job", &"")
	zzt = LoadTrace.zz(zzt, "people_sim.gd _schedule_intent:264")
	var t: Array = p.traits
	zzt = LoadTrace.zz(zzt, "people_sim.gd _schedule_intent:265")
	var effects: Array = s.quirk_effects(id)
	zzt = LoadTrace.zz(zzt, "people_sim.gd _schedule_intent:266")
	var cur: Dictionary = s.schedule.get(id, {})
	zzt = LoadTrace.zz(zzt, "people_sim.gd _schedule_intent:267")
	var cursor := R.Cursor.new(s.seed, id, R.PPL_SCHEDULE, s.tick)
	zzt = LoadTrace.zz(zzt, "people_sim.gd _schedule_intent:268")
	var jitter_pm := int(round(float(s.knob("people.schedule_jitter", 1.0)) * 1000.0))
	zzt = LoadTrace.zz(zzt, "people_sim.gd _schedule_intent:269")
	var best_i := -1
	zzt = LoadTrace.zz(zzt, "people_sim.gd _schedule_intent:270")
	var best_v := -(1 << 40)
	zzt = LoadTrace.zz(zzt, "people_sim.gd _schedule_intent:271")
	var acts: Array = s.activities
	zzt = LoadTrace.zz(zzt, "people_sim.gd _schedule_intent:272")
	var reasons: Array = s.town_reasons
	zzt = LoadTrace.zz(zzt, "people_sim.gd _schedule_intent:273")
	for i in acts.size():
		var a: Dictionary = acts[i]
		if not _in_hours(h, a.get("hours", [0, 24])):
			continue
		var jobs: Array = a.get("jobs", [])
		if not jobs.is_empty() and not (String(job) in jobs):
			continue
		if (a.get("exclude_jobs", []) as Array).has(String(job)):
			continue
		var home_place: Dictionary = s.places.get(int(ex.get("home", 0)), {})
		if a.has("home_not") and (a.home_not as Array).has(String(home_place.get("key", ""))):
			continue
		var town_only: Array = a.get("town_only", [])
		if not town_only.is_empty() and not _town_has_any(reasons, town_only):
			continue
		var v := int(a.get("base", 0))
		var tw: Dictionary = a.get("town", {})
		for r: Variant in reasons:
			v += int(tw.get(String(r), 0))
		var w: Dictionary = a.get("weights", {})
		for k: String in w:
			v += int(w[k]) * E.pole(t, StringName(k)) / 100
		var pull: Dictionary = a.get("need_pull", {})
		for k: String in pull:
			var ni := E.NEEDS.find(StringName(k))
			v += int(pull[k]) * (255 - int(p.needs[ni])) / 255
		var qb: Dictionary = a.get("quirk_bonus", {})
		for k: String in qb:
			if k in effects:
				v += int(qb[k])
		var late := 0
		if h >= 21:
			late = h - 21
		elif h < 9:
			late = h + 3
		v += int(a.get("late_bonus", 0)) * late
		if String(cur.get("activity", "")) == String(a.id):
			v += 60
		var amp := int(s.activities_noise()) * jitter_pm / 1000 * (100 + maxi(int(t[7]), 0)) / 100
		v += cursor.bell_i(amp / 2)
		if v > best_v:
			best_v = v
			best_i = i
	zzt = LoadTrace.zz(zzt, "people_sim.gd _schedule_intent:316")
	if best_i < 0:
		return {}
	zzt = LoadTrace.zz(zzt, "people_sim.gd _schedule_intent:318")
	var act: Dictionary = acts[best_i]
	zzt = LoadTrace.zz(zzt, "people_sim.gd _schedule_intent:319")
	if String(act.id) == String(cur.get("activity", "")):
		return {}
	zzt = LoadTrace.zz(zzt, "people_sim.gd _schedule_intent:321")
	return {"op": OP_SCHED, "order": OP_SCHED, "issuer": id, "seq": 0, "activity": best_i}


## True when any of `tokens` is among the town's TownPressure reasons.
static func _town_has_any(reasons: Array, tokens: Array) -> bool:
	var zzt := Time.get_ticks_usec()
	for t: Variant in tokens:
		if reasons.has(String(t)):
			return true
	zzt = LoadTrace.zz(zzt, "people_sim.gd _town_has_any:329")
	return false


static func _apply_sched(s: Object, c: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var id := int(c.issuer)
	zzt = LoadTrace.zz(zzt, "people_sim.gd _apply_sched:334")
	var a: Dictionary = s.activities[int(c.activity)]
	zzt = LoadTrace.zz(zzt, "people_sim.gd _apply_sched:335")
	var ex: Dictionary = s.extra.get(id, {})
	zzt = LoadTrace.zz(zzt, "people_sim.gd _apply_sched:336")
	var away := bool(a.get("away", false))
	# Sleep happens at home unless you live here, or you are the kind who nods off over his mug (vice(drink)).
	zzt = LoadTrace.zz(zzt, "people_sim.gd _apply_sched:338")
	if StringName(a.id) == &"sleep" and int(ex.get("home", 0)) != int(s.venue) and not (s.quirk_effects(id) as Array).has("vice(drink)"):
		away = true
	zzt = LoadTrace.zz(zzt, "people_sim.gd _apply_sched:340")
	var place: int = int(ex.get("home", 0)) if away else int(s.venue)
	zzt = LoadTrace.zz(zzt, "people_sim.gd _apply_sched:341")
	s.schedule[id] = {"activity": StringName(a.id), "action": StringName(a.get("action", "")), "place": place,
		"table": ex.get("table", &""), "social": bool(a.get("social", false)), "since": int(s.tick)}
	zzt = LoadTrace.zz(zzt, "people_sim.gd _apply_sched:343")
	s.persons[id].location = place
	zzt = LoadTrace.zz(zzt, "people_sim.gd _apply_sched:344")
	s.persons[id].schedule_phase = int(c.activity)
	zzt = LoadTrace.zz(zzt, "people_sim.gd _apply_sched:345")
	s.persons[id].last_local_tick = int(s.tick)
	zzt = LoadTrace.zz(zzt, "people_sim.gd _apply_sched:346")
	s._touch("schedule", id)
	zzt = LoadTrace.zz(zzt, "people_sim.gd _apply_sched:347")
	s._touch("persons", id)


static func _needs_and_mood(s: Object, id: int) -> void:
	var zzt := Time.get_ticks_usec()
	var p: Dictionary = s.persons[id]
	zzt = LoadTrace.zz(zzt, "people_sim.gd _needs_and_mood:352")
	var sc: Dictionary = s.schedule.get(id, {})
	zzt = LoadTrace.zz(zzt, "people_sim.gd _needs_and_mood:353")
	var delta: Array = BASE_NEEDS.duplicate()
	zzt = LoadTrace.zz(zzt, "people_sim.gd _needs_and_mood:354")
	if not sc.is_empty():
		var a: Dictionary = {}
		for x: Dictionary in s.activities:
			if StringName(x.id) == StringName(sc.activity):
				a = x
		var nd: Array = a.get("needs", [0, 0, 0, 0, 0, 0])
		for i in 6:
			delta[i] = int(delta[i]) + int(nd[i])
	zzt = LoadTrace.zz(zzt, "people_sim.gd _needs_and_mood:362")
	var needs: Array = p.needs
	zzt = LoadTrace.zz(zzt, "people_sim.gd _needs_and_mood:363")
	var tot := 0
	zzt = LoadTrace.zz(zzt, "people_sim.gd _needs_and_mood:364")
	for i in 6:
		needs[i] = clampi(int(needs[i]) + int(delta[i]), 0, 255)
		tot += int(needs[i])
	zzt = LoadTrace.zz(zzt, "people_sim.gd _needs_and_mood:367")
	var mem := 0
	zzt = LoadTrace.zz(zzt, "people_sim.gd _needs_and_mood:368")
	for r: Dictionary in s.info.get(id, []):
		if int(s.tick) - int(r.learned) <= 2880 and int(r.hops) <= 2:
			mem += int(r.valence) * int(r.salience) / 255 / 3
	zzt = LoadTrace.zz(zzt, "people_sim.gd _needs_and_mood:371")
	mem = clampi(mem, -50, 50)
	zzt = LoadTrace.zz(zzt, "people_sim.gd _needs_and_mood:372")
	var avg := tot / 6
	# each person feels the town's mood a little more or less than their neighbours (75..125%, fixed per person)
	zzt = LoadTrace.zz(zzt, "people_sim.gd _needs_and_mood:374")
	var town := int(s.town_mood) * (75 + posmod(id * 2654435761, 51)) / 1000
	zzt = LoadTrace.zz(zzt, "people_sim.gd _needs_and_mood:375")
	p.mood = clampi((avg - 150) * 100 / 120 + mem + town, -100, 100)
	zzt = LoadTrace.zz(zzt, "people_sim.gd _needs_and_mood:376")
	s._touch("persons", id)


# ------------------------------------------------------------------ rumours

## Social groups this hour: "place|table" -> [ids], the innkeeper (activity serve) joins every group at the venue.
static func _social_groups(s: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var groups := {}
	zzt = LoadTrace.zz(zzt, "people_sim.gd _social_groups:384")
	var hubs: Array = []
	zzt = LoadTrace.zz(zzt, "people_sim.gd _social_groups:385")
	var ids: Array = s.schedule.keys()
	zzt = LoadTrace.zz(zzt, "people_sim.gd _social_groups:386")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "people_sim.gd _social_groups:387")
	for id: int in ids:
		if not _npc_active(s, id):
			continue
		var sc: Dictionary = s.schedule[id]
		if not bool(sc.get("social", false)):
			continue
		if StringName(sc.activity) == &"serve":
			hubs.append(id)
			continue
		var k := "%d|%s" % [int(sc.place), String(sc.table)]
		if not groups.has(k):
			groups[k] = []
		groups[k].append(id)
	zzt = LoadTrace.zz(zzt, "people_sim.gd _social_groups:400")
	for hb: int in hubs:
		var hp := int(s.schedule[hb].place)
		var any := false
		for k: String in groups.keys():
			if k.begins_with("%d|" % hp):
				groups[k].append(hb)
				any = true
		if not any:
			groups["%d|_hub" % hp] = [hb]
	zzt = LoadTrace.zz(zzt, "people_sim.gd _social_groups:409")
	for k: String in groups.keys():
		groups[k].sort()
	zzt = LoadTrace.zz(zzt, "people_sim.gd _social_groups:411")
	return groups


## One speaker's tell intent: pick a listener in `members` (≠ speaker) and the speaker's best fact the listener lacks.
static func _tell_intent(s: Object, sp: int, members: Array, base_pm: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var others: Array = []
	zzt = LoadTrace.zz(zzt, "people_sim.gd _tell_intent:417")
	for m: int in members:
		if m != sp and not bool(s.is_player(m)):
			others.append(m)
	zzt = LoadTrace.zz(zzt, "people_sim.gd _tell_intent:420")
	if others.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "people_sim.gd _tell_intent:422")
	var t: Array = s.persons[sp].traits
	zzt = LoadTrace.zz(zzt, "people_sim.gd _tell_intent:423")
	var cur := R.Cursor.new(s.seed, sp, R.PPL_RUMOUR, s.tick)
	zzt = LoadTrace.zz(zzt, "people_sim.gd _tell_intent:424")
	var listener: int = others[cur.below(others.size())]
	zzt = LoadTrace.zz(zzt, "people_sim.gd _tell_intent:425")
	var speed_pm := int(round(float(s.knob("people.rumor_speed", 1.0)) * 1000.0))
	zzt = LoadTrace.zz(zzt, "people_sim.gd _tell_intent:426")
	var chance := base_pm * speed_pm / 1000 * (100 + maxi(E.pole(t, &"fickle"), 0) / 2 + maxi(E.pole(t, &"bold"), 0) / 4) / 100
	zzt = LoadTrace.zz(zzt, "people_sim.gd _tell_intent:427")
	if not cur.chance_pm(mini(chance, 980)):
		return {}
	zzt = LoadTrace.zz(zzt, "people_sim.gd _tell_intent:429")
	var best: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "people_sim.gd _tell_intent:430")
	var bv := -1
	zzt = LoadTrace.zz(zzt, "people_sim.gd _tell_intent:431")
	var guard_listener := _is_guard(s, listener)
	zzt = LoadTrace.zz(zzt, "people_sim.gd _tell_intent:432")
	for r: Dictionary in s.info.get(sp, []):
		var ev: Dictionary = s.events.get(int(r.event), {})
		if ev.is_empty() or not (s.info_row(listener, int(r.event)) as Dictionary).is_empty():
			continue
		var agent := _actor(ev, E.R_AGENT)
		if agent == sp and Judge.is_harmful(E.DEED_KINDS[int(ev.deed_kind)]):
			continue                                   # nobody spreads their own crime
		if keeps_quiet(s, sp, int(r.event)):
			continue
		if agent == listener:
			continue                                   # nor tells the culprit about it
		if (int(ev.flags) & E.E_SECRET) and E.pole(t, &"loyal") >= 40:
			continue                                   # loyal folk keep secrets
		var v := int(r.salience) * int(r.confidence)
		if int(ev.flags) & E.E_PLAYER_INVOLVED:
			v = v * 3 / 2                              # a stranger's doings are the best gossip
		if guard_listener and _is_crime_event(ev, s):
			v *= 4
		if v > bv or (v == bv and int(r.event) < int(best.get("event", 0))):
			bv = v
			best = r
	zzt = LoadTrace.zz(zzt, "people_sim.gd _tell_intent:453")
	if best.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "people_sim.gd _tell_intent:455")
	var extra_dist := 0
	zzt = LoadTrace.zz(zzt, "people_sim.gd _tell_intent:456")
	var dec := E.pole(t, &"deceitful")
	zzt = LoadTrace.zz(zzt, "people_sim.gd _tell_intent:457")
	if dec >= 30:
		var lie := R.Cursor.new(s.seed, sp, R.PPL_LIE, s.tick)
		var rate_pm := int(round(float(s.knob("people.deceit_rate", 1.0)) * 1000.0))
		extra_dist = lie.below(20 + dec) * rate_pm / 1000
	zzt = LoadTrace.zz(zzt, "people_sim.gd _tell_intent:461")
	return {"op": OP_TELL, "order": OP_TELL, "issuer": sp, "seq": int(best.event) & 0xFFFF, "target": listener,
		"event": int(best.event), "extra_dist": extra_dist, "salience": int(best.salience) * 3 / 4}


static func _apply_tell(s: Object, c: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var sp := int(c.issuer)
	zzt = LoadTrace.zz(zzt, "people_sim.gd _apply_tell:467")
	var li := int(c.target)
	zzt = LoadTrace.zz(zzt, "people_sim.gd _apply_tell:468")
	var r: Dictionary = s.info_row(sp, int(c.event))
	zzt = LoadTrace.zz(zzt, "people_sim.gd _apply_tell:469")
	if r.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "people_sim.gd _apply_tell:471")
	var conf := int(r.confidence) - RUMOUR_DECAY
	zzt = LoadTrace.zz(zzt, "people_sim.gd _apply_tell:472")
	if conf <= 0:
		return
	zzt = LoadTrace.zz(zzt, "people_sim.gd _apply_tell:474")
	var dist := int(r.distortion) + 6 + int(c.extra_dist)
	zzt = LoadTrace.zz(zzt, "people_sim.gd _apply_tell:475")
	if s.add_info(li, int(c.event), int(r.hops) + 1, conf, dist, sp, int(c.salience)):
		s.nudge_rel(li, sp, 4, 2)
		s.nudge_rel(sp, li, 4, 2)


# ------------------------------------------------------------------ guards

static func _guard_intent(s: Object, g: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (s.goals.get(g, {}) as Dictionary).is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "people_sim.gd _guard_intent:485")
	var best: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "people_sim.gd _guard_intent:486")
	for r: Dictionary in s.info_of(g):
		if int(r.confidence) < ARREST_CONFIDENCE:
			continue
		var ev: Dictionary = s.events.get(int(r.event), {})
		if not _is_crime_event(ev, s) or keeps_quiet(s, g, int(r.event)):
			continue
		if s.handled.has("%d:%d" % [g, int(r.event)]) or _warrant_holder(s, int(r.event)) != 0:
			continue                                   # one warrant per crime, however many guards heard of it
		var agent := _actor(ev, E.R_AGENT)
		if agent == 0 or agent == g or not (s.persons as Dictionary).has(agent):
			continue
		var af := int(s.persons[agent].flags)
		if (af & E.P_ALIVE) == 0 or (af & E.P_CAPTIVE):
			continue
		best = {"op": OP_GOAL, "order": OP_GOAL, "issuer": g, "seq": 0, "target": agent, "event": int(r.event)}
		break
	zzt = LoadTrace.zz(zzt, "people_sim.gd _guard_intent:502")
	return best


static func _apply_goal(s: Object, c: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var g := int(c.issuer)
	zzt = LoadTrace.zz(zzt, "people_sim.gd _apply_goal:507")
	s.goals[g] = {"goal": &"arrest", "target": int(c.target), "cause": int(c.event), "since": int(s.tick)}
	zzt = LoadTrace.zz(zzt, "people_sim.gd _apply_goal:508")
	s.handled["%d:%d" % [g, int(c.event)]] = true
	zzt = LoadTrace.zz(zzt, "people_sim.gd _apply_goal:509")
	var ev: Dictionary = s.events[int(c.event)]
	zzt = LoadTrace.zz(zzt, "people_sim.gd _apply_goal:510")
	ev.flags = int(ev.flags) | E.E_TRACED
	zzt = LoadTrace.zz(zzt, "people_sim.gd _apply_goal:511")
	s._touch("events", int(c.event))
	zzt = LoadTrace.zz(zzt, "people_sim.gd _apply_goal:512")
	s._touch("goals", g)


# ------------------------------------------------------------------ inbox: deeds

static func apply_deed(s: Object, d: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var kind := int(d.get("kind", 0))
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_deed:519")
	var kname: StringName = E.DEED_KINDS[kind] if kind >= 0 and kind < E.DEED_KINDS.size() else &"None"
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_deed:520")
	var agent := int(d.get("agent", 0))
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_deed:521")
	var targets: Array = d.get("targets", [])
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_deed:522")
	var witnesses: Array = d.get("witnesses", [])
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_deed:523")
	var place := int(d.get("place", 0))
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_deed:524")
	var mag := int(d.get("magnitude_fx", E.FX_ONE))
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_deed:525")
	var payload: Array = d.get("payload", [0, 0])
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_deed:526")
	var dflags := int(payload[1]) if payload.size() > 1 else 0
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_deed:527")
	if witnesses.size() >= 5:
		dflags |= E.DF_PUBLIC
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_deed:529")
	var actors: Array = []
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_deed:530")
	if agent != 0:
		actors.append([agent, E.R_AGENT])
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_deed:532")
	if targets.size() > 0 and int(targets[0]) != 0:
		actors.append([int(targets[0]), E.R_VICTIM if Judge.is_harmful(kname) else E.R_TARGET])
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_deed:534")
	if targets.size() > 1 and int(targets[1]) != 0:
		actors.append([int(targets[1]), E.R_TARGET])
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_deed:536")
	var trace := int(d.get("trace", 0))
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_deed:537")
	var eflags := E.E_DEED | (E.E_WITNESSED if witnesses.size() > 0 else E.E_SECRET)
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_deed:538")
	var cause := int(d.get("cause", 0))
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_deed:539")
	var ev_id: int = s.emit_event(&"Deed", actors, place, mag, StringName(d.get("subkind", "")), [cause, 0],
		[int(payload[0]) if payload.size() > 0 else 0, dflags], eflags, E.O_BUBBLE_DEED, kind)
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_deed:541")
	var ev: Dictionary = s.events[ev_id]
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_deed:542")
	var sal := clampi(170 + mag / 2048, 0, 255)
	# Memories (hops 0): agent, targets, witnesses.
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_deed:544")
	if agent != 0:
		s.add_info(agent, ev_id, 0, 255, 0, 0, sal)
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_deed:546")
	for tg in targets:
		if int(tg) != 0 and (dflags & E.DF_UNSEEN_BY_VICTIM) == 0:
			s.add_info(int(tg), ev_id, 0, 255, 0, 0, mini(sal + 40, 255))
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_deed:549")
	for w in witnesses:
		var wid := int(w)
		if wid != 0 and wid != agent and not (wid in targets):
			s.add_info(wid, ev_id, 0, 255 if trace >= 2 else 220, 0, 0, sal)
	# State consequences that belong to the sim.
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_deed:554")
	var coin := int(payload[0]) if payload.size() > 0 else 0
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_deed:555")
	var victim := int(targets[0]) if targets.size() > 0 else 0
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_deed:556")
	match kname:
		&"Theft", &"Pickpocket":
			_move_coin(s, victim, agent, coin)
		&"Gift", &"Bribe":
			_move_coin(s, agent, victim, coin)
		&"Defeat":
			_on_defeat(s, ev_id, agent, victim, d)
		&"Yield":
			_on_yield(s, ev_id, agent, victim)
	# A witness silenced (DialogueService): the crimes the coin or the threat was about. Coin is for good, fear for days.
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_deed:566")
	if s.persons.has(victim) and (kname == &"Threaten" or (kname == &"Bribe" and coin > 0)):
		var about: Array = d.get("silences", [])
		for q: Variant in about:
			s.silence(victim, int(q), 0 if kname == &"Bribe" else int(s.tick) + fear_days(s.persons[victim].traits) * 1440)
		if kname == &"Threaten" and not about.is_empty():
			s.silence(victim, ev_id, int(s.tick) + fear_days(s.persons[victim].traits) * 1440)   # nor of the threat itself
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_deed:572")
	if agent != 0 and s.is_player(agent) and Judge.is_crime(kname, StringName(d.get("subkind", ""))) and witnesses.size() > 0:
		s.persons[agent].infamy = int(s.persons[agent].infamy) + mag / 4
		s._touch("persons", agent)
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_deed:575")
	if agent != 0 and s.is_player(agent) and kname in [&"Rescue", &"Heal", &"Gift", &"Extinguish"] and witnesses.size() > 0:
		s.persons[agent].fame = int(s.persons[agent].fame) + mag / 4
		s._touch("persons", agent)
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_deed:578")
	ev.payload[1] = dflags


static func _move_coin(s: Object, from: int, to: int, coin: int) -> void:
	var zzt := Time.get_ticks_usec()
	if coin <= 0:
		return
	zzt = LoadTrace.zz(zzt, "people_sim.gd _move_coin:584")
	var amt := coin * E.FX_ONE
	zzt = LoadTrace.zz(zzt, "people_sim.gd _move_coin:585")
	if s.persons.has(from):
		s.persons[from].wealth = int(s.persons[from].wealth) - amt
		s._touch("persons", from)
	zzt = LoadTrace.zz(zzt, "people_sim.gd _move_coin:588")
	if s.persons.has(to):
		s.persons[to].wealth = int(s.persons[to].wealth) + amt
		s._touch("persons", to)


## The guard already holding an arrest goal for crime `ev_id`, or 0.
static func _warrant_holder(s: Object, ev_id: int) -> int:
	var zzt := Time.get_ticks_usec()
	var keys: Array = s.goals.keys()
	zzt = LoadTrace.zz(zzt, "people_sim.gd _warrant_holder:596")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "people_sim.gd _warrant_holder:597")
	for g: int in keys:
		var gl: Dictionary = s.goals[g]
		if StringName(gl.get("goal", "")) == &"arrest" and int(gl.get("cause", 0)) == ev_id:
			return g
	zzt = LoadTrace.zz(zzt, "people_sim.gd _warrant_holder:601")
	return 0


## A crime answered (a fine paid, an arrest made): every guard of the watch counts it as dealt with.
static func _close_warrant(s: Object, ev_id: int) -> void:
	var zzt := Time.get_ticks_usec()
	var ids: Array = s.persons.keys()
	zzt = LoadTrace.zz(zzt, "people_sim.gd _close_warrant:607")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "people_sim.gd _close_warrant:608")
	for g: int in ids:
		if not _is_guard(s, g):
			continue
		s.handled["%d:%d" % [g, ev_id]] = true
		var gl: Dictionary = s.goals.get(g, {})
		if StringName(gl.get("goal", "")) == &"arrest" and int(gl.get("cause", 0)) == ev_id:
			s.goals.erase(g)
			s._touch("goals", g)


## The guard holding an arrest goal on `who`, or 0.
static func _arrester_of(s: Object, who: int) -> int:
	var zzt := Time.get_ticks_usec()
	var keys: Array = s.goals.keys()
	zzt = LoadTrace.zz(zzt, "people_sim.gd _arrester_of:621")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "people_sim.gd _arrester_of:622")
	for g: int in keys:
		var gl: Dictionary = s.goals[g]
		if StringName(gl.get("goal", "")) == &"arrest" and int(gl.target) == who:
			return g
	zzt = LoadTrace.zz(zzt, "people_sim.gd _arrester_of:626")
	return 0


## Defeat (combat/defeat.json): the sim draws the outcome on TRV_Defeat; the outcome opens a Situation.
static func _on_defeat(s: Object, ev_id: int, victor: int, loser: int, d: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if loser == 0:
		return
	zzt = LoadTrace.zz(zzt, "people_sim.gd _on_defeat:633")
	var g := _arrester_of(s, loser)
	zzt = LoadTrace.zz(zzt, "people_sim.gd _on_defeat:634")
	if g != 0 and g == victor:
		_law_outcome(s, ev_id, g, loser, false)
		return
	zzt = LoadTrace.zz(zzt, "people_sim.gd _on_defeat:637")
	var g2 := _arrester_of(s, victor)
	zzt = LoadTrace.zz(zzt, "people_sim.gd _on_defeat:638")
	if g2 != 0 and g2 == loser:
		# Beating the watch: now an outlaw, and the goal stands.
		s.persons[victor].flags = int(s.persons[victor].flags) | E.P_OUTLAW
		s._touch("persons", victor)
		return
	zzt = LoadTrace.zz(zzt, "people_sim.gd _on_defeat:643")
	var vk := StringName(d.get("subkind", "brawl"))
	zzt = LoadTrace.zz(zzt, "people_sim.gd _on_defeat:644")
	_defeat_outcome(s, ev_id, victor, loser, vk)


static func _on_yield(s: Object, ev_id: int, who: int, to: int) -> void:
	var zzt := Time.get_ticks_usec()
	var g := _arrester_of(s, who)
	zzt = LoadTrace.zz(zzt, "people_sim.gd _on_yield:649")
	if g != 0 and g == to:
		_law_outcome(s, ev_id, g, who, true)


static func _law_outcome(s: Object, ev_id: int, guard: int, who: int, yielded: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var gl: Dictionary = s.goals[guard]
	zzt = LoadTrace.zz(zzt, "people_sim.gd _law_outcome:655")
	var cause := int(gl.cause)
	# The arrest answers the crime: the Defeat/Yield event's proximate cause is the crime (§9.2 "Why?").
	zzt = LoadTrace.zz(zzt, "people_sim.gd _law_outcome:657")
	var dev: Dictionary = s.events[ev_id]
	zzt = LoadTrace.zz(zzt, "people_sim.gd _law_outcome:658")
	if int(dev.causes[0]) == 0:
		dev.causes[0] = cause
		s._touch("events", ev_id)
	zzt = LoadTrace.zz(zzt, "people_sim.gd _law_outcome:661")
	var vk := &"law"
	zzt = LoadTrace.zz(zzt, "people_sim.gd _law_outcome:662")
	_defeat_outcome(s, ev_id, guard, who, vk, cause, yielded)
	zzt = LoadTrace.zz(zzt, "people_sim.gd _law_outcome:663")
	s.goals.erase(guard)
	zzt = LoadTrace.zz(zzt, "people_sim.gd _law_outcome:664")
	s._touch("goals", guard)
	zzt = LoadTrace.zz(zzt, "people_sim.gd _law_outcome:665")
	_close_warrant(s, cause)


static func _defeat_outcome(s: Object, ev_id: int, victor: int, loser: int, victor_kind: StringName, crime: int = 0, yielded: bool = false) -> void:
	var zzt := Time.get_ticks_usec()
	var data: Variant = D.data("combat/defeat.json")
	zzt = LoadTrace.zz(zzt, "people_sim.gd _defeat_outcome:670")
	var weights: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "people_sim.gd _defeat_outcome:671")
	if data is Dictionary:
		weights = (data as Dictionary).get("resolution", {}).get("outcome_weights", {}).get(String(victor_kind), {})
	zzt = LoadTrace.zz(zzt, "people_sim.gd _defeat_outcome:673")
	if weights.is_empty():
		weights = {"rescued": 1}
	zzt = LoadTrace.zz(zzt, "people_sim.gd _defeat_outcome:675")
	var names: Array = []
	zzt = LoadTrace.zz(zzt, "people_sim.gd _defeat_outcome:676")
	var w: Array = []
	zzt = LoadTrace.zz(zzt, "people_sim.gd _defeat_outcome:677")
	var vt: Array = s.persons[victor].traits if s.persons.has(victor) else [0, 0, 0, 0, 0, 0, 0, 0]
	zzt = LoadTrace.zz(zzt, "people_sim.gd _defeat_outcome:678")
	for k: String in ["robbed", "captured", "rescued", "debt", "none"]:
		if not weights.has(k) or typeof(weights[k]) != TYPE_FLOAT and typeof(weights[k]) != TYPE_INT:
			continue
		var x := int(round(float(weights[k]) * 100.0))
		if k == "robbed" and E.pole(vt, &"greedy") > 0:
			x = x * 3 / 2
		if k == "rescued" and E.pole(vt, &"kind") > 0:
			x *= 2
		if k == "robbed" and E.pole(vt, &"kind") > 0:
			x = x * 6 / 10
		if k == "captured" and E.pole(vt, &"cruel") > 0:
			x = x * 13 / 10
		if yielded and k == "robbed":
			x /= 2
		names.append(k)
		w.append(x)
	zzt = LoadTrace.zz(zzt, "people_sim.gd _defeat_outcome:694")
	var cur := R.Cursor.new(s.seed, loser, R.TRV_DEFEAT, s.tick)
	zzt = LoadTrace.zz(zzt, "people_sim.gd _defeat_outcome:695")
	var pick: String = names[cur.pick_weighted(w)] if names.size() > 0 else "rescued"
	zzt = LoadTrace.zz(zzt, "people_sim.gd _defeat_outcome:696")
	var jail := 0
	zzt = LoadTrace.zz(zzt, "people_sim.gd _defeat_outcome:697")
	for pid: int in s.places.keys():
		if StringName(s.places[pid].get("key", "")) == &"jail":
			jail = pid
	zzt = LoadTrace.zz(zzt, "people_sim.gd _defeat_outcome:700")
	var day := 1440
	zzt = LoadTrace.zz(zzt, "people_sim.gd _defeat_outcome:701")
	match pick:
		"captured":
			s.persons[loser].flags = int(s.persons[loser].flags) | E.P_CAPTIVE
			s.persons[loser].location = jail
			s._touch("persons", loser)
			var sub := &"jailed" if victor_kind == &"law" else &"captured"
			s.open_situation(&"missing_person", [], [loser], jail, 39322, int(s.tick) + 2 * day, 65536, [ev_id, crime], sub, 1)
		"debt":
			var creditor := victor
			var cev: Dictionary = s.events.get(crime, {})
			if not cev.is_empty() and _actor(cev, E.R_VICTIM) != 0:
				creditor = _actor(cev, E.R_VICTIM)
			s.open_situation(&"debt", [creditor], [loser], int(s.venue), 32768, int(s.tick) + 5 * day, 65536 * 3, [ev_id, crime], &"damages", 0)
		"robbed":
			_move_coin(s, loser, victor, maxi(int(s.persons[loser].wealth) / E.FX_ONE / 2, 0))
			s.open_situation(&"lost_item", [loser], [victor], int(s.venue), 26214, int(s.tick) + 7 * day, 65536, [ev_id, 0], &"robbed", 0)
		"rescued":
			s.open_situation(&"debt", [victor], [loser], int(s.venue), 19661, int(s.tick) + 10 * day, 65536, [ev_id, 0], &"rescued", 0)
			s.nudge_rel(loser, victor, 300, 20, E.B_LIFE_DEBT)
		_:
			pass


# ------------------------------------------------------------------ inbox: player commands (§20.2)

static func apply_command(s: Object, e: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var actor := int(e.actor_id)
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_command:728")
	var slot := int(e.slot)
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_command:729")
	if not s.persons.has(actor):
		return
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_command:731")
	if s.is_player(actor):
		# Validation: the slot owns the actor; client_seq must move forward (host-internal follow-ups use seq 0).
		var row: Dictionary = {}
		for r: Dictionary in s.slots:
			if int(r.slot) == slot:
				row = r
		if row.is_empty() or int(row.person) != actor:
			return
		var cs := int(e.client_seq)
		if cs > 0:
			if cs <= int(row.last_client_seq):
				return
			row.last_client_seq = cs
			s._touch("slots", slot)
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_command:745")
	var a: Dictionary = e.args
	zzt = LoadTrace.zz(zzt, "people_sim.gd apply_command:746")
	match StringName(e.op):
		&"learn_fact":
			var src := int(a.get("source", 0))
			var hops := 1
			var sr: Dictionary = s.info_row(src, int(a.event))
			if not sr.is_empty():
				hops = int(sr.hops) + 1
			s.add_info(actor, int(a.event), hops, int(a.get("confidence", 128)), int(a.get("distortion", 0)), src, 160)
		&"converse":
			var npc := int(a.get("npc", 0))
			s.nudge_rel(npc, actor, int(a.get("opinion", 0)), int(a.get("familiarity", 6)))
			s.nudge_rel(actor, npc, 0, int(a.get("familiarity", 6)))
		&"pay":
			var to := int(a.get("to", 0))
			var amount := int(a.get("amount", 0))
			if int(s.persons[actor].wealth) < amount * E.FX_ONE:
				return
			_move_coin(s, actor, to, amount)
			if String(a.get("reason", "")) == "fine":
				var g := _arrester_of(s, actor)
				if g == to:
					var cause := int(s.goals[g].cause)
					s.emit_event(&"Judgement", [[g, E.R_AGENT], [actor, E.R_TARGET]], int(s.venue), amount * E.FX_ONE, &"fine", [cause, 0], [amount, 0], 0, E.O_PLAYER_COMMAND)
					s.goals.erase(g)
					s._touch("goals", g)
					_close_warrant(s, cause)
		&"give_item":
			# A gift is a Deed (Direct attribution), witnessed by whoever the Bubble says saw it.
			apply_deed(s, {"kind": E.deed_kind(&"Gift"), "agent": actor, "targets": [int(a.get("to", 0))], "place": int(s.persons[actor].location),
				"magnitude_fx": E.FX_ONE / 2, "payload": [int(a.get("coin", 0)), 0], "witnesses": a.get("witnesses", []), "subkind": String(a.get("item", ""))})
		_:
			pass

extends SceneTree
## 29 December, the audit of the opening evening's people and law (playtest 3, B1 / D1 / D2). No scene: the people's
## stores, the opening and the bridge between the Flagon and the town.
##   PR1  a killing in self-defence before the watch is no crime: no outlaw, no arrest; PLANTED twin: the same killing
##        without the word for it is one
##   PR2  one warrant for a killing two guards saw; when its holder dies, the other takes it
##   PR3  every background, 50 worlds: the town's opening line names the one it is about
##   PR4  the same journeys carried into the Flagon: no step of the opening asks for somebody who is not there
##   PR5  a step whose person has died or gone lets go; an empty room asks for nobody
##   PR6  whoever he killed in the Flagon stays dead there, also after the town's people were saved and loaded
##   PR7  a killing in the Flagon rouses the watch at once wherever they are; a purse lifted there does not
##   PR8  the outlaw's mark has a way back: it stays while a charge is open or a guard holds a warrant, and goes with the
##        last one; an old journey's mark with nothing behind it goes on the next day; one banished keeps it
##   PR9  a brawl fills nobody's purse by itself: twelve beaten by him move no coin, jail nobody and owe him nothing; PLANTED: as
##        it was, they do; beaten himself he can still be robbed
##   PR10 the one struck cries out for themselves, the onlookers for them; whoever is dead cries nothing
##   PR11 no aside hangs on a cry (planted: it does); after a blow nobody about has a habit in his cry or talks of the day; PLANTED: with no blow they do
##   godot --headless --path game --script res://tests/playtest3/test_people_rules_r29.gd

const U := preload("res://people/tests/t_util.gd")
const E := preload("res://people/people_enums.gd")
const Seed := preload("res://people/inn_seed.gd")
const Barks := preload("res://dialogue/bark_director.gd")
const OpeningT := preload("res://people/opening.gd")
const DirectorT := preload("res://people/opening_director.gd")
const PEOPLE_STEPS := ["showcase_notable", "personal_tie", "boiling_situation"]


## Stands in for the grammar: writes down what was asked for, and whether a habit was allowed in it.
class Ear extends RefCounted:
	var asked: Array = []

	func has_symbol(_s: String) -> bool:
		return true

	func realise(symbol: String, _ctx: Dictionary, _seed: int, opts := {}) -> String:
		asked.append([symbol, bool(opts.get("quirk_tics", true))])
		return symbol


class FakeInn extends RefCounted:
	var store: Object
	var deed_log: Array = []


var u: Object


func _initialize() -> void:
	u = U.new("people_rules_r29")
	_self_defence()
	_warrant()
	_openings()
	_let_go()
	_dead_stay_dead()
	_way_back()
	_spoils()
	_cries()
	_no_habits()
	quit(u.finish())


func _town(seed: int) -> Object:
	return ValleyPeople.build(seed * 7919 + 0x7A11, 36196 * 1440 + 15 * 60)


func _guards(s: Object) -> Array:
	var ids: Array = s.persons.keys().filter(func(i: int) -> bool: return PeopleSim._is_guard(s, i))
	ids.sort()
	return ids


func _kill(s: Object, who: int, victim: int, wit: Array, flags: int) -> int:
	s.submit_deed({"kind": "Kill", "agent": who, "targets": [victim] if victim != 0 else [], "place": s.venue, "magnitude": 0.8,
		"payload": [0, flags], "witnesses": wit, "attribution": 0, "slot": 0, "trace": 2})
	s.advance_ticks(0)
	var ids: Array = s.events.keys()
	ids.sort()
	return int(ids.back())


func _self_defence() -> void:
	var got := {}
	for flags: int in [E.DF_SELF_DEFENCE, 0]:
		var s: Object = _town(1)
		var me: int = s.player_join(0, "Traveller", {"location": s.venue})
		_kill(s, me, 0, _guards(s).slice(0, 2), flags)
		got[flags] = {"outlaw": (int(s.persons[me].flags) & E.P_OUTLAW) != 0, "arrest": PeopleSim._arrester_of(s, me) != 0}
	u.check(not got[E.DF_SELF_DEFENCE].outlaw and not got[E.DF_SELF_DEFENCE].arrest, "PR1 self-defence before the watch is no crime", got[E.DF_SELF_DEFENCE])
	u.check(got[0].outlaw and got[0].arrest, "PR1 PLANTED: without the word for it the same killing is one", got[0])


func _warrant() -> void:
	var s: Object = _town(1)
	var me: int = s.player_join(0, "Traveller", {"location": s.venue})
	var g := _guards(s)
	var victim := int(s.person_by_key(&"wendel_marsh"))
	_kill(s, me, victim, g.slice(0, 2), 0)
	var holders := g.filter(func(i: int) -> bool: return int((s.goals.get(i, {}) as Dictionary).get("target", 0)) == me)
	u.check(g.size() >= 2 and holders.size() == 1, "PR2 one warrant for one killing", [g.size(), holders.size()])
	if holders.size() != 1:
		return
	s.persons[holders[0]].flags = int(s.persons[holders[0]].flags) & ~E.P_ALIVE
	for _h in 30:
		s.advance_to(s.tick + 60)
	var after := g.filter(func(i: int) -> bool: return i != holders[0] and int((s.goals.get(i, {}) as Dictionary).get("target", 0)) == me)
	u.check(after.size() == 1, "PR2 the holder dies: another of the watch takes the warrant", after.size())


func _openings() -> void:
	var nameless := {}
	var stuck := {}
	var here := {}
	var n := 0
	for seed in range(1, 51):
		for pid: String in ["sellsword", "hedge_witch", "pilgrim", "smuggler", "nobody", ""]:
			n += 1
			var tag := pid if pid != "" else "generated"
			var town: Object = _town(seed)
			var me: int = town.player_join(0, "Traveller", {"location": town.venue})
			var op := OpeningT.apply(town, me, "preset" if pid != "" else "generated", pid)
			var p := int((op.tie as Dictionary).partner)
			if p != 0 and not String(op.hook).contains(town.first_name(p)):
				nameless[tag] = "%s / %s" % [town.first_name(p), op.hook]
			var inn: Object = Seed.build(seed)
			var me2: int = inn.player_join(0, "Traveller", {"location": inn.venue})
			var op2 := OpeningT.apply(inn, me2, "preset" if pid != "" else "generated", pid, String((town.extra.get(p, {}) as Dictionary).get("key", "")))
			var p2 := int((op2.tie as Dictionary).partner)
			here[tag] = int(here.get(tag, 0)) + int(p2 != 0)
			if p2 != 0 and not String(op2.hook).contains(inn.first_name(p2)):
				nameless[tag + " (inn)"] = "%s / %s" % [inn.first_name(p2), op2.hook]
			var d := DirectorT.new(inn, seed)
			d.register_player(0, me2, op2)
			var why := _walk(d, inn, me2, p2)
			if why != "":
				stuck[tag] = why
	print("INFO the tie is somebody in the Flagon, of 50 worlds: ", here)
	u.check(nameless.is_empty(), "PR3 the opening line names who it is about (%d openings)" % n, nameless)
	u.check(stuck.is_empty(), "PR4 every step inside can be done by who is there", stuck)


## Does what each step asks, and says which one would not go away.
func _walk(d: Object, inn: Object, me: int, partner: int) -> String:
	for id: int in inn.people_at(inn.venue):
		if not inn.is_player(id):
			d.observe_tell(0, id, "hum")
	for _i in 6:
		var h: Dictionary = d.horizon_prompt_for(0)
		match String(h.pillar_id):
			"personal_tie":
				if partner == 0 or String(h.title).begins_with(" ") or String(h.title).contains("Someone"):
					return String(h.title)
				d.enrich_dialogue_response(0, me, {"npc": partner, "lines": [{"who": partner, "text": "Evening.", "kind": "greet"}], "menu": []})
			"boiling_situation":
				var harl := int(inn.person_by_key(&"harl"))
				d.enrich_dialogue_response(0, me, {"npc": harl, "lines": [{"who": harl, "text": "The caravan is late on the East Road.", "kind": "hook"}], "menu": []})
			"first_deed":
				return ""
	return String(d.horizon_prompt_for(0).pillar_id)


func _let_go() -> void:
	# The partner, Harl and Marta die before he has spoken to them.
	var inn: Object = Seed.build(1)
	var me: int = inn.player_join(0, "Traveller", {"location": inn.venue})
	var op := OpeningT.apply(inn, me, "preset", "pilgrim")
	var d := DirectorT.new(inn, 1)
	d.register_player(0, me, op)
	for id: int in inn.people_at(inn.venue):
		if not inn.is_player(id):
			d.observe_tell(0, id, "hum")
	u.check(String(d.horizon_prompt_for(0).pillar_id) == "personal_tie", "PR5 the living partner is asked for", d.horizon_prompt_for(0).title)
	for id: int in [int(op.tie.partner), int(inn.person_by_key(&"harl")), int(inn.person_by_key(&"marta"))]:
		inn.persons[id].flags = int(inn.persons[id].flags) & ~E.P_ALIVE
	var pillar := String(d.horizon_prompt_for(0).pillar_id)
	u.check(not (pillar in PEOPLE_STEPS), "PR5 the dead are not asked for", pillar)
	# Nobody in the room, and the arrival's half minute gone by.
	var e: Object = Seed.build(1)
	var me2: int = e.player_join(0, "Traveller", {"location": e.venue})
	var d2 := DirectorT.new(e, 1)
	d2.register_player(0, me2, OpeningT.apply(e, me2, "preset", "pilgrim", ""))
	for id: int in e.persons:
		if not e.is_player(id):
			e.persons[id].flags = int(e.persons[id].flags) & ~E.P_ALIVE
	d2.step_slot(0, 40.0)
	pillar = String(d2.horizon_prompt_for(0).pillar_id)
	u.check(not (pillar in PEOPLE_STEPS), "PR5 an empty room asks for nobody", pillar)


func _dead_stay_dead() -> void:
	var s := ValleySession.new()
	if not bool(s.boot({"seed": 1, "player_slots": [0]}).get("ok", false)):
		u.check(false, "PR6 the valley session boots")
		return
	var inn := FakeInn.new()
	inn.store = Seed.build(1)
	var me: int = inn.store.player_join(0, "Traveller", {"location": inn.store.venue})
	var seen := [int(inn.store.person_by_key(&"mags"))]
	var i := 0
	for row: Array in [["Theft", &"harl"], ["Kill", &"tobble"], ["Kill", &"wendel"]]:
		inn.deed_log.append({"kind_name": row[0], "agent": me, "slot": 0, "targets": [int(inn.store.person_by_key(row[1]))], "witnesses": seen, "payload": [0, 0], "magnitude": 1.0})
		var law := ValleyLaw.of(s)
		var out := InnDeedsBridge.apply_to_valley(s, 0, InnDeedsBridge.export_from_inn(inn, 0, me, i))
		i += 1
		var rec: Dictionary = (out.recorded as Array)[0]
		var cried := String(rec.get("hue_and_cry", "")) != ""
		u.check(cried == (row[0] == "Kill"), "PR7 %s in the Flagon: the watch is roused at once: %s" % [row[0], row[0] == "Kill"], [cried, law.bounty(0) if law.has_method(&"bounty") else "?"])
	var names := ["Tobble Brask", "Old Wendel Marsh"]
	var before: Array = JourneyPurse.capture(s, 0).get("town_gone", [])
	u.check(names.all(func(n: String) -> bool: return n in before), "PR6 their seats are empty when he comes in again", before)
	var kept := ValleyPeopleSave.capture_people(s.deeds)
	var err := ValleyPeopleSave.restore_people(s.deeds, RealmRng.parse_json_safe(ValleyPeopleSave.canonical(kept)).get("value", {}))
	var after: Array = JourneyPurse.capture(s, 0).get("town_gone", [])
	u.check(err == "" and not kept.is_empty() and names.all(func(n: String) -> bool: return n in after), "PR6 and after a save and a load", [err, after])


func _way_back() -> void:
	var s := ValleySession.new()
	if not bool(s.boot({"seed": 1, "player_slots": [0]}).get("ok", false)):
		u.check(false, "PR8 the valley session boots")
		return
	var law := ValleyLaw.of(s)
	var me: int = s.deeds.join_slot(0)
	var st: Object = s.deeds.ensure()
	var marked := func() -> bool: return (int(st.persons[me].flags) & E.P_OUTLAW) != 0
	var watch := _guards(st).slice(0, 2)
	var evs: Array = []
	for k: StringName in [&"wendel_marsh", &"vela_loom"]:
		evs.append(_kill(st, me, int(st.person_by_key(k)), watch, 0))
		law.post_bounty(0, int(evs.back()))
	var open := law.open_charges(0)
	u.check(marked.call() and open.size() == 2, "PR8 two killings before the watch: an outlaw with two charges", [marked.call(), open.size()])
	law.answer_charges(0, open.filter(func(c: Dictionary) -> bool: return int(c.ev) == int(evs[0])))
	u.check(marked.call(), "PR8 one of the two answered: an outlaw still")
	law.decay(0)
	law._st(0)["decay_day"] = law.today() - 1
	law.decay(0)
	u.check(marked.call() and law.open_charges(0).size() == 1, "PR8 a day later, a killing still to answer for: an outlaw still", law.open_charges(0))
	law.answer_charges(0, law.open_charges(0))
	u.check(not marked.call() and s.deeds.arrest_goal(0).is_empty(), "PR8 both answered: an outlaw no more", s.deeds.arrest_goal(0))
	# An old journey: the mark, and nothing behind it.
	law.decay(0)
	for banished: bool in [true, false]:
		st.persons[me].flags = int(st.persons[me].flags) | E.P_OUTLAW
		law.cc(0).trials.exiled_factions_by_slot[0] = ["crown_watch"] if banished else []
		law._st(0)["decay_day"] = law.today() - 1
		law.decay(0)
		u.check(marked.call() == banished, "PR8 the day after, %s: %s" % (["banished by the assize", "the mark stays"] if banished else ["nothing left to answer for", "the mark is gone"]))


## Twelve of the town beaten by the player (or he by each of them): {coin, bound, open}.
func _brawls(planted: bool, he_wins: bool) -> Dictionary:
	PeopleSim.planted_spoils = planted
	var s: Object = _town(1)
	var me: int = s.player_join(0, "Traveller", {"location": s.venue})
	s.persons[me].wealth = 1000 * E.FX_ONE
	var was: int = s.situations.size()
	var watch := _guards(s)
	var ids: Array = s.persons.keys().filter(func(i: int) -> bool: return i != me and not i in watch)
	ids.sort()
	for who: int in ids.slice(0, 12):
		s.persons[who].wealth = 400 * E.FX_ONE
		s.submit_deed({"kind": "Defeat", "agent": me if he_wins else who, "targets": [who if he_wins else me], "place": s.venue, "magnitude": 0.4,
			"payload": [0, 0], "witnesses": [], "attribution": 0, "slot": 0, "subkind": "brawl"})
		s.advance_ticks(0)
	PeopleSim.planted_spoils = false
	return {"coin": int(s.persons[me].wealth) / E.FX_ONE - 1000, "open": s.situations.size() - was,
		"bound": s.persons.values().filter(func(p: Dictionary) -> bool: return (int(p.flags) & E.P_CAPTIVE) != 0).size()}


func _spoils() -> void:
	var now := _brawls(false, true)
	u.check(now.coin == 0 and now.bound == 0 and now.open == 0, "PR9 twelve beaten by him: no coin, no captive, no debt by itself", now)
	var before := _brawls(true, true)
	u.check(before.coin > 0, "PR9 PLANTED: as it was, their purses came to him unasked", before)
	var lost := _brawls(false, false)
	u.check(lost.open > 0 or lost.coin < 0 or lost.bound > 0, "PR9 beaten himself, what becomes of him is drawn as before (robbed, held, helped up or in debt)", lost)


func _cries() -> void:
	var s: Object = _town(1)
	var me: int = s.player_join(0, "Traveller", {"location": s.venue})
	var ids: Array = s.persons.keys().filter(func(i: int) -> bool: return i != me)
	ids.sort()
	var got := {}
	for kind: String in ["Assault", "Kill"]:
		var b: Object = Barks.new(s)
		b.on_deed({"kind": kind, "agent": me, "targets": [ids[0]], "witnesses": [ids[0], ids[1]]})
		got[kind] = b._queue.map(func(q: Dictionary) -> Array: return [ids.find(int(q.speaker)), String(q.symbol)])
	u.check([0, "bark.combat.hurt"] in got.Assault and not [0, "bark.crime.assault"] in got.Assault
		and got.Assault.any(func(q: Array) -> bool: return int(q[0]) == 1), "PR10 the one struck cries for themselves, an onlooker for them", got.Assault)
	u.check(got.Kill.size() > 0 and got.Kill.all(func(q: Array) -> bool: return int(q[0]) == 1), "PR10 the dead cry nothing", got.Kill)
	# struck, and dead before his cry is out (QA AUDIT_13, H1: "Help! Fetch the watch!" from a dead man)
	var said := {}
	for plant: bool in [true, false]:
		var b2: Object = Barks.new(s)
		b2.planted_dead_cry = plant
		var was := int(s.persons[ids[0]].flags)
		b2.on_deed({"kind": "Assault", "agent": me, "targets": [ids[0]], "witnesses": [ids[0], ids[1]]})
		s.persons[ids[0]].flags = was & ~PeopleEnums.P_ALIVE
		b2.on_deed({"kind": "Assault", "agent": me, "targets": [ids[1]], "witnesses": [ids[0]]})
		for _i in 80:
			b2.update(0.25, [{"id": me, "pos": Vector3.ZERO}], {})
		s.persons[ids[0]].flags = was
		said[plant] = b2.log.filter(func(l: Dictionary) -> bool: return int(l["speaker"]) == ids[0]).size()
	u.check(int(said[false]) == 0 and int(said[true]) > 0, "PR10 nor what was on their lips when they fell; planted: heard", said)


func _no_habits() -> void:
	var s: Object = _town(1)
	var me: int = s.player_join(0, "Traveller", {"location": s.venue})
	var ids: Array = s.persons.keys().filter(func(i: int) -> bool: return i != me)
	ids.sort()
	var got := {}
	for blow: bool in [true, false]:
		var ear := Ear.new()
		var b: Object = Barks.new(s, ear)
		if blow:
			b.on_deed({"kind": "Assault", "agent": me, "targets": [ids[0]], "witnesses": [ids[0], ids[1]]})
		b._queue.append({"speaker": ids[2], "symbol": "bark.quirk", "priority": 55, "kind": "quirk", "due": 0.5, "hearer": me, "ttl": 12.0, "force": true})
		b._queue.append({"speaker": ids[3], "symbol": "bark.idle.any", "priority": 20, "kind": "idle", "due": 1.0, "hearer": me, "ttl": 12.0})
		b.say(ids[4], "bark.guard.patrol", 60, me)
		for _i in 150:
			b.update(0.1, [], {})
		got[blow] = ear.asked
	var after: Array = got[true]
	u.check(after.size() >= 3 and after.all(func(q: Array) -> bool: return not q[1] and not (q[0] in ["bark.quirk", "bark.idle.any"])),
		"PR11 after a blow no cry carries a habit and nobody talks of the day", after)
	var calm: Array = got[false]
	u.check(calm.any(func(q: Array) -> bool: return q[1]) and calm.any(func(q: Array) -> bool: return q[0] == "bark.quirk") and calm.any(func(q: Array) -> bool: return q[0] == "bark.idle.any"),
		"PR11 PLANTED: with no blow they have their habits and talk", calm)
	# no aside hangs on a cry either (QA, 30 December: "Help! Fetch the watch! And nobody's paid me for saying so.")
	var bare := {}
	for id: int in ids:
		s.persons[id].traits = [0, 0, -100, 100, 0, 0, 0, 0]
	for plant: bool in [false, true]:
		Barks.planted_tail = plant
		bare[plant] = {}
		for k in 300:
			var b2: Object = Barks.new(s)
			b2.t = float(k)
			b2.say(ids[0], "bark.crime.call_guard", 99, 0, "crime")
			b2.update(0.05, [], {})
			for l: Dictionary in b2.log:
				bare[plant][String(l["text"])] = true
	Barks.planted_tail = false
	u.check((bare[false] as Dictionary).size() in range(2, 12) and (bare[true] as Dictionary).size() > (bare[false] as Dictionary).size() * 2,
		"PR11 a greedy liar's cry for the watch is the cry alone; planted: asides hang on it", [bare[false].keys(), bare[true].size(), bare[true].keys().slice(0, 12)])

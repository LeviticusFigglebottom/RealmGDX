extends SceneTree
## Cloud Y part 2, VE: how a crime reaches the live villains and what an answer does (VillainEars over a VillainRoll
## cast from a real Chronicle: old_empire seed 13 has a tyrant, a usurper and an outlaw; seed 11 a cult), and the
## villains' own quarrels (VillainRoll.rival_of). No scene; the journey is test_villains_hear_journey.
##   VE1  a named theft reaches the outlaw and the tyrant, hours later and never at once; an honest slot holds nothing
##   VE2  how it was seen decides how fast it travels and whether it arrives at all; practice makes it likelier
##   VE3  one messenger at a time; the next only after a quiet; old word is dropped; silence is taken for an answer
##   VE4  every answer of every messenger: what it does to the villain, the slot and the world; words for all of it
##   VE5  the job: a second stall pays, the same stall does not count, no work is held against you
##   VE6  the cult comes only to the hunted; the usurper only for a fire; a member of the band is not warned
##   VE7  the town speaks of an answer from the next day, at most three times, the keeper first-hand
##   VE8  rivals: they bleed each other within bounds, one's fall feeds the other, incite spends what you know; a claimant
##        who takes the seat becomes its tyrant
##   VE9  save: through JSON, each slot its own; an old save without the ear loads and digests as before
##   VE10 planted faults
##   godot --headless --path game --script res://tests/wild/test_villain_ears.gd   (exit = failures)

const E := preload("res://world/wild/villains/villain_ears.gd")
const KEEPER := 0x0100000000000007          # a PersonStore id: over 2^53, so JSON must carry it whole
const KEEPER2 := 0x0100000000000009
const DAY := 1440

var checks := 0
var fails := 0
var seed_v := 13
var t0 := 0


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	if not ok:
		fails += 1
	var d := str(detail)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + d + "]") if d != "" else ""])


func _snap_at(base: Dictionary, d: int) -> Dictionary:
	var s := base.duplicate()
	s["day"] = d
	return s


func _roll(snap: Dictionary) -> VillainRoll:
	var r := VillainRoll.new()
	r.advance(snap)
	return r


func _theft(route := "named", at := -1, keeper := KEEPER, taken := 10) -> Dictionary:
	return {"kind": "Theft", "route": route, "ev": 0x0300000000000011, "keeper": keeper, "keeper_name": "Anna", "taken": taken, "tick": t0 if at < 0 else at}


## Steps the slot hour by hour from `from` until a messenger of `role` waits. The hour, or -1.
func _until(r: VillainRoll, s: int, role: String, from: int, ctx := {}, limit_h := 240) -> int:
	for h in limit_h:
		E.step(r, s, from + h * 60, ctx)
		var w: Dictionary = E.word(r, s)
		if not w.is_empty():
			if String(w["role"]) == role:
				return from + h * 60
			(E.ear(r, s))["word"] = {}
	return -1


## A roll with a messenger of `role` waiting for slot 0, and the hour he came.
func _met(snap: Dictionary, role: String, kind := "Theft", ctx := {}) -> Array:
	var r := _roll(snap)
	var f := _theft()
	f["kind"] = kind
	E.hear(r, 0, seed_v, f)
	var at := _until(r, 0, role, t0, ctx)
	return [r, at]


func _missing(key: String, parts: Array) -> Array:
	return parts.filter(func(p: String) -> bool: return VillainRoll.word("word.%s.%s" % [key, p]).begins_with("word."))


func _run() -> void:
	var s := ValleySession.new()
	var boot := s.boot({"preset": "old_empire", "seed": 13, "jump_in_year": 2, "player_slots": [0], "threads": 2})
	_gate("VE0", bool(boot.get("ok", false)), "a real Chronicle boots headless", boot.get("error", ""))
	if not bool(boot.get("ok", false)):
		s.release()
		quit(1)
		return
	var snap := ValleyVillains.snapshot(s)
	s.release()
	t0 = int(snap["day"]) * DAY + 10 * 60
	var r := _roll(snap)
	var ol := r.live_of("outlaw")
	var ty := r.live_of("tyrant")
	var us := r.live_of("usurper")

	# ---- VE1
	var clean := r.digest()
	for h in 24 * 20:
		E.step(r, 0, t0 + h * 60, {"hunted": true})
	_gate("VE1a", ol != "" and ty != "" and us != "" and not E.has_ear(r, 0) and r.digest() == clean, "twenty honest days: nobody comes and nothing is kept")
	var to := E.hear(r, 0, seed_v, _theft())
	var first := {}
	var came := -1
	for m in range(0, 24 * 60, 10):
		first = E.step(r, 0, t0 + m, {})
		if not first.is_empty():
			came = m
			break
	_gate("VE1b", ol in to and ty in to and not (us in to) and came >= 180 and came <= 12 * 60,
		"a named theft is for the outlaw and the tyrant, and the first word takes hours", "%s after %d min: %s" % [str(to), came, str(first)])
	_gate("VE1c", not E.has_ear(r, 1), "the other slot hears of nothing")

	# ---- VE2
	var got := {"named": 0, "hood": 0, "unseen": 0, "old hand": 0}
	var late := {"named": 0, "hood": 0, "unseen": 0}
	for k in 200:
		for route: String in ["named", "hood", "unseen"]:
			var q := VillainRoll.new()
			q.villains = r.villains.duplicate(true)
			q.order = r.order.duplicate()
			if ol in E.hear(q, 0, seed_v, _theft(route, t0 + k * 60)):
				got[route] += 1
				for h: Dictionary in E.ear(q, 0)["heard"]:
					if String(h["vid"]) == ol:
						late[route] += int(h["hear"]) - int(h["tick"])
		var o := VillainRoll.new()
		o.villains = r.villains.duplicate(true)
		o.order = r.order.duplicate()
		E.ear(o, 0)["unnamed"] = 3
		got["old hand"] += 1 if ol in E.hear(o, 0, seed_v, _theft("unseen", t0 + k * 60)) else 0
	_gate("VE2a", int(got.named) == 200 and int(got.hood) > 110 and int(got.hood) < 170 and int(got.unseen) > 45 and int(got.unseen) < 95 and int(got["old hand"]) > int(got.unseen) + 40,
		"of 200 thefts the outlaw hears all that are named, most under a hood, a third unseen, more from an old hand", got)
	var mean := func(k: String) -> float: return float(late[k]) / maxf(1.0, float(got[k]))
	_gate("VE2b", mean.call("named") < mean.call("hood") and mean.call("hood") < mean.call("unseen"), "and the less was seen, the slower it comes",
		"%.0f, %.0f, %.0f min" % [mean.call("named"), mean.call("hood"), mean.call("unseen")])
	_gate("VE2c", E.route_of({"kind": "Theft", "identified": true, "witnesses": []}) == "named" and E.route_of({"kind": "Theft", "identified": false, "witnesses": [4]}) == "hood"
		and E.route_of({"kind": "Arson", "identified": true, "witnesses": []}) == "unseen" and E.route_of({"kind": "Theft", "identified": false, "witnesses": []}) == "unseen",
		"how a deed was seen is read from its record")

	# ---- VE3
	var r3 := _roll(snap)
	E.hear(r3, 0, seed_v, _theft())
	var spans: Array = []
	var words := 0
	var had := false
	var lapses: Array = []
	for h in 24 * 14:
		var e3: Dictionary = E.step(r3, 0, t0 + h * 60, {})
		var on := not E.word(r3, 0).is_empty()
		if on and not had:
			words += 1
			spans.append(h)
		if String(e3.get("what", "")) == "lapsed":
			lapses.append(e3)
		had = on
	_gate("VE3a", words == 2 and int(spans[1]) - int(spans[0]) >= (E.WAIT_MIN + E.QUIET_MIN) / 60 and lapses.size() == 2,
		"two matters, one messenger at a time, a quiet between; then nothing more", "came at hours %s" % str(spans))
	_gate("VE3b", r3.grudge(0, ol) == 0.5 and float(r3.villains[ty]["support"]) > 0.0 and lapses.any(func(l: Dictionary) -> bool: return int(l["keeper"]) == KEEPER and int(l["fine"]) == 20),
		"silence is an answer: the outlaw takes it ill, and the keeper is fined")
	var r3c := _roll(snap)
	E.hear(r3c, 0, seed_v, _theft())
	E.ear(r3c, 0)["quiet_until"] = t0 + 6 * DAY
	for h in 24 * 9:
		E.step(r3c, 0, t0 + h * 60, {})
	_gate("VE3c", E.word(r3c, 0).is_empty() and (E.ear(r3c, 0)["heard"] as Array).is_empty(), "word that waited five days is dropped")

	# ---- VE4 every answer
	var lines_bad: Array = []
	var ctx := {"funds": 200, "wares": 2, "hunted": false}
	var pays := {}
	for row: Array in [["outlaw", "Theft"], ["tyrant", "Theft"], ["usurper", "Arson"]]:
		var role := String(row[0])
		var m := _met(snap, role, String(row[1]))
		_gate("VE4-" + role, int(m[1]) >= 0, "the %s sends somebody after a %s" % [role, String(row[1]).to_lower()])
		if int(m[1]) < 0:
			continue
		var ids: Array = E.choices(m[0], 0, ctx).map(func(c: Dictionary) -> String: return String(c["id"]))
		for id: String in ids:
			var q: VillainRoll = _met(snap, role, String(row[1]))[0]
			var vid := q.live_of(role)
			var before := {"f": float(q.villains[vid]["followers"]), "ev": q.evidence(0, vid), "sup": float(q.villains[ty]["support"]), "heat": float(q.villains[ol]["heat"])}
			q._grudge_add(0, vid, 2.0)
			var a: Dictionary = E.answer(q, 0, id, int(m[1]), ctx)
			var key := "%s.%s" % [role, id]
			pays[key] = int(a.get("pay", 0))
			var ok := bool(a["ok"]) and E.word(q, 0).is_empty() and int(E.ear(q, 0)["quiet_until"]) == int(m[1]) + E.QUIET_MIN
			match key:
				"outlaw.share":
					ok = ok and a["pay"] == -5 and q.grudge(0, vid) == 1.0 and not E.concerns(q, 0, vid, "Theft", int(m[1]) / DAY + 5) and E.concerns(q, 0, vid, "Theft", int(m[1]) / DAY + 11)
				"outlaw.sell":
					ok = ok and a["pay"] == 20 and bool(a["wares"]) and q.evidence(0, vid) == 1 and bool(q.act(0, vid, "expose")["ok"])
				"outlaw.job":
					ok = ok and not (E.ear(q, 0)["job"] as Dictionary).is_empty()
				"outlaw.refuse":
					ok = ok and q.grudge(0, vid) == 3.0 and q.hooks(0).any(func(h: Dictionary) -> bool: return String(h["ref"]) == vid and String(h["kind"]) == "highwaymen")
				"tyrant.pay":
					ok = ok and a["pay"] == -20 and int(a["keeper_opinion"]) > 0
				"tyrant.own_up":
					ok = ok and int((a["crime"] as Dictionary)["bounty"]) == 30 and int(a["keeper_opinion"]) > 0
				"tyrant.blame":
					ok = ok and float(q.villains[ol]["heat"]) == float(before.heat) + E.BLAME_HEAT and q.grudge(0, ol) == 2.0
				"tyrant.silent":
					ok = ok and int(a["keeper_fine"]) == 20 and float(q.villains[ty]["support"]) > float(before.sup)
				"usurper.retainer":
					ok = ok and a["pay"] == E.RETAINER_CP and q.joined(0, vid) and float(q.villains[ty]["support"]) > float(before.sup) and String(a["recruit"]) == vid
				"usurper.proof":
					ok = ok and q.evidence(0, vid) == 1
				"usurper.sell_out":
					ok = ok and bool(q.villains[vid]["exposed"]) and q.grudge(0, vid) == 4.0 and String(a["accuse"]) == vid
				"usurper.refuse":
					ok = ok and q.grudge(0, vid) == 2.0
				_:
					ok = false
			_gate("VE4-%s" % key, ok, "its consequence", "%s %s" % [str(a.get("why", "")), str(a.get("pay", ""))])
			var miss := _missing(String(a["key"]), ["text", "hint", "done"])
			if id != "job":
				miss += _missing(String(a["key"]), ["talk"])
			lines_bad += miss.map(func(p: String) -> String: return "%s.%s" % [key, p])
	var all_text := JSON.stringify(VillainRoll.words())
	_gate("VE4-words", lines_bad.is_empty() and not all_text.contains(String.chr(0x2014)), "every answer has its words, its consequence and what the town says of it", lines_bad)
	var poor: Array = E.choices(_met(snap, "tyrant")[0], 0, {"funds": 3, "wares": 0, "hunted": true})
	_gate("VE4-poor", poor.any(func(c: Dictionary) -> bool: return c["id"] == "pay" and not c["enabled"]) and not poor.any(func(c: Dictionary) -> bool: return c["id"] == "own_up"),
		"an empty purse cannot pay, and one the watch wants already has nothing to own up to")

	# ---- VE5 the job
	var m5 := _met(snap, "outlaw")
	var r5: VillainRoll = m5[0]
	E.answer(r5, 0, "job", int(m5[1]), ctx)
	E.hear(r5, 0, seed_v, _theft("named", int(m5[1]) + 60, KEEPER))
	var same_done := int((E.ear(r5, 0)["job"] as Dictionary)["done"])
	E.hear(r5, 0, seed_v, _theft("unseen", int(m5[1]) + 120, KEEPER2))
	E.ear(r5, 0)["heard"] = []
	var back := _until(r5, 0, "outlaw", int(m5[1]) + 120)
	var stage := String(E.word(r5, 0).get("stage", ""))
	var j5: Dictionary = E.answer(r5, 0, "join", back, ctx)
	_gate("VE5a", same_done < 0 and back > 0 and back - int(m5[1]) <= 8 * 60 and stage == "job_done" and int(j5.get("pay", 0)) == E.JOB_CP and r5.joined(0, ol),
		"the same stall does not count; another does: the runner is back with the pay within hours, and may bring you in", stage)
	var m5b := _met(snap, "outlaw")
	var r5b: VillainRoll = m5b[0]
	E.answer(r5b, 0, "job", int(m5b[1]), ctx)
	E.ear(r5b, 0)["heard"] = []
	for h in 24 * 6:
		E.step(r5b, 0, int(m5b[1]) + h * 60, {})
	_gate("VE5b", r5b.grudge(0, ol) == 1.0 and (E.ear(r5b, 0)["job"] as Dictionary).is_empty() and E.word(r5b, 0).is_empty(), "no work done: held against you, once", r5b.grudge(0, ol))

	# ---- VE6 whom it concerns
	var r6 := _roll(snap)
	r6.act(0, ol, "join")
	_gate("VE6a", not (ol in E.hear(r6, 0, seed_v, _theft())), "the band does not warn its own")
	var s2 := ValleySession.new()
	var boot2 := s2.boot({"preset": "old_empire", "seed": 11, "jump_in_year": 2, "player_slots": [0], "threads": 2})
	var snap2 := ValleyVillains.snapshot(s2) if bool(boot2.get("ok", false)) else {}
	s2.release()
	seed_v = 11
	t0 = int(snap2.get("day", 0)) * DAY + 10 * 60
	var rc := _roll(snap2)
	var cu := rc.live_of("cult")
	E.hear(rc, 0, seed_v, _theft())
	var calm := _until(rc, 0, "cult", t0, {"hunted": false})
	var mc := _met(snap2, "cult", "Theft", {"hunted": true})
	_gate("VE6b", cu != "" and calm < 0 and int(mc[1]) > 0, "the cult sends nobody to a thief no one is after, and somebody to one the watch wants")
	if int(mc[1]) > 0:
		for id: String in ["hood", "ask", "inform", "refuse"]:
			var q: VillainRoll = _met(snap2, "cult", "Theft", {"hunted": true})[0]
			var a: Dictionary = E.answer(q, 0, id, int(mc[1]), {"funds": 100, "hunted": true})
			var ok := bool(a["ok"]) and _missing(String(a["key"]), ["text", "hint", "done", "talk", "memory"]).is_empty()
			match id:
				"hood":
					var fav := _until(q, 0, "cult", int(mc[1]))
					var ga: Dictionary = E.answer(q, 0, "refuse", fav, {"funds": 0}) if fav > 0 else {}
					ok = ok and bool(a["hood"]) and fav == int(mc[1]) + E.FAVOUR_MIN and bool(ga.get("ok", false)) and q.grudge(0, cu) == 1.0
				"ask":
					ok = ok and q.evidence(0, cu) == 1
				"inform":
					ok = ok and bool(q.villains[cu]["exposed"])
			_gate("VE6-cult.%s" % id, ok, "its consequence")
	seed_v = 13
	t0 = int(snap["day"]) * DAY + 10 * 60

	# ---- VE7 what is said
	var m7 := _met(snap, "tyrant")
	var r7: VillainRoll = m7[0]
	E.answer(r7, 0, "pay", int(m7[1]), ctx)
	var d7 := int(m7[1]) / DAY
	var same_day: Dictionary = E.say(r7, 0, 5, d7)
	var said: Array = []
	for d in range(d7 + 1, d7 + 12):
		var a1: Dictionary = E.say(r7, 0, KEEPER if d == d7 + 1 else 5, d)
		var a2: Dictionary = E.say(r7, 0, 5, d)
		if not a1.is_empty():
			said.append(bool(a1["mine"]))
		if not a2.is_empty():
			said.append("twice a day")
	_gate("VE7", same_day.is_empty() and said == [true, false, false], "the town speaks of it from the next day, once a day and three times in all, the keeper first-hand", said)

	# ---- VE8 rivals
	_gate("VE8a", r.rival_of(ol) == ty and r.rival_of(us) == ty and r.rival_of(ty) in [ol, us] and rc.rival_of(cu) != "" and rc.rival_of(cu) != cu, "outlaw and usurper are at odds with the tyrant; the cult has its quarrel too")
	var r8 := _roll(snap)
	var clashes := 0
	var in_band := true
	for k in range(1, 401):
		var n8 := r8.log.size()
		r8.advance(_snap_at(snap, int(snap["day"]) + k))
		for e8: Dictionary in r8.log:
			clashes += 1 if String(e8["what"]) == "clash" and int(e8["day"]) == int(snap["day"]) + k else 0
		for v8: Dictionary in r8.villains.values():
			in_band = in_band and float(v8["followers"]) >= 0.0 and float(v8["followers"]) <= float(v8["cap"]) + 1e-6
		in_band = in_band and n8 >= 0
	_gate("VE8b", clashes >= 6 and clashes <= 60 and in_band and r8.active_ids().size() >= 2, "left alone 400 days they come to blows now and then, and it ends none of them", "%d clashes, %d live" % [clashes, r8.active_ids().size()])
	var r8c := _roll(snap)
	var no_ev: Dictionary = r8c.act(0, ol, "incite")
	r8c.add_evidence(0, ty)
	var f_ty := float(r8c.villains[ty]["followers"])
	var inc: Dictionary = r8c.act(0, ol, "incite")
	_gate("VE8c", String(no_ev["why"]) == "no_evidence" and bool(inc["ok"]) and float(r8c.villains[ty]["followers"]) < f_ty and r8c.evidence(0, ty) == 0 and r8c.grudge(0, ty) == 1.0,
		"one villain told where the other's men will be: the other loses men, and what you knew is spent")
	var f_ty2 := float(r8c.villains[ty]["followers"])
	r8c.act(0, ol, "slain")
	_gate("VE8d", float(r8c.villains[ty]["followers"]) == f_ty2 + VillainRoll.TAKE_IN, "a fallen band's stragglers go over to its rival")
	var seat := _snap_at(snap, int(snap["day"]) + 1)
	seat["realms"] = (snap["realms"] as Array).duplicate(true)
	for rl: Dictionary in seat["realms"]:
		if int(rl["id"]) == int(snap["realm"]):
			rl["leader"] = int(r8c.villains[us]["person"])
	var r8e := _roll(snap)
	r8e.advance(seat)
	_gate("VE8e", String(r8e.villains[ty]["state"]) == "fallen" and String(r8e.villains[us]["kind"]) == "tyrant" and r8e.fear_of(0) > 0.0, "a claimant who takes the seat falls out of the shadows: the old tyrant is gone and the new one is felt")

	# ---- VE9 save
	var m9 := _met(snap, "outlaw")
	var r9: VillainRoll = m9[0]
	E.hear(r9, 1, seed_v, _theft("hood"))
	E.hear(r9, 1, seed_v, _theft("named", t0 + 60, KEEPER2))
	var r9b := VillainRoll.new()
	for sl in [0, 1]:
		var fr: Dictionary = r9b.from_dict(sl, JSON.parse_string(JSON.stringify(r9.to_dict(sl))))      # the slots may come first
		_gate("VE9-slot%d" % sl, bool(fr["ok"]), "the slot loads", fr["error"])
	r9b.load_shared_dict(JSON.parse_string(JSON.stringify(r9.save_shared_dict())))
	_gate("VE9a", r9b.digest() == r9.digest() and int(E.word(r9b, 0)["keeper"]) == KEEPER and E.word(r9b, 1).is_empty(), "the messenger, his matter and every id come back whole, each slot its own")
	E.answer(r9, 0, "job", int(m9[1]) + 60, ctx)
	E.answer(r9b, 0, "job", int(m9[1]) + 60, ctx)
	for h in 24 * 5:
		for q: VillainRoll in [r9, r9b]:
			for sl in [0, 1]:
				E.step(q, sl, int(m9[1]) + 60 + h * 60, {})
	_gate("VE9b", r9b.digest() == r9.digest(), "and the loaded world goes on the same")
	var old := {"schema_version": 1, "grudge": {ol: 1.5}, "evidence": {ol: 1}, "joined": {}, "bounty": {}, "levy_day": -1000, "captive": ""}
	var ro := VillainRoll.new()
	ro.from_dict(0, old)
	_gate("VE9c", ro.grudge(0, ol) == 1.5 and not E.has_ear(ro, 0) and not ro.to_dict(0).has("ear") and E.word(ro, 0).is_empty(), "a save from before loads, and says nothing new")

	# ---- VE10 planted faults
	var m10 := _met(snap, "tyrant")
	var r10: VillainRoll = m10[0]
	var d10 := r10.digest()
	_gate("VE10a", not bool(E.answer(r10, 0, "share", int(m10[1]), ctx)["ok"]) and not bool(E.answer(r10, 0, "pay", int(m10[1]), {"funds": 1})["ok"]) and r10.digest() == d10,
		"planted: another messenger's answer, or one the purse cannot carry, is refused and changes nothing")
	var forged := r10.to_dict(0)
	var fe: Dictionary = (forged["ear"] as Dictionary).duplicate(true)
	(fe["word"] as Dictionary)["role"] = "dragon"
	(fe["heard"] as Array).append({"vid": "v1", "route": "gossip"})
	forged["ear"] = fe
	var rf := VillainRoll.new()
	_gate("VE10b", bool(rf.from_dict(0, forged)["ok"]) and E.word(rf, 0).is_empty(), "planted: a saved messenger of no known kind is left out, the rest of the slot loads")
	var rg := VillainRoll.new()
	rg.from_dict(0, r10.to_dict(0))
	rg.villains = {}
	rg.order.clear()
	E.step(rg, 0, int(m10[1]) + 60, {})
	_gate("VE10c", E.word(rg, 0).is_empty(), "planted: a messenger of a villain who is gone goes home")
	var instant := VillainRoll.new()
	instant.villains = r.villains.duplicate(true)
	instant.order = r.order.duplicate()
	E.hear(instant, 0, seed_v, _theft())
	var honest_now := E.step(instant, 0, t0, {}).is_empty()
	for h: Dictionary in E.ear(instant, 0)["heard"]:
		h["hear"] = t0
	_gate("VE10d", honest_now and not E.step(instant, 0, t0, {}).is_empty(), "planted: word that travels in no time is caught by the check that it takes hours")
	var gift := _theft()
	gift["kind"] = "Gift"
	_gate("VE10e", E.hear(VillainRoll.new(), 0, seed_v, gift).is_empty(), "a gift concerns nobody")
	print("VILLAIN EARS: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)

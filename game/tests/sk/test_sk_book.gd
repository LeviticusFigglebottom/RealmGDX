extends SceneTree
## Cloud SK: the SkillBook engine on the real data (no valley). Every perk in data is checked here.
##   BK1  data loads: six attributes, about twenty skills, every skill file found
##   BK2  learning by doing: a source raises its skill at the rate attribute and focus set
##   BK3  the learning limit: learning tapers near it and stops at it (planted fault: no XP past the limit)
##   BK4  focus and attribute raise the limit; points come from character levels and are spent once
##   BK5  a tier opens every tier_step levels; only an opened tier can be chosen; a choice is kept; unchoose frees it
##   BK6  every perk does what its data says: choosing it moves each of its keys off identity at its scope, within the
##        key's bounds; choosing the other side of its tier (the planted fault) leaves its own keys at identity
##   BK7  keys are bounded: stacking every perk keeps every key inside [min, max]
##   BK8  save and load: the slot comes back the same (hash), an unknown perk in a save is dropped
##   BK9  rule P8: npc_tree is a pure function (same input, same tree; two ids differ somewhere)
##   BK10 settings: skill_speed scales the rate, limit_scale the limit
##
## Run: godot --headless --path game --script res://tests/sk/test_sk_book.gd

var checks := 0
var fails := 0


func _initialize() -> void:
	_run()
	print("SK book: %d/%d checks passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _run() -> void:
	var b := SkillBook.new()
	var ok := b.load_data()
	_gate("BK1", ok and b.attributes.size() == 6 and b.skill_order.size() >= 18 and b.skill_order.size() <= 22,
		"six attributes over about twenty skills", "%d attrs %d skills: %s" % [b.attributes.size(), b.skill_order.size(), str(b.skill_order)])
	if b.skill_order.is_empty():
		return
	var sk := b.skill_order[0]
	var src := ""
	for sid: Variant in b.sources:
		if String((b.sources[sid] as Dictionary).get("skill", "")) == sk:
			src = String(sid)
			break

	# BK2
	b.register_slot(0)
	var r0 := b.rate(0, sk)
	var res := b.use(0, src, 5.0) if src != "" else b.practise(0, sk, 100.0)
	b.register_slot(1)
	b.seed_slot(1, {"attrs": {b.attribute_of(sk): 5}, "focus": {sk: 3}})
	var r1 := b.rate(1, sk)
	_gate("BK2", bool(res.get("ok", false)) and float(res["gained"]) > 0.0 and b.xp(0, sk) > 0.0 and r1 > r0 * 2.0,
		"a use raises the skill; attribute and focus speed it", "src=%s gained %.1f rate %.2f -> %.2f" % [src, float(res.get("gained", 0)), r0, r1])

	# BK3
	b.register_slot(2)
	var lim := b.limit(2, sk)
	b.seed_slot(2, {"levels": {sk: lim - 5}})
	var near := b.rate(2, sk)
	var far := b.rate(0, sk)
	b.practise(2, sk, 1e9)
	var at := b.level(2, sk)
	var more := b.practise(2, sk, 1e6)
	_gate("BK3", near < far and at == lim and float(more["gained"]) == 0.0 and bool(more["at_limit"]),
		"learning tapers near the limit and stops at it", "limit %d near %.2f far %.2f at %d more %.1f" % [lim, near, far, at, float(more["gained"])])

	# BK4
	b.register_slot(3)
	var l0 := b.limit(3, sk)
	var pts0 := b.free_points(3)
	var refused := b.add_focus(3, sk)
	b.practise(3, sk, 20000.0)
	var pts := b.free_points(3)
	var f := b.add_focus(3, sk)
	var a_ok := b.raise_attribute(3, b.attribute_of(sk)) if int(pts["attr"]) > 0 else {"ok": true}
	_gate("BK4", not bool(refused["ok"]) and int(pts0["focus"]) == 0 and b.char_level(3) > 1 and int(pts["focus"]) > 0 and bool(f["ok"])
		and bool(a_ok["ok"]) and b.limit(3, sk) > l0 and b.free_points(3)["focus"] == int(pts["focus"]) - 1,
		"character levels give points; focus and attribute raise the limit", "lvl %d pts %s limit %d -> %d" % [b.char_level(3), str(pts), l0, b.limit(3, sk)])

	# BK5
	b.register_slot(4)
	var step := b.tier_step()
	var locked := b.choose(4, sk, 1, "a")
	b.seed_slot(4, {"levels": {sk: step}})
	var pend := b.pending(4)
	var c1 := b.choose(4, sk, 1, "a")
	var c2 := b.choose(4, sk, 1, "b")
	var kept := b.chosen(4, sk, 1)
	var un := b.unchoose(4, sk, 1)
	var c3 := b.choose(4, sk, 1, "b")
	_gate("BK5", String(locked["reason"]) == "locked" and pend.size() == 1 and bool(c1["ok"]) and String(c2["reason"]) == "already_chosen"
		and kept == String(b.pair(sk, 1)[0]) and bool(un["ok"]) and bool(c3["ok"]) and b.chosen(4, sk, 1) == String(b.pair(sk, 1)[1]),
		"tiers open by level; a choice is kept until unpicked", "pend %d" % pend.size())

	# BK6
	var bad: Array[String] = []
	var n := 0
	for pid: Variant in b.perks:
		var p: Dictionary = b.perks[pid]
		var s := String(p["skill"])
		var t := int(p["tier"])
		var pr := b.pair(s, t)
		var other := String(pr[1]) if String(pr[0]) == String(pid) else String(pr[0])
		var good := SkillBook.new()
		good.load_data()
		good.register_slot(0)
		good.seed_slot(0, {"levels": {s: t * step}})
		good.choose(0, s, t, String(pid))
		var fault := SkillBook.new()
		fault.load_data()
		fault.register_slot(0)
		fault.seed_slot(0, {"levels": {s: t * step}})
		fault.choose(0, s, t, other)
		n += 1
		var other_keys := {}
		for e_v: Variant in (b.perks[other] as Dictionary).get("effects", []):
			other_keys["%s@%s" % [String(e_v["key"]), String(e_v.get("scope", "self"))]] = true
		for e_v: Variant in p.get("effects", []):
			var e: Dictionary = e_v
			var k := String(e["key"])
			var sc := String(e.get("scope", "self"))
			if is_equal_approx(good.fx(0, k, sc), good.key_identity(k)):
				bad.append("%s %s@%s stays at identity" % [pid, k, sc])
			if not other_keys.has("%s@%s" % [k, sc]) and not is_equal_approx(fault.fx(0, k, sc), fault.key_identity(k)):
				bad.append("%s %s@%s moves without the perk" % [pid, k, sc])
		var leg := String(p.get("legacy", ""))
		if leg != "" and (not good.legacy_allowed(0, leg) or fault.legacy_allowed(0, leg)):
			bad.append("%s legacy %s gate wrong" % [pid, leg])
	_gate("BK6", n > 0 and bad.is_empty(), "every perk moves its own keys; the other side (planted fault) does not",
		"%d perks; %s" % [n, str(bad.slice(0, 6))])

	# BK7
	var all := SkillBook.new()
	all.load_data()
	all.register_slot(0)
	var lv := {}
	for s: String in all.skill_order:
		lv[s] = all.level_cap()
	all.seed_slot(0, {"levels": lv})
	for s: String in all.skill_order:
		for t in range(1, all.tier_count() + 1):
			all.choose(0, s, t, "a")
	var out_of: Array[String] = []
	for k: Variant in all.effect_keys:
		var reg: Dictionary = all.effect_keys[k]
		for sc: Variant in reg.get("scopes", ["self"]):
			var v := all.fx(0, String(k), String(sc))
			if v < float(reg["min"]) - 0.0001 or v > float(reg["max"]) + 0.0001:
				out_of.append("%s=%f" % [k, v])
	_gate("BK7", out_of.is_empty(), "every key stays inside its bounds with every side-a perk stacked", str(out_of))

	# BK7b: what the book keeps of its answers is what it would work out now, after every way a choice changes
	var stale: Array[int] = []
	for plant: bool in [false, true]:
		var kb := SkillBook.new()
		kb.load_data()
		kb.seed_slot(0, {"levels": lv})
		var wrong := 0
		for step_n in 5:
			match step_n:
				1:
					for s: String in kb.skill_order:
						for t in range(1, kb.tier_count() + 1):
							kb.choose(0, s, t, "a")
				2:
					for s: String in kb.skill_order:
						kb.unchoose(0, s, 1)
						kb.choose(0, s, 1, "b")
				3:
					kb.from_dict(0, all.to_dict(0))
				4:
					kb.unchoose(0, kb.skill_order[0], 1)
			if plant and step_n > 0:
				kb._fx_kept[0][0] = (kb._slots[0]["chosen"] as Dictionary).hash()         # the fault: old answers held for new choices
			for k: Variant in kb.effect_keys:
				for sc: Variant in (kb.effect_keys[k] as Dictionary).get("scopes", ["self"]):
					wrong += int(not is_equal_approx(kb.fx(0, String(k), String(sc)), kb.fx_now(0, String(k), String(sc))))
		stale.append(wrong)
	var us := [0, 0]
	for _i in 200:
		var t0 := Time.get_ticks_usec()
		all.fx_now(0, "riding.saddle_fight")
		var t1 := Time.get_ticks_usec()
		all.fx(0, "riding.saddle_fight")
		us[0] += t1 - t0
		us[1] += Time.get_ticks_usec() - t1
	_gate("BK7b", stale[0] == 0 and stale[1] > 0, "an answer kept is the answer worked out, after choosing, unpicking and loading", "%d stale (planted: %d); %.1f us worked out, %.1f us kept" % [stale[0], stale[1], us[0] / 200.0, us[1] / 200.0])

	# BK8
	var h := b.slot_hash(4)
	var d := b.to_dict(4)
	(d["chosen"] as Dictionary)[sk] = {"1": "no_such_perk", "2": String(b.pair(sk, 1)[0])}
	var c := SkillBook.new()
	c.load_data()
	var r := c.from_dict(4, b.to_dict(4))
	var c2b := SkillBook.new()
	c2b.load_data()
	c2b.from_dict(4, d)
	_gate("BK8", bool(r["ok"]) and c.slot_hash(4) == h and c2b.chosen(4, sk, 1) == "" and c2b.chosen(4, sk, 2) == "",
		"save and load round-trip; a stranger perk in a save is dropped", "%s vs %s" % [h.substr(0, 12), c.slot_hash(4).substr(0, 12)])

	# BK9
	var t1 := b.npc_tree("warrior", 120, 7)
	var t2 := b.npc_tree("warrior", 120, 7)
	var t3 := b.npc_tree("warrior", 120, 8)
	_gate("BK9", str(t1) == str(t2) and str(t1) != str(t3) and (t1["perks"] as Array).size() > 0,
		"npc trees are pure and differ by person", "%d perks" % (t1["perks"] as Array).size())

	# BK10
	var q := SkillBook.new()
	q.load_data()
	q.register_slot(0)
	var base_rate := q.rate(0, sk)
	var base_lim := q.limit(0, sk)
	q.configure({"skill_speed": 2.0, "limit_scale": 1.2})
	_gate("BK10", is_equal_approx(q.rate(0, sk), base_rate * 2.0) and q.limit(0, sk) > base_lim, "settings scale rate and limit",
		"%.2f->%.2f %d->%d" % [base_rate, q.rate(0, sk), base_lim, q.limit(0, sk)])

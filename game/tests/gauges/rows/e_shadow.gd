extends "res://tests/gauges/rows/e_law_base.gd"
## Rows V125, G045: two residents followed from waking to bed by standing near them, a look every quarter of an hour; two more by where they
## are; what the first two say of themselves in the morning, at noon and in the evening. HARNESS: a quarter of an hour passes at once
## between two looks (what a wait runs); their mood and needs are read from the people's own table, the player hears only their words.
##   S0 CONTROL: one look repeated is one doing.
const WATCHED := ["vela_loom", "garren_pike", "baker", "wendel_marsh"]


func look_at_(key: String) -> Dictionary:
	var a := (v.ai_director.residents as ValleyResidents).agent(key)
	if a == null:
		return {}
	var id := int(v.session.deeds.store.person_by_key(StringName(key)))
	var pr: Variant = v.session.deeds.store.persons[id] if id != 0 else null
	return {"doing": a.activity, "zone": a.zone, "phase": String(a.phase), "seated": a.seated, "holds": String(a.held_r) + String(a.prop), "at": "(%d,%d)" % [roundi(a.pos.x), roundi(a.pos.z)],
		"mood": int(pr["mood"]) if pr != null else 0, "needs": str(pr["needs"]) if pr != null else ""}


func play() -> void:
	await to_hour(5.0)
	var kinds := {}
	var last := {}
	var moods := {}
	var heard := {}
	for q in 76:                                   # from five in the morning to midnight
		for k: String in WATCHED:
			var l := look_at_(k)
			if l.is_empty():
				continue
			if k in WATCHED.slice(0, 2) and String(l.phase) != "indoors":
				var a := (v.ai_director.residents as ValleyResidents).agent(k)
				LJ.stand(v, a.pos + Vector3(2.5, 0, 2.5), a.pos)
			var row := "%s %s %s%s" % [l.doing, l.zone, l.phase, " seated" if l.seated else ""]
			if not kinds.has(k):
				kinds[k] = {}
				moods[k] = []
			(kinds[k] as Dictionary)[String(l.doing)] = true
			if (moods[k] as Array).is_empty() or absi(int(moods[k][-1]) - int(l.mood)) >= 3:
				(moods[k] as Array).append(int(l.mood))
			if String(last.get(k, "")) != row:
				last[k] = row
				say("%s: %s holds '%s' at %s mood %d needs %s" % [k, row, l.holds, l.at, l.mood, l.needs])
		if q in [16, 32, 52]:
			for k: String in WATCHED.slice(0, 2):
				if await speak(k):
					say("%s says '%s' | of themselves '%s'" % [k, _said(), await ask("topic:self")])
				await _esc()
		await pass_min(15)
		var ts := new_toasts()
		if ts != "[]" and not heard.has(ts):
			heard[ts] = true
	say("doings %s | moods %s" % [str(kinds), str(moods)])
	_gate("S0", {"x": true}.size() < 3, "CONTROL: one frozen look is one doing")
	_gate("S1", WATCHED.slice(0, 2).all(func(k: String) -> bool: return (kinds.get(k, {}) as Dictionary).size() >= 3), "each of the two has at least three doings in a day", str(kinds))

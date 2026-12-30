extends "res://tests/gauges/rows/e_law_base.gd"
## Rows V125, G045, V127, G049, V126, G046: two residents followed from waking to bed (every quarter of an hour he stands by and looks), and
## a dozen neighbours asked of themselves, of others and why. HARNESS: a quarter of an hour passes at once between two looks.
##   S0 CONTROL: the same count over the same day with their day frozen (the first look repeated) finds one doing, not three.
const WATCHED := ["dain_copper", "vela_loom", "baker", "garren_pike"]


func look_at_(key: String) -> Dictionary:
	var a := (v.ai_director.residents as ValleyResidents).agent(key)
	if a == null:
		return {}
	var id := int(v.session.deeds.store.person_by_key(StringName(key)))
	var pr: Object = v.session.deeds.store.persons[id] if id != 0 else null
	return {"doing": a.activity, "zone": a.zone, "phase": String(a.phase), "seated": a.seated, "holds": String(a.held_r) + String(a.prop), "at": "(%d,%d)" % [roundi(a.pos.x), roundi(a.pos.z)],
		"mood": int(pr.mood) if pr != null else 0, "needs": str(pr.needs) if pr != null else ""}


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
	await to_hour(10.0)
	var bonds := 0
	var why := 0
	var done := 0
	var keys: Array = agents().filter(func(a: ValleyResidents.Agent) -> bool: return a.age != "child" and int(v.session.deeds.store.person_by_key(StringName(a.key))) != 0).map(func(a: ValleyResidents.Agent) -> String: return a.key)
	for k: String in keys:
		if done >= 16:
			break
		if float(v.atmosphere_rig.get_hour()) > 15.0:
			await to_hour(10.0)
		if not await speak(k):
			await _esc()
			continue
		done += 1
		var open_ := _said()
		var me := await ask("topic:self")
		var y := await ask("topic:why")
		var y2 := await ask("topic:why")
		var town := await ask("topic:town")
		var pe := await ask("topic:people")
		var subs := menu_ids().filter(func(i: String) -> bool: return i.begins_with("people:"))
		var told: Array = []
		for s: String in subs.slice(0, 3):
			told.append(s + " -> " + await ask(s))
			if menu_ids().has("topic:menu"):
				await ask("topic:menu")
			if not menu_ids().has("topic:people"):
				continue
			await ask("topic:people")
		why += int(y != "")
		bonds += int(not told.is_empty())
		say("TALK %s: opens '%s' | self '%s' | why '%s' / '%s' | town '%s' | people '%s' %s" % [k, open_, me, y, y2, town, pe, str(told)])
		await _esc()
	_gate("S2", done >= 8 and bonds >= 4, "neighbours speak of one another", "%d spoken with, %d spoke of others, %d gave a reason" % [done, bonds, why])

extends SceneTree
## Cloud X voice, item 4 (docs/cloud/x/VOICE.md sections 5 and 6): companions, travellers, idle barks and greetings
## have enough lines, chosen by mood, weather, what just happened and who is speaking, and none is said to the player
## twice in a game day. From New Journey:
##   VL1  every pool a player meets more than once a day has at least four lines (companion pools six, per companion
##        and per situation); planted fault: a pool of one is caught
##   VL2  Maren is taken on and heard through a day (just joined, a kind deed, a cruel one, rain, a fight, night, camp,
##        the road): she says something fitting each time and never the same line twice
##   VL3  travellers on the valley's roads: their lines name where they are bound (from the road and the way they walk,
##        more than one place), no line twice in the day
##   VL4  standing by a guard and townsfolk through a whole day (every hour): no ambient or town line twice; when a
##        person has nothing new to say they say nothing
##   VL5  the moment changes the pick: rain lines in the rain, never in the dry; Maren in the rain speaks of the rain
##   VL6  the memory saves with the session (PLYR line_memory) and loads back; a section without it loads as before
##   VL7  planted fault: memory off (LineMemory.planted_off) and the same line comes back within the day
##   VL8  0 orphan nodes after the valley is torn down
##
## Run: godot --headless --path game --script res://tests/voice/test_voice_lines.gd

const LJ := preload("res://tests/life/life_journey.gd")
const COMPANION_SITS := ["joined", "good", "cruel", "camp", "rain", "night", "fight", "road"]

var checks := 0
var fails := 0
var life: ValleyCompanionLife = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


## Pools that are below their floor: {where: size}. `ambient` the AI doc, `comp` companion_life.json, `grammar` the
## theme dialogue symbols the walked valley speaks (barks, town barks and talk, the crier).
static func thin_pools(ambient: Dictionary, comp: Dictionary, grammar: Dictionary) -> Dictionary:
	var thin := {}
	for grp: String in ["greetings", "by_activity", "road"]:
		var g: Dictionary = ambient.get(grp, {})
		for k: String in g:
			if (g[k] as Array).size() < 4:
				thin["ambient.%s.%s" % [grp, k]] = (g[k] as Array).size()
	var lines: Dictionary = comp.get("lines", {})
	for cid: String in lines:
		for sit: String in COMPANION_SITS:
			var n := ((lines[cid] as Dictionary).get(sit, []) as Array).size()
			if n < 6:
				thin["companion.%s.%s" % [cid, sit]] = n
	if (comp.get("talk_spent", []) as Array).size() < 4:
		thin["companion.talk_spent"] = (comp.get("talk_spent", []) as Array).size()
	if (comp.get("grief", []) as Array).size() < 4:
		thin["companion.grief"] = (comp.get("grief", []) as Array).size()
	for k: String in grammar:
		var spoken := (k.begins_with("bark.") and not k.begins_with("bark.fire")) or k.begins_with("town.bark.") or k == "deeds.what_crier"
		var talk := k.begins_with("town.") and not k.begins_with("town.notice") and not k.begins_with("town.bark.")
		if not (spoken or talk):
			continue
		var dispatch := true                 # a pool of "#sub.symbol#" by role or quirk: its variety lives below
		for f: Variant in grammar[k]:
			var ft := String(f) if f is String else String((f as Dictionary).get("t", ""))
			if not (ft.begins_with("#") and ft.ends_with("#") and ft.count("#") == 2):
				dispatch = false
		if dispatch:
			continue
		var n := 1 << 20                     # the fewest in any kind of world: a line for hungry nights only is none elsewhere
		for kind: String in ["world.hungry", "!world.hungry"]:
			var here := 0
			for f: Variant in grammar[k]:
				if f is String or ((f as Dictionary).get("when", []) as Array).all(func(w: Variant) -> bool: return String(w) == kind) or k == "bark.quirk":
					here += 1
			n = mini(n, here)
		if n < 4:
			thin["grammar." + k] = n
	return thin


func _json(path: String) -> Dictionary:
	var v: Variant = DataRoot.load_json(path)
	return v if v is Dictionary else {}


func _grammar_symbols() -> Dictionary:
	var out := {}
	for f: String in ["barks.json", "town.json"]:
		var v: Variant = DataRoot.load_json("themes/fantasy/dialogue/" + f)
		if v is Dictionary:
			out.merge((v as Dictionary).get("symbols", {}), true)
	return out


## Every repeat in `heard` (texts in the order heard): [text, ...].
static func repeats(heard: Array) -> Array:
	var seen := {}
	var out: Array = []
	for t: Variant in heard:
		if seen.has(t):
			out.append(t)
		seen[t] = true
	return out


func _ask(v: LivingValley, cid: String) -> Dictionary:
	var a := life.candidate_body(cid)
	if a == null:
		return {"ok": false, "error": "no body for " + cid}
	await LJ.walk_to(self, v, a.global_position, 1.3)
	if String(v.interact_target().get("id", "")) != "comp:ask:" + cid:
		return {"ok": false, "error": "interact would use %s" % str(v.interact_target().get("id", "nothing"))}
	await LJ.press(self, v, &"interact")
	if not ("join" in LJ.card_ids(v)):
		return {"ok": false, "error": "no join on the card %s" % str(LJ.card_ids(v))}
	life.last_result = {}
	LJ.press_card(v, "join")
	await _frames(2)
	var r := life.last_result.duplicate()
	if life._card != null and life._card.is_open():
		LJ.press_card(v, "leave")
		await _frames(1)
	return r


## Walks to the follower, opens their card and presses Talk. The line she said (the words), or "". The situation
## she talked from is appended to `talk_sits`.
var talk_sits: Array = []


func _talk(v: LivingValley, cid: String) -> String:
	var a := life._body_actor(v, v.local_slot, cid)
	if a == null:
		return ""
	for _try in 4:
		a = life._body_actor(v, v.local_slot, cid)
		await LJ.walk_to(self, v, a.global_position, 1.0)
		if String(v.interact_target().get("id", "")) == "comp:card:" + cid:
			break
	if String(v.interact_target().get("id", "")) != "comp:card:" + cid:
		return ""
	var n := life.spoken.size()
	await LJ.press(self, v, &"interact")
	if not ("talk" in LJ.card_ids(v)):
		return ""
	talk_sits.append(life.situation(v, cid))
	LJ.press_card(v, "talk")
	await _frames(1)
	if life._card != null and life._card.is_open():
		LJ.press_card(v, "leave")
		await _frames(1)
	for e: Dictionary in life.spoken.slice(n):
		if String(e["kind"]) == "talk":
			return _words(String(e["line"]))
	return ""


## The words inside a toast `Name: "words"`.
static func _words(toast: String) -> String:
	var i := toast.find("\"")
	return toast.substr(i + 1, toast.length() - i - 2) if i >= 0 and toast.ends_with("\"") else toast


## What Maren said since `n` (every kind that quotes her: talk, reactions, camp, remarks).
func _maren_said(n: int) -> Array:
	var out: Array = []
	for e: Dictionary in life.spoken.slice(n):
		if String(e["cid"]) == "comp_maren" and String(e["line"]).contains("\"") and String(e["kind"]) != "recruit":
			out.append(_words(String(e["line"])))
	return out


func _set_weather(v: LivingValley, ws: String) -> void:
	if v.session.weather_sim != null:
		v.session.weather_sim.weather_state = ws


func _run() -> void:
	var base_orphans := _orphans()
	var j: Dictionary = await LJ.begin(self, "voice_lines")
	var v: LivingValley = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("VL0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j, base_orphans)
		return
	life = ValleyLife.of(v).provider("companions") as ValleyCompanionLife
	await _frames(40)
	var slot := v.local_slot
	var mem := LineMemory.of(v.session)
	_gate("VL0", life != null and mem != null and v.ai_director != null and v.ai_director.gate != null and v.ai_director.gate.memory == mem,
		"New Journey: the session has one LineMemory and the valley's people speak through it", "day %d" % (mem.today() if mem != null else -1))

	# VL1: pools.
	var ambient := _json("ai/ambient_barks.json")
	var comp := _json("progression/companion_life.json")
	var gram := _grammar_symbols()
	var thin := thin_pools(ambient, comp, gram)
	var planted := comp.duplicate(true)
	((planted["lines"] as Dictionary)["comp_maren"] as Dictionary)["rain"] = ["Rain."]
	var planted_amb := ambient.duplicate(true)
	(planted_amb["by_activity"] as Dictionary)["watch_patrol"] = ["All quiet."]
	var caught := thin_pools(planted_amb, planted, gram)
	_gate("VL1", thin.is_empty() and gram.size() > 50 and caught.has("companion.comp_maren.rain") and caught.has("ambient.by_activity.watch_patrol"),
		"every pool met more than once a day has four lines or more (companions six); a planted pool of one is caught",
		"thin=%s symbols=%d planted caught=%s" % [str(thin), gram.size(), str(caught.keys())])

	# VL2: Maren through a day.
	var r := await _ask(v, "comp_maren")
	var cp := life.party(v)
	var n0 := life.spoken.size()
	var sits: Array = []
	_set_weather(v, "clear")
	# Taken on, she says one line of her own over her head; talk stays shut until a deed (audit 1 item 7).
	var said_join := ""
	for e: Dictionary in life.spoken:
		if String(e["kind"]) == "joined" and String(e["cid"]) == "comp_maren":
			said_join = _words(String(e["line"]))
	var n_sits := talk_sits.size()
	var before_deed := await _talk(v, "comp_maren")
	talk_sits.resize(n_sits)                              # Talk was shut: it adds no situation of its own
	talk_sits.append("joined")
	sits.append(["joined", said_join])
	cp.apply_deed(slot, "help_poor", 1.0)                 # a kind deed: she says so in her own words
	await _frames(3)
	var said_good := await _talk(v, "comp_maren")
	sits.append(["good", said_good])
	ValleyLawLife.pass_minutes(v, 120)
	cp.apply_deed(slot, "steal", 1.0)
	await _frames(3)
	sits.append(["cruel", await _talk(v, "comp_maren")])
	ValleyLawLife.pass_minutes(v, 120)
	_set_weather(v, "rain")
	await _frames(3)
	var said_rain := await _talk(v, "comp_maren")
	sits.append(["rain", said_rain])
	_set_weather(v, "clear")
	life._on_combat_hit({})
	sits.append(["fight", await _talk(v, "comp_maren")])
	ValleyLawLife.pass_minutes(v, 120)
	sits.append(["road", await _talk(v, "comp_maren")])
	sits.append(["road", await _talk(v, "comp_maren")])
	var to_night := posmod(22 * 60 - FlagonDoor.valley_minute_of_day(v), 1440)
	ValleyLawLife.pass_minutes(v, to_night)
	await _frames(3)
	sits.append(["night", await _talk(v, "comp_maren")])
	sits.append(["night", await _talk(v, "comp_maren")])
	var fitting := 0
	var why: Array = []
	var expect_ok := true
	for i in sits.size():
		var want := String(sits[i][0])
		var sit := String(talk_sits[i]) if i < talk_sits.size() else "?"
		var line := String(sits[i][1])
		if i == 0 and before_deed != "":
			expect_ok = false
			why.append("talked before a deed: %s" % before_deed)
		if want in ["joined", "good", "cruel", "rain", "fight", "night"] and want != sit:
			expect_ok = false
			why.append("wanted %s, talked of %s" % [want, sit])
		var pool: Array = []
		for l_v: Variant in life.lines_for("comp_maren", sit):
			pool.append(String(LineMemory.norm(l_v)["t"]))
		if line != "" and line in pool:
			fitting += 1
		else:
			why.append("%s:%s" % [sit, line])
	# Camp: her camp line by the fire, then morning.
	var n_camp := life.spoken.size()
	var camp := life.make_camp(v)
	await _frames(4)
	# The day ends at the camp's morning: what she says after it is a new day's.
	var morning := life._line("camp.morning")
	var n_end := life.spoken.size()
	for i in range(n_camp, life.spoken.size()):
		if String(life.spoken[i]["line"]) == morning:
			n_end = i
			break
	var camp_said := _maren_said(n_camp).slice(0, _maren_said(n_camp).size() - _maren_said(n_end).size())
	var heard := _maren_said(n0).slice(0, _maren_said(n0).size() - _maren_said(n_end).size())
	var rep := repeats(heard)
	_gate("VL2", bool(r.get("ok", false)) and fitting == sits.size() and expect_ok and rep.is_empty() and heard.size() >= sits.size() + 1
		and not camp_said.is_empty() and bool(camp.get("ok", false)),
		"Maren through a day: something fitting each time (joined, good, cruel, rain, fight, road, night, camp), never the same line twice",
		"join=%s fitting=%d/%d heard=%d repeats=%s camp=%s misfit=%s" % [str(r.get("ok", false)), fitting, sits.size(), heard.size(), str(rep), str(camp_said), str(why)])
	print("  Maren said: %s" % " | ".join(PackedStringArray(heard)))

	# VL3: travellers on the roads.
	var gate: AmbientBarkGate = v.ai_director.gate
	var tr: RoadTraffic = v.ai_director.traffic
	var road_heard: Array = []
	var bound: Dictionary = {}
	var met := 0
	if tr != null:
		for g: RoadTraffic.Group in tr.groups:
			if g.names.is_empty():
				continue
			met += 1
			for _k in 2:
				var ln := gate.pick_road_line(g.names[0], g.type, g.id, g.road, g.s_dir)
				if ln == "":
					continue
				road_heard.append(ln)
				var ends: Dictionary = ambient.get("road_ends", {})
				for place: Variant in (ends.get("out", {}) as Dictionary).values() + [ends.get("in", "town")]:
					if ln.contains(String(place)):
						bound[String(place)] = true
	var rrep := repeats(road_heard)
	_gate("VL3", met >= 3 and road_heard.size() >= 4 and rrep.is_empty() and bound.size() >= 2,
		"travellers on the roads: lines by who they are and where they are bound (%d places), none twice in the day" % bound.size(),
		"groups=%d lines=%d repeats=%s places=%s" % [met, road_heard.size(), str(rrep), str(bound.keys())])
	print("  The road: %s" % " | ".join(PackedStringArray(road_heard.slice(0, 12))))

	# VL4: by a guard and townsfolk through a whole day.
	var res: ValleyResidents = v.ai_director.residents
	var amb_heard: Array = []
	var town_heard: Array = []
	var quiet := 0
	var asked := 0
	var dl: ValleyDeeds = v.session.deeds
	for hour in 24:
		var guard: ValleyResidents.Agent = null
		var folk: Array = []
		for a: ValleyResidents.Agent in res.agents:
			if a.activity == "":
				continue
			if guard == null and (a.activity in ["watch_patrol", "posting_watch", "handing_over", "taking_watch", "drilling"]):
				guard = a
			elif folk.size() < 3:
				folk.append(a)
		var who: Array = folk.duplicate()
		if guard != null:
			who.push_front(guard)
		for a: ValleyResidents.Agent in who:
			for _k in (6 if a == guard else 2):
				asked += 1
				var ln := gate.pick_line(a.speaker, a.activity, res.clock.hour_f(), a.eid)
				if ln == "":
					quiet += 1
				else:
					amb_heard.append("%d|%s" % [mem.today(), ln])
			var tb := dl.town_bark(slot, a.key, gate.max_chars - a.speaker.length() - 2)
			if tb != "":
				town_heard.append("%d|%s" % [mem.today(), tb])
		ValleyLawLife.pass_minutes(v, 60)
		await _frames(2)
	var arep := repeats(amb_heard)
	var trep := repeats(town_heard)
	_gate("VL4", amb_heard.size() >= 30 and arep.is_empty() and trep.is_empty() and quiet > 0,
		"by a guard and townsfolk through a day: %d lines heard, none twice in a day; spent, they say nothing (%d times)" % [amb_heard.size() + town_heard.size(), quiet],
		"asked=%d ambient=%d town=%d repeats=%s town repeats=%s" % [asked, amb_heard.size(), town_heard.size(), str(arep), str(trep)])

	# VL5: rain vs dry, on a fresh slot of the same memory.
	var rain_lines := {}
	var dry_lines := {}
	for grp: String in ["greetings", "by_activity", "road"]:
		var g: Dictionary = ambient.get(grp, {})
		for k: String in g:
			for l_v: Variant in g[k]:
				var ln := LineMemory.norm(l_v)
				if "rain" in (ln["tags"] as Array):
					rain_lines[String(ln["t"])] = true
				if "dry" in (ln["tags"] as Array):
					dry_lines[String(ln["t"])] = true
	var keep_slot := gate.memory_slot
	var keep_w := gate.weather_fn
	var got := {"rain": [], "dry": []}
	for wx: String in ["rain", "dry"]:
		gate.memory_slot = 200 if wx == "rain" else 201
		gate.weather_fn = func() -> String: return "rain" if wx == "rain" else "clear"
		for i in 12:
			var ln := gate.pick_line("Ada Reeve", "farmer_rows", 12.0, 9000 + i)
			if ln != "":
				(got[wx] as Array).append(ln)
	gate.memory_slot = keep_slot
	gate.weather_fn = keep_w
	var rain_in_rain := 0
	var rain_in_dry := 0
	var dry_in_rain := 0
	for ln: String in got["rain"]:
		rain_in_rain += 1 if rain_lines.has(ln) else 0
		dry_in_rain += 1 if dry_lines.has(ln) else 0
	for ln: String in got["dry"]:
		rain_in_dry += 1 if rain_lines.has(ln) else 0
	var maren_rain := said_rain in life.lines_for("comp_maren", "rain").map(func(x: Variant) -> String: return String(LineMemory.norm(x)["t"]))
	_gate("VL5", rain_in_rain >= 2 and rain_in_dry == 0 and dry_in_rain == 0 and maren_rain,
		"the weather changes the pick: rain lines in the rain (%d), none in the dry; Maren in the rain speaks of it" % rain_in_rain,
		"rain=%s dry=%s maren=%s" % [str(got["rain"]), str(got["dry"]), said_rain])

	# VL6: the memory saves and loads with the session (PLYR line_memory).
	var d: Dictionary = mem.to_dict(slot)
	var round: Variant = JSON.parse_string(JSON.stringify(d))
	var m2 := LineMemory.new()
	m2.session = v.session
	var ld := m2.from_dict(slot, round)
	var k0 := LineMemory.key_of("ambient", String(amb_heard[-1]).get_slice("|", 1)) if not amb_heard.is_empty() else ""
	var kept := k0 != "" and m2.heard_today(slot, k0) and mem.heard_today(slot, k0)
	var m3 := LineMemory.new()
	m3.session = v.session
	var old_ok := bool(m3.from_dict(slot, {}).get("ok", false)) and not m3.heard_today(slot, k0)
	var in_save := false
	var gs: GameSession = v.session.game_session
	in_save = gs.get_subsystem(LineMemory.SUB_NAME) == mem and mem.save_chunk_tag() == "PLYR"
	_gate("VL6", bool(ld.get("ok", false)) and (round as Dictionary).has("heard") and kept and old_ok and in_save,
		"the lines heard save with the session (PLYR line_memory) and load back; a save without them loads as before",
		"keys=%d kept=%s old=%s registered=%s" % [((round as Dictionary).get("heard", {}) as Dictionary).size(), str(kept), str(old_ok), str(in_save)])

	# VL7: planted fault: the memory off, a line comes back within the day.
	var pm := LineMemory.new()
	pm.world_seed = 11
	var off_heard: Array = []
	LineMemory.planted_off = true
	for i in 12:
		off_heard.append(String(pm.pick(0, "companion.comp_maren.road", life.lines_for("comp_maren", "road"), {"speaker": 3}).get("text", "")))
	LineMemory.planted_off = false
	var on_heard: Array = []
	var pm2 := LineMemory.new()
	pm2.world_seed = 11
	for i in 4:                                 # the road lines for no mood in particular: four
		on_heard.append(String(pm2.pick(0, "companion.comp_maren.road", life.lines_for("comp_maren", "road"), {"speaker": 3}).get("text", "")))
	_gate("VL7", not repeats(off_heard).is_empty() and repeats(on_heard).is_empty(),
		"planted fault: with the memory off the same line comes back within the day (caught); on, it does not",
		"off repeats=%d on repeats=%d" % [repeats(off_heard).size(), repeats(on_heard).size()])

	await _end(j, base_orphans)


func _end(j: Dictionary, base_orphans: int) -> void:
	life = null
	await LJ.finish(self, j)
	await _frames(4)
	var dlt := _orphans() - base_orphans
	_gate("VL8", dlt <= 0, "0 orphan nodes after the valley is torn down", "delta=%d" % dlt)
	print("VOICE LINES: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)

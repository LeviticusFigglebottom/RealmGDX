extends SceneTree
## Cloud MQ, "the world draws him in", the lead's proof: a man with no rank lives thirty days in the town and never opens the
## board, the journal or a quest page. New Journey by its buttons, then keys only (story_play_lib.gd): the wait key, W, E, a
## card's buttons. Nothing is arranged: the quarrels are the Chronicle's and the council's own. He stands on the green at
## midday, looks who is there, goes nearer to two who quarrel, takes the first side offered in every other matter and only listens
## in the rest; whoever runs up to him he hears out; told of the hearing, he goes to the hall; in the evening he greets whoever
## is nearest. Counted: what he heard, what he could have joined, what came of it. A measure, not a gate of the CI:
##   godot --headless --path game --script res://tests/matters/play_thirty_days.gd -- way=war seed=11 days=30 [silent]

const SP := preload("res://tests/stories/story_play_lib.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var way := ""
var seed_v := 11
var days := 30
var silent := false
var p: Variant
var tally := {"barks": 0, "quarrels heard": 0, "could join": 0, "joined": 0, "worked": 0, "run up to": 0, "heard at the hall": 0, "told by others": 0, "named a week later": 0, "with him in it": 0, "great events begun": 0, "great events heard": 0, "sided in one": 0}
var told: Array = []
var voices := {}                 # day -> what came to him of itself that day, in order (quarrel, event, hearing, runner; a sign by the road, a day of his line's)


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("way="):
			way = a.trim_prefix("way=")
		elif a.begins_with("seed="):
			seed_v = int(a.trim_prefix("seed="))
		elif a.begins_with("days="):
			days = int(a.trim_prefix("days="))
		elif a == "silent":
			silent = true
	AudioServer.set_bus_mute(0, true)
	_play.call_deferred()


func _vm() -> ValleyMatters:
	return ValleyLife.of(p.v).provider(ValleyMatters.NAME) as ValleyMatters


func _note(s: String) -> void:
	told.append("day %d %s  %s" % [p.day(), p.clock_str(), s])
	print("T day %d %s  %s" % [p.day(), p.clock_str(), s])


## The wait key until the hour is `to` or later today (an hour, midday, dusk at a time).
func _wait_till(to: float) -> void:
	for _i in 14:
		var h := float(posmod(p.chron(), 1440)) / 60.0
		if h >= to - 0.2:
			return
		await p.close_all()
		await p.key(KEY_N)
		await p.frames(8)
		var want: Array = ["wait_hour"]
		for o: Dictionary in ValleyRest.wait_options(p.chron()):
			if String(o["id"]) != "wait_hour" and h + float(o["minutes"]) / 60.0 <= to + 0.2:
				want.push_front(String(o["id"]))
		if await p._press_rest(want) == "":
			return


## What he would press E for now: the prompt's words. Presses, reads the card, answers it. Returns what he read.
func _use(join: bool) -> String:
	await p.key(KEY_E)
	await p.frames(6)
	var ids: PackedStringArray = LJ.card_ids(p.v)
	var spec: Dictionary = p.card_spec()
	var read := String(spec.get("body", ""))
	if join:
		for id: String in ["side:a", "work:a"]:
			if id in LJ.card_ids(p.v) and await p.press_card(id):
				tally["joined" if id.begins_with("side") else "worked"] += 1
				_note("he: %s -> %s" % [id, String((p.card_spec() as Dictionary).get("body", "")).get_slice("\n", 0)])
	if "close" in ids:
		await p.press_card("close")
	await p.close_all()
	return read


## He looks about him for up to `sec` seconds of the day; goes to two who quarrel, and hears out who runs up to him.
func _stand_about(sec: float, join: bool) -> void:
	var s := 0.0
	Engine.time_scale = 4.0
	var joined_here := false
	while s < sec:
		await process_frame
		s += minf(0.25, root.get_process_delta_time())
		var pr: String = p.prompt()
		if pr.contains("Hear ") and pr.contains(" out"):
			Engine.time_scale = 1.0
			tally["run up to"] += 1
			_note("%s => %s" % [pr.trim_prefix("[@interact] "), await _use(false)])
			Engine.time_scale = 4.0
		var st := _vm().state()
		if String(st["phase"]) in ["talk", "linger"] and not joined_here:        # two people face each other and speak: anyone sees that
			var spot: Array = st["spot"]
			var mid := Vector3((spot[0].x + spot[1].x) * 0.5, 0.0, (spot[0].y + spot[1].y) * 0.5)
			if String(st["phase"]) == "talk":
				continue                                                          # he hears them to the end
			Engine.time_scale = 1.0
			await p.go(mid, 2.4)
			await p.frames(6)
			pr = p.prompt()
			joined_here = true
			if pr.contains("Put in a word") or pr.contains("Step up"):
				tally["could join"] += 1
				_note("%s => %s" % [pr.trim_prefix("[@interact] "), (await _use(join or bool(st["event"]))).left(220)])
			else:
				_note("two quarrel and the key says: '%s' (%.1f m off)" % [pr, p.pos().distance_to(mid)])
			return
	Engine.time_scale = 1.0


func _greet() -> void:
	var best := 30.0
	var at := Vector3.INF
	for a: ValleyResidents.Agent in p.v.ai_director.residents.agents:           # whom he sees out of doors (headless draws nobody)
		if a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] and a.age != "child" and not (a.key in _greeted.slice(-6)):
			if a.pos.distance_to(FlagonDoor.of(p.v).entry()["door"]) < 9.0:
				continue                                   # at the inn's tables: the way there leads through its door
			var d: float = a.pos.distance_to(p.pos())
			if d < best:
				best = d
				at = a.pos
				_next = a.key
	if at == Vector3.INF:
		return
	_greeted.append(_next)
	await p.go(at, 1.6)
	var a2: ValleyResidents.Agent = p.v.ai_director.residents.agent(_next)
	p.look_at(a2.pos)
	await p.frames(4)
	print("  . greets %s at %.1f m: '%s'" % [_next, p.pos().distance_to(a2.pos), p.prompt()])
	if p.prompt().contains("Talk") or p.prompt().contains("Hear"):
		await p.key(KEY_E)
		await p.frames(6)
		for l: Dictionary in ValleyTalk.of(p.v).last_response.get("lines", []) if ValleyTalk.of(p.v).is_open() else []:
			if String(l.get("kind", "")) == "matters":
				_note("%s says: %s" % [ValleyTalk.of(p.v).talking_key, l["text"]])      # whoever the key fell to, not whom he walked to
		await p.close_all()


var _greeted: Array = []
var _next := ""


func _play() -> void:
	p = SP.new(self, "days_%s_%d" % [way, seed_v])
	if not await p.boot(seed_v, way):
		print("FAIL no journey")
		quit(1)
		return
	TownMatters.planted_silent = silent
	var s: ValleySession = p.v.session
	var gate: AmbientBarkGate = p.v.ai_director.residents.gate
	var shown0 := gate.shown
	var first: int = p.day()
	var n_log := 0
	var matter_n := 0
	var said: Array = []
	while p.day() < first + days:
		var today: int = p.day()
		await _wait_till(12.0)
		var t := TownMatters.of(s)
		var join := t.count % 2 == 1
		var before := gate.log.size()
		await p.go(p.GREEN, 3.0)
		await p.idle(2.0)                                  # a look round: the day has only just come to the town
		await _stand_about(75.0 if (not t.ev.is_empty() and int(t.ev["heard"]) == 0) or (not t.cur.is_empty() and int(t.cur["heard"]) < TownMatters.rule("hear_times")) or not t.next_news(p.v.local_slot).is_empty() or silent and today % 3 == 0 else 8.0, join)
		print("  . day %d %s at %s, wall %d s; matter %s heard %s; pair %s cool %.0f %s" % [p.day(), p.clock_str(), p.pos().round(), Time.get_ticks_msec() / 1000, t.cur.get("id", "-"), t.cur.get("heard", "-"), _vm().state()["phase"], _vm()._cool, _vm().state()["why"]])
		for l: Dictionary in gate.log.slice(maxi(0, before)):
			if String(l["speaker"]) in ["Wendel", "Dain", "Edyth", "Orin", "Torwald", "Vela", "Maelis", "Marta", "Lyra", "Rowan", "Garren", "Tessa", "Odile", "Ser Aldric"]:
				said.append("%s: %s" % [l["speaker"], l["text"]])
		if not said.is_empty():
			_note("overheard: " + " / ".join(said))
			said.clear()
		if not t.cur.is_empty() and ValleyMatters._eve(t, ValleyCouncil.of(s)) and int(t.cur["heard"]) > 0:
			await _wait_till(18.0)
			var hall := (ValleyLife.of(p.v).provider("factions") as ValleyFactionHall).hall_pos(p.v)
			await p.go(Vector3(hall.x, 0.0, hall.z + 7.0), 2.5)
			await _stand_about(110.0, join)
		else:
			await _greet()
			await _wait_till(18.0)
			await _greet()
		var vl := _vm().log
		var came: Array = []
		for e: Dictionary in vl.slice(n_log):
			var strong := String({"heard": "quarrel", "event heard": "event", "hearing": "hearing", "news": "runner"}.get(String(e["what"]), ""))
			if strong != "":
				came.append(strong + ((":" + String(e["of"])) if e.has("of") else ""))
		for w: String in ["stories", "onward"]:
			if OneVoice.came(p.v, w):
				came.append(w)
		voices[today - first] = came
		for e: Dictionary in vl.slice(n_log):
			match String(e["what"]):
				"heard": tally["quarrels heard"] += 1
				"hearing": tally["heard at the hall"] += 1
				"folk": tally["told by others"] += 1
				"after":
					tally["named a week later"] += 1
					tally["with him in it"] += int(bool(e["yours"]))
					_note("a week later: %s" % str(e))
				"event": tally["great events begun"] += 1
				"event heard": tally["great events heard"] += 1
				"event side": tally["sided in one"] += 1
				"began", "ended": _note("(the town: %s)" % str(e))
		n_log = vl.size()
		matter_n = t.count
		await p.close_all()
		for _k in 4:                                       # the night
			if p.day() > today:
				break
			await p.key(KEY_N)
			await p.frames(8)
			await p._press_rest(["wait_dawn", "wait_dusk", "wait_hour"])
	tally["barks"] = gate.shown - shown0
	var t2 := TownMatters.of(p.v.session)
	print("DAYS %s seed %d%s: %d days, %d matters, %s; ended %s; errors %d; keys %s" % [way, seed_v, " SILENT" if silent else "", p.day() - first, t2.count, str(tally),
		str(t2.past.map(func(r: Dictionary) -> String: return "%s:%s%s" % [r["id"], r["won"], " (his)" if String((r["worked"] as Dictionary).get("0", (r["said"] as Dictionary).get("0", ""))) == String(r["won"]) else ""])), p.trap.count, str(p.keys_used)])
	print("DAYS seat %s; claimant %s; events %s; journal %s" % [t2.seat, ValleyMatters.claimant(p.v.session).get("who", "-"), t2.ev_days, p.v.session.quest_log.call(&"get_entries", p.v.local_slot).map(func(q: Dictionary) -> String: return "%s: %s" % [q["title"], q["status"]])])
	var by_n := {}
	for c: Array in voices.values():
		by_n[c.size()] = int(by_n.get(c.size(), 0)) + 1
	print("DAYS strong voices a day {how many: days} %s; %s" % [by_n, voices.keys().filter(func(k: int) -> bool: return not (voices[k] as Array).is_empty()).map(func(k: int) -> String: return "%d %s" % [k, "+".join(voices[k])])])
	for l: String in p.trap.lines:
		print("  trap ", l)
	await p.finish()
	quit(0)

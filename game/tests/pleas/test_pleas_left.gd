extends SceneTree
## Cloud MQ, G131: he reads the board on the first evening, takes nothing, and lives ten days by the keys (W, E, nights at the
## Flagon). Whoever he speaks with, or passes, tells him how the notices he left were ended, and by whom.
##   LF0  New Journey; the board read by E; nothing taken    LF1  nobody speaks of it on the first evening
##   LF2  a townsman says how a notice ended, truly by the quest's own state, at most one a day, and on the first day after its end that
##        he speaks with anybody who has not a great line to talk of (OneVoice: that comes first, this another day).
##        (It was "within two days". Three may end in one night, and one is told a day; so each day is looked at by itself.)
##   LF3  0 SCRIPT ERROR
##   godot --headless --path game --script res://tests/pleas/test_pleas_left.gd [-- planted]   (PLANTED: silence; LF2 must fail)

const SP := preload("res://tests/stories/story_play_lib.gd")

var _failed := 0
var _checks := 0
var p: Variant
var _greeted: Array = []
var _free: Dictionary = {}                 # the days somebody he spoke with had nothing else to tell


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(1200)])


func _vp() -> ValleyPleas:
	return ValleyLife.of(p.v).provider("pleas") as ValleyPleas


## Walks up to whoever is nearest out of doors and presses E: the lines said about a notice.
func _greet() -> Array:
	var res: ValleyResidents = p.v.ai_director.residents
	var out: Array = []
	for _try in 6:
		var best := 60.0
		var key := ""
		for a: ValleyResidents.Agent in res.agents:
			if a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] and a.age != "child" and a.activity != "stall_front" and not (a.key in _greeted.slice(-4)) \
					and a.pos.distance_to(FlagonDoor.of(p.v).entry()["door"]) > 8.0 and a.pos.distance_to(p.pos()) < best:
				best = a.pos.distance_to(p.pos())
				key = a.key
		if key == "":
			return out
		_greeted.append(key)
		await p.go(res.agent(key).pos, 1.6)
		p.look_at(res.agent(key).pos)
		await p.frames(4)
		if not p.prompt().contains("Talk"):
			print("  %s at %.1f m: the key says '%s'" % [key, res.agent(key).pos.distance_to(p.pos()), p.prompt()])
			continue
		await p.key(KEY_E)
		await p.frames(6)
		if ValleyTalk.of(p.v).is_open():
			var kinds: Array = ValleyTalk.of(p.v).last_response.get("lines", []).map(func(l: Dictionary) -> String: return String(l.get("kind", "")))
			print("  greets %s: %s" % [key, kinds])
			if not kinds.any(func(k: String) -> bool: return k == "stories"):
				_free[int(p.v.session.chronicle.call(&"get_tick")) / 1440] = true
			for l: Dictionary in ValleyTalk.of(p.v).last_response.get("lines", []):
				if String(l.get("kind", "")) == "pleas":
					out.append([key, l["text"]])
			await p.close_all()
			return out
		await p.close_all()
	return out


func _go() -> void:
	PleaBook.planted_silent = "planted" in OS.get_cmdline_user_args()
	p = SP.new(self, "pleasleft")
	var up: bool = await p.boot(11, "sandbox")
	var read: Array = []
	if up:
		await p.close_all()
		await p.go(ValleyDeeds.NOTICE_BOARD_POS, 2.0)
		await p.find_prompt(ValleyDeeds.NOTICE_BOARD_POS, "otice")
		await p.key(KEY_E)
		await p.frames(8)
		for ch: Dictionary in (p.card_spec() as Dictionary).get("choices", []):
			if String(ch["id"]).begins_with("accept:"):
				read.append([String(ch["id"]).trim_prefix("accept:"), ch["text"]])
		p.step("E at the board, nothing taken", str(read))
		await p.close_all()
	_ok("LF0", up and not read.is_empty(), "the board read", read)
	if not up:
		quit(1)
		return
	var first := await _greet()
	_ok("LF1", first.is_empty() and _vp().log.filter(func(e: Dictionary) -> bool: return e["what"] == "left").is_empty(), "nothing of it on the first evening", first)
	var heard: Array = []
	for _d in 10:
		await p.sleep_flagon("(the days go by)")
		await p.go(p.GREEN, 3.0)
		p.want_span = "noon"                             # at seven they sit at their breakfast, most of them within doors now
		for _h in 3:
			if posmod(p.chron(), 1440) < 560:
				await p.wait_key()
		p.want_span = ""
		heard.append_array(await _greet())
		await p.idle(2.0)
	var told: Array = _vp().log.filter(func(e: Dictionary) -> bool: return e["what"] == "left")
	for e: Dictionary in told:
		print("  day %d (%s, %s): %s" % [e["day"], e["by"], e["who"], e["text"]])
	var days := {}
	var bad: Array = []
	for e: Dictionary in told:
		if days.has(e["day"]):
			bad.append("two on day %d" % e["day"])
		days[e["day"]] = true
		for d: int in _free:
			if d > int(e["ended"]) and d < int(e["day"]) and not told.any(func(o: Dictionary) -> bool: return int(o["day"]) == d):
				bad.append("he was spoken with on day %d and not told: %s" % [d, str(e)])
		var q := ValleyPleas.quest(p.v.session, String(e["qid"]))
		if {"moot": "moot", "own": "moot", "failed": "failed"}[String(e["how"])] != String(q["state"]) or (String(e["how"]) == "moot" and not String(e["text"]).to_lower().contains(String(q["moot_cause"]).get_slice(" resolved", 0).to_lower())):
			bad.append("not so: %s, %s %s" % [e["text"], q["state"], q["moot_cause"]])
	_ok("LF2", bad.is_empty() and told.any(func(e: Dictionary) -> bool: return read.any(func(r: Array) -> bool: return r[0] == e["qid"])), "the end of what he left, from a townsman", [bad, heard, told.size()])
	_ok("LF3", p.trap.count == 0, "0 SCRIPT ERROR", p.trap.lines)
	await p.finish()
	print("PLEAS LEFT: %d/%d passed" % [_checks - _failed, _checks])
	quit(_failed)

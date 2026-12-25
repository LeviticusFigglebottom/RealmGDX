extends SceneTree
## Cloud Y, for QA (INBOX_Y 2026-12-22 18:05 ET, 4): plays days two to four (and more) of a journey in the valley by keys and
## card buttons, the threads of docs/cloud/y/ONWARD.md with a walk round the roads each day, and counts what he meets.
## Not a test, not in CI.
##
##   godot --headless --path game --script res://tests/wild/tools/onward_days.gd -- [days=3] [seed=11] [preset=old_empire]
##         [night=3] [roam=1] [pick=good|bad] [json=user://onward_days.json]
##
##   days   how many days after the first are played      night  this day's thread is walked after dark (0: none)
##   roam   1: a round of the roads each day              pick   good: the choice that asks more; bad: the easy or hard one
##
## Prints every card he reads and every choice, then a table by day: minutes of play, things met (threads' three meetings,
## encounters on the road, places found) an hour of play, notices on screen per ten minutes of play, and the longest time
## with nothing new. Play is the slot's own play clock (WildEncounterLog.play_s): the seconds out of doors, no sleep in it.

const QP := preload("res://tests/qa/qa_play_lib.gd")
const OP := preload("res://tests/wild/tools/onward_player.gd")

const ROUNDS := [
	[Vector3(-56, 0, 4), Vector3(-90, 0, 14), Vector3(-50, 0, 60), Vector3(-22, 0, 20)],
	[Vector3(60, 0, -5), Vector3(88, 0, -4), Vector3(70, 0, 30), Vector3(30, 0, 16)],
	[Vector3(4, 0, -60), Vector3(5, 0, -110), Vector3(-30, 0, -60), Vector3(-6, 0, -20)],
	[Vector3(6, 0, 60), Vector3(30, 0, 90), Vector3(10, 0, 40), Vector3(-6, 0, 4)],
]

var arg := {"days": "3", "seed": "11", "preset": "old_empire", "night": "3", "roam": "1", "pick": "good", "json": "user://onward_days.json"}
var p: Variant = null
var o: Variant = null
var rows: Array = []
var events: Array = []              # [play_s, what]


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for a: String in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			arg[kv[0]] = kv[1]
	_run.call_deferred()


func _play() -> float:
	return WildEncounterLog.of(p.v.session).play_s(p.v.local_slot)


func _note(what: String) -> void:
	events.append([_play(), what])


func _seen_counts() -> Dictionary:
	return {"found": (o.places().store(p.v).slot(p.v.local_slot)["discovered"] as Dictionary).size(),
		"road": int(WildEncounterLog.of(p.v.session).slot(p.v.local_slot)["seq"]), "toasts": p.toasts.size(), "own": o.on().toast_log.size()}


## Goes to `at` in steps, writing down what turns up on the way.
func _walk(at: Vector3) -> void:
	var c := _seen_counts()
	await p.go(at, 3.0, false)
	await o._clear_screen()
	var d := _seen_counts()
	for i in int(d["found"]) - int(c["found"]):
		_note("place")
	for i in int(d["road"]) - int(c["road"]):
		_note("road")


func _wants(node: Dictionary) -> Array:
	var ids: Array = []
	for c: Dictionary in node.get("choices", []):
		ids.append(String(c["id"]))
	if String(arg["pick"]) == "bad":
		ids.reverse()
	return ids


func _run() -> void:
	p = QP.new(self, "y_onward_days")
	if not await p.boot(true, String(arg["preset"]), int(arg["seed"])):
		quit(1)
		return
	o = OP.new(p)
	await p.go(Vector3(0, 0, -6), 2.0)
	for dn in range(2, 2 + int(arg["days"])):
		if not await o.sleep_to_next_day():
			print("DAY %d: no sleep to be had" % dn)
			break
		var t0 := _play()
		var c0 := _seen_counts()
		var e0 := events.size()
		print("=== DAY %d ===" % dn)
		await p.idle(1.5)
		var said: String = await o.town_talk(2)
		var h := {}
		if not o.on().teller(p.v).is_empty():
			var tid := String(o.on().teller(p.v)["id"])
			h = await o.hear(_wants(OnwardThreads.node_of(tid, o.st()["runs"][tid], true)))
			_note("teller")
		if int(arg["night"]) == dn:
			await o.wait_for_dusk()
			await p.go(Vector3(-20, 0, 0), 2.0)
			while not ValleyOnward.night(p.v) and WildEncounters.hour_of(p.v) >= 12.0:
				await p.idle(5.0)
		var res: Array = []
		for _k in 2:
			var l: Dictionary = o.live()
			if l.is_empty():
				break
			var m: Dictionary = await o.meet(_wants(OnwardThreads.node_of(String(l["id"]), l["run"], false)))
			res.append("%s %s: %s -> %s" % [String(m.get("id", "?")), p.clock_str(), String(m.get("choice", m.get("why", "?"))), String(m.get("after", "?"))])
			_note("thread")
			if not bool(m["ok"]) or String(m["after"]) != "open":
				break
		if int(arg["roam"]) != 0:
			for q: Vector3 in ROUNDS[(dn - 2) % ROUNDS.size()]:
				await _walk(q)
		var c1 := _seen_counts()
		var gap := 0.0
		var last := t0
		for i in range(e0, events.size()):
			gap = maxf(gap, float(events[i][0]) - last)
			last = float(events[i][0])
		gap = maxf(gap, _play() - last)
		var mins := maxf((_play() - t0) / 60.0, 0.01)
		var met := events.size() - e0
		rows.append({"day": dn, "play_min": snappedf(mins, 0.1), "met": met, "met_per_hour": snappedf(met / mins * 60.0, 0.1), "notices": int(c1["toasts"]) - int(c0["toasts"]), "own": int(c1["own"]) - int(c0["own"]),
			"notices_per_10": snappedf((int(c1["toasts"]) - int(c0["toasts"])) / mins * 10.0, 0.1), "longest_nothing_s": roundi(gap), "thread": res, "town": said.left(60), "teller": str(h)})
	print("=== COUNT seed %s pick %s ===" % [arg["seed"], arg["pick"]])
	for r: Dictionary in rows:
		print("day %d | play %.1f min | met %d (%.1f an hour) | notices %d, %d of them the threads' (%.1f per ten min) | longest nothing %d s | %s | town '%s' | teller %s" % [r["day"], r["play_min"], r["met"],
			r["met_per_hour"], r["notices"], r["own"], r["notices_per_10"], r["longest_nothing_s"], str(r["thread"]), r["town"], r["teller"]])
	print("threads: ", str((o.st()["runs"] as Dictionary).keys()), "  how ", str(p.how), "  SCRIPT ERRORS ", p.trap.count, " ", str(p.trap.lines.slice(0, 4)))
	var f := FileAccess.open(String(arg["json"]), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"arg": arg, "days": rows, "story": o.story}, "  "))
		f.close()
	await p.finish()
	quit(0)

extends "res://tests/life/test_sleep_frame.gd"
## Diagnosis, not to be merged: two lives of test_sleep_frame side by side, and what parts them. PAIR=ba|bb|aa, SLOW=0,40 (ms a frame lost in each).

class Drag extends Node:
	var ms := 0
	func _process(_d: float) -> void:
		OS.delay_msec(ms)

var _got: Array = []

func world_state() -> Dictionary:
	var out := super()
	var ch: Object = v.session.chronicle
	var evs := PackedStringArray()
	for e: Dictionary in ch.call(&"events_since", 0, 0.0, false):
		evs.append(str(e))
	var texts := {"line": String(ch.call(&"hash_line")), "people": JSON.stringify(bytes_to_var(v.session.deeds.store.snapshot()), "", true)}
	_got.append({"state": out, "events": evs, "texts": texts, "minute": ValleyOrientation.visible_minute(v)})
	return out

func save_sections() -> Dictionary:
	var out := await super()
	var t: Dictionary = _got.back()["texts"]
	for c: Dictionary in v.session.game_session._collect_game_plan():
		for s: Array in (c.get("slots", []) as Array) + (c.get("tags", []) as Array):
			if s[1] is Dictionary:
				for k: Variant in s[1]:
					t["%s/%s/%s" % [c["tag"], s[0], k]] = JSON.stringify(s[1][k], "", true)
	return out

func _run() -> void:
	var pair := OS.get_environment("PAIR")
	var slow := OS.get_environment("SLOW").split(",")
	var runs: Array = []
	for r in 2:
		_got = []
		var j: Dictionary = await _begin("sleep_diag_%d" % r, pair[r] == "a")
		var d := Drag.new()
		d.ms = int(slow[r])
		d.process_mode = Node.PROCESS_MODE_ALWAYS
		root.add_child(d)
		await _live([], [])
		d.queue_free()
		runs.append(_got)
		await LJ.finish(self, j)
		await _frames(10)
	for i in 4:
		var a: Dictionary = runs[0][i]
		var b: Dictionary = runs[1][i]
		print("SLEEPDIAG state %d: %s / %s  %s" % [i, a["state"], b["state"], "SAME" if a["state"] == b["state"] else "OTHER"])
		for side: Array in [["first", a, b], ["second", b, a]]:
			for e: String in side[1]["events"]:
				if not (side[2]["events"] as PackedStringArray).has(e):
					print("SLEEPDIAG   event only in the %s: %s" % [side[0], e.left(400)])
		for k: String in a["texts"]:
			var x := String(a["texts"][k])
			var y := String(b["texts"].get(k, ""))
			if x != y and not REAL_TIME.any(func(e: String) -> bool: return k.ends_with(e)) and not DF.REAL_TIME.any(func(e: String) -> bool: return k.ends_with(e)):
				var n := 0
				while n < mini(x.length(), y.length()) and x[n] == y[n]:
					n += 1
				print("SLEEPDIAG   %s parts at %d:\nSLEEPDIAG     %s\nSLEEPDIAG     %s" % [k, n, x.substr(maxi(0, n - 200), 520), y.substr(maxi(0, n - 200), 520)])
	quit(0)

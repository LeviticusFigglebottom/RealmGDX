extends "res://tests/wild/test_place_moments_stage.gd"
## Cloud Y: what somebody who has been told nothing is told: for each kind the words on the place's card, the words at the first things the key
## does something at, and what comes when it is pressed there. For reading, not a test.
## Args: kinds=<a,b> (default all), tales=<0> (default the first)
## Run: godot --headless --path game --script res://tests/wild/tools/moment_first_words.gd -- kinds=tor


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_stage()
	for kind: String in (Array(String(args["kinds"]).split(",")) if args.has("kinds") else PlaceMoments.kinds()):
		for ts: String in String(args.get("tales", "0")).split(","):
			var m := await _set_up(kind, int(ts), 101)
			if m == null:
				print("FIRST %s: nothing" % kind)
				continue
			var how: GDScript = load("res://tests/wild/moments/%s.gd" % kind)
			await to_hour(p, float(how.get_script_constant_map().get("HOUR", 10.0)))
			await p.frames(20)
			print("\nFIRST %s %s\n  card: %s" % [kind, ts, PlaceMoments.card_line(kind, {PlaceMoments.TALE: int(ts)})])
			var ss := m.spots()
			for s: Dictionary in ss:
				print("  at: %s" % s["text"])
			if ss.is_empty():
				continue
			pl.moments.said.clear()
			await do(p, m, String(ss[0]["key"]))
			for l: String in pl.moments.said:
				print("  said: %s" % l)
			if not pl.card.is_empty():
				print("  opens: %s" % card_words(p))
				for c: Dictionary in pl.card.get("choices", []):
					print("    row: %s" % c["text"])
	pl.moments.clear()
	lv.queue_free()
	await process_frame
	quit(0)

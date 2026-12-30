extends "res://tests/gauges/depth_choices.gd"
## Gauge: does a load give back the whole start? One save; it is loaded, a week passes with nobody doing anything; it is loaded
## again and the same week passes. What the second week has otherwise has come over from the week he left.
##   godot --headless --fixed-fps 60 --path game --script res://tests/gauges/gauge_load_twice.gd -- out=FILE anew=1 [days=7] [tour=1] [rich=1] [before=2] [picture=1]
## anew=1: the game's own quick load (F9). anew=0: the depth gauge's short restore. Exit 1 when the weeks differ.

const NOT_THE_WORLD := "client_seq|/seq$|next_\\w*seq|checksum|state_hash|_ms(/|$)|/clock/|pos_mm|/yaw|/barks/|store/rev$|store/_dirty|_log/|autosave|CHRON/hash|walked_mm|/tick$|notice_feed|map_knowledge|\\$i64|store/_(arrival|serial|tag_index)"


func _run() -> void:
	t_start = Time.get_ticks_msec()
	await boot()
	if String(opt.get("rich", "0")) == "1":
		v.session.surfaces.credit_coin(0, int(opt.purse) - v.session.surfaces.coin_of(0))
		v.session.purse.reconcile(0)
	if String(opt.get("tour", "0")) == "1":           # he has been everywhere in town before he saves, as the depth gauge has
		await p.survey()
	await p.frames(30)
	base_path = save_as("load_twice")
	base_hamlet = int(v._hamlet_idx)
	base_tick = p.tick()
	for _i in int(opt.get("before", "0")):            # loads with nothing lived between them
		await restore(base_path, String(opt.get("anew", "1")) == "1")
		if String(opt.get("picture", "0")) == "1":     # every part of the save is written out, as a quick save does it
			snap()
	var first := {}
	var other := {}
	for i in 2:
		await restore(base_path, String(opt.get("anew", "1")) == "1")
		await run_on(int(opt.days))
		if p.tick() < base_tick + int(opt.days) * 1440:
			print("LOAD TWICE: no answer, the days did not pass (%d minutes)" % (p.tick() - base_tick))
			quit(2)
			return
		if i == 0:
			first = snap()
		else:
			other = diff(first, snap())
		stage("a week")
	var re := RegEx.create_from_string(NOT_THE_WORLD)
	var left := {}
	for k: String in other:
		if re.search(k) == null:
			left[k] = other[k]
	var f := FileAccess.open(String(opt.out), FileAccess.WRITE)
	f.store_string(JSON.stringify(left, "", true))
	f.close()
	print("LOAD TWICE anew=%s: %d rows, %d differ, %d of them the world's" % [opt.get("anew", "1"), first.size(), other.size(), left.size()])
	quit(1 if left.size() > 0 else 0)

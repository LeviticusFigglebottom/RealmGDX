extends SceneTree
## Gauge: the walked town is the same twice (tools/gauges/same_history.py --valley runs it, one process a way).
## Ten days of Belorgard (ValleySession, the live clock, the people, the market) with the soak's scripted player, and
## one line a day: the day and a hash for every registered part of the save. Two files that differ name the first day
## and the parts by themselves.
##   godot --headless --path game --script res://tests/gauges/gauge_same_town.gd -- out=FILE [seed=42] [days=10]
##     [threads=1] [save=FILE] [load=FILE] [twice=1] [plant=1] [dump=DIR]
## save: written at the end of day 5; load: starts from that file; twice: a second run in this process, to FILE.twice;
## plant: one coin more in his purse on day 3 (the planted fault). Not a test: it is not in a CI list.

const Soak := preload("res://tests/world/valley_soak.gd")
const SLOT := 0
const SAVE_DAY := 5
const FIRE_DAY := 4


func _initialize() -> void:
	_go.call_deferred()


func _args() -> Dictionary:
	var a := {"out": "", "seed": "42", "days": "10", "threads": "1", "save": "", "load": "", "twice": "0", "plant": "0", "dump": ""}
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		if kv.size() == 2:
			a[kv[0]] = kv[1]
	return a


func _go() -> void:
	var a := _args()
	var ok := _run(a, String(a.out))
	if ok and String(a.twice) == "1":
		a["save"] = ""
		ok = _run(a, String(a.out) + ".twice")
	quit(0 if ok else 1)


## One text for one meaning: keys in order, 3 and 3.0 alike (a save read back turns some whole numbers into floats),
## fractions to twelve places (the save rounds the last bit: 1.9500000000000002 comes back as 1.95).
## Keys in `skip` are left out.
static func canon(v: Variant, skip: Array[String] = []) -> String:
	match typeof(v):
		TYPE_DICTIONARY:
			var d: Dictionary = v
			var rows: Array[String] = []
			for k: Variant in d.keys():
				if not (str(k) in skip):
					rows.append(str(k) + ":" + canon(d[k], skip))
			rows.sort()
			return "{" + ",".join(rows) + "}"
		TYPE_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY, TYPE_PACKED_STRING_ARRAY:
			var out: Array[String] = []
			for x: Variant in v:
				out.append(canon(x, skip))
			return "[" + ",".join(out) + "]"
		TYPE_FLOAT:
			var f: float = v
			return str(int(f)) if f == floorf(f) and absf(f) < 1e15 else String.num(f, 12)
		TYPE_STRING_NAME:
			return String(v)
		_:
			return str(v)


## Every part of the save as text: "NAME=hash ..." (floats and all, as the save writes them).
## `dump` (a directory, "" for none) also writes the texts themselves, to look at a difference.
static func parts(s: ValleySession, dl: ValleyDeeds, dump := "", day := 0, skip: Array[String] = []) -> Dictionary:
	var out := {"CHRONICLE": String(s.chronicle.call(&"state_hash")), "people_store": (dl.store.snapshot() as PackedByteArray).hex_encode().sha256_text().left(16)}
	var snaps: Dictionary = s.game_session.snapshot_subsystems()
	for k: Variant in snaps.keys():
		var text := canon(snaps[k], skip)
		out[String(k).replace(" ", "_").replace("=", "_")] = text.sha256_text().left(16)
		if dump != "":
			var df := FileAccess.open("%s/%d_%s" % [dump, day, k], FileAccess.WRITE)
			df.store_string(text)
	return out


func _run(a: Dictionary, path: String) -> bool:
	var seed_v := int(a.seed)
	var s := ValleySession.new()
	var boot := s.boot({"seed": seed_v, "player_slots": [SLOT], "threads": int(a.threads),
		"config_overrides": {"politics.model": "living", "economy.model": "living"}})
	if not bool(boot.get("ok", false)):
		print("GAUGE boot failed: ", boot.get("error", ""))
		return false
	var dl: ValleyDeeds = s.deeds
	var first := 1
	if String(a.load) != "":
		var ld := s.load_valley(String(a.load))
		if not bool(ld.get("ok", false)):
			print("GAUGE load failed: ", ld.get("error", ""))
			return false
		dl = s.deeds
		first = SAVE_DAY + 1
	else:
		dl.ensure()
		dl.join_slot(SLOT, "Wynn Ashby", "a red hood and muddy boots")
		dl.advance_to_hour(Soak.ACT_HOUR)
	s.sync_all()
	var clock := LivingClock.new(s)
	dl.bind_clock(clock)
	s.bind_p5_clock(clock)
	var table := ResidentScheduleTable.new(seed_v, true)
	var places := BelorgardPlaces.new()
	places.setup(null)
	var f := FileAccess.open(path, FileAccess.WRITE)
	var counts := {}
	for day in range(first, int(a.days) + 1):
		if day == FIRE_DAY:
			s.chronicle.call(&"debug_ignite", s.active_settlement_id, Soak.FIRE_INTENSITY, 0)
		for h in 24:
			clock.advance_minutes(60)
			clock.flush_jobs()
		if dl.barks != null:
			dl.barks.update(120.0, [], {})
			(dl.barks.log as Array).clear()
		Soak._player_day(s, dl, day, FIRE_DAY, table, places, counts)
		if String(a.plant) == "1" and day == 3:
			s.surfaces.credit_coin(SLOT, 1)
			s.purse.reconcile(SLOT)
		var line := str(day)
		var p := parts(s, dl, String(a.dump), day)
		for k: Variant in p.keys():
			line += " %s=%s" % [k, p[k]]
		f.store_line(line)
		if day == SAVE_DAY and String(a.save) != "":
			var sv := s.save_valley(String(a.save))
			if not bool(sv.get("ok", false)):
				print("GAUGE save failed: ", sv.get("error", ""))
				return false
	f.close()
	print("GAUGE done, his days: ", counts)
	clock.free()
	s.release()
	return true

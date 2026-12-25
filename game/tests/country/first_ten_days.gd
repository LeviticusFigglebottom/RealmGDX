extends "res://tests/roadlife/test_region_ride.gd"
## Cloud U: what the Chronicle does near him in his first ten days that he can ride to and see (lead, 25 December; the table is
## docs/cloud/u/TEN_DAYS.md). A tool, no test: it reads, it judges nothing. New Journey, the near country as every new journey has
## it; the clock runs two hours at a time. For each day: what happened in the towns of this country, whom the Chronicle has on its
## roads, which places war or a crisis has made, and what matters stand open.
## Run: godot --headless --path game --script res://tests/country/first_ten_days.gd   -- seed=1 days=10

const VT := preload("res://people/people_enums.gd")

var sids := {}                    # settlement id -> name, this country's


func _run() -> void:
	var sd := 1
	var days := 10
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			sd = int(a.get_slice("=", 1))
		if a.begins_with("days="):
			days = int(a.get_slice("=", 1))
	var j := await LJ.begin(self, "ten_days_%d" % sd, "hybrid", sd)
	v = j.get("v")
	if not bool(j.get("ok", false)) or v.world.region == null or v.world.region.design == null:
		print("NO COUNTRY %s" % String(j.get("error", "")))
		await _end(j)
		return
	v.enable_autosave = false
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0
	for _i in 10:
		await physics_frame
	rl = ValleyLife.of(v).provider("roadlife") as RoadLife
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	var ch: Object = v.session.chronicle
	sids[int(v.session.active_settlement_id)] = "HOME " + _sname(int(v.session.active_settlement_id))
	for r: Dictionary in v.world.region.design.settlement_recs:
		if int(r.get("settlement_id", 0)) != 0:
			sids[int(r["settlement_id"])] = "%s (%s, %d m)" % [_sname(int(r["settlement_id"])), r["tier"], int((r["pos"] as Vector2).length())]
	print("SEED %d | towns: %s" % [sd, str(sids.values())])
	var known := {}
	var was_places := {}
	var was_sits := {}
	var ev := int(ch.call(&"event_count"))
	var world := 0
	for d in range(1, days + 1):
		var seen_road: Array = []
		for _h in 12:
			ValleyOrientation.pass_minutes(v, 120)
			(v.living_clock as LivingClock).flush_jobs()
			rl._facts_t = -INF
			rl._t_acc = 1.0
			for _i in 3:
				await physics_frame
			for id: int in rl.under_way():
				if not known.has(id):
					known[id] = true
					var r: Dictionary = (rl.under_way()[id] as Array)[0]
					seen_road.append("%s %s>%s %s" % [r.kind, r.from, r.to, String(r.get("load", ""))])
		var near: Array = []
		for e: Dictionary in ch.call(&"events_since", ev, 0.0, false):
			world += 1
			var at := int(e.get("place", 0))
			if sids.has(at):
				near.append("%s%s %.2f [%s] %s" % ["(secret) " if bool(e.get("secret", false)) else "", VT.EVENT_KINDS[int(e.kind)], float(e.importance), String(sids[at]).get_slice(" (", 0), String(e.get("text", ""))])
		ev = int(ch.call(&"event_count"))
		var places: Array = []
		for r: Dictionary in pl.plan_list:
			if String(r.get("source", "")) == "war" and not was_places.has(r["id"]):
				was_places[r["id"]] = true
				places.append("%s at %d m" % [r["poi"], int(Vector2(r["pos"].x, r["pos"].z).length())])
		var sits: Array = []
		for s: int in sids:
			for m: Dictionary in ch.call(&"get_active_situations", s):
				if not was_sits.has(int(m.id)):
					was_sits[int(m.id)] = true
					sits.append("%s in %s (%d days)" % [m.kind_token, String(sids[s]).get_slice(" (", 0), int(m.days_remaining)])
		print("DAY %d | events: %s\n   | roads: %s\n   | war: %s\n   | new matters: %s" % [d, "\n      ".join(PackedStringArray(near)), "; ".join(PackedStringArray(seen_road)), "; ".join(PackedStringArray(places)), "; ".join(PackedStringArray(sits))])
	print("WORLD %d events in all" % world)
	await _end(j)


func _sname(sid: int) -> String:
	return String(v.session.settlement_name(sid))

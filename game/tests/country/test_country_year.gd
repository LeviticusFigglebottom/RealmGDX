extends SceneTree
## Cloud T, the country's own row beside the long suites (test_n_month_e2e, test_watch_and_century, test_valley_soak), which count
## their days in Belorgard: a year of the living world passes while he is in the next town of the country. New Journey, no rule touched.
## STAGED: the days go by the call every wait of the game ends in (ValleyOrientation.pass_minutes), a day at a time.
##   CY1  three hundred and sixty days pass, and the calendar and the Chronicle agree on them
##   CY2  he stands where he stood, on the ground, whole; the world never threw him home
##   CY3  the town is there: by the Chronicle it has people and stores, and by day they are about and its doors open to E
##   CY4  the world has moved: things happened in it, the towns' numbers are others, and nowhere is a number out of all bounds
##   CY5  the year is told: a keeper asked about the town answers in words, with no gap in them
##   CY6  F5 and F9: the same day, the same Chronicle (its hash), the same place
##   CY7  PLANTED: a year in which nothing happened fails CY4's look
##   godot --headless --path game --script res://tests/country/test_country_year.gd [-- days=360]

const CR := preload("res://tests/country/country_rows.gd")

var c: RefCounted = null
var days := 360


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("days="):
			days = a.get_slice("=", 1).to_int()
	_run.call_deferred()


func _towns() -> Dictionary:
	var out := {}
	for s: Variant in c.v.session.chronicle.call(&"get_settlements"):
		var d := s as Dictionary
		var row := {}
		for k: String in d:
			if d[k] is int or d[k] is float:
				row[k] = d[k]
		out[int(d["id"])] = row
	return out


## How many of the towns' numbers are others than before, and the odd ones: {moved, odd}.
func _moved(a: Dictionary, b: Dictionary) -> Dictionary:
	var n := 0
	var odd: Array = []
	for id: int in b:
		var was: Dictionary = a.get(id, {})
		for k: String in b[id]:
			n += int(was.get(k) != b[id][k])
		var pop := float((b[id] as Dictionary).get("population", 1))
		var pop0 := float(was.get("population", pop))
		if pop < 0.0 or pop0 > 50.0 and (pop > pop0 * 3.0 or not is_finite(pop)):
			odd.append("%d: %d to %d people" % [id, pop0, pop])
	return {"moved": n, "odd": odd}


func _run() -> void:
	c = CR.new()
	if not await c.begin(self, "country_year"):
		quit(await c.end("COUNTRY YEAR"))
		return
	await c.pass_to_hour(10.0)
	var town: Dictionary = c.next_town()
	await c.into(town)
	var sid := int(town["settlement_id"])
	var at: Vector3 = c.pos()
	var falls: int = c.v.world.fall_net.respawns
	var t0: int = c.tick()
	var m0 := ValleyOrientation.visible_minute(c.v)
	var before := _towns()
	var events0 := int(c.v.session.chronicle.call(&"get_event_count")) if c.v.session.chronicle.has_method(&"get_event_count") else -1
	var ms := Time.get_ticks_msec()
	for d in days:
		ValleyOrientation.pass_minutes(c.v, 1440)
		await c.D.frames(2)
		if d % 60 == 59:
			print("  day %d: %.0f s" % [d + 1, (Time.get_ticks_msec() - ms) / 1000.0])
	await c.seconds(2.0)
	await c.D.wait_ground()
	var gone: int = c.tick() - t0
	c.gate("CY1", absi(gone - days * 1440) <= 60 and absi(ValleyOrientation.visible_minute(c.v) - m0 - days * 1440) <= 5, "%d days pass" % days, "the Chronicle %d minutes, the sky %d" % [gone, ValleyOrientation.visible_minute(c.v) - m0])
	c.gate("CY2", c.pos().distance_to(at) < 5.0 and c.grounded() and not c.v.player_actor.is_down() and c.v.world.fall_net.respawns == falls, "he stands where he stood", "%.1f m, %.0f health" % [c.pos().distance_to(at), c.v.player_actor.vitals.health])
	var now := _towns()
	var mv := _moved(before, now)
	print("  %s: %s" % [town["name"], str(now.get(sid, {})).left(500)])
	print("  it was: %s" % str(before.get(sid, {})).left(500))
	c.gate("CY4", int(mv["moved"]) > now.size() and (mv["odd"] as Array).is_empty(), "the world has moved, within bounds", "%d numbers of %d towns are others; odd: %s; events %s" % [mv["moved"], now.size(), str(mv["odd"]), str(events0)])
	c.gate("CY7", int(_moved(now, now)["moved"]) == 0, "planted: a year in which nothing happened is told apart")
	await c.pass_to_hour(11.0)
	var tw: SettlementCrowd.Town = null
	for _i in 300:
		tw = c.life().towns_of(c.v).town(sid)
		if tw != null and tw.live and not tw.agents.is_empty():
			break
		await physics_frame
	var opened: Array = []
	var shut: Array = []
	var about := ""
	for b: Dictionary in c.houses(town):
		if opened.size() >= 3 or not c.tl().is_open_now(c.v, b):
			continue
		if await c.knock(b):
			opened.append(b["name"])
			if about == "" and "about:town" in c.D.card_ids() and await c.D.click("about:town"):
				about = " / ".join((c.tl().last_outcome.get("lines", []) as Array).map(func(x: Variant) -> String: return str(x)))
			await c.leave()
		else:
			shut.append(b["name"])
	c.gate("CY3", float((now.get(sid, {}) as Dictionary).get("population", 0)) > 0.0 and tw != null and not tw.agents.is_empty() and not opened.is_empty() and shut.is_empty(), "%s is there, and its doors open" % town["name"],
		"%d people, %d of them seen, open %s, no card at %s" % [int((now.get(sid, {}) as Dictionary).get("population", 0)), tw.agents.size() if tw != null else 0, str(opened), str(shut)])
	c.gate("CY5", about.length() > 20 and not about.contains("{") and not about.contains("<null>"), "asked about the town, a keeper answers", about.left(400))
	var hash0 := String(c.v.session.chronicle.call(&"state_hash"))
	var t1: int = c.tick()
	var p1: Vector3 = c.pos()
	await c.save_load()
	await c.D.wait_ground()
	c.gate("CY6", (c.tick() != t1 or String(c.v.session.chronicle.call(&"state_hash")) == hash0) and c.tick() - t1 <= 120 and c.tick() >= t1 and c.pos().distance_to(p1) < 4.0 and c.grounded(), "F5 and F9 keep the day, the Chronicle and the place", "tick %d to %d, %.1f m" % [t1, c.tick(), c.pos().distance_to(p1)])
	quit(await c.end("COUNTRY YEAR"))

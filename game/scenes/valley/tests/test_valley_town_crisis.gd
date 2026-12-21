extends SceneTree
## docs/VISION.md section 2.1 (owner decision 2026-12-21: numbers hold a band only while nothing big happens): the
## walked town's people feel what happens to their town in the Chronicle. A real fire in Belorgard (Chronicle
## debug_ignite, the same journaled fire chronicle_cli --ignite uses) reaches every resident's mood through
## ValleyDeeds.update_town_pressure, then the town recovers as the Chronicle rebuilds.
##   TC1  a quiet start: no crisis reason, pressure within the quiet range (-15..20)
##   TC2  the fire: within a day the people's town reasons hold "fire" or "ruins", the pressure is at least 20 under
##        the quiet run's, and the town's mean mood at least 12 under the quiet run's
##   TC3  it lingers while the ruins stand: 30 days on the town is still at least 10 under the quiet run
##   TC6  the town rebuilds (living economy: with no timber to buy, neighbours raise houses by hand): no ruins by day 150
##   TC7  and its people recover: by day 150 the pressure and the mean mood are back within 8 of the quiet run
##   TC4  the town's feeling survives a save (PersonStore snapshot round trip)
##   TC5  the same fire twice gives the same people hash (deterministic)
##   godot --headless --path game --script res://scenes/valley/tests/test_valley_town_crisis.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const E := preload("res://people/people_enums.gd")
const SEED := 42


func _initialize() -> void:
	_go.call_deferred()


static func _mean_mood(st: Object) -> float:
	var t := 0.0
	var n := 0
	for id_v: Variant in st.persons.keys():
		var p: Dictionary = st.persons[id_v]
		if (int(p.flags) & E.P_ALIVE) != 0 and (int(p.flags) & E.P_PLAYER) == 0:
			t += float(int(p.get("mood", 0)))
			n += 1
	return t / maxf(1.0, float(n))


## {ok, day1: {pressure, reasons, mood}, day45: {...}, hash, snap_ok}
func _run(fire: bool) -> Dictionary:
	var s := ValleySession.new()
	var boot := s.boot({"seed": SEED, "player_slots": [0], "config_overrides": {"politics.model": "living", "economy.model": "living"}})
	if not bool(boot.get("ok", false)):
		return {"ok": false, "error": String(boot.get("error", "boot failed"))}
	var dl: ValleyDeeds = s.deeds
	dl.join_slot(0, "Aaron Wayfarer", "a red hood and muddy boots")
	dl.advance_to_hour(9)
	var out := {"ok": true, "start": {"pressure": int(dl.store.town_pressure), "reasons": (dl.store.town_reasons as Array).duplicate()}}
	if fire:
		out["ignited"] = bool(s.chronicle.call(&"debug_ignite", s.active_settlement_id, 255, 0))
	dl.advance_minutes(24 * 60)
	out["day1"] = {"pressure": int(dl.store.town_pressure), "reasons": (dl.store.town_reasons as Array).duplicate(), "mood": _mean_mood(dl.store)}
	for d in range(2, 151):
		dl.advance_minutes(24 * 60)
		if d == 30 or d == 150:
			out["day%d" % d] = {"pressure": int(dl.store.town_pressure), "reasons": (dl.store.town_reasons as Array).duplicate(), "mood": _mean_mood(dl.store),
				"ruined": int(_row(s).get("ruined", -1))}
	out["hash"] = int(dl.store.state_hash())
	var copy := PersonStore.new()
	copy.load_snapshot(dl.store.snapshot())
	out["snap_ok"] = int(copy.town_pressure) == int(dl.store.town_pressure) and int(copy.town_mood) == int(dl.store.town_mood) \
		and str(copy.town_reasons) == str(dl.store.town_reasons)
	return out


static func _row(s: ValleySession) -> Dictionary:
	for r_v: Variant in s.chronicle.call(&"get_settlements"):
		if r_v is Dictionary and int((r_v as Dictionary).get("id", 0)) == s.active_settlement_id:
			return r_v
	return {}


func _go() -> void:
	var u = U.new("valley_town_crisis")
	var q := _run(false)
	var f := _run(true)
	var f2 := _run(true)
	if not bool(q.get("ok", false)) or not bool(f.get("ok", false)):
		u.check(false, "the valley session boots", str(q.get("error", "")) + str(f.get("error", "")))
		quit(u.finish())
		return
	print("  quiet: start %s day1 %s day30 %s day150 %s" % [str(q.start), str(q.day1), str(q.day30), str(q.day150)])
	print("  fire:  ignited %s day1 %s day30 %s day150 %s" % [str(f.get("ignited")), str(f.day1), str(f.day30), str(f.day150)])
	var quiet_clean := true
	for r: String in q.start.reasons:
		if r in ["siege", "famine", "fire", "ruins"]:
			quiet_clean = false
	u.check(quiet_clean and int(q.start.pressure) >= -15 and int(q.start.pressure) <= 20,
		"TC1: a quiet town starts without a crisis", "pressure %d reasons %s" % [int(q.start.pressure), str(q.start.reasons)])
	var burnt: bool = "fire" in f.day1.reasons or "ruins" in f.day1.reasons
	u.check(bool(f.get("ignited", false)) and burnt and int(f.day1.pressure) <= int(q.day1.pressure) - 20 and float(f.day1.mood) <= float(q.day1.mood) - 12.0,
		"TC2: a fire in the Chronicle's Belorgard reaches its people within a day",
		"pressure %d vs %d, mood %.1f vs %.1f, reasons %s" % [int(f.day1.pressure), int(q.day1.pressure), float(f.day1.mood), float(q.day1.mood), str(f.day1.reasons)])
	u.check(float(f.day30.mood) <= float(q.day30.mood) - 10.0,
		"TC3: hard times linger while the ruins stand", "day 30 mood %.1f vs %.1f, %d dwellings in ruins" % [float(f.day30.mood), float(q.day30.mood), int(f.day30.ruined)])
	u.check(int(f.day150.ruined) == 0, "TC6: the town rebuilds its burned houses", "day 150: %d in ruins" % int(f.day150.ruined))
	u.check(absi(int(f.day150.pressure) - int(q.day150.pressure)) <= 8 and absf(float(f.day150.mood) - float(q.day150.mood)) <= 8.0,
		"TC7: as the town rebuilds its people recover",
		"day 150 pressure %d vs %d, mood %.1f vs %.1f" % [int(f.day150.pressure), int(q.day150.pressure), float(f.day150.mood), float(q.day150.mood)])
	u.check(bool(f.snap_ok) and bool(q.snap_ok), "TC4: the town's feeling survives a save")
	u.check(int(f.hash) == int(f2.hash), "TC5: the same fire twice gives the same people", "%d / %d" % [int(f.hash), int(f2.hash)])
	quit(u.finish())

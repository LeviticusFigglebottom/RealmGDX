extends SceneTree
## Cloud U, one clock: hours that pass at once (a wait, a bed, a march) take the sky's day with them. ValleyClock tells the road's people,
## the wild's encounters and the market's week the time by the sky's day and hour; until 24 December 2026 `set_hour` left the day where it
## was, and each night slept put them back a day.
##   DP1  a night slept, a day waited, a week in steps: the sky's day goes on by as many midnights as passed, never back
##   DP2  the same in two halves (ValleyPassage: begin_minutes, the Chronicle in steps, end_minutes)
##   DP3  what the road reads (day * 1440 + minute) goes on by just the minutes that passed
##   DP4  a save keeps the day (LivingClock.minutes_to_save); one without it opens as before
##   DPp  planted: the day left alone, as it was
## Run: godot --headless --path game --script res://tests/war/test_days_pass.gd

var checks := 0
var fails := 0


class Realm extends RefCounted:
	var tick := 36196 * 1440 + 22 * 60
	func get_tick() -> int:
		return tick
	func run_to_tick(t: int) -> void:
		tick = t


class Session extends RefCounted:
	var chronicle := Realm.new()
	func sync_all() -> void:
		pass


class Valley extends Node:
	var session := Session.new()
	var atmosphere_rig: AtmosphereRig = null
	var living_clock: Variant = null


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _valley() -> Valley:
	var v := Valley.new()
	v.atmosphere_rig = AtmosphereRig.new()
	v.add_child(v.atmosphere_rig)
	root.add_child(v)
	v.atmosphere_rig.set_hour(22.0, false)
	v.atmosphere_rig.set_day(3)
	return v


static func _road_min(v: Valley) -> float:
	return v.atmosphere_rig.get_day() * 1440.0 + v.atmosphere_rig.get_hour() * 60.0


## [the most the road's time was off after any wait, the days gone by].
func _live(v: Valley, waits: Array) -> Array:
	var off := 0.0
	var d0 := v.atmosphere_rig.get_day()
	for m: int in waits:
		var before := _road_min(v)
		ValleyOrientation.pass_minutes(v, m)
		off = maxf(off, absf(_road_min(v) - before - float(m)))
	return [off, v.atmosphere_rig.get_day() - d0]


func _run() -> void:
	var v := _valley()
	var a := _live(v, [480, 60, 1440, 720, 5, 2 * 1440 + 30])        # 22:00: to 6:00, 7:00, 7:00, 19:00, 19:05, 19:35 two days on
	_gate("DP1", int(a[1]) == 4, "four midnights, four days", str(a))
	_gate("DP3", float(a[0]) < 0.5, "the road's time goes on by just the minutes that passed", str(a))
	var steps: Array = []
	for _i in 7 * 24:
		steps.append(60)
	var w := _live(v, steps)
	_gate("DP1", int(w[1]) == 7 and float(w[0]) < 0.5, "a week by the hour is a week", str(w))
	var lc := LivingClock.new()
	var now := ValleyOrientation.visible_minute(v)
	var base := ValleyOrientation.day_base(v, now)
	v.session.chronicle.run_to_tick(now + 600)
	var d0 := v.atmosphere_rig.get_day()
	ValleyOrientation.end_minutes(v, {"clock": lc, "target_tick": now + 600, "day": base + floori(float(now + 600) / 1440.0)})
	_gate("DP2", v.atmosphere_rig.get_day() == d0 + 1 and ValleyOrientation.visible_minute(v) == now + 600, "a night behind the card is a night", "%d -> %d" % [d0, v.atmosphere_rig.get_day()])
	var saved := v.atmosphere_rig.get_day()
	lc.rig = v.atmosphere_rig
	var kept := lc.minutes_to_save()
	v.atmosphere_rig.set_day(0)                     # the game started anew
	var bare := kept.duplicate()
	bare.erase("day")                               # a save from before
	lc.restore_minutes(JSON.parse_string(JSON.stringify(bare)))
	var old := v.atmosphere_rig.get_day()
	lc.restore_minutes(JSON.parse_string(JSON.stringify(kept)))
	_gate("DP4", saved > 0 and v.atmosphere_rig.get_day() == saved and old == 0, "a save brings the day back; an older one opens as it did", "%d, old %d" % [saved, old])
	ValleyOrientation.planted_no_days = true
	var b := _live(v, [480, 1440])
	ValleyOrientation.planted_no_days = false
	_gate("DPp", int(b[1]) == 0 and float(b[0]) >= 1440.0, "planted: the day left alone puts the road back a day each night", str(b))
	v.free()
	print("days_pass: %d/%d" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)

extends SceneTree
## Lane M live cadence (SIM_CONTRACT §20.9, LiveCadence): how much realm news a 3-session window brings (3 game days
## = 3 real sessions of 30 min) with the live politics cadence off and on, over a few seeds of the default journey
## (old_empire, jump-in year 2, ValleySession + LivingClock + RealmWatch as ValleyClockHooks.mount builds them).
## Counts, from the journey start (after the journey-start heralds) to 3 days later: new heralds (RealmWatch log, by
## kind), notices the clock pushed and realm-routed, and the Chronicle's war / peace / battle / capture / levy events
## that involve the valley's realm. A measurement, not a gate (it always exits 0).
##
##   godot --headless --path game --script res://world/realm/tests/measure_live_cadence.gd [-- seeds=1,2,3 days=3]

const _LivingClockT := preload("res://world/clock/living_clock.gd")
const KINDS := {4: "war", 5: "peace", 6: "battle", 7: "capture", 24: "levy"}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _arg(name: String, dflt: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return dflt


func _measure(seed: int, live: bool, days: int) -> Dictionary:
	var s := ValleySession.new()
	var r := s.boot({"preset": "old_empire", "seed": seed, "jump_in_year": 2, "player_slots": [0], "threads": 2, "live_cadence": live})
	if not bool(r.get("ok", false)):
		return {"error": str(r)}
	var clock: Node = _LivingClockT.new(s)
	root.add_child(clock)
	clock.set_process(false)
	clock.call(&"begin_journey", 18.0)
	s.realm_watch.bind_clock(clock)
	s.realm_watch.update(true)
	var ch: Object = s.chronicle
	var realm := 0
	for st: Dictionary in ch.call(&"get_settlements"):
		if int(st.id) == s.active_settlement_id:
			realm = int(st.owner)
	var n0: int = s.realm_watch.log.size()
	var ev0 := int(ch.call(&"event_count"))
	var p0: Dictionary = clock.call(&"perf_report")
	for _d in days:
		clock.call(&"advance_minutes", 1440)
		clock.call(&"flush_jobs")
	var p1: Dictionary = clock.call(&"perf_report")
	var heralds: Array = s.realm_watch.log.slice(n0).map(func(x: Dictionary) -> String: return String(x.kind))
	var counts := {}
	for e: Dictionary in ch.call(&"events_since", ev0, 0.0, false):
		var k := int(e.kind)
		if not KINDS.has(k):
			continue
		var mine := (e.realms as PackedInt64Array).has(realm) if e.get("realms") is PackedInt64Array else false
		var key := String(KINDS[k]) + ("" if mine else "_elsewhere")
		counts[key] = int(counts.get(key, 0)) + 1
	var out := {"seed": seed, "live": live, "heralds": heralds, "notices": int(p1.notices_pushed) - int(p0.notices_pushed),
		"realm_routed": int(p1.realm_routed) - int(p0.realm_routed), "events": counts}
	clock.get_parent().remove_child(clock)
	clock.free()
	s.release()
	return out


func _run() -> void:
	var seeds: Array = Array(_arg("seeds", "1,2,3,4,5,12").split(",")).map(func(x: String) -> int: return int(x))
	var days := int(_arg("days", "3"))
	var tot := {false: {"heralds": 0, "notices": 0, "routed": 0, "war": 0, "peace": 0}, true: {"heralds": 0, "notices": 0, "routed": 0, "war": 0, "peace": 0}}
	for seed: int in seeds:
		for live: bool in [false, true]:
			var m := _measure(seed, live, days)
			print("MEASURE %s" % JSON.stringify(m))
			if m.has("error"):
				continue
			var t: Dictionary = tot[live]
			t.heralds += (m.heralds as Array).size()
			t.notices += int(m.notices)
			t.routed += int(m.realm_routed)
			t.war += int((m.events as Dictionary).get("war", 0))
			t.peace += int((m.events as Dictionary).get("peace", 0))
	for live: bool in [false, true]:
		var t: Dictionary = tot[live]
		print("TOTAL live=%s seeds=%d days=%d: heralds %d, notices %d (realm-routed %d), wars of the valley's realm %d, peaces %d" % [
			str(live), seeds.size(), days, t.heralds, t.notices, t.routed, t.war, t.peace])
	quit(0)

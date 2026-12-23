extends SceneTree
## Cloud Z, SP's S25: what a player does at a work station (yard, stables, trailhead, strongbox) comes back with the save.
## The loader decodes the whole save once; the stations' own import then met its big numbers bare, refused them, and nobody
## heard of it. The state goes the way the save takes it: exported, written as text, read, decoded by the loader, taken back.
##   SK1  three deeds at stations, through the loader: accepted, the same digest, the six simulators the same
##   SK2  as exported, without the loader (old callers), it is still accepted
##   SK3  planted: the loader's state is one the old import refused (a bare number over 2^53)
##   godot --headless --path game --script res://tests/z/test_z_stations_kept.gd

var _failed := 0
var _checks := 0


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(400)])


func _initialize() -> void:
	_go.call_deferred()


func _sims(s: ValleyActivityStations) -> Array:
	return [s.combat_sim, s.campcraft_sim, s.stealth_sim, s.horsemanship_sim, s.retinue_sim, s.wildlife_sim].map(
		func(x: Object) -> String: return String(x.call(&"state_digest")))


func _go() -> void:
	var a := ValleyActivityStations.new(4242)
	root.add_child(a)
	a.build_stations(null, false)            # no ground here: the stations by their own list
	for spec: Dictionary in ValleyActivityStations.STATION_SPECS:
		(a.get(&"_by_id") as Dictionary)[String(spec["id"])] = spec
	a.ensure_slot_initialized(0)
	var done := 0
	for deed: Array in [["sparring_ring", "directional_drill"], ["royal_stables", "groom_destrier"], ["hunters_trailhead", "inspect_spoor"]]:
		var r := a.perform_station_action(String(deed[0]), String(deed[1]), 0)
		done += int(bool(r.get("ok", false)))
		if not bool(r.get("ok", false)):
			print("  ", deed, " ", str(r).left(200))
	var text := JSON.stringify(a.export_state_dict())
	var loaded := RealmRng.decode_json_safe_checked(JSON.parse_string(text))
	var state := loaded["value"] as Dictionary

	var b := ValleyActivityStations.new(1)
	root.add_child(b)
	var took := b.import_state_dict(state)
	_ok("SK1", done == 3 and bool(took.get("ok", false)) and b.state_digest() == a.state_digest() and _sims(b) == _sims(a),
		"three deeds at the stations come back through the loader", [done, took, a.state_digest().left(12), b.state_digest().left(12)])
	var c := ValleyActivityStations.new(1)
	root.add_child(c)
	took = c.import_state_dict(JSON.parse_string(text) as Dictionary)
	_ok("SK2", bool(took.get("ok", false)) and c.state_digest() == a.state_digest(), "as exported it is still taken", took)
	var outer := state.duplicate()
	outer.erase("sub_sims")
	var old := RealmRng.decode_json_safe_checked(outer)
	_ok("SK3", bool(loaded["ok"]) and not bool(old["ok"]), "planted: decoded a second time it is refused", old.get("error", ""))
	print("STATIONS KEPT: %d/%d passed" % [_checks - _failed, _checks])
	for s: ValleyActivityStations in [a, b, c]:
		s.teardown()
		s.queue_free()
	await process_frame
	quit(1 if _failed > 0 else 0)

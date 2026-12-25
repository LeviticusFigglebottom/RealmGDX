extends SceneTree
## WS5 gate, the M4 proof (GAME_PLAN M4 "Proof", docs/slice/ws5-deeds/README.md): one deed, done through the live
## session API the player's actions use (ValleySession + ValleyDeeds: the granary card, the combat hook), and after
## N simulated days the price, a second-hand dialogue line with a named source, a map marker and the building's
## condition as voxels all differ from a control run with the same seed.
##   run A (control) : the same seed and the same days, no deed.
##   run B           : 11:00, the player sets the tithe granary alight (witnesses by sight line from the residents'
##                     schedule) and kills the crag's captain, then N days pass.
##   run C           : as B, then the next morning the player gives grain to the burnt granary (the relief deed).
## Also: the same run twice gives the same Chronicle and PersonStore hashes (determinism).
##   godot --headless --path game --script res://scenes/valley/tests/test_m4_proof.gd

const U := preload("res://people/tests/t_util.gd")

const SEED := 1
const DAYS := 2
const DEED_HOUR := 11
const LOOK_HOUR := 19


func _initialize() -> void:
	var u = U.new("m4_proof")
	var b := _run("burn_kill")
	var b2 := _run("burn_kill")
	var c := _run("burn_kill_deliver")
	# The control asks the same townsperson who brought the deed up in run B.
	var a := _run("control", String((b.get("line", {}) as Dictionary).get("speaker", "marta_quillfeather")))
	print("A: ", _summary(a))
	print("B: ", _summary(b))
	print("C: ", _summary(c))
	u.check(bool(a.ok) and bool(b.ok) and bool(c.ok), "three valley sessions boot on the same seed", [a.get("error", ""), b.get("error", ""), c.get("error", "")])
	if not (bool(a.ok) and bool(b.ok) and bool(c.ok)):
		quit(u.finish())
		return
	u.check(int(a.tick) == int(b.tick) and int(b.tick) == int(c.tick), "all runs end on the same Chronicle tick (%d days on)" % DAYS, [a.tick, b.tick, c.tick])
	# The deeds themselves went through the live path.
	u.check(bool(b.burn.ok) and bool(b.burn.chronicle_ok), "the granary card's deed: Arson in Belorgard's store and the Chronicle's DEED_BURN_BUILDING", b.burn.get("error", ""))
	u.check(not (b.burn.witnesses as Array).is_empty(), "someone saw the granary burn (CrimeWitness, sight line from the schedule)", b.burn_witness_names)
	u.check(bool(b.kill.ok) and bool(b.kill.chronicle_ok), "the combat hook's deed: Kill of the crag captain + DEED_KILL_BANDIT_CAPTAIN", b.kill.get("error", ""))
	u.check(bool(c.deliver.ok) and bool(c.deliver.chronicle_ok), "the relief deed: grain given to the granary + DEED_DELIVER_GOODS", c.deliver.get("error", ""))
	# 1. Price
	u.check(float(b.grain_price) != float(a.grain_price), "PRICE: grain on Belorgard's board differs from the control", "%.3f vs %.3f" % [b.grain_price, a.grain_price])
	u.check(float(b.grain_price) > float(a.grain_price), "PRICE: with the granary ash, grain costs more", "%.3f > %.3f" % [b.grain_price, a.grain_price])
	u.check(float(c.grain_price) < float(b.grain_price), "PRICE: the relief grain brings it down again", "%.3f < %.3f" % [c.grain_price, b.grain_price])
	# 2. Dialogue: a second-hand line with a named source, from someone who was not there.
	u.check(String(b.line.deed_line) != "", "DIALOGUE: %s brings up the deed" % String(b.line.get("speaker_name", "?")), b.line.get("deed_line", ""))
	u.check(int(b.line.hops) >= 1 and String(b.line.source_name) != "", "DIALOGUE: second-hand, with a named source (hops %d, from %s)" % [int(b.line.hops), String(b.line.source_name)], b.line)
	u.check(not (int(b.line.speaker_id) in (b.burn.witnesses as Array)) and String(b.line.speaker) != "wendel_marsh", "DIALOGUE: the speaker neither saw it nor lost by it", b.line.speaker)
	u.check(String(a.control_line.deed_line) == "" and (a.control_line.lines as Array) != (b.line.lines as Array),
		"DIALOGUE: the same person says something else in the control run", [a.control_line.lines, b.line.lines])
	# 3. Map marker
	u.check(String(b.map_hash) != String(a.map_hash), "MAP: the valley map differs from the control", "%s vs %s" % [String(b.map_hash).substr(0, 10), String(a.map_hash).substr(0, 10)])
	u.check(bool(b.map_burned) and not bool(a.map_burned), "MAP: Belorgard carries the burned-granary marker", b.map_badges)
	u.check(int(b.pins) > int(a.pins), "MAP: the player's own map has a pin for the deed", "%d > %d" % [b.pins, a.pins])
	# 4. Building condition, as voxels
	u.check(String(b.granary.hash) != String(a.granary.hash), "VOXELS: the granary's voxels differ from the control", "%s (%s) vs %s (%s)" % [String(b.granary.hash).substr(0, 10), b.granary.state, String(a.granary.hash).substr(0, 10), a.granary.state])
	u.check(String(b.granary.state) == "burnt" and int((b.granary.counts as Dictionary).get("charred", 0)) > 0 and int((b.granary.counts as Dictionary).get("removed", 0)) > 0,
		"VOXELS: burnt per STYLE_RULES 8 (infill gone, frame charred, ash floor)", b.granary.counts)
	u.check(String(c.granary.state) == "scorched" and String(c.granary.hash) != String(b.granary.hash), "VOXELS: after the relief the granary reads repaired but scorched", c.granary.state)
	# Determinism
	u.check(String(b.chronicle_hash) == String(b2.chronicle_hash) and int(b.people_hash) == int(b2.people_hash), "the same deed run twice gives the same Chronicle and people hashes",
		[String(b.chronicle_hash), String(b2.chronicle_hash), b.people_hash, b2.people_hash])
	u.check(String(a.chronicle_hash) != String(b.chronicle_hash), "the deed run diverges from the control in the Chronicle", "")
	quit(u.finish())


func _summary(r: Dictionary) -> String:
	if not bool(r.get("ok", false)):
		return "error " + String(r.get("error", ""))
	return "grain %.3f map %s pins %d granary %s/%s line '%s' (hops %d src %s)" % [float(r.grain_price), String(r.map_hash).substr(0, 8), int(r.pins),
		String(r.granary.state), String(r.granary.hash).substr(0, 8), String(r.line.get("deed_line", "")), int(r.line.get("hops", -1)), String(r.line.get("source_name", ""))]


func _run(kind: String, control_speaker: String = "") -> Dictionary:
	var s := ValleySession.new()
	var boot := s.boot({"seed": SEED, "player_slots": [0]})
	if not bool(boot.get("ok", false)):
		return {"ok": false, "error": String(boot.get("error", "boot failed"))}
	var dl: ValleyDeeds = s.deeds
	dl.join_slot(0, "Aaron Wayfarer", "a red hood and muddy boots")
	dl.advance_to_hour(DEED_HOUR)
	var out := {"ok": true}
	var table := ResidentScheduleTable.new(SEED, true)
	var places := BelorgardPlaces.new()
	places.setup(null)
	var obs := ValleyPeople.observers_from_schedule(dl.store, table, places, dl.chronicle_tick() % 1440, false)
	if kind != "control":
		out.burn = dl.burn_granary(0, ValleyDeeds.GRANARY_POS + Vector3(-4.0, 0.0, 1.0), obs)
		out.burn_witness_names = (out.burn.get("witnesses", []) as Array).map(func(i): return dl.store.display_name(int(i)))
		out.kill = dl.bandit_slain(0, ValleyDeeds.CAPTAIN_KEY, Vector3(-60.0, 0.0, -120.0), [])
	if kind == "burn_kill_deliver":
		dl.advance_to_hour(9)
		var obs2 := ValleyPeople.observers_from_schedule(dl.store, table, places, dl.chronicle_tick() % 1440, false)
		out.deliver = dl.deliver_grain(0, ValleyDeeds.GRANARY_POS + Vector3(-4.0, 0.0, 1.0), obs2, 10, true)
	# N days on, in the evening.
	var target := (dl.chronicle_tick() / 1440) * 1440
	if kind != "burn_kill_deliver":
		target += DAYS * 1440 + LOOK_HOUR * 60
	else:
		target += (DAYS - 1) * 1440 + LOOK_HOUR * 60
	dl.advance_minutes(target - dl.chronicle_tick())
	out.tick = dl.chronicle_tick()
	var four := s.capture_four_surfaces(0)
	out.grain_price = float(four.surface_1_prices.grain_price)
	out.map_hash = String(four.surface_3_local_map.hash)
	out.map_burned = bool(four.surface_3_local_map.burned_granary)
	out.map_badges = four.surface_3_local_map.alert_badges
	out.pins = (s.surfaces.player_state(0).map_pins as Array).size()
	out.granary = dl.granary_voxels()
	out.chronicle_hash = String(s.chronicle.call(&"state_hash"))
	out.people_hash = int(dl.store.state_hash())
	# Dialogue: the first townsperson (not the watch) who heard of it second-hand and brings it up.
	out.line = {"deed_line": "", "hops": -1, "source_name": "", "speaker": "", "speaker_id": 0, "lines": []}
	out.control_line = {}
	if kind == "control":
		out.control_line = dl.opener(0, control_speaker)
	else:
		for h: Dictionary in dl.second_hand_holders(0):
			if bool(h.guard) or String(h.key) == "wendel_marsh":
				continue
			var o := dl.opener(0, String(h.key))
			if String(o.get("deed_line", "")) != "":
				o["speaker_id"] = int(h.id)
				out.line = o
				break
	return out


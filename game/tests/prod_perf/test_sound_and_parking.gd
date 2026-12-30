extends SceneTree
## The sound bank's short ways against its long ones, and a parked world against the world it was.
##   SA1  every name in the lists of sounds, every short name and every family of variants, as written and as a caller may write it
##        (capitals, blanks), is resolved as the long way does it: short name, then the list, then a draw among the variants
##   SA2  a sound asked for again (from memory) is the sound it was the first time (from the disk): name, file, kind, loudness
##   SA3  the log of what was played keeps the last ones, the oldest first, also when it has gone round
##   SA4  other corrections of loudness are heard at once
##   PK1  a parked world makes no sound, and comes back sounding from where it was; what was silent or held before still is
##   PK2  the menu opened and closed while a world is parked wakes nothing in it
##   PK3  what is begun in a parked world is not heard while it is parked
##   PK4  modes, groups, visibility, camera and environment are to the last node what they were, also of what was added while parked
##   LG1  the bridge's log of what sounded keeps the last ones, the oldest first, also when it has gone round
##   HD1  the dust of hooves: its crumbs are those of a plain list, each at its place, of its size, colour and age, in the same order,
##        also when more are thrown up than there is room for
##   godot --headless --path game --script res://tests/prod_perf/test_sound_and_parking.gd

var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, cond: bool, what: String) -> void:
	fails += int(not cond)
	print("%s %s %s" % ["PASS" if cond else "FAIL", id, what])


## The way without any shortcut.
func _long(b: SoundBank, cue: StringName, seed_v: int, slot: int, seq: int) -> StringName:
	var n := StringName(String(cue).strip_edges().to_lower())
	n = SoundBank.CUE_ALIASES.get(n, n)
	if b._entries.has(n) or not b._variants.has(n):
		return n
	var l: Array = b._variants[n]
	return n if l.is_empty() else (l[0] if l.size() == 1 else l[RealmRng.draw_int_range(seed_v, slot, RealmRng.STREAM_CNT_TEXT, RealmRng.hash_string(String(n)), seq, 0, l.size() - 1)])


func _run() -> void:
	await _sounds()
	await _parking()
	_log()
	_dust()
	print("SOUND AND PARKING: %d failed" % fails)
	quit(mini(fails, 1))


func _sounds() -> void:
	var b := SoundBank.new()
	root.add_child(b)
	b.setup()
	await process_frame
	var names: Array = b._entries.keys() + b._variants.keys() + SoundBank.CUE_ALIASES.keys()
	var wrong: Array = []
	var asked := 0
	for n: StringName in names:
		for w: StringName in [n, StringName(String(n).to_upper()), StringName(" " + String(n) + " ")]:
			for seq in 3:
				asked += 1
				if b.resolve_cue_name(w, 11, 0, seq) != _long(b, w, 11, 0, seq):
					wrong.append(w)
	_ok("SA1", asked > 500 and wrong.is_empty(), "%d ways of writing %d names, %d resolved otherwise %s" % [asked, names.size(), wrong.size(), wrong.slice(0, 4)])

	b.cue_cooldown_sec = 0.0
	b.trim_db = {"ui_click": -3.0}
	wrong = []
	var kinds := {}
	var rows := 0
	for n: StringName in b._entries.keys():
		var e: Dictionary = b._entries[n]
		if int(kinds.get(e.get("kind", ""), 0)) >= 25:
			continue
		kinds[e.get("kind", "")] = int(kinds.get(e.get("kind", ""), 0)) + 1
		var first := b.play_3d(n, Vector3.ONE, &"SFX", 5, 0)
		var p1 := b._pool_3d[int(first["player_index"])]
		var was := [first["resolved_name"], first["path"], first["source"], p1.stream, p1.volume_db]
		var again := b.play_3d(n, Vector3.ONE, &"SFX", 5, 0)
		var p2 := b._pool_3d[int(again["player_index"])]
		rows += 1
		if was != [again["resolved_name"], again["path"], again["source"], p2.stream, p2.volume_db] or first["resolved_name"] != _long(b, n, 5, 0, int(first["slot_seq"])):
			wrong.append(n)
	_ok("SA2", rows > 40 and wrong.is_empty(), "%d sounds of kinds %s twice, %d other the second time %s" % [rows, kinds, wrong.size(), wrong.slice(0, 4)])

	b.clear_slot_logs()
	var want: Array = []
	var good := true
	for i in SoundBank.MAX_HISTORY_PER_SLOT * 2 + 7:
		want.append(int(b.play_3d(&"ui_click", Vector3.ONE)["slot_seq"]))
		if i in [0, SoundBank.MAX_HISTORY_PER_SLOT - 1, SoundBank.MAX_HISTORY_PER_SLOT, SoundBank.MAX_HISTORY_PER_SLOT * 2 + 6]:
			var got := b.history_for_slot(0).map(func(d: Dictionary) -> int: return int(d["slot_seq"]))
			good = good and got == want.slice(maxi(0, want.size() - SoundBank.MAX_HISTORY_PER_SLOT))
	_ok("SA3", good, "the last %d played, the oldest first, at four lengths of the log" % SoundBank.MAX_HISTORY_PER_SLOT)

	var v0 := b._pool_3d[int(b.play_3d(&"ui_click", Vector3.ONE)["player_index"])].volume_db
	b.trim_db = {"ui_click": -9.0}
	var v1 := b._pool_3d[int(b.play_3d(&"ui_click", Vector3.ONE)["player_index"])].volume_db
	b.trim_db = {}
	var v2 := b._pool_3d[int(b.play_3d(&"ui_click", Vector3.ONE)["player_index"])].volume_db
	_ok("SA4", is_equal_approx(v0, -3.0) and is_equal_approx(v1, -9.0) and is_zero_approx(v2), "-3, -9 and 0 dB are heard as %.1f, %.1f, %.1f" % [v0, v1, v2])
	b.free()


func _tone() -> AudioStreamWAV:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = 22050
	var d := PackedByteArray()
	d.resize(22050 * 2 * 60)
	s.data = d
	return s


func _player(up: Node, playing: bool) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = _tone()
	up.add_child(p)
	if playing:
		p.play()
	return p


func _state(w: Node) -> Array:
	var out: Array = []
	for n: Node in [w] + w.find_children("*", "", true, false):
		var g: Array = n.get_groups().filter(func(x: StringName) -> bool: return not String(x).begins_with("_"))
		g.sort()
		out.append([w.get_path_to(n), n.process_mode, n.can_process(), g, n.get("visible"), n.get("current"), n.get("enabled"), n.get("stream_paused"), n.get("playing")])
	return out


func _parking() -> void:
	var w := Node3D.new()
	root.add_child(w)
	var always := Node3D.new()
	always.process_mode = Node.PROCESS_MODE_ALWAYS
	always.add_to_group(&"a_group")
	w.add_child(always)
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.make_current()
	w.add_child(WorldEnvironment.new())
	var layer := CanvasLayer.new()
	w.add_child(layer)
	var hidden := CanvasLayer.new()
	hidden.visible = false
	w.add_child(hidden)
	var on := _player(w, true)
	var on2 := _player(always, true)
	var held := _player(w, true)
	var off := _player(w, false)
	await create_timer(0.5, true).timeout
	held.stream_paused = true                 # (a sound sounds from the next step on; only then can it be held)
	await create_timer(0.2, true).timeout
	var was := _state(w)
	var at0 := on.get_playback_position()
	var was_held := held.stream_paused
	WorldParking.park(w)
	await create_timer(0.3, true).timeout
	var at1 := on.get_playback_position()
	var b1 := on2.get_playback_position()
	await create_timer(1.0, true).timeout
	var quiet := on.get_playback_position() == at1 and on2.get_playback_position() == b1
	paused = true
	await process_frame
	paused = false
	await create_timer(0.5, true).timeout
	_ok("PK2", on.stream_paused and on2.stream_paused and on.get_playback_position() == at1 and on2.get_playback_position() == b1, "after the menu it is as silent as before (%.2f, %.2f s)" % [on.get_playback_position(), on2.get_playback_position()])
	off.play()
	var added := _player(w, true)
	var added2 := Node3D.new()
	added2.process_mode = Node.PROCESS_MODE_ALWAYS
	added2.add_to_group(&"a_group")
	w.add_child(added2)
	WorldParking.park_added(w, [added, added2])
	await create_timer(0.4, true).timeout
	_ok("PK3", added.get_playback_position() < 0.1 and off.get_playback_position() < 0.1, "a sound begun there waits (%.2f, %.2f s)" % [added.get_playback_position(), off.get_playback_position()])
	off.stop()
	added.free()
	var gone := get_nodes_in_group(&"a_group").is_empty()
	WorldParking.unpark(w)
	var back := _state(w)
	var extra: Array = back.filter(func(r: Array) -> bool: return r[0] == w.get_path_to(added2))
	back = back.filter(func(r: Array) -> bool: return r[0] != w.get_path_to(added2))
	var other: Array = []
	for i in mini(was.size(), back.size()):
		if was[i] != back[i]:
			other.append([was[i], back[i]])
	_ok("PK4", gone and was.size() == back.size() and other.is_empty() and extra.size() == 1 and extra[0][1] == Node.PROCESS_MODE_ALWAYS and extra[0][3] == [&"a_group"], "%d nodes, other than before: %s" % [was.size(), other])
	await create_timer(0.5, true).timeout
	var at2 := on.get_playback_position()
	_ok("PK1", quiet and at0 > 0.0 and was_held and at2 > at1 and at2 < at1 + 1.0 and held.stream_paused and not off.playing, "silent: %s; it stopped at %.2f s and went on to %.2f s; the held one is held: %s" % [quiet, at1, at2, held.stream_paused])
	w.free()


func _log() -> void:
	var br := WorldAudioBridge.new()
	var good := true
	var most := WorldAudioBridge.MAX_BRIDGE_LOG
	for i in most * 2 + 9:
		br._push_event_log({"n": i} as Dictionary)
		if i in [0, most - 1, most, most * 2 - 1, most * 2, most * 2 + 8]:
			good = good and br.event_log().map(func(d: Dictionary) -> int: return int(d["n"])) == range(maxi(0, i + 1 - most), i + 1)
	br.clear_event_log()
	br._push_event_log({"n": 1} as Dictionary)
	_ok("LG1", good and br.event_log().size() == 1, "the last %d, the oldest first, at six lengths; and anew after it was emptied" % most)
	br.free()


## The dust as a list of crumbs: a full one lets its oldest go, each step moves every one.
class PlainDust:
	var cubes: Array[Dictionary] = []
	var puffs := 0

	func puff(at: Vector3, back: Vector3, kind: StringName, strength: float) -> void:
		var s: Array = HoofDust.KINDS[kind]
		var cols: Array = s[0]
		var side := Vector3(back.z, 0.0, -back.x)
		puffs += 1
		for i in clampi(roundi(float(s[1]) * clampf(strength, 0.4, 1.3)), 1, HoofDust.PUFF_MAX):
			if cubes.size() >= HoofDust.MAX_CUBES:
				cubes.pop_front()
			var ang := HoofDust.GOLDEN_ANGLE * float(i + puffs * 3)
			var spread := 0.35 + 0.65 * float((i * 5 + puffs) % 7) / 6.0
			var dir := (back * (0.6 + 0.4 * cos(ang)) + side * sin(ang) * spread).normalized()
			var life := float(s[4]) * (0.8 + 0.4 * float((i * 3 + puffs) % 5) / 4.0)
			cubes.append({"pos": at + Vector3(0.0, HoofDust.VOXEL * (0.6 + 0.5 * float(i % 4)), 0.0) + dir * (0.04 + 0.12 * spread),
				"vel": dir * float(s[3]) * strength * (0.7 + 0.3 * spread) + Vector3(0.0, float(s[5]) * strength * (0.6 + 0.4 * spread), 0.0),
				"life": life, "size": float(s[2]) * (0.5 + 0.5 * float((i * 5 + puffs) % 6) / 5.0) * HoofDust.VOXEL,
				"color": HoofDust._tone(Color.html(String(cols[i % cols.size()]))), "grav": 2.2 if kind == &"turf" else 0.7})

	func step(dt: float) -> void:
		var kept: Array[Dictionary] = []
		for c: Dictionary in cubes:
			c["life"] = float(c["life"]) - dt
			if float(c["life"]) <= 0.0:
				continue
			var v: Vector3 = (c["vel"] as Vector3) * (1.0 - minf(1.0, 3.2 * dt))
			v.y -= float(c["grav"]) * dt
			c["vel"] = v
			c["pos"] = (c["pos"] as Vector3) + v * dt
			kept.append(c)
		cubes = kept


func _dust() -> void:
	var d := HoofDust.new()
	var plain := PlainDust.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var other := 0
	var looked := 0
	var fullest := 0
	for t in 900:
		var many := 4 if t % 300 > 200 else 1 if t % 5 == 0 else 0      # four horses at the gallop, now and then
		for m in many:
			var a := rng.randf() * TAU
			var kind: StringName = HoofDust.KINDS.keys()[rng.randi() % HoofDust.KINDS.size()]
			var at := Vector3(rng.randf() * 90.0, rng.randf() * 9.0, rng.randf() * 90.0)
			var hard := rng.randf_range(0.3, 1.4)
			d.puff(at, Vector3(sin(a), 0.0, cos(a)), kind, hard)
			plain.puff(at, Vector3(sin(a), 0.0, cos(a)), kind, hard)
		var dt := rng.randf_range(0.005, 0.05)
		d.step(dt)
		plain.step(dt)
		fullest = maxi(fullest, d.live_cubes())
		other += int(d.live_cubes() != plain.cubes.size())
		for i in mini(d.live_cubes(), plain.cubes.size()):
			var c: Dictionary = plain.cubes[i]
			looked += 1
			if d._pos[i].distance_to(c["pos"]) > 0.001 or not is_equal_approx(d._size[i], float(c["size"])) or not d._col[i].is_equal_approx(c["color"]) or absf(d._life[i] - float(c["life"])) > 0.0001:
				other += 1
	_ok("HD1", looked > 10000 and other == 0 and fullest > 150, "%d crumbs over 900 steps, %d at once, %d other than in the plain list" % [looked, fullest, other])
	d.free()

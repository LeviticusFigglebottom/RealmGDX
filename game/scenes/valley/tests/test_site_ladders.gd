extends SceneTree
## The ladders between the levels of a dungeon are climbed (ClimbLine, LineClimb), in real levels of the kinds that have them:
##   LA1 every ladder link has its two ladders, the rungs where the hands go, free in front of them, and the level passes its walk
##   LA2 he walks over the edge of a shaft, goes down it to its foot, and there the key leads on; he can climb out again
##   LA4 dropped a hand over the floor a metre before a ladder that leads up, stick at rest, he stays where he landed, and
##       takes it when he walks at it
##   LA3 where a ladder leads up he takes it by walking at it, climbs to its end, and there the key leads on
##   LA5, LA6 the same down and up on the rigging of the Widow's Light, a place laid out by hand
##   LA7 what he climbs in a shaft is heard as iron, hold by hold
## Planted (`-- --plant=bare`): no ClimbLine is placed. LA2, LA3 and LA7 red.
## godot --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_site_ladders.gd

const S := 1.0 / 16.0
const SLOT := 1
const Rig := preload("res://world/dungeons/tests/ws8b_barrow_rig.gd")
var _p := 0
var _f := 0
var hero: RigActor
var sd: ValleySiteDungeons


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _phys(n: int) -> void:
	for i in n:
		await physics_frame


func _go(to: Vector3, n: int, until: Callable) -> bool:
	for i in n:
		var d := to - hero.global_position
		d.y = 0.0
		hero.move_dir = d.normalized() if d.length() > 0.05 else Vector3.ZERO
		await physics_frame
		if bool(until.call()):
			return true
	return false


func _run() -> void:
	var plant := OS.get_cmdline_user_args().has("--plant=bare")
	var n := 0
	var bad: Array[String] = []
	var plan := {}
	for s in 3:
		var rec := SiteDungeonRecord.from_dict({site_id = "ladders_%d" % s, seed = 7000 + s * 131, kind = "sewer", tier = 3, size = "delve"})
		rec["size"] = "delve"
		var p := SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({}))
		for lv in (p.levels as Array).size():
			var b := SiteDungeonBuilder.build_level(p, lv)
			var walk := SiteDungeonWalk.lint(b, p, lv, {})
			if not bool(walk.ok):
				bad.append("%d/%d walk %s" % [s, lv, str(walk.get("errors", [])).left(200)])
			for l: Dictionary in b.ladders:
				n += 1
				var vol := b.volume as VoxelVolume
				var face: Vector3 = l.face
				var foot: Vector3 = l.foot
				var top: Vector3 = l.top
				var y := foot.y + 4.0
				while y < top.y - 0.5:
					var c := Vector3i((Vector3(foot.x, y + 0.5, foot.z) + face * 0.5).floor())
					if c.y < 0:
						y += 4.0
						continue
					if vol.get_voxel(c.x, c.y, c.z) == 0:
						bad.append("%d/%d a rung missing at %s" % [s, lv, str(c)])
						break
					for k in range(1, 11):
						var f := Vector3i((Vector3(foot.x, y + 0.5, foot.z) - face * (k - 0.5)).floor())
						if vol.get_voxel(f.x, f.y, f.z) != 0:
							bad.append("%d/%d not free at %s" % [s, lv, str(f)])
							k = 99
							break
					y += 4.0
				if top.y - foot.y < 28.0:
					bad.append("%d/%d only %.1f m high" % [s, lv, (top.y - foot.y) * S])
		if plan.is_empty():
			plan = p
	_ok("LA1", n >= 6 and bad.is_empty(), "%d ladders; %s" % [n, str(bad.slice(0, 6))])

	var vs := DelveBotRun.boot("")
	var v := Node3D.new()
	root.add_child(v)
	var w := DelveBotWorld.new()
	v.add_child(w)
	w.setup(vs)
	(plan.occupants as Dictionary)["packs"] = []      # nobody strikes him off it: this is about the ladder
	var light := SitePresetProof.plan_for("widows_light")
	(light.occupants as Dictionary)["packs"] = []
	w.set_sites([{site_id = String(plan.site_id), plan = plan, slot = SLOT}, {site_id = String(light.site_id), plan = light, slot = SLOT + 1}])
	hero = Rig.hero(v, 0, 9001)
	hero.set_physics_process(true)
	var holds := {}
	hero.noise.connect(func(kind: StringName, _at: Vector3) -> void:
		if String(kind).begins_with("rung_"):
			holds[kind] = int(holds.get(kind, 0)) + 1)
	sd = w.site_dungeons
	await _climbs(w, SLOT, 0, 1, ["LA2", "LA3", "LA4"], plant)
	var upper := -1
	var under := -1                                 # (a tower counts its levels upward: the one under is not always the next)
	for k: Dictionary in light.links:
		if String(k.kind) == "ladder":
			upper = int(k.from_level)
			under = int(k.to_level)
	sd.unmount(SLOT)
	await _climbs(w, SLOT + 1, upper, under, ["LA5", "LA6", ""], plant)
	_ok("LA7", holds.size() == 1 and int(holds.get(&"rung_iron", 0)) > 12, "the shafts' rungs are heard as iron: %s" % [holds])
	print("SUMMARY test_site_ladders: %d passed, %d failed" % [_p, _f])
	w.release()
	v.queue_free()
	await _phys(3)
	quit(int(_f > 0))


## Down the ladder of level `upper` and up the one of level `under`; `ids` the rows: down, up, dropped before it.
func _climbs(w: DelveBotWorld, slot: int, upper: int, under: int, ids: Array, plant: bool) -> void:
	for down: bool in [true, false]:
		for _wait in 180:                            # he may still be climbing out over an edge from the row before: it would carry him on
			if hero.climb.is_empty() and hero.on_line == null:
				break
			await physics_frame
		var level := upper if down else under
		w.mount(slot, level)
		sd = w.site_dungeons
		var best: Variant = (sd.state(slot) as Dictionary).get("bestiary", null)
		if best is DungeonBestiary:
			(best as DungeonBestiary).hold_still = true
		var line: Array = []
		for l2: Array in sd.state(slot).get("lines", []):
			if (l2[0] as ClimbLine).top_out == down:
				line = l2
		var id := String(ids[0 if down else 1])
		if line.is_empty():
			_ok(id, false, "no ladder in level %d of the slot (%s)" % [level, str(sd.state(slot).get("site_id", ""))])
			continue
		var c := line[0] as ClimbLine
		if plant:
			c.remove_from_group(ClimbLine.GROUP)
		var out := c.global_basis.z
		var start := c.at(c.high, -0.9) if down else c.at(0.0, 1.7)        # out of its reach: he walks up to it, he does not fall onto it
		hero.global_position = start + Vector3(0.0, 0.1, 0.0)
		hero.velocity = Vector3.ZERO
		hero.move_dir = Vector3.ZERO
		await _phys(20)
		var on := func() -> bool: return hero.on_line != null
		var toward := start + (out if down else -out) * 3.0
		print("   he stands at %s of the ladder (up, aside, out), on the floor: %s, high %.2f, top_out %s" % [str(c.of(hero.global_position)), hero.is_on_floor(), c.high, c.top_out])
		var took: bool = await _go(toward, 240, on)
		print("   after walking at it: %s, move_dir %s; state %s, down %s, yielded %s, the ladder known %s seen %s" % [str(c.of(hero.global_position)), str(hero.move_dir), hero.fsm.state, hero.is_down(), hero.yielded, c.is_in_group(ClimbLine.GROUP), c.is_visible_in_tree()])
		# up is toward the ladder, down is away from it
		var arrived: bool = await _go(hero.global_position + (out if down else -out) * 30.0, 60 * 12, func() -> bool: return sd.climbed_to(slot, hero.global_position) != "")
		await _phys(2)
		var use := sd.nearest_use(slot, hero.global_position)
		var leads := int(sd.link_target(slot, String(use.get("id", ""))).get("level", -1)) if String(use.get("kind", "")) == "link" else -1
		var back := true
		if down:
			back = await _go(hero.global_position - out * 30.0, 60 * 14, func() -> bool: return hero.on_line == null and hero.is_on_floor() and hero.global_position.y > c.at(c.high).y - 0.2)
		_ok(id, took and arrived and leads == (under if down else upper) and back, "level %d: takes it %s, reaches its end %s, the key there leads to level %d%s" % [level, took, arrived, leads, ", and out again %s" % back if down else ""])
		if not down and not plant and String(ids[2]) != "":
			hero.on_line = null
			var drop := c.at(0.0, 1.0)
			hero.global_position = drop + Vector3(0.0, 0.1, 0.0)
			hero.velocity = Vector3.ZERO
			hero.move_dir = Vector3.ZERO
			await _phys(20)
			var lies := c.of(hero.global_position)
			var still := absf(lies.y) < 0.1 and absf(lies.z - 1.0) < 0.1
			var again: bool = await _go(drop - out * 3.0, 240, on)
			var what := "dropped a metre before it he stands at %s (up, aside, out), stays there %s, takes it after %s" % [str(lies), still, again]
			_ok(String(ids[2]), still and again, what)

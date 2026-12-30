extends SceneTree
## Nobody stands with his nose to a shut door (QA, 24 December: the troll of a mine stood 0.85 m behind his own locked door, idle,
## and was struck at through it two hundred times).
##   BD1 as the levels are laid, nobody stands within two metres of a shut door, gate or seal
##   BD2 the hero tries a locked door for 12 s and whoever is behind it knows: he waits two metres back or more, and faces it
## Planted: BP1 one set down before a door is told; BP2 without the rule he comes up to the wood.
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_by_the_door.gd

const SLOT := 1
const KINDS := ["crypt", "catacomb", "mine", "ruin_hideout", "sewer", "delve_hold", "oubliette", "cult_shrine"]
const DT := 0.05

var _pass := 0
var _fail := 0


func _ok(id: String, cond: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if cond else "FAIL", id, what])
	_pass += int(cond)
	_fail += int(not cond)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


## How far `p` is, in metres on the flat, from the shut thing `bl` of the level.
static func _off(built: Dictionary, bl: Dictionary, c: Vector3) -> float:
	var o := Vector3(built.origin as Vector3i)
	var lo := Vector3(bl.lo as Vector3i) - o
	var hi := Vector3(bl.hi as Vector3i) - o
	if absf(c.y - lo.y) > 24.0:
		return INF
	return Vector2(c.x - clampf(c.x, lo.x, hi.x), c.z - clampf(c.z, lo.z, hi.z)).length() / 16.0


func _run() -> void:
	var vs := DelveBotRun.boot("")
	var knobs := DungeonRoster.resolve_knobs({})
	var near: Array = []
	var foes := 0
	var doors := 0
	var met: Array = []
	var bare: Array = []
	for k: String in KINDS:
		var plan := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "bd_" + k, seed = 4100 + k.length() * 7, kind = k, tier = 3, biome = "mixed_forest"}), knobs)
		var w := DelveBotWorld.new()
		root.add_child(w)
		w.setup(vs)
		w.set_sites([{site_id = plan.site_id, plan = plan, slot = SLOT}])
		w.mount(SLOT, 0)
		var sd := w.site_dungeons
		var st: Dictionary = sd.state(SLOT)
		var best := st.bestiary as DungeonBestiary
		var shut: Array = (st.built as Dictionary).get("blockers", [])
		doors += shut.size()
		for r: Dictionary in best.occupants:
			foes += 1
			for bl: Dictionary in shut:
				if _off(st.built, bl, Vector3(r.home)) < 2.0:
					near.append("%s %s %.1f m from %s" % [k, r.id, _off(st.built, bl, Vector3(r.home)), bl.id])
		if met.is_empty():
			var got := _tries(w, sd, st, best, shut)
			if not got.is_empty():
				met.append("%s: %s" % [k, got.say])
				if float(got.off) < 2.0 or not bool(got.faces):
					near.append("behind the door: " + String(got.say))
				DungeonBestiary.stands_back = false
				var p := _tries(w, sd, st, best, shut)
				DungeonBestiary.stands_back = true
				bare.append(float(p.get("off", INF)))
		w.release()
		root.remove_child(w)
		w.free()
	_ok("BD1", near.is_empty() and foes > 8 and doors >= 3, "%d foes on 8 levels with %d shut doors: none within two metres of one %s" % [foes, doors, near])
	_ok("BP1", SiteDungeonOccupants._by_a_door(Vector3i(10, 0, 10), [[Vector3(4, 0, 20), Vector3(28, 40, 24)]]) and not SiteDungeonOccupants._by_a_door(Vector3i(10, 0, 70), [[Vector3(4, 0, 20), Vector3(28, 40, 24)]]),
		"planted: one before a door is told, one four metres off is not")
	_ok("BD2", not met.is_empty() and not near.any(func(t: String) -> bool: return t.begins_with("behind")), "he tries the lock and they wait back from it: %s" % [met])
	_ok("BP2", not bare.is_empty() and bare.min() < 2.0, "planted: without the rule one comes up to the wood (%s m)" % [bare])
	vs.release()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_pass, _pass + _fail, _fail])
	quit(0 if _fail == 0 else 1)


## The hero 0.9 m before a shut door with a foe's room behind it, 12 s: {off, faces, say} of that foe; {} where no door is so.
func _tries(w: Node3D, sd: ValleySiteDungeons, st: Dictionary, best: DungeonBestiary, shut: Array) -> Dictionary:
	for bl: Dictionary in shut:
		if String(bl.kind) == "secret":
			continue
		var o := Vector3((st.built as Dictionary).origin as Vector3i)
		var mid := (Vector3(bl.lo as Vector3i) + Vector3(bl.hi as Vector3i)) * 0.5 - o
		mid.y = float((bl.lo as Vector3i).y) - o.y
		var thin_x := (bl.hi as Vector3i).x - (bl.lo as Vector3i).x < (bl.hi as Vector3i).z - (bl.lo as Vector3i).z
		var n := Vector3(1, 0, 0) if thin_x else Vector3(0, 0, 1)
		for side: float in [1.0, -1.0]:
			var here := mid + n * side * 18.0
			var there := mid - n * side * 70.0
			var at := best.paths.graph.get_point_position(best.paths._near(there))
			if at.distance_to(there) > 14.0 or not best.wall_between(at, here):
				continue
			var rec := {}
			for r: Dictionary in best.occupants:
				if bool(r.alive) and not bool(r.get("lurk", false)) and not r.has("db_boss"):
					rec = r
					break
			if rec.is_empty():
				return {}
			var mat := StandardMaterial3D.new()
			var hero := RigWorld.spawn_actor(w, best.cell_to_world(here), 0.0, mat, mat, {}, &"blade", 90002)
			hero.slot = 0
			hero.set_physics_process(false)
			var rows := [{slot = 0, actor = hero, untouchable = false}]
			var home := Vector3(rec.home)
			rec.cell = at
			rec.home = at                              # it lives four metres behind the door
			rec.erase("way")
			var off := INF
			var t := 0.0
			while t < 12.0:
				t += DT
				rec.awake = true
				rec.hurt_by_slot = 0               # it hears the lock tried, all the while
				rec["lost_t"] = -1.0
				best.tick_combat(DT, rows)
				hero.vitals.reset()
				off = minf(off, _off(st.built, bl, Vector3(rec.cell)))
			var to := here - Vector3(rec.cell)
			var faces := absf(angle_difference(float(rec.yaw), atan2(to.x, to.z))) < 0.7 or off > 6.0
			w.remove_child(hero)
			hero.free()
			rec.home = home
			rec.cell = home
			if off > 8.0:
				continue                              # it never came near this door: another
			return {off = off, faces = faces, say = "%s nearest %.1f m from %s, %s" % [rec.id, off, bl.id, "facing it" if faces else "turned away"]}
	return {}

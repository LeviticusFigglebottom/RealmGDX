extends SceneTree
## Who may be locked on to: a foe the hero can see (LockOnTargeter). QA's audit 8: the troll behind its locked door was
## offered, and the player struck the door two hundred times.
##   LS1  a wall between: not taken by the key, by a switch, nor when the locked one falls
##   LS2  the same with the wall gone: taken, each time
##   LS3  a pillar passes between: the lock holds for a second; behind a wall for good it is let go
##   LS4  every shut door and seal of every kind of site: nobody behind it is offered (a gate of bars one sees through)
##   LS5  ... and with them open somebody there is
## Run: godot --headless --path game --script res://actors/player/tests/test_lock_sight.gd [-- --kinds=delve_hold,sewer]

const S := 1.0 / 16.0

var _n := 0
var _bad := 0
var _rows: Array[Dictionary] = []


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, cond: bool, what: String) -> void:
	_n += 1
	_bad += int(not cond)
	print("  [%s] %s %s" % ["PASS" if cond else "FAIL", id, what])


func rows(_slot: int) -> Array:
	return _rows


func _foe(id: String, at: Vector3, tall := 1.8) -> Dictionary:
	return {id = id, point = at + Vector3(0.0, tall * 0.6, 0.0), height = tall, valid = true}


func _run() -> void:
	var space := root.get_world_3d().direct_space_state
	for walled: bool in [true, false]:
		var wall: StaticBody3D = null
		if walled:
			wall = _wall(Vector3(8.0, 4.0, 0.2), Vector3(0.0, 2.0, 2.0))
		await physics_frame
		await physics_frame
		var got := _tries(space)
		var id := "LS1" if walled else "LS2"
		for k: String in got:
			_ok(id, bool(got[k]) != walled, "%s, %s: %s" % ["a wall between" if walled else "nothing between", k, "taken" if got[k] else "not taken"])
		if wall != null:
			wall.free()
	await _pillar(space)
	await _doors(space)
	print("LOCK SIGHT: %d of %d" % [_n - _bad, _n])
	quit(1 if _bad > 0 else 0)


func _wall(size: Vector3, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	body.add_child(cs)
	body.position = at
	root.add_child(body)
	return body


## `b` stands beyond the wall (z = 2), `a` on this side of it, to his left.
const HERO := Vector3.ZERO
const EYE := Vector3(0.0, 1.4, 0.0)
func _tries(space: PhysicsDirectSpaceState3D) -> Dictionary:
	var out := {}
	var b := _foe("b", Vector3(0.0, 0.0, 3.0), 3.0)
	var a := _foe("a", Vector3(1.0, 0.0, 1.5))
	var lock := LockOnTargeter.new(0)
	lock.add_provider(Callable(self, &"rows"))
	_rows = [b]
	out["by the key"] = lock.acquire(self, HERO, EYE, Vector3.BACK, space, [])
	lock.clear()
	_rows = [a, b]
	lock.acquire(self, HERO, EYE, Vector3.BACK, space, [])
	if lock.target_id != "a":                                    # (with nothing between, the middle one may come first)
		lock.clear()
		lock._set_target(a)
	lock.switch_target(self, 1.0, HERO, EYE, space, [])
	out["by a switch"] = lock.target_id == "b"
	lock.clear()
	lock._set_target(a)
	a.valid = false
	lock.update(1.0 / 60.0, self, HERO, EYE, space, [])
	out["as the locked one falls"] = lock.target_id == "b"
	return out


func _pillar(space: PhysicsDirectSpaceState3D) -> void:
	_rows = [_foe("b", Vector3(0.0, 0.0, 5.0))]
	var lock := LockOnTargeter.new(0)
	lock.add_provider(Callable(self, &"rows"))
	await physics_frame
	lock.acquire(self, HERO, EYE, Vector3.BACK, space, [])
	var had := lock.has_target()
	var post := _wall(Vector3(0.6, 4.0, 0.6), Vector3(0.0, 2.0, 2.0))
	await physics_frame
	await physics_frame
	for i in 60:
		lock.update(1.0 / 60.0, self, HERO, EYE, space, [])
	var held := lock.has_target()
	for i in 60:
		lock.update(1.0 / 60.0, self, HERO, EYE, space, [])
	_ok("LS3", had and held and not lock.has_target(), "a pillar between: locked %s, after a second %s, after two %s" % [had, held, lock.has_target()])
	post.free()


func _doors(space: PhysicsDirectSpaceState3D) -> void:
	var kinds: Array = (ThemeData.table("dungeons/kinds.json").kinds as Dictionary).keys()
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--kinds="):
			kinds = Array(a.substr(8).split(","))
	var asked := {}
	var offered := {}
	var opened := {}
	for kind: String in kinds:
		var rec := SiteDungeonRecord.from_dict({site_id = "leaf_%s" % kind, seed = 7131, kind = kind, tier = 2})
		var p := SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({}))
		for lv in (p.levels as Array).size():
			var built := SiteDungeonBuilder.build_level(p, lv)
			if (built.get("blockers", []) as Array).is_empty():
				continue
			var vol: VoxelVolume = built.volume
			for shut: bool in [true, false]:
				if not shut:
					for bk: Dictionary in built.blockers:
						ValleySiteDungeons.clear_blocker(built, String(bk.id))
				var body := StaticBody3D.new()
				ValleySiteDungeons._as_shape(body, 0, vol.build_collision(Vector2i.ZERO, Vector2i(vol.get_size().x, vol.get_size().z), S, Vector3.ZERO))
				root.add_child(body)
				await physics_frame
				await physics_frame
				for bk: Dictionary in built.blockers:
					_leaf(space, bk, built.get("origin", Vector3i.ZERO), "%s/L%d" % [kind, lv], asked, offered if shut else opened, shut)
				body.free()
	for k: String in asked:
		var through: Array = offered.get(k, [])
		var what := "%s: asked %d times, offered through it %d, with it open %d %s" % [k, asked[k], through.size(), (opened.get(k, []) as Array).size(), through.slice(0, 4)]
		if k in ["gate", "valve"]:
			print("  (bars) ", what)
			continue
		_ok("LS4", through.is_empty(), what)
		_ok("LS5", (opened.get(k, []) as Array).size() > 0, "%s open" % k)
	_ok("LS4", not asked.is_empty(), "%d kinds of site" % kinds.size())


func _leaf(space: PhysicsDirectSpaceState3D, bk: Dictionary, o: Vector3i, name: String, asked: Dictionary, got: Dictionary, count: bool) -> void:
	var lo := Vector3((bk.lo as Vector3i) - o)
	var hi := Vector3((bk.hi as Vector3i) - o)
	var out := Vector3(1, 0, 0) if hi.x - lo.x < hi.z - lo.z else Vector3(0, 0, 1)
	var mid := Vector3((lo.x + hi.x) * 0.5, lo.y, (lo.z + hi.z) * 0.5)
	var half := absf((hi - lo).dot(out)) * 0.5
	var lock := LockOnTargeter.new(0)
	var k := String(bk.kind)
	for side: float in [1.0, -1.0]:
		for from: float in [0.4, 1.2, 2.5]:
			for off: float in [0.3, 0.75, 1.5]:
				for tall: float in [0.9, 1.8, 3.0]:
					var hero := (mid + out * side * (half + from * 16.0)) * S
					var foes: Array[Dictionary] = [_foe("foe", (mid - out * side * (half + off * 16.0)) * S, tall)]
					if count:
						asked[k] = int(asked.get(k, 0)) + 1
					if not lock.pick(foes, hero, hero + EYE, -out * side, space, []).is_empty():
						if not got.has(k):
							got[k] = []
						got[k].append("%s %s from %.1f m, %.2f m behind, %.1f m tall, the leaf %s m" % [name, bk.id, from, off, tall, (hi - lo) * S])

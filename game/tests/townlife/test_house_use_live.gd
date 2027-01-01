extends SceneTree
## Cloud CT (the lead, 31 December: "name one seed, preset and house for each form that stands in a journey from New Journey"; "use before form"):
## the houses house_census.gd names are the houses the journey has, and he walks into one of them and up its stairs.
##   HU1  New Journey by the menu's buttons: every house of a people's own form stands where the census says, in that form, used as it says
##        planted: a country laid by RegionDesign.make_plan(seed) alone, as older tools lay it, names houses this journey does not have
##   HU2  the inn in a people's form: there is a bar in it, and no home beside it has one
##   HU3  up its stairs by the move key, from before the door to the floor over the taproom
## Said plainly: the lens is turned along a way found in the grown voxels; the legs, the steps and the walls are the game's.
##   godot --headless --path game --script res://tests/townlife/test_house_use_live.gd [-- preset=old_empire] [seed=2]

const TD := preload("res://tests/townlife/town_drive.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const Journey := preload("res://world/settlement/tools/journey_country.gd")
const Craft := preload("res://world/grammar/voxel_craft.gd")

var fails := 0
var v: LivingValley


func _initialize() -> void:
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, detail])
	fails += 0 if good else 1


## {house's id: "form|use|x|z"} of a laid country.
static func houses(d: RegionDesign) -> Dictionary:
	var out := {}
	for st: Dictionary in d.sites:
		for p: Dictionary in st.get("parts", []):
			if String(p["kind"]) == "structure" and HouseFill.takes(String(p["type"])):
				var at: Vector2 = p["pos"]
				out[String(p["id"])] = "%s|%s|%.1f|%.1f" % [p["type"], p.get("use", "home"), at.x, at.y]
	return out


static func unlike(a: Dictionary, b: Dictionary) -> Array:
	var out: Array = []
	for id: String in a:
		if a[id] != b.get(id, ""):
			out.append([id, a[id], b.get(id, "no such house")])
	return out


## Whether a body whose half width is `half` voxels has air at `p`.
static func _free(data: PackedByteArray, sz: Vector3i, p: Vector3i, half: int) -> bool:
	var lay := sz.x * sz.z
	for dx: int in [-half, 0, half]:
		for dz: int in [-half, 0, half]:
			for up: int in [5, 9, 14, 20, 30]:
				if data[p.x + dx + sz.x * (p.z + dz) + lay * (p.y + up)] != 0:
					return false
	return true


## Whether there is floor under both his shoulders, no more than a tread higher or lower: not the open edge of a stair.
static func _borne(data: PackedByteArray, sz: Vector3i, p: Vector3i) -> bool:
	var lay := sz.x * sz.z
	for d: Vector2i in [Vector2i(-6, 0), Vector2i(6, 0), Vector2i(0, -6), Vector2i(0, 6)]:
		var held := false
		for y in range(maxi(p.y - 6, 1), p.y + 8):
			held = held or data[p.x + d.x + sz.x * (p.z + d.y) + lay * y] != 0
		if not held:
			return false
	return true


## The way through the grown house from inside its door to `to` (voxels): a body as wide as the hero (RigActor.RADIUS, 4.5), a step of 4 voxels,
## and by the middle of a way rather than along its edge, as one walks.
static func way(vol: VoxelVolume, fd: Array, to: Vector3i) -> Array[Vector3i]:
	var sz := vol.get_size()
	var data := vol.get_data()
	var lay := sz.x * sz.z
	var start := Vector3i(int(fd[0]), int(fd[1]), int(fd[2]) - 12)
	var from := {start: start}
	var done := {}
	var price := {start: 0}
	var at_cost: Array = [[start]]
	var cost := 0
	while cost < at_cost.size():
		var q: Array = at_cost[cost]
		if q.is_empty():
			cost += 1
			continue
		var c: Vector3i = q.pop_back()
		if done.has(c):
			continue
		done[c] = true
		if absi(c.y - to.y) <= 1 and Vector2(c.x - to.x, c.z - to.z).length() < 6.0:
			var out: Array[Vector3i] = [c]
			while from[c] != c:
				c = from[c]
				out.push_front(c)
			return out
		for d: Vector2i in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
			var x := c.x + d.x
			var z := c.z + d.y
			if x < 9 or z < 9 or x >= sz.x - 9 or z > int(fd[2]) - 6:
				continue
			for py in range(c.y + 4, c.y - 6, -1):
				if py > 0 and py + 31 < sz.y and data[x + sz.x * z + lay * (py - 1)] != 0 and data[x + sz.x * z + lay * py] == 0:
					var n := Vector3i(x, py, z)
					if not done.has(n) and _free(data, sz, n, 5):
						var next := cost + (1 if _free(data, sz, n, 7) else 6) + (0 if _borne(data, sz, n) else 9)
						while at_cost.size() <= next:
							at_cost.append([])
						(at_cost[next] as Array).append(n)
						if not price.has(n) or next < int(price[n]):
							price[n] = next
							from[n] = c
					break
	return []


func _run() -> void:
	var opt := {"preset": "old_empire", "seed": "2"}
	for a: String in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var sd := int(opt["seed"])
	var told := houses(Journey.lay(sd, String(opt["preset"])))
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(sd)
	var demo := RegionDesign.new()
	demo.setup(bel, sd, RegionDesign.make_plan(sd, [], 0, {}), true)
	var shown := houses(demo)
	demo = null
	bel = null
	await process_frame
	TD.FD.rooms = RoomsSwitch.NEW_JOURNEYS          # (the shared drivers begin with the rooms of the first games)
	var drive: RefCounted = TD.new(self, "house_use")
	await drive.boot("", sd, {"preset": opt["preset"]})
	v = drive.v
	var design: RegionDesign = SettlementServices.design_of(v)
	var here := houses(design)
	_ok("HU1", told.size() > 20 and unlike(told, here).is_empty() and unlike(here, told).is_empty(), "%s %d: the census names %d houses of the peoples' forms, the journey has them all" % [opt["preset"], sd, told.size()], unlike(told, here).slice(0, 4))
	_ok("HU1", not unlike(shown, here).is_empty(), "PLANTED: of %d houses of a country laid without the journey %d are not in it" % [shown.size(), unlike(shown, here).size()], unlike(shown, here).slice(0, 2))
	var part := {}
	var rec := {}
	for r: Dictionary in design.settlement_recs:
		for b: Dictionary in r["buildings"]:
			var p := SettlementDoors.part_of(design, b)
			if part.is_empty() and String(p.get("use", "")) in ["inn", "tavern"] and not (HouseFill.rows()[p["type"]].get("floors", []) as Array).is_empty():
				part = p
				rec = b
	_ok("HU2", not part.is_empty(), "an inn in a people's own form, with a floor over it, stands in this country", part.get("id", ""))
	if not part.is_empty():
		await _inn(drive, part, rec)
	print("HOUSE USE LIVE: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	await drive.finish()
	quit(0 if fails == 0 else 1)


func _inn(drive: RefCounted, part: Dictionary, rec: Dictionary) -> void:
	var ctx: Dictionary = (part.get("style", {}) as Dictionary).merged({"rooms": part["rooms"], "use": part["use"]})
	var g := Craft.new().grow_structure(String(part["type"]), int(part["seed"]), ctx)
	var things: Array = g["meta"].get("filled", [])
	_ok("HU2", things.any(func(s: Array) -> bool: return s[0] in ["bar", "casks"]), "%s, %s used as an %s: there is a bar in it" % [part["id"], part["type"], part["use"]], things.map(func(s: Array) -> String: return s[0]))
	var plain := Craft.new().grow_structure(String(part["type"]), int(part["seed"]), ctx.merged({"use": "home"}, true))
	_ok("HU2", not (plain["meta"].get("filled", []) as Array).any(func(s: Array) -> bool: return s[0] in ["bar", "casks"]), "the same house as a home has none")
	var up: Array = things.filter(func(s: Array) -> bool: return s[0] == "stairs")
	var vol: VoxelVolume = g["vol"]
	var y0 := int(g["meta"]["y0"])
	var pts := way(vol, g["meta"]["front_door"], Vector3i(int(up[0][1]), int(up[0][3]) + y0, int(up[0][2])))
	_ok("HU3", pts.size() > 10, "a way leads from its door up to the floor over the taproom", pts.size())
	if pts.is_empty():
		return
	var xf := RegionSites.part_xf(part)
	var sz := vol.get_size()
	var world := func(p: Vector3i) -> Vector3: return xf * (Vector3(p.x + 0.5 - sz.x * 0.5, p.y - y0, p.z + 0.5 - sz.z * 0.5) / 16.0)
	var fd: Array = g["meta"]["front_door"]
	var out: Vector3 = world.call(Vector3i(int(fd[0]), int(fd[1]), int(fd[2]) + 24))
	await drive.run_to(LJ.ground(v, Vector3(out.x, 0.0, out.z)), world.call(pts[0]))
	for _i in 60:
		await drive.frames(30)
		var dr := SettlementDoors.find(SettlementServices.design_of(v), String(rec["id"]), v.world.region)
		if bool(dr.get("walk_in", false)):
			break
	# His own legs from here: the move key held, the lens turned to where the way goes, up the treads by his own step (RigActor._step_up).
	var p := v.player_actor
	var at := 0
	var best := 0
	var since := 0
	var ground: float = (world.call(pts[0]) as Vector3).y
	Input.action_press(&"move_forward")
	for _t in 60 * 40:
		var here := p.global_position
		for i in range(at, mini(at + 9, pts.size())):
			var q: Vector3 = world.call(pts[i])
			if Vector2(q.x - here.x, q.z - here.z).length() < 0.3 and absf(q.y - here.y) < 0.6:
				at = i
		if at >= pts.size() - 2:
			break
		since = 0 if at > best else since + 1
		best = maxi(best, at)
		if since > 300:
			break                                                # five seconds on one spot
		var to: Vector3 = world.call(pts[mini(at + 3, pts.size() - 1)])
		v.player_ctrl.cam_yaw = atan2(-(to.x - here.x), -(to.z - here.z))
		await physics_frame
	if at < pts.size() - 2:                                  # what stopped him, in the house's own voxels
		var loc := xf.affine_inverse() * p.global_position * 16.0 + Vector3(sz.x * 0.5, y0, sz.z * 0.5)
		print("     he stands at %s on the way %s; seed %s wealth %s" % [loc, str(pts.slice(maxi(at - 2, 0), at + 8)), part["seed"], (part.get("style", {}) as Dictionary).get("wealth")])
		for n in p.get_slide_collision_count():
			var sc := p.get_slide_collision(n)
			print("     touches %s at %s, normal %s" % [sc.get_collider(), xf.affine_inverse() * sc.get_position() * 16.0 + Vector3(sz.x * 0.5, y0, sz.z * 0.5), sc.get_normal()])
	Input.action_release(&"move_forward")
	await drive.frames(10)
	var want: Vector3 = world.call(pts[-1])
	var end := p.global_position
	_ok("HU3", Vector2(end.x - want.x, end.z - want.z).length() < 1.2 and absf(end.y - want.y) < 0.4, "by the move key he stands %.2f m over the taproom's floor, where the stairs end" % (end.y - ground), [best, pts.size(), end - want])

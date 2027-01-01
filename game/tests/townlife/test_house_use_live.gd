extends SceneTree
## Cloud CT (the lead, 31 December: "name one seed, preset and house for each form that stands in a journey from New Journey"; "use before form"):
## the houses house_census.gd names are the houses the journey has, and what is set up in them is walked into by a body.
##   HU1  New Journey by the menu's buttons: every house of a people's own form stands where the census says, in that form, used as it says
##        planted: a country laid by RegionDesign.make_plan(seed) alone, as older tools lay it, names houses this journey does not have
##   HU2  the inn in a people's form: its door is open to a body, there is a bar in it, and no home beside it has one
##   HU3  up its stairs: the body is pushed, with the house's own collision, from the door to the floor over the taproom
## Said plainly: the body is pushed along a way found in the grown voxels, not steered by keys.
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


## The way through the grown house from inside its door to `to` (voxels), a body three quarters of a metre wide, a step of 4 voxels.
static func way(vol: VoxelVolume, fd: Array, to: Vector3i) -> Array[Vector3i]:
	var sz := vol.get_size()
	var data := vol.get_data()
	var lay := sz.x * sz.z
	var start := Vector3i(int(fd[0]), int(fd[1]), int(fd[2]) - 12)
	var from := {start: start}
	var q: Array[Vector3i] = [start]
	var h := 0
	while h < q.size():
		var c := q[h]
		h += 1
		if absi(c.y - to.y) <= 1 and Vector2(c.x - to.x, c.z - to.z).length() < 6.0:
			var out: Array[Vector3i] = [c]
			while from[c] != c:
				c = from[c]
				out.push_front(c)
			return out
		for d: Vector2i in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
			var x := c.x + d.x
			var z := c.z + d.y
			if x < 7 or z < 7 or x >= sz.x - 7 or z > int(fd[2]) - 6:
				continue
			for py in range(c.y + 4, c.y - 6, -1):
				if py > 0 and py + 30 < sz.y and data[x + sz.x * z + lay * (py - 1)] != 0 and data[x + sz.x * z + lay * py] == 0:
					var n := Vector3i(x, py, z)
					if not from.has(n):
						var free := true
						for dx: int in [-6, 0, 6]:
							for dz: int in [-6, 0, 6]:
								for up: int in [5, 9, 14, 20, 28]:
									free = free and data[x + dx + sz.x * (z + dz) + lay * (py + up)] == 0
						if free:
							from[n] = c
							q.append(n)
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
			if part.is_empty() and String(p.get("use", "")) == "inn" and not (HouseFill.rows()[p["type"]].get("floors", []) as Array).is_empty():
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
	_ok("HU2", things.any(func(s: Array) -> bool: return s[0] in ["bar", "casks"]), "%s, %s used as an inn: there is a bar in it" % [part["id"], part["type"]], things.map(func(s: Array) -> String: return s[0]))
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
	var p := v.player_actor
	var from: Vector3 = world.call(Vector3i(int(fd[0]), int(fd[1]) + 1, int(fd[2]) + 4))
	p.global_position = from + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO
	await physics_frame
	var stuck := 0
	var far := 0
	for i in pts.size():
		var to: Vector3 = world.call(pts[i])
		for _s in 12:
			var d := Vector3(to.x - p.global_position.x, 0, to.z - p.global_position.z)
			if d.length() < 0.06:
				break
			var step := d.normalized() * minf(0.06, d.length())
			var c := p.move_and_collide(step)
			if c != null:
				p.move_and_collide(Vector3.UP * 0.3)
				p.move_and_collide(c.get_remainder() + step * 0.5)
			p.move_and_collide(Vector3.DOWN * 0.34)
		if Vector2(to.x - p.global_position.x, to.z - p.global_position.z).length() > 0.45:
			stuck += 1
			if stuck > 12:
				break
		else:
			far = i
		if i % 12 == 0:
			await physics_frame
	var want: Vector3 = world.call(pts[-1])
	_ok("HU3", p.global_position.distance_to(want) < 0.6, "the body stands %.2f m over the taproom's floor, where the stairs end" % (p.global_position.y - from.y), [far, pts.size(), p.global_position - want])

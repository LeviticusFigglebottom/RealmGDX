extends SceneTree
## A window is one pane with two sides (voxel_glow.gdshader, VoxelOverworld._within_step). From the room it is a black pane at night and the
## light of day at noon; from the street it glows at night and holds the dim of the room at noon. Houses of many kinds, each alone on its own
## collision; in each an eye at every place somebody stands or sits, and one before the door. No picture: what the shader is told, and its own sums.
##   PW1  from within every pane one sees is dark at 23:00 and bright at noon, in the first frame after the picture was cut there
##   PW2  from the street the same panes are lit at 23:00 and dim at noon
##   PW3  planted: "slow", as it was: for a quarter second after a cut the panes are lit from within; "low": over a stair they are lit for good
##   godot --headless --path game --script res://tests/world/test_panes_from_within.gd [-- kinds=temple,inn]

const S := 1.0 / 16.0
const PANE := 13.0
const KINDS: Array[String] = ["tavern_hall", "tavern", "inn", "wayside_inn", "guildhall", "moot_hall", "courthouse", "temple", "chapel", "council_hall", "smithy", "trading_post",
	"merchant_house", "cottage", "bathhouse", "cathedral", "monastery", "stone_keep", "manor_house", "palace", "stave_hall", "boat_longhouse"]      # theme-lint: ok (keys: the kinds of building)
const STAIR := Vector3(-5.3, 2.45, 0.3)      # over the lower steps of the Flagon's stair

var bad := 0
var _eye := Vector3.ZERO
var _ow: VoxelOverworld


func _ok(c: bool, what: String, detail := "") -> void:
	bad += 0 if c else 1
	print("  [%s] %s%s" % ["PASS" if c else "FAIL", what, "" if detail == "" else " -- " + detail])


func _initialize() -> void:
	_run.call_deferred()


## The panes one sees from `eye`: the middle of each facet that looks at it with nothing between.
func _seen(eye: Vector3, panes: Array) -> Array:
	var out: Array = []
	var space := root.get_world_3d().direct_space_state
	for p: Array in panes:
		var to: Vector3 = p[0]
		if (eye - to).normalized().dot(p[1] as Vector3) < 0.2:
			continue
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, to + (p[1] as Vector3) * 0.03, 1))
		if hit.is_empty():
			out.append(to)
	return out


## How bright the glass is, as the shader has it: [at 23:00, at noon].
static func _bright(inside: float) -> Vector2:
	return Vector2(lerpf(0.45, 0.02, inside), lerpf(0.05, 0.33, inside))


## Of the panes seen from `at` after a cut there: how many are wrong at one of the two hours.
func _wrong(at: Vector3, panes: Array, from_room: bool) -> Vector2i:
	_eye = Vector3(0.0, 400.0, 0.0)
	_ow._within_step(0.016, true)
	_eye = at
	_ow._within_step(0.016, false)
	var out := Vector2i.ZERO
	for spot: Vector3 in _seen(at, panes):
		var b := _bright(_ow.pane_within(spot, at))
		out.x += 1
		out.y += 0 if (b.x < 0.06 and b.y > 0.28 if from_room else b.x > 0.4 and b.y < 0.08) else 1
	return out


## What is over an eye and round it, for whoever reads a red row: metres, "-" for nothing.
func _walls(p: Vector3) -> String:
	var out := PackedStringArray()
	var space := root.get_world_3d().direct_space_state
	for k in 9:
		var d := Vector3.UP * 24.0 if k == 8 else Vector3.RIGHT.rotated(Vector3.UP, TAU * float(k) / 8.0) * 16.0
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + d, 1))
		out.append("-" if hit.is_empty() else "%.1f" % p.distance_to(hit["position"] as Vector3))
	return " ".join(out)


func _run() -> void:
	var kinds: Array = KINDS
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("kinds="):
			kinds = Array(a.get_slice("=", 1).split(","))
	_ow = VoxelOverworld.new()
	_ow.set_process(false)
	_ow.visuals = false
	root.add_child(_ow)
	_ow.focus_fn = func() -> Array[Vector3]: return [_eye] as Array[Vector3]
	var kit := RegionSites.new()
	var inside := Vector2i.ZERO
	var outside := Vector2i.ZERO
	var slow := Vector2i.ZERO
	var houses := 0
	var wrong := PackedStringArray()
	for kind: String in kinds:
		var part := {"kind": "structure", "type": kind, "seed": 11 if kind == "tavern_hall" else 114, "rooms": RoomsSwitch.NEW_JOURNEYS if kind == "tavern_hall" else 0,
			"style": {} if kind == "tavern_hall" else {"culture": "hearthfolk", "biome": "mixed_forest", "wealth": 2}}
		var pf: Dictionary = kit.prefab(part)
		var door := {"at": Vector3(0.0, S, 4.5), "n": Vector3.BACK} if kind == "tavern_hall" else SettlementDoors.doorway_of(pf)
		if door.is_empty() or not pf.has("col"):
			print("  NOTE %s: no door" % kind)
			continue
		var panes: Array = []
		for sf: Array in kit._surface_arrays(kit.part_key(part)):
			if not bool(sf[1]):
				continue
			var v: PackedVector3Array = sf[0][Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = sf[0][Mesh.ARRAY_NORMAL]
			var uv: PackedVector2Array = sf[0][Mesh.ARRAY_TEX_UV]
			var ix: PackedInt32Array = sf[0][Mesh.ARRAY_INDEX]
			for t in range(0, ix.size() - 2, 3):
				if absf(uv[ix[t]].y - PANE) < 0.5 and absf(n[ix[t]].y) < 0.1:
					panes.append([(v[ix[t]] + v[ix[t + 1]] + v[ix[t + 2]]) / 3.0, n[ix[t]]])
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var tri := ConcavePolygonShape3D.new()
		tri.backface_collision = true
		tri.set_faces(pf["col"])
		shape.shape = tri
		body.add_child(shape)
		root.add_child(body)
		for k in 2:
			await physics_frame
		var room := InnRoom.measure(pf["col"], door["at"], door["n"])
		var eyes: Array[Vector3] = []
		for s: Dictionary in (room["stands"] as Array) + (room["seats"] as Array):
			var at := Vector3(s["at"].x, float(room["floor"]) + 1.6, s["at"].z)
			var walls := _walls(at)                # (not out in a yard, nor under its gallery or an arch, open on three ways of eight)
			if walls.get_slice(" ", 8) != "-" and walls.count("-") < 3:
				eyes.append(at)
		if kind == "tavern_hall":
			eyes.append(STAIR)
		var here := Vector2i.ZERO
		for e: Vector3 in eyes:
			var got := _wrong(e, panes, true)
			here += got
			if got.y > 0 and wrong.size() < 12:
				wrong.append("%s %s: %d of %d (%s)" % [kind, e, got.y, got.x, _walls(e)])
			VoxelOverworld.within_planted = "slow"
			slow += _wrong(e, panes, true)
			VoxelOverworld.within_planted = ""
		var street: Vector3 = (door["at"] as Vector3) + (door["n"] as Vector3) * 5.0 + Vector3.UP * 1.6
		var out := _wrong(street, panes, false)
		inside += here
		outside += out
		houses += 1 if here.x > 0 else 0
		print("  %-16s %4d facets of glass, %2d eyes: %d seen from within, %d wrong; from the street %d, %d wrong" % [kind, panes.size(), eyes.size(), here.x, here.y, out.x, out.y])
		if kind == "tavern_hall":
			VoxelOverworld.within_planted = "low"
			var low := _wrong(STAIR, panes, true)
			VoxelOverworld.within_planted = ""
			_ok(low.x > 0 and low.y == low.x, "PW3 PLANTED: no roof seen over the stair, %d of %d panes are lit from within" % [low.y, low.x])
		body.free()
	_ok(houses >= mini(8, kinds.size()) and inside.y == 0, "PW1 in %d houses %d panes seen from within: dark at 23:00, day at noon; %d are not" % [houses, inside.x, inside.y], "; ".join(wrong))
	_ok(outside.x > 0 and outside.y == 0, "PW2 from the street %d: lit at 23:00, dim at noon; %d are not" % [outside.x, outside.y])
	_ok(slow.y == slow.x and slow.x > 0, "PW3 PLANTED: a cut seen late, %d of %d are lit from within" % [slow.y, slow.x])
	print("test_panes_from_within: %s" % ("PASS" if bad == 0 else "FAIL (%d)" % bad))
	quit(0 if bad == 0 else 1)

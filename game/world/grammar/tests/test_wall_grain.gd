extends SceneTree
## Boards, posts and washed walls in long tones (WallGrain; a part's style `grain`): the speckle of a shade a voxel is gone, and nothing else.
##   WG1  the building is the same, voxel for voxel, but for shades of the same group; the same twice
##   WG2  no voxel stands alone in its shade among its neighbours of the same stuff: fewer than 5 in a thousand, in any kind
##   WG3  planted: without the pass the speckle is told
##   WG4  what is asked for by nobody stays: a part without `grain` keys as it did, one with it keys apart
## godot --headless --path game --script res://world/grammar/tests/test_wall_grain.gd

const Craft := preload("res://world/grammar/voxel_craft.gd")
const Job := preload("res://world/grammar/voxel_craft_job.gd")
const KINDS: Array = [["townhouse", "hearthfolk"], ["cottage", "imperial"], ["tavern", "hearthfolk"], ["boat_longhouse", "fjordfolk"], ["smithy", "hearthfolk"], ["market_hall", "imperial"], ["barn", "clanfolk"]]

var fails := 0


func _ok(id: String, c: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if c else "FAIL", id, what])
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


func _grow(kind: String, folk: String, grain: int) -> VoxelVolume:
	return Craft.new().grow_structure(kind, 6, {"culture": folk, "biome": "temperate_meadow", "wealth": 1, "eaves": 1, "grain": grain})["vol"]


## Of the wood and lime that stands open to the air, the share that differs from every neighbour of its own stuff: specks.
static func _specks(plain: PackedByteArray, data: PackedByteArray, s: Vector3i, moved: PackedByteArray) -> float:
	var steps: Array[int] = [1, -1, s.x, -s.x, s.x * s.z, -s.x * s.z]
	var n := 0
	var alone := 0
	for y in range(1, s.y - 1):
		for z in range(1, s.z - 1):
			for x in range(1, s.x - 1):
				var i := (y * s.z + z) * s.x + x
				var g := moved[plain[i]]
				if g == 0:
					continue
				var open := false
				var kin := 0
				var same := 0
				for st in steps:
					open = open or plain[i + st] == 0
					if moved[plain[i + st]] == g:
						kin += 1
						same += int(data[i + st] == data[i])
				if open and kin >= 3:
					n += 1
					alone += int(same == 0)
	return float(alone) / maxf(float(n), 1.0)


func _run() -> void:
	var other: Array[String] = []
	var loud: Array[String] = []
	var told := 0
	var most_ms := 0
	var grown_ms := 0
	var all_ms := 0
	for kf: Array in KINDS:
		var name := "%s of the %s" % kf
		var a := _grow(kf[0], kf[1], 0)
		var t := Time.get_ticks_msec()
		var b := _grow(kf[0], kf[1], 1)
		var with_ms := Time.get_ticks_msec() - t
		t = Time.get_ticks_msec()
		_grow(kf[0], kf[1], 0)
		var plain_ms := Time.get_ticks_msec() - t
		most_ms = maxi(most_ms, with_ms - plain_ms)
		grown_ms += plain_ms
		all_ms += with_ms - plain_ms
		var da := a.get_data()
		var db := b.get_data()
		if db != _grow(kf[0], kf[1], 1).get_data():
			other.append(name + ": not the same twice")
		# The groups as the change itself shows them: every shade goes to one of its own.
		var to := {}
		for i in da.size():
			if da[i] != db[i]:
				var had: Dictionary = to.get_or_add(da[i], {})
				had[db[i]] = true
		if da.size() != db.size() or to.has(0) or to.values().any(func(v: Dictionary) -> bool: return v.has(0) or v.size() > 8):
			other.append(name + ": another building")
		var moved := PackedByteArray()
		moved.resize(256)
		for id: int in to:
			var g := id + 1
			for id2: int in to[id]:
				g = maxi(g, maxi(moved[id2], moved[id])) if moved[id2] > 0 or moved[id] > 0 else g
			moved[id] = mini(g, 255)
			for id2: int in to[id]:
				moved[id2] = moved[id]
		var was := _specks(da, da, a.get_size(), moved)
		var now := _specks(da, db, a.get_size(), moved)
		print("     %-34s specks: %.1f %% before, %.1f %% now" % [name, was * 100.0, now * 100.0])
		if now > 0.005:
			loud.append("%s: %.3f of %.3f" % [name, now, was])
		told += int(was > 0.005)
	_ok("WG1", other.is_empty(), "the same buildings but for shades %s" % str(other))
	_ok("WG2", loud.is_empty(), "no speckle up a wall %s" % str(loud))
	_ok("WG3", told >= KINDS.size() - 1, "without the pass %d of %d kinds are speckled" % [told, KINDS.size()])
	var st := {"kind": "structure", "type": "tavern", "seed": 4, "style": {"culture": "hearthfolk", "biome": "taiga", "wealth": 1, "eaves": 1}}
	var plain := Job.key_of(st)
	st["style"]["grain"] = 0
	var none := Job.key_of(st)
	st["style"]["grain"] = 1
	_ok("WG4", plain == none and Job.key_of(st) != plain, "asked for by the style alone")
	print("     it costs at most %d ms a building, %d %% of what they take to grow (%d of %d ms)" % [most_ms, all_ms * 100 / maxi(grown_ms, 1), all_ms, grown_ms])
	print("WALL GRAIN: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)

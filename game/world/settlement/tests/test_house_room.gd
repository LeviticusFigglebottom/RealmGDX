extends SceneTree
## Room to live, walk, talk and fight in (the owner's rule, SETTLEMENTS.md 22), measured on what is grown (HouseRoom): every kind
## of region home, poor to rich, has 3 by 3 m of open floor in its main room, a door 1.2 m wide, and a way of 1 m from it to the
## hearth, the stairs and the beds downstairs. Halls, inns and shops have more. Planted: a house of the old size, and a chest
## set down in the middle of a floor.
##   godot --headless --path game --script res://world/settlement/tests/test_house_room.gd -- [report=1]

const Craft := preload("res://world/grammar/voxel_craft.gd")
const HOMES := ["croft", "cottage", "longhouse", "townhouse", "smithy_house", "shop_house"]
const CULTURES := ["hearthfolk", "fjordfolk", "imperial", "clanfolk", "fenfolk"]
const BIG := {"inn": 64, "tavern": 64, "market_hall": 64, "moot_hall": 64, "guildhall": 64}
const DOOR := 19                 # 1.2 m
const CLEAR := 48                # 3 m
const WAY := 16                  # 1 m

var fails := 0
var craft := Craft.new()


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


static func faults(m: Dictionary, need: int) -> Array:
	var out: Array = []
	if m.is_empty():
		return ["no way in"]
	if int(m["clear"]) < need:
		out.append("open floor %.1f m" % (float(m["clear"]) / 16.0))
	if int(m["door"]) < DOOR:
		out.append("door %.2f m" % (float(m["door"]) / 16.0))
	for w: Array in m["ways"]:
		if int(w[1]) < WAY:
			out.append("way to the %s under %.1f m" % [w[0], maxf(float(w[1]), 10.0) / 16.0])
	return out


func _measure(kind: String, sd: int, ctx: Dictionary) -> Array:
	var g := craft.grow_structure(kind, sd, ctx)
	var solid := PackedByteArray()
	solid.resize(256)
	solid.fill(1)
	solid[0] = 0
	return [HouseRoom.measure(g["vol"], g["meta"], solid), g, solid]


func _run() -> void:
	var report := OS.get_cmdline_user_args().has("report=1")
	var n := 0
	var bad := 0
	var kept: Array = []
	for k: String in HOMES:
		var least := 999
		var worst := ""
		var kb := 0
		for wl in 4:
			for ci in CULTURES.size():
				var ctx := {"culture": CULTURES[ci], "biome": "temperate_meadow", "wealth": wl}
				var r := _measure(k, 101 + 13 * (ci * 4 + wl), ctx)
				var f := faults(r[0], CLEAR)
				n += 1
				least = mini(least, int((r[0] as Dictionary).get("clear", 0)))
				if not f.is_empty():
					kb += 1
					worst = "%s w%d: %s" % [CULTURES[ci], wl, ", ".join(f)]
					if report:
						print("       %s %s" % [k, worst])
				elif kept.is_empty():
					kept = r
			await process_frame
		bad += kb
		_ok(kb == 0, "%s: %d of 20 without the room (least open floor %.1f m) %s" % [k, kb, float(least) / 16.0, worst])
	# The five peoples' own homes and halls that real worlds raise hold the same rule; the rest are measured and said.
	for t0: String in ["boat_longhouse", "stave_hall", "villa", "insula", "podium_temple", "roundhouse", "blackhouse", "broch", "stilt_house", "stilt_long", "eel_house"]:
		var r0 := _measure(t0, 101, {"wealth": 2})
		var f0 := faults(r0[0], CLEAR)
		_ok(f0.is_empty(), "%s: open floor %.1f m, door %.2f m %s" % [t0, float((r0[0] as Dictionary).get("clear", 0)) / 16.0, float((r0[0] as Dictionary).get("door", 0)) / 16.0, ", ".join(f0)])
	for t: StringName in CultureForms.LOT_SIZES:
		var rf := _measure(String(t), 101, {"wealth": 2})
		var ff := faults(rf[0], CLEAR)
		print("       form %s: open floor %.1f m, door %.2f m %s" % [t, float((rf[0] as Dictionary).get("clear", 0)) / 16.0, float((rf[0] as Dictionary).get("door", 0)) / 16.0, ", ".join(ff)])
		await process_frame
	for b: String in BIG:
		var rb := _measure(b, 101, {"culture": "hearthfolk", "biome": "temperate_meadow", "wealth": 2})
		print("       hall %s: open floor %.1f m, door %.2f m %s" % [b, float((rb[0] as Dictionary).get("clear", 0)) / 16.0, float((rb[0] as Dictionary).get("door", 0)) / 16.0, ", ".join(faults(rb[0], int(BIG[b])))])
		await process_frame
	# planted
	_ok(not faults(_measure("cottage", 101, {"culture": "hearthfolk", "biome": "temperate_meadow"})[0], CLEAR).is_empty(), "a house of the old size is caught")
	if not kept.is_empty():
		var vol: VoxelVolume = kept[1]["vol"]
		var fd: Array = kept[1]["meta"]["front_door"]
		vol.fill_box(Vector3i(int(fd[0]) - 60, int(fd[1]), int(fd[2]) - 34), Vector3i(int(fd[0]) + 60, int(fd[1]) + 12, int(fd[2]) - 30), 5)
		_ok(not faults(HouseRoom.measure(vol, kept[1]["meta"], kept[2]), CLEAR).is_empty(), "a bench across the room is caught")
	print("SUMMARY %s (%d homes)" % ["PASS" if fails == 0 else "%d FAILED" % fails, n])
	quit(0 if fails == 0 else 1)

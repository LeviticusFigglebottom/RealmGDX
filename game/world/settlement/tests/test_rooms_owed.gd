extends SceneTree
## Every kind of building a settlement raises, grown for up to three of the peoples that raise it, and what a player who tries its
## door finds: a doorway DOOR_M clear and no step he cannot take, whatever the building; and an open floor of ROOM_M under its roof
## (a yard's under the sky), which not all of them have yet. What each still owes stands in rooms_owed.json and may only get
## better: a kind that has got worse, and a new kind that is not good, are red.
##   godot --headless --path game --script res://world/settlement/tests/test_rooms_owed.gd -- [write=/abs/rooms_owed.json] [only=smithy,inn]

const Craft := preload("res://world/grammar/voxel_craft.gd")
const OWED := "res://world/settlement/tests/rooms_owed.json"
const DOOR_M := 0.95
const STEP_M := 0.26             # RigActor.MAX_STEP, four voxels
const ROOM_M := 3.0

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


## What is wrong with a kind measured `m` {door, step, room}, where `had` is what it was allowed ({} for a new kind).
static func faults(m: Dictionary, had: Dictionary) -> Array:
	var out: Array = []
	if float(m["door"]) < DOOR_M:
		out.append("door %.2f m" % m["door"])
	if float(m["step"]) > STEP_M:
		out.append("a step of %.2f m" % m["step"])
	if float(m["room"]) < float(had.get("room", ROOM_M)) - 0.001:
		out.append("open floor %.2f m, it was %.2f" % [m["room"], had.get("room", ROOM_M)])
	return out


func _run() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	var owed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OWED))
	var only := String(args.get("only", "")).split(",", false)
	var craft := Craft.new()
	var solid := PackedByteArray()
	solid.resize(256)
	solid.fill(1)
	solid[0] = 0
	var good := 0
	var n := 0
	for kind: String in owed["kinds"]:
		if not only.is_empty() and not only.has(kind):
			continue
		var had: Dictionary = owed["kinds"][kind]
		var m := {"door": 99.0, "step": 0.0, "room": 99.0}
		for by: Array in had["by"]:
			var g := craft.grow_structure(kind, int(by[1]), {"culture": by[0], "biome": "temperate_meadow", "wealth": 2})
			var r := HouseRoom.measure(g["vol"], g["meta"], solid)
			m["door"] = minf(m["door"], float(r.get("door", 0)) / 16.0)
			m["step"] = maxf(m["step"], float(r.get("step", 99)) / 16.0)
			m["room"] = minf(m["room"], minf(float(r.get("court" if (owed["yards"] as Array).has(kind) else "clear", 0)) / 16.0, ROOM_M))
		n += 1
		good += 1 if float(m["room"]) >= ROOM_M else 0
		var f := faults(m, had)
		if args.has("write"):
			had["room"] = maxf(float(m["room"]), float(had.get("room", 0.0)))
			had["door"] = m["door"]
			had["step"] = m["step"]
		_ok(f.is_empty(), "%s: door %.2f, step %.2f, open floor %.2f %s" % [kind, m["door"], m["step"], m["room"], ", ".join(f)])
		await process_frame
	if args.has("write"):
		var out := FileAccess.open(String(args["write"]), FileAccess.WRITE)
		out.store_string(JSON.stringify(owed, "\t") + "\n")
		out.close()
	# ---- a kind of the rules that is not in the list has never been looked at
	var rules := SettlementPlanner.rules()
	var unknown := {}
	for people: String in (rules["town_cultures"] as Dictionary):
		if not rules["town_cultures"][people] is Dictionary:         # its own "doc" line
			continue
		var cr := SettlementCity.culture_rules(rules, people)
		for t: Variant in (cr.get("swap", {}) as Dictionary).values():
			if not (owed["kinds"] as Dictionary).has(String(t)) and not (owed["open"] as Array).has(String(t)):
				unknown[String(t)] = true
	_ok(unknown.is_empty(), "every building the peoples' rules name is in the list %s" % str(unknown.keys()))
	# ---- planted
	_ok(faults({"door": 0.75, "step": 0.1, "room": 3.0}, {}).size() == 1 and faults({"door": 1.0, "step": 0.5, "room": 3.0}, {}).size() == 1, "planted: a narrow door and a high step are caught")
	_ok(faults({"door": 1.0, "step": 0.1, "room": 1.5}, {"room": 1.625}).size() == 1 and faults({"door": 1.0, "step": 0.1, "room": 2.0}, {}).size() == 1, "planted: a kind grown worse and a new cramped one are caught")
	print("SUMMARY %s (%d kinds, %d with room, %d still owe some)" % ["PASS" if fails == 0 else "%d FAILED" % fails, n, good, n - good])
	quit(0 if fails == 0 else 1)

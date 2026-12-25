extends SceneTree
## Can a traveller see a settlement's landmark (its thing worth the ride) and its inn from where they arrive?
## Line of sight from the arrival point (eye 1.7 m over the ground) to a point `ROOF_M` over each building's floor,
## stopped by the design's ground (pads included) and by the other buildings (each a box `BOX_M` high over its rule
## footprint). Prints one line per settlement and the totals; seeds as in the planner gate.
## godot --headless --path game --script res://world/settlement/tools/landmark_sight.gd [-- seeds=1,2,3]

const D := preload("res://world/region/region_design.gd")
const EYE_M := 1.7
const ROOF_M := 4.0
const BOX_M := 5.0
const STEP_M := 1.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var seeds: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds.clear()
			for s: String in a.substr(6).split(","):
				seeds.append(int(s))
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1)
	var n := 0
	var lm_seen := 0
	var inn_seen := 0
	for sv in seeds:
		var d := D.new()
		d.setup(bel, sv, D.make_plan(sv, [], 0, {}), true)
		for rec: Dictionary in d.settlement_recs:
			n += 1
			var arr: Vector2 = rec["arrival"]
			var look: Vector2 = (rec["arrival_look"] as Vector2) - arr
			var parts := []
			for role: String in ["landmark", "inn"]:
				var b := _of(rec, role)
				if b.is_empty():
					parts.append("%s none" % role)
					continue
				var vis := sight(d, rec, arr, b)
				var to: Vector2 = (b["pos"] as Vector2) - arr
				var ang := rad_to_deg(absf(look.angle_to(to)))
				if vis == "":
					if role == "landmark":
						lm_seen += 1
					else:
						inn_seen += 1
				parts.append("%s %s %.0f m %.0f deg %s" % [role, String(b["type"]), to.length(), ang, "SEEN" if vis == "" else "hidden by " + vis])
			print("seed %d %s %s/%s: %s" % [sv, String(rec["hamlet_id"]), String(rec["pattern"]), String(rec["centre"]), "; ".join(parts)])
	print("LANDMARK SIGHT: landmark seen from the arrival in %d of %d, inn in %d of %d" % [lm_seen, n, inn_seen, n])
	quit(0)


static func _of(rec: Dictionary, role: String) -> Dictionary:
	for b: Dictionary in rec["buildings"]:
		if String(b["role"]) == role:
			return b
	return {}


## "" when the building's roof point is seen from the arrival; else what stops the line ("ground" or a building id).
static func sight(d: RegionDesign, rec: Dictionary, arr: Vector2, b: Dictionary) -> String:
	var eye := Vector3(arr.x, d.sample_height(arr.x, arr.y) + EYE_M, arr.y)
	var bp: Vector2 = b["pos"]
	var tgt := Vector3(bp.x, float(b["y"]) + ROOF_M, bp.y)
	var flat := Vector2(tgt.x - eye.x, tgt.z - eye.z)
	var L := flat.length()
	var bh: Vector2 = b["half"]
	var k := STEP_M
	while k < L - maxf(bh.x, bh.y):
		var t := k / L
		var p := eye.lerp(tgt, t)
		if d.sample_height(p.x, p.z) > p.y:
			return "ground at %.0f m" % k
		for o: Dictionary in rec["buildings"]:
			if String(o["id"]) == String(b["id"]):
				continue
			var oh: Vector2 = o["half"]
			if Rect2((o["pos"] as Vector2) - oh, oh * 2.0).has_point(Vector2(p.x, p.z)) and p.y < float(o["y"]) + BOX_M:
				return String(o["type"])
		k += STEP_M
	return ""

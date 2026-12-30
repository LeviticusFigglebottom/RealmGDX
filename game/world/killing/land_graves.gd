class_name LandGraves
extends Node3D
## The graves of whoever was killed in the country's places (cloud U, docs/cloud/u/KILLING.md), as the people of each place bury: the
## burial customs of data/cultures/<id>.json in the forms the wayside's graves have (RegionRoadside, RoadsideProps). They stand by the house
## the place mourns at (a churchyard, a chapel, a temple), else at its edge, each on a plot of its own (LandDead.graves `at`), and can be read.

const Props := preload("res://world/roadside/roadside_props.gd")
const YARDS: Array[String] = ["churchyard", "graveyard", "chapel", "temple", "shrine"]
const DRAW_M := 160.0
const REACH_M := 2.2
const K_GRAVE := 0x4C47                # this file's own draws

static var _spots := {}                # op_lint: static ok, a pure function of the place's plan: "<rec>|<hash of its houses>" -> Array of Vector2

var lf: WeakRef = null
var drawn := {}                        # "<rec>:<at>" -> {node, g, pos}
var _kit: Props = null
var _look_t := 0.0
var _rev := -1


func setup(p_lf: LandFighters) -> LandGraves:
	name = "LandGraves"
	lf = weakref(p_lf)
	return self


## Plot `at` of place `rec`: free ground nearest to where it mourns.
static func plot(rec: Dictionary, at: int) -> Vector2:
	var key := "%s|%d" % [rec["id"], hash(str(rec["pos"]) + str((rec["buildings"] as Array).size()))]
	var list: Array = _spots.get_or_add(key, [])
	if list.size() <= at:
		var from := Vector2(rec["pos"]) + Vector2(0.0, float(rec.get("radius", 40.0)) * 0.8)
		var best := YARDS.size()
		for b: Dictionary in rec["buildings"]:
			var i := YARDS.find(String(b["type"]))
			if i >= 0 and i < best:
				best = i
				from = b["pos"]
		while list.size() <= at:
			list.append(ValleyLawTowns.free_spot(rec, from, list, 2.5, 0.9))
	return list[at]


func tick(dt: float, lv: LivingValley, crowd: SettlementCrowd, book: LandDead) -> void:
	_look_t -= dt
	if _look_t > 0.0 and _rev == book.rev:
		return
	_look_t = 1.0
	_rev = book.rev
	var me := lv.player_actor.global_position
	var want := {}
	for g: Dictionary in book.graves:
		for tw: SettlementCrowd.Town in crowd.towns:
			if String(tw.rec["id"]) == String(g["rec"]):
				var p := plot(tw.rec, int(g["at"]))
				if p.distance_to(Vector2(me.x, me.z)) <= DRAW_M:
					want["%s:%d" % [g["rec"], int(g["at"])]] = [g, p, tw.rec]
	for k: String in drawn.keys():
		if not want.has(k) or (want[k][0] as Dictionary) != (drawn[k]["g"] as Dictionary):
			(drawn[k]["node"] as Node).queue_free()
			drawn.erase(k)
	for k: String in want:
		if not drawn.has(k):
			drawn[k] = _raise(lv, crowd, want[k][0], want[k][1], want[k][2])
			return                       # one in a look


func _raise(lv: LivingValley, crowd: SettlementCrowd, g: Dictionary, p: Vector2, rec: Dictionary) -> Dictionary:
	var at := Vector3(p.x, crowd.ground_y(p.x, p.y, float(rec.get("ground_y", 0.0))), p.y)
	var node := Node3D.new()
	add_child(node)
	node.global_position = at
	var to := Vector2(rec["pos"]) - p
	node.rotation.y = atan2(to.x, to.y)
	if crowd.visuals:
		if _kit == null:
			_kit = Props.new()
			(_kit.get(&"_craft") as Object).set(&"surfaces_only", false)
		var fs := form(lv, g)
		var made: Dictionary = _kit.call(&"_build", "grave|%s|%s|%d" % [fs[0], fs[1], (AiData.key_id(String(g["key"])) & 0xFFFF) % 3])
		if made.get("mesh") is Mesh:
			var mi := MeshInstance3D.new()
			mi.mesh = made["mesh"]
			mi.material_override = AiProps.material()
			node.add_child(mi)
	return {"node": node, "g": g, "pos": at}


## [form, stone] of grave `g`, by the customs of its people.
static func form(lv: LivingValley, g: Dictionary) -> Array:
	var rs := _roadside(lv)
	var cul := String(g["culture"])
	if rs == null:
		return ["headstone", "stone"]
	var f := String(rs.call(&"_burial_form", cul, K_GRAVE, AiData.key_id(String(g["key"])) & 0xFFFFFF, 1))
	var cs := rs.culture_style(cul)
	return [f, String(cs.get("post", "oak")) if f in ["post", "stake"] else String(cs.get("stone", "stone"))]


static func _roadside(lv: LivingValley) -> RegionRoadside:
	var reg: Variant = lv.world.get(&"region") if lv.world != null else null
	return (reg as Object).get(&"roadside") as RegionRoadside if reg is Object and is_instance_valid(reg) else null


func candidates(pos: Vector3) -> Array:
	var out: Array = []
	for k: String in drawn:
		var at: Vector3 = drawn[k]["pos"]
		if Vector2(at.x - pos.x, at.z - pos.z).length() <= REACH_M + 0.4:
			out.append({"id": "land_grave:" + k, "kind": TownDead.KIND, "ref": "grave:" + k, "pos": Vector3(at.x, pos.y, at.z), "reach": REACH_M, "fixed": true})
	return out


func words(t: Dictionary, long: bool) -> String:
	var d: Dictionary = drawn.get(String(t["ref"]).trim_prefix("grave:"), {})
	if d.is_empty():
		return ""
	var g: Dictionary = d["g"]
	return LandDead.line("grave_long" if long else "grave", {"name": g["name"], "age": int(g["age"])})

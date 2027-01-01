extends Node3D
## The light of the Lamplit Howe, seen from the road: a big lantern before its mouth, from dusk to dawn, for as long as the king lies in
## the light and somebody buys the oil (HoweKeeper.light_seen). Until then the hill is dark: that is what the rumour is about.
## In the country only; nothing is made before there is a light to be seen, and nobody asks more than once in two seconds.

const HungLanternT := preload("res://rendering/hung_lantern.gd")
const NODE_NAME := "HoweLight"
const EVERY_S := 2.0
const UP_M := 3.1
const OUT_M := 1.6

var host: Node = null
var lantern: HungLanternT = null
var _acc := 0.0


static func of(valley: Node) -> Node3D:
	var n := valley.get_node_or_null(NODE_NAME) as Node3D
	if n == null:
		n = (load("res://world/dungeons/db/howe_light.gd") as GDScript).new() as Node3D
		n.name = NODE_NAME
		n.set(&"host", valley)
		valley.add_child(n)
	return n


## {at, out} of its mouth in the walked country; {} where there is none.
static func mouth_of(valley: Node) -> Dictionary:
	var session: Object = valley.get(&"session")
	var world: Object = valley.get(&"world")
	var id := HoweKeeper.site_of(session)
	var region: Object = world.get(&"region") if world != null else null
	var design: Object = region.get(&"design") if region != null else null
	if id == "" or design == null:
		return {}
	var ds := int(((session.get(&"site_dungeon_roster") as Dictionary).get("slots_by_site_id", {}) as Dictionary).get(id, -1))
	for e: Variant in design.get(&"entrances"):
		if e is Dictionary and int((e as Dictionary).get("slot", -2)) == ds and (e as Dictionary).get("mouth") is Vector2:
			var m: Vector2 = (e as Dictionary)["mouth"]
			var out: Vector2 = (e as Dictionary).get("out", Vector2(0, 1))
			return {"at": Vector3(m.x, float((e as Dictionary).get("y", 0.0)), m.y), "out": Vector3(out.x, 0.0, out.y)}
	return {}


func _process(dt: float) -> void:
	_acc += dt
	if _acc < EVERY_S or host == null:
		return
	_acc = 0.0
	tend()


## As it is now: hung, put out, or burning by the hour.
func tend() -> void:
	var seen := HoweKeeper.light_seen(host.get(&"session"))
	if not seen:
		if lantern != null and is_instance_valid(lantern):
			lantern.queue_free()
		lantern = null
		return
	if lantern == null or not is_instance_valid(lantern):
		var m := mouth_of(host)
		if m.is_empty():
			return
		var out: Vector3 = m.out
		lantern = HungLanternT.new()
		lantern.hang(self, "HoweLantern", (m.at as Vector3) + out * OUT_M + Vector3.UP * UP_M, Basis(Vector3.UP, atan2(out.x, out.z)),
			{"scale": 2.6, "kind": LightPool.Kind.FIRE, "energy": 1.6, "reach": 120.0, "bracket": OUT_M, "seen": 420.0})
	var rig: Variant = host.get(&"atmosphere_rig")
	if rig is AtmosphereRig and is_instance_valid(rig):
		lantern.burn(WeatherActs.lamp_hour(host, (rig as AtmosphereRig).get_hour()))

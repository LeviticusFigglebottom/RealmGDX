class_name ValleyLordPlaces
extends ValleyTravelPlaces
## W lord play (docs/cloud/w/reach/travel.md, item 4): where a realm decree shows in the town, as grounded props
## placed with the props lane's rules (ValleyGroundedProps via ValleyTravelPlaces): the crier's tax notice in the
## market, the wall works by the town's edge, the court's bench and the stocks on the green (one spot: the scaffold while the works are under way, the finished
## stretch of wall once the Chronicle's walls stand). ValleyLordWorks says which of them stands now (`show_only`):
## a prop that does not stand is hidden and its body takes no collision. Per player slot nothing here (what stands
## is the town's); no singletons.

const LORD_NODE := "ValleyLordPlaces"

const LORD_SPECS: Array[Dictionary] = [
	{"id": "tax_notice", "kind": "lord", "mech": "tax_notice", "prop": "the crier's tax notice",
		"want": Vector2(-16.0, -33.0), "search": 18.0, "face": "point", "face_at": Vector2(-6.0, -22.0), "road_min": 1.0},
	{"id": "works_rampart", "kind": "lord", "mech": "works", "prop": "the town's wall works",
		"want": Vector2(-42.0, -48.0), "search": 26.0, "face": "road", "road_min": 3.0},
	# The court (ValleyCourt): the bench by the assize waystone, the stocks on the green.
	{"id": "court_bench", "kind": "lord", "mech": "court", "prop": "the town's bench of justice",
		"want": Vector2(16.0, -12.0), "search": 18.0, "face": "point", "face_at": Vector2(4.0, -4.0), "road_min": 1.0},
	{"id": "stocks", "kind": "lord", "mech": "court", "prop": "the stocks on the green",
		"want": Vector2(-10.0, 10.0), "search": 16.0, "face": "point", "face_at": Vector2(0.0, 0.0), "road_min": 1.0},
]

var _shown: Dictionary = {}          # prop id -> true while it stands


static func find_lord(p_host: Node) -> ValleyLordPlaces:
	var zzt := Time.get_ticks_usec()
	var n := p_host.get_node_or_null(LORD_NODE) if p_host != null else null
	zzt = LoadTrace.zz(zzt, "valley_lord_places.gd find_lord:29")
	return n as ValleyLordPlaces


static func ensure_lord(p_host: Node) -> ValleyLordPlaces:
	var zzt := Time.get_ticks_usec()
	var n := find_lord(p_host)
	zzt = LoadTrace.zz(zzt, "valley_lord_places.gd ensure_lord:34")
	if n == null:
		n = ValleyLordPlaces.new()
		n.name = LORD_NODE
		n.host = p_host
		p_host.add_child(n)
	zzt = LoadTrace.zz(zzt, "valley_lord_places.gd ensure_lord:39")
	return n


func _specs() -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	return LORD_SPECS


func _after_build() -> void:
	var zzt := Time.get_ticks_usec()
	var keep := _shown.duplicate()
	zzt = LoadTrace.zz(zzt, "valley_lord_places.gd _after_build:48")
	_shown.clear()
	zzt = LoadTrace.zz(zzt, "valley_lord_places.gd _after_build:49")
	show_only(keep)


## Shows the props named in `want` ({id: model or ""}): `tax_notice` -> "tax_notice", `works_rampart` ->
## "works_scaffold" | "works_rampart" | "" (none). Every other prop is hidden and has no body.
func show_only(want: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	for id: String in placed:
		var rec: Dictionary = placed[id]
		var model := String(want.get(id, ""))
		var now := String(_shown.get(id, ""))
		if model == now:
			continue
		_shown[id] = model
		var old: Variant = rec.get("node", null)
		if old is Node and is_instance_valid(old):
			(old as Node).queue_free()
		rec["node"] = null
		var body: Variant = rec.get("body", null)
		if body is StaticBody3D and is_instance_valid(body):
			(body as StaticBody3D).queue_free()
		rec["body"] = null
		if model != "":                              # solid as what stands there now is, scaffold or wall
			var b := PropSolids.body(ValleyGroundedProps.parts_of(model), 1.0, "Body_" + id)
			b.transform = Transform3D(Basis(Vector3.UP, float(rec["yaw"])), rec["pos"])
			add_child(b)
			rec["body"] = b
		if model != "" and visuals:
			rec["node"] = _make_node("LordPlace_" + model, model, Transform3D(Basis(Vector3.UP, float(rec["yaw"])), rec["pos"]))


## What stands at a place now ("" when nothing).
func shown(id: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String(_shown.get(id, ""))


## The standing place nearest `pos` within `radius_m` of its use point, or {}.
func nearest_shown(pos: Vector3, radius_m: float) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var best: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_lord_places.gd nearest_shown:87")
	var bd := radius_m
	zzt = LoadTrace.zz(zzt, "valley_lord_places.gd nearest_shown:88")
	for id: String in placed:
		if shown(id) == "":
			continue
		var rec: Dictionary = placed[id]
		var u: Vector3 = rec["use"]
		var d := Vector2(u.x - pos.x, u.z - pos.z).length()
		if d <= bd:
			bd = d
			best = {"id": id, "model": shown(id), "use": u, "pos": rec["pos"], "distance_m": d}
	zzt = LoadTrace.zz(zzt, "valley_lord_places.gd nearest_shown:97")
	return best

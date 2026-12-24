class_name SiteMouthSigns
extends Node3D
## What has become of a dungeon is seen at its mouth before anybody asks (docs/cloud/db/MOUTHS.md): the lantern of those who
## hold it now, the crates of those who looted it, the stakes of a band that has taken it back. Which things, by the state the
## place is in (SiteAfter): data/dungeons/db/mouth_signs.json. Nothing here is a state of its own: it is read off the save.
##
##   tick(valley, pos)       LivingValley._dungeon_ahead_tick, twice a second in the open country: sets up what is near `pos`,
##                           takes down what is far, and changes what stands where a place's state has changed
##   plan(state, e, ground)  where each thing of a state stands about the mouth of entrance `e` (pure)

const NODE_NAME := "SiteMouthSigns"
const DATA_REL := "dungeons/db/mouth_signs.json"

static var _data: Dictionary = {}

var standing: Dictionary = {}          # entrance id -> {state, node}


static func data() -> Dictionary:
	if _data.is_empty():
		var v: Variant = DataRoot.load_json(DATA_REL)
		_data = v if v is Dictionary else {"states": {}}
	return _data


## The state a mouth shows: SiteAfter's, or "new" where nobody has changed anything.
static func state_of(session: Object, site_id: String) -> String:
	var r := SiteAfterLive.row(session, site_id)
	var s := String(r.get("state", ""))
	return s if s != "" else "new"


## [{model, xf: Transform3D, light}] for the things of `state` about entrance `e`; `ground` (x, z) -> height.
static func plan(state: String, e: Dictionary, ground: Callable) -> Array:
	var out: Array = []
	var m: Vector2 = e["mouth"]
	var o: Vector2 = e["out"]
	var side := Vector2(-o.y, o.x)
	var face := atan2(o.x, o.y)
	for t: Dictionary in (data().get("states", {}) as Dictionary).get(state, []):
		var at: Array = t.at
		var p := m + side * float(at[0]) + o * float(at[1])
		out.append({"model": String(t.model), "light": t.get("light", {}),
			"xf": Transform3D(Basis(Vector3.UP, face + deg_to_rad(float(t.get("yaw", 0)))), Vector3(p.x, float(ground.call(p.x, p.y)), p.y))})
	return out


static func tick(valley: Node, pos: Vector3) -> void:
	var w: Object = valley.get(&"world")
	var session: Object = valley.get(&"session")
	if not (w is Node3D) or session == null:
		return
	var n: SiteMouthSigns = (w as Node3D).get_node_or_null(NODE_NAME)
	var ents := SettlementEntrances.entrances_of(valley)
	if n == null:
		if ents.is_empty():
			return
		n = SiteMouthSigns.new()
		n.name = NODE_NAME
		(w as Node3D).add_child(n)
	n.refresh(ents, pos, session, func(x: float, z: float) -> float: return float(w.call(&"ground_y_at", x, z)))


func refresh(ents: Array, pos: Vector3, session: Object, ground: Callable) -> void:
	var see := float(data().get("see_m", 140.0))
	var drop := float(data().get("drop_m", 170.0))
	for e: Dictionary in ents:
		var id := String(e["id"])
		var d := Vector2(pos.x, pos.z).distance_to(e["mouth"] as Vector2)
		var have: Dictionary = standing.get(id, {})
		if d > drop:
			_down(id)
			continue
		if d > see and have.is_empty():
			continue
		var state := state_of(session, String(e.get("plan_site", "")))
		if String(have.get("state", "")) == state:
			continue
		_down(id)
		standing[id] = {"state": state, "node": _raise(state, e, ground)}


func _down(id: String) -> void:
	var n: Variant = (standing.get(id, {}) as Dictionary).get("node", null)
	if n is Node3D and is_instance_valid(n):
		(n as Node3D).queue_free()
	standing.erase(id)


func _raise(state: String, e: Dictionary, ground: Callable) -> Node3D:
	var root := Node3D.new()
	root.name = "Mouth_%s" % String(e["id"])
	add_child(root)
	for t: Dictionary in plan(state, e, ground):
		var mi := AiVoxelModels.make(String(t.model), true)
		if mi == null:
			continue
		mi.transform = (t.xf as Transform3D) * mi.transform
		mi.visibility_range_end = float(data().get("drop_m", 170.0))
		root.add_child(mi)
		var l: Dictionary = t.light
		if not l.is_empty():
			var ol := OmniLight3D.new()
			ol.light_color = Color.html(String(l.color))
			ol.light_energy = float(l.energy)
			ol.omni_range = float(l.range)
			ol.shadow_enabled = false
			ol.distance_fade_enabled = true
			ol.distance_fade_begin = 60.0
			ol.distance_fade_length = 10.0
			ol.position = (t.xf as Transform3D).origin + Vector3(0.0, float(l.height), 0.0)
			root.add_child(ol)
	return root

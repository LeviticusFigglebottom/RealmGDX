extends Node3D
## A landing's own boat, tied up at its jetty (RegionPager._bridge_decks): RowboatSim's hull with the oars shipped, riding on the water
## where it was moored. Nobody rows it off: it is the hamlet's, not for hire. It is solid; its hull is built once for them all.

const HALF := Vector3(0.5, 0.24, 1.08)      # of its hull, for whoever runs against it

static var _hull: Mesh = null
static var _at := Vector3.ZERO

var rest_y := 0.0
var _t := 0.0


func _ready() -> void:
	rest_y = position.y
	_t = absf(fposmod(global_position.x * 1.7 + global_position.z, 6.0))
	if _hull == null:
		var built := RowboatSim.build_rowboat_volume(&"oak", false)
		_hull = RigBake.merge([{"mesh": built["mesh"]}])
		_at = -Vector3(built["origin"] as Vector3i) * RowboatSim.VOX
	var mi := MeshInstance3D.new()
	mi.mesh = _hull
	mi.position = _at
	mi.visibility_range_end = 160.0
	add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = HALF * 2.0
	cs.shape = sh
	cs.position = Vector3(0.0, HALF.y, 0.0)
	body.add_child(cs)
	add_child(body)
	var seen := VisibleOnScreenEnabler3D.new()      # it moves only where somebody sees it
	seen.aabb = AABB(-HALF * 1.5, HALF * 3.0)
	add_child(seen)


func _process(dt: float) -> void:
	_t += dt
	position.y = rest_y + 0.018 * sin(_t * 1.1) + 0.01 * sin(_t * 2.3)
	rotation.z = 0.022 * sin(_t * 0.9)
	rotation.x = 0.012 * sin(_t * 1.3 + 0.6)

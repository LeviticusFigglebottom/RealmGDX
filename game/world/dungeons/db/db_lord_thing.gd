class_name DbLordThing
extends RefCounted
## Cloud DB: how a lord's one own thing looks (data lord_things.json of the theme): a few boxes joined to one mesh, seen on him
## while he fights and lying by him when he has fallen, until it is taken. A body whose own file draws the piece
## (`trophy.piece`, SiteTrophy) shows its own instead. [NEEDS PC GPU REVIEW] the look.

const REL := "dungeons/lord_things.json"
const S := 1.0 / 16.0
const SIZE_MAX := 2.2            # on a very large body it is drawn larger, but not beyond this

static var _doc: Dictionary = {}
static var _theme := ""
static var _meshes: Dictionary = {}


static func doc() -> Dictionary:
	if _theme != ThemeData.active_id() or _doc.is_empty():
		var v: Variant = ThemeData.load_json(REL)
		_doc = v if v is Dictionary else {}
		_theme = ThemeData.active_id()
		_meshes.clear()
	return _doc


static func form(item: String) -> Dictionary:
	return (doc().get("forms", {}) as Dictionary).get(item, {})


## The mesh of thing `item`: one for all who ask, a surface a tint; null when it has no form.
static func mesh(item: String) -> ArrayMesh:
	var boxes: Array = form(item).get("boxes", [])
	if boxes.is_empty():
		return null
	if _meshes.has(item):
		return _meshes[item]
	var by := {}
	for b: Array in boxes:
		var box := BoxMesh.new()
		box.size = Vector3(float(b[3]), float(b[4]), float(b[5])) * S
		if not by.has(b[6]):
			by[b[6]] = SurfaceTool.new()
		(by[b[6]] as SurfaceTool).append_from(box, 0, Transform3D(Basis.IDENTITY, Vector3(float(b[0]), float(b[1]) + float(b[4]) * 0.5, float(b[2])) * S))
	var out := ArrayMesh.new()
	for tint: String in by:
		(by[tint] as SurfaceTool).commit(out)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color.html(tint)
		m.roughness = 0.6
		out.surface_set_material(out.get_surface_count() - 1, m)
	_meshes[item] = out
	return out


## The thing as a node; `lying`: on the floor, its foot down and a little turned.
static func node(item: String, lying := false) -> Node3D:
	var me := mesh(item)
	if me == null:
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = me
	mi.layers |= InteriorView.BODY_LAYER
	var n := Node3D.new()
	n.add_child(mi)
	if lying:
		mi.position.y = -me.get_aabb().position.y
		mi.rotation.y = 0.5
	return n


## A thing worn on a finger is not seen across a hall (it lies by him when he has fallen).
static func too_small(item: String) -> bool:
	return String(form(item).get("hang", "")) == "finger"


## Where it hangs on a body `high` metres tall and `wide`, `deep` from its middle to its side and its front, in the body's own frame (+Z before him).
static func hang(item: String, high: float, wide: float, deep: float) -> Vector3:
	var h: Array = (doc().get("hangs", {}) as Dictionary).get(String(form(item).get("hang", "")), [0.5, 1.0, 0.0])
	return Vector3(float(h[2]) * wide, float(h[0]) * high, float(h[1]) * deep)


## How large it is drawn on a body so high.
static func size_on(high: float) -> float:
	return clampf(high / 1.8, 0.7, SIZE_MAX)

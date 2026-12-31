extends SubViewportContainer
## A weapon or a shield turning slowly before the eye, in a small world of its own: the same model the hand holds. Anything
## that has no model of its own is shown by its picture (`shows` says which).

const TURN := 0.7                     # radians a second

var _vp: SubViewport
var _hold: Node3D
var _cam: Camera3D
var _of := -1


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b9ab98")  # theme-lint: ok (a lamp)
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	for l: Array in [[Color("#ffe2bc"), 1.5, Vector3(-40, 30, 0)], [Color("#9fb4d6"), 0.7, Vector3(-15, -140, 0)], [Color("#fff4e6"), 0.6, Vector3(-5, -25, 0)]]:  # theme-lint: ok (a lamp)
		var d := DirectionalLight3D.new()
		d.light_color = l[0]
		d.light_energy = l[1]
		d.rotation_degrees = l[2]
		_vp.add_child(d)
	_hold = Node3D.new()
	_vp.add_child(_hold)
	_cam = Camera3D.new()
	_cam.fov = 26.0
	_cam.near = 0.02
	_vp.add_child(_cam)
	_cam.current = true


func shows(it: ItemModel) -> bool:
	return it != null and GearCatalog.kind(it) in [&"weapon", &"shield"]


func show_thing(it: ItemModel) -> void:
	var key := it.get_instance_id() if it != null else -1
	if key == _of:
		return
	_of = key
	for c in _hold.get_children():
		_hold.remove_child(c)
		c.queue_free()
	if not shows(it):
		return
	var n: Node3D
	if GearCatalog.kind(it) == &"shield":
		n = WeaponMeshFactory.build_shield_item(it.base_id, WeaponMeshFactory.map_shield_id_to_kind(it.base_id), GearCatalog.tier_of(it))
	else:
		var view := GearCatalog.weapon_view(it)
		if String(view["archetype"]) == WeaponLoadoutController.UNARMED:
			return
		n = WeaponMeshFactory.build_item(String(view["model"]), String(view["archetype"]), String(view["material_tier"]))
	if n == null:
		return
	var lean := Node3D.new()
	_hold.add_child(lean)
	lean.add_child(n)
	var box := _bounds(n, Transform3D.IDENTITY)
	n.position -= box.get_center()
	var far := box.size.length() * 0.5
	# The long side stands up, and leans a little, as a thing on a rack does.
	if box.size.z > box.size.y and box.size.z > box.size.x:
		lean.rotation.x = -PI * 0.5
	elif box.size.x > box.size.y:
		lean.rotation.z = PI * 0.5
	_hold.rotation = Vector3(0.0, 0.5, 0.0)
	_cam.position = Vector3(0.0, 0.0, maxf(0.2, far / sin(deg_to_rad(_cam.fov * 0.5)) * 1.02))


static func _bounds(n: Node, at: Transform3D) -> AABB:
	var out := AABB()
	var here := at * (n as Node3D).transform if n is Node3D else at
	if n is VisualInstance3D:
		out = here * (n as VisualInstance3D).get_aabb()
	for c in n.get_children():
		var b := _bounds(c, here)
		if b.has_surface() or b.has_volume():
			out = b if not (out.has_surface() or out.has_volume()) else out.merge(b)
	return out


func _process(dt: float) -> void:
	if is_visible_in_tree():
		_hold.rotate_y(TURN * dt)

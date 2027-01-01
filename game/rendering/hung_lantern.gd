extends LightPool
## A lantern on a bracket that burns from dusk to dawn (lane prod-first-look): the Sunken Flagon's lamp and the stable's.
## Tin, glass and bracket are one small two-surface mesh; the light is one LightPool light without a shadow, dark by
## day, fading with distance. The owner calls `burn(hour)` as the day goes.

const VOX := 1.0 / 16.0

var pane: StandardMaterial3D = null
var _lit := -1.0


## Hangs one under `parent` (world space) at `at`, its front along basis.z. `opts`: scale (1 = 0.2 m wide),
## kind (LightPool.Kind), energy (times the kind's own), reach (m), bracket (m of iron back to the wall, 0 = none),
## seen (m the body is drawn to).
func hang(parent: Node, node_name: String, at: Vector3, basis: Basis, opts: Dictionary) -> void:
	name = node_name
	pool_size = 1
	shadow_slots = 0
	max_distance = float(opts.get("reach", 45.0))
	parent.add_child(self)
	add(int(opts.get("kind", Kind.LAMP)) as Kind, at + basis * Vector3(0.0, -0.05, 0.12), float(opts.get("energy", 1.0)))
	_body(at, basis, float(opts.get("scale", 1.0)), float(opts.get("bracket", 0.0)), float(opts.get("seen", 60.0)))
	burn(12.0)


func burn(at_hour: float) -> void:
	var hour := DayLight.sun_hour(at_hour)
	var lit := smoothstep(16.9, 17.9, hour) if hour >= 12.0 else 1.0 - smoothstep(5.8, 7.0, hour)
	if is_equal_approx(lit, _lit):
		return
	_lit = lit
	night = lit
	set_enabled(lit > 0.01)
	pane.emission_energy_multiplier = lerpf(0.05, 2.6, lit)


func _body(at: Vector3, basis: Basis, k: float, bracket: float, seen: float) -> void:
	pane = StandardMaterial3D.new()
	pane.albedo_color = Color("#e9b25c")
	pane.emission_enabled = true
	pane.emission = Color("#ffbe62")
	var tin := StandardMaterial3D.new()
	tin.albedo_color = Color("#2b2724")
	tin.roughness = 0.7
	# In voxels of the lantern's own scale: [centre, size].
	var frame: Array = [[Vector3(0, 2.6, 0), Vector3(3.4, 0.8, 3.4)], [Vector3(0, 3.4, 0), Vector3(1.8, 0.8, 1.8)], [Vector3(0, -2.4, 0), Vector3(3.2, 0.7, 3.2)]]
	for sx: float in [-1.3, 1.3]:
		for sz: float in [-1.3, 1.3]:
			frame.append([Vector3(sx, 0, sz), Vector3(0.4, 4.6, 0.4)])
	if bracket > 0.0:
		var back := bracket / (VOX * k)
		frame.append([Vector3(0, 4.6, 0), Vector3(0.5, 1.8, 0.5)])
		frame.append([Vector3(0, 5.6, -back * 0.5), Vector3(0.7, 0.7, back + 1.6)])
	var mesh := ArrayMesh.new()
	for part: Array in [[tin, frame], [pane, [[Vector3.ZERO, Vector3(2.4, 4.2, 2.4)]]]]:
		var st := SurfaceTool.new()
		for b: Array in part[1]:
			var box := BoxMesh.new()
			box.size = (b[1] as Vector3) * VOX * k
			st.append_from(box, 0, Transform3D(Basis.IDENTITY, (b[0] as Vector3) * VOX * k))
		st.set_material(part[0] as Material)
		st.commit(mesh)
	var mi := MeshInstance3D.new()
	mi.name = "LanternBody"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = seen
	mi.transform = Transform3D(basis, at)
	add_child(mi)

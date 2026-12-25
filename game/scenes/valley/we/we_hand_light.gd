class_name WeHandLight
extends Node
## Cloud WE, part SIGHT: the light the local player carries. A pitch torch or a horn lantern on the quick bar is lit and
## put out by its key (PlayerGear use "light"). It burns at his left side where everybody sees it: it shows him the
## ground, and it shows him to whoever looks (WeWeatherLife reads `lit`: the dark hides him no more). An open flame
## drowns in rain; a lantern burns in any weather. Not saved: whoever comes back lights it again.

const NODE_NAME := "WeHandLight"
const AT := Vector3(0.34, 0.95, 0.16)         # beside the left hip, in the body's own frame
const DROWN := 0.5                            # this much of a flame's heat taken by the rain puts a torch out

var host: Node = null
var lit := 0                                  # the item burning now, 0 = none
var _node: Node3D = null
var _light: OmniLight3D = null
var _acc := 0.0


static func of(valley: Node) -> WeHandLight:
	var zzt := Time.get_ticks_usec()
	var n := valley.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd of:21")
	if n is WeHandLight:
		return n as WeHandLight
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd of:23")
	var l := WeHandLight.new()
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd of:24")
	l.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd of:25")
	l.host = valley
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd of:26")
	valley.add_child(l)
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd of:27")
	return l


## Whether the local player of `valley` carries a burning light (makes nothing).
static func burning(valley: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var n := valley.get_node_or_null(NODE_NAME) if valley != null else null
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd burning:33")
	return n is WeHandLight and (n as WeHandLight).lit != 0


## The quick key on `it`: lights it, or puts it out. Returns what he is told.
func toggle(it: ItemModel) -> String:
	var zzt := Time.get_ticks_usec()
	if it == null:
		return ""
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd toggle:40")
	if lit == it.item_id:
		put_out()
		return WeWeatherLife.word("light_out")
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd toggle:43")
	if _open_flame(it) and _raining():
		return WeWeatherLife.word("light_wet")
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd toggle:45")
	put_out()
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd toggle:46")
	lit = it.item_id
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd toggle:47")
	_make(it)
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd toggle:48")
	return WeWeatherLife.word("light_lit")


## Whether `it` would not catch now: an open flame in rain.
static func drowns(valley: Node, it: ItemModel) -> bool:
	var zzt := Time.get_ticks_usec()
	return it != null and _open_flame(it) and WeatherActs.damp01(valley) >= DROWN


func put_out() -> void:
	var zzt := Time.get_ticks_usec()
	lit = 0
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd put_out:58")
	if _node != null and is_instance_valid(_node):
		_node.queue_free()
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd put_out:60")
	_node = null
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd put_out:61")
	_light = null


static func _open_flame(it: ItemModel) -> bool:
	var zzt := Time.get_ticks_usec()
	return it.base_id in (WeatherActs.rules().get("open_flames", []) as Array)


func _raining() -> bool:
	var zzt := Time.get_ticks_usec()
	return WeatherActs.damp01(host) >= DROWN


func _make(it: ItemModel) -> void:
	var zzt := Time.get_ticks_usec()
	var body: Variant = host.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd _make:74")
	var rig: Variant = (body as Object).get(&"rig") if body is Object and is_instance_valid(body) else null
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd _make:75")
	if not (rig is Node3D):
		return
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd _make:77")
	_node = Node3D.new()
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd _make:78")
	_node.name = "CarriedLight"
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd _make:79")
	_node.position = AT
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd _make:80")
	(rig as Node3D).add_child(_node)
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd _make:81")
	if _open_flame(it):
		_node.add_child(_torch())
	else:
		var prop := AiProps.make_prop(&"lantern")
		if prop != null:
			_node.add_child(prop)
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd _make:87")
	_light = OmniLight3D.new()
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd _make:88")
	_light.light_color = Color(1.0, 0.76, 0.42)
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd _make:89")
	_light.light_energy = 1.8
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd _make:90")
	_light.omni_range = 9.0
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd _make:91")
	_light.shadow_enabled = false
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd _make:92")
	_light.position = Vector3(0.0, 0.35, 0.1)
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd _make:93")
	_node.add_child(_light)


static func _torch() -> MeshInstance3D:
	var zzt := Time.get_ticks_usec()
	var mesh := ArrayMesh.new()
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd _torch:98")
	for b: Array in [[Vector3(0, 0, 0), Vector3(1.2, 9, 1.2), Color("#5b4229"), 0.0], [Vector3(0, 5.5, 0), Vector3(2.2, 3, 2.2), Color("#2a211a"), 0.0],
			[Vector3(0, 8.2, 0), Vector3(1.8, 2.6, 1.8), Color("#ffb04a"), 3.0]]:
		var box := BoxMesh.new()
		box.size = (b[1] as Vector3) / 16.0
		var m := StandardMaterial3D.new()
		m.albedo_color = b[2]
		if float(b[3]) > 0.0:
			m.emission_enabled = true
			m.emission = b[2]
			m.emission_energy_multiplier = b[3]
		var st := SurfaceTool.new()
		st.append_from(box, 0, Transform3D(Basis.IDENTITY, (b[0] as Vector3) / 16.0))
		st.set_material(m)
		st.commit(mesh)
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd _torch:112")
	var mi := MeshInstance3D.new()
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd _torch:113")
	mi.mesh = mesh
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd _torch:114")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd _torch:115")
	return mi


func _process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if lit == 0:
		return
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd _process:121")
	_acc += dt
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd _process:122")
	if _acc < 0.5:
		return
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd _process:124")
	_acc = 0.0
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd _process:125")
	var g := PlayerGear.of(host.get(&"session") as Object, int(host.get(&"local_slot")))
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd _process:126")
	var it := g.item(lit) if g != null else null
	zzt = LoadTrace.zz(zzt, "we_hand_light.gd _process:127")
	if it == null or g.ledger.is_away(g.slot, lit):
		put_out()                                # sold, given or taken: it is not his any more
	elif _open_flame(it) and _raining():
		put_out()
		var hud: Variant = host.get(&"hud")
		if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
			(hud as Object).call(&"show_toast", WeWeatherLife.word("light_drowned"))
	elif _node == null or not is_instance_valid(_node):
		_make(it)                                # a new body (another place, another look) carries it on

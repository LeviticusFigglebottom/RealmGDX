class_name WeHandLight
extends Node
## Cloud WE, part SIGHT: the light the local player carries. A pitch torch or a horn lantern on the quick bar is lit and
## put out by its key (PlayerGear use "light"). It burns at his left side where everybody sees it: it shows him the
## ground, and it shows him to whoever looks (WeWeatherLife reads `lit`: the dark hides him no more). An open flame
## drowns in rain; a lantern burns in any weather. Not saved: whoever comes back lights it again.

const NODE_NAME := "WeHandLight"
const AT := Vector3(0.34, 0.95, 0.16)         # beside the left hip, in the body's own frame
const REACH_M := 9.0
const DROWN := 0.5                            # this much of a flame's heat taken by the rain puts a torch out

var host: Node = null
var lit := 0                                  # the item burning now, 0 = none
var _node: Node3D = null
var _light: OmniLight3D = null
var _acc := 0.0
var _voice: LoopVoice = null                   # an open flame is heard as long as it burns


static func of(valley: Node) -> WeHandLight:
	var n := valley.get_node_or_null(NODE_NAME)
	if n is WeHandLight:
		return n as WeHandLight
	var l := WeHandLight.new()
	l.name = NODE_NAME
	l.host = valley
	valley.add_child(l)
	return l


## Whether the local player of `valley` carries a burning light (makes nothing).
static func burning(valley: Node) -> bool:
	var n := valley.get_node_or_null(NODE_NAME) if valley != null else null
	return n is WeHandLight and (n as WeHandLight).lit != 0


## The quick key on `it`: lights it, or puts it out. Returns what he is told.
func toggle(it: ItemModel) -> String:
	if it == null:
		return ""
	if lit == it.item_id:
		put_out()
		return WeWeatherLife.word("light_out")
	if _open_flame(it) and _raining():
		return WeWeatherLife.word("light_wet")
	put_out()
	lit = it.item_id
	_make(it)
	WorldAudioBridge.told(host, "light.lit." + _stuff(it), _flame_at())
	return WeWeatherLife.word("light_lit")


## Whether `it` would not catch now: an open flame in rain.
static func drowns(valley: Node, it: ItemModel) -> bool:
	return it != null and _open_flame(it) and WeatherActs.damp01(valley) >= DROWN


func put_out() -> void:
	if lit != 0:
		WorldAudioBridge.told(host, "light.out." + _burns_as, _flame_at())
	_hush()
	lit = 0
	_tell(false)
	if _node != null and is_instance_valid(_node):
		_node.queue_free()
	_node = null
	_light = null


var _burns_as := "torch"                       # what is in his hand: the rows light.*.<this> of data/audio/deeds.json


static func _stuff(it: ItemModel) -> String:
	return "torch" if _open_flame(it) else "lantern"


func _flame_at() -> Vector3:
	return _node.global_position + Vector3.UP * 0.35 if _node != null and is_instance_valid(_node) and _node.is_inside_tree() else Vector3.INF


## The flame's voice fades where it is and does not go down with the node (cut in one frame it would click).
func _hush() -> void:
	if _voice != null and is_instance_valid(_voice):
		if _voice.is_inside_tree() and is_inside_tree():
			_voice.reparent(self)
		_voice.leave()
	_voice = null


static func _open_flame(it: ItemModel) -> bool:
	return it.base_id in (WeatherActs.rules().get("open_flames", []) as Array)


## What the rules know of light (ValleyWorld.light_here: which beast shuns a flame, which goes to it).
func _tell(on: bool) -> void:
	var w: Variant = host.get(&"world") if is_instance_valid(host) else null
	var here: Variant = (w as Object).get(&"light_here") if w is Object and is_instance_valid(w) else null
	if not (here is LightHere):
		return
	var slot := int(host.get(&"local_slot"))
	if on and _node != null and is_instance_valid(_node) and _node.is_inside_tree():
		(here as LightHere).carry(slot, _node.global_position + Vector3(0.0, 0.35, 0.0), REACH_M)
	else:
		(here as LightHere).put_out(slot)


func _raining() -> bool:
	return WeatherActs.damp01(host) >= DROWN


func _make(it: ItemModel) -> void:
	var body: Variant = host.get(&"player_actor")
	var rig: Variant = (body as Object).get(&"rig") if body is Object and is_instance_valid(body) else null
	if not (rig is Node3D):
		return
	_node = Node3D.new()
	_node.name = "CarriedLight"
	_node.position = AT
	(rig as Node3D).add_child(_node)
	_burns_as = _stuff(it)
	if _open_flame(it):
		if _voice == null or not is_instance_valid(_voice):      # (a lantern burns without a sound)
			_voice = WorldAudioBridge.told_loop(host, "light.burns.torch", _node)
		_node.add_child(_torch())
	else:
		var prop := AiProps.make_prop(&"lantern")
		if prop != null:
			_node.add_child(prop)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.76, 0.42)
	_light.light_energy = 1.8
	_light.omni_range = REACH_M
	_light.shadow_enabled = false
	_light.position = Vector3(0.0, 0.35, 0.1)
	_node.add_child(_light)


static func _torch() -> MeshInstance3D:
	var mesh := ArrayMesh.new()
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
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _process(dt: float) -> void:
	if lit == 0:
		return
	_tell(true)
	_acc += dt
	if _acc < 0.5:
		return
	_acc = 0.0
	var g := PlayerGear.of(host.get(&"session") as Object, int(host.get(&"local_slot")))
	var it := g.item(lit) if g != null else null
	if it == null or g.ledger.is_away(g.slot, lit):
		put_out()                                # sold, given or taken: it is not his any more
	elif _open_flame(it) and _raining():
		put_out()
		var hud: Variant = host.get(&"hud")
		if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
			(hud as Object).call(&"show_toast", WeWeatherLife.word("light_drowned"))
	elif _node == null or not is_instance_valid(_node):
		_make(it)                                # a new body (another place, another look) carries it on

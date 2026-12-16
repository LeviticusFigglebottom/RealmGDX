extends Node
## WS9b: only the residents nearest a player cast a sun shadow, as in the valley (ai/valley_residents.gd
## SHADOW_CASTERS): a person's skin is one draw call in every one of the sun's four splits, and the hamlet has about
## fifty, so their shadows alone were ~200 draw calls. The nearest NEAREST residents within RADIUS of any player
## (no player singleton: every slot in world.players counts) keep their shadow; one that already casts keeps it to
## RADIUS + HYST and while it is still among the nearest NEAREST + 2, so a shadow does not flicker at the edge.
## Re-evaluated EVERY_S; nothing else about a resident changes.

const NEAREST := 5                 # as the valley (ai/valley_residents.gd SHADOW_CASTERS)
const RADIUS := 32.0
const HYST := 6.0
const EVERY_S := 0.25

var world: HamletWorld
var actors: Array = []          # HamletNpcActor
var casting := 0                # residents casting after the last pass (tests, census)
var _t := 0.0
var _on := {}                   # actor instance id -> true while it casts


func setup(p_world: HamletWorld, p_actors: Array) -> Node:
	world = p_world
	actors = p_actors
	name = "HamletShadowCasters"
	return self


func _ready() -> void:
	refresh()


func _process(delta: float) -> void:
	_t += delta
	if _t >= EVERY_S:
		_t = 0.0
		refresh()


func refresh() -> void:
	var eyes: Array[Vector3] = []
	if world != null:
		for p: RigActor in world.players:
			if is_instance_valid(p):
				eyes.append(p.global_position)
	var order: Array = []
	for a in actors:
		if not is_instance_valid(a):
			continue
		var d := INF
		for e in eyes:
			d = minf(d, (a as Node3D).global_position.distance_to(e))
		order.append([d, a])
	order.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	var on := {}
	var n := 0
	for i in order.size():
		var a: Node3D = order[i][1]
		var was := _on.has(a.get_instance_id())
		var lim := RADIUS + (HYST if was else 0.0)
		var rank_ok := n < NEAREST or (was and i < NEAREST + 2)
		var casts := float(order[i][0]) <= lim and rank_ok
		if casts:
			n += 1
			on[a.get_instance_id()] = true
		_apply(a, casts)
	_on = on
	casting = n


static func _apply(a: Node3D, casts: bool) -> void:
	var rig: VoxelRig = a.get("rig")
	if rig == null:
		return
	var mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for sk: MeshInstance3D in rig.skins:
		if is_instance_valid(sk) and sk.cast_shadow != mode:
			sk.cast_shadow = mode

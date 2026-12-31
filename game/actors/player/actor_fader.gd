class_name ActorFader
extends RefCounted
## Fades the figures that stand between a third-person camera and its hero (COMBAT_CONTROLS_AUDIT_SPEC 2.4).
## One per PlayerController (per player slot). The spring arm ignores actors on purpose, so a bandit or a
## villager can stand right in front of the lens; instead of pushing the camera, the figure is cut to a
## dither ghost (VoxelRig.set_fade: one instance uniform on the rig's one material, no extra draw, shadows
## whole) and comes back when it steps clear.
##
## A figure is its vertical axis, feet to head. Two rules, the stronger wins:
##   line  the axis passes within LINE_FULL_M of the lens-to-hero sight line (fading out to LINE_NONE_M),
##         anywhere short of the hero himself: it is covering him;
##   lens  the axis is within LENS_FULL_M of the lens (fading out to LENS_NONE_M): it is filling the
##         foreground, whether or not it covers him.
## The fade stops at MAX_FADE, so a faded enemy is still a readable ghost, and it moves at RATE a second,
## so nothing pops. Who lies on the ground covers nobody and never fades (he stands over them, the lens over him:
## by the axis they would be a pillar in front of it). The hero, and whatever the caller lists in `keep` (the locked target), never fade.

const LINE_FULL_M := 0.45
const LINE_NONE_M := 0.90
const LENS_FULL_M := 1.30
const LENS_NONE_M := 2.40
const LENS_GONE_M := 0.60         # so near that even the ghost is a screen of dots over half the view: not drawn at all
const HERO_CLEAR_M := 0.35       # the sight line is tested up to this far short of the hero
const MAX_FADE := 0.85
const LIES_K := 0.35             # head lower than this much of the figure's height: they lie there
const RATE := 6.0                # fade units a second (full fade in about 0.14 s)
const AXIS_FOOT_M := 0.20
const REACH_PAD_M := 3.5         # rigs farther than the boom plus this from the lens are skipped outright

var slot := 0
var _faded := {}                 # instance id -> VoxelRig, the rigs this fader currently holds above 0
var _cur := {}                   # instance id -> current amount


func _init(p_slot := 0) -> void:
	slot = p_slot


## How much a figure standing at `feet`, `height` metres tall, should fade for a camera at `lens` looking
## at its hero's chest `hero_point`: 0 (solid) to MAX_FADE.
static func wanted(lens: Vector3, hero_point: Vector3, feet: Vector3, height: float) -> float:
	var a := feet + Vector3(0.0, minf(AXIS_FOOT_M, height * 0.5), 0.0)
	var b := feet + Vector3(0.0, maxf(height, AXIS_FOOT_M), 0.0)
	var near_lens := Geometry3D.get_closest_point_to_segment(lens, a, b).distance_to(lens)
	var f := 1.0 - smoothstep(LENS_FULL_M, LENS_NONE_M, near_lens)
	var sight := hero_point - lens
	var len := sight.length()
	if len > HERO_CLEAR_M + 0.05:
		var stop := lens + sight * ((len - HERO_CLEAR_M) / len)
		var pts := Geometry3D.get_closest_points_between_segments(lens, stop, a, b)
		var gap := pts[0].distance_to(pts[1])
		f = maxf(f, 1.0 - smoothstep(LINE_FULL_M, LINE_NONE_M, gap))
	return maxf(clampf(f, 0.0, 1.0) * MAX_FADE, 1.0 - smoothstep(LENS_GONE_M, LENS_GONE_M + 0.35, near_lens))


## The big foe he is locked on stays whole, but for when it stands between the lens and him: then he shows through it.
const BIG_FADE := 0.5
static func before_him(lens: Vector3, hero_point: Vector3, feet: Vector3, height: float) -> float:
	var sight := hero_point - lens
	if sight.length() < HERO_CLEAR_M + 0.05:
		return 0.0
	var pts := Geometry3D.get_closest_points_between_segments(lens, hero_point - sight.normalized() * HERO_CLEAR_M, feet, feet + Vector3(0.0, height, 0.0))
	return BIG_FADE * (1.0 - smoothstep(LINE_FULL_M, LINE_NONE_M, pts[0].distance_to(pts[1])))


## Whether the figure lies on the ground, whatever laid it there: by where its head is.
static func lies(rig: VoxelRig) -> bool:
	var head := rig.bones.get(&"head") as Node3D
	return head != null and head.is_inside_tree() and head.global_position.y - rig.global_position.y < LIES_K * rig.height * absf(rig.global_basis.get_scale().y)


static func _related(rig: Node, other: Node) -> bool:
	return other != null and is_instance_valid(other) and (rig == other or other.is_ancestor_of(rig) or rig.is_ancestor_of(other))


## Once a frame. `active` false (first person, a tool driving the camera) lets every held fade go; `snap`
## drops them at once instead of easing.
func step(dt: float, tree: SceneTree, active: bool, lens: Vector3, hero_point: Vector3, hero_rig: Node,
		keep: Array = [], snap := false, big: Node = null) -> void:
	var k := 1.0 if (snap or dt <= 0.0) else RATE * dt
	var seen := {}
	if active and tree != null:
		var reach := lens.distance_to(hero_point) + REACH_PAD_M
		var reach2 := reach * reach
		for n: Node in tree.get_nodes_in_group(VoxelRig.GROUP):
			var rig := n as VoxelRig
			if rig == null or rig == hero_rig or not rig.is_inside_tree():
				continue
			var id := rig.get_instance_id()
			var feet := rig.global_position
			if feet.distance_squared_to(lens) > reach2 and not _cur.has(id):
				continue
			var want := 0.0
			if rig.is_visible_in_tree() and not _related(rig, hero_rig) and not lies(rig):
				var skip := false
				for kn: Variant in keep:
					if kn is Node and _related(rig, kn as Node):
						skip = true
						break
				if skip and big != null and _related(rig, big):
					want = before_him(lens, hero_point, feet, rig.height * absf(rig.global_basis.get_scale().y))
				if not skip:
					want = wanted(lens, hero_point, feet, rig.height * absf(rig.global_basis.get_scale().y))
			var cur := float(_cur.get(id, 0.0))
			if want <= 0.0 and cur <= 0.0:
				continue
			cur = move_toward(cur, want, k)
			seen[id] = true
			_apply(rig, id, cur)
	# Everything this fader holds that was not looked at this frame (inactive, freed, out of reach) lets go.
	for id: int in _cur.keys():
		if seen.has(id):
			continue
		var rig_v: Variant = _faded.get(id, null)
		if rig_v == null or not is_instance_valid(rig_v):
			_cur.erase(id)
			_faded.erase(id)
			continue
		_apply(rig_v as VoxelRig, id, move_toward(float(_cur[id]), 0.0, k))


func _apply(rig: VoxelRig, id: int, amount: float) -> void:
	rig.set_fade(amount, slot)
	if amount <= 0.001:
		_cur.erase(id)
		_faded.erase(id)
	else:
		_cur[id] = amount
		_faded[id] = rig


## Lets every held fade go at once (the controller is leaving, or a tool takes the camera).
func release() -> void:
	for id: int in _cur.keys():
		var rig_v: Variant = _faded.get(id, null)
		if rig_v != null and is_instance_valid(rig_v):
			(rig_v as VoxelRig).set_fade(0.0, slot)
	_cur.clear()
	_faded.clear()


func faded_count() -> int:
	return _cur.size()

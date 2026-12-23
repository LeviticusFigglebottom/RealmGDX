class_name CanopyFade
extends RefCounted
## The one rule for tree crowns that come between the lens and a fight (ValleyWorld calls
## `follow` every frame; the tree material is VoxelOverworld's). The crown is not faded as a whole and there is no second
## kind of dither: fragments on the line of sight to the hero and to the foes he fights are dropped in InteriorView's
## grain (shaders/canopy_cut.gdshaderinc); trunks stay, and so does the shade on the ground. A leaf
## goes at any height and as a leaf, not in grain (shaders/nature_tree.gdshader).
##
## `amount`, `between` and `grain` are the shader's sums in GDScript, so the rule is tested without a window
## (world/canopy/tests/test_canopy_fade.gd) and seen with one (tools/creatures/canopy_probe.gd).

const RATE := 4.0                       # the cut comes and goes in a quarter of a second
const RADIUS := Vector2(1.6, 2.2)       # metres from the line of sight: gone inside x, whole beyond y (a pack needs more than a wall's 0.95 / 1.35)
const TRUNK_M := 2.0                    # no wood this near a tree's foot is cut
const MAX_FOES := 4
const FOE_M := 14.0                     # foes further from him than this are not cut to
const SAME_M := 3.0                     # a chest this near to where one was is the same foe, a step on
const GLIDE := 18.0                     # his gap follows him this quickly (1/s), or it would jump from look to look
const CHEST := Vector3(0.0, 1.0, 0.0)

var cut := 0.0                          # 0 whole crowns .. 1 cut
var foes: Array[Vector3] = []           # the chests cut to this frame
var open := PackedFloat32Array()        # how far for each of them, 0 .. 1: a foe who comes into reach opens his own gap
var _slots: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]      # MAX_FOES of them: chest, how far open


## Every frame. `hero_feet` and `foe_feet` (who is aware of him, any order; a Vector4 holds the height of a foe's chest over
## his feet in w, a Vector3 stands for a man's) in the world;
## `fighting` false eases the crowns whole again. Sets the uniforms on each of `materials` (VoxelOverworld's tree
## material; more than one where trees have several).
func follow(materials: Array, hero_feet: Vector3, foe_feet: Array, fighting: bool, dt: float) -> void:
	var now := pick(hero_feet, foe_feet) if fighting else ([] as Array[Vector3])
	_open_to(now, dt)                       # when one is gone the leaves close over where he stood, not at once
	var want := 1.0 if not now.is_empty() else 0.0
	cut = move_toward(cut, want, RATE * dt) if dt > 0.0 else want
	var rows: Array[Vector4] = []
	for i in MAX_FOES:
		rows.append(_slots[i] if _slots[i].w > 0.0 else Vector4.ZERO)
	for m: Variant in materials:
		if m is ShaderMaterial:
			(m as ShaderMaterial).set_shader_parameter(&"canopy_cut", cut)
			(m as ShaderMaterial).set_shader_parameter(&"canopy_hero", hero_feet + CHEST)
			(m as ShaderMaterial).set_shader_parameter(&"canopy_foes", rows)
			(m as ShaderMaterial).set_shader_parameter(&"canopy_radius", RADIUS)
			(m as ShaderMaterial).set_shader_parameter(&"canopy_trunk_m", TRUNK_M)


## Each foe keeps his own row while he is in reach; a row nobody has any more closes, and then it is free.
func _open_to(now: Array[Vector3], dt: float) -> void:
	var left := now.duplicate()
	var step := RATE * dt if dt > 0.0 else 1.0
	var kept := [false, false, false, false]
	for i in MAX_FOES:
		if _slots[i].w <= 0.0:
			continue
		var at := Vector3(_slots[i].x, _slots[i].y, _slots[i].z)
		var best := -1
		for k in left.size():
			if (left[k] as Vector3).distance_to(at) < (SAME_M if best < 0 else (left[best] as Vector3).distance_to(at)):
				best = k
		var w := move_toward(_slots[i].w, 0.0 if best < 0 else 1.0, step)
		if best >= 0:
			at = at.lerp(left[best], 1.0 - exp(-GLIDE * dt) if dt > 0.0 else 1.0)
			left.remove_at(best)
			kept[i] = true
		_slots[i] = Vector4(at.x, at.y, at.z, w)
	for c: Vector3 in left:
		for i in MAX_FOES:
			if not kept[i] and _slots[i].w <= 0.0:
				_slots[i] = Vector4(c.x, c.y, c.z, minf(step, 1.0))
				kept[i] = true
				break
	foes = []
	open = PackedFloat32Array()
	for s: Vector4 in _slots:
		if s.w > 0.0:
			foes.append(Vector3(s.x, s.y, s.z))
			open.append(s.w)


## The chests of the nearest MAX_FOES foes within FOE_M of him, nearest first (ties by x then z: the same on every machine).
static func pick(hero_feet: Vector3, foe_feet: Array) -> Array[Vector3]:
	var near: Array[Vector4] = []
	for f: Variant in foe_feet:
		var r := Vector4((f as Vector3).x, (f as Vector3).y, (f as Vector3).z, CHEST.y) if f is Vector3 else (f as Vector4 if f is Vector4 else Vector4.INF)
		if r.is_finite() and Vector3(r.x, r.y, r.z).distance_to(hero_feet) <= FOE_M:
			near.append(r)
	near.sort_custom(func(a: Vector4, b: Vector4) -> bool:
		var da := Vector3(a.x, a.y, a.z).distance_squared_to(hero_feet)
		var db := Vector3(b.x, b.y, b.z).distance_squared_to(hero_feet)
		return da < db if not is_equal_approx(da, db) else (a.x < b.x if a.x != b.x else a.z < b.z))
	var out: Array[Vector3] = []
	for i in mini(MAX_FOES, near.size()):
		out.append(Vector3(near[i].x, near[i].y + near[i].w, near[i].z))
	return out


## 1 where `p` stands between the lens and a body whose chest is at `c`; 0 beyond the body, behind the lens, or wide of
## the line.
static func between(p: Vector3, lens: Vector3, c: Vector3, radius := RADIUS) -> float:
	var d := c - lens
	var len := d.length()
	d /= maxf(len, 1e-4)
	var t := (p - lens).dot(d)
	if t < 0.0:
		return 0.0
	var off := (p - lens - d * t).length()
	return (1.0 - smoothstep(radius.x, radius.y, off)) * (1.0 - smoothstep(len - 0.5, len - 0.3, t))


static func grain(frag: Vector2) -> float:
	return fposmod(52.9829189 * fposmod(frag.floor().dot(Vector2(0.06711056, 0.00583715)), 1.0), 1.0)


## How much of a crown's point is cut, 0 to 1 (the share of its dither cells dropped), for a tree whose foot is at
## `foot_y`. `p_cut` is `cut`; `hero` and `p_foes` are chests, `p_open` how far for each foe (none: fully). A `leaf` is cut at any height, wood only above TRUNK_M.
static func amount(p: Vector3, foot_y: float, lens: Vector3, hero: Vector3, p_foes: Array[Vector3], p_cut: float, leaf := false, p_open := PackedFloat32Array()) -> float:
	if p_cut <= 0.0 or (not leaf and p.y - foot_y < TRUNK_M):
		return 0.0
	var a := between(p, lens, hero)
	for i in p_foes.size():
		a = maxf(a, between(p, lens, p_foes[i]) * (p_open[i] if i < p_open.size() else 1.0))
	return a * p_cut


## Whether the fragment at screen cell `frag` is dropped (the shader's own test).
static func dropped(p: Vector3, foot_y: float, lens: Vector3, hero: Vector3, p_foes: Array[Vector3], p_cut: float, frag: Vector2) -> bool:
	return amount(p, foot_y, lens, hero, p_foes, p_cut) > grain(frag) * 0.98 + 0.01

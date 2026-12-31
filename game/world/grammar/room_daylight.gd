extends Node3D
## Day in a finely worked room (VoxelOverworld builds one for a prefab that names its openings, FineCraft.panes): the sky through each window
## and the open door, faint, and what the bright floor and walls give back into the room. The sun itself is the world's own and comes in through
## the glass with the lattice's shadow: nothing here may be so strong that its patches on the floor drown. It follows the hour and the weather from what the AtmosphereRig has set for the sky outside, and is out at night.
## Only drawn, never asked: nothing in play reads it.

const S := 1.0 / 16.0
const SKY_E := 0.8                    # one window under a clear noon sky
const FILL := 1.0                    # what walls, boards and beams themselves give back of it (voxel.gdshader, room_day)
const BOUNCE_E := 0.85                # all of them together, given back by the room
const CLEAR_SUN := 1.95                # AtmosphereRig's sun on a clear noon; under cloud and rain it gives half of that and less
const LAMPS_BY_DAY := 0.42            # what is left of a lamp's own light at noon; the hearth keeps more (HEARTH_BY_DAY)
const HEARTH_BY_DAY := 0.8

var _spots: Array[SpotLight3D] = []
var _bounce: OmniLight3D = null
var _box := AABB()                    # the room between its openings, floor to ceiling
var fill := Color(0.0, 0.0, 0.0)      # for the material's room_day
var share := 0.0                      # how much day there is in the room, 0 to 1 (tests, tools)


## `panes`: [the middle of the opening, the way into the room, half its width, half its height], in the prefab's voxels.
## `floor_m`: how high the room's floor lies over the prefab's.
func set_up(panes: Array, casters: int, floor_m := 0.0) -> void:
	var mid := Vector3.ZERO
	for p: Array in panes:
		var sp := SpotLight3D.new()
		var into: Vector3 = p[1]
		var at: Vector3 = (p[0] as Vector3) * S
		mid += at / float(panes.size())
		sp.position = at + into * 0.06
		sp.basis = Basis.looking_at((into + Vector3.DOWN * 0.72).normalized(), Vector3.UP)
		sp.spot_range = 6.4
		sp.spot_attenuation = 0.35
		sp.spot_angle = 80.0
		sp.spot_angle_attenuation = 1.5
		sp.light_size = 0.3
		sp.light_specular = 0.15
		sp.light_volumetric_fog_energy = 0.25      # a breath of a shaft where the air is thick, no lit fog
		sp.shadow_caster_mask = casters
		sp.shadow_blur = 3.0
		sp.shadow_opacity = 0.7
		sp.visible = false
		add_child(sp)
		_spots.append(sp)
		_box = _box.expand(at) if _box.has_volume() or _spots.size() > 1 else AABB(at, Vector3.ZERO)
	_box = AABB(Vector3(_box.position.x, floor_m - 0.5, _box.position.z), Vector3(_box.size.x, 4.0, _box.size.z))
	_bounce = OmniLight3D.new()
	_bounce.position = Vector3(mid.x * 0.4, floor_m + 1.7, mid.z * 0.4)
	_bounce.omni_range = 9.0
	_bounce.omni_attenuation = 0.55
	_bounce.light_specular = 0.0
	_bounce.light_volumetric_fog_energy = 0.0
	_bounce.visible = false
	add_child(_bounce)


## `night` 0 to 1 as the lit windows have it (VoxelOverworld.night_t); `rig` the AtmosphereRig, null for a clear noon; `near`: somebody is
## in the room or at its door.
func follow(night: float, rig: Object, near: bool) -> void:
	var day := day_of(night)
	var sky := Color(0.80, 0.90, 1.0)  # theme-lint: ok (daylight itself, no skin)
	var bright := 1.0
	var sun_dir := Vector3.DOWN
	var sun_col := Color(1.0, 0.95, 0.85)  # theme-lint: ok (daylight itself, no skin)
	var sun_e := 0.0
	if is_instance_valid(rig):
		var hor: Variant = rig.get(&"_sky_hor_now")
		if hor is Color:
			sky = (hor as Color).lerp(Color.WHITE, 0.45)
		var sun := rig.get(&"sun_light") as DirectionalLight3D
		if is_instance_valid(sun) and sun.is_inside_tree():
			sun_dir = -sun.global_basis.z
			sun_col = sun.light_color
			sun_e = clampf(sun.light_energy / CLEAR_SUN, 0.0, 1.0)
			bright = lerpf(0.22, 1.0, sun_e)
			sun_col = sun_col.lerp(Color(1.0, 0.66, 0.34), 0.65 * (1.0 - smoothstep(0.25, 0.80, -sun_dir.y)))      # low, it is golden  # theme-lint: ok (daylight itself, no skin)
	share = day * bright
	var golden := sun_col.lerp(Color(1.0, 0.95, 0.88), 0.4)  # theme-lint: ok (daylight itself, no skin)
	var tone := sky.lerp(golden, 0.7 * smoothstep(0.35, 0.9, sun_e))
	tone.a = 1.0
	for sp: SpotLight3D in _spots:
		var e := SKY_E * share
		sp.light_energy = e
		sp.light_color = sky
		sp.visible = near and e > 0.02
		sp.shadow_enabled = sp.visible
	_bounce.light_energy = BOUNCE_E * share
	_bounce.light_color = tone.lerp(Color(1.0, 0.90, 0.76), 0.45)      # off boards and lime it comes back warmer  # theme-lint: ok (daylight itself, no skin)
	fill = _bounce.light_color * (FILL * share)
	_bounce.visible = near and _bounce.light_energy > 0.01


func fill_rgb() -> Vector3:
	return Vector3(fill.r, fill.g, fill.b)


## Whether an eye at `p` is in this room.
func holds(p: Vector3) -> bool:
	return _box.has_point(to_local(p))


## 1 by day, 0 once the windows are lit: the measure of the panes themselves (voxel_glow.gdshader).
static func day_of(night: float) -> float:
	return 1.0 - smoothstep(0.0, 0.35, night)


## What a lamp of such a room keeps of its strength.
static func lamp_keeps(night: float, hearth: bool) -> float:
	return lerpf(1.0, HEARTH_BY_DAY if hearth else LAMPS_BY_DAY, day_of(night))

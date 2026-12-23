class_name CombatFeedbackVfx
extends Node3D
## Voxel-cohesive combat feedback (docs/COMBAT_CONTROLS_AUDIT_SPEC.md 6.1): everything is cubes on the
## 1/16 m grid, unlit, shadowless, in two MultiMeshes (one draw call each).
##
##   - Telegraph: one marker per enemy winding up, the same in first and third person. Over the head, facing
##     the camera, a thin wind-up arc of ARC_SEGMENTS notched segments (cold iron) lights from both ends
##     toward its crown as the windup runs, so the time left reads as the gap still dark; under the crown a
##     chevron points down at the one who is about to strike. At the weapon (the blade of a fighter, the
##     jaws of a beast) a small glint pip sits from the start and opens into a four-point glint on the
##     last frames, when the whole marker turns white: "now".
##       Light attack gilt, heavy crimson enamel, on cold iron; with the colour-vision cue pref on, sky blue and
##       vermillion. The kind never rests on colour alone: a heavy blow has a thicker arc and a double chevron.
##       P3: small (a 4-voxel arc) and capped on screen (MARKER_SCREEN_CAP of the screen height), so a near enemy's
##       marker in first person is a mark over his head, not a sign over the compass; his body carries the tell.
##       Every part is a camera-facing bar on a soot backing one voxel wider, so it reads on sunlit grass,
##       sky and stone alike, and nothing hangs between the eye and the body: the arc is above the head and
##       the glint is on the weapon (hidden inside NEAR_CULL_M of the lens).
##     It is driven every frame from the enemy's own windup timer, so it lasts exactly as long as the windup
##     (never under the 0.40 s floor in feedback.json).
##   - Block spark: 8 separate motes of 1-2 voxels on a hot ramp (white-hot, gold, orange; a timber shield adds 2
##     wood chips) flying off the contact at once, plus a 2-voxel contact flash.
##   - Near the eye a burst cube is never larger than the lens can take: its edge is one voxel per
##     NEAR_VOXEL_STEP_M of distance (1 voxel inside 1.8 m, 2 inside 2.7 m, ...), and nothing is drawn inside
##     NEAR_CULL_M. Unshaded 19 cm cubes a metre from a first-person lens were flat tan rectangles a seventh
##     of the screen tall (measured by tools/visual_audit/fp_combat_frames.gd).
##   - A dying cube keeps its heat: it shrinks a voxel and cools from its colour to ember red in three steps.
##     (Stepping the brightness down turned hot gold into flat brown.)
##   - Parry spark: 6 bright cubes in a 60 degree cone plus the contact flash.
##   - Hit: 3 cubes of the target's material colour, thrown fast and gone in 0.16 s, plus a 0.09 s white
##     overlay on the target's meshes.
##   - Guard break: 8 cubes in a ring.
##   - P3 combat-feel (data/combat/impact_feel.json through CombatImpactFeel):
##       spawn_impact: a small hot core on the contact (never larger than a fist) and splinters of the material the
##       blow lands on, flying on the way the blade goes: sparks off metal, chips off wood, shards off bone, a scuff
##       of dust off leather and cloth, grit off stone. Flesh follows gameplay.gore (data/combat/gore.json): off, a
##       scuff of cloth; low, a short dark spray that leaves nothing; full, more of it, and drops that stay on the
##       floor. Scaled by the blow's weight, at most MAX_IMPACT_CUBES an impact.
##       spawn_heel_dust: dust from under the heels of a body driven back.
##       spawn_ring: a flat ring of cubes thrown out from the body (a parry).
##       set_opening: over a reeling enemy that can be riposted, a gold wedge that shrinks as the opening
##       closes (drawn with the telegraphs).
##
## Budget: at most 8 cubes per burst, 16 per impact, at most 96 live burst cubes (one draw call), at most 3 spark events per source per
## second (extra events are dropped here; their sound still plays). No GPUParticles and no RNG: burst
## directions come from a fixed golden-angle fan, so a replay draws the same sparks.

const VOXEL := 1.0 / 16.0
const MAX_BURST_CUBES := 96
const MAX_IMPACT_CUBES := 16              # one spawn_impact: the core and the splinters
const MAX_HEAVY_CUBES := 14               # one spawn_heavy_burst or spawn_heel_dust (P3)
const MAX_TELEGRAPH_CUBES := 192
const MAX_STAINS := 64                    # drops on the floor (gore full); the oldest makes room
const MAX_PER_EVENT := 8
const MAX_EVENTS_PER_SEC := 3
const ARC_SEGMENTS := 9                   # the wind-up arc: lights from both ends, 5 steps to its crown
const ARC_RADIUS_VOX := 4.0
const ARC_SPAN := 3.4                     # radians; a little more than a half circle, open below
const ARC_LIFT_M := 0.16                  # the arc's centre above the top of the head
## P3 (lead review 12-16: the arc was huge in first person and hid the compass): the whole marker (arc diameter)
## never covers more than this fraction of the screen height; a near enemy's marker is drawn smaller in the world.
const MARKER_SCREEN_CAP := 0.065
const STRIKE_FRAC := 0.85                 # windup fraction from which the marker shows "now"
const GLINT_PARTS := 4                    # two crossed bars, each on a soot backing
const CHEVRON_PARTS := 4                  # two bars, each on a soot backing; a heavy blow has two chevrons
const TELEGRAPH_CUBES := ARC_SEGMENTS * 2 + CHEVRON_PARTS + GLINT_PARTS             # a light blow's marker
const TELEGRAPH_CUBES_HEAVY := ARC_SEGMENTS * 2 + CHEVRON_PARTS * 2 + GLINT_PARTS   # a heavy blow's
const BLOCK_SPARK_CUBES := 8
const CORE_LIGHT_VOX := 1.0               # a landed blow's core: a knuckle ...
const CORE_HEAVY_VOX := 2.0               # ... or a fist (12 cm)
const CORE_TURN := Basis(Vector3(0.7071, 0.7071, 0.0), Vector3(-0.4082, 0.4082, 0.8165), Vector3(0.5774, -0.5774, 0.5774))   # on its corner
const CORE_LIFE_S := 0.03                   # it is there and gone: two frames at 60
const BLOCK_MOTE_SCREEN := 0.008          # P3: a block spark mote, at least this much (still a mote, not a blob)
const SPLINTER_SCREEN := 0.006            # and each splinter at least this much (they read at 5-8 m; 0.012 made gravel of them)
const MOTE_SCREEN_CAP := 0.015            # P3 round four: near the eye a mote is at most this much of the screen height ...
const FLASH_SCREEN_CAP := 0.05            # ... and a contact flash this much (a voxel a metre from the lens was a flat square)
const SPARK_STRETCH := 0.022              # s: a block or parry mote is drawn as a streak this much of its travel long
const HIT_LIFE_S := 0.16
const NEAR_CULL_M := 0.9
const NEAR_SHRINK_M := 1.4                # from here to NEAR_CULL_M a cube shrinks away: it never stands large before the lens and is gone
## P3 round five: a guard's spark is struck on the far side of the hero, where his own back hides it from a lens behind
## him, and a near foe's hair hides the tell over his head in first person. Both are drawn this much nearer the lens on
## the same line of sight: the same place on the screen, in front of the body.
const SPARK_PULL_M := 1.1
const TELL_PULL_M := 0.5
const NEAR_VOXEL_STEP_M := 0.9            # a burst cube's edge is at most one voxel per this much distance
const GOLDEN_ANGLE := 2.39996323

## Colours are sRGB as written (the cube material reads vertex colour as sRGB; before, these were taken as
## linear light and the amber came out pale yellow).
const COLOR_TELEGRAPH_LIGHT := Color(0.93, 0.74, 0.34)    # gilt (P3: iron and gilt, not traffic-light orange)
const COLOR_TELEGRAPH_HEAVY := Color(0.72, 0.17, 0.10)    # crimson enamel on iron (was pure red)
## With `accessibility.colour_blind_cues` on (any mode): Okabe-Ito sky blue and vermillion, apart for every
## common colour-vision type and apart in lightness too.
const COLOR_TELEGRAPH_LIGHT_CB := Color(0.34, 0.71, 0.91)
const COLOR_TELEGRAPH_HEAVY_CB := Color(0.84, 0.37, 0.0)
const COLOR_TELEGRAPH_STRIKE := Color(1.0, 0.95, 0.80)
const COLOR_TELEGRAPH_SOOT := Color(0.10, 0.06, 0.04)
const COLOR_TELEGRAPH_TRACK := Color(0.26, 0.25, 0.26)   # cold iron: the arc not yet lit
const COLOR_EMBER := Color(0.78, 0.20, 0.05)             # what every burst cube cools to
const COLOR_BLOCK_METAL := Color(1.0, 0.78, 0.30)
## P3 block spark, hottest to coolest: a few white-hot motes, then gold, then orange (falloff, never one flat yellow).
const BLOCK_SPARK_RAMP: Array[Color] = [Color(1.0, 0.97, 0.86), Color(1.0, 0.86, 0.46), Color(1.0, 0.74, 0.26), Color(1.0, 0.56, 0.16)]
const COLOR_BLOCK_TIMBER := Color(0.62, 0.42, 0.22)
const COLOR_PARRY := Color(1.0, 0.95, 0.70)
const COLOR_FLASH := Color(1.0, 1.0, 0.94)
const COLOR_GUARD_BREAK := Color(1.0, 0.42, 0.16)
const COLOR_OPENING := Color(1.0, 0.86, 0.45)             # P3: a riposte opening over a reeling enemy
const MATERIAL_COLORS := {
	"flesh": Color(0.95, 0.86, 0.70),        # a white-hot hit flash, not blood (dark fantasy, no gore)
	"cloth": Color(0.72, 0.66, 0.52),
	"leather": Color(0.50, 0.33, 0.18),
	"plate": Color(0.78, 0.80, 0.84),
	"metal": Color(0.78, 0.80, 0.84),
	"mail": Color(0.66, 0.68, 0.72),
	"bone": Color(0.86, 0.82, 0.70),
	"wood": Color(0.62, 0.42, 0.22),
	"fur": Color(0.44, 0.36, 0.28),
}

var _burst_mmi: MultiMeshInstance3D
var _matter_mmi: MultiMeshInstance3D        # the same cubes that are not fire: they lie in the place's own light
var _tele_mmi: MultiMeshInstance3D
var _stain_mmi: MultiMeshInstance3D
var _stains := 0                            # ever laid; the next takes place _stains % MAX_STAINS
var _cubes: Array[Dictionary] = []          # {pos, vel, life, max_life, size, color, hang}
var _telegraphs: Dictionary = {}            # id -> {at, progress, heavy, seen}
var _openings: Dictionary = {}              # id -> {at, height, frac, seen} (P3: riposte openings)
var impacts_spawned := 0                    # P3: spawn_impact calls that drew something
var _event_times: Dictionary = {}           # source id -> Array[float] of recent event clock times
var _flashes: Array[Dictionary] = []        # {nodes: Array, t: float}
var _clock := 0.0
var _overlay_mat: Material
var _drawn_kind := PackedByteArray()      # what the last step drew (see debug_drawn_cubes)
var _drawn_pos := PackedVector3Array()
var _drawn_scale := PackedVector3Array()
var _drawn_col := PackedColorArray()
var events_spawned := 0
var events_dropped := 0
var colour_blind := false                 # set_colour_blind_mode


func _init() -> void:
	name = "CombatFeedbackVfx"
	_burst_mmi = _make_mmi("BurstCubes", MAX_BURST_CUBES)
	_tele_mmi = _make_mmi("TelegraphCubes", MAX_TELEGRAPH_CUBES)
	add_child(_burst_mmi)
	add_child(_tele_mmi)
	_matter_mmi = _make_mmi("MatterCubes", MAX_BURST_CUBES)
	_stain_mmi = _make_mmi("FloorDrops", MAX_STAINS)
	var stain_mat := (_stain_mmi.multimesh.mesh as BoxMesh).material as StandardMaterial3D
	stain_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL      # they lie in the place's own light
	stain_mat.disable_receive_shadows = false
	stain_mat.roughness = 0.7
	(_matter_mmi.multimesh.mesh as BoxMesh).material = stain_mat
	add_child(_matter_mmi)
	add_child(_stain_mmi)
	# The flash multiplies what is drawn under it, so it is the same share brighter in a sunlit yard and in a barrow.
	# An unshaded white was a mild flash in daylight and a white cut-out underground (round seven: the hero's shield
	# stood white in the halls); a lit white burned out under the interior's body lights.
	var fsh := Shader.new()
	fsh.code = "shader_type spatial;\nrender_mode blend_mul, unshaded, depth_draw_never, shadows_disabled, fog_disabled;\nuniform float gain = 1.3;\nvoid fragment() { ALBEDO = vec3(gain, gain, gain * 0.94); }\n"
	var fm := ShaderMaterial.new()
	fm.shader = fsh
	_overlay_mat = fm


static func _make_mmi(node_name: String, count: int) -> MultiMeshInstance3D:
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.disable_receive_shadows = true
	box.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = box
	mm.instance_count = count
	mm.visible_instance_count = 0
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.top_level = true
	mmi.custom_aabb = AABB(Vector3(-4096, -512, -4096), Vector3(8192, 1024, 8192))
	mmi.visible = false
	return mmi


static func snap(p: Vector3) -> Vector3:
	return (p / VOXEL).round() * VOXEL


func live_cube_count() -> int:
	return _cubes.size()


func telegraph_count() -> int:
	return _telegraphs.size()


func telegraph_cube_count() -> int:
	return _tele_mmi.multimesh.visible_instance_count


func has_telegraph(id: String) -> bool:
	return _telegraphs.has(id)


## Every box drawn by the last step(): [{kind: "burst"|"telegraph", pos, size, scale, color}] (size is the
## longest edge in metres). Kept beside the MultiMeshes because a headless renderer stores no instance data.
## For audits and tests; nothing in play reads it.
func debug_drawn_cubes() -> Array:
	var out: Array = []
	for i in _drawn_pos.size():
		var sc := _drawn_scale[i]
		out.append({"kind": "burst" if _drawn_kind[i] == 0 else "telegraph", "pos": _drawn_pos[i],
			"size": maxf(sc.x, maxf(sc.y, sc.z)), "scale": sc, "color": _drawn_col[i]})
	return out


func _put(mm: MultiMesh, index: int, kind: int, basis: Basis, scale: Vector3, pos: Vector3, col: Color) -> void:
	mm.set_instance_transform(index, Transform3D(basis.scaled_local(scale), pos))
	mm.set_instance_color(index, col)
	_drawn_kind.append(kind)
	_drawn_pos.append(pos)
	_drawn_scale.append(scale)
	_drawn_col.append(col)


func _event_allowed(source: String) -> bool:
	var times: Array = _event_times.get(source, [])
	var kept: Array = []
	for t_v: Variant in times:
		if _clock - float(t_v) < 1.0:
			kept.append(t_v)
	if kept.size() >= MAX_EVENTS_PER_SEC:
		_event_times[source] = kept
		events_dropped += 1
		return false
	kept.append(_clock)
	_event_times[source] = kept
	events_spawned += 1
	return true


## `count` cubes from `at` in a cone of `cone_deg` about `normal`. Returns how many were spawned.
func _burst(at: Vector3, normal: Vector3, color: Color, count: int, cone_deg: float, speed: float,
		life: float, size_vox := 1.0, hang := 0.05) -> int:
	var n := normal.normalized() if normal.length_squared() > 0.0001 else Vector3.UP
	var tangent := n.cross(Vector3.UP)
	if tangent.length_squared() < 0.001:
		tangent = n.cross(Vector3.RIGHT)
	tangent = tangent.normalized()
	var bitangent := n.cross(tangent).normalized()
	var want := mini(count, MAX_PER_EVENT)
	var made := 0
	for i in want:
		if _cubes.size() >= MAX_BURST_CUBES:
			break
		var ang := GOLDEN_ANGLE * float(i + 1)
		var spread := deg_to_rad(cone_deg * 0.5) * sqrt((float(i) + 0.5) / float(want))
		var dir := (n * cos(spread) + (tangent * cos(ang) + bitangent * sin(ang)) * sin(spread)).normalized()
		_cubes.append({
			"pos": at, "vel": dir * speed * (0.75 + 0.5 * float((i * 7) % 5) / 4.0),
			"life": life, "max_life": life, "size": size_vox * VOXEL, "color": color, "hang": hang,
		})
		made += 1
	return made


## The contact of a landed blow: one small hot cube, turned on its corner, for three frames. (Before: a white four-point
## star of 4-voxel cubes, 20 to 30 cm across; it hid the wound, the blade and what the blow did to him.)
func _core(at: Vector3, heavy: bool) -> int:
	if _cubes.size() >= MAX_BURST_CUBES:
		return 0
	_cubes.append({"pos": at, "vel": Vector3.ZERO, "life": CORE_LIFE_S, "max_life": CORE_LIFE_S,
		"size": (CORE_HEAVY_VOX if heavy else CORE_LIGHT_VOX) * VOXEL, "color": COLOR_FLASH, "hang": 1.0, "cool": COLOR_BLOCK_METAL, "core": true})
	return 1


## A thin cold line along the blade's edge `from` -> `to` as it lands, for a blow in the dark (impact_feel.json vfx.glint).
func spawn_glint(from: Vector3, to: Vector3, spec: Dictionary) -> int:
	var way := to - from
	if _cubes.size() >= MAX_BURST_CUBES or way.length() < 0.05:
		return 0
	var life := float(spec.get("life_s", 0.03))
	var size := Vector3(float(spec.get("thick_m", 0.012)), float(spec.get("thick_m", 0.012)), minf(way.length(), float(spec.get("length_m", 0.45))))
	_cubes.append({"pos": to - way.normalized() * size.z * 0.5, "vel": Vector3.ZERO, "life": life, "max_life": life, "size": size.z,
		"color": Color.html(String(spec.get("color", "#9fb6cc"))), "hang": 1.0, "line": size, "way": way.normalized()})
	return 1


func _flash_cube(at: Vector3, size_vox := 4.0, life := 0.12) -> void:
	if _cubes.size() >= MAX_BURST_CUBES:
		return
	_cubes.append({"pos": at, "vel": Vector3.ZERO, "life": life, "max_life": life, "size": size_vox * VOXEL,
		"color": COLOR_FLASH, "hang": 1.0})


## A blocked hit: 8 separate motes flying off the point of contact and a small contact flash. (P3, lead review
## 12-16: 6 three-voxel cubes that hung still for 0.1 s merged into one flat yellow blob over both heads.) Now each
## mote is one or two voxels, leaves at once at its own speed, and is shaded along a hot ramp (white-hot, gold,
## orange) so the burst has a core and a falloff.
func spawn_block_spark(at: Vector3, normal: Vector3, timber := false, source := "player") -> int:
	if not _event_allowed(source):
		return 0
	at = toward_lens(at, SPARK_PULL_M)
	_flash_cube(at, 2.0, 0.06)
	var first := _cubes.size()
	var n := 1 + _burst(at, normal, COLOR_BLOCK_METAL, BLOCK_SPARK_CUBES, 150.0, 4.2, 0.34, 2.0, 0.0)
	for i in range(first, _cubes.size()):
		var k := i - first
		var c: Dictionary = _cubes[i]
		c["color"] = BLOCK_SPARK_RAMP[mini(int(float(k) * float(BLOCK_SPARK_RAMP.size()) / float(BLOCK_SPARK_CUBES)), BLOCK_SPARK_RAMP.size() - 1)]
		c["size"] = (1.0 if k < 3 or k % 2 == 1 else 2.0) * VOXEL     # the white-hot ones are the smallest
		c["vel"] = (c["vel"] as Vector3) * (1.35 if k < 3 else 1.0)
		c["life"] = float(c["life"]) * (0.7 if k < 3 else 1.0)
		c["max_life"] = c["life"]
		c["min_screen"] = BLOCK_MOTE_SCREEN
		c["streak"] = true
	# A timber shield throws two wood chips with it.
	if timber:
		n += _burst(at, -normal + Vector3.UP, COLOR_BLOCK_TIMBER, 2, 60.0, 1.6, 0.34, 1.0, 0.04)
	return n


## A parry: 6 bright cubes in a 60 degree cone and a contact flash.
func spawn_parry_spark(at: Vector3, normal: Vector3, source := "player") -> int:
	if not _event_allowed(source):
		return 0
	at = toward_lens(at, SPARK_PULL_M)
	_flash_cube(at, 3.0, 0.1)
	var first := _cubes.size()
	var n := 1 + _burst(at, normal, COLOR_PARRY, 6, 60.0, 3.6, 0.30, 2.0, 0.0)
	# P3: separate motes with a falloff, like the block spark: the first two white-hot and small.
	for i in range(first, _cubes.size()):
		var k := i - first
		_cubes[i]["color"] = COLOR_FLASH if k < 2 else (COLOR_PARRY if k < 4 else BLOCK_SPARK_RAMP[2])
		_cubes[i]["size"] = (1.0 if k < 2 else 2.0) * VOXEL
		_cubes[i]["min_screen"] = BLOCK_MOTE_SCREEN
		_cubes[i]["streak"] = true
	return n


## A landed hit: 3 cubes in the target's material colour and a contact flash. They fly at once and are gone
## in HIT_LIFE_S: dark red cubes that hung for 0.3 s read as debris stuck in the air, not as a blow.
func spawn_hit(at: Vector3, normal: Vector3, material := "flesh", source := "player") -> int:
	if not _event_allowed(source):
		return 0
	_flash_cube(at)
	return 1 + _burst(at, normal, MATERIAL_COLORS.get(material, MATERIAL_COLORS["cloth"]) as Color, 3, 70.0, 3.4, HIT_LIFE_S, 1.5, 0.0)


## A guard break: 8 cubes in a ring.
func spawn_guard_break(at: Vector3, source := "player") -> int:
	if not _event_allowed(source):
		return 0
	return _burst(at, Vector3.UP, COLOR_GUARD_BREAK, 8, 180.0, 2.8, 0.36, 2.0, 0.06)


## A short white flash over every mesh under `root` (the hit-confirm on the target).
func flash_target(root: Node, seconds := 0.09) -> int:
	if root == null or not is_instance_valid(root):
		return 0
	var nodes: Array = []
	_collect_meshes(root, nodes)
	if nodes.is_empty():
		return 0
	for n: GeometryInstance3D in nodes:
		n.material_overlay = _overlay_mat
	_flashes.append({"nodes": nodes, "t": seconds})
	return nodes.size()


static func _collect_meshes(n: Node, out: Array) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null and (n as MeshInstance3D).visible:
		out.append(n)
	for c: Node in n.get_children(true):      # a rig's merged skin is an internal child: without it only his shield and blade flashed
		_collect_meshes(c, out)


## Call every frame an enemy is winding up. `progress` 0..1 through the windup; `at` its feet; `body` the
## enemy's node, if any: the glint goes on its weapon (a RigActor's `weapon`) or, for a beast, at its jaws.
func set_telegraph(id: String, at: Vector3, progress: float, heavy := false, height := 1.7, body: Node3D = null) -> void:
	_telegraphs[id] = {"at": at, "progress": clampf(progress, 0.0, 1.0), "heavy": heavy, "height": height,
		"body": body, "seen": true}


## `accessibility.colour_blind_cues` for the player who sees these: anything but "off" swaps the palette.
func set_colour_blind_mode(mode: String) -> void:
	colour_blind = mode != "" and mode != "off"


## How much of its full size a marker centred at `centre` is drawn at (1.0 far away; less near the lens, so the
## arc's diameter never covers more than MARKER_SCREEN_CAP of the screen height).
func marker_scale(centre: Vector3) -> float:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return 1.0
	var d := maxf(cam.global_position.distance_to(centre), 0.05)
	var view_h := 2.0 * d * tan(deg_to_rad(cam.fov) * 0.5)
	return clampf(MARKER_SCREEN_CAP * view_h / (2.0 * ARC_RADIUS_VOX * VOXEL), 0.15, 1.0)


## `p` moved up to `m` metres toward the lens along the line of sight (at most 0.35 of the way).
func toward_lens(p: Vector3, m: float) -> Vector3:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return p
	var to := cam.global_position - p
	return p + to.normalized() * minf(m, to.length() * 0.35)


## The colour of a telegraph of this kind at this point of its windup.
func telegraph_color(heavy: bool, progress: float) -> Color:
	if progress >= STRIKE_FRAC:
		return COLOR_TELEGRAPH_STRIKE
	if colour_blind:
		return COLOR_TELEGRAPH_HEAVY_CB if heavy else COLOR_TELEGRAPH_LIGHT_CB
	return COLOR_TELEGRAPH_HEAVY if heavy else COLOR_TELEGRAPH_LIGHT


## Where the glint sits: a little way up a fighter's weapon from the grip, a beast's jaws, else the crown
## of the arc.
static func glint_point(body: Node3D, at: Vector3, height: float) -> Vector3:
	if body != null and is_instance_valid(body) and body.is_inside_tree():
		var w: Variant = body.get("weapon") if "weapon" in body else null
		if w is Node3D and is_instance_valid(w) and (w as Node3D).is_inside_tree():
			var wx := (w as Node3D).global_transform
			return wx * Vector3(0.0, 0.0, 9.0 * VOXEL)
		var fwd := body.global_basis.z
		fwd.y = 0.0
		if fwd.length_squared() > 0.0001:
			return at + fwd.normalized() * 0.55 + Vector3(0.0, height * 0.62, 0.0)
	return at + Vector3(0.0, height + ARC_LIFT_M + ARC_RADIUS_VOX * VOXEL, 0.0)


## A blow landing on `material_class` (CombatImpactFeel.material_class: sparks, chips, shards, dust, grit, spray, runes).
## `spec` is that class's row of impact_feel.json (vfx.classes, or vfx.spray by the gore level); `scale` the blow's weight
## scale; `along` the way the blade goes (zero: thrown back along `normal`). `floor_y`: where drops that stay come to lie
## (spec.drops, gore full only). Returns the cubes spawned.
func spawn_impact(at: Vector3, normal: Vector3, material_class: String, spec: Dictionary, scale := 1.0,
		along := Vector3.ZERO, source := "player", floor_y := -INF) -> int:
	if not _event_allowed(source):
		return 0
	impacts_spawned += 1
	var made := _core(at, scale > 1.0) if material_class == "sparks" else 0      # only steel on steel is bright
	var start := _cubes.size()
	made += _throw(at, normal, along, spec, clampi(roundi(float(spec.get("count", 4)) * scale), 3, MAX_IMPACT_CUBES - made), scale)
	_dress(start, material_class, spec, floor_y)
	return made


## `count` splinters of `spec` from `at`, on the blade's way `along` and a little toward the lens (`normal`), the ones
## nearest its line the fastest.
func _throw(at: Vector3, normal: Vector3, along: Vector3, spec: Dictionary, count: int, scale: float) -> int:
	var n := normal.normalized() if normal.length_squared() > 0.0001 else Vector3.UP
	if along.length_squared() > 0.0001:
		n = (along.normalized() + n * 0.3 + Vector3.UP * 0.12).normalized()
	var side := n.cross(Vector3.UP if absf(n.y) < 0.95 else Vector3.RIGHT).normalized()
	var over := n.cross(side).normalized()
	var cols: Array = spec.get("colors", ["#ffffff"])
	var half := deg_to_rad(float(spec.get("cone_deg", 60.0)) * 0.5)
	var speed := float(spec.get("speed", 3.0)) * lerpf(1.0, scale, 0.6)
	var life := float(spec.get("life_s", 0.35)) * lerpf(1.0, scale, 0.25)
	var size := float(spec.get("size_vox", 1.0)) * VOXEL
	var made := 0
	for i in count:
		if _cubes.size() >= MAX_BURST_CUBES:
			break
		var out := sqrt((float(i) + 0.5) / float(count))          # 0 on the blade's line, 1 at the cone's edge
		var ang := GOLDEN_ANGLE * float(i + 1)
		var dir := (n * cos(half * out) + (side * cos(ang) + over * sin(ang)) * sin(half * out)).normalized()
		_cubes.append({"pos": at + dir * VOXEL * 0.5, "vel": dir * speed * lerpf(1.25, 0.55, out) * (0.85 + 0.3 * float((i * 7) % 5) / 4.0),
			"life": life * (0.7 + 0.3 * float((i * 3) % 4) / 3.0), "max_life": life, "size": size,
			"color": Color.html(String(cols[mini(int(out * float(cols.size())), cols.size() - 1)])), "hang": 0.0})
		made += 1
	return made


## How the cubes from `start` on fly and die: by the material they are of.
func _dress(start: int, material_class: String, spec: Dictionary, floor_y: float) -> void:
	var drops := int(spec.get("drops", 0)) if floor_y > -INF else 0
	for i in range(start, _cubes.size()):
		var c: Dictionary = _cubes[i]
		c["grav"] = float(spec.get("gravity", 9.0))
		c["min_screen"] = float(spec.get("min_screen", SPLINTER_SCREEN))
		c["streak"] = bool(spec.get("sliver", false))
		c["thick"] = float(spec.get("thick", 0.6))
		c["stretch"] = float(spec.get("stretch", 1.0))
		c["matter"] = not (material_class in ["sparks", "runes"])
		match material_class:
			"sparks":
				pass                                              # they cool to ember
			"dust":
				c["drag"] = 4.0
				c["cool"] = Color(0.36, 0.32, 0.28)
			"runes":
				c["cool"] = Color(0.30, 0.50, 0.70)
			"spray":
				c["cool"] = (c["color"] as Color).darkened(0.35)
				c["drag"] = 1.5
				if i - start < drops:
					c["drop_y"] = floor_y
					c["life"] = 1.2                           # it falls until it lies
					c["max_life"] = 1.2
			_:
				c["cool"] = (c["color"] as Color).darkened(0.45)


## P3: a flat ring of `cubes` thrown out from `at` (a stagger at the body, a riposte).
func spawn_ring(at: Vector3, radius: float, color: Color, cubes := 8, life := 0.35, source := "player") -> int:
	if not _event_allowed(source + ":ring"):
		return 0
	var made := 0
	for i in mini(cubes, MAX_IMPACT_CUBES):
		if _cubes.size() >= MAX_BURST_CUBES:
			break
		var a := TAU * float(i) / float(cubes)
		var d := Vector3(cos(a), 0.0, sin(a))
		_cubes.append({"pos": at + d * radius * 0.35, "vel": d * (radius / maxf(life, 0.05)) * 1.6, "life": life,
			"max_life": life, "size": 2.0 * VOXEL, "color": color, "hang": 1.0, "grav": 0.0, "drag": 5.0})
		made += 1
	return made


## The extra weight of a heavy blow, a riposte or a kill: more of the material, thrown wider and faster along the blow.
## `factor` > 1 scales count and speed. At most MAX_HEAVY_CUBES cubes; no second flash.
func spawn_heavy_burst(at: Vector3, normal: Vector3, material_class: String, spec: Dictionary, factor: float,
		along := Vector3.ZERO, source := "player", floor_y := -INF) -> int:
	if factor <= 1.0 or not _event_allowed(source + ":heavy"):
		return 0
	var wide := spec.duplicate()
	wide["cone_deg"] = minf(float(spec.get("cone_deg", 60.0)) * 1.5, 170.0)
	var start := _cubes.size()
	var made := _throw(at, normal, along, wide, clampi(roundi(float(spec.get("count", 4)) * factor), 3, MAX_HEAVY_CUBES), factor)
	_dress(start, material_class, wide, floor_y)
	return made


## Dust from under the heels of a body driven back: two low scuffs, one from each foot, along `dir`. (Before: a ring of
## twelve 19 cm cubes round his feet.)
func spawn_heel_dust(feet: Vector3, dir: Vector3, spec: Dictionary, source := "player") -> int:
	if not _event_allowed(source + ":ground"):
		return 0
	var d := Vector3(dir.x, 0.0, dir.z)
	d = d.normalized() if d.length_squared() > 0.0001 else Vector3.BACK
	var side := d.cross(Vector3.UP)
	var life := float(spec.get("life_s", 0.45))
	var col := Color.html(String(spec.get("color", "#a8987c")))
	var made := 0
	for i in mini(int(spec.get("cubes", 8)), MAX_HEAVY_CUBES):
		if _cubes.size() >= MAX_BURST_CUBES:
			break
		var foot := side * (0.12 if i % 2 == 0 else -0.12)
		var k := float(i / 2)
		var fan := side * (0.35 if i % 4 < 2 else -0.35) * (0.4 + 0.3 * k)
		_cubes.append({"pos": feet + foot + Vector3(0.0, 0.5 * VOXEL, 0.0), "vel": d * (1.7 - 0.3 * k) + fan + Vector3(0.0, 0.55 + 0.12 * k, 0.0),
			"life": life * (1.0 - 0.1 * k), "max_life": life, "size": float(spec.get("size_vox", 1.0)) * VOXEL, "color": col, "hang": 0.0,
			"grav": 0.6, "drag": 4.0, "cool": col.darkened(0.3), "min_screen": SPLINTER_SCREEN, "matter": true})
		made += 1
	return made


## A drop that has reached the floor stays there, flat (gore full).
func _lay_drop(at: Vector3, y: float, col: Color) -> void:
	var mm := _stain_mmi.multimesh
	var w := VOXEL * (1.0 + 0.5 * float(_stains % 3))
	mm.set_instance_transform(_stains % MAX_STAINS, Transform3D(Basis.from_scale(Vector3(w, 0.012, VOXEL)).rotated(Vector3.UP, GOLDEN_ANGLE * float(_stains)), Vector3(at.x, y + 0.004, at.z)))
	mm.set_instance_color(_stains % MAX_STAINS, col)
	_stains += 1
	mm.visible_instance_count = mini(_stains, MAX_STAINS)
	_stain_mmi.visible = true


func stain_count() -> int:
	return mini(_stains, MAX_STAINS)


## P3: call every frame an enemy is open to a riposte. `frac` 1 at the start of the opening, 0 as it closes.
func set_opening(id: String, at: Vector3, height: float, frac: float) -> void:
	_openings[id] = {"at": at, "height": height, "frac": clampf(frac, 0.0, 1.0), "seen": true}


func opening_count() -> int:
	return _openings.size()


func _draw_openings(tm: MultiMesh, n: int) -> int:
	var stale: Array = []
	var right := _view_right()
	var facing := Basis(right, Vector3.UP, right.cross(Vector3.UP))
	for id: Variant in _openings.keys():
		var o: Dictionary = _openings[id]
		if not bool(o["seen"]):
			stale.append(id)
			continue
		o["seen"] = false
		if n + 8 > MAX_TELEGRAPH_CUBES:
			continue
		var frac := float(o["frac"])
		# A solid downward wedge over the head, pointing at the body to strike: four level bars, each narrower than
		# the one above (no slanted strokes, so it reads as one shape at any size). Its width runs from 8 voxels
		# down to 4 as the opening closes.
		var half := lerpf(2.0, 4.0, frac)
		var c0 := (o["at"] as Vector3) + Vector3(0.0, float(o["height"]) + ARC_LIFT_M + 0.12, 0.0)
		var ms := marker_scale(c0)
		var c := (o["at"] as Vector3) + Vector3(0.0, float(o["height"]) + (ARC_LIFT_M + 0.12) * ms, 0.0)
		var col := Color(1.0, 1.0, 1.0) if colour_blind else COLOR_OPENING
		for q in 4:
			var w := half * 2.0 * (1.0 - float(q) * 0.25) * ms
			n = _bar(tm, n, facing, c - facing.y * (float(q) * VOXEL * ms), 0.0, w, ms, col, ms)
	for id: Variant in stale:
		_openings.erase(id)
	return n


func clear_telegraph(id: String) -> void:
	_telegraphs.erase(id)


func clear_all() -> void:
	_telegraphs.clear()
	_openings.clear()
	_cubes.clear()
	for f: Dictionary in _flashes:
		_end_flash(f)
	_flashes.clear()
	_burst_mmi.multimesh.visible_instance_count = 0
	_matter_mmi.multimesh.visible_instance_count = 0
	_matter_mmi.visible = false
	_tele_mmi.multimesh.visible_instance_count = 0
	_stains = 0
	_stain_mmi.multimesh.visible_instance_count = 0
	_stain_mmi.visible = false
	_burst_mmi.visible = false
	_tele_mmi.visible = false


func _end_flash(f: Dictionary) -> void:
	for n_v: Variant in (f["nodes"] as Array):
		if is_instance_valid(n_v) and (n_v as GeometryInstance3D).material_overlay == _overlay_mat:
			(n_v as GeometryInstance3D).material_overlay = null


func _exit_tree() -> void:
	for f: Dictionary in _flashes:
		_end_flash(f)
	_flashes.clear()


## Advances bursts and flashes and rebuilds both MultiMeshes. Telegraphs not refreshed since the last step
## are dropped, so an enemy that stops winding up loses its tell at once.
func step(dt: float) -> void:
	_clock += dt
	# Flashes
	var kept_f: Array[Dictionary] = []
	for f: Dictionary in _flashes:
		f["t"] = float(f["t"]) - dt
		if float(f["t"]) <= 0.0:
			_end_flash(f)
		else:
			kept_f.append(f)
	_flashes = kept_f

	# Burst cubes
	var glow := _burst_mmi.multimesh
	var kept: Array[Dictionary] = []
	for c: Dictionary in _cubes:
		c["life"] = float(c["life"]) - dt
		if float(c["life"]) <= 0.0:
			continue
		var age := float(c["max_life"]) - float(c["life"])
		var vel: Vector3 = c["vel"]
		if age > float(c["hang"]):
			vel.y -= float(c.get("grav", 9.8)) * dt
			vel *= 1.0 - minf(1.0, float(c.get("drag", 0.0)) * dt)
			c["vel"] = vel
		c["pos"] = (c["pos"] as Vector3) + vel * dt
		if c.has("drop_y") and (c["pos"] as Vector3).y <= float(c["drop_y"]):
			_lay_drop(c["pos"] as Vector3, float(c["drop_y"]), (c["color"] as Color).darkened(0.25))
			continue
		kept.append(c)
	_cubes = kept
	# A cube closer to the eye than NEAR_CULL_M is not drawn: in first person a hit on the player throws its
	# cubes from his own chest, and a 9 cm cube 20 cm from the lens fills a tenth of the screen.
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	_drawn_kind.resize(0)
	_drawn_pos.resize(0)
	_drawn_scale.resize(0)
	_drawn_col.resize(0)
	var nowhere := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.0001), Vector3(0.0, -4000.0, 0.0))
	var any_matter := false
	for i in _cubes.size():
		var c: Dictionary = _cubes[i]
		# A cube has the same number in both meshes and is drawn by one: fire by its own light, dust and splinters by the place's.
		var matter := bool(c.get("matter", false))
		any_matter = any_matter or matter
		var mm := _matter_mmi.multimesh if matter else glow
		(glow if matter else _matter_mmi.multimesh).set_instance_transform(i, nowhere)
		if cam != null and cam.global_position.distance_to(c["pos"] as Vector3) < NEAR_CULL_M:
			mm.set_instance_transform(i, nowhere)
			continue
		var frac := float(c["life"]) / maxf(float(c["max_life"]), 0.001)
		# Three steps, not a smooth fade: full size and colour, then a voxel smaller and half way to ember,
		# then one voxel of ember. It stays a glowing thing to the end.
		var stage := clampi(int(ceilf(frac * 3.0)), 1, 3)
		var edge_vox := maxf(1.0, roundf(float(c["size"]) / VOXEL) - float(3 - stage))
		if stage == 1:
			edge_vox = 1.0
		if bool(c.get("core", false)):
			edge_vox = maxf(1.0, roundf(float(c["size"]) / VOXEL))      # the core holds its size and is gone
		elif cam != null:
			var dcam := cam.global_position.distance_to(c["pos"] as Vector3)
			edge_vox = minf(edge_vox, maxf(1.0, floorf(dcam / NEAR_VOXEL_STEP_M)))
			var ms := float(c.get("min_screen", 0.0))
			if ms > 0.0 and stage > 1:
				# P3: far away, an impact mote is never smaller on screen than min_screen (still under the near cap).
				var floor_vox := ceilf(ms * 2.0 * dcam * tan(deg_to_rad(cam.fov) * 0.5) / VOXEL)
				edge_vox = maxf(edge_vox, minf(floor_vox, maxf(1.0, floorf(dcam / NEAR_VOXEL_STEP_M))))
		var col: Color = (c["color"] as Color).lerp(c.get("cool", COLOR_EMBER) as Color, float(3 - stage) * 0.5)
		var edge := edge_vox * VOXEL
		var at := snap(c["pos"] as Vector3)
		if cam != null:
			var from_lens := cam.global_position.distance_to(at)
			var cap := (FLASH_SCREEN_CAP if float(c["hang"]) >= 1.0 else MOTE_SCREEN_CAP) * 2.0 * from_lens * tan(deg_to_rad(cam.fov) * 0.5)
			cap *= clampf((from_lens - NEAR_CULL_M) / (NEAR_SHRINK_M - NEAR_CULL_M), 0.0, 1.0)
			if edge > cap:
				# finer than the grid: it flies, it does not step
				at = c["pos"] as Vector3
				edge = maxf(cap, 0.0001)
		var v: Vector3 = c["vel"]
		if c.has("line"):
			var line_way: Vector3 = c["way"]
			_put(mm, i, 0, Basis.looking_at(line_way, Vector3.UP if absf(line_way.y) < 0.95 else Vector3.RIGHT), c["line"] as Vector3, c["pos"] as Vector3, c["color"] as Color)
			continue
		if bool(c.get("core", false)):
			_put(mm, i, 0, CORE_TURN, Vector3.ONE * edge, c["pos"] as Vector3, Color(col.r, col.g, col.b, 1.0))
			continue
		if bool(c.get("streak", false)) and v.length() > 0.5:
			var fwd := v.normalized()
			var b := Basis.looking_at(fwd, Vector3.UP if absf(fwd.y) < 0.95 else Vector3.RIGHT)
			_put(mm, i, 0, b, Vector3(edge * float(c.get("thick", 0.6)), edge * float(c.get("thick", 0.6)), maxf(edge, minf(v.length() * SPARK_STRETCH * float(c.get("stretch", 1.0)), minf(edge * 4.0, 2.0 * VOXEL)))), at, Color(col.r, col.g, col.b, 1.0))
		else:
			_put(mm, i, 0, Basis.IDENTITY, Vector3.ONE * edge, at, Color(col.r, col.g, col.b, 1.0))
	glow.visible_instance_count = _cubes.size()
	_burst_mmi.visible = not _cubes.is_empty()
	_matter_mmi.multimesh.visible_instance_count = _cubes.size()
	_matter_mmi.visible = any_matter

	# Telegraphs
	var tm := _tele_mmi.multimesh
	var tele_cam := cam
	var n := 0
	var stale: Array = []
	for id: Variant in _telegraphs.keys():
		var t: Dictionary = _telegraphs[id]
		if not bool(t["seen"]):
			stale.append(id)
			continue
		t["seen"] = false
		var p := float(t["progress"])
		var at: Vector3 = t["at"]
		var h := float(t["height"])
		var heavy := bool(t["heavy"])
		var strike := p >= STRIKE_FRAC
		var col := telegraph_color(heavy, p)
		var parts := TELEGRAPH_CUBES_HEAVY if heavy else TELEGRAPH_CUBES
		if n + parts > MAX_TELEGRAPH_CUBES:
			continue
		# Every part faces the camera, turned about the vertical only, so the marker stays upright.
		var right := _view_right()
		var facing := Basis(right, Vector3.UP, right.cross(Vector3.UP))   # z points at the viewer
		var centre := toward_lens(at + Vector3(0.0, h + ARC_LIFT_M, 0.0), TELL_PULL_M)
		var ms := marker_scale(centre)
		var r := ARC_RADIUS_VOX * VOXEL * ms
		# The arc: segments from the left end over the crown to the right end; they light in pairs from both
		# ends inward, the crown last.
		@warning_ignore("integer_division")
		var half := (ARC_SEGMENTS + 1) / 2
		var lit := int(ceilf(p * float(half)))
		var thick := 1.5 if heavy else 1.0
		var seg_len := (r * ARC_SPAN / float(ARC_SEGMENTS) / VOXEL - 0.45 * ms)
		for i in ARC_SEGMENTS:
			var a := PI * 0.5 + ARC_SPAN * 0.5 - ARC_SPAN * (float(i) + 0.5) / float(ARC_SEGMENTS)
			var from_end := mini(i, ARC_SEGMENTS - 1 - i)
			var seg_col := col if (strike or from_end < lit) else COLOR_TELEGRAPH_TRACK
			var pos := centre + facing.x * (cos(a) * r) + facing.y * (sin(a) * r)
			n = _bar(tm, n, facing, pos, a + PI * 0.5, seg_len, thick * ms, seg_col, ms)
		# The chevron under the crown, its point just over the head; a heavy blow has a second one over it.
		for k in (2 if heavy else 1):
			var tip := centre + facing.y * ((-1.6 + 1.8 * float(k)) * VOXEL * ms)
			for side: float in [-1.0, 1.0]:
				var mid := tip + (facing.x * (side * 0.8) + facing.y * 0.8) * VOXEL * ms
				n = _bar(tm, n, facing, mid, PI * 0.25 * side, 2.2 * ms, ms, col, ms)
		# The glint at the weapon: a small pip while the blow gathers, a four-point glint at "now". Not drawn
		# inside the near cull (a first-person blade a hand from the lens).
		var holder := t.get("body", null) as Node3D
		var g := glint_point(holder, at, h)
		if holder == null or not is_instance_valid(holder) or not holder.is_inside_tree():
			g = centre + Vector3(0.0, r, 0.0)      # no weapon to glint on: the crown of the arc, where the arc now is
		if tele_cam != null and tele_cam.global_position.distance_to(g) < NEAR_CULL_M + 0.05:
			continue
		# Upright like a star's glint (long vertical, short horizontal); never an X, which reads as "no".
		var gs := marker_scale(g)
		n = _bar(tm, n, facing, g, PI * 0.5, (5.0 if strike else 2.0) * gs, gs, col, gs)
		n = _bar(tm, n, facing, g, 0.0, (3.0 if strike else 1.0) * gs, gs, col, gs)
	for id: Variant in stale:
		_telegraphs.erase(id)
	n = _draw_openings(tm, n)
	tm.visible_instance_count = n
	_tele_mmi.visible = n > 0


## One camera-facing bar `length` x `thick` voxels at `pos`, turned `angle` in the facing plane, on a soot
## backing one voxel larger each way and half a voxel behind it. Returns the next free index.
func _bar(tm: MultiMesh, n: int, facing: Basis, pos: Vector3, angle: float, length: float, thick: float, col: Color, ms := 1.0) -> int:
	var bx := facing.x * cos(angle) + facing.y * sin(angle)
	var by := -facing.x * sin(angle) + facing.y * cos(angle)
	var b := Basis(bx, by, facing.z)
	# `ms`: the marker's screen-cap scale (marker_scale); the soot rim and depth shrink with it.
	_put(tm, n, 1, b, Vector3(length, thick, 0.5 * ms) * VOXEL, pos + facing.z * (0.25 * VOXEL * ms), col)
	_put(tm, n + 1, 1, b, Vector3(length + ms, thick + ms, 0.5 * ms) * VOXEL, pos - facing.z * (0.25 * VOXEL * ms), COLOR_TELEGRAPH_SOOT)
	return n + 2


func _view_right() -> Vector3:
	var vp := get_viewport() if is_inside_tree() else null
	var cam3 := vp.get_camera_3d() if vp != null else null
	if cam3 == null:
		return Vector3.RIGHT
	var r := cam3.global_basis.x
	r.y = 0.0
	return r.normalized() if r.length_squared() > 0.0001 else Vector3.RIGHT

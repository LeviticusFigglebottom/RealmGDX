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
##   - A clash (spawn_clash): thin sparks along the blades that met, in the colours of their metal, a small core and a breath of light;
##     off a shield splinters and a few sparks, off stone crumbs and sparks, off wood splinters alone.
##   - Near the eye a burst cube is never larger than the lens can take: its edge is one voxel per
##     NEAR_VOXEL_STEP_M of distance (1 voxel inside 1.8 m, 2 inside 2.7 m, ...), and nothing is drawn inside
##     NEAR_CULL_M. Unshaded 19 cm cubes a metre from a first-person lens were flat tan rectangles a seventh
##     of the screen tall (measured by tools/visual_audit/fp_combat_frames.gd).
##   - A dying cube keeps its heat: it shrinks a voxel and cools from its colour to ember red in three steps.
##     (Stepping the brightness down turned hot gold into flat brown.)
##   - Hit: 3 cubes of the target's material colour, thrown fast and gone in 0.16 s, plus a 0.09 s white
##     overlay on the target's meshes.
##   - Guard break: 8 cubes in a ring.
##   - P3 combat-feel (data/combat/impact_feel.json through CombatImpactFeel):
##       spawn_impact: a burst by the material the blow lands on (sparks off metal, chips off wood, shards off
##       bone, a scuff of dust off leather and cloth, grit off stone, and on flesh a white-hot flash with ash and
##       ember motes: dark fantasy, never blood), scaled by the blow's weight, plus a short bright streak along
##       the swing. At most MAX_IMPACT_CUBES an impact.
##       spawn_ring: a flat ring of cubes thrown out from the body (a stagger, a riposte).
##       set_opening: over a reeling enemy that can be riposted, a gold wedge that shrinks as the opening
##       closes (drawn with the telegraphs).
##
## Budget: at most 8 cubes per burst, 16 per impact (P3: a 5-cube contact star), at most 96 live burst cubes (one draw call), at most 3 spark events per source per
## second (extra events are dropped here; their sound still plays). No GPUParticles and no RNG: burst
## directions come from a fixed golden-angle fan, so a replay draws the same sparks.

const VOXEL := 1.0 / 16.0
const MAX_BURST_CUBES := 96
const MAX_IMPACT_CUBES := 16              # one spawn_impact: the contact star, the material burst and the streak
const MAX_GRAINS := 32                    # one spawn_ground_ring: grains of dust
const MAX_HEAVY_CUBES := 14               # one spawn_heavy_burst (P3)
const MAX_TELEGRAPH_CUBES := 192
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
const IMPACT_STAR_SCREEN := 0.035         # P3: a landed blow's contact star, at least this much of the screen height
const IMPACT_MOTE_SCREEN := 0.012         # P3: and each impact mote at least this much (they read at 5-8 m)
const MOTE_SCREEN_CAP := 0.015            # P3 round four: near the eye a mote is at most this much of the screen height ...
const FLASH_SCREEN_CAP := 0.05            # ... and a contact flash this much (a voxel a metre from the lens was a flat square)
const SPARK_STRETCH := 0.022              # s: a block or parry mote is drawn as a streak this much of its travel long
const HIT_LIFE_S := 0.16
const SPARK_VOX := 0.24                    # a spark is a splinter 1.5 cm thick, drawn out along its way: never a block (lead, 12-29)
const FINE_SCREEN := 0.003                # and never thinner than this much of the screen height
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
## Where two weapons meet (lead, 12-30: it was a white lump the size of a fist). Thin sparks thrown along the blades, a core of
## 2.5 cm for three frames, a breath of light on both faces; all of it gone in CLASH_LIFE_S and nothing longer than SPARK_MAX_M.
const CLASH_LIFE_S := 0.24
const SPARK_MAX_M := 0.058
const CLASH_CORE_S := 0.045
const CLASH_LIGHT_S := 0.1
const CLASH_LIGHT_M := 1.7
const CLASH_LIGHTS := 2
const CLASH_SPARKS := {"parry": 14, "steel": 8, "shield": 3, "stone": 6, "wood": 0}
const CLASH_CRUMBS := {"shield": 5, "stone": 6, "wood": 6}      # what it knocks off: it lies in the place's own light
const CLASH_LIGHT := {"parry": 1.5, "steel": 0.9, "shield": 0.35, "stone": 0.45}
## A spark is a shaving of the metal, burning: [as it leaves, half way, as it dies]. Iron burns; bronze, silver and gold only glow.
const CLASH_METAL := {
	"steel": [Color(1.0, 0.95, 0.78), Color(1.0, 0.76, 0.32), Color(0.88, 0.30, 0.07)],
	"iron": [Color(1.0, 0.86, 0.52), Color(1.0, 0.58, 0.18), Color(0.80, 0.22, 0.05)],
	"bronze": [Color(1.0, 0.76, 0.42), Color(0.94, 0.52, 0.22), Color(0.78, 0.26, 0.08)],
	"silvered": [Color(0.94, 0.96, 1.0), Color(0.90, 0.86, 0.80), Color(0.78, 0.50, 0.34)],
	"masterwork_gilt": [Color(1.0, 0.90, 0.56), Color(1.0, 0.72, 0.28), Color(0.84, 0.40, 0.10)],
}
const CLASH_DUST := {"shield": Color(0.62, 0.42, 0.22), "wood": Color(0.62, 0.42, 0.22), "stone": Color(0.55, 0.53, 0.49)}
const COLOR_EMBER := Color(0.78, 0.20, 0.05)             # what every burst cube cools to
const COLOR_BLOCK_METAL := Color(1.0, 0.78, 0.30)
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
var _matter_mmi: MultiMeshInstance3D        # the same cubes that are not fire: dust and splinters lie in the place's own light
var _tele_mmi: MultiMeshInstance3D
var _cubes: Array[Dictionary] = []          # {pos, vel, life, max_life, size, color, hang}
var _telegraphs: Dictionary = {}            # id -> {at, progress, heavy, seen}
var _openings: Dictionary = {}              # id -> {at, height, frac, seen} (P3: riposte openings)
var impacts_spawned := 0                    # P3: spawn_impact calls that drew something
var _lights: Array[OmniLight3D] = []
var _light_next := 0
var last_clash := {}                       # the last clash drawn, where it truly was (tests, films)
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
	_matter_mmi = _make_mmi("MatterCubes", MAX_BURST_CUBES)
	var lit := (_matter_mmi.multimesh.mesh as BoxMesh).material as StandardMaterial3D
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	lit.disable_receive_shadows = false
	lit.roughness = 0.9
	add_child(_matter_mmi)
	for i in CLASH_LIGHTS:
		var li := OmniLight3D.new()
		li.name = "ClashLight%d" % i
		li.top_level = true
		li.visible = false
		li.omni_range = CLASH_LIGHT_M
		li.light_specular = 0.3
		li.shadow_enabled = false
		add_child(li)
		_lights.append(li)
	add_child(_tele_mmi)
	# The flash multiplies what is drawn under it, so it is the same share brighter in a sunlit yard and in a barrow.
	# An unshaded white was a mild flash in daylight and a white cut-out underground (round seven: the hero's shield
	# stood white in the halls); a lit white burned out under the interior's body lights.
	var fsh := Shader.new()
	fsh.code = "shader_type spatial;\nrender_mode blend_mul, unshaded, depth_draw_never, shadows_disabled, fog_disabled;\nuniform float gain = 1.7;\nvoid fragment() { ALBEDO = vec3(gain, gain, gain * 0.94); }\n"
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


## P3 (round three: impacts read as a few flecks at third-person range): the contact of a landed blow is a hot
## four-point star, never smaller on screen than `screen_frac` of its height: a centre cube and four half-size arms
## along the view's right and up. Returns the cubes spawned.
func _flash_star(at: Vector3, screen_frac: float, life := 0.1) -> int:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var edge := 4.0 * VOXEL
	var right := Vector3.RIGHT
	var up := Vector3.UP
	if cam != null:
		var d := cam.global_position.distance_to(at)
		var near_cap := maxf(1.0, floorf(d / NEAR_VOXEL_STEP_M)) * VOXEL
		edge = minf(maxf(edge, ceilf(screen_frac * 2.0 * d * tan(deg_to_rad(cam.fov) * 0.5) / VOXEL) * VOXEL), maxf(near_cap, 2.0 * VOXEL))
		right = cam.global_basis.x
		up = cam.global_basis.y
	var made := 0
	for k in 5:
		if _cubes.size() >= MAX_BURST_CUBES:
			break
		var off := Vector3.ZERO
		match k:
			1: off = right
			2: off = -right
			3: off = up
			4: off = -up
		_cubes.append({"pos": at + off * edge * 0.6, "vel": Vector3.ZERO, "life": life * (1.0 if k == 0 else 0.7), "max_life": life * (1.0 if k == 0 else 0.7),
			"size": edge * (1.0 if k == 0 else 0.4), "color": COLOR_FLASH, "hang": 1.0, "cool": COLOR_BLOCK_METAL, "fixed_size": true, "mid": at})
		made += 1
	return made


func _flash_cube(at: Vector3, size_vox := 1.0, life := 0.06) -> void:
	if _cubes.size() >= MAX_BURST_CUBES:
		return
	_cubes.append({"pos": at, "vel": Vector3.ZERO, "life": life, "max_life": life, "size": size_vox * VOXEL,
		"color": COLOR_FLASH, "hang": 1.0, "fine": true})


## The cubes from `first` on are splinters: as thin as their size says, off the grid, each along its own way.
func _fine(first: int) -> void:
	for i in range(first, _cubes.size()):
		_cubes[i]["fine"] = true
		_cubes[i]["streak"] = true


## A blocked blow. `timber`: on a shield. `ways`: the blades that met, as directions; `metals`: what each is made of.
func spawn_block_spark(at: Vector3, normal: Vector3, timber := false, source := "player", ways: Array = [], metals: Array = []) -> int:
	return spawn_clash("shield" if timber else "steel", at, normal, ways, metals, source)


## A parry: the same, and more of it.
func spawn_parry_spark(at: Vector3, normal: Vector3, source := "player", ways: Array = [], metals: Array = []) -> int:
	return spawn_clash("parry", at, normal, ways, metals, source)


## Something hard met: `kind` parry, steel, shield, wood or stone. The sparks run along `ways` (both ways of each, most toward its
## point), what is knocked off falls away from the face. Returns the number of splinters.
func spawn_clash(kind: String, at: Vector3, normal: Vector3, ways: Array = [], metals: Array = [], source := "player") -> int:
	if not _event_allowed(source):
		return 0
	last_clash = {"kind": kind, "at": at, "ways": ways, "source": source}
	_breathe(at, float(CLASH_LIGHT.get(kind, 0.0)), metals)
	at = toward_lens(at, SPARK_PULL_M)
	var n := normal.normalized() if normal.length_squared() > 0.0001 else Vector3.UP
	if ways.is_empty():
		ways = [n]
	var made := 0
	var sparks := int(CLASH_SPARKS.get(kind, 0))
	if sparks > 0:
		_flash_cube(at, 0.4, CLASH_CORE_S)
		made += 1
	for i in sparks:
		if _cubes.size() >= MAX_BURST_CUBES:
			return made
		var k := i % ways.size()
		var way := (ways[k] as Vector3).normalized() * (-1.0 if i % 5 == 3 else 1.0)
		var ramp: Array = CLASH_METAL.get(String(metals[k % metals.size()]) if not metals.is_empty() else "steel", CLASH_METAL["steel"])
		var share := float((i * 7) % 5) / 4.0                    # 0 to 1, no two neighbours alike
		_cubes.append({"pos": at, "vel": (_beside(way, i, 0.10 + 0.30 * share) + n * 0.18).normalized() * lerpf(3.0, 7.0, share),
			"life": CLASH_LIFE_S * lerpf(0.5, 1.0, float((i * 3) % 4) / 3.0), "max_life": CLASH_LIFE_S * lerpf(0.5, 1.0, float((i * 3) % 4) / 3.0),
			"size": SPARK_VOX * lerpf(0.45, 0.8, 1.0 - share) * VOXEL, "color": ramp[0] if i % 3 != 2 else ramp[1], "cool": ramp[2],
			"hang": 0.0, "drag": 4.0, "streak": true, "fine": true})
		made += 1
	var dust: Color = CLASH_DUST.get(kind, Color.WHITE)
	for i in int(CLASH_CRUMBS.get(kind, 0)):
		if _cubes.size() >= MAX_BURST_CUBES:
			return made
		var tone := dust.lightened(0.18) if i % 3 == 0 else dust.darkened(0.12 * float(i % 3))
		_cubes.append({"pos": at, "vel": _beside((n + Vector3.UP * 0.4).normalized(), i, 0.9) * (1.4 + 0.5 * float((i * 3) % 4)),
			"life": CLASH_LIFE_S, "max_life": CLASH_LIFE_S, "size": SPARK_VOX * (0.7 + 0.35 * float(i % 3)) * VOXEL, "color": tone, "cool": tone.darkened(0.3),
			"hang": 0.0, "streak": kind != "stone", "fine": true, "matter": true})
		made += 1
	return made


## `way` leant `lean` (rad) to its `i`-th side.
static func _beside(way: Vector3, i: int, lean: float) -> Vector3:
	var side := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
	return way * cos(lean) + side.rotated(way, GOLDEN_ANGLE * float(i + 1)) * sin(lean)


## The breath of light a clash throws on whoever stands there: where it is, not where it is drawn.
func _breathe(at: Vector3, energy: float, metals: Array) -> void:
	if energy <= 0.0 or not is_inside_tree():
		return
	var li := _lights[_light_next]
	_light_next = (_light_next + 1) % _lights.size()
	li.global_position = at
	li.light_color = (CLASH_METAL.get(String(metals[0]) if not metals.is_empty() else "steel", CLASH_METAL["steel"]) as Array)[1]
	li.set_meta(&"left", CLASH_LIGHT_S)
	li.set_meta(&"most", energy)
	li.light_energy = energy
	li.visible = true


## A landed hit: 3 splinters in the target's material colour, gone in HIT_LIFE_S. On flesh nothing: Blood says it.
func spawn_hit(at: Vector3, normal: Vector3, material := "flesh", source := "player") -> int:
	if material == "flesh" or not _event_allowed(source):
		return 0
	var first := _cubes.size()
	var n := _burst(at, normal, MATERIAL_COLORS.get(material, MATERIAL_COLORS["cloth"]) as Color, 3, 70.0, 3.4, HIT_LIFE_S, SPARK_VOX, 0.0)
	_fine(first)
	return n


## A guard break: 8 cubes in a ring.
func spawn_guard_break(at: Vector3, source := "player") -> int:
	if not _event_allowed(source):
		return 0
	var first := _cubes.size()
	var n := _burst(at, Vector3.UP, COLOR_GUARD_BREAK, 8, 180.0, 2.8, 0.30, SPARK_VOX * 1.4, 0.0)
	_fine(first)
	return n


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


## P3: a burst for a blow landing on `material_class` (CombatImpactFeel.material_class: sparks, chips, shards,
## dust, grit, flash, runes). `spec` is that class's row of impact_feel.json vfx.classes; `scale` the blow's
## weight scale; `streak_dir` the swing's travel (zero for none). Returns the cubes spawned.
func spawn_impact(at: Vector3, normal: Vector3, material_class: String, spec: Dictionary, scale := 1.0,
		streak_dir := Vector3.ZERO, streak: Dictionary = {}, source := "player") -> int:
	if int(spec.get("count", 4)) <= 0 or not _event_allowed(source):
		return 0                                 # flesh: no light springs from it, Blood says it
	impacts_spawned += 1
	var made := 0
	if material_class == "runes":
		made = _flash_star(at, IMPACT_STAR_SCREEN * (1.0 if scale <= 1.0 else 1.25))
	elif material_class == "sparks":
		_flash_cube(at, 0.8, 0.05)
		made = 1
	else:
		streak = {}                              # the bright line of a cut is steel on steel
	var cols: Array = spec.get("colors", ["#ffffff"])
	var count := clampi(roundi(float(spec.get("count", 4)) * scale), 2, MAX_IMPACT_CUBES - made - (int(streak.get("cubes", 0)) if streak_dir != Vector3.ZERO else 0))
	var cone := float(spec.get("cone_deg", 110.0))
	var speed := float(spec.get("speed", 3.0)) * lerpf(1.0, scale, 0.6)
	var life := float(spec.get("life_s", 0.35)) * lerpf(1.0, scale, 0.4)
	if material_class in ["sparks", "chips", "grit"]:
		life = minf(life, CLASH_LIFE_S)
	var size := float(spec.get("size_vox", 1.5)) * (1.0 if scale <= 1.0 else 1.34)
	var grav := float(spec.get("gravity", 9.8))
	var start := _cubes.size()
	# Thrown the way the blade goes, not straight back at whoever cut.
	if streak_dir.length_squared() > 0.0001:
		normal = (normal.normalized() * 0.6 + streak_dir.normalized()).normalized()
	# Split the count over the class's colours, in order: the first colour is the hottest / brightest.
	var per := maxi(1, ceili(float(count) / float(maxi(cols.size(), 1))))
	var left := count
	for ci in cols.size():
		if left <= 0:
			break
		var k := mini(per, left)
		made += _burst(at, normal.rotated(Vector3.UP, 0.4 * float(ci)) if ci > 0 else normal, Color.html(String(cols[ci])),
			k, cone, speed * (1.0 - 0.15 * float(ci)), life, size, 0.0)
		left -= k
	for i in range(start, _cubes.size()):
		var c: Dictionary = _cubes[i]
		c["grav"] = grav
		if material_class == "runes":
			c["min_screen"] = IMPACT_MOTE_SCREEN
		else:
			c["fine"] = true
			c["streak"] = material_class == "sparks"
			c["matter"] = not (material_class in ["sparks", "runes"])
		if material_class == "dust":
			c["drag"] = 4.0
			c["cool"] = Color(0.36, 0.32, 0.28)
		elif material_class == "chips" or material_class == "shards" or material_class == "grit":
			c["cool"] = (c["color"] as Color).darkened(0.45)
		elif material_class == "runes":
			c["cool"] = Color(0.30, 0.50, 0.70)
		elif material_class == "flash":
			c["cool"] = Color(0.22, 0.18, 0.18)          # ash, not blood
	if streak_dir.length_squared() > 0.0001 and not streak.is_empty():
		made += _streak(at, streak_dir.normalized(), streak)
	return made


## A short bright line of cubes through `at` along `dir`: the cut, read in one frame.
func _streak(at: Vector3, dir: Vector3, streak: Dictionary) -> int:
	var n := int(streak.get("cubes", 5))
	var length := float(streak.get("length_m", 0.5))
	var life := float(streak.get("life_s", 0.09))
	var col := Color.html(String(streak.get("color", "#fff8e8")))
	var side := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
	var made := 0
	for i in n:
		if _cubes.size() >= MAX_BURST_CUBES:
			break
		var t := (float(i) / maxf(float(n - 1), 1.0) - 0.5) * length
		# The middle of the streak is the thickest.
		var sz := SPARK_VOX * (1.0 if absi(i * 2 - (n - 1)) <= 1 else 0.7)
		# Slivers along the cut, the foremost fastest and each off to its own side, under a mote's cap on the screen
		# (a contact flash's, and all on one line, made of them a level row of blocks before the lens).
		var off := side.rotated(dir, 2.4 * float(i))
		var ahead := float(i) / maxf(float(n - 1), 1.0)
		_cubes.append({"pos": at + dir * t + off * 0.05, "vel": dir * (2.0 + 3.0 * ahead) + off * (0.8 + 1.2 * ahead), "life": life, "max_life": life,
			"size": sz * VOXEL, "color": col, "hang": 0.0, "grav": 0.0, "streak": true, "fine": true})
		made += 1
	return made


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
			"max_life": life, "size": SPARK_VOX * VOXEL, "color": color, "hang": 0.0, "grav": 0.0, "drag": 5.0, "streak": true, "fine": true})
		made += 1
	return made


## P3: the extra weight of a heavy blow, a riposte or a kill, so it reads at third-person range: a second, larger
## burst of the material's cubes thrown wider and a big hot flash. `factor` > 1 scales count and size. At most
## MAX_HEAVY_CUBES cubes.
func spawn_heavy_burst(at: Vector3, normal: Vector3, spec: Dictionary, factor: float, source := "player") -> int:
	if factor <= 1.0 or int(spec.get("count", 4)) <= 0 or not _event_allowed(source + ":heavy"):
		return 0
	var made := 0
	var cols: Array = spec.get("colors", ["#ffffff"])
	var count := clampi(roundi(float(spec.get("count", 4)) * factor), 2, MAX_HEAVY_CUBES - 1)
	var size := float(spec.get("size_vox", 2.0)) * lerpf(1.0, factor, 0.5)
	var speed := float(spec.get("speed", 3.0)) * lerpf(1.0, factor, 0.5)
	var life := float(spec.get("life_s", 0.35)) * lerpf(1.0, factor, 0.5)
	if float(spec.get("life_s", 0.35)) <= CLASH_LIFE_S:                 # (sparks, chips and grit: gone as a clash is)
		life = minf(life, CLASH_LIFE_S)
	var start := _cubes.size()
	for i in count:
		var col := Color.html(String(cols[i % maxi(cols.size(), 1)]))
		made += _burst(at, normal.rotated(Vector3.UP, 0.9 * float(i)), col, 1, minf(float(spec.get("cone_deg", 110.0)) * 1.4, 179.0),
			speed * (0.8 + 0.1 * float(i % 4)), life, size, 0.0)
	for i in range(start, _cubes.size()):
		_cubes[i]["grav"] = float(spec.get("gravity", 9.8))
		_cubes[i]["cool"] = (_cubes[i]["color"] as Color).darkened(0.5)
	_fine(start)
	return made


## P3: grains of dust rolling out along the ground from a body knocked back hard (at = its feet). Grains: as cubes of three
## voxels they lay on the square like white blocks (seen on film, 12-29).
func spawn_ground_ring(at: Vector3, radius: float, color: Color, cubes := 12, life := 0.5, size_vox := 0.28, source := "player") -> int:
	if not _event_allowed(source + ":ground"):
		return 0
	var made := 0
	for i in mini(cubes, MAX_GRAINS):
		if _cubes.size() >= MAX_BURST_CUBES:
			break
		var a := GOLDEN_ANGLE * float(i)
		var d := Vector3(cos(a), 0.0, sin(a)) * (0.35 + 0.65 * float((i * 7) % 11) / 10.0)      # not a ring drawn with compasses: scattered
		_cubes.append({"pos": at + d * radius * 0.25 + Vector3(0.0, size_vox * VOXEL * 0.5, 0.0),
			"vel": d * (radius / maxf(life, 0.05)) * 1.8 + Vector3(0.0, 0.5, 0.0), "life": life, "max_life": life,
			"size": size_vox * VOXEL, "color": color, "hang": 1.0, "grav": -0.4, "drag": 4.5, "cool": color.darkened(0.12), "matter": true, "fine": true, "flat": 0.35 + 0.1 * float(i % 3)})
		made += 1
	return made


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
	for li: OmniLight3D in _lights:
		li.visible = false
	for f: Dictionary in _flashes:
		_end_flash(f)
	_flashes.clear()
	_burst_mmi.multimesh.visible_instance_count = 0
	_matter_mmi.multimesh.visible_instance_count = 0
	_matter_mmi.visible = false
	_tele_mmi.multimesh.visible_instance_count = 0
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

	for li: OmniLight3D in _lights:
		if li.visible:
			var left := float(li.get_meta(&"left", 0.0)) - dt
			li.set_meta(&"left", left)
			li.visible = left > 0.0
			li.light_energy = float(li.get_meta(&"most", 0.0)) * pow(clampf(left / CLASH_LIGHT_S, 0.0, 1.0), 2.0)

	# Burst cubes
	var glow := _burst_mmi.multimesh
	var nowhere := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.0001), Vector3(0.0, -4000.0, 0.0))
	var any_matter := false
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
		kept.append(c)
	_cubes = kept
	# A cube closer to the eye than NEAR_CULL_M is not drawn: in first person a hit on the player throws its
	# cubes from his own chest, and a 9 cm cube 20 cm from the lens fills a tenth of the screen.
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	_drawn_kind.resize(0)
	_drawn_pos.resize(0)
	_drawn_scale.resize(0)
	_drawn_col.resize(0)
	for i in _cubes.size():
		var c: Dictionary = _cubes[i]
		# A cube has the same number in both meshes and is drawn by one: fire by its own light, matter by the place's.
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
		if bool(c.get("fixed_size", false)):
			edge_vox = maxf(1.0, roundf(float(c["size"]) / VOXEL))      # a contact star holds its size (sized at spawn)
		elif cam != null:
			var dcam := cam.global_position.distance_to(c["pos"] as Vector3)
			edge_vox = minf(edge_vox, maxf(1.0, floorf(dcam / NEAR_VOXEL_STEP_M)))
			var ms := float(c.get("min_screen", 0.0))
			if ms > 0.0 and stage > 1:
				# P3: far away, an impact mote is never smaller on screen than min_screen (still under the near cap).
				var floor_vox := ceilf(ms * 2.0 * dcam * tan(deg_to_rad(cam.fov) * 0.5) / VOXEL)
				edge_vox = maxf(edge_vox, minf(floor_vox, maxf(1.0, floorf(dcam / NEAR_VOXEL_STEP_M))))
		var col: Color = (c["color"] as Color).lerp(c.get("cool", COLOR_EMBER) as Color, float(3 - stage) * 0.5)
		var fine := bool(c.get("fine", false))
		var edge := edge_vox * VOXEL
		var at := snap(c["pos"] as Vector3)
		if fine:
			at = c["pos"] as Vector3
			edge = float(c["size"]) * (0.55 + 0.15 * float(stage))
			if cam != null:
				edge = maxf(edge, minf(FINE_SCREEN * 2.0 * cam.global_position.distance_to(at) * tan(deg_to_rad(cam.fov) * 0.5), SPARK_MAX_M))
		if cam != null:
			var from_lens := cam.global_position.distance_to(at)
			var cap := (FLASH_SCREEN_CAP if float(c["hang"]) >= 1.0 else MOTE_SCREEN_CAP) * 2.0 * from_lens * tan(deg_to_rad(cam.fov) * 0.5)
			cap *= clampf((from_lens - NEAR_CULL_M) / (NEAR_SHRINK_M - NEAR_CULL_M), 0.0, 1.0)
			var mid: Vector3 = c.get("mid", at)
			if c.has("mid"):
				cap *= 1.0 if mid.is_equal_approx(c["pos"] as Vector3) else 0.4      # a star's points are smaller than its heart
			if edge > cap:
				# finer than the grid: it flies, it does not step; and a star is drawn in as one, not five squares apart
				at = mid + ((c["pos"] as Vector3) - mid) * (cap / edge) if c.has("mid") else c["pos"] as Vector3
				edge = maxf(cap, 0.0001)
		var v: Vector3 = c["vel"]
		if bool(c.get("streak", false)) and v.length() > 0.5:
			var fwd := v.normalized()
			var b := Basis.looking_at(fwd, Vector3.UP if absf(fwd.y) < 0.95 else Vector3.RIGHT)
			_put(mm, i, 0, b, Vector3(edge * 0.6, edge * 0.6, maxf(edge, minf(v.length() * SPARK_STRETCH, SPARK_MAX_M if fine else minf(edge * 4.0, 2.0 * VOXEL)))), at, Color(col.r, col.g, col.b, 1.0))
		elif c.has("flat"):                   # a crumb of the ground: it lies flat, turned as it fell
			_put(mm, i, 0, Basis(Vector3.UP, float(i) * 1.3), Vector3(edge * 1.3, edge * float(c["flat"]), edge), at, Color(col.r, col.g, col.b, 1.0))
		else:
			_put(mm, i, 0, Basis.IDENTITY, Vector3.ONE * edge, at, Color(col.r, col.g, col.b, 1.0))
	glow.visible_instance_count = _cubes.size()
	_matter_mmi.multimesh.visible_instance_count = _cubes.size()
	_matter_mmi.visible = any_matter
	_burst_mmi.visible = not _cubes.is_empty()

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

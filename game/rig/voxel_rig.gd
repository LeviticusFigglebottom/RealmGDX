class_name VoxelRig
extends Node3D
## A voxel character as rigid limb parts on a plain Node3D bone tree (no Skeleton3D, no imported
## animation). Built from a RigParts description; posed every frame by RigAnimator through set_pose().
##
## Node layout:  VoxelRig (origin = between the feet, faces +z)
##                 └ hips ─ torso ─ head / upper_arm_r ─ lower_arm_r ─ hand_r ─ [socket weapon_r] ...
##                        └ upper_leg_r ─ lower_leg_r ─ foot_r ...
## A pose is {bone: Vector3 euler radians (YXZ, Godot's default)} plus optional
##   &"hips_offset": Vector3 metres (bob, crouch, sit), &"root_rot": Vector3 radians (whole-body lean/topple
##   about the feet), &"root_pivot": Vector3 metres (the point root_rot turns about; default the feet),
##   &"shoulder_r" / &"shoulder_l": Vector3 metres (the shoulder rolling toward a far grip, torso frame),
##   &"gear_ik": Vector3 (x: how far the left fist is on the main weapon's "GripL" marker, 1 = closed on it, in
##                  between = on its way from the pose's own hand to it (combat-anim; was x > 0.5 = on), if it has one;
##   &"grip_pole": Vector3 metres, torso frame: where that arm's elbow goes (GRIP_POLE);
##   y = bow draw 0..1: the right fist takes the string at the bow's "StringNock" and the bow draws to match;
##   z = voxels the main hand holds its weapon above the weapon's own grip: the item slides down through the
##   fist by that much, as far as puts the butt (meta `butt_m`, only a staff has one) on the ground, so a
##   walking staff's butt reaches the ground).
##
## Bind (kit figures): a figure drawn already posed (a seated patron, the hung skeleton) carries
## `desc.bind` = {bone: Basis}, the authored world orientation of each bone relative to the neutral
## standing figure (limbs hanging along -y). set_pose() then applies
##   local = bind[parent] * euler(pose[bone]) * bind[bone]^-1
## so pose 0 is the neutral standing figure for every builder (the style's poses work on all of them),
## and `desc.authored_pose` (radians) reproduces the figure exactly as the builder drew it. Villagers are
## drawn neutral: no bind, identical to the spike.

##
## Drawing (VOXEL_GEAR_SPEC G-1, single-draw rigs): the 15 limb meshes are folded into ONE rigidly skinned
## mesh with ONE material (RigBake), driven by a RenderingServer skeleton whose bone transforms are the bone
## nodes' transforms relative to the rig. The bone Node3D tree stays the source of truth: poses, sockets,
## hurtboxes and IK work exactly as before, and nothing imports an animation. `meshes` keeps one hidden
## MeshInstance3D per bone (its mesh's AABB is the part's box in bone space) for tools, tests and the
## clearance probe; they are never drawn. Parts moved to other render layers (set_part_layers: the local
## player's head, chest and arms, hidden from the 1st-person camera) bake into a second skin mesh, so the
## local player is two draws and everybody else one.
##
## The sculpted figure (game/rig/figure, FigureModel): what is drawn on that skeleton is the person sculpted in fine
## voxels, when the sculptor knows the figure; the coarse part meshes are drawn otherwise, and stay the source of
## hurt boxes and clearance. Hands are interchangeable bones of the same mesh and close on what they hold; the face moves
## (FacePlay: set_mood(), talk(), glance()); hair, beards and cloaks hang and sway (_sway_step). Looks only: nothing in the
## simulation reads any of it.

const S := 1.0 / 16.0
## Fist centre below the wrist joint, in voxels (fist rows are the 3 under the wrist): where a grip sits.
const GRIP_REACH := 10.9         # voxels a shoulder can put a fist from its rest joint (arm 9.5 + roll 1.4)
const PLANT_FULL := 2.5          # gear_ik.z at which a staff is wholly planted (RigStances._STAFF_PLANTED)
const GRIP_MIN := 2.5            # closest the forward hand slides to the rear one on a haft (voxels)
const QUIVER_AT := Vector3(-4.1, 1.4, -0.6)     # vox from the hips joint: the quiver's mouth, right hip
const QUIVER_LEAN := 24.0                       # degrees
const FIST_DROP := RigPhysique.FIST
## Shield mount on the left forearm, from the elbow joint (voxels): the middle of the forearm's outer face.
## 23 December: the pad in its hollow lies on the sleeve and the loops go round the arm (it stood 7 cm off, its straps in the air).
const SHIELD_MOUNT := Vector3(-0.40, -1.9, 0.0)
## The shield sling (lead's ruling 12-18): while the bow is drawn or the staff is held for casting, a strapped shield
## (kite, heater) hangs on the back, face out, its top edge below the helmet's rim, on a strap across the chest; a
## buckler stays on the left fist for the staff and hangs at the left of the belt for the bow. It goes back to the arm
## (or fist) when the stance does. Snapped at the stance change (combat-anim may give it a short move later).
const SLING_STANCES: Array[StringName] = [&"bow_draw", &"staff_channel", &"blade_2h", &"heavy_2h", &"polearm"]
const SLING_GAP := 0.6           # voxels between the back (or hip) and the shield's back
const SLING_DROP := 0.5          # voxels from the top of the back down to the shield's top edge
## Degrees the shield hangs across the back, its top toward his left shoulder blade, along the strap. The kite more
## (lead, round 7: high and canted, the point toward the right hip, ending above the knee, not a board at his side).
const SLING_TILT := {"kite_shield": 42.0, "heater_shield": 12.0}   # top toward his left shoulder blade, point toward his right hip (round 8: tilt-0 test upright, 42 mirrored, so the sign was the cause)
const SLING_RISE := {"kite_shield": 0.6}   # voxels the top corner may stand above the top of the back (still under the helmet's rim)
const SLING_STRAP := Color(0.36, 0.24, 0.14)
const GONE := FigureModel.GONE    # a hand that is not showing
## Every built rig is in this group, so a camera can find the figures it may need to fade (ActorFader).
const GROUP := &"voxel_rig"

var bones := {}          # bone -> Node3D
var rest := {}           # bone -> rest local position (metres)
var meshes := {}         # bone -> MeshInstance3D (hidden per-bone source mesh; see "Drawing" above)
var sockets := {}        # name -> Node3D
var skins: Array[MeshInstance3D] = []   # the drawn meshes (one per render-layer group)
var height := 1.625
var leg_k := 1.0                  # leg length against the builders' board (RigPhysique): scales hips_offset
## How far forward the drawn body may step off its capsule this tick (metres, rig frame; INF: no limit). The owner of the
## rig casts for it (RigActor._step_room) so a drawn lunge never carries the body into a wall or a foe.
var step_room := INF
var eye_local := Vector3.ZERO     # the eye point in head-bone space (metres)
var desc: Dictionary
var bind := {}           # bone -> Basis (authored orientation); empty = neutral figure
var _bind_inv := {}
var _body: Node3D        # the whole body (root_rot turns this about the feet)
var _hands_posed := false
var _in_gear_ik := false
var _aim := Vector3.ZERO          # the pose's &"aim" (RigAim)
# The arm that draws the string: the elbow behind the hand on the arrow's own line, a little over it, and the shoulder blade
# goes (voxels at most) to where that elbow can be.
static var STRING_RISE := 0.10            # m of up to a metre back
static var STRING_BLADE := 3.2
const STRING_FORE := 0.25
var _string_line := Vector3.ZERO          # world, while that arm is laid
var _string_w := 0.0
var _string_at := Vector3.ZERO
const GRIP_POLE := Vector3(0.35, -0.3, 0.35)   # the forward hand's elbow out and forward: the arm passes before the chest
var _grip_pole := GRIP_POLE
var _skeleton := RID()   # RenderingServer skeleton shared by the skin meshes
var _bone_list: Array[Node3D] = []      # RigParts.BONES order
var _parent_idx := PackedInt32Array()   # index into _bone_list, -1 = child of _body
var _skin_dirty := false
var _tick_was: Array[Transform3D] = []    # the bones as the tick before left them (TickSmooth: drawn between ticks)
var _tick_posed := -1
var _skin_last: Array[Transform3D] = []   # P1 perf: what the skeleton holds now (sync_skin sets only what moved)
var fade := 0.0          # 0 solid .. 1 gone (rig_voxel.gdshader `fade`): the largest any asker wants
var _fade_asks := {}     # asker key (a player slot) -> amount
var marks := Vector4.ZERO   # soot, frost, rot, light on the bare skin (BodyMarks; shaders/include/body_marks.gdshaderinc)
var figure: FigureModel  # the sculpted body (null: the coarse meshes are drawn)
var _job: FigureModel.Job
var _full := false       # the 1/64 m meshes are the ones on the skins
var _look_tick := 0
static var use_bones := true     # false: the script's own way of setting the skin's bones (test_figure_bones holds the two together)
var _fb: RefCounted      # FigureBones: sets the skin's bones once a frame (null without the library)
var _hands_due := true   # posed, or something taken in hand, since the hands' shapes were looked at
const FACE_EACH_M := 7.0
const FACE_FAR_MS := 45
var _eye_m := 0.0        # metres to the nearest eye, looked at every sixteenth frame
var _face_ms := 0
var _parts_new := true   # what shows of the hands changed since FigureBones was told
var _shown_last := {}    # set -> the skeleton bone last placed for it
var _shown := {}         # set (FigureSculpt.SETS) -> the bone showing
var _hide: Array[int] = []              # skeleton bones to fold away at the next sync
var _mood := &"rest"
var _flash := &""        # a mood that passes (a blow taken), until _flash_ms
var _flash_ms := 0
var _talk_ms := 0
var _saying: Array = []  # [when (ms), mood]: the faces of the lines being said (say)
var face := FacePlay.new()        # what the face is doing
var _face_of: FigureModel         # whose face it was set up for
var _face_new := false            # its bones are to be set at the next sync
var _sway := {}                   # swaying bone -> {on, at, tip, free, max, p (where its end is, world), v, x (its transform on its parent)}
var _actor: Node         # the RigActor this is the body of, once found
var reins := false       # in the saddle: an empty hand closes on the reins (RigAnimator)
var _flat := Vector3.ZERO  # x, y > 0: the right, the left hand lies on something (SeatedArms)
var _soft := false       # an idle hand with bent fingers (IdleManners), a runner's closed ones (RigAnimator)
var _soft_as := &"bow"   # ... the loosest of the closed hands, or a light fist
var _grip_l := false     # the pose itself closes a hand: on a haft, on a bowstring
var _grip_r := false
var haft_out := 0.0      # metres a couched lance is run forward through the hand, which then holds it by the butt (RigActor._pose, SaddleFight)
var slide_l := 0.0       # 0..1: the forward hand slid down the haft toward the rear one (RigActor._pose, a swing key's `slide_l`)
var fists := false       # bare hands on guard: closed (RigActor._pose)


func build(d: Dictionary, mat: Material, glow: Material) -> void:
	desc = d
	height = d.height
	leg_k = float(d.get("leg_k", 1.0))
	bind = d.get("bind", {})
	for b: StringName in bind:
		_bind_inv[b] = (bind[b] as Basis).inverse()
	var root: Vector3 = d.root
	var joints: Dictionary = d.joints
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)
	# A sculpted person of the crowd brings the boxes of the two coarse parts anybody still measures (the trunk, for what
	# is slung on it), found on the worker; the fifteen part meshes were made here, on the main thread, and never drawn.
	var boxes: Dictionary = d.get("coarse", {}) if d.get("figure_model") != null else {}
	for b: StringName in RigParts.BONES:
		var n := Node3D.new()
		n.name = String(b)
		var parent: StringName = RigParts.PARENT[b]
		var pj: Vector3 = root if parent == &"" else joints[parent]
		n.position = ((joints[b] as Vector3) - pj) * S
		rest[b] = n.position
		(_body if parent == &"" else bones[parent] as Node3D).add_child(n)
		bones[b] = n
		if (d.parts as Dictionary).has(b) and boxes.is_empty():
			var mi := MeshInstance3D.new()
			mi.name = "Mesh"
			mi.mesh = RigPhysique.part_mesh(d.parts[b])
			mi.visible = false               # a source for the bake and a box for tools; never drawn
			n.add_child(mi)
			meshes[b] = mi
	var fist_grip: bool = d.get("archetype", &"villager") == &"villager" and bind.is_empty()
	for s: StringName in d.sockets:
		var sd: Array = d.sockets[s]
		var sn := Node3D.new()
		sn.name = String(s)
		sn.position = ((sd[1] as Vector3) - (joints[sd[0]] as Vector3)) * S
		if fist_grip and (s == &"weapon_r" or s == &"weapon_l"):
			# One grip point for every builder (spec 5.1): the centre of the fist.
			sn.position = Vector3(0.0, -FIST_DROP * S, 0.0)
		if s == &"weapon_r" or s == &"weapon_l":
			sn.basis = VoxelGear.GRIP_FRAME
		(bones[sd[0]] as Node3D).add_child(sn)
		sockets[s] = sn
	if not sockets.has(&"shield_l") and bones.has(&"lower_arm_l"):
		var sh := Node3D.new()
		sh.name = "shield_l"
		sh.position = SHIELD_MOUNT * S
		sh.basis = VoxelGear.FOREARM_FRAME
		(bones[&"lower_arm_l"] as Node3D).add_child(sh)
		sockets[&"shield_l"] = sh
	_make_sling_sockets(boxes)
	eye_local = ((d.eye as Vector3) - (joints[&"head"] as Vector3)) * S
	for b: StringName in RigParts.BONES:
		_bone_list.append(bones[b] as Node3D)
		_parent_idx.append(RigParts.BONES.find(RigParts.PARENT[b]))
	process_priority = 1000          # after everything that poses this frame
	if use_bones and ClassDB.class_exists(&"FigureBones"):
		_fb = ClassDB.instantiate(&"FigureBones")
		_fb.call(&"setup", _bone_list, _parent_idx, _body, 2)
		var at := PackedVector3Array()
		for b: StringName in RigParts.BONES:
			at.append(rest[b])
		_fb.call(&"set_figure", RigParts.BONES, at, bind, leg_k)
	add_to_group(GROUP)
	_look_tick = int(get_instance_id() % 16)
	if FigureModel.usable():
		figure = d.get("figure_model")
		child_entered_tree.connect(_on_child)
	_rebake()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		if _job != null:
			FigureModel.abandon(_job)
			_job = null
		if _strap_job != null:
			FigureModel.abandon(_strap_job)
			_strap_job = null
		if _skeleton.is_valid():
			RenderingServer.free_rid(_skeleton)
			_skeleton = RID()


## (Re)builds the drawn skin meshes from the hidden per-bone meshes, one per render-layer group.
func _rebake() -> void:
	_heads.clear()
	TickSmooth.carries_anew(get_parent())        # (the new skin moves with what hangs on it from its first frame)
	for sk in skins:
		if is_instance_valid(sk):
			remove_child(sk)
			sk.free()
	skins.clear()
	if not _skeleton.is_valid():
		_skeleton = RenderingServer.skeleton_create()
		RenderingServer.skeleton_allocate_data(_skeleton, FigureOps.bone_count())
		if _fb != null:
			_fb.call(&"set_skeleton", _skeleton)
	_full = false
	if figure != null and _figure_skins():
		_show_all()
		sync_skin()
		_seat_gear()
		return
	var groups := {}                 # layers -> [parts]
	for i in RigParts.BONES.size():
		var b: StringName = RigParts.BONES[i]
		var mi: MeshInstance3D = meshes.get(b, null)
		if mi == null or mi.mesh == null:
			continue
		if not groups.has(mi.layers):
			groups[mi.layers] = []
		(groups[mi.layers] as Array).append({mesh = mi.mesh, bone = i})
	for layers: int in groups:
		var sk := MeshInstance3D.new()
		sk.name = "Skin" if skins.is_empty() else "Skin%d" % skins.size()
		sk.mesh = RigBake.merge(groups[layers], true)
		_add_skin(sk, layers)
	sync_skin()


func _add_skin(sk: MeshInstance3D, layers: int) -> void:
	sk.layers = layers
	sk.skeleton = NodePath("")
	# A posed limb can reach about 0.6 m past the rest box (an overhead swing, a topple): pad the cull box.
	sk.extra_cull_margin = 0.75
	add_child(sk, false, Node.INTERNAL_MODE_BACK)
	skins.append(sk)
	# MeshInstance3D detaches any skeleton when it enters the tree, so attach after that, every time.
	sk.tree_entered.connect(_attach_skeleton.bind(sk))
	if sk.is_inside_tree():
		_attach_skeleton(sk)
	if fade > 0.0:
		sk.set_instance_shader_parameter(&"fade", fade)
	if marks != Vector4.ZERO:
		sk.set_instance_shader_parameter(&"body_marks", marks)
	if pallor > 0.0:
		sk.set_instance_shader_parameter(&"pallor", pallor)
	if wetness > 0.0:
		sk.set_instance_shader_parameter(&"wet", wetness)


# ---------- the sculpted figure ----------

## Bone indices per render layer, in RigParts.BONES order.
func _layer_groups(moved: Array = [], to := 0) -> Dictionary:
	var out := {}
	for i in RigParts.BONES.size():
		var mi: MeshInstance3D = meshes.get(RigParts.BONES[i], null)
		var l: int = to if mi != null and moved.has(RigParts.BONES[i]) else mi.layers if mi != null else 1
		if not out.has(l):
			out[l] = PackedInt32Array()
		var a: PackedInt32Array = out[l]
		a.append(i)
		out[l] = a
	return out


## Draws the sculpted meshes; false when a group has none yet.
func _figure_skins() -> bool:
	var c := figure.sculpt.cloth()
	_cloth = null
	long_skirt = not c.is_empty() and float(c.measures[2]) < (c.legs as PackedVector3Array)[1].y - 0.12
	if not c.is_empty():
		_cloth = ClassDB.instantiate(&"FigureCloth")
		_cloth.call(&"set_shape", c.measures, c.legs)
		_cloth_on = true
	if _fb != null:
		_fb.call(&"set_cloth", _cloth, FigureOps.bone_index(&"panel_0a"))
	var groups := _layer_groups()
	for l: int in groups:
		if not figure.base.has(FigureModel.key(groups[l])):
			return false
	for l: int in groups:
		var m: ArrayMesh = figure.base[FigureModel.key(groups[l])]
		if m == null:
			continue
		var sk := MeshInstance3D.new()
		sk.name = "Skin" if skins.is_empty() else "Skin%d" % skins.size()
		sk.mesh = m
		sk.set_meta(&"group", FigureModel.key(groups[l]))
		_add_skin(sk, l)
	_use_full(true)
	return true


## Puts the full (or the base) meshes on the skins when they exist.
func _use_full(on: bool) -> void:
	_hands_due = true
	if figure == null or on == _full:
		return
	var from: Dictionary = figure.full if on else figure.base
	for sk in skins:
		if not from.has(sk.get_meta(&"group", -1)):
			return
	for sk in skins:
		sk.mesh = from[sk.get_meta(&"group")]
		_attach_skeleton(sk)
	_full = on
	_face_new = on
	_sway.clear()
	if on:
		var h := figure.sculpt.hangs()
		for b: int in h:
			_sway[b] = (h[b] as Dictionary).merged({p = Vector3.INF, v = Vector3.ZERO, x = Transform3D.IDENTITY})
	if _fb != null:
		_fb.call(&"set_sways", _sway)


## Called from _process: gets the figure made, and its full meshes when a camera is near.
func _figure_step() -> void:
	if _job != null:
		if not FigureModel.finished(_job):
			return
		var j := _job
		_job = null
		if j.model == null or not j.model.ok:
			desc["no_figure"] = true
			return
		figure = j.model
		desc["figure_model"] = figure
		_rebake()
		return
	if desc.get("no_figure", false):
		return
	if figure == null:
		var j := _new_job(true)
		if (desc.get("look") as NpcLook) != null and (desc.look as NpcLook).archetype == &"hero":
			j.run()                      # somebody is looking at this one, always: no frame of the coarse figure
			desc["no_figure"] = j.model == null or not j.model.ok
			if not desc["no_figure"]:
				figure = j.model
				desc["figure_model"] = figure
				_rebake()
		elif FigureModel.start(j):
			_job = j
		return
	if not _layers_due.is_empty() and _full:
		var j := _new_job(true)
		j.groups = _layer_groups(_layers_due[0] as Array, int(_layers_due[1])).values()
		if j.groups.all(func(g: PackedInt32Array) -> bool: return figure.full.has(FigureModel.key(g))):
			_layers_due = []
		elif FigureModel.start(j):
			_job = j
			_layers_due = []
		return
	_look_tick += 1
	if _look_tick % 16 != 0:
		return
	var d := _eye_distance()
	_eye_m = d
	if d < FigureModel.NEAR_M and not _full:
		_use_full(true)
		if not _full:
			var j := _new_job(true)
			if FigureModel.start(j):
				_job = j
			else:
				_look_tick -= 1              # no room: ask again next frame
	elif d > FigureModel.DROP_M and (_full or not figure.full.is_empty()):
		_use_full(false)
		figure.full.clear()


func _new_job(with_full: bool) -> FigureModel.Job:
	var j := FigureModel.Job.new()
	j.rd = desc
	j.model = figure
	j.groups = _layer_groups().values()
	j.want_full = with_full
	return j


func _eye_distance() -> float:
	var best := INF
	var at := global_position
	for c: Vector3 in FigureModel.eyes(get_tree()):
		best = minf(best, c.distance_to(at))
	var own := get_viewport().get_camera_3d()         # a preview's own world
	if own != null:
		best = minf(best, own.global_position.distance_to(at))
	return best


## The figure's face until something changes it: &"rest", &"pleased", &"angry", &"sad", &"surprised", &"hurt".
## `secs` > 0 shows it for that long and then goes back to what it was.
func set_mood(mood: StringName, secs := 0.0) -> void:
	if secs > 0.0:
		_flash = mood
		_flash_ms = Time.get_ticks_msec() + int(secs * 1000.0)
	else:
		_mood = mood


## Moves the mouth as in speech for `secs`.
func talk(secs: float) -> void:
	_talk_ms = maxi(_talk_ms, Time.get_ticks_msec() + int(secs * 1000.0))


## Says some lines one after another: [[the text, the mood it is said in], ...]. The mouth moves as long as they take, the
## face goes from one to the next with them and stays with the last for a while.
func say(lines: Array, stays := false) -> void:
	_saying.clear()
	_said_end()
	for l: Array in lines:
		var g := SaidGestures.of(String(l[0]))
		if g != SaidGestures.NONE and g != SaidGestures.SOUND and (_said == &"" or _said == SaidGestures.STILL):
			_said = g
	_said_until = Time.get_ticks_msec() + SAID_MOST_MS
	var at := Time.get_ticks_msec()
	for l: Array in lines:
		_saying.append([at, StringName(l[1])])
		var words := String(l[0])
		if words.contains("*"):
			words = BarkLabel.spoken(words)       # his mouth moves for what he says, not for what he does
		if words != "":
			at += int(speech_secs(words) * 1000.0)
	_talk_ms = mini(at, Time.get_ticks_msec() + 12000)
	_saying.append([at + 2600, &"rest"] if not stays or not (_saying[-1][1] in FacePlay.GRAVE) else [at + 2600, _saying[-1][1]])


func stop_talking() -> void:
	_saying.clear()
	_said_end()
	_mood = &"rest"
	_talk_ms = 0


# ---------- what his line says he does (SaidGestures, IdleManners.SAID) ----------

const SAID_MOST_MS := 90000       # the panel is closed long before, and stop_talking() ends it
var _said := &""                  # the gesture of the line on the panel
var _said_until := 0
var _said_from := -1              # when the body was free to begin
var _said_seen := 0               # when it was last at it
var _out := {}                    # slot -> what he took out for it


## [the gesture, seconds since the body began it] while a line of his is on the panel, or []. Whoever lays his manners over a
## standing body asks (IdleManners): asking is beginning.
func said_now() -> Array:
	if _said == &"":
		return []
	var now := Time.get_ticks_msec()
	if now > _said_until:
		_said_end()
		return []
	if _said_from < 0 or now - _said_seen > 600:
		_said_from = now
	_said_seen = now
	return [_said, (now - _said_from) / 1000.0]


## Whether a line of his has a gesture going or to come; asking begins nothing.
func in_gesture() -> bool:
	return _said != &"" and Time.get_ticks_msec() <= _said_until


## Nothing in this hand but what he took out himself for the line.
func hand_free(slot: StringName) -> bool:
	var it := held(slot)
	return it == null or it == _out.get(slot)


## Takes these into his hands (`{r, l}`: AiProps' names) when they are empty.
func take_out(things: Dictionary) -> void:
	for k: String in things:
		var slot: StringName = &"weapon_r" if k == "r" else &"weapon_l"
		if held(slot) == null:
			_out[slot] = AiProps.make_prop(things[k])
			hold(slot, _out[slot])


## Does this for `secs` (a habit of IdleManners.SAID), said by nobody: a sentence of the inn's log tells of it.
## False when he is still at another.
func act_out(habit: StringName, secs: float) -> bool:
	if not IdleManners.SAID.has(habit):
		return true
	if not said_now().is_empty():
		return false
	_said = habit
	_said_until = Time.get_ticks_msec() + int(secs * 1000.0)
	return true


func _said_end() -> void:
	_said = &""
	_said_from = -1
	_put_away()


func _put_away() -> void:
	for slot: StringName in _out:
		if is_instance_valid(_out[slot]) and held(slot) == _out[slot]:
			hold(slot, null)
	_out.clear()


## Looks at a point in the world for a while (the eyes; whoever poses the head turns that).
func glance(at: Vector3, secs := 2.0) -> void:
	face.look_at = at
	face.look_until = Time.get_ticks_msec() + int(secs * 1000.0)


## Everybody near enough looks at whoever speaks.
const HEARD_M := 6.0


func _heard() -> void:
	if not is_inside_tree():
		return
	var at := eye_global()
	for n: Node in get_tree().get_nodes_in_group(GROUP):
		var r := n as VoxelRig
		if r != self and r._full and r.global_position.distance_to(global_position) < HEARD_M:
			r.glance(at, 1.4 + 0.2 * float(r.get_instance_id() % 7))


## How long a mouth moves over a line (about fifteen letters a second).
static func speech_secs(txt: String) -> float:
	return clampf(txt.length() / 15.0, 0.5, 6.0)


## A bark hung over this figure's head is this figure speaking ("*...*" is something they do, not say).
func _on_child(n: Node) -> void:
	if n is BarkLabel and not (n as BarkLabel).text.begins_with("*"):
		var line := (n as BarkLabel).text
		talk(speech_secs(line))
		var m := FacePlay.mood_of(line)
		if m != &"rest":
			set_mood(m, speech_secs(line) + 1.2)
		_heard()


## The fighter this rig is the body of wears its fight on its face: RigActor's own beats, listened to from here.
func _watch_actor() -> void:
	var a := get_parent()
	if a == _actor or a == null or not a.has_signal(&"anim_event"):
		return
	_actor = a
	a.connect(&"anim_event", _on_beat)


func _on_beat(kind: StringName, extra: Variant = null, _c: Variant = null) -> void:
	match kind:
		&"flinch":
			set_mood(&"hurt", 0.35 + 0.25 * float((extra as Dictionary).get("strength", 0.5) if extra is Dictionary else 0.5))
		&"windup_start", &"block_raise":
			if _flash != &"hurt":
				set_mood(&"angry", 2.5)        # the look of somebody fighting


## The face, moved on to now. A person somebody stands before looks at them now and then.
func _face_step() -> void:
	if figure == null or figure.face == null:
		return
	if _face_of != figure:
		_face_of = figure
		face.setup(figure.sculpt.spec.face, figure.face.rig, float(figure.sculpt.ops.physique.get("head", 1.0)), int(get_instance_id() % 9973))
		_face_new = true
	var now := Time.get_ticks_msec()
	if _flash != &"" and now > _flash_ms:
		_flash = &""
	_watch_actor()
	while not _saying.is_empty() and now >= int(_saying[0][0]):
		_mood = (_saying.pop_front() as Array)[1]
	var mood := _flash if _flash != &"" else _mood
	if _actor != null and is_instance_valid(_actor) and _actor.has_method(&"is_down") and _actor.call(&"is_down"):
		mood = &"dead"
	var head := bones[&"head"] as Node3D
	var x := head.global_transform if head.is_inside_tree() else Transform3D.IDENTITY
	if now >= face.look_until and (now / 1300 + face.id) % 3 == 0 and head.is_inside_tree():
		for e: Vector3 in FigureModel.eyes(get_tree()):
			if e.distance_squared_to(x.origin) < 9.0 and (e - x.origin).dot(x.basis.z) > 0.0:
				glance(e, 1.3)
				break
	if face.step(now, mood, now < _talk_ms and _flash == &"", _mood == &"angry", x):
		_face_new = true


func _hands_step() -> void:
	var main := held(&"weapon_r")
	var off := held(&"weapon_l")
	if off != null and off.get_parent() != null and off.get_parent().name in ["shield_back", "buckler_belt"]:
		off = null                       # slung: the hand is free
	if main != null and main.has_meta(&"in_hand"):
		main = null                      # put away (_stow_step)
	if off != null and off.has_meta(&"in_hand"):
		off = null
	if main != null and main.get_meta(&"gear_mount", &"") == &"weapon_l":
		off = main                       # a bow: carried in the main slot, held in the left fist
		main = null
	var right := HandMesh.shape_for(main)
	if main == null and reins:
		right = &"thin"
	elif main == null and off != null and off.has_method(&"set_draw_amount"):
		right = &"draw" if _grip_r else &"open"
	var left := HandMesh.shape_for(off)
	if off == null:
		if reins:
			left = &"thin"
		elif _grip_l:
			left = right
		elif main != null and float(main.get(&"charge_amount") if main.get(&"charge_amount") != null else 0.0) > 0.05:
			left = &"cast"
	if main != null and off == null and GearHolds.model(main) == "crossbow":
		left = &"haft"                   # under the tiller
	if _flat != Vector3.ZERO and _full and not _soft:
		right = &"flat" if right == &"open" and _flat.x > 0.0 else right
		left = &"flat" if left == &"open" and _flat.y > 0.0 else left
	if _soft and _full:
		right = _soft_as if right == &"open" else right
		left = _soft_as if left == &"open" else left
	if fists:
		right = &"thin" if main == null else right
		left = &"thin" if off == null else left
	if thrust_grip > 0.5 and (right == &"grip" or right == &"haft"):
		right = StringName(String(right) + "_thrust")
	if not _full:
		right = HandMesh.FAR[right]
		left = HandMesh.FAR[left]
	_show(&"hand_r", StringName("hand_r_" + right))
	_show(&"hand_l", StringName("hand_l_" + left))


## The thrust grip (VoxelGear.THRUST_SLANT): 0..1, the weight of the thrust keys in the pose (RigAnimator.thrust_grip).
## The weapon hand's socket lays the handle further across the palm by it, and past one half the hand shows the shape
## that closes round a handle lying so. Whoever poses the arm turns the hand by VoxelGear.unslant() with the same
## weight, so the weapon's line and the fist's place stay where the pose put them.
var thrust_grip := 0.0


func set_thrust_grip(w: float) -> void:
	_hands_due = true
	w = clampf(w, 0.0, 1.0)
	if is_equal_approx(w, thrust_grip):
		return
	thrust_grip = w
	var sn := sockets.get(&"weapon_r", null) as Node3D
	if sn != null:
		sn.basis = VoxelGear.grip_frame(w)


func _show(part: StringName, bone: StringName) -> void:
	var was: StringName = _shown.get(part, &"")
	if was == bone:
		return
	if was != &"":
		_hide.append(FigureOps.bone_index(was))
	_shown[part] = bone
	_parts_new = true


## A tool he wears comes off while he has such a one in his hands (its `takes_off`, AiProps), and goes back on after.
func _worn_step() -> void:
	if figure == null:
		return
	for b: StringName in figure.sculpt.worn():
		var used := false
		for slot: StringName in [&"weapon_r", &"weapon_l"]:
			var it := held(slot)
			used = used or (it != null and StringName(String(it.get_meta(&"takes_off", ""))) == b)
		_show(b, &"" if used else b)


func _show_all() -> void:
	_shown.clear()
	_hide.clear()
	for b: StringName in figure.sculpt.worn():
		_hide.append(FigureOps.bone_index(b))
	_worn_step()
	for part: StringName in FigureSculpt.SETS:
		for b: StringName in FigureSculpt.SETS[part]:
			_hide.append(FigureOps.bone_index(b))
	_parts_new = true
	_hands_step()
	_face_new = true


func _attach_skeleton(sk: MeshInstance3D) -> void:
	if _skeleton.is_valid() and is_instance_valid(sk):
		RenderingServer.instance_attach_skeleton(sk.get_instance(), _skeleton)
		_skin_dirty = true
		if _fb != null:
			_fb.call(&"mark")


func _process(dt: float) -> void:
	if not _out.is_empty() and Time.get_ticks_msec() - _said_seen > 600:
		_put_away()                      # he walks off, or is at work again
	if not is_visible_in_tree():
		return
	if FigureModel.enabled and FigureModel.usable():
		_figure_step()
		if figure != null:
			overlooked = nobody_sees()
			if overlooked:
				return                       # as they were, until somebody looks round
			if _hands_due:
				_hands_due = false
				_hands_step()
			# across a square a face is some pixels: its moods and blinks are seen there at twenty steps a second as at sixty
			if _full and (_eye_m < FACE_EACH_M or Time.get_ticks_msec() - _face_ms >= FACE_FAR_MS):
				_face_ms = Time.get_ticks_msec()
				_face_step()
	# past forty metres every other frame does: a step there is a pixel or two
	_slept += dt
	if _eye_m > HALF_RATE_M and (Engine.get_process_frames() + get_instance_id()) % 2 != 0:
		return
	sync_skin(minf(_slept, 0.05))
	_slept = 0.0


## Whether this one need not be kept up for the picture now: behind every camera, his shadow with him. Only those whose hits, sounds and
## ways do not hang on the drawn body say they may rest (CrowdRig, EncounterActor). The frame somebody turns round, he goes on.
var may_rest := false
static var planted_asleep := false     # tests: who rests goes on resting when he is looked at


func nobody_sees() -> bool:
	if planted_asleep:
		return may_rest
	return may_rest and is_inside_tree() and get_viewport() == get_tree().root and FigureModel.unseen(get_tree(), global_position, _throws_shadow())


func _throws_shadow() -> bool:
	return true

var overlooked := false
const HALF_RATE_M := 40.0
var _slept := 0.0
var now_s := -1.0                 # the wind's clock (a test holds it)
static var by_hand := false       # tests without a renderer: work out where the skin's bones go although nobody draws them


## Copies the bone nodes' transforms (relative to the rig) into the skin skeleton. Runs once a frame after
## everything that poses; call it yourself only when you pose and render in the same instant (captures).
func sync_skin(dt := 0.0) -> void:
	if _body == null or not (_skeleton.is_valid() or by_hand):
		return
	if _fb != null:
		if figure != null:
			if _parts_new:
				_parts_new = false
				var pairs := PackedInt32Array()
				for part: StringName in _shown:
					if _shown[part] == &"":
						continue
					pairs.append(FigureOps.bone_index(_shown[part]))
					pairs.append(FigureOps.bone_index(FigureSculpt.parent_of(_shown[part])))
				_fb.call(&"set_parts", pairs, PackedInt32Array(_hide))
				_hide.clear()
			if _face_new and _full and _face_of == figure:
				_face_new = false
				_fb.call(&"set_face", face.bones(), _bone_list.size())
		var away := TickSmooth.fraction(self, _tick_posed) if _fb.call(&"kept") else 1.0
		var inside := is_inside_tree()
		var fresh := _skin_dirty
		_skin_dirty = false
		var moved: int = _fb.call(&"sync", global_transform if inside else Transform3D.IDENTITY, inside, dt, away, _full, now_s if now_s >= 0.0 else Time.get_ticks_msec() * 0.001)
		if figure != null:
			_shoulders_step(moved, fresh)
		_cloak_hangs(dt)
		_cloak_step(dt)
		return
	_sync_script(dt)
	_cloak_hangs(dt)
	_cloak_step(dt)


## A body bone as the skin draws it, in the rig's space (what is held in a hand is drawn with it: TickSmooth).
func drawn_bone(i: int) -> Transform3D:
	if _fb != null:
		return _fb.call(&"drawn", i)
	return _skin_last[i] if i < _skin_last.size() else Transform3D.IDENTITY


var _put := {}                    # by_hand: what each bone of the skin was last set to


func _put_bone(i: int, x: Transform3D) -> void:
	if by_hand:
		_put[i] = x
	RenderingServer.skeleton_bone_set_transform(_skeleton, i, x)


func _sync_script(dt: float) -> void:
	var g: Array[Transform3D] = []
	g.resize(_bone_list.size())
	var body := _body.transform
	var f := TickSmooth.fraction(self, _tick_posed) if _tick_was.size() == _bone_list.size() + 1 else 1.0
	if f < 1.0:
		body = _tick_was[_bone_list.size()].interpolate_with(body, f)
	# P1 perf: every bone set marks the skeleton dirty, and Godot re-skins a dirty skeleton inside the draw call.
	# Only bones that moved are set, so a rig whose pose did not change this frame costs the renderer nothing.
	var full := _skin_dirty or _skin_last.size() != _bone_list.size()
	if full:
		_skin_last.resize(_bone_list.size())
	var moved := 0
	for i in _bone_list.size():
		var pi := _parent_idx[i]
		var x := (body if pi < 0 else g[pi]) * (_bone_list[i].transform if f >= 1.0 else _tick_was[i].interpolate_with(_bone_list[i].transform, f))
		g[i] = x
		if full or x != _skin_last[i]:
			_skin_last[i] = x
			moved |= 1 << i
			_put_bone(i, x)
	if figure != null:
		for i in _hide:
			_put_bone(i, GONE)
		_hide.clear()
		# a face or a hand rides on its bone: it is set when that bone moved, or when another one took its place
		for part: StringName in _shown:
			if _shown[part] == &"":
				_shown_last.erase(part)
				continue
			var b := FigureOps.bone_index(_shown[part])
			var on := FigureOps.bone_index(FigureSculpt.parent_of(_shown[part]))
			if moved & (1 << on) or _shown_last.get(part, -1) != b:
				_shown_last[part] = b
				_put_bone(b, g[on])
		_shoulders_step(moved, full)
		_skirt_step(g, moved, dt)
		if _full:
			const HEAD_I := 2
			if (_face_new or full or moved & (1 << HEAD_I)) and _face_of == figure:
				_face_new = false
				var fb := face.bones()
				for i in fb.size():
					_put_bone(_bone_list.size() + i, g[HEAD_I] * fb[i])
			_sway_step(g, moved, dt)
	_skin_dirty = false


## An upper arm as it hangs from the trunk at rest, in the trunk's drawn space.
func _arm_home(i: int) -> Transform3D:
	var b: StringName = RigParts.BONES[i]
	var trunk: Basis = bind.get(&"torso", Basis.IDENTITY)
	return Transform3D(trunk * (_bind_inv.get(b, Basis.IDENTITY) as Basis), rest[b])


## The arms' skin goes from its socket in the trunk to the elbow (ShoulderJoint).
func _shoulders_step(moved: int, fresh: bool) -> void:
	if _heads.is_empty():
		_heads = figure.sculpt.heads()
	for side in 2:
		var i := ShoulderJoint.ARMS[side]
		if not (fresh or moved & (1 << i)):
			continue
		var trunk := drawn_bone(ShoulderJoint.TRUNK)
		var head := _heads[side * 2]
		_put_bone(i, trunk * ShoulderJoint.fit(trunk.affine_inverse() * drawn_bone(i), head, _heads[side * 2 + 1], _arm_home(i) * head))


var _heads := PackedVector3Array()          # of the figure's arms: FigureSculpt.heads


func hilt_at_left() -> bool:
	for n: StringName in [&"arms_hip", &"stow_hip"]:
		var at := sockets.get(n) as Node3D
		if at != null and at.get_child_count() > 0:
			return true
	return false


var long_skirt := false           # its hem is well below the knee: his legs are not seen
var _cloth: RefCounted            # FigureCloth: the skirts' panels, when this person wears any
var _cloth_on := true
var _was_at := Vector3.INF
var _going := Vector3.ZERO        # which way and how fast the figure goes (m/s, eased)


## The cloth round the legs goes with them at any distance: a stride would come through it otherwise.
func _skirt_step(g: Array[Transform3D], moved: int, dt: float) -> void:
	if _cloth == null:
		return
	const LEG_BITS := 0b111111000000001
	if not (_cloth_on or moved & LEG_BITS):
		return
	var inv := g[0].affine_inverse()
	var legs := PackedVector3Array()
	for i: int in [9, 10, 11, 12, 13, 14]:
		legs.append(inv * g[i].origin)
	var drag := Vector3.ZERO
	if _full and dt > 0.0 and is_inside_tree():
		var at := global_position
		if _was_at != Vector3.INF:
			_going = _going.lerp((at - _was_at) / dt if at.distance_squared_to(_was_at) < 1.0 else Vector3.ZERO, minf(dt * 8.0, 1.0))
		_was_at = at
		drag = ((global_transform.basis * g[0].basis).inverse() * _going * -0.22).limit_length(0.8)
	_cloth_on = _cloth.call(&"step", _skeleton, FigureOps.bone_index(&"panel_0a"), g[0], legs, drag, dt)


## In the water (RigActor._swim_look): how far a cloak floats (0 dry .. 1), the way he goes (world, m/s), the kick's lift.
var cloth_wet := 0.0
const DRY_S := 900.0
var wetness := 0.0                # 1 in the water; the clothes are dry again DRY_S after it
var _wet_shown := 0.0


func soak(wet: bool, dt: float) -> void:
	wetness = move_toward(wetness, 1.0 if wet else 0.0, dt * (2.0 if wet else 1.0 / DRY_S))
	if absf(wetness - _wet_shown) < 0.03 and (wetness > 0.0 or _wet_shown == 0.0) and wetness < 1.0:
		return
	if wetness == _wet_shown:
		return
	_wet_shown = wetness
	for sk in skins:
		if is_instance_valid(sk):
			sk.set_instance_shader_parameter(&"wet", wetness)


var cloth_flow := Vector3.ZERO
var cloth_kick := 0.0
var cloth_roof := INF                 # the water's face over him (world y): wet cloth does not stand out of it
var _wet_t := 0.0
static var LINK_BONES := [FigureOps.bone_index(&"cloak_mid"), FigureOps.bone_index(&"cloak_hem")]
var _cloak_now := Transform3D.IDENTITY     # its lower bone as it was set this frame
var _cloak_links: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY, Transform3D.IDENTITY]      # ... and all of its links
var _links_were: Array[Transform3D] = [Transform3D(Basis.IDENTITY, Vector3.INF), Transform3D(Basis.IDENTITY, Vector3.INF)]
var _hip_p := Vector3.INF                  # in the water: where the cloak is at his hips, and its hem (world), and how they go
var _hem_p := Vector3.INF
var _hip_v := Vector3.ZERO
var _hem_v := Vector3.ZERO
var _neck_p := Vector3.INF
var _water_v := Vector3.ZERO               # the water itself (a river carries him and his cloak alike)
const WET_DRAG := 4.5                      # how soon wet cloth goes as the water about it goes (1/s)
const WET_SINKS := 0.16                    # m/s, by itself


## The hem goes with the cloak's lower bone while he is dry; in the water both go their own way.
func _cloak_step(dt: float) -> void:
	if not _sway.has(CLOAK_LOW) or not _skeleton.is_valid():
		return
	if cloth_wet > 0.0 and _full:
		_cloak_afloat(dt)
		return
	_hip_p = Vector3.INF
	var now := _cloak_dry()
	for i in 2:                          # (what is not worked out as a chain, far off, goes all in one piece)
		var link := _cloak_links[i + 1] if _cloak_laid else now
		if _links_were[i] != link:
			_links_were[i] = link
			_put_bone(LINK_BONES[i], link)


func _cloak_dry() -> Transform3D:
	if _cloak_laid:
		return _cloak_now
	return _fb.call(&"last_set", CLOAK_LOW) if _fb != null else drawn_bone(int((_sway[CLOAK_LOW] as Dictionary).on)) * ((_sway[CLOAK_LOW] as Dictionary).x as Transform3D)


## A cloak in the water: two weights on a string from the neck, one at the hips and one at the hem. The water takes them along as
## it passes him, so they trail in the way he came; left alone they sink slowly and swing out round him; the back is there, and
## what is strapped over the cloak holds it down. (One bone all the way was a board that stood up when he dived.)
func _cloak_afloat(dt: float) -> void:
	var s: Dictionary = _sway[CLOAK_LOW]
	var torso := drawn_bone(int(s.on))
	var x := (global_transform if is_inside_tree() else Transform3D.IDENTITY) * torso
	var at: Vector3 = s.at
	var tip: Vector3 = s.tip
	var hip := at.lerp(tip, FigureBody.CLOAK_JOINTS[2])
	var free: Vector3 = s.free
	var a := x * at
	var hip0 := x * hip
	var hem0 := x * tip
	var out := (x.basis * free).normalized()
	var side := (x.basis * (tip - at)).cross(out).normalized()
	var down := (x.basis * (tip - at)).normalized()
	var dry := x * torso.affine_inverse() * _cloak_dry()
	var upper := a.distance_to(hip0)
	var lower := hip0.distance_to(hem0)
	if _hip_p == Vector3.INF or a.distance_squared_to(_neck_p) > 1.0:
		_hip_p = dry * hip
		_hem_p = dry * tip
		_hip_v = Vector3.ZERO
		_hem_v = Vector3.ZERO
		_neck_p = a
		_water_v = Vector3.ZERO
	var going := smoothstep(0.3, 1.4, cloth_flow.length())
	var steps := clampi(ceili(dt * 60.0), 1, 4)
	var h := minf(dt, 0.1) / float(steps)
	if h > 0.0:
		_water_v = _water_v.lerp(((a - _neck_p) / dt - cloth_flow).limit_length(3.0), 1.0 - exp(-3.0 * dt))
		_neck_p = a
		var drag := 1.0 - exp(-WET_DRAG * h)
		for i in steps:
			_wet_t += h * lerpf(1.3, 3.6, going)
			var still := 1.0 - going
			# still, it floats out off his back and sways there; under way a wave runs down it, and each kick lifts it
			var hip_to := _water_v + out * (0.16 * still + 0.10 * sin(_wet_t)) + side * (0.08 * sin(_wet_t * 0.7)) + Vector3.UP * (0.10 * cloth_kick * going)
			var hem_to := _water_v + out * (0.10 * still + 0.20 * sin(_wet_t - 1.9)) + side * (0.16 * sin(_wet_t * 0.7 - 1.4)) + Vector3.DOWN * WET_SINKS
			_hip_v = _hip_v.lerp(hip_to, drag)
			_hem_v = _hem_v.lerp(hem_to, drag)
			var was1 := _hip_p
			var was2 := _hem_p
			_hip_p = _cloak_kept(_hip_p + _hip_v * h, a, upper, hip0, out, lerpf(0.04, 0.10, going), down, 0.97 if _pinned else 0.2)
			_hem_p = _cloak_kept(_hem_p + _hem_v * h, _hip_p, lower, hem0, out, lerpf(0.04, 0.07, going), (_hip_p - a).normalized(), 0.25 if _pinned else -0.1)
			_hip_v = ((_hip_p - was1) / h).limit_length(4.0)
			_hem_v = ((_hem_p - was2) / h).limit_length(4.0)
	var inv := x.affine_inverse()
	var p1 := inv * _hip_p
	var p2 := inv * _hem_p
	# in the water it spreads, and drawn out by his way it is no longer a bell
	var across := (tip - at).cross(free).normalized()
	var spread := lerpf(0.34, 0.16, going)
	var flat := 0.3 * going
	var wide := Basis.IDENTITY
	for i in 3:
		var e := Vector3.ZERO
		e[i] = 1.0
		wide[i] = e + across * (spread * across[i]) - free * (flat * free[i])
	var b1 := Basis(Quaternion((hip - at).normalized(), (p1 - at).normalized())) * wide
	var b2 := Basis(Quaternion((tip - hip).normalized(), (p2 - p1).normalized())) * wide
	var k := smoothstep(0.0, 1.0, cloth_wet)
	var hangs := torso.affine_inverse() * _cloak_dry()
	var upper_x := torso * _cloak_mix(hangs, Transform3D(b1, at - b1 * at), k)
	_put_bone(CLOAK_LOW, upper_x)
	_links_were[0] = torso * _cloak_mix(torso.affine_inverse() * _cloak_links[1] if _cloak_laid else hangs, Transform3D(b1, at - b1 * at), k)
	_links_were[1] = torso * _cloak_mix(torso.affine_inverse() * _cloak_links[2] if _cloak_laid else hangs, Transform3D(b2, p1 - b2 * hip), k)
	for i in 2:
		_put_bone(LINK_BONES[i], _links_were[i])


## `p` on its string of `long` from `from`, off his back by `off` (there it lies at rest at `home`), turned from `along` no further than
## a cosine of `least` (cloth gathered at a neck does not fold back over it), and under the water's face.
func _cloak_kept(p: Vector3, from: Vector3, long: float, home: Vector3, out: Vector3, off: float, along: Vector3, least: float) -> Vector3:
	for _i in 2:
		if is_finite(cloth_roof) and from.y < cloth_roof + long:
			p.y = minf(p.y, cloth_roof - 0.02)
		var stands := (p - home).dot(out)              # (the water's face gives way to his back: what is over it lies there)
		p += out * (maxf(stands, off) - stands)
		var d := (p - from).normalized()
		var goes := d.dot(along)
		if goes < least:
			var over := d - along * goes
			d = along * least + (over.normalized() if over.length() > 0.01 else out) * sqrt(1.0 - least * least)
		p = from + d * long
	return p


static func _cloak_mix(a: Transform3D, b: Transform3D, k: float) -> Transform3D:
	for i in 3:
		a.basis[i] = a.basis[i].lerp(b.basis[i], k)
	a.origin = a.origin.lerp(b.origin, k)
	return a


## Hair, beards and cloaks: each is a weight on a string that wants to hang where it was cut, is slower than the body and
## feels the ground pull. A turn of the head, a step, a run and a breath of wind are all in it.
const PINNED := 0.02                 # rad
static var CLOAK_LOW := FigureOps.bone_index(&"cloak_low")
var _pinned := false                 # something hangs across his back


func _sway_step(g: Array[Transform3D], moved: int, dt: float) -> void:
	if _sway.is_empty():
		return
	var world := global_transform if is_inside_tree() else Transform3D.IDENTITY
	for b: int in _sway:
		var s: Dictionary = _sway[b]
		var on: int = s.on
		var x := world * g[on]
		var home: Vector3 = x * (s.tip as Vector3)
		var from: Vector3 = x * (s.at as Vector3)
		var p: Vector3 = s.p
		if dt <= 0.0 or p == Vector3.INF or p.distance_squared_to(home) > 1.0:
			p = home
			s.v = Vector3.ZERO
		else:
			var t := (now_s if now_s >= 0.0 else Time.get_ticks_msec() * 0.001) + float(b)
			var wind := x.basis.x * sin(t * 1.7) * 0.18 + x.basis.z * sin(t * 1.1 + 1.0) * 0.14
			var v: Vector3 = s.v
			v += ((home - p) * 95.0 + Vector3(0, -3.2, 0) + wind - v * 9.0) * dt
			p += v * dt
			s.v = v
		var len2 := (s.tip as Vector3).distance_to(s.at)
		var to := (x.affine_inverse() * p) - (s.at as Vector3)
		var rest := (s.tip as Vector3) - (s.at as Vector3)
		var off := to.normalized() * len2 - rest
		var free: Vector3 = s.free
		var back := off.dot(free) + 0.03 * len2
		if back < 0.0:
			off -= free * back                 # the body is there
		var dir := (rest + off).normalized()
		var r0 := rest.normalized()
		var ang := acos(clampf(r0.dot(dir), -1.0, 1.0))
		if _pinned and b == CLOAK_LOW:       # what is strapped over it holds the cloak to his back
			ang = minf(ang, PINNED)
		var now := Transform3D.IDENTITY
		if ang > 0.002:
			var ax := r0.cross(dir).normalized()
			var bas := Basis(ax, minf(ang, float(s.max)))
			now = Transform3D(bas, (s.at as Vector3) - bas * (s.at as Vector3))
		s.p = p if ang < float(s.max) else x * ((s.at as Vector3) + now.basis * rest)
		if moved & (1 << on) or not now.is_equal_approx(s.x) or dt <= 0.0:
			s.x = now
			_put_bone(b, g[on] * now)


## The cloak of somebody who aims. His trunk is bent and side-on over his hips: the cloth hangs from the shoulders by its own
## weight, not along his back, and behind his hips, which are broader than they are deep. Worked on what the sway has just set
## (the library's or the script's), so it is the same with either.
const HIPS_HALF := Vector2(7.8, 6.2)       # voxels: a gown's half breadth and half depth at its hem, in a stride
const CLOAK_CLEAR := 2.4                   # ... how far behind the trunk's middle the cloak's lining is at the shoulders ...
const CLOAK_LINED := 0.7                   # ... and how far behind the line of its links
const CLOAK_ROUND := 1.8                   # ... less at its edges, where it comes round him
## ... and how deep the legs with what is worn on them are behind their bones, measured on the drawn corners of tunics and long skirts
## alike, standing and walking (test_cloak_statures CS5: nothing comes through). The room was twice that: a thigh threw the cloak out at
## each step, and a child's stood off it like a tent.
const LEGS_DEEP := {rest = 2.6, thigh = 0.9, knee = 1.0, calf = 1.1, heel = 1.3}
const LEGS_WERE := {rest = 4.2, thigh = 4.6, knee = 4.6, calf = 2.6, heel = 2.6}       # (cloak_one_size, the planted fault)
const CANTLE := Vector3(3.2, -2.2, -6.0)    # ... from a rider's hips: the upper edge of the saddle behind him
const SHIN_AT := [0.25, 0.5, 0.75, 1.0]      # where a shin is measured, from the knee to the ankle
## A boot that a runner throws up comes out under the hem and rises behind it, twice as fast as cloth gives way. The hem goes after it at this
## pace, and for a blink the boot is outside the cloak (it had jumped after it: the hem went ten centimetres in a frame).
const KICK_PACE := 2.4                     # m/s, of the hem
static var cloak_kicked := false           # a planted fault: the hem jumps with it (test_cloak_falls)
var _cloak_kicks := PackedFloat32Array()   # how far out the cloth is carried by each point below the knees
var _cloak_waits := 0                      # ticks since what is under it was last measured
const CLOAK_PINNED := 2.2
static var cloak_boarded := 0.4            # ... under a board on his back: more, and it came out through the shield's face
const UNDER_BOARD := 0.9                   # rad: so far it bends under the board's foot
const BOARD_THICK := 0.6                   # voxels
## What his calves push out below the board's foot takes the foot with it: the board lies on the cloak and gives, at once, and sinks back.
static var board_gives := 0.16             # rad at most
const BOARD_BELOW := 0.87                  # of the cloak's length
const BOARD_SINKS := 0.5                   # rad/s
var _board_out := 0.0
var _board_as := {}                          # it, and the bow between it and the cloth: as each hangs by itself, and as it was left here
static var bow_stays := false                # a planted fault: the bow does not go out with it
static var cloak_through_board := false    # a planted fault: as it was (test_cloak_under_board)
static var cloak_strapped := false         # a planted fault: a shield on his back holds the hem too (test_cloak_statures)
var cloak_heavy := 0.0                     # 0 .. 1: it hangs plumb and is not lifted far by what swings under it (GettingOn)
const CLOAK_HEAVY := 5.0                   # voxels: no further out than this then
var astride := false                       # he sits a horse (RigAnimator)
var _blow := 0.0                           # 0..1: he strikes, and his hips and legs go every way under the cloth (RigAnimator)
## Rolling (RigCombatMotion._roll) he takes it with him: it lies close along his back, and what is longer than his back goes round under
## his seat with his thighs, a little later than he. Head down it stood straight up over him, a board as long as he is tall.
static var cloak_rolls_in := 1.9           # rad the hem goes in round him
static var cloak_rolls_up := 0.22          # m its lower half is drawn up: bent double his back is shorter than the cloth on it
const CLOAK_ROLLS_K := 14.0                # 1/s, how soon it is with him
var cloak_rolls := 0.0                     # 0 .. 1: he goes over now
static var cloak_roll_dead := false        # a planted fault: as it was (test_roll_cloak)
var _rolled := 0.0
var _cloak_laid := false
const CLOAK_EACH_M := 7.0                  # nearer the eye than this, and in a fight, it is worked out every frame; further off in turns
const CLOAK_TURNS := 2
const CLOAK_TURNS_TO := 2.0                 # m/s: who runs does not wait for a turn: between two of them a heel has come under the hem
## Pushed out at once, each link swings back in as a thing that hangs, the lower the later; no faster than this (rad/s) while he goes, for
## his next step is on its way, and freely once he stands. Where it meets him it swings out once more, a little.
const CLOAK_SWINGS := [7.0, 6.2, 5.4]      # 1/s
const CLOAK_DAMPS := 0.42
const CLOAK_BACK_IN := Vector3(9.0, 0.5, 0.36)      # rad/s: standing, walking, running
const CLOAK_FREE := 0.10                   # m: from so far under its hem a foot begins to bear on it
const CLOAK_MEETS_WALK := 0.3              # (a walker's: it was thrown up off his calf at each step)
const CLOAK_MEETS := 0.85                  # so much of its pace it keeps then
static var cloak_stiff := false            # a planted fault: one straight board that comes in slowly (test_cloak_falls)
## It leaves his back by and by, not at the shoulders at once: the first link hangs closer than the whole of it slants, the last further out.
const CLOAK_FLARES := Vector2(0.5, 0.16)  # for each rad his pace slants it, and at most (rad)
## A cloak is a chain of three links from the shoulder blades (FigureBody.CLOAK_JOINTS). It hangs by its own weight; the pace, the
## wind and the air under it slant the whole of it, never one link. Where back, gown, leg, seat or saddle is in its way it lies on
## that: stretched from the shoulders to what stands out furthest, and hanging on from there. So no link hangs steeper than the one
## under it, and between two of them it bends no more than CLOAK_BENDS.
const CLOAK_BENDS := 0.30                  # rad
const CLOAK_SLANTS := [Vector2(0.0, 0.0), Vector2(1.4, 0.02), Vector2(2.8, 0.28), Vector2(5.0, 0.44)]      # m/s -> rad
## In the saddle he is carried faster than he runs: at a trot it hangs down over her croup and swings as he rises, from the canter on the
## pace takes it, and at the gallop it streams.
const RIDE_SLANTS := [Vector2(0.0, 0.0), Vector2(6.6, 0.06), Vector2(8.4, 0.34), Vector2(11.0, 0.95)]
const RIDE_STREAMS := Vector2(6.6, 10.5)   # m/s
const RIDE_SWINGS := 0.05                  # s: so far its hem is thrown by each m/s he goes down or up
var croup_y := NAN                         # how high her croup is, in the world (HorseBody)
var back_y := NAN                          # ... and her back behind the saddle, where the foot of a board comes
const GIVES_UNDER := 1.35                  # so much longer the cloth may be under a board in the saddle, where nobody sees it
const CROUP_LINED := 0.03                  # m, the cloth's own thickness over it
const CROUP := 1.6                         # voxels under his hips her croup is: what is left of the cloak lies on it
const RIDE_SHARES := [0.8, 1.0, 1.15]      # of the pace's slant, link by link
const RIDE_FLUTTERS := [0.0, 0.10, 0.38]      # rad: at the gallop a wave runs down it, the hem beats most and last
const RIDE_BEATS := 13.0                      # rad/s
const RIDE_BENDS := 0.8                    # rad: it breaks over the saddle
static var saddle_dead := false            # a planted fault: in the saddle a board gives as on foot, and knows nothing of her back (test_kit_rider)
static var cloak_astride_dead := false     # a planted fault: in the saddle it neither streams nor swings nor lies on her (test_cloak_rider)
const CLOAK_SLANT_K := 16.0                # 1/s ...
const CLOAK_SLANT_MOST := 2.5              # ... and rad/s
const CLOAK_LEFT := Vector2(0.07, 0.6)     # rad for each m/s2 with which he gets going, and at most: his cloak stays behind
const CLOAK_MOST := 1.2                    # rad: no further out than this
const CLOAK_AT_HIPS := 0.62
const CLOAK_BACK := [0.12, 0.25, 0.4]      # of its length: so far down his own back is under it
static var cloak_one_size := false         # a planted fault: a grown man's measures for everybody (test_cloak_statures)
static var cloak_bare := false             # a planted fault: no room for legs and gown, and no slant (test_cloak_statures)
static var cloak_shelf := false            # a planted fault: its first link alone goes out for all that is under it (test_cloak_statures)
static var cloak_flaps := false            # a planted fault: it follows every step at once (test_cloak_falls)
var _cloak_want := Vector2.ZERO            # how far it has to stand off now ...
var _cloak_off := Vector2(-1.0, 0.0)       # ... and how far it does (x: its hem, y: at the hips, CLOAK_AT_HIPS of its length down; m from where they lie at his back)
var _cloak_touch := PackedVector2Array()   # what is under it: (down from the hinge, out from it; m)
var _cloak_shins := PackedVector2Array()   # ... his calves and heels of it
var _cloak_a := PackedFloat32Array()       # the links' angles from the plumb line, now
var _cloak_slant := 0.0
var _cloak_held := PackedFloat32Array()    # the angles at which it lay on what was under it
var _cloak_v := PackedFloat32Array([0.0, 0.0, 0.0])      # rad/s
var _cloak_gains := 0.0                    # how fast he gets going (m/s2)
var _cloak_turn := 0
var _cloak_at := Vector3.INF
var _rides_t := 0.0
var _cloak_goes := 0.0                     # how fast he goes (m/s, eased)
static var CLOAK_LEGS := [["upper_leg_r", "lower_leg_r", "foot_r"], ["upper_leg_l", "lower_leg_l", "foot_l"]].map(
	func(leg: Array) -> Array: return leg.map(func(b: String) -> int: return FigureOps.bone_index(StringName(b))))
## In a leap the cloth is late: it lies to his back as he goes up, the air gets under it as he falls, its hem last of all, and after
## the landing it swings in again past where it hangs. (Its lag alone drew it along its own length: it stood off like a board.)
const LIFT_M := 0.34                       # how far the air holds its hem off him in a fall
const LIFT_AT := Vector2(0.9, 3.6)         # m/s down: from here, and all of it
const LIFT_K := 70.0                       # 1/s2: how fast it goes there ...
const LIFT_C := 9.5                        # ... and how soon it is still
const HEM_BENDS := 1.5                     # rad for each metre
static var cloak_board := false            # a planted fault: no air under it (test_cloak_falls)
var _cloak_lift := 0.0
var _cloak_lift_v := 0.0
var _hem_late := 0.0
var _hem_turn := 0.0
var _hem_side := 0.0                      # it swings to a side and turns on itself: seen from behind it was a board
var _hem_twist := 0.0
var _yaw_was := INF
var _flaps_t := 0.0


func _cloak_air(dt: float, vy: float) -> void:
	var streams := smoothstep(RIDE_STREAMS.x, RIDE_STREAMS.y, _cloak_goes) if astride and not cloak_astride_dead else 0.0
	var held := maxf(cloak_heavy, 1.0 if _pinned or cloak_board else 1.0 - streams if astride else 0.0)
	var want := LIFT_M * (smoothstep(LIFT_AT.x, LIFT_AT.y, -vy) - 0.35 * smoothstep(LIFT_AT.x, LIFT_AT.y, vy)) * (1.0 - held)
	if astride and not cloak_astride_dead:
		want = clampf(-vy * RIDE_SWINGS, -0.08, 0.08) * (1.0 - maxf(cloak_heavy, float(_pinned)))
	var n := maxi(1, ceili(minf(dt, 0.1) * 120.0))
	var h := minf(dt, 0.1) / n
	for i in n:
		_cloak_lift_v += ((want - _cloak_lift) * LIFT_K - _cloak_lift_v * LIFT_C) * h
		_cloak_lift += _cloak_lift_v * h
	_hem_late = lerpf(_hem_late, _cloak_lift, 1.0 - exp(-7.0 * dt))
	_flaps_t += dt * lerpf(3.0, 9.0, clampf(_cloak_goes / 5.0, 0.0, 1.0))
	var wave := 0.10 * sin(_flaps_t) * smoothstep(1.0, 5.0, _cloak_goes) * (1.0 - held)
	# As he turns it stays behind, and as he goes or falls the air takes one side of it after the other.
	var yaw := global_rotation.y if is_inside_tree() else 0.0
	var turned := clampf(angle_difference(_yaw_was, yaw) / dt, -8.0, 8.0) if dt > 0.0 and is_finite(_yaw_was) else 0.0
	_yaw_was = yaw
	var flies := maxf(smoothstep(1.0, 5.0, _cloak_goes), smoothstep(0.03, 0.15, _hem_late)) * (1.0 - held)
	var soft := 1.0 - exp(-7.0 * dt)
	_hem_side = lerpf(_hem_side, (0.09 * sin(_flaps_t * 0.5) * flies + 0.03 * turned) * (1.0 - held), soft)
	_hem_twist = lerpf(_hem_twist, (0.20 * sin(_flaps_t * 0.5 + 1.1) * flies - 0.04 * turned) * (1.0 - held), soft)
	_hem_turn = clampf(HEM_BENDS * (0.5 * _cloak_lift + _hem_late) + wave + 0.5 * absf(_hem_twist), 0.0, 0.9)


func _cloak_hangs(dt: float) -> void:
	var w := clampf(_aim.z, 0.0, 1.0)
	var room := 1.0 if _full else _blow          # near by it makes room whatever he does; further off, while he fights
	if w <= 0.001 and room <= 0.001 and not astride and not _cloak_laid or not bind.is_empty() or not _sway.has(CLOAK_LOW) or not _skeleton.is_valid():
		return
	_cloak_laid = w > 0.001 or room > 0.001 or astride
	if not _cloak_laid:
		_cloak_off.x = -1.0
	var s: Dictionary = _sway[CLOAK_LOW]
	var trunk := drawn_bone(int(s.on))
	var now: Transform3D = _fb.call(&"last_set", CLOAK_LOW) if _fb != null else trunk * (s.x as Transform3D)
	if _cloak_laid:
		var links := _cloak_chain(trunk, trunk.affine_inverse() * now, s, maxf(w, room), w, dt)
		for i in 3:
			_cloak_links[i] = trunk * links[i]
		now = _cloak_links[0]
	_cloak_now = now
	RenderingServer.skeleton_bone_set_transform(_skeleton, CLOAK_LOW, now)


## The three links in the trunk's space; `here`: where the sway has the cloak (it gives its lag, and to which side).
func _cloak_chain(trunk: Transform3D, here: Transform3D, s: Dictionary, w: float, aims: float, dt: float) -> Array[Transform3D]:
	var at: Vector3 = s.at
	var rest_d := (s.tip as Vector3) - at
	var free: Vector3 = s.free
	var long := rest_d.length()
	var rn := rest_d / long
	var up := ((global_transform.basis if is_inside_tree() else Basis.IDENTITY) * trunk.basis).orthonormalized().inverse() * Vector3.UP
	var board := sockets.get(&"shield_back") as Node3D
	var boarded := board != null and board.get_child_count() > 0 and not cloak_through_board
	# (on one who lies it lies as it was cut; so it does in a roll, and under a board, which leans with him)
	var down := rn.lerp(-up, smoothstep(0.25, 0.6, -up.dot(rn)) * (1.0 - (1.0 if boarded else _rolled))).normalized()
	var out := (free - down * free.dot(down)).normalized()
	var side := down.cross(out)
	var back := atan2(rn.dot(out), rn.dot(down))
	var d := (here.basis * rest_d).normalized()
	var aside := clampf(atan2(d.dot(side), d.dot(down)), -0.3, 0.3) * (1.0 - maxf(cloak_heavy, aims))
	var lags := clampf(atan2(d.dot(out), d.dot(down)) - back, -0.1, 0.3) * 0.5 * (1.0 - maxf(cloak_heavy, aims))
	if dt > 0.0 and is_inside_tree():
		var gone := global_position.distance_to(_cloak_at)
		var went := _cloak_goes
		_cloak_goes = lerpf(_cloak_goes, gone / dt if gone < 1.0 else 0.0, minf(dt * 20.0, 1.0))
		_cloak_gains = (_cloak_goes - went) / dt
		_cloak_air(dt, (global_position.y - _cloak_at.y) / dt if gone < 1.0 else 0.0)
		_cloak_at = global_position
	var slants := 0.0
	if not (astride and cloak_astride_dead or cloak_flaps or cloak_bare):
		var paces: Array = RIDE_SLANTS if astride else CLOAK_SLANTS
		for i in range(1, paces.size()):
			var slow: Vector2 = paces[i - 1]
			var fast: Vector2 = paces[i]
			slants += (fast.y - slow.y) * clampf((_cloak_goes / (1.0 if astride else _cloak_size().y) - slow.x) / (fast.x - slow.x), 0.0, 1.0)
		slants += clampf(_cloak_gains * CLOAK_LEFT.x, 0.0, CLOAK_LEFT.y) * minf(_cloak_goes / 5.0 + 0.2, 0.65)
	var first := _cloak_off.x < 0.0 or _cloak_a.size() != 3
	if dt > 0.0:
		_cloak_slant = slants if first else _cloak_slant + clampf((slants - _cloak_slant) * (1.0 - exp(-CLOAK_SLANT_K * dt)), -CLOAK_SLANT_MOST * dt, CLOAK_SLANT_MOST * dt)
	_cloak_turn += 1
	_cloak_waits += int(dt > 0.0)
	if first or _eye_m < CLOAK_EACH_M or _blow > 0.001 or _aim.z > 0.001 or _cloak_goes > CLOAK_TURNS_TO or _cloak_turn % CLOAK_TURNS == 0:
		if first:
			_cloak_kicks.clear()
		_cloak_touch = _cloak_under(trunk.affine_inverse(), at, down, out, side, tan(back), w, long, dt * _cloak_waits)
		_cloak_waits = 0
		if cloak_bare:
			_cloak_touch.clear()
	for f: float in CLOAK_BACK:                                                      # his own back
		_cloak_touch.append(Vector2(rest_d.dot(down), rest_d.dot(out)) * f)
	var joints := FigureBody.CLOAK_JOINTS
	var lens := [joints[1] * long, (joints[2] - joints[1]) * long, (1.0 - joints[2]) * long]
	var must := drape(_cloak_touch, lens, -INF)
	var want := flared(drape(_cloak_touch, lens, _cloak_slant + lags + _cloak_lift / long), _cloak_touch, lens, _cloak_slant)
	# (what is under it holds it out at once, but only so much of it as lies on that: the end below comes after, in its own time)
	var held := lies_on(must, _cloak_touch, lens, _cloak_slant)
	var rides := astride and not cloak_astride_dead
	if rides:
		want = ride_drape(_cloak_touch, lens, _cloak_slant + lags + _cloak_lift / long)
		held = ride_drape(_cloak_touch, lens, 0.0)
	var bends := RIDE_BENDS if rides else CLOAK_BENDS
	_cloak_touch.resize(_cloak_touch.size() - CLOAK_BACK.size())
	var a := _cloak_a.duplicate()
	if first or cloak_flaps or cloak_shelf:
		a = want
		_cloak_v.fill(0.0)
	elif dt > 0.0:
		var back_in := lerpf(CLOAK_BACK_IN.x, lerpf(CLOAK_BACK_IN.y, CLOAK_BACK_IN.z, smoothstep(1.6, 2.6, _cloak_goes)), clampf(_cloak_goes / 0.5, 0.0, 1.0))
		for i in 3:
			if cloak_stiff:
				a[i] = maxf(want[i], lerpf(a[i], want[i], 1.0 - exp(-dt / 0.9)))
				continue
			var k: float = CLOAK_SWINGS[i]
			_cloak_v[i] = maxf(_cloak_v[i] + (k * k * (want[i] - a[i]) - 2.0 * CLOAK_DAMPS * k * _cloak_v[i]) * dt, -back_in)
			a[i] += _cloak_v[i] * dt
			held[i] = maxf(held[i], _cloak_slant - [0.08, 0.04, 0.04][i])     # (the wind of his setting off takes it before his heel does)
			var falls := minf((held[i] - _cloak_held[i]) / dt, 0.0) if _cloak_held.size() == 3 else 0.0     # (it goes in with what goes in under it)
			if a[i] <= held[i]:
				a[i] = held[i]
				_cloak_v[i] = falls + maxf((falls - _cloak_v[i]) * lerpf(CLOAK_MEETS, CLOAK_MEETS_WALK, smoothstep(0.3, 0.9, _cloak_goes) * (1.0 - smoothstep(1.6, 2.6, _cloak_goes))), 0.0)
	if dt > 0.0 or first:
		_cloak_held = held
	if not cloak_shelf:
		for i in [1, 2]:
			a[i] = maxf(a[i], a[i - 1] - CLOAK_BENDS)
		for i in [1, 0]:
			a[i] = maxf(a[i], a[i + 1] - bends)
	if dt > 0.0 or first:
		_cloak_a = a.duplicate()
	_rolled = lerpf(_rolled, cloak_rolls, 1.0 - exp(-CLOAK_ROLLS_K * dt))
	if _rolled < 0.002:
		_rolled = 0.0
	for i in [1, 2]:                                   # the hem is late, and flies
		a[i] = minf(a[i] + _hem_turn * [0.0, 0.35, 0.8][i], a[i - 1] + bends) if not cloak_shelf else a[i]
	if astride and not cloak_astride_dead:             # what would hang down into her croup lies on it
		var beats := smoothstep(RIDE_STREAMS.x, RIDE_STREAMS.y, _cloak_goes) * (1.0 - maxf(cloak_heavy, float(_pinned)))
		_rides_t = fposmod(_rides_t + dt * RIDE_BEATS, TAU * 10.0)
		if is_nan(croup_y) or not is_inside_tree():
			var croup := (trunk.affine_inverse() * drawn_bone(0).origin - at).dot(down) + CROUP * S * _cloak_size().y
			var low := cos(a[0]) * float(lens[0]) + cos(a[1]) * float(lens[1])
			a[2] = maxf(a[2], acos(clampf((croup - low) / float(lens[2]), 0.0, 1.0)))
		else:                                          # (by her and not by his hips: they rise at the trot, and it hung in the air over her)
			a[2] = maxf(a[2], _to_croup(a, lens, trunk * at, down, out, up))
		a[1] = maxf(a[1], a[2] - RIDE_BENDS)
		for i in [1, 2]:                               # (it beats up from where it lies, never down into her)
			a[i] += float(RIDE_FLUTTERS[i]) * beats * clampf(0.5 + 0.5 * sin(_rides_t - 1.3 * i) + 0.15 * sin(_rides_t * 1.7 - 2.1 * i), 0.0, 1.1)
	var close := maxf(cloak_heavy * CLOAK_HEAVY, 0.0)
	var under_board := 1.0
	if boarded and _pinned:
		_give_board(board, at, out, down, a, lens, back + cloak_boarded * S / long, dt)
	for i in 3:
		a[i] = minf(a[i], CLOAK_MOST if not astride else 1.7)
		if close > 0.0:
			a[i] = lerpf(a[i], minf(a[i], back + CLOAK_HEAVY * S / long), cloak_heavy)
		if _pinned:                                       # what is strapped over it holds it, and below that it hangs free
			var most := cloak_boarded if boarded else CLOAK_PINNED
			a[i] = minf(a[i], back + most * S / long + (_board_out if boarded else 0.0) if i < 2 or cloak_strapped else a[1] + CLOAK_BENDS)
		if boarded and i == 2 and astride and not saddle_dead and not is_nan(back_y) and is_inside_tree():
			# (the cloth gives under the board until its knee is at the board's foot or on her back, whichever comes first: from there it goes
			# out over her croup. Its knee was higher than that foot, and the cloth went out through the board.)
			var ends := -INF
			for q in _corners_of(board):
				ends = maxf(ends, (board.transform * q - at).dot(down))
			ends = minf(ends, ((global_transform * (trunk * at)).y - back_y - CROUP_LINED) / maxf(up.dot(-down), 0.3))
			under_board = clampf(ends / maxf(cos(a[0]) * float(lens[0]) + cos(a[1]) * float(lens[1]), 0.1), 1.0, GIVES_UNDER)
			lens[0] *= under_board
			lens[1] *= under_board
		if boarded and i == 2:                            # what hangs out under the board falls plumb, and his legs push it out
			var knee := Vector2(cos(a[0]) * float(lens[0]) + cos(a[1]) * float(lens[1]), sin(a[0]) * float(lens[0]) + sin(a[1]) * float(lens[1]))
			var goes := atan2(-up.dot(out), -up.dot(down))
			for t in _cloak_touch:
				if t.x > knee.x + 0.03:
					goes = maxf(goes, atan2(t.y - knee.y, t.x - knee.x))
			var foot := ((board.transform * _foot_of(board)) - at).dot(down) - knee.x      # (as far as the board goes down it stays behind that)
			a[2] = clampf(goes, a[1] - UNDER_BOARD, a[1] + clampf(atan2(BOARD_THICK * S, maxf(foot, 0.0)), 0.0, UNDER_BOARD))
			if astride and not saddle_dead and not is_nan(croup_y) and is_inside_tree():      # (the board stands on her, and the cloth goes out under it)
				a[2] = maxf(a[2], _to_croup(a, lens, trunk * at, down, out, up))
		if _pinned and not boarded and i == 2 and astride and not saddle_dead and not is_nan(croup_y) and is_inside_tree():
			a[2] = maxf(a[2], _to_croup(a, lens, trunk * at, down, out, up))
		if _rolled > 0.0:                                 # it lies along his back, and its lower half goes round under his seat with his thighs
			a[i] = lerpf(a[i], back - cloak_rolls_in * [0.0, 0.5, 1.0][i], _rolled)
	_cloak_want = Vector2(_reach(must, lens, 3) - rest_d.dot(out), _reach(must, lens, 1) - rest_d.dot(out) * joints[1])
	var hips := lerpf(_reach(a, lens, 1), _reach(a, lens, 2), (CLOAK_AT_HIPS - joints[1]) / (joints[2] - joints[1]))
	_cloak_off = Vector2(maxf(_reach(a, lens, 3) - rest_d.dot(out), 0.0), hips - rest_d.dot(out) * CLOAK_AT_HIPS)
	# The links laid end to end.
	var cut := Basis(rn.cross(free).normalized(), rn, Vector3.ZERO)
	cut.z = cut.x.cross(cut.y)
	var from := cut.transposed()
	var links: Array[Transform3D] = []
	var p := at
	for i in 3:
		var goes := down * cos(a[i]) + out * sin(a[i])
		var b := Basis(side, goes * (under_board if i < 2 else 1.0), side.cross(goes)) * from
		b = Basis(out, (-aside + _hem_side * [0.0, 0.4, 1.0][i]) * (1.0 - _rolled)) * Basis(goes, _hem_twist * [0.0, 0.4, 1.0][i] * (1.0 - _rolled)) * b
		var j: Vector3 = at + rest_d * float(joints[i])
		links.append(Transform3D(b, p - b * j))
		p = links[i] * (at + rest_d * (float(joints[i + 1]) if i < 2 else 1.0))
		if _rolled > 0.0:
			if i == 0:
				p -= goes * (cloak_rolls_up * _cloak_size().y * _rolled)
			else:                                            # (the floor under him bears it)
				var bears := trunk.basis.inverse() * Vector3(0.0, maxf(0.02 - (trunk * p).y, 0.0), 0.0)
				links[i].origin += bears - (out * maxf(bears.dot(out), 0.0) if boarded else Vector3.ZERO)
	return links


## The angle of the last link at which its end lies on her croup (by her and not by his hips: they rise at the trot, and it hung in the air
## over her). `hinge`: where the cloak hangs, in his own frame.
func _to_croup(a: PackedFloat32Array, lens: Array, hinge: Vector3, down: Vector3, out: Vector3, up: Vector3) -> float:
	var falls := Vector2(-up.dot(down), -up.dot(out))
	var left := (global_transform * hinge).y - croup_y - CROUP_LINED
	for i in 2:
		left -= float(lens[i]) * Vector2(cos(a[i]), sin(a[i])).dot(falls)
	return falls.angle() + acos(clampf(left / (float(lens[2]) * falls.length()), -0.6, 1.0))      # (below zero: from behind the saddle up onto her)


static var gown_gives := 0.04            # m: so far his gown gives itself before it pushes the cloth and the board out


## How far the board on his back gives, and it turned out by that about the cloak's hinge. `most`: how far out the cloth lies under it.
func _give_board(board: Node3D, at: Vector3, out: Vector3, down: Vector3, a: PackedFloat32Array, lens: Array, most: float, dt: float) -> void:
	var hangs := _hung(&"shield_back", board)
	var foot := (hangs * _foot_of(board) - at).dot(down)
	var need := 0.0
	for again in 4:
		var x := 0.0
		var y := 0.0
		for i in 2:
			var goes := minf(a[i], most + need)
			x += cos(goes) * float(lens[i])
			y += sin(goes) * float(lens[i])
		var bends := minf(a[1], most + need) + clampf(atan2(BOARD_THICK * S, maxf(foot - x, 0.0)), 0.0, UNDER_BOARD)
		var short := 0.0
		for t in _cloak_shins:                         # (the gown about his hips is soft, and gives itself)
			if t.x > x + 0.03:
				short = maxf(short, (t.y + 0.01 - y - tan(minf(bends, 1.4)) * (t.x - x)) / t.x)
		for t in _cloak_touch:                         # (and whatever else is as low as that: a knee, set back)
			if t.x > maxf(x + 0.03, BOARD_BELOW * float(lens[0] + lens[1] + lens[2])):
				short = maxf(short, (t.y - y - tan(minf(bends, 1.4)) * (t.x - x)) / t.x)
		for t in _cloak_touch:                         # (his gown gives itself so far, no more: it stood out through the cloth beside the board)
			if t.x > 0.3 and t.x <= maxf(x + 0.03, BOARD_BELOW * float(lens[0] + lens[1] + lens[2])):
				var lies := 0.0
				var left := t.x
				for i in 2:
					var goes := minf(a[i], most + need)
					var some := minf(left, cos(goes) * float(lens[i]))
					lies += tan(goes) * some
					left -= some
				short = maxf(short, (t.y - gown_gives - lies - tan(minf(bends, 1.4)) * left) / t.x)
		if short < 0.002:
			break
		need += short
	need = minf(need, board_gives) * (1.0 - _rolled)
	if astride and not saddle_dead:                    # (in the saddle his gown and the cantle pushed it out like a door: there the strap holds it along his spine)
		need = 0.0
	_board_out = maxf(need, _board_out - BOARD_SINKS * dt)
	var turn := Basis(down.cross(out).normalized(), _board_out)
	for place in OVER_CLOAK:                           # (what lies between it and the cloth goes with it: the cloth went out through the bow)
		var on := sockets.get(place) as Node3D
		if on != null and (on == board or on.get_child_count() > 0):
			var hung := _hung(place, on)
			on.transform = Transform3D(turn, at - turn * at) * hung if on == board or not bow_stays else hung
			_board_as[place][1] = on.transform


## How a place on his back hangs by itself, without the turn _give_board left on it.
func _hung(place: StringName, on: Node3D) -> Transform3D:
	if not _board_as.has(place) or on.transform != _board_as[place][1]:
		_board_as[place] = [on.transform, on.transform]
	return _board_as[place][0]


## A chain of links `lens` that hangs at `slant` from the plumb line and lies on `touch` (each: how far down from its hinge, how far out):
## the angle of each link. It is stretched from its joint to whatever of what is under it stands out furthest as seen from there.
static func drape(touch: PackedVector2Array, lens: Array, slant: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	var p := Vector2.ZERO
	if cloak_shelf:
		var far := 0.0
		for t in touch:
			far = maxf(far, t.y)
		return PackedFloat32Array([atan2(far, float(lens[0])), 0.0, 0.0])
	for i in lens.size():
		var goes := slant
		for t in touch:
			if t.x > p.x + 0.01:
				goes = maxf(goes, atan2(t.y - p.y, t.x - p.x))
		if i > 0:
			goes = maxf(goes, a[i - 1] - CLOAK_BENDS)
		goes = clampf(goes, -CLOAK_MOST, CLOAK_MOST)
		a.append(goes)
		p += Vector2(cos(goes), sin(goes)) * float(lens[i])
	return a


## A rider's: each link falls from its joint and goes out only for what is beside itself or just under it. So it hangs down his back,
## breaks over the saddle's edge and lies on her croup; drawn to whatever stands out furthest it was one straight board to the saddle.
static func ride_drape(touch: PackedVector2Array, lens: Array, slant: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	var p := Vector2.ZERO
	for i in lens.size():
		var long := float(lens[i])
		var goes: float = slant * RIDE_SHARES[i]
		for t in touch:
			var under := t.x - p.x
			if under > 0.02:
				goes = maxf(goes, atan2(t.y - p.y, maxf(under, long * 0.4)) * (1.0 - smoothstep(long * 1.0, long * 1.3, under)))
		if i > 0:
			goes = maxf(goes, a[i - 1] - CLOAK_BENDS)
		goes = clampf(goes, -CLOAK_MOST, CLOAK_MOST)
		a.append(goes)
		p += Vector2(cos(goes), sin(goes)) * long
	return a


## That chain as cloth hangs: where it goes down in one line, that line is bent, close at the shoulders and out at the hem.
static func flared(a: PackedFloat32Array, touch: PackedVector2Array, lens: Array, slant: float) -> PackedFloat32Array:
	var c := _flare(a, slant)
	return a if c < 0.001 else _covers(PackedFloat32Array([a[0] - c, a[1], a[2] + c]), touch, lens, true)


## The least of that which lies on all of `touch`: what hangs below the last of it is not held.
static func lies_on(a: PackedFloat32Array, touch: PackedVector2Array, lens: Array, slant: float) -> PackedFloat32Array:
	if cloak_shelf or cloak_stiff:
		return a
	return _covers(PackedFloat32Array([a[0] - _flare(a, slant), a[1], a[2]]), touch, lens, false)


static func _flare(a: PackedFloat32Array, slant: float) -> float:
	if cloak_shelf or cloak_stiff:
		return 0.0
	return clampf(slant * CLOAK_FLARES.x + minf(slant, 0.012), 0.0, CLOAK_FLARES.y) * clampf(1.0 - (a[0] - a[2]) / 0.1, 0.0, 1.0)


## `b`, as much further out as it takes to lie on all of `touch`: all of it, or only the links down to what they lie on.
static func _covers(b: PackedFloat32Array, touch: PackedVector2Array, lens: Array, whole: bool) -> PackedFloat32Array:
	for again in 3:
		var short := [0.0, 0.0, 0.0]                      # rad
		for t in touch:
			var x := 0.0
			var y := 0.0
			var on := 2
			for i in 3:
				var goes := t.x - x if i == 2 else minf(cos(b[i]) * float(lens[i]), t.x - x)
				y += tan(b[i]) * goes
				x += goes
				if x >= t.x - 0.0001:
					on = i
					break
			var by := (t.y - y) / maxf(t.x, 0.05)
			for i in (3 if whole else on + 1):
				short[i] = maxf(short[i], by)
		for i in 3:
			b[i] = minf(b[i] + short[i], CLOAK_MOST)
	return b


## How far out the end of its `n`th link is from the plumb line under its hinge.
static func _reach(a: PackedFloat32Array, lens: Array, n: int) -> float:
	var o := 0.0
	for i in n:
		o += sin(a[i]) * float(lens[i])
	return o


## The measures above are those of a grown man of middle height: how broad, tall and deep this body is beside his (RigPhysique).
func _cloak_size() -> Vector3:
	var ph: Dictionary = desc.get("physique", {})
	if ph.is_empty() or cloak_one_size:
		return Vector3.ONE
	return Vector3(float(ph.gx) / 0.74, float(ph.h) / RigPhysique.REF_H, float(ph.gz) / 0.8)


## What is under the cloak: the gown round his hips and thighs, his legs, what hangs on his belt, the saddle behind him. For each
## point: how far down from the hinge it is, and how far out the links' line has to be there (m).
static var _round := PackedVector2Array()
func _cloak_under(inv: Transform3D, hinge: Vector3, down: Vector3, out: Vector3, side: Vector3, back: float, w: float, long: float, dt: float) -> PackedVector2Array:
	var at := PackedVector3Array()
	var shins := PackedInt32Array()              # which of `at` are below a knee
	var hips := inv * drawn_bone(0)
	var size := _cloak_size()
	var fights := clampf(maxf(_aim.z, _blow), 0.0, 1.0)          # (a wide stance spreads the gown; a walker's legs are measured below)
	var thick := size.y                                         # (a short leg is a thin one)
	var gown := LEGS_WERE if cloak_one_size else LEGS_DEEP
	var front := -0.6 * S * size.z                              # what is before this is not under it
	if w > 0.001:
		if _round.is_empty():
			for i in 12:
				_round.append(Vector2.from_angle(TAU * i / 12.0))
		var hx := hips.basis.x * (HIPS_HALF.x * S * size.x)
		var hz := hips.basis.z * (lerpf(gown.rest, HIPS_HALF.y, fights) * S * size.z)
		var hem := hips.origin - hips.basis.y * (7.0 * S * size.y)
		var half := hips.origin - hips.basis.y * (3.0 * S * size.y)
		for v in _round:                    # round the gown, at its hem and half way up
			var r := hx * v.x + hz * v.y
			if hem.z + r.z < front:
				at.append(hem + r)
			if half.z + r.z * 0.8 < front:
				at.append(half + r * 0.8)
		for leg: Array in CLOAK_LEGS:           # a leg set back carries the gown with it
			var hip := inv * drawn_bone(leg[0]).origin
			var knee := inv * drawn_bone(leg[1]).origin
			for along: float in [0.4, 0.7, 1.0]:
				var p := hip.lerp(knee, along) - Vector3(0.0, 0.0, lerpf(gown.thigh, gown.knee, (along - 0.4) / 0.6) * S * thick)
				if p.z < front:
					at.append(p - Vector3(3.0 * S * size.x, 0.0, 0.0))
					at.append(p)
					at.append(p + Vector3(3.0 * S * size.x, 0.0, 0.0))
			var foot := inv * drawn_bone(leg[2]).origin
			for along: float in SHIN_AT:
				shins.append(at.size())
				at.append(knee.lerp(foot, along) - Vector3(0.0, 0.0, lerpf(gown.calf, gown.heel, maxf(along * 2.0 - 1.0, 0.0)) * S * thick))
		if is_inside_tree():
			var from := inv * global_transform.affine_inverse()
			var under := HUNG_UNDER.x * S * size.x
			var behind := -lerpf(CLOAK_CLEAR, HUNG_UNDER.y, fights) * S * size.z
			for place: StringName in HUNG:
				var on := sockets.get(place) as Node3D
				if on != null:
					for it: Node3D in on.get_children():
						var box := ArmsWorn.box_of(it)
						var lies := from * it.global_transform
						for i in 8:                      # (it lifts the cloth where it is under it, by its own thickness; it does not carry it)
							var c := lies * box.get_endpoint(i)
							if c.z < front and absf(c.x) < under:
								at.append(Vector3(c.x, c.y, maxf(c.z, behind)))
	var his := at.size()
	if astride:
		for x: float in [-CANTLE.x, 0.0, CANTLE.x]:
			for lower: float in [0.0, 2.0]:
				at.append(hips * (Vector3(x, CANTLE.y - lower, CANTLE.z) * S))
	var rows := PackedVector2Array()
	_cloak_shins.clear()
	for i in at.size():
		var p := at[i] - hinge
		var x := p.dot(side) / (7.0 * S * size.x)
		var far := p.dot(out) + (CLOAK_ROUND * minf(1.0, x * x) - CLOAK_LINED) * S * size.z
		var low := p.dot(down)
		if low > 0.0:
			# (what is further from its hinge than it is long goes free of its hem: a foot that comes up behind him does not carry it)
			var under := smoothstep(long + CLOAK_FREE, long + CLOAK_FREE * 0.2, Vector2(low, far).length())
			var y := lerpf(low * back, far, under * (1.0 if i >= his else w))
			var n := shins.find(i)
			if n >= 0:
				if _cloak_kicks.size() <= n:
					_cloak_kicks.resize(n + 1)
					_cloak_kicks[n] = y
				if not cloak_kicked:
					y = minf(y, maxf(_cloak_kicks[n], low * back) + KICK_PACE * dt * minf(low / long, 1.0))
				_cloak_kicks[n] = y
				_cloak_shins.append(Vector2(low, y))
			rows.append(Vector2(low, y))
	return rows


## A pose's hips_offset (metres, written for the builders' short legs) on legs `k` times as long whose hips rest at `at`.
static func real_hips(ho: Vector3, k: float, at: float) -> Vector3:
	return Vector3(ho.x, maxf(ho.y * k, minf(1.4 * S - at, ho.y)) if ho.y < 0.0 else ho.y, ho.z * k)


var glides := false       # the library is here and nothing hangs on the bones: glide() was of use the last time


## Call before set_pose() for somebody posed only now and then: the new pose is reached over `secs` from where they are drawn
## now, so a figure posed twenty times a second moves in every frame. Not for one that carries things: those hang on the
## bones themselves, which are where the pose put them.
func glide(secs: float) -> void:
	if _fb != null:
		glides = not carries()
		_fb.call(&"glide", secs if glides else 0.0)


## Whether anything is held, slung or worn on the bones as a thing of its own.
func carries() -> bool:
	for s: StringName in sockets:
		if (sockets[s] as Node3D).get_child_count() > 0:
			return true
	return false


## Applies a pose; bones missing from it go back to rest.
## Far residents (scenes, the hamlet's LOD pass): past FAR_M only the trunk and legs are posed; arms, hands and head
## keep the last pose they had and ride along with the torso. That is 8 bones of 15, and none of the arm's sockets,
## hidden part meshes or held props is moved. Nearer than FAR_M it is set_pose() exactly. The gait's own keys (step_w,
## step_r, step_l: where each foot stands) count at any distance, so far walkers keep their feet planted too.
const FAR_M := 25.0
const TRUNK_AND_LEGS: Array[StringName] = [&"hips", &"torso", &"upper_leg_r", &"lower_leg_r", &"foot_r", &"upper_leg_l", &"lower_leg_l", &"foot_l"]


func set_pose_at(pose: Dictionary, dist_m: float) -> void:
	set_pose(pose, dist_m > FAR_M)


## Who carries a spear about his day (AiProps "spear": the watch, patrols, travellers) has it upright beside him, the butt over the ground,
## whatever else his pose says: with an arm that merely hung it lay level at his hip, its point through whoever stood next to him.
## A fighter's own weapon is no prop: his stance has it (RigStances polearm).
static var spears_stand := true            # a planted fault (test_spear_stands)
static var _spear_arm := {}
var _spear: Node3D = null


func _spear_stands(pose: Dictionary) -> void:
	if pose.has(&"root_rot") or pose.has(&"gear_ik"):
		return                                  # (he falls, or both his hands are at some work)
	if _spear_arm.is_empty():
		var hold_r := (RigStances.stance_spec(&"polearm", &"rest")["r"] as Dictionary).duplicate()
		hold_r["fist"] = (hold_r["fist"] as Vector3) + Vector3(0.0, 1.5, 0.0)       # (it is a shorter shaft than a halberd's)
		_spear_arm = RigPoseKit.pose({r = hold_r})
	for b: StringName in _spear_arm:
		var v: Vector3 = _spear_arm[b]
		pose[b] = v / 16.0 if String(b).begins_with("shoulder_") else v * (PI / 180.0)


## His fist hangs as low as he is tall and dips as he walks: the shaft goes up through it until its butt is clear of the ground, and stays.
func _spear_clears() -> void:
	var mi := _spear.get_node_or_null("Mesh") as MeshInstance3D
	if mi == null or not mi.is_inside_tree() or absf(_spear.global_basis.y.normalized().y) < 0.9:
		return
	var box := mi.mesh.get_aabb()
	var foot := box.get_center()
	foot.z = box.position.z
	var under := SPEAR_OVER_M - (global_transform.affine_inverse() * (mi.global_transform * foot)).y
	if under > 0.0 and under < 0.6:
		mi.position.y += under


const SPEAR_OVER_M := 0.03


## Each foot from where the stance has it back round the body's own upright by `by` (radians: right, left) and up by `lift` (metres): it
## stands where it stood while he turns over it (RigAnimator._turn_round). The knee points half way between him and his foot.
func _feet_stay(by: Vector3, lift: Vector3) -> void:
	var hips := (bones[&"hips"] as Node3D).transform
	for i in 2:
		var a: float = by[i]
		if absf(a) < 0.001 and lift[i] <= 0.0:
			continue
		var sd := "_r" if i == 0 else "_l"
		var up := bones[StringName("upper_leg" + sd)] as Node3D
		var lo := bones[StringName("lower_leg" + sd)] as Node3D
		var ft := bones[StringName("foot" + sd)] as Node3D
		var g_up := hips * up.transform
		var g_lo := g_up * lo.transform
		var g_ft := g_lo * ft.transform
		var hip := g_up.origin
		var thigh := g_lo.origin - hip
		var shin := g_ft.origin - g_lo.origin
		var l1 := thigh.length()
		var l2 := shin.length()
		var n := (g_ft.origin - hip).normalized()
		var bow := thigh - n * thigh.dot(n)
		if bow.length_squared() < 1e-6:
			bow = Vector3.BACK - n * n.z
		bow = bow.normalized()
		var most := (l1 + l2) * 0.998
		var to := Basis(Vector3.UP, a) * g_ft.origin + Vector3(0.0, lift[i], 0.0) - hip
		var flat := Vector2(to.x, to.z).limit_length(most * 0.94)
		to = Vector3(flat.x, maxf(to.y, -sqrt(most * most - flat.length_squared())), flat.y)      # (too far for him: up onto the toe)
		var d := maxf(to.length(), 0.05)
		var n2 := to / d
		var bow2 := Basis(Vector3.UP, a * 0.5) * bow
		bow2 = (bow2 - n2 * bow2.dot(n2)).normalized()
		var ca := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
		var thigh2 := (n2 * ca + bow2 * sqrt(1.0 - ca * ca)) * l1
		var side := bow.cross(n).normalized()
		var side2 := bow2.cross(n2).normalized()
		var b_up := _leg_frame(side2, thigh2) * _leg_frame(side, thigh).transposed() * g_up.basis
		var b_lo := _leg_frame(side2, to - thigh2) * _leg_frame(side, shin).transposed() * g_lo.basis
		up.basis = hips.basis.inverse() * b_up
		lo.basis = b_up.inverse() * b_lo
		ft.basis = b_lo.inverse() * (Basis(Vector3.UP, a) * g_ft.basis)


static func _leg_frame(side: Vector3, along: Vector3) -> Basis:
	var y := -along.normalized()
	return Basis(side, y, side.cross(y))


func set_pose(pose: Dictionary, far := false) -> void:
	if Engine.is_in_physics_frame() and _tick_posed != Engine.get_physics_frames() and not _bone_list.is_empty() and TickSmooth.smooths(get_parent()):
		if _fb != null:
			_fb.call(&"keep")
		else:
			_tick_was.resize(_bone_list.size() + 1)
			for i in _bone_list.size():
				_tick_was[i] = _bone_list[i].transform
			_tick_was[_bone_list.size()] = _body.transform
		_tick_posed = Engine.get_physics_frames()
	if _spear != null and is_instance_valid(_spear) and spears_stand:
		_spear_stands(pose)
	if _fb != null:
		_fb.call(&"pose", pose, far, step_room)
	else:
		_pose_script(pose, far)
	if far:
		return
	if pose.has(&"foot_turn"):
		_feet_stay(pose[&"foot_turn"], pose.get(&"foot_lift", Vector3.ZERO))
	_hands_due = true
	# A pose that carries gear_ik decides what the hands do with the gear; without it nothing changes.
	reins = pose.has(&"reins")
	astride = pose.has(&"astride")
	cloak_heavy = (pose.get(&"cloak_heavy", Vector3.ZERO) as Vector3).x
	cloak_rolls = (pose.get(&"cloak_rolls", Vector3.ZERO) as Vector3).x if not cloak_roll_dead else 0.0
	_blow = (pose.get(&"blow", Vector3.ZERO) as Vector3).x
	_soft = pose.has(&"soft_hands")
	_soft_as = &"thin" if (pose.get(&"soft_hands", Vector3.ZERO) as Vector3).x > 1.5 else &"bow"
	_flat = pose.get(&"flat_hands", Vector3.ZERO)
	_hands_posed = pose.has(&"gear_ik")
	_grip_l = _hands_posed and (pose[&"gear_ik"] as Vector3).x > 0.4
	_grip_r = _hands_posed and (pose[&"gear_ik"] as Vector3).y > 0.02
	_grip_pole = pose.get(&"grip_pole", GRIP_POLE)
	_aim = pose.get(&"aim", Vector3.ZERO)
	if _hands_posed:
		_in_gear_ik = true
		_gear_ik(pose[&"gear_ik"])
		_in_gear_ik = false
	if _spear != null and is_instance_valid(_spear) and spears_stand and not pose.has(&"root_rot"):
		_spear_clears()
	_sling_step()
	_swing_hung()
	_arm_off_hilt()
	_arm_off_back()


## The posed body lifted by `up` metres until the next pose (a roll lies on the floor, RigActor._roll_on_floor).
func raise_body(up: float) -> void:
	_body.position.y += up


## The same sums in script (the library's are FigureBones.pose).
func _pose_script(pose: Dictionary, far: bool) -> void:
	for b: StringName in (TRUNK_AND_LEGS if far else RigParts.BONES):
		var n: Node3D = bones[b]
		var r: Vector3 = pose.get(b, Vector3.ZERO)
		if bind.is_empty():
			n.basis = Basis.from_euler(r)
		else:
			var par: StringName = RigParts.PARENT[b]
			var pb: Basis = bind.get(par, Basis.IDENTITY)
			n.basis = pb * Basis.from_euler(r) * (_bind_inv.get(b, Basis.IDENTITY) as Basis)
		n.position = rest[b]
	# The pose's drop is written for the builders' short legs: the same bend lowers longer ones further, but never
	# through the floor.
	var ho: Vector3 = pose.get(&"hips_offset", Vector3.ZERO)
	var hy: float = (rest[&"hips"] as Vector3).y
	if not pose.has(&"hips_abs"):           # a pose with it has measured the hips on this rig already
		ho = real_hips(ho, leg_k, hy)
	if ho.z > step_room:
		ho.z = maxf(step_room, 0.0)
	(bones[&"hips"] as Node3D).position = (rest[&"hips"] as Vector3) + ho
	if pose.has(&"shoulder_r") and not far:
		(bones[&"upper_arm_r"] as Node3D).position = (rest[&"upper_arm_r"] as Vector3) + (pose[&"shoulder_r"] as Vector3)
	if pose.has(&"shoulder_l") and not far:
		(bones[&"upper_arm_l"] as Node3D).position = (rest[&"upper_arm_l"] as Vector3) + (pose[&"shoulder_l"] as Vector3)
	var rr: Vector3 = pose.get(&"root_rot", Vector3.ZERO)
	var pivot: Vector3 = pose.get(&"root_pivot", Vector3.ZERO)
	var bas := Basis.from_euler(rr)
	_body.transform = Transform3D(bas, pivot - bas * pivot)
	if pose.has(&"step_w") and rr == Vector3.ZERO and bind.is_empty():
		walk_legs(pose[&"step_w"], pose[&"step_r"], pose[&"step_l"])
	var plant := float((pose.get(&"plant", Vector3.ZERO) as Vector3).x)
	if plant > 0.001 and rr == Vector3.ZERO:
		var pl: Vector3 = pose[&"plant"]
		var step: Vector3 = pose.get(&"step", Vector3.ZERO)
		# A blow's step goes no further than the room before the body (step_room), and a hand's width past it.
		step.x = minf(step.x, maxf(step_room, 0.0) + 0.12)
		plant_feet(plant, pose.get(&"feet", Vector3.ZERO), pl.y if pl.y > 0.0 else 0.08, step)


## The two sling places, from the drawn parts' boxes: "shield_back", the top of the back's middle, item +Z (the
## face) out behind him, a little across along the strap; "buckler_belt", the left of the belt, a little behind the
## hip, out of the swing of the left arm, the face out to his left.
func _make_sling_sockets(boxes: Dictionary) -> void:
	for b: StringName in [&"torso", &"hips"]:
		var mi := meshes.get(b) as MeshInstance3D
		if mi != null and mi.mesh != null:
			boxes = boxes.merged({b: mi.mesh.get_aabb()}, true)
	if boxes.has(&"torso") and not sockets.has(&"shield_back"):
		var tb: AABB = boxes[&"torso"]
		var sb := Node3D.new()
		sb.name = "shield_back"
		sb.position = Vector3(tb.get_center().x, tb.end.y - SLING_DROP * S, tb.position.z - SLING_GAP * S)
		sb.basis = Basis(Vector3.UP, PI)
		sb.set_meta(&"seat", sb.position)
		(bones[&"torso"] as Node3D).add_child(sb)
		sockets[&"shield_back"] = sb
	if boxes.has(&"hips") and not sockets.has(&"buckler_belt"):
		var hb: AABB = boxes[&"hips"]
		var bb := Node3D.new()
		bb.name = "buckler_belt"
		bb.position = Vector3(hb.end.x + SLING_GAP * S, hb.get_center().y, hb.position.z + hb.size.z * 0.3)
		bb.basis = Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0))
		(bones[&"hips"] as Node3D).add_child(bb)
		sockets[&"buckler_belt"] = bb


## The strap of a slung shield: a flat band laid on the drawn body from the back of the left shoulder over it, down across
## the chest and round the right of the waist to the back again. (One straight box before: its end stood up off the shoulder.)
func _make_strap() -> MeshInstance3D:
	var strap := MeshInstance3D.new()
	strap.name = "SlingStrap"
	strap.visible = false
	strap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	strap.set_meta(&"on", figure.get_instance_id() if figure != null else 0)
	if _strap_job != null:
		FigureModel.abandon(_strap_job)
		_strap_job = null
	if figure != null:
		_strap_job = StrapJob.new()
		_strap_job.rd = desc.duplicate()
		_strap_job.joint = rest[&"upper_arm_l"]
		_strap_job.arm = _arm_home(ShoulderJoint.ARMS[1])
	elif meshes.has(&"torso"):
		var tris := (meshes[&"torso"] as MeshInstance3D).mesh.get_faces()
		_band_on(strap, _strap_band(tris, rest[&"upper_arm_l"]))
	return strap


static func _band_on(strap: MeshInstance3D, band: PackedVector3Array) -> void:
	if band.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in band:
		st.add_vertex(v)
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = SLING_STRAP
	mat.roughness = 0.9
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	strap.mesh = st.commit()


## The band for the trunk as it is drawn. To bake the trunk and go through its triangles is a tenth of a second: on a worker,
## while his hand is still on its way to his shoulder.
class StrapJob extends FigureModel.Job:
	var joint: Vector3                   # the left shoulder's
	var arm: Transform3D                 # and how that arm hangs from the trunk
	var band := PackedVector3Array()

	func run() -> void:
		model = FigureModel.new()
		if not model.sculpt.plan(rd):
			return
		var tris := _tris(&"torso", Transform3D.IDENTITY, -INF)
		if tris.is_empty():
			return
		tris.append_array(_tris(&"upper_arm_l", arm, joint.y - 0.05))      # it lies over the sleeve's top as well
		band = VoxelRig._strap_band(tris, joint)
		model = null

	func _tris(bone: StringName, at: Transform3D, above: float) -> PackedVector3Array:
		var out := PackedVector3Array()
		var a: Array = model.bone_arrays(bone)
		if a.is_empty():
			return out
		var verts: PackedVector3Array = at * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var idx := PackedInt32Array()
		if a[Mesh.ARRAY_INDEX] is PackedInt32Array:
			idx = a[Mesh.ARRAY_INDEX]
		if idx.is_empty():
			idx = PackedInt32Array(range(verts.size()))
		for i in range(0, idx.size(), 3):
			if minf(verts[idx[i]].y, minf(verts[idx[i + 1]].y, verts[idx[i + 2]].y)) > above:
				for k in 3:
					out.append(verts[idx[i + k]])
		return out


var _strap_job: StrapJob


static func _strap_band(tris: PackedVector3Array, joint: Vector3) -> PackedVector3Array:
	var band := PackedVector3Array()
	var foot := INF
	for p: Vector3 in tris:
		foot = minf(foot, p.y)
	var top := Vector2(joint.x * 0.74, joint.y + 0.5 * S)      # between the collar and the shoulder's joint
	# (a cloak hangs from the same bone, wider and to the knees: the strap goes round the ribs)
	var low := Vector2(0.0, maxf(foot + 1.4 * S, 1.2 * S))
	for p: Vector3 in tris:
		if absf(p.y - low.y) < 1.3 * S and p.z > -0.5 * S:
			low.x = minf(low.x, p.x)
	# A taut strap lies where a plane from that shoulder to the ribs of the other side cuts him, and goes straight over his
	# narrow hollows. Each of its edges has a cut of its own: laid flat over its breadth, the strap stood off the
	# slope of the shoulder with one edge in the air (the owner, 23 December).
	var way := (low - top).normalized()
	var across := Vector3(-way.y, way.x, 0.0)
	var from := Vector3(top.x, top.y, 0.0)
	var along := Vector3(way.x, way.y, 0.0)
	var most := (low - top).length() + 1.2 * S
	var middle := Vector2((low - top).length() * 0.5, 0.0)
	# round him in even steps: as far out as he reaches there, and over his hollows as leather goes, which bridges the narrow
	# ones and follows the wide
	var rings: Array[PackedVector2Array] = []
	for e in STRAP_EDGES + 1:
		var edge := (float(e) / STRAP_EDGES - 0.5) * S
		var far := PackedFloat32Array()
		far.resize(STRAP_ROUND)
		for i in range(0, tris.size(), 3):
			var cut := PackedVector2Array()
			for k in 3:
				var a := tris[i + k]
				var b := tris[i + (k + 1) % 3]
				var x := (a - from).dot(across) - edge
				var y := (b - from).dot(across) - edge
				if (x < 0.0) != (y < 0.0):
					var q := a.lerp(b, x / (x - y))
					cut.append(Vector2(minf((q - from).dot(along), most), q.z) - middle)
			if cut.size() == 2:
				_reach_round(far, cut[0], cut[1])
		if far.has(0.0):
			return band
		for turn in STRAP_TAUT:
			var was := far.duplicate()
			for i in STRAP_ROUND:
				far[i] = maxf(was[i], (was[posmod(i - 1, STRAP_ROUND)] + was[posmod(i + 1, STRAP_ROUND)]) * 0.5)
		var ring := PackedVector2Array()
		for i in STRAP_ROUND:
			ring.append(middle + Vector2.from_angle(TAU * i / STRAP_ROUND) * far[i])
		rings.append(ring)
	var under: Array[PackedVector3Array] = []
	var over: Array[PackedVector3Array] = []
	for e in STRAP_EDGES + 1:
		var u := PackedVector3Array()
		var o := PackedVector3Array()
		var edge := (float(e) / STRAP_EDGES - 0.5) * S
		for i in STRAP_ROUND + 1:
			var q := rings[e][i % STRAP_ROUND]
			var t := rings[e][(i + 1) % STRAP_ROUND] - rings[e][(i + STRAP_ROUND - 1) % STRAP_ROUND]
			var n := Vector2(t.y, -t.x).normalized()
			if n.dot(q - middle) < 0.0:
				n = -n
			var out := along * n.x + Vector3(0.0, 0.0, n.y)
			var c := from + along * q.x + Vector3(0.0, 0.0, q.y) + across * edge
			u.append(c - out * 0.05 * S)
			o.append(c + out * 0.2 * S)
		under.append(u)
		over.append(o)
	for i in STRAP_ROUND:
		for e in STRAP_EDGES:
			band.append_array([over[e][i], over[e + 1][i], over[e + 1][i + 1], over[e][i], over[e + 1][i + 1], over[e][i + 1]])
		band.append_array([under[0][i], over[0][i], over[0][i + 1], under[0][i], over[0][i + 1], under[0][i + 1]])
		band.append_array([over[-1][i], under[-1][i], under[-1][i + 1], over[-1][i], under[-1][i + 1], over[-1][i + 1]])
	return band


const STRAP_EDGES := 3
const STRAP_ROUND := 60
const STRAP_TAUT := 1


## How far the line from a to b (about the middle) lies out, at each of the even steps round that it crosses.
static func _reach_round(far: PackedFloat32Array, a: Vector2, b: Vector2) -> void:
	var step := TAU / STRAP_ROUND
	var from := a.angle()
	var by := wrapf(b.angle() - from, -PI, PI)
	var lo := from if by > 0.0 else from + by
	for i in range(ceili(lo / step), floori((lo + absf(by)) / step) + 1):
		var way := Vector2.from_angle(i * step)
		var under := way.cross(b - a)
		if absf(under) > 1e-9:
			var k := posmod(i, STRAP_ROUND)
			far[k] = maxf(far[k], a.cross(b - a) / under)


## Puts the held shield on the back (or the buckler on the belt) while the body's stance is one of SLING_STANCES,
## and back where it is carried otherwise. Reads the stance from the RigActor this is the body of.
func _sling_step() -> void:
	_stow_step()
	var a := get_parent()
	var anim: Variant = a.get(&"anim") if a != null and &"anim" in a else null
	var st: StringName = (anim as RigAnimator).get_effective_weapon_stance() if anim is RigAnimator else &""
	if anim is RigAnimator and (anim as RigAnimator).climb >= 0.0:
		st = &"bow_draw"                    # both hands on the edge: any shield goes on the back
	sling(st if st in SLING_STANCES else &"")


## Put away (lane prod-motion: a rider has his hands for the reins): what is in the hands hangs where ArmsWorn hangs what is
## put away, a sword in the empty scabbard it left at the hip, the shield on the back. `stowed` is set by whoever's body this
## is (RigActor._put_away); the next pose puts the things there. What is held stays held (`held`): only where it hangs
## changes. The sockets are this rig's own, beside arms_hip and arms_back, which ArmsWorn.hang empties.
var stowed := false


func _stow_step() -> void:
	for slot: StringName in [&"weapon_r", &"weapon_l"]:
		var it := held(slot)
		if it == null or it.get_meta(&"family", &"") == &"shield" or not it.has_meta(&"gear_voxel"):
			continue
		var away := it.has_meta(&"in_hand")
		if stowed == away:
			continue
		TickSmooth.carries_anew(get_parent())
		if stowed:
			var rest := ArmsWorn.rest(self, it)
			if rest.is_empty():
				continue
			var at := _stow_socket(rest[0], &"stow_back" if ArmsWorn.on_back(it) else &"stow_hip")
			it.set_meta(&"in_hand", it.transform)
			it.set_meta(&"in_hand_at", it.get_parent().name)
			it.get_parent().remove_child(it)
			at.add_child(it)
			it.transform = rest[1]
			# Into the empty scabbard that hangs there; where nobody hung one, it brings its own: no bare blade at a leg.
			var empty := (rest[0] as Node3D).find_child("Scabbard*", false, false) as Node3D
			if empty != null:
				it.transform = empty.transform
			elif ArmsWorn.sheathed(it) and not it.has_node(^"Scabbard"):
				var shell := ArmsWorn._scabbard(it)
				shell.name = "Scabbard"
				shell.set_meta(&"for_stow", true)
				it.add_child(shell)
				it.transform = ArmsWorn.seated(self, it, &"arms_back" if ArmsWorn.on_back(it) else &"arms_hip")
			seat_board()
		else:
			it.get_parent().remove_child(it)
			(sockets[StringName(it.get_meta(&"in_hand_at"))] as Node3D).add_child(it)
			it.transform = it.get_meta(&"in_hand")
			it.remove_meta(&"in_hand")
			it.remove_meta(&"in_hand_at")
			var shell := it.get_node_or_null(^"Scabbard")
			if shell != null and shell.has_meta(&"for_stow"):
				it.remove_child(shell)
				shell.queue_free()
			seat_board()


## The sculpture has come, or he is dressed anew: what hangs on him is laid against the body he has now (GearSeat).
func _seat_gear() -> void:
	ArmsWorn.reseat(self)
	var sh := held(&"weapon_l")
	if sh != null and sh.get_parent() != null and sh.get_parent().name in ["shield_back", "buckler_belt"]:
		sh.transform = _sling_place(sh, StringName(sh.get_parent().name))
		_seat_over_board()
	var q := (bones[&"hips"] as Node3D).get_node_or_null(^"Quiver") as Node3D
	if q != null:
		_seat_quiver(q)


func _seat_quiver(q: Node3D) -> void:
	var at := QUIVER_AT * S
	q.transform = GearSeat.against(self, &"hips", q, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(QUIVER_LEAN)), at), Vector3.LEFT, at, 0.0, 0.35, 0.0)


## What hangs at the belt hangs from it: as he bends, sits down or rides it stays plumb instead of standing off with the hips,
## and its end does not go into the ground he sits on, but lies back along it.
const HUNG: Array[StringName] = [&"arms_hip", &"stow_hip", &"arms_hip_r"]
const HUNG_OFF_GROUND := 0.07
const HILT_UP := 0.22                 # m a hilt stands over the place where its sword hangs
const OVER_CLOAK: Array[StringName] = [&"arms_back", &"stow_back", &"arms_back_l", &"shield_back"]      # (in the order they lie)


## The arm that hangs, swings or rides beside a sword at his hip goes round it: hilt, guard and scabbard are kept a hand's
## thickness from the forearm and the hand, by lifting the arm from the shoulder.
const HILT_ROOM := 0.09
const HILT_LIFT := 0.6
var hilt_tick := Vector2(0.05, 0.10)  # radians a tick at most: back to his side when he draws, and out of its way when it comes
var _hilt_lift := Vector2.ZERO        # radians, right and left


func _arm_off_hilt() -> void:
	for side: float in [-1.0, 1.0]:
		var want := 0.0
		var sfx := "_r" if side < 0.0 else "_l"
		var arm := bones[StringName("upper_arm" + sfx)] as Node3D
		for name: StringName in ([&"arms_hip_r"] if side < 0.0 else [&"stow_hip", &"arms_hip"]):
			var at := sockets.get(name) as Node3D
			if at == null or at.get_child_count() == 0:
				continue
			var sh := _body_space(arm).origin
			var el := _body_space(bones[StringName("lower_arm" + sfx)] as Node3D).origin
			var hand := _body_space(bones[StringName("hand" + sfx)] as Node3D)
			var limb: Array[Vector3] = [el, hand.origin, hand * Vector3(0.0, -0.15, 0.0)]
			var g := _body_space(at)
			for it: Node3D in at.get_children():
				var row := _hilt_of(it)
				var x := g * it.transform
				for k in range(0, row.size(), 2):
					var a := x * row[k]
					var b := x * row[k + 1]
					for i in 2:
						var near := Geometry3D.get_closest_points_between_segments(a, b, limb[i], limb[i + 1])
						var off := near[1] - near[0]
						var gap := off.length()
						if gap < HILT_ROOM:
							var short := HILT_ROOM - gap if off.x * side >= 0.0 else HILT_ROOM + gap
							want = maxf(want, short / maxf(sh.y - near[1].y, 0.2))
		var k := 0 if side < 0.0 else 1
		want = minf(want, HILT_LIFT)
		_hilt_lift[k] = move_toward(_hilt_lift[k], want, hilt_tick.x if want < _hilt_lift[k] else hilt_tick.y)
		if _hilt_lift[k] > 0.002:
			var front := _body.global_basis.z.normalized() if arm.is_inside_tree() else Vector3.BACK
			_set_gbasis(arm, Basis(front, side * _hilt_lift[k]) * _gbasis_of(arm))


## An arm that swings back stops short of what is slung there: elbow, forearm and hand keep before the board and the bow.
const ARM_ROUND := 0.07
var reaching := Vector2.ZERO          # right, left: how far a hand is on its way to what is there (RigActor._put_away)


func _arm_off_back() -> void:
	if not _pinned:
		return
	var on: Array[Node3D] = []
	for name in OVER_CLOAK:
		var at := sockets.get(name) as Node3D
		if at != null and at.get_child_count() > 0:
			on.append(at)
	var trunk := _body_space(bones[&"torso"] as Node3D)
	for sfx: String in ["_r", "_l"]:
		var arm := bones[StringName("upper_arm" + sfx)] as Node3D
		for pass_ in 2:
			var sh := _body_space(arm).origin
			var el := _body_space(bones[StringName("lower_arm" + sfx)] as Node3D).origin
			var hand := _body_space(bones[StringName("hand" + sfx)] as Node3D)
			var want := 0.0
			for p: Vector3 in [el, el.lerp(hand.origin, 0.5), hand.origin, hand * Vector3(0.0, -0.10, 0.0)]:
				var deep := 0.0
				for at in on:
					deep = maxf(deep, GearSeat.into(at, trunk.affine_inverse() * p, ARM_ROUND))
				if deep > 0.0:
					want = maxf(want, deep / maxf(sh.distance_to(p), 0.2))
			want *= 1.0 - (reaching.x if sfx == "_r" else reaching.y)
			if want < 0.004:
				break
			var right := _body.global_basis.x.normalized() if arm.is_inside_tree() else Vector3.RIGHT
			_set_gbasis(arm, Basis(right, -minf(want, 0.8)) * _gbasis_of(arm))


## The lines a hand must not go through, in the thing's own axes: from its pommel to its point, and across its outer side at
## a few heights of the hilt or of a haft's head.
func _hilt_of(it: Node3D) -> PackedVector3Array:
	if not it.has_meta(&"hilt_lines"):
		var box := ArmsWorn._box(it)
		var out := PackedVector3Array([Vector3(0.0, box.position.y, 0.0), Vector3(0.0, box.end.y, 0.0)])
		var base := it.get_node_or_null(^"Base") as Node3D
		var mi := it.get_node_or_null(^"Mesh") as MeshInstance3D
		if base != null and mi != null and it.name != &"Scabbard":
			var from := box.position.y if ArmsWorn.sheathed(it) else box.end.y - 0.24
			var to := base.position.y + 0.02 if ArmsWorn.sheathed(it) else box.end.y
			for i in 8:
				var y := lerpf(from, to, (i + 0.5) / 8.0)
				var cut := ArmsWorn.section(mi, y)
				if cut.size.y > 0.0:
					out.append_array([Vector3(cut.end.x - 0.01, y, cut.position.y), Vector3(cut.end.x - 0.01, y, cut.end.y)])
		it.set_meta(&"hilt_lines", out)
	return it.get_meta(&"hilt_lines")


## The lowest point of what hangs at `at`, in its axes.
func _foot_of(at: Node3D) -> Vector3:
	var foot := Vector3.ZERO
	for it: Node3D in at.get_children():
		if not it.has_meta(&"foot") or it.get_meta(&"foot_as") != it.transform:
			var low := Vector3.ZERO
			for m: MeshInstance3D in it.find_children("*", "MeshInstance3D", true, false):
				if m.mesh == null:
					continue
				var x := it.transform * GearSeat._within(it, m)
				for v: Vector3 in m.mesh.get_faces():
					var p := x * v
					if p.y < low.y:
						low = p
			it.set_meta(&"foot", low)
			it.set_meta(&"foot_as", it.transform)
		var f: Vector3 = it.get_meta(&"foot")
		if f.y < foot.y:
			foot = f
	return foot


## The arm is loose in the straps when nobody is near: the board hangs from it, its point nearly down, as far as they give.
const STRAPS_GIVE := deg_to_rad(29.0)


func slack(w: float) -> void:
	var on := sockets.get(&"shield_l") as Node3D
	if on != null and on.get_child_count() > 0:
		on.basis = VoxelGear.FOREARM_FRAME * Basis(Vector3.BACK, -STRAPS_GIVE * w)


const HUNG_UNDER := Vector2(5.0, 5.0)          # voxels to the side of his middle, and behind it
const HUNG_DOWN := 0.1            # rad behind the plumb line
const THIGH_MID := 0.24           # m down a grown man's thigh
func _swing_hung() -> void:
	_pinned = false
	for name in OVER_CLOAK:
		var on := sockets.get(name) as Node3D
		_pinned = _pinned or on != null and on.get_child_count() > 0
	var hips := bones[&"hips"] as Node3D
	var g := Transform3D()
	var known := false
	var cloaked := _sway.has(CLOAK_LOW)
	var front := _body_space(hips).basis.orthonormalized().inverse() * _body_space(bones[&"torso"] as Node3D).basis.z if cloaked else Vector3.BACK
	var twist := atan2(front.x, front.z)                              # his trunk to the left of his hips
	for name in HUNG:
		var at := sockets.get(name) as Node3D
		if at == null or at.get_child_count() == 0:
			continue
		if not known:
			g = _body.transform * _body_space(hips)
			known = true
		var foot := _foot_of(at)
		var long := Vector2(foot.y, foot.z).length()
		if long < 0.05:
			continue
		var pitch := atan2(-g.basis.z.y, g.basis.y.y)                 # how far the hips lean forward
		var back := atan2(-foot.z, -foot.y)
		var high := (g * (at.get_meta(&"seat", at.position) as Vector3)).y - HUNG_OFF_GROUND
		var side := -1.0 if name == &"arms_hip_r" else 1.0
		# Where he turns his back to it, on guard or in a throw, it comes round under his cloak: there it hangs down his leg.
		var falls := lerpf(back, minf(back, HUNG_DOWN), smoothstep(0.2, 0.8, -side * twist)) if cloaked else back
		var want := maxf(falls, acos(clampf(high / long, 0.0, 1.0)))
		var out := Vector3(side, 0.0, 0.0)
		var seat: Vector3 = at.get_meta(&"seat", at.position)
		var base := Transform3D(Basis(Vector3.RIGHT, clampf(want - back - pitch, -0.9, 1.4)), seat)
		if name == &"stow_hip" and _shares(&"arms_hip"):      # the sword is where its scabbard is
			at.transform = (sockets[&"arms_hip"] as Node3D).transform
			continue
		# Below the belt the thigh pushes it out, above it the ribs do (or leave it): it lies along both.
		var thigh := _thigh_out(&"upper_leg_r" if side < 0.0 else &"upper_leg_l", out)
		# (as high as a hilt is, before and behind: a trunk that turns comes out on one side of it; in the saddle it does not turn)
		var up := lerpf(HILT_UP, 0.15, smoothstep(0.08, 0.14, thigh))
		var ribs := _moved(&"torso", &"hips", seat + Vector3(0.0, up, 0.13)).dot(out)
		ribs = clampf(lerpf(maxf(ribs, _moved(&"torso", &"hips", seat + Vector3(0.0, up, -0.13)).dot(out)), ribs, smoothstep(0.08, 0.14, thigh)), -0.05, 0.10)
		var roll := (thigh - ribs) / (up + 0.33 * _cloak_size().y)
		var off := maxf(ribs + roll * up, 0.0) * clampf(1.0 - absf(want - back - pitch) / 0.8, 0.0, 1.0)
		at.transform = Transform3D(base.basis * Basis(Vector3.BACK, side * clampf(roll, -0.3, 0.6)), seat + out * off)
		if want > back:
			_off_ground(at, g)
	# What is long and on the back of a man who sits on the ground is pushed up by it.
	if not _pinned:
		return
	var t := _body.transform * _body_space(bones[&"torso"] as Node3D)
	var floor_y := HUNG_OFF_GROUND
	var rides := astride and not saddle_dead and not is_nan(back_y) and is_inside_tree()
	if rides:                                          # (in the saddle that is her back)
		floor_y = (back_y - global_position.y) / global_transform.basis.y.length() + (ON_HER.y if cloaked else ON_HER.x)
	var beneath := Vector2(-9.0, 0.0)
	for name in _back_order():
		var at := sockets.get(name) as Node3D
		if name == &"stow_back" and _shares(&"arms_back"):
			at.transform = (sockets[&"arms_back"] as Node3D).transform
			continue
		var turned := Basis(Vector3.UP, PI) if name == &"shield_back" else Basis.IDENTITY
		at.set_meta(&"turned", turned)
		var base := Transform3D(turned, at.get_meta(&"seat", at.position))
		var low := (t * (base * _foot_of(at))).y
		var up := clampf((floor_y - low) / maxf(t.basis.y.y, 0.5), 0.0, 0.6)
		var laid := Transform3D(turned, base.origin)
		if up > (0.0 if rides else SHORT) and (name == &"shield_back" or _is_bow(at)):           # he sits: a long board or a bow lies aslant behind him rather than over his head
			var most := (SLANT if name == &"shield_back" else BOW_SLANT) * smoothstep(SHORT, 0.3, up)
			if rides:
				most = (TURNED.x if name == &"shield_back" else TURNED.y) * smoothstep(0.0, TURNS_BY, up)
				most *= _gains(at, TURNED.x if name == &"shield_back" else TURNED.y)
			base = _aslant(at, base, most)
			laid = _aslant(at, laid, snappedf(most, 0.25))
			low = INF
			for p in _corners_of(at):
				low = minf(low, (t * (base * p)).y)
			up = clampf((floor_y - low) / maxf(t.basis.y.y, 0.5), 0.0, 0.6)
		laid.origin.y += snappedf(up, 0.05)
		base.origin.y += up
		var line := GearSeat.follow(self, at, &"torso", Vector3.FORWARD, base, laid, -0.05, beneath)
		at.transform = Transform3D(Basis(Vector3.RIGHT, -atan(line.y)) * base.basis, base.origin + Vector3.FORWARD * line.x)
		if up > 0.0 and rides:                                # (leant as he bears it, it is the shorter: down again onto her)
			low = INF
			for p in _corners_of(at):
				low = minf(low, (t * (at.transform * p)).y)
			at.position += (t.basis.inverse() * Vector3.UP).normalized() * clampf(floor_y - low, -up, 0.2)
		elif up > 0.0:
			_off_ground(at, t)
		if line.x + 0.3 * absf(line.y) > beneath.x + 0.3 * absf(beneath.y):
			beneath = line


const TURNED := Vector2(0.8, -0.5)   # radians: a board and a bow in the saddle
const ON_HER := Vector2(0.02, 0.04)   # m over her back; and with a cloak between
const TURNS_BY := 0.16                # m her back may push it up before it is turned as far as it goes: higher, its head stands off where his neck is
const SHORT := 0.08                   # m the ground may push a board up before it turns
const SLANT := 1.15                   # radians
const BOW_SLANT := -0.8               # (on over the way it leans already: the other way it stood up and beside him)


func _is_bow(at: Node3D) -> bool:
	return at.get_child_count() > 0 and String(at.get_child(0).get_meta(&"archetype", "")) == "recurve_bow"


## Whether what hangs at `at` is the shorter for being turned aslant (a heater and a kite stand on a point, a square board on its corner): 0..1.
func _gains(at: Node3D, by: float) -> float:
	var it := at.get_child(0) as Node3D
	var key := [it.transform, it.get_instance_id()]
	if it.get_meta(&"gains_as", []) != key:
		var was := Vector2(INF, -INF)
		var box := AABB()
		for p in _corners_of(at):
			box = AABB(p, Vector3.ZERO) if was.x == INF else box.expand(p)
			was = Vector2(minf(was.x, p.y), 0.0)
		var least := INF
		for p in _corners_of(at):
			least = minf(least, ((p - box.get_center()).rotated(Vector3.BACK, by)).y + box.get_center().y)
		it.set_meta(&"gains", clampf((least - was.x) / 0.05, 0.0, 1.0))
		it.set_meta(&"gains_as", key)
	return float(it.get_meta(&"gains"))


## `base` with what hangs at `at` turned about its own middle, flat to his back.
func _aslant(at: Node3D, base: Transform3D, by: float) -> Transform3D:
	var box := AABB()
	for p in _corners_of(at):
		box = AABB(p, Vector3.ZERO) if box == AABB() else box.expand(p)
	var mid := Transform3D(Basis.IDENTITY, box.get_center())
	return base * mid * Transform3D(Basis(Vector3.BACK, by), Vector3.ZERO) * mid.affine_inverse()


## Whether an empty scabbard hangs at `place` and the sword that is out of it is put back.
func _shares(place: StringName) -> bool:
	var at := sockets.get(place) as Node3D
	return at != null and at.get_children().any(func(n: Node) -> bool: return n.has_meta(&"seat_with") and not n.is_queued_for_deletion())


## Near the ground no part of what hangs at `at` is in it, guard and edge as well.
func _off_ground(at: Node3D, g: Transform3D) -> void:
	var under := INF
	for p in _corners_of(at):
		under = minf(under, (g * (at.transform * p)).y)
	at.position += (g.basis.inverse() * Vector3.UP).normalized() * clampf(0.012 - under, 0.0, 0.2)


## How far (m) a thigh's middle stands out `way` in the hips' space, more than at rest. (On a small rider the middle is higher: a grown
## man's is near his knee, and pushed a dagger 6 cm off him.)
func _thigh_out(bone: StringName, way: Vector3) -> float:
	var mid := Vector3(0.0, -THIGH_MID * _cloak_size().y, 0.0)
	return maxf((((bones[bone] as Node3D).transform * mid) - ((rest[bone] as Vector3) + mid)).dot(way), 0.0)


## What a point of `bone`, given in `of`'s space at rest, has moved there (the one is the other's parent).
var _between_rest := {}


func _moved(bone: StringName, of: StringName, p: Vector3) -> Vector3:
	var key := [bone, of]
	if not _between_rest.has(key):
		_between_rest[key] = _rest_in_body(bone).affine_inverse() * _rest_in_body(of)
	var now := _body_space(bones[of] as Node3D).affine_inverse() * _body_space(bones[bone] as Node3D)
	return now * ((_between_rest[key] as Transform3D) * p) - p


## The outermost points of what hangs at `at`, in its axes: enough to say how deep it is in the ground.
func _corners_of(at: Node3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	for it: Node3D in at.get_children():
		if not it.has_meta(&"corners") or it.get_meta(&"corners_as") != it.transform:
			var all := PackedVector3Array()
			for m: MeshInstance3D in it.find_children("*", "MeshInstance3D", true, false):
				if m.mesh != null:
					all.append_array(it.transform * GearSeat._within(it, m) * m.mesh.get_faces())
			var far := PackedVector3Array()
			for x in [-1, 0, 1]:
				for y in [-1, 0, 1]:
					for z in [-1, 0, 1]:
						if not all.is_empty() and (x != 0 or y != 0 or z != 0):
							var best := all[0]
							for v in all:
								if v.dot(Vector3(x, y, z)) > best.dot(Vector3(x, y, z)):
									best = v
							if not far.has(best):
								far.append(best)
			it.set_meta(&"corners", far)
			it.set_meta(&"corners_as", it.transform)
		out.append_array(it.get_meta(&"corners"))
	return out


func _stow_socket(beside: Node3D, name: StringName) -> Node3D:
	var n := sockets.get(name) as Node3D
	if n == null or not is_instance_valid(n):
		n = Node3D.new()
		n.name = String(name)
		beside.get_parent().add_child(n)
		sockets[name] = n
	n.position = beside.get_meta(&"seat", beside.position)
	n.set_meta(&"seat", n.position)
	return n


## The held shield's place for a stance: &"" carries it as built (forearm or fist), &"bow_draw" slings any shield,
## &"staff_channel" a strapped one.
func sling(stance: StringName) -> void:
	var sh := held(&"weapon_l")
	if sh == null or sh.get_meta(&"family", &"") != &"shield":
		_show_strap(stowed and _pinned)      # a long sword hangs by the same strap
		return
	var home: StringName = sh.get_meta(&"gear_mount", &"weapon_l")
	var to := home
	if stowed:
		to = &"shield_back"
	elif stance in [&"bow_draw", &"blade_2h", &"heavy_2h", &"polearm"] or (stance == &"staff_channel" and home == &"shield_l"):
		to = &"shield_back" if home == &"shield_l" else &"buckler_belt"
	if not sockets.has(to):
		to = home
	_show_strap(to == &"shield_back" or stowed and _pinned)
	var at := sockets[to] as Node3D
	if sh.get_parent() == at:
		return
	sh.get_parent().remove_child(sh)
	at.add_child(sh)
	TickSmooth.carries_anew(get_parent())
	sh.transform = Transform3D.IDENTITY if to == home else _sling_place(sh, to)
	_seat_over_board()
	ArmsWorn.reseat(self, [&"arms_hip"] as Array[StringName])      # (the scabbard hangs closer to his leg beside a tall board)


## What hangs under the board on his back has changed: it is laid anew, and what lies over it.
func seat_board() -> void:
	var sh := held(&"weapon_l")
	if sh != null and sh.get_parent() != null and sh.get_parent().name == &"shield_back":
		sh.transform = _sling_place(sh, &"shield_back")
		_seat_over_board()


func _seat_over_board() -> void:
	for pair: Array in [[&"arms_back", &"arms_back"], [&"stow_back", &"arms_back"], [&"arms_back_l", &"arms_back_l"]]:
		var at := sockets.get(pair[0]) as Node3D
		if at != null and is_instance_valid(at):
			for it in at.get_children():
				if ArmsWorn.lies_flat(it) and not it.is_queued_for_deletion():
					(it as Node3D).transform = ArmsWorn.seated(self, it as Node3D, pair[1])


## The things on his back in the order they lie, from his skin out: the board over what is long, a crossbow over the board.
func _back_order() -> Array[StringName]:
	var out: Array[StringName] = []
	var last: Array[StringName] = []
	for name in OVER_CLOAK:
		var at := sockets.get(name) as Node3D
		if at == null or not is_instance_valid(at) or at.get_child_count() == 0:
			continue
		(last if at.get_children().any(func(n: Node) -> bool: return ArmsWorn.lies_flat(n)) else out).append(name)
	out.append_array(last)
	return out


## In the sling socket's axes: the shield turned across by its SLING_TILT (on the back), its back against the socket
## (which is SLING_GAP off the body), its highest point at the socket (the back) or its middle there (the belt),
## centred across.
func _sling_place(sh: Node3D, to: StringName) -> Transform3D:
	var mi := sh.get_node_or_null("Mesh") as MeshInstance3D
	if mi == null or mi.mesh == null:
		return Transform3D.IDENTITY
	var back := to == &"shield_back"
	var b := Basis(Vector3.BACK, deg_to_rad(float(SLING_TILT.get(String(sh.get_meta(&"shield_kind", "")), 0.0)))) if back else Basis.IDENTITY
	# the real corners, not the turned box (that hung a canted kite a hand lower than it need be)
	var lo := Vector3.INF
	var hi := -Vector3.INF
	var pts := PackedVector3Array()
	for v: Vector3 in (mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
		var p := b * (mi.transform * v)
		pts.append(p)
		lo = lo.min(p)
		hi = hi.max(p)
	# On the back the board's rim lies against him: the grip and straps in its hollow give way (they stood it a hand off).
	if back:
		var mid := (lo + hi) * 0.5
		var half := (hi - lo) * 0.5
		var rim := INF
		for p: Vector3 in pts:
			if absf(p.x - mid.x) > half.x * 0.8 or absf(p.y - mid.y) > half.y * 0.8:
				rim = minf(rim, p.z)
		lo.z = rim if rim < INF else lo.z
	var rise := float(SLING_RISE.get(String(sh.get_meta(&"shield_kind", "")), 0.0)) * S if back else 0.0
	var y := rise - hi.y if back else -(lo.y + hi.y) * 0.5
	var lie := Transform3D(b, Vector3(-(lo.x + hi.x) * 0.5, y, -lo.z))
	# ... and that is against him as he is drawn and dressed (GearSeat), over whatever hangs there already.
	# (its place as it was made: the socket itself leans and turns with him from frame to frame, _swing_hung)
	var here := Transform3D(Basis(Vector3.UP, PI) if back else (sockets[to] as Node3D).basis, (sockets[to] as Node3D).get_meta(&"seat", (sockets[to] as Node3D).position))
	if back:
		return here.inverse() * GearSeat.against(self, &"torso", sh, here * lie, Vector3.FORWARD, here.origin, 0.0, 0.5, 0.5, -0.05, ArmsWorn.on_his_back(self))
	return here.inverse() * GearSeat.against(self, &"hips", sh, here * lie, Vector3.RIGHT, here.origin, 0.0, 0.35, 0.0)


func _show_strap(on: bool) -> void:
	var t := bones.get(&"torso") as Node3D
	if t == null:
		return
	var s := t.get_node_or_null("SlingStrap") as Node3D
	# Laid on the body as it is drawn: made the first time it shows, and again when the sculpted figure has come in or is
	# dressed anew.
	if on and (s == null or int(s.get_meta(&"on", 0)) != (figure.get_instance_id() if figure != null else 0)):
		if s != null:
			t.remove_child(s)
			s.queue_free()
		s = _make_strap()
		t.add_child(s)
	if _strap_job != null and s != null:
		if _strap_job.task < 0:
			FigureModel.start(_strap_job)          # (no room: asked again next frame)
		elif FigureModel.finished(_strap_job):
			_band_on(s as MeshInstance3D, _strap_job.band)
			_strap_job = null
	if s != null:
		s.visible = on
		if on and meshes.has(&"torso"):                 # what does not see the trunk does not see its strap (his own eyes)
			(s as MeshInstance3D).layers = (meshes[&"torso"] as MeshInstance3D).layers


## A bone's transform in the body's frame with every joint at rest (the bind pose).
func _rest_in_body(b: StringName) -> Transform3D:
	var par: StringName = RigParts.PARENT[b]
	var pb: Basis = bind.get(par, Basis.IDENTITY)
	var local := Transform3D(pb * (_bind_inv.get(b, Basis.IDENTITY) as Basis), rest[b])
	return local if par == &"" else _rest_in_body(par) * local


## What was a bone's front (+Z of the body) when it was bound, in the bone's own axes.
func bind_front(b: StringName) -> Vector3:
	if not _bind_fronts.has(b):
		_bind_fronts[b] = _rest_in_body(b).basis.orthonormalized().inverse() * Vector3.BACK
	return _bind_fronts[b]


var _bind_fronts := {}


## The walk's legs (lane prod-motion): each ankle is put where the gait has that foot (RigAnimator._step_legs) and the leg
## is bent to it from wherever the pose, the posture and the load have left the hips, so a foot that stands on the ground
## stays on its spot whatever the body above it does, for every length of leg. `how` = (weight, way of travel x, z).
const TOE_OUT := 0.12             # rad the feet point outward
const NARROW := 0.72              # a walker sets the feet nearer the middle line than he stands
var _leg_geo := {}


func walk_legs(how: Vector3, right: Vector3, left: Vector3) -> void:
	if _fb != null:
		_fb.call(&"walk_legs", how, right, left)
		return
	if _leg_geo.is_empty():
		for sd: String in ["_r", "_l"]:
			_leg_geo[sd] = [_rest_in_body(StringName("foot" + sd)).origin, (rest[StringName("lower_leg" + sd)] as Vector3).length(),
				(rest[StringName("foot" + sd)] as Vector3).length()]
	var hips := (bones[&"hips"] as Node3D).transform
	var hinv := hips.basis.inverse()
	for sd: String in ["_r", "_l"]:
		var st := right if sd == "_r" else left
		var geo: Array = _leg_geo[sd]
		var at0: Vector3 = geo[0]
		var up_l := float(geo[1])
		var lo_l := float(geo[2])
		var up_n := bones[StringName("upper_leg" + sd)] as Node3D
		var lo_n := bones[StringName("lower_leg" + sd)] as Node3D
		var ft_n := bones[StringName("foot" + sd)] as Node3D
		var hip := hips * (rest[StringName("upper_leg" + sd)] as Vector3)
		var ankle := Vector3(at0.x * lerpf(1.0, NARROW, absf(how.z)) + st.x * how.y, at0.y + st.y, at0.z + st.x * how.z)
		var most := (up_l + lo_l) * 0.997
		var flat := Vector2(ankle.x - hip.x, ankle.z - hip.z)
		if flat.length() > most * 0.94:
			flat = flat.limit_length(most * 0.94)
			ankle.x = hip.x + flat.x
			ankle.z = hip.z + flat.y
		# A leg too short for it comes up onto the toe (behind) or the heel (before); the foot keeps its spot.
		ankle.y = maxf(ankle.y, hip.y - sqrt(most * most - flat.length_squared()))
		var to := ankle - hip
		var d := maxf(to.length(), 0.05)
		var n := to / d
		var out := (1.0 if sd == "_l" else -1.0) * TOE_OUT
		var fwd := Vector3(sin(out), 0.0, cos(out))
		var pole := (fwd - n * fwd.dot(n)).normalized()
		var ca := clampf((up_l * up_l + d * d - lo_l * lo_l) / (2.0 * up_l * d), -1.0, 1.0)
		var knee := hip + (n * ca + pole * sqrt(1.0 - ca * ca)) * up_l
		var ux := pole.cross(n)
		var uy := (hip - knee).normalized()
		var g_up := Basis(ux, uy, ux.cross(uy))
		var ly := (knee - ankle).normalized()
		var g_lo := Basis(ux, ly, ux.cross(ly))
		var g_ft := Basis(Vector3.UP, out) * Basis(Vector3.RIGHT, deg_to_rad(st.z) * how.z)
		if how.x > 0.999:
			up_n.basis = hinv * g_up
			lo_n.basis = g_up.inverse() * g_lo
			ft_n.basis = g_lo.inverse() * g_ft
		else:
			up_n.basis = up_n.basis.orthonormalized().slerp((hinv * g_up).orthonormalized(), how.x)
			lo_n.basis = lo_n.basis.orthonormalized().slerp((g_up.inverse() * g_lo).orthonormalized(), how.x)
			ft_n.basis = ft_n.basis.orthonormalized().slerp((g_lo.inverse() * g_ft).orthonormalized(), how.x)


## Feet on the ground (combat-anim, the owner's 12-17 direction: soles on flat ground on every tick of every stance
## and blow). The poses bend the knees by rule of thumb and lower the hips by their own numbers, so a deep guard or
## a lunge left the soles in the floor or above it. This bends each leg (two bones, the knee kept on the side the
## pose bent it) so that the ankle stands at its rest height where the pose put it over the ground, and lays the
## foot flat, keeping the way it points. `w` 0..1: how much (the animator gives 0 for a foot meant to be in the
## air: walking, jumping, rolling, kicking, riding, sitting, falling dead).
## `step` (metres, the body's frame): a blow's step: x the front (left) foot forward of its place, y that foot off the
## ground on the way, z the back foot drawn up after it.
func plant_feet(w: float, feet := Vector3.ZERO, max_sink := 0.08, step := Vector3.ZERO) -> void:
	if _fb != null:
		_fb.call(&"plant_feet", w, feet, max_sink, step)
		return
	var g := _body.global_transform.affine_inverse() if is_inside_tree() else Transform3D.IDENTITY
	# Where each sole goes: under where the pose put the ankle, or, when the pose gives a stance (`feet`, voxels: x half
	# the spread added outward on each side, y the split, the left (front) foot forward and the right back by half each,
	# z degrees the back foot turns out), there, in the body's own frame: a fighter's feet stay put while the hips turn.
	var targets := {}
	var yaws := {}
	for sd: String in ["_r", "_l"]:
		var rest_ft := _rest_in_body(StringName("foot" + sd))
		var ankle := g * _global_of(bones[StringName("foot" + sd)] as Node3D)
		var t := Vector3(ankle.x, rest_ft.origin.y, ankle.z)
		if feet != Vector3.ZERO:
			var out := signf(rest_ft.origin.x) if absf(rest_ft.origin.x) > 1e-4 else (1.0 if sd == "_l" else -1.0)
			var front := 1.0 if sd == "_l" else -1.0
			t = Vector3(rest_ft.origin.x + out * feet.x * S, rest_ft.origin.y, rest_ft.origin.z + front * feet.y * 0.5 * S)
			yaws[sd] = deg_to_rad(-feet.z) if sd == "_r" else deg_to_rad(feet.z * 0.25)
		targets[sd] = ankle.lerp(t, w)
	# A foot the straight leg cannot bring down to its place lowers the hips until it can, but never more than
	# `max_sink` (the lead, 12-17: a light blow sinks a little, only a heavy two-handed blow or a spear's lunge deep);
	# past that the foot steps in toward the hips instead, and a back foot far behind comes up onto its toes.
	var drop := 0.0
	var legs := {}
	for sd: String in ["_r", "_l"]:
		var hip0 := g * _global_of(bones[StringName("upper_leg" + sd)] as Node3D)
		var knee0 := g * _global_of(bones[StringName("lower_leg" + sd)] as Node3D)
		var ank0 := g * _global_of(bones[StringName("foot" + sd)] as Node3D)
		var leg := (hip0.distance_to(knee0) + knee0.distance_to(ank0)) * 0.995
		legs[sd] = [hip0, leg]
		var t: Vector3 = targets[sd]
		var horiz := Vector2(t.x - hip0.x, t.z - hip0.z).length()
		if horiz < leg:
			drop = maxf(drop, (hip0.y - t.y) - sqrt(leg * leg - horiz * horiz))
	drop = minf(drop, max_sink)
	# A blow's step moves the feet only after the sink is settled: the step never lowers the body (a blade's height at
	# contact is the keys'), and a foot that cannot reach its stepped place steps as far as the leg allows.
	if step != Vector3.ZERO:
		targets["_l"] = (targets["_l"] as Vector3) + Vector3(0.0, step.y, step.x) * w
		targets["_r"] = (targets["_r"] as Vector3) + Vector3(0.0, 0.0, step.z) * w
	var heel := {}
	for sd: String in ["_r", "_l"]:
		var hip0: Vector3 = legs[sd][0]
		var leg: float = legs[sd][1]
		var t: Vector3 = targets[sd]
		var v := hip0.y - drop * w - t.y
		var h := Vector2(t.x - hip0.x, t.z - hip0.z)
		var room := sqrt(maxf(leg * leg - v * v, 0.0)) * 0.98
		if h.length() > room and h.length() > 1e-5:
			h = h * (room / h.length())
			t = Vector3(hip0.x + h.x, t.y, hip0.z + h.y)
		# The back foot far behind the hips rises onto its toes (heel up), the ankle lifted by the toes' lever.
		var k := clampf((h.length() / maxf(leg, 1e-4) - 0.45) / 0.3, 0.0, 1.0) if sd == "_r" and h.y < 0.0 and feet != Vector3.ZERO else 0.0
		if k > 0.0:
			heel[sd] = deg_to_rad(32.0) * k
			t.y += sin(float(heel[sd])) * 2.2 * S
		targets[sd] = t
	if drop > 0.0:
		(bones[&"hips"] as Node3D).position.y -= drop * w
	for sd: String in ["_r", "_l"]:
		var up_n := bones[StringName("upper_leg" + sd)] as Node3D
		var lo_n := bones[StringName("lower_leg" + sd)] as Node3D
		var ft_n := bones[StringName("foot" + sd)] as Node3D
		var rest_ft := _rest_in_body(StringName("foot" + sd))
		var rest_fwd := rest_ft.basis.orthonormalized()
		var hip := g * _global_of(up_n)
		var knee := g * _global_of(lo_n)
		var ankle := g * _global_of(ft_n)
		var target: Vector3 = targets[sd]
		var l1 := hip.distance_to(knee)
		var l2 := knee.distance_to(ankle)
		var to := target - hip
		var d := clampf(to.length(), absf(l1 - l2) + 0.001, l1 + l2 - 0.0005)
		var dir := to.normalized()
		# The foot's heading: the stance's, or where the pose pointed it.
		var fb := (g.basis * _gbasis_of(ft_n)).orthonormalized()
		var cur := fb * (rest_fwd.inverse() * Vector3(0, 0, 1))
		var yaw := atan2(cur.x, cur.z) if Vector2(cur.x, cur.z).length() > 0.05 else 0.0
		if yaws.has(sd):
			yaw = lerp_angle(yaw, float(yaws[sd]), w)
		# The knee goes over the toes, as a real knee does.
		var toes := Vector3(sin(yaw), 0.0, cos(yaw))
		var bend := toes - dir * toes.dot(dir)
		if bend.length_squared() < 1e-6:
			bend = (knee - hip) - dir * (knee - hip).dot(dir)
		bend = bend.normalized()
		var a := acos(clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0))
		var knee_new := hip + (dir * cos(a) + bend * sin(a)) * l1
		var ankle_new := hip + dir * d
		_turn_bone(up_n, g, knee - hip, knee_new - hip)
		var knee_now := g * _global_of(lo_n)
		_turn_bone(lo_n, g, (g * _global_of(ft_n)) - knee_now, ankle_new - knee_now)
		# Flat, turned only about the vertical.
		fb = (g.basis * _gbasis_of(ft_n)).orthonormalized()
		var flat := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, float(heel.get(sd, 0.0)) * w) * rest_fwd
		_set_gbasis(ft_n, g.basis.inverse() * (fb.slerp(flat, w) if fb.is_conformal() else flat))


func _global_of(n: Node3D) -> Vector3:
	return n.global_position if n.is_inside_tree() else _body_space(n).origin


func _gbasis_of(n: Node3D) -> Basis:
	return n.global_basis if n.is_inside_tree() else _body_space(n).basis


func _set_gbasis(n: Node3D, b: Basis) -> void:
	if n.is_inside_tree():
		var sc := n.global_basis.get_scale()
		n.global_basis = b.orthonormalized().scaled_local(sc)
	else:
		var par := n.get_parent() as Node3D
		n.basis = _body_space(par).basis.inverse() * b if par != _body else b


func _body_space(n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur := n
	while cur != null and cur != _body:
		t = cur.transform * t
		cur = cur.get_parent() as Node3D
	return t


## Turns a bone (about its own origin, in the body's frame) so that `from` (body frame) comes to lie along `to`.
func _turn_bone(n: Node3D, g: Transform3D, from: Vector3, to: Vector3) -> void:
	if from.length_squared() < 1e-10 or to.length_squared() < 1e-10:
		return
	var f := from.normalized()
	var t := to.normalized()
	var ax := f.cross(t)
	if ax.length_squared() < 1e-12:
		return
	var rot := Basis(ax.normalized(), f.signed_angle_to(t, ax.normalized()))
	var cur := (g.basis * _gbasis_of(n))
	_set_gbasis(n, g.basis.inverse() * (rot * cur))


## Hands that must meet the gear they hold (the pose asks, the held items decide; see set_pose).
func _gear_ik(g: Vector3) -> void:
	if not is_inside_tree():
		return
	var torso: Node3D = bones[&"torso"]
	var carried := held(&"weapon_r")
	if carried != null and carried.get_parent() == sockets.get(&"weapon_r", null):
		# The hand takes the haft where the butt stands on the ground, whatever its height (PLANT_FULL = wholly so).
		var slide := 0.0
		if g.z > 0.001 and carried.has_meta(&"butt_m"):
			var sock := (carried.get_parent() as Node3D).global_transform
			var up := sock.basis.y.normalized().dot(global_transform.basis.y.normalized())
			if up > 0.5:
				var hand_h := (global_transform.affine_inverse() * sock.origin).y
				slide = clampf(float(carried.get_meta(&"butt_m")) - hand_h / up, -0.4, 0.4) * minf(g.z / PLANT_FULL, 1.0)
		carried.position = Vector3(0.0, slide + haft_out, 0.0)
	var bow := bow_in_hand()
	if bow != null and not is_equal_approx(float(bow.get(&"draw_amount")), g.y):
		bow.call(&"set_draw_amount", g.y)
	if _aim.z > 0.001:
		RigAim.turn(self, _aim, bow if bow != null else carried)
	if g.x > 0.001:
		var main := held(&"weapon_r")
		if main != null and main.has_meta(&"in_hand"):
			main = null
		var grip := main.get_node_or_null("GripL") as Node3D if main != null else null
		if grip != null:
			# The forward hand slides along the haft toward the rear hand until it can reach (never closer
			# than GRIP_MIN): hands move on a haft, and these arms are short. The marker moves with it, so
			# anything else that reads "GripL" sees where the hand really is.
			var sh: Vector3 = (bones[&"upper_arm_l"] as Node3D).get_parent().global_transform * (rest[&"upper_arm_l"] as Vector3)
			var y_full := float(main.get_meta(&"grip_l_y", grip.position.y))
			var y := lerpf(y_full, minf(GRIP_MIN * S, y_full), slide_l)
			var limit := (GRIP_REACH * S) * global_transform.basis.get_scale().y
			while y > GRIP_MIN * S and sh.distance_to(main.global_transform * Vector3(0, y, 0)) > limit:
				y -= 0.5 * S
			grip.position = Vector3(0, maxf(y, minf(GRIP_MIN * S, y_full)), 0)
			var target := grip.global_position
			var pole := torso.global_transform * _grip_pole
			if g.x < 0.999:
				# Partly on the haft (combat-anim: a hand letting go or taking it again, a stance blend): the fist
				# goes part of the way from where the pose put it to the grip, the elbow likewise, so the hand
				# travels instead of jumping on and off.
				var hand_l := bones[&"hand_l"] as Node3D
				var elbow := (bones[&"lower_arm_l"] as Node3D).global_position
				var fk_fist := hand_l.global_position + (hand_l.global_position - elbow).normalized() * FIST_DROP * S
				target = fk_fist.lerp(target, g.x)
				pole = elbow.lerp(pole, g.x)
			# A hand that lies on the haft reaches less far than a straight one: slide it on until it is really there.
			var least := minf(GRIP_MIN * S, y_full)
			while _take(&"_l", target, main.global_transform.basis.y, pole, g.x, Vector3(0.0, -FIST_DROP * S, 0.0), true) > 0.003 \
					and g.x > 0.999 and grip.position.y > least + 0.001:
				grip.position.y = maxf(grip.position.y - 0.4 * S, least)
				target = grip.global_position
	if _aim.z > 0.01 and bow == null:
		var stock := held(&"weapon_r")
		var fore := stock.get_node_or_null(^"Fore") as Node3D if stock != null and not stock.has_meta(&"in_hand") else null
		if fore != null:                                  # the shouldered crossbow lies in his other hand, the elbow under it
			var groove := (stock.get_node(^"Base") as Node3D).global_position
			var up_to := groove + (fore.global_position - groove).project(RigAim.tiller(stock)) - fore.global_position
			var at_fore := fore.global_position + up_to * 0.3       # (the middle of the wood)
			_take(&"_l", at_fore, RigAim.tiller(stock), at_fore + (Vector3.DOWN * 0.4 - torso.global_basis.z.normalized() * 0.1), _aim.z,
				Vector3(0.0, -FIST_DROP * S, 0.0), true)
	if bow != null:
		var nock := bow.get_node_or_null("StringNock") as Node3D
		if nock != null and g.y > 0.02:
			var at := nock.global_position
			var line := (bow.global_transform * Vector3(VoxelGear.BowRig.ARROW_SIDE, nock.position.y, 0.0) - at).normalized()
			_string_line = (line - Vector3.UP * STRING_RISE).normalized()
			_string_w = g.y
			_string_at = at
			_take(&"_r", at, bow.global_transform.basis.y, at - _string_line * 0.45, 1.0,
				HandMesh.string_at(true, float((desc.get("physique", {}) as Dictionary).get("hand", RigPhysique.HAND)) / RigPhysique.HAND), false)
			_string_line = Vector3.ZERO


## Puts a hand ON something long: `at` (world) comes to the point `hook` of the hand, the thing's direction `axis` lies
## across the palm with the thumb toward its head, and round it the hand turns the way that bends the wrist least. The
## arm then reaches for that wrist. `w` = how far the hand has left the way the pose held it. `slant`: lies as a
## handle does (VoxelGear.GRIP_SLANT); a bowstring lies straight across the fingers. Returns by how much (m) the arm was
## too short.
func _take(side: StringName, at: Vector3, axis: Vector3, pole: Vector3, w: float, hook: Vector3, slant: bool) -> float:
	var hand: Node3D = bones[StringName("hand" + side)]
	var lo: Node3D = bones[StringName("lower_arm" + side)]
	var size := global_transform.basis.get_scale().y
	var was := hand.global_transform.basis.orthonormalized()
	axis = axis.normalized()
	var turned := was
	for i in 3:
		var back := (lo.global_position - at).normalized()
		var y := back - axis * back.dot(axis)
		y = y.normalized() if y.length_squared() > 0.001 else (was.y - axis * was.y.dot(axis)).normalized()
		turned = Basis(y.cross(axis), y, axis)
		if slant:
			turned = turned * RigPoseKit.UNSLANT
		if w < 0.999:
			turned = was.slerp(turned, w)
		reach(side, at - turned * hook * size, pole, 0.0, 1.4 * S)
	hand.global_basis = turned.scaled(Vector3.ONE * size) * (_bind_inv.get(StringName("hand" + side), Basis.IDENTITY) as Basis)
	return hand.global_position.distance_to(at - turned * hook * size)


## The bow in his hands, never the one on his back: a crossbow held to the shoulder was laid along the longbow slung behind
## him, 55 degrees past the mark, and what is cast and thrown went the same way.
static var any_bow := false               # (a planted fault: test_bow_on_his_back)
func bow_in_hand() -> Node3D:
	if any_bow:
		return _held_with(&"set_draw_amount")
	for slot: StringName in [&"weapon_r", &"weapon_l"]:
		var it := held(slot)
		if it != null and not it.has_meta(&"in_hand") and it.has_method(&"set_draw_amount"):
			return it
	return null


## Anything on him that has the method, in his hands or hung on him.
func _held_with(method: StringName) -> Node3D:
	for sname: StringName in sockets:
		for c in (sockets[sname] as Node3D).get_children():
			if c.has_method(method) and not c.is_queued_for_deletion():
				return c as Node3D
	return null


## Puts a part's mesh on given render layers (e.g. hide the player's own head from the 1st-person camera).
func set_part_layers(parts: Array, layers: int) -> void:
	_layers_due = []
	var changed := false
	for b: StringName in parts:
		if meshes.has(b) and (meshes[b] as MeshInstance3D).layers != layers:
			(meshes[b] as MeshInstance3D).layers = layers
			changed = true
	if changed:
		_rebake()


## The same for parts that come into sight close before the lens: they change only when the meshes cut for these layers are
## made in full (in the background), so the coarse ones are never seen there. True when they are; ask again until then.
var _layers_due: Array = []           # [parts, layers] whose meshes are being made


func show_part_layers(parts: Array, layers: int, only_make := false) -> bool:
	if figure == null:
		if not only_make:
			set_part_layers(parts, layers)
		return true
	var groups := _layer_groups(parts, layers)
	for l: int in groups:
		if not figure.full.has(FigureModel.key(groups[l])):
			_layers_due = [parts, layers]
			return false
	if not only_make:
		set_part_layers(parts, layers)
	return true


## Dither-fades the whole figure and what it holds (0 solid .. 1 gone; no extra draw, shadows unchanged).
## `asker` keys the request (a player slot), so two cameras never undo each other: the rig shows the
## largest amount asked.
func set_fade(amount: float, asker: int = 0) -> void:
	amount = clampf(amount, 0.0, 1.0)
	if amount <= 0.001:
		_fade_asks.erase(asker)
	else:
		_fade_asks[asker] = amount
	var top := 0.0
	for a: float in _fade_asks.values():
		top = maxf(top, a)
	if is_equal_approx(top, fade):
		return
	fade = top
	for sk in skins:
		if is_instance_valid(sk):
			sk.set_instance_shader_parameter(&"fade", fade)
	for sname: StringName in sockets:
		_fade_tree(sockets[sname] as Node, fade)


## What this person's deeds have left on his skin (BodyMarks): on this body alone, and only when it changes.
func set_marks(to: Vector4) -> void:
	if to == marks:
		return
	marks = to
	for sk in skins:
		if is_instance_valid(sk):
			sk.set_instance_shader_parameter(&"body_marks", marks)


## How far the blood has gone out of the skin (0 hale .. 1; cloud WE: the sick). No extra draw.
var pallor := 0.0


func set_pallor(amount: float) -> void:
	amount = clampf(amount, 0.0, 1.0)
	if is_equal_approx(amount, pallor):
		return
	pallor = amount
	for sk in skins:
		if is_instance_valid(sk):
			sk.set_instance_shader_parameter(&"pallor", pallor)


static func _fade_tree(n: Node, amount: float) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).set_instance_shader_parameter(&"fade", amount)
	for c in n.get_children():
		_fade_tree(c, amount)


## Attaches a held item (a Node3D, e.g. a weapon) to a socket, replacing what was there.
## A hand slot (&"weapon_r" = main hand, &"weapon_l" = off hand) holds one item, but the item says where it
## is carried: gear built by VoxelGear has meta `gear_mount` (a bow goes to the left fist whichever hand slot
## it was given to; a strapped shield goes to the forearm mount &"shield_l") and is built in item space, which the
## socket's frame turns into the hand (VoxelGear.GRIP_FRAME). Anything else (a tool, a book, a lantern) is modelled
## in the hand bone's axes and is stood back into them here.
func hold(socket: StringName, item: Node3D) -> void:
	_hands_due = true
	for c in _slot_items(socket):
		c.get_parent().remove_child(c)
		c.queue_free()
	if socket == &"weapon_r":
		_spear = item if item != null and item.has_meta(&"stands") else null
	if item:
		var mount: StringName = item.get_meta(&"gear_mount", socket)
		if not sockets.has(mount):
			mount = socket
		item.set_meta(&"held_slot", socket)
		if not item.has_meta(&"gear_voxel"):
			item.transform = Transform3D((sockets[mount] as Node3D).basis.inverse(), Vector3.ZERO) * item.transform
		(sockets[mount] as Node3D).add_child(item)
		if fade > 0.0:
			_fade_tree(item, fade)
	_hang_quiver()
	_worn_step()


## A bow comes with its quiver at the right hip, where the string hand goes for the next shaft
## (RigStances.BOW_NOCK); it goes when the bow does.
func _hang_quiver() -> void:
	var hips := bones.get(&"hips") as Node3D
	if hips == null:
		return
	var bow := bow_in_hand()
	if bow == null:
		bow = _held_with(&"set_draw_amount")          # (one on his back has its shafts at his hip too)
	var have := hips.get_node_or_null("Quiver") as Node3D
	var tier := String(bow.get_meta(&"material_tier", "steel")) if bow != null else ""
	if have != null and String(have.get_meta(&"material_tier", "")) == tier:
		return
	if have != null:
		hips.remove_child(have)
		have.queue_free()
	if bow == null:
		return
	var q := VoxelGear.build_quiver(tier)
	q.set_meta(&"material_tier", tier)
	hips.add_child(q)
	_seat_quiver(q)                    # mouth up and forward, foot trailing behind the leg
	if fade > 0.0:
		_fade_tree(q, fade)


func held(socket: StringName) -> Node3D:
	var items := _slot_items(socket)
	return items[0] if not items.is_empty() else null


func _slot_items(slot: StringName) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for sname: StringName in sockets:
		for c in (sockets[sname] as Node3D).get_children():
			if c is Node3D and not c.is_queued_for_deletion() and c.get_meta(&"held_slot", sname) == slot:
				out.append(c as Node3D)
	return out


## The eye point in world space.
func eye_global() -> Vector3:
	return (bones[&"head"] as Node3D).global_transform * eye_local


## Two-bone IK: turns upper and lower arm on one side so the fist (the hand's grip point, `fist` below the
## wrist) reaches `target` (world), elbow bending toward `pole` (world); the hand straightens along the
## forearm. Barony-proportioned arms are short (shoulder to fist 6 voxels), so the shoulder may slide up to
## `protract` metres toward the target first, the way a shoulder rolls forward on a two-handed grip.
## When the pose just set carried &"gear_ik" the hands already hold what the stance says they hold (or are
## deliberately free, like a caster's left hand): a reach asked from outside is then ignored.
func reach(side: StringName, target: Vector3, pole: Vector3, fist := 2.0 * S, protract := 3.0 * S) -> void:
	if _hands_posed and not _in_gear_ik:
		return
	var up: Node3D = bones[StringName("upper_arm" + side)]
	var lo: Node3D = bones[StringName("lower_arm" + side)]
	var hand: Node3D = bones[StringName("hand" + side)]
	var l1: float = (rest[StringName("lower_arm" + side)] as Vector3).length()
	var l2: float = (rest[StringName("hand" + side)] as Vector3).length() + fist
	var parent := (up.get_parent() as Node3D).global_transform
	up.position = rest[StringName("upper_arm" + side)]
	var sh := parent * up.position
	if _string_line != Vector3.ZERO:
		# (behind the nock on the arrow's own line, a forearm from the wrist; the wrist itself lies a little beside the string)
		var wrist := _string_at - target
		var on := wrist.dot(_string_line)
		var elbow_at := _string_at - _string_line * (on + sqrt(maxf(0.0, on * on - wrist.length_squared() + l2 * l2)))
		# (the shoulder before the elbow, never behind it)
		var flat := Vector3(_string_line.x, 0.0, _string_line.z).normalized()
		var to_sh := (sh - elbow_at).normalized()
		to_sh = (to_sh + flat * maxf(0.0, STRING_FORE - to_sh.dot(flat))).normalized()
		var slide := (elbow_at + to_sh * l1 - sh).limit_length(STRING_BLADE * S) * _string_w
		up.position += parent.basis.inverse() * slide
		sh += slide
	var excess := sh.distance_to(target) - (l1 + l2) * 0.98
	if excess > 0.0:
		var shift := (target - sh).normalized() * minf(excess, protract)
		up.position += parent.basis.inverse() * shift
		sh += shift
	var to := target - sh
	var d := clampf(to.length(), absf(l1 - l2) + 0.001, l1 + l2 - 0.001)
	var a := acos(clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0))
	var dir := to.normalized()
	var side_axis := dir.cross(pole - sh).normalized()
	if side_axis.length_squared() < 0.5:
		side_axis = parent.basis.x.normalized()
	var upper_dir := dir.rotated(side_axis, a)
	var elbow := sh + upper_dir * l1
	var lower_dir := (sh + dir * d - elbow).normalized()
	# A bone hangs along its local -Y; build a world basis whose -Y is the wanted direction.
	up.global_basis = _hang_basis(upper_dir, side_axis) * (_bind_inv.get(StringName("upper_arm" + side), Basis.IDENTITY) as Basis)
	lo.global_basis = _hang_basis(lower_dir, side_axis) * (_bind_inv.get(StringName("lower_arm" + side), Basis.IDENTITY) as Basis)
	hand.position = rest[StringName("hand" + side)]
	var lb: Basis = bind.get(StringName("lower_arm" + side), Basis.IDENTITY)
	hand.basis = lb * (_bind_inv.get(StringName("hand" + side), Basis.IDENTITY) as Basis)



## A hand that was turned about what it holds (RigActor._edge_roll) has its wrist somewhere else, and the arm goes there with
## it: before, the hand stood up to 7 cm off the forearm's end. The hand and all it holds stay; elbow and shoulder give by the
## least turn, and the shoulder comes along where the arm is too short. Two things bodies cannot do are kept out: a shoulder
## goes no further than SHOULDER_GIVES from its place (there the hand comes back by the rest), and where the wrist would bend
## past WRIST_GIVES the elbow swings round, only as far as it must.
const SHOULDER_GIVES := 0.095      # m
const WRIST_GIVES := 74.0          # degrees
const ELBOW_SWINGS := 1.3          # radians


func arm_after_hand(side: StringName) -> void:
	var up: Node3D = bones[StringName("upper_arm" + side)]
	var lo: Node3D = bones[StringName("lower_arm" + side)]
	var hand: Node3D = bones[StringName("hand" + side)]
	var at := hand.global_transform
	var wrist := lo.global_transform * (rest[StringName("hand" + side)] as Vector3)
	if wrist.distance_to(at.origin) < 0.0005:
		return
	var sh := up.global_position
	var elbow := lo.global_position
	var l1 := sh.distance_to(elbow)
	var l2 := elbow.distance_to(wrist)
	var d := sh.distance_to(at.origin)
	var most := (l1 + l2) * 0.999
	if d > most:
		var home: Vector3 = rest[StringName("upper_arm" + side)]
		var gone := up.position - home
		up.global_position = sh + (at.origin - sh) * (1.0 - most / d)
		up.position = home + (up.position - home).limit_length(maxf(gone.length(), SHOULDER_GIVES))
		sh = up.global_position
		d = minf(sh.distance_to(at.origin), most)
	d = maxf(d, absf(l1 - l2) + 0.001)
	var dir := (at.origin - sh).normalized()
	var out := (elbow - sh) - dir * (elbow - sh).dot(dir)
	if out.length_squared() < 1e-8:
		out = up.global_basis.z - dir * up.global_basis.z.dot(dir)
	var along := (l1 * l1 + d * d - l2 * l2) / (2.0 * d)
	var wide := sqrt(maxf(l1 * l1 - along * along, 0.0))
	var end := sh + dir * d
	out = out.normalized()
	# the elbow comes no nearer to the trunk than it was
	var spine := (bones[&"torso"] as Node3D).global_transform
	var near := _off_axis(spine, elbow) - _off_axis(spine, sh + dir * along + out * wide)
	if near > 0.0 and wide > 0.01:
		var side_way := dir.cross(out)
		var turn := signf(_off_axis(spine, sh + dir * along + out.rotated(dir, 0.05) * wide) - _off_axis(spine, sh + dir * along + out.rotated(dir, -0.05) * wide))
		out = (out + side_way * (turn * minf(near * 1.5 / wide, 0.6))).normalized()
	# the cosine of the wrist's bend with the elbow swung round by x is a + b cos(x) + c sin(x)
	var hand_way := -at.basis.y.normalized()
	var a := hand_way.dot(dir) * (d - along) / l2
	var b := -hand_way.dot(out) * wide / l2
	var c := -hand_way.dot(dir.cross(out)) * wide / l2
	var least := cos(deg_to_rad(WRIST_GIVES))
	var most_b := Vector2(b, c).length()
	if a + b < least and most_b > 0.001:
		var best := atan2(c, b)
		var short := acos(clampf((least - a) / most_b, -1.0, 1.0))
		out = out.rotated(dir, clampf(best - signf(best) * minf(short, absf(best)), -ELBOW_SWINGS, ELBOW_SWINGS))
	var bent := sh + dir * along + out * wide
	var fore := lo.global_basis
	up.global_basis = Basis(_arc(elbow - up.global_position, bent - sh)) * up.global_basis
	lo.global_basis = Basis(_arc(wrist - elbow, end - bent)) * fore
	hand.position = rest[StringName("hand" + side)]
	hand.global_basis = at.basis


## How far a point stands from the line up the middle of the trunk.
static func _off_axis(spine: Transform3D, at: Vector3) -> float:
	var d := at - spine.origin
	return (d - spine.basis.y.normalized() * d.dot(spine.basis.y.normalized())).length()


static func _arc(from: Vector3, to: Vector3) -> Quaternion:
	return Quaternion(from.normalized(), to.normalized())


static func _hang_basis(down: Vector3, side: Vector3) -> Basis:
	var y := -down.normalized()
	var x := side.normalized()
	var z := x.cross(y).normalized()
	x = y.cross(z).normalized()
	return Basis(x, y, z)

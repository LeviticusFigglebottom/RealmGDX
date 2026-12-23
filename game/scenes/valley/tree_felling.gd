class_name TreeFelling
extends Node3D
## An axe fells a tree of the open country (data/combat/destruction.json `places.tree`). The blows go through DungeonFight like
## those on a door: LivingValley.fight_things asks `row_near` when nobody is in reach and nobody fights him, fight_break hands
## the landed blow to `blow`. The tree is TreeStock's: at the last blow it is taken out of the standing timber, sawn through,
## and its upper part comes down for real, hinged on the cut, away from him and to the side that has room for it. Whoever lies
## under it is hurt. The trunk stays, a thing one bumps into, and gives its timber length by length at the interact key.
## What lies where is in the save (TreeFellingSave, over the CommandBus); one node under LivingValley, dressed as the pages come.

const TreeStock := preload("res://world/nature/tree_stock.gd")
const NODE_NAME := "TreeFelling"
const NEAR_COS := 0.6
const SEEN_M := 0.25                 # DungeonFight's row: this far into the wood, so the edge stops at the bark
const DRESS_M := 140.0
const BARE_M := 200.0
const LANES := 24
const TAKE_REACH_M := 1.3
const START_TURN := 0.05             # rad/s as the last fibres go
const NOTCH := Color(0.78, 0.6, 0.38)

signal came_down(slot: int, id: String, at: Vector3)      # whose wood it was is not this node's business (law, nature)

var host: Node = null
var world: ValleyWorld = null
var lying: Dictionary = {}            # id -> what is drawn of it (see _dress)
var last_words := ""
var _hewn: Dictionary = {}            # id -> work done on a tree still standing
var _notches: Dictionary = {}         # id -> MeshInstance3D
var _saw: Dictionary = {}             # id -> {task, out: {}}: sawn on a worker, a big oak is some thousand triangles
var _seen_load := -1
var _t := 0.0


static func of(p_host: Node) -> TreeFelling:
	var n := p_host.get_node_or_null(NODE_NAME)
	if n is TreeFelling:
		return n as TreeFelling
	var nb := TreeFelling.new()
	nb.name = NODE_NAME
	nb.host = p_host
	p_host.add_child(nb)
	return nb


static func rules() -> Dictionary:
	return SiteBreak.rules().get("tree", {})


static func text(key: String) -> String:
	return String((rules().get("text", {}) as Dictionary).get(key, ""))


## An edge one fells with.
static func fells(wid: String) -> bool:
	return (rules().get("edges", []) as Array).has(wid)


static func whole(radius_m: float) -> float:
	var R := rules()
	return clampf(radius_m * radius_m * float(R.get("whole_per_m2", 130.0)), float(R.get("least", 3.0)), float(R.get("most", 22.0)))


func _store() -> TreeFellingSave:
	return TreeFellingSave.of(host.get(&"session") as Object) if host != null else null


func _hero() -> RigActor:
	var a: Variant = host.get(&"player_actor")
	return a as RigActor if is_instance_valid(a) else null


func _weapon_id() -> String:
	var lo: Variant = host.get(&"weapon_loadout")
	return String((lo as WeaponLoadoutController).get_active_moveset().get("weapon_id", "")) if is_instance_valid(lo) else ""


# ------------------------------------------------------------------ world and save

func build(p_world: ValleyWorld) -> void:
	if p_world == null:
		return
	var st := _store()
	if p_world == world and (st == null or st.load_seq == _seen_load):
		return
	for id: String in lying.keys():
		_undress(id)
	for id: String in _notches.keys():
		_drop_notch(id)
	_hewn.clear()
	world = p_world
	if st != null:
		_seen_load = st.load_seq
		if world.overworld != null:
			TreeStock.set_taken(world, PackedStringArray(st.felled.keys()))


func _exit_tree() -> void:
	for id: String in _saw:
		_finish_saw(id)
	_saw.clear()


# ------------------------------------------------------------------ the blows

## The tree before him, as DungeonFight's target rows are ({} = none).
func row_near(reach: float) -> Dictionary:
	var a := _hero()
	if a == null or world == null or world.overworld == null or not fells(_weapon_id()) or _fighting():
		return {}
	var face := Vector3(sin(a.face_yaw), 0.0, cos(a.face_yaw))
	var best := {}
	var best_d := reach
	for t: Dictionary in TreeStock.near(world, a.global_position, reach + 1.2):
		var foot: Vector3 = t["pos"]
		var to := Vector3(foot.x - a.global_position.x, 0.0, foot.z - a.global_position.z)
		var r := float(t["radius_m"])
		var d := maxf(to.length() - r, 0.0)
		var dir := to.normalized() if to.length() > 0.05 else face
		if d > best_d or dir.dot(face) < NEAR_COS or absf(foot.y - a.global_position.y) > 1.2:
			continue
		best_d = d
		var bark := foot - dir * r
		best = {id = String(t["id"]), thing = "tree", valid = true, feet = bark + dir * SEEN_M, point = bark + Vector3(0.0, 0.85, 0.0), radius = SEEN_M,
			height = 1.9, yaw = 0.0, name = "", bound = false, edge = "", tree = t}
	return best


func _fighting() -> bool:
	var ce: Variant = host.get(&"combat_encounters")
	if is_instance_valid(ce) and (ce as ValleyCombatEncounters).is_player_in_combat(int(host.get(&"local_slot"))):
		return true
	var wf: Variant = host.call(&"_wild_foes")
	return is_instance_valid(wf) and bool((wf as Object).call(&"is_player_in_combat", int(host.get(&"local_slot"))))


## One blow of the axe: {bites, broken, share} as SiteBreak.blow answers.
func blow(slot: int, row: Dictionary, wid: String, heavy: bool, at: Vector3) -> Dictionary:
	var out := {bites = false, broken = false, bound = false, found = "", spoiled = false, share = 1.0, material = "tree"}
	var t: Dictionary = row.tree
	var id := String(row.id)
	var a := _hero()
	if a == null or not fells(wid):
		return out
	var to := ((t["pos"] as Vector3) - a.global_position) * Vector3(1.0, 0.0, 1.0)
	var way := lane(t, to.normalized())
	if not way.is_finite():
		_say(text("no_room"))
		return out
	var R := rules()
	var full := whole(float(t["radius_m"]))
	_hewn[id] = float(_hewn.get(id, 0.0)) + SiteBreak.work(wid, &"swing", String(R.get("class", "timber"))) * (float(SiteBreak.rules().get("heavy", 1.5)) if heavy else 1.0)
	out.bites = true
	out.share = clampf(1.0 - float(_hewn[id]) / full, 0.0, 1.0)
	_begin_saw(id, t, "", 0.0)
	_notch(id, t, at, a.global_position, 1.0 - float(out.share))
	_leaves(t, 1.0)
	if float(_hewn[id]) < full - 0.001:
		if float(out.share) <= 0.34 and float(out.share) > 0.0:
			_say(text("creaks"))
			_sound("creaks", (t["pos"] as Vector3) + Vector3.UP * 1.5)
		return out
	out.broken = _fell(slot, t, way)
	return out


## Which way it may fall: away from him if it can, never on a roof, a wall or anybody. INF: no way.
func lane(t: Dictionary, away: Vector3) -> Vector3:
	var foot: Vector3 = t["pos"]
	var h := float(t["height_m"])
	var people := _people(foot, h + 4.0)
	var others := TreeStock.near(world, foot, h)
	var best := Vector3.INF
	var best_v := -INF
	for i in LANES:
		var d := away.rotated(Vector3.UP, TAU * float(i) / float(LANES))
		if away.dot(d) < -0.35 or not _free(foot, d, h) or people.any(func(p: Vector3) -> bool: return _off_line(p, foot, d, h) < 1.6):
			continue
		var v := away.dot(d) * 2.0
		for o: Dictionary in others:
			if String(o["id"]) != String(t["id"]) and _off_line(o["pos"], foot, d, h * 0.8) < 0.6:
				v -= 0.5
		if v > best_v:
			best_v = v
			best = d
	return best


## How far `p` stands from the line of `len_m` that runs from `foot` along `d` (flat).
static func _off_line(p: Vector3, foot: Vector3, d: Vector3, len_m: float) -> float:
	var v := Vector3(p.x - foot.x, 0.0, p.z - foot.z)
	return (v - d * clampf(v.dot(d), 0.0, len_m)).length()


func _free(foot: Vector3, d: Vector3, h: float) -> bool:
	if not is_inside_tree():
		return true
	var space := get_world_3d().direct_space_state
	var past: Array[RID] = []
	for up: float in [1.0, 2.6]:
		for side: float in [-0.7, 0.7]:
			var from := foot + Vector3(0.0, up, 0.0) + d.cross(Vector3.UP) * side
			var end := foot + d * h + d.cross(Vector3.UP) * side
			end.y = world.ground_y_at(end.x, end.z) + up
			for again in 8:
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, end, 1, past))
				if hit.is_empty() or (hit["normal"] as Vector3).y > 0.55:         # (the ground itself rises there: it will lie on it)
					break
				var body := hit["collider"] as Node
				if body == null or not (String(body.name).begins_with("Flora_") or body.has_meta(&"felled")):
					return false
				past.append(hit["rid"])
	return true


## Everybody who is no foe and stands within `m`: residents, companions, the horse. (He himself gets out of the way.)
func _people(at: Vector3, m: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var pr: Variant = host.call(&"_deeds_presenter") if (host.get(&"session") as Object).get(&"deeds") != null else null
	if is_instance_valid(pr):
		for o: Dictionary in (pr as Object).call(&"observers"):
			if (o["pos"] as Vector3).distance_to(at) < m:
				out.append(o["pos"])
	var hero := _hero()
	var fs: Variant = host.call(&"_melee_foes")
	var foes: Array = (fs as Object).call(&"get_lock_on_candidates", int(host.get(&"local_slot")), false) if is_instance_valid(fs) else []
	var ball := SphereShape3D.new()
	ball.radius = m
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.transform = Transform3D(Basis.IDENTITY, at)
	q.collision_mask = RigActor.ACTOR_LAYER
	for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(q, 64):
		var n := hit["collider"] as RigActor
		if n != null and n != hero and not n.is_down() and not foes.any(func(f: Dictionary) -> bool: return not bool(f.get("friendly", false)) and (f["pos"] as Vector3).distance_to(n.global_position) < 0.3):
			out.append(n.global_position)
	var hb: Variant = ValleyMounts.of(host).body(int(host.get(&"local_slot")))
	if is_instance_valid(hb) and (hb as Node3D).global_position.distance_to(at) < m:
		out.append((hb as Node3D).global_position)
	return out


# ------------------------------------------------------------------ what one sees of the blows

## The mouth of the cut, fresh wood, wider with every blow.
func _notch(id: String, t: Dictionary, at: Vector3, hero: Vector3, deep: float) -> void:
	var mi: MeshInstance3D = _notches.get(id)
	if mi == null:
		mi = MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		var m := StandardMaterial3D.new()
		m.albedo_color = NOTCH
		m.roughness = 0.9
		mi.material_override = m
		add_child(mi)
		var foot: Vector3 = t["pos"]
		var d := ((hero - foot) * Vector3(1.0, 0.0, 1.0)).normalized()
		var r := float(t["radius_m"])
		mi.global_transform = Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), foot + d * r + Vector3(0.0, float(rules().get("cut_m", 0.55)), 0.0))
		_notches[id] = mi
	var r2 := float(t["radius_m"])
	(mi.mesh as BoxMesh).size = Vector3(r2 * lerpf(0.9, 1.9, deep), lerpf(0.05, 0.2, deep), 0.05)
	_chips(at, hero - at, 1.0)


func _drop_notch(id: String) -> void:
	var mi: Variant = _notches.get(id)
	if is_instance_valid(mi):
		(mi as Node).queue_free()
	_notches.erase(id)


func _burst(at: Vector3, out: Vector3, cls: String, colors: Array, size: float) -> void:
	var fx: Variant = host.get(&"combat_feedback_vfx")
	if not is_instance_valid(fx):
		return
	var spec: Dictionary = (((CombatImpactFeel.doc().get("vfx", {}) as Dictionary).get("classes", {}) as Dictionary).get(cls, {}) as Dictionary).duplicate()
	if not colors.is_empty():
		spec["colors"] = colors
		spec["gravity"] = 1.6
		spec["life_s"] = 1.4
	(fx as CombatFeedbackVfx).spawn_impact(at, out.normalized() if out.length() > 0.01 else Vector3.UP, cls, spec, size)


func _chips(at: Vector3, out: Vector3, size: float) -> void:
	_burst(at, out * Vector3(1.0, 0.0, 1.0) + Vector3.UP * 0.4, "chips", [], size)


## A few leaves shaken from the crown.
func _leaves(t: Dictionary, size: float) -> void:
	var top := (t["pos"] as Vector3) + Vector3(0.0, float(t["height_m"]) * 0.55, 0.0)
	_burst(top, Vector3.DOWN, "chips", ["#5f7a3a", "#486230", "#7c8d45"], size)


## destruction.json places.tree.sounds: when -> [cue, pitch, dB, heard to so many metres].
func _sound(when: String, at: Vector3, pitch := 1.0) -> void:
	var b: Variant = host.get(&"audio_bridge")
	var row: Array = (rules().get("sounds", {}) as Dictionary).get(when, [])
	if is_instance_valid(b) and row.size() >= 4:
		(b as WorldAudioBridge).play_deed(StringName(String(row[0])), at, int(host.get(&"local_slot")), float(row[1]) * pitch, float(row[2]), float(row[3]), 0.0)


## How long it takes from upright to the ground: the sound of its going ends as it lands, whatever its height.
static func fall_s(height: float, end: float) -> float:
	var angle := 0.0
	var turn := START_TURN
	var t := 0.0
	while angle < end and t < 12.0:
		turn += _pull(height, angle) / 60.0
		angle += turn / 60.0
		t += 1.0 / 60.0
	return t


static func _pull(height: float, angle: float) -> float:
	return 1.5 * 9.8 / maxf(height, 1.0) * sin(maxf(angle, 0.03))


func _say(words: String) -> void:
	if words == "":
		return
	last_words = words
	var hud: Variant = host.get(&"hud")
	if is_instance_valid(hud):
		(hud as Object).call(&"show_toast", words)


# ------------------------------------------------------------------ down it comes

func _fell(slot: int, t: Dictionary, way: Vector3) -> bool:
	var id := String(t["id"])
	var yaw := atan2(way.x, way.z)
	var r: Variant = (host.get(&"session") as Object).call(&"submit_sim_command", slot, &"tree_felling",
		{"tree": id, "action": "fell", "yaw": roundi(rad_to_deg(yaw) * 10.0), "lengths": lengths_of(float(t["height_m"]))})
	if not (r is Dictionary and bool((r as Dictionary).get("ok", false))):
		return false
	_hewn.erase(id)
	_finish_saw(id)
	TreeStock.take(world, id)
	_drop_notch(id)
	_dress(id, t["xf"], float(t["radius_m"]), float(t["height_m"]), _store().felled[id], true)
	if lying.has(id):
		(lying[id] as Dictionary).slot = slot
		_sound("goes", (t["pos"] as Vector3) + Vector3.UP * 2.0, float((rules()["sounds"] as Dictionary).get("goes_s", 3.6)) / fall_s(float(t["height_m"]), float(lying[id].end)))
	return true


static func lengths_of(height_m: float) -> int:
	var R := rules()
	return clampi(int(height_m * 0.7 / float(R.get("length_m", 2.0))), 1, int(R.get("most_lengths", 5)))


## What lies there, drawn and solid. `falling`: from upright, now.
func _dress(id: String, xf: Transform3D, radius: float, height: float, row: Dictionary, falling: bool) -> void:
	var made: Dictionary = (_saw[id].out as Dictionary) if _saw.has(id) else {}
	if made.is_empty():
		return
	_saw.erase(id)
	var cut := float(rules().get("cut_m", 0.55))
	var yaw := deg_to_rad(float(row["yaw"]) * 0.1)
	var way := Vector3(sin(yaw), 0.0, cos(yaw))
	var hinge := xf.origin + Vector3(0.0, cut, 0.0)
	var rec := {slot = -1, way = way, radius = radius, height = height, foot = xf.origin, hinge = hinge, angle = 0.0, turn = START_TURN, falling = falling,
		left = int(row["left"]), all = lengths_of(height), xf = xf}
	var node := Node3D.new()
	add_child(node)
	rec.node = node
	var stump := _part(made.get("stump"), node)
	if stump != null:
		stump.global_transform = xf
	_solid(node, Transform3D(Basis.IDENTITY, xf.origin + Vector3(0.0, cut * 0.5, 0.0)), Vector3(radius * 1.8, cut, radius * 1.8))
	var pivot := Node3D.new()
	node.add_child(pivot)
	pivot.global_position = hinge
	rec.pivot = pivot
	for part: String in ["trunk", "crown"]:
		var mi := _part(made.get(part), pivot)
		if mi != null:
			mi.transform = Transform3D(Basis.IDENTITY, -hinge) * xf
		rec[part] = mi
	rec.trunk_mesh = made.get("trunk")
	var rest := _rest_of(rec)
	rec.end = rest.angle
	rec.butt = rest.butt
	lying[id] = rec
	if not falling:
		_lay(rec, float(rec.end))
		_down(id, rec)
		_show_left(id, rec)


func _part(m: Variant, under: Node3D) -> MeshInstance3D:
	if not m is Mesh:
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = m
	under.add_child(mi)
	return mi


func _solid(under: Node3D, at: Transform3D, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = "Felled"
	b.set_meta(&"felled", true)
	b.collision_layer = 1
	b.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	b.add_child(cs)
	under.add_child(b)
	b.global_transform = at
	return b


## How it lies in the end: the butt off the stump and on the ground, the trunk on the highest ground under it.
func _rest_of(rec: Dictionary) -> Dictionary:
	var way: Vector3 = rec.way
	var r := float(rec.radius)
	var butt: Vector3 = (rec.foot as Vector3) + way * (r * 2.2)
	butt.y = world.ground_y_at(butt.x, butt.z) + r * 0.9
	var steep := -INF
	var long := float(rec.height) * 0.75
	for i in range(1, 7):
		var p := butt + way * (long * float(i) / 6.0)
		steep = maxf(steep, (world.ground_y_at(p.x, p.z) + r * 0.6 - butt.y) / (long * float(i) / 6.0))
	return {angle = PI * 0.5 - atan(steep), butt = butt}


## The trunk at `angle` from upright; near the end the butt slides from the stump to the ground.
func _lay(rec: Dictionary, angle: float) -> void:
	rec.angle = angle
	var s := smoothstep(0.55, 1.0, angle / float(rec.end))
	var axis := Vector3.UP.cross(rec.way as Vector3).normalized()
	(rec.pivot as Node3D).global_transform = Transform3D(Basis(axis, angle), (rec.hinge as Vector3).lerp(rec.butt, s))


## A slim body falling about its foot: slowly, slowly, and then all at once.
func _process(dt: float) -> void:
	for id: String in lying:
		var rec: Dictionary = lying[id]
		if not bool(rec.falling):
			continue
		var step := minf(dt, 0.05)
		rec.turn = float(rec.turn) + _pull(float(rec.height), float(rec.angle)) * step
		var angle := float(rec.angle) + float(rec.turn) * step
		if angle >= float(rec.end):
			if float(rec.turn) > 0.5 and not rec.has("landed"):
				rec.landed = true
				_land(id, rec)
				rec.turn = -0.12 * float(rec.turn)          # it jumps once on its boughs
				angle = float(rec.end)
			elif float(rec.turn) >= 0.0:
				angle = float(rec.end)
				rec.falling = false
				_lay(rec, angle)
				_down(id, rec)
				continue
		_lay(rec, angle)
	_t += dt
	if _t >= 0.5:
		_t = 0.0
		_look_round()


func _land(id: String, rec: Dictionary) -> void:
	var way: Vector3 = rec.way
	var butt: Vector3 = rec.butt
	var h := float(rec.height)
	_sound("lands", butt + way * h * 0.4, clampf(sqrt(10.0 / h), 0.6, 1.5))
	for i in 6:
		var p := butt + way * (h * (0.12 + 0.15 * float(i)))
		p.y = world.ground_y_at(p.x, p.z) + 0.15
		_burst(p, Vector3.UP, "dust", [], 1.8)
		if i > 2:
			_burst(p + Vector3.UP * 0.8, Vector3.UP, "chips", ["#5f7a3a", "#486230", "#7c8d45"], 2.0)
	_crush(rec)
	came_down.emit(int(rec.slot), id, butt)


## Who is under it: a foe takes the tree's weight, and he himself if he ran the wrong way (never his last breath).
func _crush(rec: Dictionary) -> void:
	var C: Dictionary = rules().get("crush", {})
	var wide := float(C.get("half_width_m", 0.8))
	var butt: Vector3 = rec.butt
	var way: Vector3 = rec.way
	var long := float(rec.height) * 0.9
	var slot := maxi(int(rec.slot), 0)
	var foes: Variant = host.call(&"_melee_foes")
	if is_instance_valid(foes) and (foes as Object).has_method(&"apply_ally_melee_hit"):
		for f: Dictionary in (foes as Object).call(&"get_lock_on_candidates", slot, false):
			var p: Vector3 = f["pos"]
			if bool(f["valid"]) and not bool(f.get("friendly", false)) and _off_line(p, butt, way, long) < wide and absf(p.y - world.ground_y_at(p.x, p.z)) < 2.5:
				(foes as Object).call(&"apply_ally_melee_hit", String(f["id"]), {"damage": float(C.get("foe", 90.0)), "poise_damage": 200.0, "guard_break": true, "heavy": true,
					"from": p - way.cross(Vector3.UP) * 0.2, "reach_m": 1.0, "credit": {"slot": slot, "name": ""}})
	var a := _hero()
	if a != null and not a.is_down() and _off_line(a.global_position, butt, way, long) < wide:
		a.vitals.hp = maxf(1.0, a.vitals.hp - float(C.get("hero", 40.0)))
		a.fsm.stagger(0.9)


## It lies still: from now on one bumps into it.
func _down(_id: String, rec: Dictionary) -> void:
	_lay(rec, float(rec.end))
	_bed(rec)


func _bed(rec: Dictionary) -> void:
	if is_instance_valid(rec.get("body")):
		(rec.body as Node).queue_free()
	rec.body = null
	if int(rec.left) < 1:
		return
	var long := keep_m(rec)
	var b := (rec.pivot as Node3D).global_transform
	var r := float(rec.radius)
	rec.body = _solid(rec.node, Transform3D(b.basis, b * Vector3(0.0, long * 0.5, 0.0)), Vector3(r * 1.7, long, r * 1.7))


## How much of the trunk is still there (m from the butt).
func keep_m(rec: Dictionary) -> float:
	return float(rec.left) * float(rec.height) * 0.7 / float(rec.all)


# ------------------------------------------------------------------ timber

func interact_candidates(pos: Vector3) -> Array:
	var out: Array = []
	for id: String in lying:
		var rec: Dictionary = lying[id]
		if bool(rec.falling) or int(rec.left) < 1:
			continue
		var b := (rec.pivot as Node3D).global_transform
		var up := b.basis.y.normalized()
		var at := b.origin + up * clampf((pos - b.origin).dot(up), 0.0, keep_m(rec))
		if Vector2(at.x - pos.x, at.z - pos.z).length() > TAKE_REACH_M + float(rec.radius) or absf(at.y - pos.y) > 1.6:
			continue
		out.append({"id": "felled:" + id, "kind": "felled", "ref": id, "pos": Vector3(at.x, pos.y, at.z), "reach": TAKE_REACH_M + float(rec.radius), "fixed": true,
			"prompt": (text("take") % int(rec.left)) if fells(_weapon_id()) else text("want_axe")})
	return out


## The next length off the thin end: time, sweat and one of timber.
func interact(c: Dictionary) -> bool:
	var id := String(c.get("ref", ""))
	var rec: Dictionary = lying.get(id, {})
	var a := _hero()
	if rec.is_empty() or a == null or not fells(_weapon_id()):
		return false
	var R := rules()
	if a.vitals.stamina < float(R.get("stamina", 25.0)) or a.vitals.winded > 0.0:
		_say(text("tired"))
		return true
	var slot := int(host.get(&"local_slot"))
	var session: Object = host.get(&"session")
	var r: Variant = session.call(&"submit_sim_command", slot, &"tree_felling", {"tree": id, "action": "take"})
	if not (r is Dictionary and bool((r as Dictionary).get("ok", false))):
		return false
	a.vitals.spend(float(R.get("stamina", 25.0)))
	ValleyLand.of(host)._reconcile(slot)
	ValleyLand.of(host).pass_time(int(R.get("minutes", 40)))
	rec.left = int((_store().felled[id] as Dictionary)["left"])
	var b := (rec.pivot as Node3D).global_transform
	var end := b * Vector3(0.0, keep_m(rec), 0.0)
	_chips(end, a.global_position - end, 1.6)
	_sound("taken", end)
	_show_left(id, rec)
	_bed(rec)
	_say(text("got") if int(rec.left) > 0 else text("last"))
	return true


## Draws only as much of the trunk as is left; the crown goes with the first length.
func _show_left(id: String, rec: Dictionary) -> void:
	if int(rec.left) >= int(rec.all):
		return
	if is_instance_valid(rec.get("crown")):
		(rec.crown as Node).queue_free()
	rec.crown = null
	var mi: Variant = rec.get("trunk")
	if not is_instance_valid(mi):
		return
	if int(rec.left) < 1:
		(mi as Node).queue_free()
		rec.trunk = null
		return
	_begin_saw(id, {"xf": rec.xf}, "trunk", float(rules().get("cut_m", 0.55)) + keep_m(rec))


# ------------------------------------------------------------------ sawing, on a worker

## `part` "": the standing tree through the cut. "trunk": what lies there, through `at_m` over its old foot.
func _begin_saw(id: String, t: Dictionary, part: String, at_m: float) -> void:
	if _saw.has(id):
		if part == "":
			return
		_finish_saw(id)
		_saw.erase(id)
	var m: Mesh = (lying[id] as Dictionary).trunk_mesh if part == "trunk" else world.overworld.bank.shadow_mesh_of(id.get_slice("@", 0))
	if m == null or m.get_surface_count() == 0:
		return
	var y := (float(rules().get("cut_m", 0.55)) if part == "" else at_m) / maxf((t["xf"] as Transform3D).basis.x.length(), 0.01)
	var out := {}
	var arr := m.surface_get_arrays(0)       # read here: a worker that asks for a mesh waits for this thread
	var task := WorkerThreadPool.add_task(func() -> void: out.merge(TreeStock.sawn_arrays(arr, y)), true, "saw a tree")          # (high: the few places for the others may all wait for the main thread, which waits for the saw)
	_saw[id] = {task = task, out = out, part = part, mat = m.surface_get_material(0)}


func _finish_saw(id: String) -> void:
	if _saw.has(id) and not bool(_saw[id].get("done", false)):
		WorkerThreadPool.wait_for_task_completion(int(_saw[id].task))
		_saw[id].out = TreeStock.as_meshes(_saw[id].out, _saw[id].mat)
		_saw[id].done = true


## Twice a second: what is sawn is put in its place, felled trees whose page has come are dressed, far ones let go.
func _look_round() -> void:
	for id: String in _saw.keys():
		if not bool(_saw[id].get("done", false)) and WorkerThreadPool.is_task_completed(int(_saw[id].task)):
			_finish_saw(id)
		if bool(_saw[id].get("done", false)) and String(_saw[id].part) == "trunk":
			var short: Variant = (_saw[id].out as Dictionary).get("stump")
			_saw.erase(id)
			if lying.has(id) and is_instance_valid(lying[id].get("trunk")) and short is Mesh:
				(lying[id].trunk as MeshInstance3D).mesh = short
	var st := _store()
	var a := _hero()
	if st == null or a == null or world == null or world.overworld == null or (st.felled.is_empty() and lying.is_empty()):
		return
	for id: String in lying.keys():
		if not st.felled.has(id) or ((lying[id].foot as Vector3).distance_to(a.global_position) > BARE_M and not bool(lying[id].falling)):
			_undress(id)
	var gone: Dictionary = TreeStock.of(world).get(&"_gone")
	for id: String in st.felled:
		if lying.has(id) or not gone.get(id) is Transform3D:
			continue
		var xf: Transform3D = gone[id]
		if Vector2(xf.origin.x - a.global_position.x, xf.origin.z - a.global_position.z).length() > DRESS_M:
			continue
		if not _saw.has(id):
			_begin_saw(id, {"xf": xf}, "", 0.0)
		elif bool(_saw[id].get("done", false)):
			var row := TreeStock._row(world.overworld.bank, id.get_slice("@", 0), xf)
			_dress(id, xf, float(row["radius_m"]), float(row["height_m"]), st.felled[id], false)


func _undress(id: String) -> void:
	if lying.has(id) and is_instance_valid(lying[id].node):
		(lying[id].node as Node).queue_free()
	lying.erase(id)

extends Node3D
## A dungeon's one great moment in play (SiteMoments, docs/cloud/db/MOMENTS.md), mounted with its level. What it changes goes over the bus
## (site_dungeon_progress "post") and is kept with the place, so a level built again stands as he left it.

const Moments := preload("res://world/dungeons/db/site_moments.gd")
const NODE_NAME := "SiteMomentsLive"
const S := 1.0 / 16.0
const FALL_S := 1.6                      # a body that lies down again plays its fall, then it is a heap

signal sounded(what: String, at: Vector3)      # graves: scrape (the gift leaves the stone) | rattle (bones gather) | settle (they lie down) | roll (one bone, far off)

var sd: ValleySiteDungeons = null
var slot := -1
var site_id := ""
var plan: Dictionary = {}
var m: Dictionary = {}
var P: Dictionary = {}                   # its play's row
var laid: Dictionary = {}
var points: Dictionary = {}
var best: DungeonBestiary = null
var lines: Array[String] = []            # (what it said, for the proofs)
var _things: Dictionary = {}
var _due: Array = []                     # [[body id, sim time it stirs]]
var _down: Array = []                    # [[body id, sim time it is a heap]]
var _broken: Dictionary = {}
var _taker := 0


static func here(st: Dictionary) -> Node3D:
	var v: Variant = st.get("moments", null)
	return v as Node3D if v is Node3D and is_instance_valid(v) else null


static func make(p_sd: ValleySiteDungeons, p_slot: int, prep: Dictionary, site: Dictionary, bestiary: DungeonBestiary) -> Node3D:
	var l: Dictionary = prep.get("moments", {})
	if (l.get("points", {}) as Dictionary).is_empty() or bestiary == null:
		return null
	var own := Moments.own_of(String(Moments.of(site.get("plan", {})).kind))
	var n: Node3D = own.new() if own != null else new()
	n.name = NODE_NAME
	n.sd = p_sd
	n.slot = p_slot
	n.site_id = String(site.get("site_id", ""))
	n.plan = site.get("plan", {})
	n.m = Moments.of(n.plan)
	n.P = Moments.play_of(n.m)
	n.laid = l
	n.points = l.points
	n.best = bestiary
	n.sounded.connect(n._heard)
	n._man()
	return n


## What happens is heard where it happens: a row of data/audio/deeds.json, "moment.<kind>.<what>". A kind or a word without a row
## is silent. Nobody need call this: whoever emits `sounded` is heard.
func _heard(what: String, where: Vector3) -> void:
	if sd == null or not is_instance_valid(sd) or sd.world == null or not is_instance_valid(sd.world) or not where.is_finite():
		return
	WorldAudioBridge.told(sd.world.get_parent(), "moment.%s.%s" % [String(m.get("kind", "")), what], where)


func _save() -> SiteDungeonSave:
	return SiteDungeonSave.of(sd.world.get(&"session")) if sd != null and sd.world != null else null


## Said to whoever is there.
func _tell(t: String) -> void:
	if t != "":
		lines.append(t)
		best.notice.emit(t)


func stands(how: String) -> bool:
	return Moments.stands(_save(), site_id, plan, how)


func _rec(id: String) -> Dictionary:
	return best.find(id) if best != null and is_instance_valid(best) else {}


## The bodies as the save has them: heaps while the gift lies in its grave, on their feet while it does not.
func _man() -> void:
	var r := _rec(String(laid.robber))
	if not r.is_empty():
		r.merge({alive = false, awake = false, dormant = true, corpse_t = FALL_S, rise_at = -1.0, bones_broken = true, loot_rolled = true}, true)
	var up := stands("taken")
	for id: String in laid.heaps:
		var rec := _rec(id)
		if rec.is_empty() or not bool(rec.alive):
			continue
		_posture(rec)
		if not up or String(P.id) == "pass":
			_heap(rec)


func _posture(rec: Dictionary) -> void:
	if P.has("leash_m"):
		rec["leash_m"] = float(P.leash_m)


static func _heap(rec: Dictionary) -> void:
	rec.merge({alive = false, awake = false, dormant = true, waking = false, stir_said = false, corpse_t = 2.0, rise_at = DungeonBestiary.DORMANT_AT}, true)
	(rec.ai as MonsterAI).state = &"idle"


func _ready() -> void:
	if best != null and best.visuals_built:
		_draw()


func _physics_process(_dt: float) -> void:
	step()


## One look at the bodies (the proof bots call it after each tick of theirs).
func step() -> void:
	if best == null or not is_instance_valid(best):
		return
	for d: Array in _due.duplicate():
		if best.sim_time >= float(d[1]):
			_due.erase(d)
			_stir(_rec(String(d[0])))
	for d: Array in _down.duplicate():
		if best.sim_time >= float(d[1]):
			_down.erase(d)
			var rec := _rec(String(d[0]))
			if not rec.is_empty() and not bool(rec.alive) and not bool(rec.bones_broken):
				_heap(rec)
	for id: String in laid.heaps:            # a heap struck apart before it ever rose will not rise when he comes back either
		var rec := _rec(id)
		if bool(rec.get("bones_broken", false)) and bool(rec.get("dormant", false)) and not _broken.has(id):
			_broken[id] = true
			_send("slay_body", id.trim_prefix("site_"), _taker)
	if String(P.id) == "pass" and stands("taken"):
		for id: String in laid.heaps:
			var rec := _rec(id)
			if bool(rec.get("dormant", false)) and not bool(rec.waking) and not bool(rec.bones_broken):
				var at_m := best.cell_to_world(rec.cell as Vector3)
				for row: Dictionary in best._rows:
					var a := row.get("actor") as RigActor
					if a != null and is_instance_valid(a) and not a.is_down() and a.global_position.distance_to(at_m) < float(P.near_m) and not best.wall_between(at_m + Vector3.UP, a.global_position + Vector3.UP):
						_stir(rec)
						break


func _stir(rec: Dictionary) -> void:
	if rec.is_empty() or not bool(rec.get("dormant", false)) or bool(rec.waking) or bool(rec.bones_broken):
		return
	rec.waking = true
	rec.rise_at = best.sim_time + DungeonBestiary.STIR_S
	rec.hurt_by_slot = _taker if String(P.id) == "come" else -1
	sounded.emit("rattle", best.cell_to_world(rec.cell as Vector3))


## Those who can still get up.
func left() -> int:
	var n := 0
	for id: String in laid.heaps:
		var rec := _rec(id)
		n += int(not rec.is_empty() and not bool(rec.bones_broken) and (bool(rec.alive) or float(rec.rise_at) >= 0.0))
	return n


# ------------------------------------------------------------------ the points

func at(id: String) -> Vector3:
	return sd._stand_world(slot, (points[id] as Dictionary).cell as Vector3i) if points.has(id) else Vector3.INF


func use_points() -> Dictionary:
	return points


func _gift() -> Dictionary:
	return {gift = Moments.gift_name(plan)}


func _has(player_slot: int) -> bool:
	return Moments.gift_of(sd.world.get(&"session"), player_slot, site_id, plan) != null


func prompt(id: String) -> String:
	if id == "sign":
		return Moments.words("graves/%s/look" % P.id)
	if not stands("taken"):
		return Moments.words("graves/take", _gift())
	return Moments.words("graves/back", _gift()) if _has(_near_slot()) else Moments.words("graves/gone")


func _near_slot() -> int:
	var lv: Variant = sd.world.get_parent() if sd != null and sd.world != null else null
	return int((lv as LivingValley).local_slot) if lv is LivingValley else 0


func _send(action: String, arg: String, player_slot: int) -> Dictionary:
	var r: Dictionary = (sd.world.get(&"session") as Object).call(&"submit_sim_command", player_slot, &"site_dungeon_progress", {site_id = site_id, action = action, arg = arg})
	return r.get("result", r) if r.get("result") is Dictionary else r


## ValleySiteDungeons.use_point's answer.
func use(id: String, player_slot: int) -> Dictionary:
	var out := {ok = false, why = "", text = "", opened = [], events = [], results = []}
	if id == "sign":
		out.ok = true
		out.text = Moments.words("graves/%s/sign" % P.id)
	elif not stands("taken"):
		var r := _send("post", Moments.tag("graves", "taken"), player_slot)
		out.ok = bool(r.get("ok", false))
		out.why = String(r.get("why", ""))
		if out.ok:
			_taker = player_slot
			sounded.emit("scrape", at("gift"))
			out.text = Moments.words("graves/%s/took" % P.id) if left() > 0 else Moments.words("graves/took_none", _gift())
			_wake()
			_show_gift()
	elif _has(player_slot):
		var r2 := _send("post", Moments.tag("graves", "back"), player_slot)
		out.ok = bool(r2.get("ok", false))
		out.why = String(r2.get("why", ""))
		if out.ok:
			out.text = Moments.words("graves/laid" if left() > 0 else "graves/laid_none", _gift())
			_lie_down()
			_show_gift()
	else:
		out.text = Moments.words("graves/gone")
	if String(out.text) != "":
		lines.append(String(out.text))
	return out


func _wake() -> void:
	_down.clear()
	var ids: Array = (laid.heaps as Array).duplicate()
	if String(P.id) == "pass":
		if left() > 0:
			sounded.emit("roll", best.cell_to_world(_rec(String(ids[0])).get("cell", Vector3.ZERO) as Vector3))
		return
	for i: int in ids.size():
		_due.append([ids[i], best.sim_time + float(P.get("step_s", 0.4)) * i])


func _lie_down() -> void:
	_due.clear()
	for id: String in laid.heaps:
		var rec := _rec(id)
		if rec.is_empty() or bool(rec.bones_broken):
			continue
		if bool(rec.alive):
			rec.merge({alive = false, awake = false, dormant = false, waking = false, corpse_t = 0.0, rise_at = DungeonBestiary.DORMANT_AT, hold_t = 0.0, special = "",
				hurt_by_slot = -1, attack_t = -1.0, seen_t = -1.0, rise_anim_t = -1.0}, true)
			(rec.ai as MonsterAI).state = &"idle"
			(rec.ai as MonsterAI).target_slot = -1
			_down.append([id, best.sim_time + FALL_S])
			sounded.emit("settle", best.cell_to_world(rec.cell as Vector3))
		elif bool(rec.get("dormant", false)):
			_heap(rec)
		elif float(rec.rise_at) >= 0.0:      # cut down, and about to knit again: it stays as it fell
			rec.rise_at = DungeonBestiary.DORMANT_AT
			_down.append([id, best.sim_time])


# ------------------------------------------------------------------ to be seen

func _draw() -> void:
	var pal := (sd.state(slot).get("built", {}) as Dictionary).get("pal") as VoxelPalette
	if pal == null:
		return
	var toward := 0.0
	for id: String in points:
		var p: Dictionary = points[id]
		var part := "grave" if id == "gift" else ("grave:1" if String(p.shows) == "empty" else ("slab" if String(p.shows) == "words" else ""))
		if part == "":
			continue
		var mesh := SitePuzzleShapes._cut(part, pal) as ArrayMesh
		var n := Node3D.new()
		n.name = id
		add_child(n)
		n.global_position = at(id)
		if id == "sign" and String(p.shows) == "words":
			toward = atan2(n.global_position.x - at("gift").x, n.global_position.z - at("gift").z)
		n.rotation.y = toward
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		ValleySiteDungeons._dress_mesh(mi, sd.world.get(&"dungeon_view"))
		n.add_child(mi)
		if bool(p.get("free", false)):       # (only where there is a way round it on every side)
			var body := StaticBody3D.new()
			var cs := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = mesh.get_aabb().size
			cs.shape = box
			cs.position = mesh.get_aabb().get_center()
			body.add_child(cs)
			n.add_child(body)
		_things[id] = n
	_show_gift()


## How high over its point the gift lies.
func _rim() -> float:
	return SitePuzzleShapes.GRAVE_RIM * SitePuzzleShapes.F


## The gift lies across the grave while nobody has it.
func _show_gift() -> void:
	var n := _things.get("gift", null) as Node3D
	if n == null:
		return
	var g := n.get_node_or_null(^"Gift") as Node3D
	if g == null:
		g = Node3D.new()
		g.name = "Gift"
		var w := WeaponMeshFactory.build_item(WeaponMeshFactory.model_of(String(P.base), String(P.arch)), String(P.arch), "silvered")
		g.add_child(w)
		n.add_child(g)
		var box := _bounds(w, Transform3D.IDENTITY)
		var long := box.size.max_axis_index()
		var turn := Basis(Vector3.RIGHT, PI * 0.5) if long == Vector3.AXIS_Y else (Basis(Vector3.UP, PI * 0.5) if long == Vector3.AXIS_X else Basis.IDENTITY)
		var flat := Transform3D(turn) * box
		if flat.size.y > flat.size.x:        # on its side, not on its edge
			turn = Basis(Vector3.BACK, PI * 0.5) * turn
			flat = Transform3D(turn) * box
		w.transform = Transform3D(turn, -flat.get_center() + Vector3(0.0, flat.size.y * 0.5, 0.0))
		g.position.y = _rim()
	g.visible = not stands("taken")


static func _bounds(n: Node3D, t: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		out = t * (n as MeshInstance3D).mesh.get_aabb()
		first = false
	for c: Node in n.get_children():
		if c is Node3D:
			var b := _bounds(c as Node3D, t * (c as Node3D).transform)
			if b.size != Vector3.ZERO:
				out = b if first else out.merge(b)
				first = false
	return out

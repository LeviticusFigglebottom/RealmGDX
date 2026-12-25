class_name TownTables
extends RefCounted
## Cloud CT part "tables": lays the tables of the inn he is near, before the people who sit there and before him (TableSets). In the country
## they are TownEvening's, in Belorgard the residents at the Flagon's benches. One mesh for each kind of thing, shared by every table: a full
## hall is a dozen draws. Nothing is saved, no play hangs on it, nothing is made without a display.

const PART := "tables"
const NODE := "TableSets"
const POLL_S := 0.5
const ZONE := "inn_tables"             # Belorgard's benches at tables (belorgard_places.json); theme-lint: ok, a zone's id

var _t := 0.0
var _key := 0
var _root: Node3D = null
var _small: Array = []                 # [the room's benches, its small tables]: found once for a room
var _things: Array = []                # what is to be laid, while its bodies are made: one in a frame, the first time each is seen


func tick(tl: Object, lv: Node, dt: float) -> void:
	if not _things.is_empty():
		for x: Dictionary in _things:
			if not AiVoxelModels.is_made(x["model"]):
				AiVoxelModels.mesh(x["model"])
				return
		_draw(lv, _things)
		_things = []
	_t -= dt
	if _t > 0.0 or not StandIns.shown():
		return
	_t = POLL_S
	var here := who_sits(tl, lv)
	var h: float = here.get("hour", 12.0)
	var key := 0 if (here["sitters"] as Array).is_empty() else hash([int(here["day"]), int(h * 2.0), here["people"], here["wealth"],
		(here["sitters"] as Array).map(func(s: Dictionary) -> Array: return [s["key"], (s["pos"] as Vector3).snappedf(0.05), snappedf(float(s["yaw"]), 0.05)])])
	if key == _key and (key == 0 or is_instance_valid(_root)):
		return
	_key = key
	if key == 0:
		_things = []
	else:
		var feel := top_of(lv, float(here["sitters"][0]["pos"].y), _solid())
		if _small.is_empty() or _small[0] != here["seats"]:
			_small = [here["seats"], TableSets.stands(here["seats"], feel, here["people"])]
		_things = TableSets.plan(here["sitters"], feel, h, here["people"], here["wealth"], int(here["seed"]), here["seats"], int(here["day"]), _small[1])
	if _things.is_empty():
		_draw(lv, [])


## {sitters, people, wealth, hour, seed}: everybody on a bench within draw_m of him, and himself.
static func who_sits(tl: Object, lv: Node) -> Dictionary:
	var out := {"sitters": [], "seats": [], "people": "", "wealth": 1, "seed": 1, "hour": 12.0, "day": 0}
	var body := lv.get(&"player_actor") as Node3D
	if body == null or not is_instance_valid(body) or bool(lv.get(&"_in_dungeon")):
		return out
	var me := body.global_position
	var far := TableSets.rule("draw_m")
	out["hour"] = TownLife.hour_of(lv)
	out["day"] = TownLife.today(lv)
	var d: Variant = lv.get(&"ai_director")
	var res: ValleyResidents = (d as AiDirector).residents if d is AiDirector and is_instance_valid(d) else null
	if res != null:
		for a: ValleyResidents.Agent in res.agents:
			if a.seated and a.zone == ZONE and a.phase == ValleyResidents.PH_AT and a.pos.distance_to(me) < far:
				out["sitters"].append({"key": a.key, "pos": a.pos, "yaw": a.yaw})
		out["people"] = String(res.culture)
		out["seed"] = res.world_seed
	var ev := (tl as TownLife).handlers.get(TownEvening.PART) as TownEvening
	if ev != null and not ev.seated.is_empty():
		for k: String in ev.seated:
			var s: Dictionary = ev.seated[k]
			if bool(s["sit"]) and (s["pos"] as Vector3).distance_to(me) < far:
				out["sitters"].append({"key": k, "pos": s["pos"], "yaw": s["yaw"]})
		for q: Dictionary in ev.room.get("seats", []):
			out["seats"].append({"pos": Vector3((q["at"] as Vector3).x, float(ev.room["floor"]), (q["at"] as Vector3).z), "yaw": float(q["yaw"])})
		var sc := SettlementTalk.crowd_of(lv)
		for tw: SettlementCrowd.Town in (sc.towns if sc != null else []):
			if tw.live and Vector2(me.x, me.z).distance_to(tw.rec["pos"]) < float(tw.rec.get("radius", 200.0)) + 40.0:
				out["people"] = String(tw.rec.get("culture", ""))
				out["wealth"] = int(tw.rec.get("wealth", 1))
				out["seed"] = int(tw.ctx.get("seed", 1))
	var bench: Variant = body.get(&"bench")
	if bench is BenchSeat and (bench as BenchSeat).phase == BenchSeat.SITS:      # not while he lets himself down, half turned
		out["sitters"].append({"key": "me", "pos": (bench as BenchSeat).at, "yaw": body.rotation.y})
	return out


## Feels for a table's top, or the floor, with a ray from a man's chin down over the floor `y`.
## `but`: bodies it does not feel besides his own, the small tables laid before.
static func top_of(lv: Node, y: float, but: Array[RID] = []) -> Callable:
	var space := (lv as Node3D).get_world_3d().direct_space_state if lv is Node3D else null
	var me: Variant = lv.get(&"player_actor")
	if me is CollisionObject3D and is_instance_valid(me):          # his own knees are no table
		but = but + ([(me as CollisionObject3D).get_rid()] as Array[RID])
	return func(p: Vector2) -> float:
		if space == null:
			return NAN
		var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, y + 1.25, p.y), Vector3(p.x, y - 0.3, p.y), 1, but)
		var hit := space.intersect_ray(q)
		return NAN if hit.is_empty() else float((hit["position"] as Vector3).y)


func _draw(lv: Node, things: Array) -> void:
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = null
	if not things.is_empty():
		_root = lay(lv, things)


## The bodies of the small tables that stand now.
func _solid() -> Array[RID]:
	var out: Array[RID] = []
	for n: Node in (_root.get_children() if _root != null and is_instance_valid(_root) else []):
		if n is StaticBody3D:
			out.append((n as StaticBody3D).get_rid())
	return out


## The things of a plan as nodes under `host`: one MultiMesh for each kind, and a body for each small table but his own (he has
## to come to his place and off it again).
static func lay(host: Node, things: Array) -> Node3D:
	var root := Node3D.new()
	root.name = NODE
	host.add_child(root)
	var by := {}
	for t: Dictionary in things:
		by[t["model"]] = (by.get(t["model"], []) as Array) + [t]
		if bool(t.get("solid", false)):
			var b := StaticBody3D.new()
			var cs := CollisionShape3D.new()
			var cy := CylinderShape3D.new()
			cy.radius = 0.25
			cy.height = AiVoxelModels.size_m(t["model"]).y
			cs.shape = cy
			b.add_child(cs)
			root.add_child(b)
			b.global_position = (t["pos"] as Vector3) + Vector3(0.0, cy.height * 0.5, 0.0)
	var lit := 0
	for t2: Dictionary in things:
		if t2["model"] == "candle_lit" and lit < int(TableSets.rule("lights")):       # a hall of candles gives the light of a few
			lit += 1
			var o := OmniLight3D.new()
			o.light_color = Color.html(String((TableSets.doc()["rules"] as Dictionary)["light_color"]))
			o.light_energy = TableSets.rule("light_e")
			o.omni_range = TableSets.rule("light_m")
			root.add_child(o)
			o.global_position = (t2["pos"] as Vector3) + Vector3(0.0, 0.24, 0.0)
	for m: String in by:
		var mm := AiVoxelModels.make_multimesh("Table_" + m, m, (by[m] as Array).size())
		if mm == null:
			continue
		mm.extra_cull_margin = 0.0
		root.add_child(mm)
		mm.multimesh.visible_instance_count = (by[m] as Array).size()
		for i in (by[m] as Array).size():
			var x: Dictionary = by[m][i]
			mm.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, float(x["yaw"])).scaled(Vector3.ONE * (1.0 if m.begins_with("stand_") else TableSets.rule("scale"))), x["pos"]))
	return root

class_name FallsNear
extends RefCounted
## Which waterfalls lie round a listener, for the places' layer (falls_voice.gd): SoundFacts.falls. One row a fall:
##   id       String   the same fall has the same name as long as the world stands
##   foot     Vector3  the middle of the line where its water lands (world metres)
##   across   Vector3  from there to one end of that line, level: half its width
##   height   float    metres from the lip to the foot
##   flow     float    how much water, 1 as it is drawn (may be left out)
## and what this file adds: `hill` 0..1, how much ground stands between him and it.
##
## Where the rows come from (looks up, never makes):
##   world.overworld.falls_heard()   whoever builds falls there may tell them so: an Array of the rows above. Then those are the home valley's.
##   else                            VoxelOverworld's own numbers of the fall it draws (FALLS_X0 .. FALLS_DROPS)
##   world.region.design.falls       the open country's river steps {pos, dir, top_y, foot_y, drop, half_width}, as records
##   the places' bodies              a waterfall grotto, by the numbers it is drawn from (its `plan`)

const GROTTO := "waterfall_grotto"
const GROTTO_BODY := "res://world/pois/bodies/y/waterfall_grotto.gd"
const SAMPLES := 14
const EYE_M := 1.6


## Every fall this world has within `reach` metres of `pos` (flat), with `hill`.
static func read(lv: Node, pos: Vector3, reach := 340.0) -> Array[Dictionary]:
	var world: Variant = lv.get(&"world")
	if not (world is Object) or not is_instance_valid(world):
		return []
	var out: Array[Dictionary] = []
	for r: Dictionary in home_rows((world as Object).get(&"overworld")) + country_rows((world as Object).get(&"region")) + grotto_rows(lv):
		var foot: Vector3 = r["foot"]
		if Vector2(foot.x - pos.x, foot.z - pos.z).length() > reach:
			continue
		var row := r.duplicate()
		row["flow"] = float(r.get("flow", 1.0)) * (1.0 + 0.6 * WeatherActs.river01(lv))
		row["hill"] = hill_between(pos, row, Callable(world as Object, &"ground_y_at")) if (world as Object).has_method(&"ground_y_at") else 0.0
		out.append(row)
	return out


static func home_rows(ow: Variant) -> Array:
	if not (ow is Object) or not is_instance_valid(ow):
		return []
	if (ow as Object).has_method(&"falls_heard"):
		return (ow as Object).call(&"falls_heard")
	if not (ow is VoxelOverworld) or (ow as VoxelOverworld).field == null:
		return []
	var level := (ow as VoxelOverworld).field.water_level
	var last: Array = VoxelOverworld.FALLS_DROPS[VoxelOverworld.FALLS_DROPS.size() - 1]
	return [{"id": "home", "foot": Vector3((VoxelOverworld.FALLS_X0 + VoxelOverworld.FALLS_X1) * 0.5, level, float(last[0]) + float(last[3])),
		"across": Vector3((VoxelOverworld.FALLS_X1 - VoxelOverworld.FALLS_X0) * 0.5, 0.0, 0.0), "height": VoxelOverworld.UPPER_WATER_Y - level}]


static func country_rows(region: Variant) -> Array:
	var design: Variant = (region as Object).get(&"design") if region is Object and is_instance_valid(region) else null
	var list: Variant = (design as Object).get(&"falls") if design is Object and is_instance_valid(design) else null
	var out: Array = []
	if list is Array:
		for f: Dictionary in (list as Array):
			var at: Vector2 = f["pos"]
			var dir: Vector2 = f["dir"]
			out.append({"id": "river:%d:%d" % [roundi(at.x), roundi(at.y)], "foot": Vector3(at.x, float(f["foot_y"]), at.y),
				"across": Vector3(-dir.y, 0.0, dir.x) * float(f["half_width"]), "height": float(f["drop"])})
	return out


static func grotto_rows(lv: Node) -> Array:
	var life := (lv.get_meta(ValleyLife.META) as ValleyLife) if lv.has_meta(ValleyLife.META) else null
	var places := life.provider("places") if life != null else null
	var stand: Variant = places.get(&"bodies") if places != null else null
	var out: Array = []
	if stand is PoiBodyStand and is_instance_valid(stand):
		for id: String in (stand as PoiBodyStand).rows:
			var r: Dictionary = (stand as PoiBodyStand).rows[id]
			if String(r["kind"]) == GROTTO and (r["lie"] as Dictionary).has("mid"):
				out.append(of_grotto(id, int(r["seed"]), r["lie"]["mid"], (r["pos"] as Vector3).y, float(r["lie"]["yaw"])))
	return out


## A grotto's falls as one: twins stand two strides apart and a stair is one fall that breaks its way.
static func of_grotto(id: String, seed_v: int, mid: Vector2, y: float, yaw: float) -> Dictionary:
	var lo := INF
	var hi := -INF
	var top := 0.0
	var foot := INF
	var z := 0.0
	for f: Dictionary in ((load(GROTTO_BODY) as GDScript).call(&"plan", {"seed": seed_v}) as Dictionary)["falls"]:
		lo = minf(lo, float(f["x"]) - float(f["w"]))
		hi = maxf(hi, float(f["x"]) + float(f["w"]))
		top = maxf(top, float(f["top"]))
		foot = minf(foot, float(f["foot"]))
		z = maxf(z, float(f["z"])) if z != 0.0 else float(f["z"])
	var at := mid + PoiBody.turn(Vector2((lo + hi) * 0.5, z), yaw)
	var side := PoiBody.turn(Vector2((hi - lo) * 0.5, 0.0), yaw)
	return {"id": id, "foot": Vector3(at.x, y + foot, at.y), "across": Vector3(side.x, 0.0, side.y), "height": top - foot}


## 0 where he looks at the water, 1 where a hill of some metres stands over the line from his head to the upper half of the fall. The fall's own
## rock, and the ground at his feet, are not in the way.
static func hill_between(pos: Vector3, fall: Dictionary, ground: Callable) -> float:
	var to: Vector3 = (fall["foot"] as Vector3) + Vector3.UP * float(fall["height"]) * 0.7
	var from := pos + Vector3.UP * EYE_M
	var way := Vector2(to.x - from.x, to.z - from.z).length()
	var own := maxf((fall["across"] as Vector3).length(), float(fall["height"])) + 2.0
	if way < own + 8.0:
		return 0.0
	var over := 0.0
	for i in SAMPLES:
		var u := lerpf(4.0 / way, 1.0 - own / way, float(i) / float(SAMPLES - 1))
		var p := from.lerp(to, u)
		over = maxf(over, float(ground.call(p.x, p.z)) - p.y)
	return smoothstep(0.3, 5.0, over)

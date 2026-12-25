class_name YardAnimals
extends Node3D
## The tame animals of the village and its farm: hens, dogs, cats, cattle, sheep, goats, pigs. Who lives where and how
## is data (data/ai/yard_animals.json); the bodies are the species of data/creatures, one draw call a species. An animal
## keeps to its own ground, walks a little and does something its kind does, gives way to a player who comes too near,
## and sleeps at night. A dog that sees somebody come quietly trots up, wags and sits by them for a while.
##
## The outlying settlements reuse it (world/settlement/settlement_animals.gd, one per live settlement): `setup` opts
## `flocks` (placed at `at`, a Vector2, instead of a landmark; `"ring": true` keeps a flock inside its radius, fleeing
## and greeting included), `habits` (more habits by name), `keep_out` (Callable(Vector2) -> bool: walls of a place with
## no TownNav), `trunks` (the trees round it, found once by the caller), `pens` (fenced pens, StockPens rows) and
## `settlement` (its id). A flock with a `day` is out from morning to dusk on other ground ("out": [from, to], "at", "radius_m")
## and goes there and back along its `way`, the lanes a settlement gives it, by the water at evening where it has a `drink`
## ({from, at, radius_m, way: from the grass, home: to its night's ground}); one whose `day` has no "at" is simply away at the
## other hours (birds). Birds (habit "flies") do not run from a stranger: they go up, wheel, and come down again.
## Without `flocks` it is the yard of the data's own settlement: Belorgard's flocks and pens.

enum Mode { DO, GO, FLEE, GREET, WAY, FLY }

const TURN := 5.0
const STOP_SHORT_M := 1.25         # a greeting dog sits this far from the player
const TRUNK_M := 1.1               # nobody stands nearer a tree than this
const GRASS := [0, 1, 2, 3, 6]     # VoxelTerrainField.Mat: meadow, lush, dry, forest, verge
const HORSE_M := 1.9                # nor under a horse: this far from the middle of her
const PLAYER_GAP_M := 1.3          # a solid animal does not walk into a player this near


class Beast extends RefCounted:
	var id := 0
	var species := ""
	var coat := 0
	var habit: Dictionary = {}
	var home := Vector2.ZERO
	var pen := ""                   # the pen it is kept in (StockPens), if any
	var radius := 5.0
	var pos := Vector2.ZERO
	var y := 0.0
	var yaw := 0.0
	var pitch := 0.0
	var stand_yaw := INF              # the heading in which its feet are level where it stops
	var mode := Mode.DO
	var clip := "stand"
	var left := 0.0                # seconds of what it is doing
	var goal := Vector2.ZERO
	var rest := 0.0                # seconds until it greets again
	var n := 0                     # draws taken from its random stream
	var ring := false              # kept inside `radius` round `home` without a fence (settlement yards and folds)
	var play := CreatureCrowd.Play.new()
	var body: AnimatableBody3D = null
	var day: Dictionary = {}       # the flock's `day`, if it has one: {out: [minute, minute], at, radius_m, way}
	var out := true                # it is on the ground it has by day
	var stage := 1                 # 0 where it sleeps, 1 on the day's ground, 2 at the water before it goes home
	var den := Vector2.ZERO        # where it is by night, and how far it goes there
	var den_r := 5.0
	var way := PackedVector2Array()  # the lanes still before it, on its way out or home
	var up := 0.0                  # metres over the ground (birds)
	var bank := 0.0
	var wait := 0.0                # seconds before it follows the others through the gate


var world: Object = null
var clock: ValleyClock = null
var nav: TownNav = null
var world_seed := 1
var visuals := true
var pens: StockPens = null         # the fences they are kept in
var settlement := ""               # whose animals these are
var beasts: Array[Beast] = []
var counts := {"placed": 0, "drawn": 0, "greeting": 0, "asleep": 0}
var greetings := 0

## Cloud WE: hard or wet weather (WeWeatherLife). Fowl, dogs and cats go under the nearest wall and wait there, the
## penned ones stand together or lie; nobody runs up to greet a stranger. They come out again when it passes.
var sheltering := false:
	set(v):
		if v == sheltering:
			return
		sheltering = v
		_woke_wet = v and _lived < FRESH_S
		for b in beasts:
			b.left = minf(b.left, 1.0 + float(b.id % 7))     # each on its own moment
## Those with a roof in their pen (_raise_byres) go under it.
const WALL_M := 0.55
const BYRE_TRIES := 24
const FRESH_S := 1.0                # a yard that wakes in the storm has its beasts under the roof already
var _walls: Dictionary = {}        # beast id -> Vector2 under a wall (INF: none near)
var byres: Array = []              # {b: HamletSky.byre_for, at: [middle, yaw], y, ids}
var _stalls: Dictionary = {}       # beast id -> [place, yaw, the place before the roof]
var _posts := PackedVector2Array()
var _tries: Dictionary = {}
var _byre_todo: Array = []         # herds whose roof is still to be put up, one a tick
var _byre_task := -1
var _byre_free := Callable()       # opts "byre_free": where a settlement lets one stand
var _houses: Array = []            # opts "houses": Array[Rect2], the walls where there is no TownNav
var _lived := 0.0
var _was_min := 0.0
var _byre_tries := 0
var _byre_wait := 0.0
var _woke_wet := false             # it rained already when this yard woke: whose roof goes up later is under it at once

var _doc: Dictionary = {}
var _crowds: Dictionary = {}       # species -> CreatureCrowd
var _night := [0, 0]
var _draw_m := 110.0
var _shadow_m := 28.0
var _shadow_of: Dictionary = {}     # species -> metres, where its habit says otherwise ("shadow_m")
var _trunks := PackedVector2Array()
var _horses := PackedVector2Array()  # every horse standing in the world (group "horses")
var _torn_down := false
var _keep_out := Callable()          # opts "keep_out": walls where there is no TownNav
var _trunks_given := false
var _solids := PackedVector2Array()      # every trunk, thicket and rock of the world, read once
var _solids_read := false


func setup(p_world: Object, p_clock: ValleyClock, p_nav: TownNav, opts: Dictionary = {}) -> void:
	world = p_world if p_world != null and is_instance_valid(p_world) else null
	clock = p_clock
	nav = p_nav
	world_seed = int(opts.get("world_seed", 1))
	visuals = bool(opts.get("visuals", true))
	_doc = AiData.load_doc("yard_animals")
	var more: Dictionary = opts.get("habits", {}) as Dictionary
	if not more.is_empty():
		_doc = _doc.duplicate()             # the cached doc stays as it is
		var hb := (_doc.get("habits", {}) as Dictionary).duplicate()
		hb.merge(more, true)
		_doc["habits"] = hb
	var ko: Variant = opts.get("keep_out", null)
	if ko is Callable and (ko as Callable).is_valid():
		_keep_out = ko
	if opts.get("byre_free", null) is Callable:
		_byre_free = opts["byre_free"]
	_houses = opts.get("houses", [])
	if opts.get("trunks", null) is PackedVector2Array:
		_trunks = opts["trunks"]
		_trunks_given = true
	# Whose animals these are. The data's flocks and pens belong to the settlement it names (Belorgard); a yard made for
	# another settlement brings its own in `opts` and gets none of the data's.
	settlement = String(opts.get("settlement", _doc.get("settlement", "")))
	var own := opts.get("flocks", null) is Array
	var flocks: Array = opts["flocks"] if own else _by_land(_of_here(_doc.get("flocks", []) as Array))
	var rows: Array = (opts.get("pens", []) as Array) if own else _of_here(_doc.get("pens", []) as Array)
	_draw_m = float(_doc.get("draw_radius_m", 110.0))
	_shadow_m = float(_doc.get("shadow_m", 28.0))
	var nt: Array = _doc.get("night", ["20:30", "05:30"]) as Array
	_night = [AiData.parse_hm(String(nt[0])), AiData.parse_hm(String(nt[1]))]
	var lm: Dictionary = world.call(&"get_landmarks") if world != null and world.has_method(&"get_landmarks") else {}
	if not rows.is_empty():
		pens = StockPens.new()
		pens.name = "StockPens"
		add_child(pens)
		for r_v: Variant in rows:
			var rat: Variant = lm.get(String((r_v as Dictionary).get("near", "")), null)
			if rat is Vector3 and not _trunks_given:
				_find_trunks(Vector2((rat as Vector3).x, (rat as Vector3).z) + AiData.v2((r_v as Dictionary).get("offset", [0, 0])), AiData.v2((r_v as Dictionary).get("half", [6, 6])).length() + 2.0)
		pens.setup(world, rows, lm, nav, _fence_taken, visuals)
	var cap: Dictionary = {}
	var worn: Dictionary = {}                  # species -> what it wears here (a kind is one draw: all of it, or none)
	for f_v: Variant in flocks:
		if (f_v as Dictionary).has("wears"):
			worn[String((f_v as Dictionary)["species"])] = (f_v as Dictionary)["wears"]
		cap[String((f_v as Dictionary)["species"])] = int(cap.get(String((f_v as Dictionary)["species"]), 0)) + int((f_v as Dictionary).get("n", 1))
	for f_v: Variant in flocks:
		var f := f_v as Dictionary
		if not CreatureLibrary.has(String(f["species"])):
			continue
		if pens != null and f.get("pen", null) is String and pens.pens.has(String(f["pen"])):
			_place(f, pens.pens[String(f["pen"])]["centre"] as Vector2)
			continue
		if f.get("at", null) is Vector2:
			_place(f, f["at"] as Vector2)
			continue
		var at: Variant = lm.get(String(f.get("near", "")), null)
		if not (at is Vector3):
			continue
		_place(f, Vector2((at as Vector3).x, (at as Vector3).z) + AiData.v2(f.get("offset", [0, 0])))
	if visuals:
		for sp: String in cap:
			if not CreatureLibrary.has(sp):
				continue
			var c := CreatureCrowd.make("Yard_" + sp, sp, worn.get(sp, []) as Array, int(cap[sp]), true)
			add_child(c)
			_crowds[sp] = c
	for b in beasts:
		if _crowds.has(b.species):
			b.coat = (_crowds[b.species] as CreatureCrowd).model.coat_index(String((b.habit["_coats"] as Dictionary).get(b.id, "")))
	counts["placed"] = beasts.size()
	var herds := {}
	for b in beasts:
		if b.pen == "" and not b.ring or (HamletSky.rules().get("byre", {}) as Dictionary).get(b.species, null) == null:
			continue
		var hk := "%s %s %s" % [b.species, b.pen, b.home]
		if not herds.has(hk):
			herds[hk] = []
		(herds[hk] as Array).append(b)
	_byre_todo = herds.values()


## The next herd's roof: where it has room in the pen, its posts and its walls now, its look from a worker.
func _raise_byre() -> void:
	var first: Beast = (_byre_todo[0] as Array)[0]
	if world != null and world.has_method(&"ground_live_at") and not bool(world.call(&"ground_live_at", first.home.x, first.home.y)):
		_byre_wait = 0.5                            # its ground is still to come
		return
	var herd: Array = _byre_todo.pop_front()
	var b := HamletSky.byre_for(first.species, herd.size())
	var half: Vector2 = pens.pens[first.pen]["half"] if first.pen != "" else Vector2.ONE * first.radius
	var free := func(q: Vector2) -> bool:
		if first.pen != "" and not pens.inside(first.pen, q, 0.6) or first.pen == "" and q.distance_to(first.home) > first.radius:
			return false
		for o: Dictionary in byres:
			if q.distance_to((o["at"] as Array)[0]) < (float((o["b"] as Dictionary)["w"]) + float((o["b"] as Dictionary)["d"])) * 0.5:
				return false
		return _open(q) and (not _byre_free.is_valid() or bool(_byre_free.call(q)))
	var at := HamletSky.plan_byre(b, first.home, half, free)
	if at.is_empty():
		_byre_tries += 1
		if _byre_tries < BYRE_TRIES:                # the woods and the houses about may still be coming: asked again
			_byre_todo.append(herd)
			_byre_wait = 3.0
		return
	var front := Vector2(sin(float(at[1])), cos(float(at[1])))
	var along := Vector2(front.y, -front.x)
	var low := INF
	var high := -INF
	for q: Vector2 in HamletSky.byre_posts(b):
		var g := _ground((at[0] as Vector2) + along * q.x + front * q.y)
		low = minf(low, g)
		high = maxf(high, g)
	if high - low > float(HamletSky.rules().get("byre_slope_m", 0.4)):
		return
	var row := {"b": b, "at": at, "y": high, "ids": [], "node": null, "look": null}
	for q: Vector2 in HamletSky.byre_posts(b):
		_posts.append((at[0] as Vector2) + along * q.x + front * q.y)
	for i in herd.size():
		var o: Beast = herd[i]
		var st := HamletSky.byre_stall(b, at, i)
		_stalls[o.id] = [st[0], st[1], (st[0] as Vector2) + front * (float(b["d"]) * 0.5 + 0.8 - ((st[0] as Vector2) - (at[0] as Vector2)).dot(front))]
		(row["ids"] as Array).append(o.id)
	byres.append(row)
	var body := HamletSky.byre_body(b)
	body.name = "Byre_%d" % byres.size()
	add_child(body)
	body.transform = Transform3D(Basis(Vector3.UP, float(at[1])), Vector3((at[0] as Vector2).x, high, (at[0] as Vector2).y))
	row["node"] = body
	if _woke_wet:
		settle_under(herd)
	if visuals:
		row["look"] = [null]
		_byre_task = WorkerThreadPool.add_task(_grow_byre.bind(b, row["look"]), false, "byre")


static func _grow_byre(b: Dictionary, into: Array) -> void:
	into[0] = HamletSky.byre_surfaces(b)


func _tend_byres(dt: float) -> void:
	if _byre_task >= 0:
		if not WorkerThreadPool.is_task_completed(_byre_task):
			return
		WorkerThreadPool.wait_for_task_completion(_byre_task)
		_byre_task = -1
		var row: Dictionary = byres[-1]
		var ow: Variant = world.get(&"overworld") if world != null else null
		var mi := MeshInstance3D.new()
		var m := ArrayMesh.new()
		for sf: Array in (row["look"] as Array)[0]:
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sf[0] as Array)
			if ow is Object and is_instance_valid(ow):
				m.surface_set_material(m.get_surface_count() - 1, (ow as Object).call(&"material"))
		mi.mesh = m
		mi.visibility_range_end = 160.0
		(row["node"] as Node).add_child(mi)
		row["look"] = null
	elif not _byre_todo.is_empty():
		_byre_wait -= dt
		if _byre_wait <= 0.0:
			_raise_byre()


## Everybody where the weather has long put them: under the roof, or by the wall.
func settle_under(some: Array = beasts) -> void:
	if not sheltering:
		return
	for b: Beast in some:
		if b.mode == Mode.FLY:
			continue
		if not b.day.is_empty() and b.out:                # they are home before the storm
			_go_by_day(b, 0)
		var to := Vector2.INF
		if _stalls.has(b.id):
			to = (_stalls[b.id] as Array)[0]
			b.yaw = float((_stalls[b.id] as Array)[1])
		elif b.pen == "":
			to = _under_wall(b)
		if to == Vector2.INF:
			continue
		b.pos = to
		b.y = _ground(to)
		b.goal = to
		b.mode = Mode.DO
		b.stand_yaw = INF
		b.clip = String(b.habit.get("stand", "stand"))
		b.left = _draw_f(b, 5.0, 30.0)
		if b.body != null:
			b.body.transform = Transform3D(Basis(Vector3.UP, b.yaw), Vector3(b.pos.x, b.y, b.pos.y))


## Whether `b` is under its roof now (tests).
func under_roof(b: Beast) -> bool:
	return _stalls.has(b.id) and b.pos.distance_to((_stalls[b.id] as Array)[0]) < 0.5


## The rows of the data that belong to this yard's settlement (a row without `settlement` is the data's own).
func _of_here(rows: Array) -> Array:
	var home := String(_doc.get("settlement", ""))
	return rows.filter(func(r: Variant) -> bool: return String((r as Dictionary).get("settlement", home)) == settlement)


## Who grazes here follows the land the valley wears (HomeLand.wear, `herds`): goats where it is dry, horses on the steppe.
func _by_land(rows: Array) -> Array:
	var land: Variant = world.get(&"home_land") if world != null else null
	var herds: Dictionary = preload("res://world/region/home_land.gd").wear(land if land is String else "").get("herds", {})
	if herds.is_empty():
		return rows
	var out: Array = []
	for r: Dictionary in rows:
		var f := r.merged(herds.get(String(r["id"]), {}) as Dictionary, true)
		if int(f.get("n", 1)) > 0:
			out.append(f)
	return out


func _place(f: Dictionary, centre: Vector2) -> void:
	if not _trunks_given:
		_find_trunks(centre, float(f.get("radius_m", 5.0)) + 8.0)
	var habit := ((_doc["habits"] as Dictionary).get(String(f["habit"]), {}) as Dictionary).duplicate()
	habit["_coats"] = {}
	var coats: Array = f.get("coats", []) as Array
	for i in int(f.get("n", 1)):
		var b := Beast.new()
		b.id = AiData.key_id("%s/%d" % [String(f["id"]), i])
		b.species = String(f["species"])
		b.habit = habit
		if habit.has("shadow_m"):
			_shadow_of[b.species] = float(habit["shadow_m"])
		b.home = centre
		b.radius = float(f.get("radius_m", 5.0))
		b.ring = bool(f.get("ring", false))
		b.den = centre
		b.den_r = b.radius
		if f.get("day", null) is Dictionary:
			b.day = (f["day"] as Dictionary).duplicate()
			var hrs: Array = b.day["out"]
			b.day["_out"] = [AiData.parse_hm(String(hrs[0])), AiData.parse_hm(String(hrs[1]))]
			if b.day.has("drink"):
				b.day["_drink"] = AiData.parse_hm(String((b.day["drink"] as Dictionary)["from"]))
			_go_by_day(b, _stage_now(b))
		if pens != null and f.get("pen", null) is String and pens.pens.has(String(f["pen"])):
			b.pen = String(f["pen"])
			b.radius = (pens.pens[b.pen]["half"] as Vector2).length()
		if not coats.is_empty():
			(habit["_coats"] as Dictionary)[b.id] = String(coats[i % coats.size()])
		var ok := _put(b)
		if not ok and b.out and b.day.has("at"):      # no room for it out there today: it stays in
			b.day = {}
			_go_by_day(b, 0)
			ok = _put(b)
		if not ok:
			continue
		b.play.phase = _draw_f(b, 0.0, 1.0)
		_choose(b)
		b.left *= _draw_f(b, 0.1, 1.0)
		var solid: Array = habit.get("body", []) as Array
		if solid.size() == 3:
			b.body = AnimatableBody3D.new()
			b.body.name = "Body_%s_%d" % [String(f["id"]), i]
			b.body.sync_to_physics = false
			b.body.collision_layer = 1
			b.body.collision_mask = 0
			var cs := CollisionShape3D.new()
			var cap := CapsuleShape3D.new()
			cap.radius = float(solid[0])
			cap.height = float(solid[1])
			cs.shape = cap
			cs.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, float(solid[2]), 0.0))
			b.body.add_child(cs)
			add_child(b.body)
			b.body.transform = Transform3D(Basis(Vector3.UP, b.yaw), Vector3(b.pos.x, b.y, b.pos.y))
		beasts.append(b)


## Sets it down somewhere on the ground it has now; false where there is no room.
func _put(b: Beast) -> bool:
	for _try in 90:
		var ang := _draw_f(b, 0.0, TAU)
		b.pos = b.home + Vector2(cos(ang), sin(ang)) * b.radius * sqrt(_draw_f(b, 0.0, 1.0))
		if not (_at_home(b, b.pos) and _open(b.pos) and _grass(b, b.pos) and _apart(b, b.pos)):
			continue
		b.yaw = _draw_f(b, -PI, PI)
		var lv := _level(b, b.pos, b.yaw)
		if not lv.is_empty():
			b.pos = lv[0]
			b.yaw = float(lv[1])
		b.y = _ground(b.pos)
		return true
	return false


## Whether it is the hour at which it is on its day's ground. Foul weather keeps them in.
func _wants_out(b: Beast) -> bool:
	if clock == null:
		return true
	var w: Array = b.day["_out"]
	return not sheltering and AiData.in_window(int(clock.minute_f()), int(w[0]), int(w[1]))


## Where the hour has it: 0 at home, 1 out, 2 at the water.
func _stage_now(b: Beast) -> int:
	if not _wants_out(b):
		return 0
	return 2 if b.day.has("_drink") and clock != null and int(clock.minute_f()) >= int(b.day["_drink"]) else 1


## Its ground from now on: the day's, the water's edge, or the one it sleeps on.
func _go_by_day(b: Beast, stage: int) -> void:
	b.stage = stage
	b.out = stage > 0
	var there: Dictionary = b.day if stage == 1 else (b.day["drink"] if stage == 2 else {})
	b.home = there.get("at", b.den)
	b.radius = float(there.get("radius_m", b.den_r)) if there.has("at") else b.den_r


## The lanes from one of its grounds to another.
static func _lanes_between(day: Dictionary, from: int, to: int) -> PackedVector2Array:
	var way := PackedVector2Array()
	if from + to == 1:
		way = (day.get("way", way) as PackedVector2Array).duplicate()
		if from == 1:
			way.reverse()
	elif day.has("drink"):
		var by_grass := from + to == 3
		way = ((day["drink"] as Dictionary)["way" if by_grass else "home"] as PackedVector2Array).duplicate()
		if from == 2 and by_grass or from == 0:
			way.reverse()
	return way


## The hour turned for it: it sets off along the lanes, one behind the other. Where nobody looks on it is there at once.
func _turn_day(b: Beast, seen: bool) -> void:
	var was := b.stage
	_go_by_day(b, _stage_now(b))
	b.way = PackedVector2Array()
	if not b.day.has("at"):
		b.mode = Mode.DO
		if b.out and _put(b) and seen:                # they come in over the roofs
			b.pos = b.home + Vector2.from_angle(float(b.id % 7)) * 28.0
			b.up = float(b.habit.get("fly_up_m", 5.0)) * 1.6
			b.yaw = (b.home - b.pos).angle_to(Vector2.DOWN)
			b.mode = Mode.FLY
			b.left = _draw_f(b, 0.0, 4.0)
		elif not b.out and seen:
			b.mode = Mode.FLY
			b.left = 6.0
		return
	if not seen:
		if not _put(b):
			b.pos = b.home
			b.y = _ground(b.pos)
		_choose(b)
		return
	var lanes := _lanes_between(b.day, was, b.stage)
	var aside := lerpf(-0.55, 0.55, fposmod(float(b.id) * 0.618, 1.0))      # not all in one track
	for i in lanes.size():
		var d := (lanes[mini(i + 1, lanes.size() - 1)] - lanes[maxi(i - 1, 0)]).normalized()
		var q := lanes[i] + Vector2(-d.y, d.x) * aside
		var from := b.way[b.way.size() - 1] if not b.way.is_empty() else b.pos
		b.way.append(q if _open(q) and _clear_line(from, q) else lanes[i])
	b.mode = Mode.WAY
	b.wait = lerpf(0.0, 9.0, fposmod(float(b.id) * 0.381, 1.0))            # it waits its turn at the gate
	b.rest = 0.0


func teardown() -> void:
	if _torn_down:
		return
	_torn_down = true
	if _byre_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_byre_task)
		_byre_task = -1
	byres.clear()
	pens = null
	beasts.clear()
	_crowds.clear()
	for c in get_children():
		remove_child(c)
		c.free()
	world = null
	clock = null
	nav = null


func _exit_tree() -> void:
	teardown()


func _draw_f(b: Beast, lo: float, hi: float) -> float:
	b.n += 1
	return RealmRng.draw_float_range(world_seed, b.id, RealmRng.STREAM_MON_BESTIARY, b.n, 0, lo, hi)


func _ground(p: Vector2) -> float:
	return float(world.call(&"ground_y_at", p.x, p.y)) if world != null and world.has_method(&"ground_y_at") else 0.0


## The trees round a flock's ground (VoxelOverworld keeps them in 32 m cells).
func _find_trunks(c: Vector2, r: float) -> void:
	if not _solids_read:
		_solids_read = true
		_solids = flora_solids(world)
	for p in _solids:
		if p.distance_to(c) < r:
			_trunks.append(p)


## Where the trees, thickets and rocks of the world stand (x, z), read from the collision boxes VoxelOverworld gives
## them near the ground. Those are made with and without visuals, so a headless test sees the same trunks as the
## game (the overworld's own tree list is filled only when it draws).
static func flora_solids(p_world: Object) -> PackedVector2Array:
	var out := PackedVector2Array()
	var ow: Variant = p_world.get(&"overworld") if p_world != null else null
	var croot: Node = (ow as Node).get_node_or_null(^"FloraCollision") if ow is Node else null
	if croot == null:
		return out
	for body: Node in croot.get_children():
		var sb := body as StaticBody3D
		if sb == null:
			continue
		for o in sb.get_shape_owners():
			var size := VoxelOverworld.Bank.size_of(sb.shape_owner_get_shape(o, 0))      # a box, or a bole of eight sides
			if size == Vector3.ZERO:
				continue
			var at := sb.transform * sb.shape_owner_get_transform(o).origin
			var gy: Variant = p_world.call(&"ground_y_at", at.x, at.z) if p_world.has_method(&"ground_y_at") else 0.0
			if at.y - size.y * 0.5 < float(gy) + 1.2:
				out.append(Vector2(at.x, at.z))
	var shrubs: Variant = (ow as Node).get(&"shrub_at")      # they stop nobody, but a beast does not choose to lie down in one
	if shrubs is PackedVector2Array:
		out.append_array(shrubs)
	return out


## Grazing beasts keep out of the crops (`"grass_only": true` in the habit).
func _grass(b: Beast, p: Vector2) -> bool:
	if not bool(b.habit.get("grass_only", false)) or world == null:
		return true
	var ls: Variant = world.get(&"landscape")
	var f: Variant = (ls as Object).get(&"voxel_field") if ls is Object else null
	return f == null or int((f as Object).call(&"mat_at", p.x, p.y)) in GRASS


## No fence through a trunk or a wall.
func _fence_taken(p: Vector2) -> bool:
	if nav != null and nav.box_index_at(p, 0.1) >= 0:
		return true
	if _keep_out.is_valid() and bool(_keep_out.call(p)):
		return true
	for t in _trunks:
		if t.distance_squared_to(p) < 0.6 * 0.6:
			return true
	return false


## Whether nothing stands on the straight line between.
func _clear_line(a: Vector2, b: Vector2) -> bool:
	var n := maxi(1, ceili(a.distance_to(b) / 0.5))
	for i in n + 1:
		if not _open(a.lerp(b, float(i) / float(n))):
			return false
	return true


## Where it may be put down or sent: inside its pen or ring, and for a free animal within its radius of home.
func _at_home(b: Beast, p: Vector2) -> bool:
	if b.pen != "" or b.ring:
		return _in_pen(b, p)
	return p.distance_to(b.home) <= b.radius


func _open(p: Vector2) -> bool:
	if HandBars.barred(p, false):              # lane DG: what a player built or dug
		return false
	if nav != null and nav.box_index_at(p) >= 0:
		return false
	if _keep_out.is_valid() and bool(_keep_out.call(p)):
		return false
	for t in _trunks:
		if t.distance_squared_to(p) < TRUNK_M * TRUNK_M:
			return false
	for t in _posts:
		if t.distance_squared_to(p) < 0.4 * 0.4:
			return false
	return world == null or not world.has_method(&"is_walkable") or bool(world.call(&"is_walkable", Vector3(p.x, _ground(p), p.y)))


func _apart(b: Beast, p: Vector2) -> bool:
	var f := CreatureGround.feet(b.species)
	var gap := 1.9 if not (b.habit.get("body", []) as Array).is_empty() else maxf(0.6, f.y + f.z + 0.5)      # a body's length and a little
	for o in beasts:
		if o != b and (o.goal if o.mode != Mode.DO else o.pos).distance_to(p) < gap:
			return false
	return true


## Where near `p` this animal can stand with level feet: [place, heading], or empty.
func _level(b: Beast, p: Vector2, yaw: float) -> Array:
	return CreatureGround.settle(b.species, func(x: float, z: float) -> float: return _ground(Vector2(x, z)), p, yaw,
		func(q: Vector2) -> bool: return _in_pen(b, q) and _open(q) and _grass(b, q) and _apart(b, q))


## Whether `q` is inside what keeps this animal: its fenced pen (a body's width from the rails), or its ring. True for
## an animal that has neither.
func _in_pen(b: Beast, q: Vector2) -> bool:
	if b.pen != "":
		return pens.inside(b.pen, q, 1.5 if not (b.habit.get("body", []) as Array).is_empty() else 0.9)
	return not b.ring or q.distance_to(b.home) <= b.radius


func _is_night() -> bool:
	return clock != null and AiData.in_window(int(clock.minute_f()), int(_night[0]), int(_night[1]))


## Picks what to do next: one of its habits, by weight.
func _choose(b: Beast) -> void:
	b.mode = Mode.DO
	if sheltering and _stalls.has(b.id):
		var st: Array = _stalls[b.id]
		if b.pos.distance_to(st[0]) > 0.4:
			for k: int in [0, 2]:                        # straight in, else round to its open side first
				if b.pos.distance_to(st[k]) > 0.4 and _can_go(b, st[k]):
					b.goal = st[k]
					b.mode = Mode.GO
					return
			if b.pos.distance_to(st[2]) <= 0.4:           # a post or a neighbour's rump: it squeezes by
				b.goal = st[0]
				b.mode = Mode.GO
				return
			_tries[b.id] = int(_tries.get(b.id, 0)) + 1
			if int(_tries[b.id]) % 6 != 0 and _wander(b):       # something is in its way: a few steps aside, and again
				return
		else:
			b.stand_yaw = float(st[1])
	elif sheltering and b.pen == "" and (not b.ring or not _houses.is_empty()):
		var at := _under_wall(b)
		if at != Vector2.INF and b.pos.distance_to(at) > 0.4 and _can_go(b, at):
			b.goal = at
			b.mode = Mode.GO
			return
	if _is_night() or sheltering:
		b.clip = String(b.habit.get("sleep", "stand"))
		b.left = _draw_f(b, 20.0, 60.0)
		return
	var todo: Array = b.habit.get("do", []) as Array
	var total := 0.0
	for d: Dictionary in todo:
		total += float(d["w"])
	var roll := _draw_f(b, 0.0, total)
	for d: Dictionary in todo:
		roll -= float(d["w"])
		if roll <= 0.0:
			b.clip = String(d["clip"])
			var s: Array = d["s"]
			b.left = _draw_f(b, float(s[0]), float(s[1]))
			return
	b.clip = String(b.habit.get("stand", "stand"))
	b.left = 2.0


## The nearest open spot against a wall round where `b` lives (found once), or INF.
func _under_wall(b: Beast) -> Vector2:
	if _walls.has(b.id):
		return _walls[b.id]
	var best := Vector2.INF
	if nav != null:
		for ring in range(1, 13):
			for k in 16:
				var p := b.home + Vector2.from_angle(TAU * float(k) / 16.0 + float(b.id) * 0.13) * float(ring)
				if nav.box_index_at(p, WALL_M + 0.5) >= 0 and nav.box_index_at(p, WALL_M) < 0 and _open(p) and _apart(b, p):
					best = p
					break
			if best != Vector2.INF:
				break
	elif not _houses.is_empty():
		var near := INF
		for r: Rect2 in _houses:                         # a settlement's: the nearest open spot along its houses' walls
			var g := r.grow(WALL_M)
			for k in 24:
				var u := (float(k % 6) + 0.5) / 6.0
				var p: Vector2 = [Vector2(lerpf(g.position.x, g.end.x, u), g.position.y), Vector2(lerpf(g.position.x, g.end.x, u), g.end.y),
					Vector2(g.position.x, lerpf(g.position.y, g.end.y, u)), Vector2(g.end.x, lerpf(g.position.y, g.end.y, u))][k / 6]
				var d := p.distance_to(b.home)
				if d < near and d < b.radius + 3.0 and _at_home(b, p) and _open(p) and _apart(b, p):
					near = d
					best = p
	_walls[b.id] = best
	return best


func _walk_somewhere(b: Beast) -> void:
	if not _wander(b):
		_choose(b)


## Sends it to a place near by; false when there is none.
func _wander(b: Beast) -> bool:
	var st: Array = b.habit.get("step_m", [1.0, 3.0]) as Array
	for _try in 5:
		var ang := _draw_f(b, 0.0, TAU)
		var p := b.pos + Vector2(sin(ang), cos(ang)) * _draw_f(b, float(st[0]), float(st[1]))
		var lv := _level(b, p, ang)
		if lv.is_empty():
			continue
		p = lv[0]
		if _at_home(b, p) and _can_go(b, p) and _apart(b, p):
			b.goal = p
			b.stand_yaw = float(lv[1])
			b.mode = Mode.GO
			return true
	return false


func _can_go(b: Beast, p: Vector2) -> bool:
	if not _in_pen(b, p):
		return false
	if nav != null and not nav.is_clear(b.pos, p) or HandBars.crosses(b.pos, p, false):
		return false
	var n := maxi(2, ceili(b.pos.distance_to(p) / 0.8))
	for i in n:
		var q := b.pos.lerp(p, float(i + 1) / n)
		if not _open(q) or not _grass(b, q):
			return false
	return true


func _run_from(b: Beast, from: Vector2) -> void:
	var fl: Array = b.habit.get("flee_m", [2.0, 4.0]) as Array
	var away := (b.pos - from).normalized() if b.pos.distance_to(from) > 0.05 else Vector2(sin(b.yaw), cos(b.yaw))
	for k in 6:
		var p := b.pos + away.rotated((float(k / 2) + 0.4 * _draw_f(b, 0.0, 1.0)) * 0.55 * (1.0 if k % 2 == 0 else -1.0)) * _draw_f(b, float(fl[0]), float(fl[1]))
		if _can_go(b, p):
			b.goal = p
			b.mode = Mode.FLEE
			return


## `threats`: [{pos: Vector3, gait: String}], one a player slot (the same rows WildlifeHerds takes).
func tick(dt: float, threats: Array) -> void:
	if _torn_down:
		return
	_tend_byres(dt)
	if _lived < FRESH_S:
		_lived += dt
		settle_under()
	var greeting := 0
	var asleep := 0
	var night := _is_night()
	var now := clock.minute_f() if clock != null else 0.0
	var leapt := absf(wrapf(now - _was_min, -720.0, 720.0)) > 20.0      # he slept, or waited: they are where they would be by now
	_was_min = now
	var near_of: Dictionary = {}
	_horses.clear()
	if is_inside_tree():
		for h: Node in get_tree().get_nodes_in_group(&"horses"):
			var hp := (h as Node3D).global_position
			_horses.append(Vector2(hp.x, hp.z))
	for c: CreatureCrowd in _crowds.values():
		c.begin()
	for b in beasts:
		var d := INF
		var who := Vector2.ZERO
		var gait := ""
		for th: Dictionary in threats:
			var tp: Vector3 = th["pos"]
			var q := Vector2(tp.x, tp.z)
			if b.pos.distance_to(q) < d:
				d = b.pos.distance_to(q)
				who = q
				gait = String(th.get("gait", "run"))
		var seen := d <= float(b.habit.get("draw_m", _draw_m)) or threats.is_empty()
		if not b.day.is_empty() and _stage_now(b) != b.stage and b.mode != Mode.FLY and (not seen or leapt or b.day.has("at") or b.habit.has("flies")):      # led away where nobody looks
			_turn_day(b, seen and not leapt)
		if leapt and b.mode == Mode.WAY:
			_arrive(b)
		if not seen:
			if b.mode == Mode.WAY:                    # nobody sees it go: it is there
				_arrive(b)
			continue
		if not b.day.is_empty() and not b.out and not b.day.has("at"):
			if b.mode != Mode.FLY:
				continue                              # birds are at roost
		near_of[b.species] = minf(float(near_of.get(b.species, INF)), d)
		var was := b.pos
		_live(b, dt, d, who, gait)
		greeting += 1 if b.mode == Mode.GREET else 0
		asleep += 1 if night and b.mode == Mode.DO else 0
		_show(b, dt, b.pos.distance_to(was))
	var total := 0
	for sp: String in _crowds:
		var c := _crowds[sp] as CreatureCrowd
		total += c.finish()
		var casts := float(near_of.get(sp, INF)) < float(_shadow_of.get(sp, _shadow_m))
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	counts["drawn"] = total
	counts["greeting"] = greeting
	counts["asleep"] = asleep


func _live(b: Beast, dt: float, d: float, who: Vector2, gait: String) -> void:
	if HandBars.about(b.pos):                  # lane DG: a wall put round it, or across its way
		if HandBars.barred(b.pos, false):
			b.pos = HandBars.slide(b.pos, b.pos, dt, false)
			b.y = _ground(b.pos)
			b.mode = Mode.DO
		elif b.mode in [Mode.GO, Mode.FLEE] and HandBars.crosses(b.pos, b.goal, false):
			b.mode = Mode.DO
			b.left = 0.0
	b.left -= dt
	b.rest = maxf(0.0, b.rest - dt)
	if b.mode == Mode.WAY:
		_on_way(b, dt, d, who)
		return
	if b.mode == Mode.FLY:
		_wing(b, dt, d)
		return
	var shy := float(b.habit.get("shy_m", 0.0)) * (0.5 if gait == "sneak" else 1.0)
	if d < shy and b.mode != Mode.FLEE:
		if bool(b.habit.get("flies", false)):
			_put_up(b)
			return
		_run_from(b, who)
	var stop := STOP_SHORT_M
	for h in _horses:
		if h.distance_to(who) < 0.8:
			stop = HORSE_M + 0.3                  # he sits up in the saddle: greet him from beside her
		if b.mode != Mode.FLEE and h.distance_to(b.pos) < HORSE_M * 0.75:
			_run_from(b, h)                       # she is about to tread on it
	if b.mode in [Mode.DO, Mode.GO] and b.rest <= 0.0 and d < float(b.habit.get("greets_m", 0.0)) and gait in ["sneak", "walk"] and int(counts["greeting"]) == 0 and not _is_night() and not sheltering:
		b.mode = Mode.GREET                      # one dog at a time: two would sit in one another
		counts["greeting"] = 1
		b.rest = float(b.habit.get("greet_rest_s", 50.0))
		var gs: Array = b.habit.get("greet_s", [8, 14]) as Array
		b.left = _draw_f(b, float(gs[0]), float(gs[1]))
		greetings += 1
	match b.mode:
		Mode.DO:
			if b.stand_yaw != INF and _turn(b, Vector2(sin(b.stand_yaw), cos(b.stand_yaw)), dt * 0.5) < 0.02:
				b.stand_yaw = INF
			if b.left <= 0.0:
				if _is_night() or sheltering:
					_choose(b)
				else:
					_walk_somewhere(b)
		Mode.GO:
			if not (b.habit.get("body", []) as Array).is_empty() and d < PLAYER_GAP_M + 0.6 and (who - b.pos).dot(b.goal - b.pos) > 0.0:
				b.clip = String(b.habit.get("stand", "stand"))       # somebody is in the way: it waits
			elif _step(b, dt, float(b.habit.get("walk_mps", 0.6)), "walk", 0.0):
				_choose(b)
		Mode.FLEE:
			if _step(b, dt, float(b.habit.get("run_mps", 2.0)), String(b.habit.get("run_clip", "run")), 0.0):
				_choose(b)
				if b.pen == "" and not b.ring:
					b.home = b.home if b.pos.distance_to(b.home) < b.radius * 2.0 else b.home.lerp(b.pos, 0.2)
		Mode.GREET:
			b.goal = who
			if b.left <= 0.0 or d > float(b.habit.get("greets_m", 0.0)) * 1.8:
				b.goal = b.home
				b.mode = Mode.GO
				if not _can_go(b, b.goal):
					_choose(b)
			elif d > stop + (0.08 if b.clip == String(b.habit.get("run_clip", "run")) else 0.9):
				var to := b.pos + (who - b.pos).normalized() * minf(0.6, d)
				if (nav != null and not nav.is_clear(b.pos, to)) or not _in_pen(b, to) or HandBars.crosses(b.pos, to, false):
					_choose(b)
				else:
					_step(b, dt, float(b.habit.get("run_mps", 2.0)), String(b.habit.get("run_clip", "run")), stop)
			else:
				_turn(b, who - b.pos, dt)
				var gc: Array = b.habit.get("greet_clips", ["stand"]) as Array
				b.clip = String(gc[0]) if fmod(b.left, 9.0) > 5.0 or gc.size() == 1 else String(gc[1])


## Along the lanes, at a drover's pace. It waits for whoever stands in its way, and for the one before it.
func _on_way(b: Beast, dt: float, d: float, who: Vector2) -> void:
	if b.wait > 0.0:
		b.wait -= dt
		b.clip = String(b.habit.get("stand", "stand"))
		return
	if b.way.is_empty():
		_arrive(b, true)
		return
	b.goal = b.way[0]
	var to := (b.goal - b.pos).normalized()
	b.clip = String(b.habit.get("stand", "stand"))
	b.rest += dt * 2.0                                # how long it has not got on
	if b.rest > 25.0 and (b.way.size() == 1 or _clear_line(b.pos, b.way[1]) or b.rest > 120.0):      # something was put in the lane: it goes round where it can
		b.rest = 0.0
		b.way.remove_at(0)
		return
	if d < PLAYER_GAP_M + 0.3 and (who - b.pos).dot(to) > 0.0:
		return
	for o in beasts:
		if o != b and o.mode == Mode.WAY and o.wait <= 0.0 and o.species == b.species and o.pos.distance_squared_to(b.pos) < 1.2 and (o.pos - b.pos).dot(to) > 0.3 and o.way.size() <= b.way.size():
			b.rest = maxf(0.0, b.rest - dt * 2.0)          # its turn comes: that is no hindrance
			return
	var was := b.pos
	if _step(b, dt, float(b.habit.get("way_mps", 1.1)), "walk", 0.0):
		b.way.remove_at(0)
	if b.pos != was:
		b.rest = 0.0


## It has got where its day or its night is. Seen to come, it walks to a place of its own there.
func _arrive(b: Beast, seen := false) -> void:
	b.way = PackedVector2Array()
	b.rest = 0.0
	if seen and not _in_pen(b, b.pos):                 # through the gate, and on into it on foot
		b.way.append(b.pos.move_toward(b.home, b.pos.distance_to(b.home) - b.radius * 0.6))
		b.mode = Mode.WAY
		return
	b.mode = Mode.DO
	if not seen:
		_put(b)
	for _try in 12:
		var ang := _draw_f(b, 0.0, TAU)
		var p := b.home + Vector2(cos(ang), sin(ang)) * b.radius * 0.9 * sqrt(_draw_f(b, 0.0, 1.0))
		if seen and _open(p) and _apart(b, p) and _can_go(b, p):
			b.goal = p
			b.mode = Mode.GO
			return
	_choose(b)


## A bird goes up, and those about it with it.
func _put_up(b: Beast) -> void:
	for o in beasts:
		if o.species == b.species and o.mode != Mode.FLY and o.out and o.pos.distance_to(b.pos) < 5.0:
			o.mode = Mode.FLY
			o.left = _draw_f(o, 7.0, 15.0)
			o.stand_yaw = INF


## Round and round over its own ground, and down to a free place on it.
func _wing(b: Beast, dt: float, d: float) -> void:
	var speed := float(b.habit.get("fly_mps", 5.0))
	var alt := float(b.habit.get("fly_up_m", 5.0)) * lerpf(0.8, 1.3, fposmod(float(b.id) * 0.618, 1.0))
	var away := not b.out or not b.day.is_empty() and not _wants_out(b)
	if away and b.out:
		_go_by_day(b, 0)
		b.left = 5.0
	if b.left > 0.0 or away or d < float(b.habit.get("shy_m", 3.0)) * 1.6:
		var r := maxf(b.radius, 4.0) * lerpf(0.9, 1.5, fposmod(float(b.id) * 0.381, 1.0))
		var off := b.pos - b.home
		var round_ := off.angle() + 0.5
		b.goal = b.home + Vector2.from_angle(round_) * r if not away else b.pos + Vector2(sin(b.yaw), cos(b.yaw)) * 8.0
		b.up = move_toward(b.up, alt * (2.5 if away else 1.0), dt * 3.2)
		if away and b.left <= 0.0:
			b.mode = Mode.DO                          # gone to its roost
			b.up = 0.0
			return
	else:
		if b.stand_yaw == INF:                        # a place to come down on
			for _try in 8:
				var ang := _draw_f(b, 0.0, TAU)
				var p := b.home + Vector2(cos(ang), sin(ang)) * b.radius * sqrt(_draw_f(b, 0.0, 1.0))
				if _open(p) and _apart(b, p):
					b.goal = p
					b.stand_yaw = ang
					break
			if b.stand_yaw == INF:
				b.left = 3.0
				return
		var far := b.pos.distance_to(b.goal)
		b.up = minf(b.up, move_toward(b.up, far * 0.55, dt * 3.5))
		speed = minf(speed, 1.2 + far * 1.4)
		if far < 0.25 and b.up < 0.12:
			b.up = 0.0
			b.stand_yaw = INF
			_choose(b)
			return
	var to := b.goal - b.pos
	var was := b.yaw
	_turn(b, to, dt * 0.6)
	b.bank = lerpf(b.bank, clampf(-wrapf(b.yaw - was, -PI, PI) / maxf(dt, 0.001) * 0.25, -0.6, 0.6), minf(1.0, dt * 4.0))
	b.pos += (Vector2(sin(b.yaw), cos(b.yaw)) if to.length() > 1.0 else to.normalized()) * minf(to.length(), speed * dt)
	b.y = _ground(b.pos)
	b.clip = String(b.habit.get("fly_clip", "fly"))


func _turn(b: Beast, to: Vector2, dt: float) -> float:
	var want := atan2(to.x, to.y)
	var off := wrapf(want - b.yaw, -PI, PI)
	b.yaw += clampf(off, -TURN * dt, TURN * dt)
	return absf(off)


## One step toward the goal; true once there.
func _step(b: Beast, dt: float, speed: float, clip: String, short: float) -> bool:
	var to := b.goal - b.pos
	var dist := to.length()
	if dist <= short + 0.04:
		return true
	var off := _turn(b, to, dt)
	b.clip = clip
	# It walks the way it is facing, so it turns in an arc and never slides sideways.
	var fwd := Vector2(sin(b.yaw), cos(b.yaw))
	b.pos = HandBars.slide(b.pos, b.pos + (fwd if off > 0.12 else to / dist) * minf(dist - short, speed * dt * clampf(1.2 - off, 0.15, 1.0)), dt, false)
	b.y = _ground(b.pos)
	return false


func _show(b: Beast, dt: float, metres: float) -> void:
	var moved := metres > 0.0 or b.stand_yaw != INF
	if moved or b.play.last == 0 or absf(b.pitch) > 0.01:
		var f := Vector2(sin(b.yaw), cos(b.yaw)) * 0.4
		b.pitch = lerpf(b.pitch, clampf(-atan2(_ground(b.pos + f) - _ground(b.pos - f), 0.8), -0.4, 0.4), minf(1.0, dt * 6.0))
	var flat := Basis(Vector3.RIGHT, b.pitch) if b.up <= 0.0 else Basis(Vector3.BACK, b.bank)
	var xf := Transform3D(Basis(Vector3.UP, b.yaw) * flat, Vector3(b.pos.x, b.y + b.up, b.pos.y))
	if b.body != null and moved:
		b.body.transform = xf
	var c: CreatureCrowd = _crowds.get(b.species)
	if c == null:
		return
	c.advance(b.play, b.clip, dt, metres, 0.15 if b.mode == Mode.FLEE else 0.4)
	c.add(xf, b.play, b.coat)


func drawn_mesh_count() -> int:
	var n := 0
	for c: CreatureCrowd in _crowds.values():
		n += 1 if c.visible else 0
	return n

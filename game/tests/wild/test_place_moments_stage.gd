extends SceneTree
## Cloud Y (docs/cloud/y/MOMENTS.md): every moment in all its tales, played on a stage in a few seconds: the kind's real body on even ground,
## the real engine, script and words; the clock runs in steps of a frame and as fast as the machine can. The same walkthroughs as in the
## living country (game/tests/wild/moments/<kind>.gd, test_place_moments.gd), which stay the proof by keys: here nobody's way is barred by a
## wall, his purse is a number, and the town is not asked.
##   PS1  wrong: it is not over, and he has lost little; half way: kept over a load; right: its end, told on a card, and what it gives
##   PS2  after a load it is over still, and what is different for good stands there
##   PS3  planted: a walkthrough that does nothing ends nothing
##   PS4  a frame of it costs little: `near` and `spots` together, the mean over the play (microseconds)
##   PS5  no SCRIPT ERROR
##   PS7  every end of the tale, set directly (not walked to): its card, what it gives, what lies there for good after a load
##   PS8  at the place's own spot the key is still the place's while the moment is open: its card can be opened (InteractPick itself, from eight
##        sides, also when the body had to be laid a few steps aside); planted: a moment's spot laid on it is caught
##   PS9  a moment waits until physics knows the body it lies on (a stone on a seat lay on the land below it)
##   PS6  everything it sets down is drawn; planted: one drawn outside its canvas is caught
## Args: kinds=<a,b> (default all), tales=<0,1,2>, seeds=<n> (default 1: so many builds of the body)
## Run: godot --headless --path game --script res://tests/wild/test_place_moments_stage.gd -- kinds=tor

const QP := preload("res://tests/qa/qa_play_lib.gd")
const SitePlanT := preload("res://world/grammar/valley_site_plan.gd")
const FRAME := 1.0 / 60.0
const MOST_US := 400.0

var checks := 0
var fails := 0
var lv: StageValley = null
var pl: StagePlaces = null
var p: Hands = null
var shows := false                       # drawn as well (moment_shots.gd)


class StageSession extends ValleySession:
	pass


class StageClock extends RefCounted:
	var t := 2 * 1440 + 600
	func get_tick() -> int:
		return t


class StageWorld extends Node3D:
	var overworld: VoxelOverworld = null        # moment_shots.gd draws with it
	func ground_y_at(_x: float, _z: float) -> float:
		return 0.0


class StageActor extends Node3D:
	var is_swimming := false


class StageValley extends Node3D:
	var session: ValleySession = null
	var local_slot := 0
	var player_actor: StageActor = null
	var world: StageWorld = null
	var ai_director: RefCounted = null          # moment_shots.gd: who builds the bodies of the people that stand there


class StageMoments extends PlaceMoments:
	func pass_minutes(p_lv: Node, n: int) -> void:
		(ValleyPlaces._session(p_lv).chronicle as StageClock).t += n


class StagePlaces extends ValleyPlaces:
	var kept := WildPlacesStore.new()
	var purse := 60
	var body := 1.0
	var pack: Dictionary = {}
	var card: Dictionary = {}
	var way := Vector3(0, 0, 1)
	func store(_l: Node) -> WildPlacesStore:
		return kept
	func _seed(_l: Node) -> int:
		return 5
	func plan_row(id: String) -> Dictionary:
		for r: Dictionary in plan_list:
			if String(r["id"]) == id:
				return r
		return {}
	func facing(_l: Node) -> Vector3:
		return way
	func sky_of_place(_l: Node, _p: Dictionary) -> Dictionary:
		return PoiSky.MILD
	func reveal_near(_l: Node, _f: Vector3, _r: float, _n := 1) -> Array:
		return []
	var lore: Dictionary = {}                                 # nobody keeps a Chronicle on a stage; a walkthrough may
	func lore_facts(_l: Node, _p: Dictionary) -> Dictionary:
		return lore
	func _money(_l: Node) -> int:
		return purse
	func _pay(_l: Node, d: int) -> void:
		purse += d
	func _heal(_l: Node, k: float) -> void:
		body = clampf(body + k, 0.0, 1.0)
	func give(_l: Node, goods: Array) -> Dictionary:
		for g: Dictionary in goods:
			pack[String(g["id"])] = int(pack.get(String(g["id"]), 0)) + int(g["count"])
		return {"ok": true}
	func open_moment(_l: Node, _id: String, spec: Dictionary) -> void:
		card = spec


## The player's hands and feet as the walkthroughs know them (QA's play library), without a country.
class Hands extends RefCounted:
	var t: SceneTree = null
	var v: StageValley = null
	var us := 0.0
	var n := 0
	func frames(k: int) -> void:
		for i in k:
			t.call(&"step")
			if i % 30 == 29:
				await t.physics_frame                    # what was set down gets its walls
	func key(name: String, _h := 1) -> void:
		if name == "E":
			var pl: StagePlaces = t.get(&"pl")
			if pl.card.is_empty():
				var best := {}
				var least := INF
				for c: Dictionary in pl.moments.candidates(v.player_actor.global_position):
					var d := PlaceMoment.flat(c["pos"], v.player_actor.global_position)
					if d < least:
						least = d
						best = c
				if not best.is_empty():
					pl.moments.use(String(best["id"]), String(best["key"]))
		await frames(2)
	func card_ids() -> PackedStringArray:
		var out := PackedStringArray()
		for c: Dictionary in (t.get(&"pl") as StagePlaces).card.get("choices", []):
			out.append(String(c["id"]))
		return out
	func press_card(id: String) -> bool:
		var pl: StagePlaces = t.get(&"pl")
		if not id in card_ids():
			return false
		pl.card = {}
		pl.moments.chose(id)
		await frames(3)
		return true
	func close_all() -> int:
		(t.get(&"pl") as StagePlaces).card = {}
		(t.get(&"pl") as StagePlaces).moments.put_away()      # as ValleyPlaces does it when the card is closed
		return 0
	func hud_prompt() -> String:
		var cs := (t.get(&"pl") as StagePlaces).moments.candidates(v.player_actor.global_position)
		return String(cs[0]["text"]) if not cs.is_empty() else ""
	func look_at(to: Vector3) -> void:
		var d := to - v.player_actor.global_position
		if Vector2(d.x, d.z).length() > 0.01:
			(t.get(&"pl") as StagePlaces).way = Vector3(d.x, 0.0, d.z).normalized()
	func walk_keys(to: Vector3, stop := 1.5, max_s := 60.0, sprint := false) -> float:
		var a := v.player_actor
		var mps := 5.6 if sprint else 3.0
		for i in int(max_s / FRAME):
			var left := PlaceMoment.flat(a.global_position, to)
			if left <= stop or not (t.get(&"pl") as StagePlaces).card.is_empty():
				break
			look_at(to)
			var s := minf(mps * FRAME, left)
			var q := a.global_position + (t.get(&"pl") as StagePlaces).way * s
			a.global_position = Vector3(q.x, lerpf(a.global_position.y, to.y, s / maxf(left, 0.001)), q.z)
			t.call(&"step")
			if i % 60 == 59:
				await t.physics_frame
		return PlaceMoment.flat(a.global_position, to)
	func purse() -> int:
		return (t.get(&"pl") as StagePlaces).purse


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, more := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, "  [" + more + "]" if more != "" else ""])


## One frame of the game.
func step() -> void:
	pl._track_speed(lv, FRAME)
	var t0 := Time.get_ticks_usec()
	pl.moments.tick(lv, FRAME)
	pl.moments.candidates(lv.player_actor.global_position)
	p.us += float(Time.get_ticks_usec() - t0)
	p.n += 1


# ------------------------------------------------------------------ what the walkthroughs ask of `t` (test_place_moments.gd)

func until(_p: Variant, ok: Callable, secs := 20.0) -> bool:
	for i in int(secs * 60.0):
		if bool(ok.call()):
			return true
		await p.frames(1)
	return false


func to_spot(_p: Variant, m: PlaceMoment, key: String, secs := 30.0) -> bool:
	for s: Dictionary in m.spots():
		if String(s["key"]) == key:
			await p.walk_keys(s["at"], 0.4, maxf(secs, 40.0))
			lv.player_actor.global_position.y = (s["at"] as Vector3).y
			await p.frames(6)
			var cs := pl.moments.candidates(lv.player_actor.global_position)
			if cs.any(func(c: Dictionary) -> bool: return String(c["key"]) == key):
				return true
	print("    no spot '%s' (there are %s)" % [key, m.spots().map(func(s: Dictionary) -> String: return String(s["key"]))])
	return false


func do(_p: Variant, m: PlaceMoment, key: String, secs := 30.0) -> bool:
	if not await to_spot(p, m, key, secs):
		return false
	await p.key("E")
	return true


## (the second end is walked by keys, test_place_moments.gd; here `_ends` sets it)
static func second() -> bool:
	return false


func to_hour(_p: Variant, h: float) -> void:
	var c := lv.session.chronicle as StageClock
	c.t += posmod(int(h * 60.0) - posmod(c.t, 1440), 1440)
	await p.frames(2)


func moment(_p: Variant, id: String) -> PlaceMoment:
	for i in 80:
		if pl.moments.live.has(id):
			return pl.moments.live[id]
		await p.frames(30)
	return null


static func spot_of(m: PlaceMoment, key: String) -> Dictionary:
	for s: Dictionary in m.spots():
		if String(s["key"]) == key:
			return s
	return {}


func card_words(_p: Variant) -> String:
	return "%s | %s" % [pl.card.get("title", ""), pl.card.get("body", "")]


# ------------------------------------------------------------------ the stage

## The piece a dungeon's mouth of this kind has (kinds.json, poi_entrance; the three without a row of their own by what lies below them).
const PIECES := {"abandoned_mine": "mine_adit", "barrow": "barrow_mound", "blight_heart": "blight_crater", "buried_city": "buried_street", "cave_mouth": "cave_mouth",
	"crypt": "crypt_stair", "geode_grotto": "geode_mouth", "ice_cave": "ice_mouth", "lava_tube": "lava_tube_mouth", "necromancer_tower": "black_tower", "ossuary": "bone_chapel",
	"overgrown_ziggurat": "ziggurat_door", "sacrificial_altar": "altar_ring", "sinkhole": "sink_pit", "sunken_temple": "temple_steps"}
var _piece: Node3D = null


## A dungeon's mouth on the stage: DB's own piece of that kind (drawn for pictures only), looking another way for every seed.
func _mouth(kind: String, key: int, who := "") -> void:
	var piece := SiteMouths.piece({"seed": key}, {"entrance": PIECES[kind], "tier": 2, "size": "hold"})
	var rot := key % 4
	var out := SitePlanT.turn(rot, Vector2(0, 1))
	var h: Vector2 = piece["half"]
	pl.moments.set_mouths([{"id": "p1", "poi": kind, "pos": Vector2.ZERO, "rot": rot, "y": 0.0, "mouth": out * float(piece["mouth_m"]), "out": out}],
		[{"id": "p1", "kind": "entrance", "half": h if rot & 1 == 0 else Vector2(h.y, h.x)}], key, func(_x: float, _z: float) -> String: return who if who != "" else "hearthfolk", func(_x: float, _z: float) -> String: return LAND.get(who, "temperate_meadow"))      # land: ok, the stage's own meadow
	if is_instance_valid(_piece):
		_piece.free()
	_piece = null
	if shows:
		_piece = MeshInstance3D.new()
		(_piece as MeshInstance3D).mesh = SiteMouths.prefab(piece)["mesh"]
		for si in (_piece as MeshInstance3D).mesh.get_surface_count():
			(_piece as MeshInstance3D).set_surface_override_material(si, pl.bodies._mats()[0])
		lv.add_child(_piece)
		_piece.rotation.y = atan2(out.x, out.y)


func _front() -> float:
	return float(pl.moments.row_of("p1")["lie"]["yaw"])


func _set_up(kind: String, tale: int, key: int) -> PlaceMoment:
	pl.moments.clear()
	pl.kept.places = {}
	pl.kept.slots = {}
	pl.moments.said.clear()                                  # what the play before heard is not this one's
	pl.kept.gen += 1
	pl.card = {}
	pl.pack = {}
	pl.purse = 60
	pl.body = 1.0
	pl.moments.wind_said = {"to": Vector2(0.0, 1.0), "mps": 3.0, "wet": false, "from_deg": 0}
	var mouth := PlaceMoments.at_mouth(kind)
	pl.plan_list = [{"id": "p1", "poi": kind, "pos": Vector3(0, 0, 0)}] if not mouth else []
	pl.moments.built = {}
	if is_instance_valid(pl.bodies):
		pl.bodies.free()
	pl.bodies = PoiBodyStand.new()
	lv.add_child(pl.bodies)
	pl.bodies.setup(lv.world, WildPlaces.Terrain.new(), key, shows)
	pl.bodies.state_of = func(_id: String) -> Dictionary:
		var did := {}
		for k: String in PlaceMoments.body_marks(kind, pl.kept.place("p1")):
			did[k] = 0
		return {"state": "occupied" if String((pl.wp.places[kind] as Dictionary).get("template", "")) in ["work", "dweller", "camp"] else "intact", "marks": {"did": did}, "facts": {"war": false, "famine": false, "prosperity": 1.0, "years": -1, "season": "summer"}}
	var who := PlaceMoments.people_of(tale)
	pl.bodies.set_rows(pl.plan_list, func(_x: float, _z: float) -> String: return who if who != "" else "hearthfolk", func(_x: float, _z: float) -> String: return LAND.get(who, "temperate_meadow"))      # land: ok, the stage's own meadow
	if mouth:
		_mouth(kind, key, who)
	elif is_instance_valid(_piece):
		_piece.free()
	pl.kept.place("p1")[PlaceMoments.TALE] = tale
	lv.player_actor.global_position = Vector3(0, 0, 30).rotated(Vector3.UP, _front())
	var t0 := Time.get_ticks_msec()
	while not mouth and Time.get_ticks_msec() - t0 < 30000:              # it grows on a worker, by the clock and not by frames
		pl.bodies.tend([lv.player_actor.global_position] as Array[Vector3], 12.0, 0.0)
		if pl.bodies.is_settled("p1"):
			break
		OS.delay_msec(5)
		await process_frame
	for i in 4:
		await physics_frame
	return await moment(p, "p1")


## A save and a load: the numbers through JSON, as the store does it; nothing else of the old state is left.
func _reload() -> PlaceMoment:
	var shared: Dictionary = JSON.parse_string(JSON.stringify(pl.kept.save_shared_dict()))
	var slot: Dictionary = JSON.parse_string(JSON.stringify(pl.kept.to_dict(0)))
	pl.kept.load_shared_dict(shared)
	pl.kept.from_dict(0, slot)
	pl.card = {}
	lv.player_actor.global_position = Vector3(0, 0, 30).rotated(Vector3.UP, _front())
	await p.frames(60)
	return await moment(p, "p1")


static func _has(g: GDScript, f: String) -> bool:
	return g.get_script_method_list().any(func(q: Dictionary) -> bool: return String(q["name"]) == f)


static func _nums(m: PlaceMoment) -> Dictionary:
	var out := {}
	for k: String in m.state():
		if k.begins_with(PlaceMoment.PRE):
			out[k] = int(m.state()[k])
	return out


func _run() -> void:
	var trap := QP.ErrorTrap.new()
	OS.add_logger(trap)
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_stage()
	var kinds: Array = Array(String(args["kinds"]).split(",")) if args.has("kinds") else PlaceMoments.kinds()
	for kind: String in kinds:
		for ts: int in _tales(kind, String(args.get("tales", "all"))):
			for sd in int(args.get("seeds", 1)):
				await _play(kind, ts, 101 + sd * 7)
			await _ends(kind, ts)
	_gate("PS6", pl.moments.empty.is_empty(), "everything set down is drawn", str(pl.moments.empty))
	pl.moments.shape(pl.moments.live.values()[0], "nothing", Vector2.ONE, 1.0, func(c: PoiCanvas) -> void: c.blob("stone", Vector3.ZERO, Vector3(0.5, 0.5, 0.5)), false).free()
	_gate("PS6p", pl.moments.empty.size() > 0 and pl.moments.empty[-1].ends_with("nothing"), "planted: a thing drawn in metres, outside its canvas, is caught")
	if pl.moments.built.has("p1"):                            # (a mouth has no body of the contract to wait for: one that has is set down)
		await _set_up("tor", 0, 101)
	pl.moments._stood.clear()
	var at_once: bool = pl.moments._is_solid("p1")
	for i in 3:
		await physics_frame
	_gate("PS9", not at_once and pl.moments._is_solid("p1"), "a body seen in this frame for the first time is no ground yet; two steps of physics later it is")
	_gate("PS5", trap.count == 0, "no SCRIPT ERROR", str(trap.lines.slice(0, 5)))
	print("test_place_moments_stage: %d/%d passed" % [checks - fails, checks])
	pl.moments.clear()
	lv.queue_free()
	await process_frame
	quit(1 if fails > 0 else 0)


## all: the three and every people's own; own: only these; else numbers or names of peoples with commas between.
static func _tales(kind: String, said: String) -> Array[int]:
	var d := PlaceMoments.doc_of(kind)
	var own: Array[int] = []
	for who: String in d.get("peoples", {}):
		own.append(PlaceMoments.own_tale(d, who))
	if said == "own":
		return own
	if said == "all":
		return ([0, 1, 2] as Array[int]) + own
	var out: Array[int] = []
	for q in said.split(","):
		var t := int(q) if q.is_valid_int() else PlaceMoments.own_tale(d, q)
		if t >= 0:
			out.append(t)
	return out


## A people's own tale is played in a land where that people lives.
const LAND := {"fjordfolk": "pine_upland", "clanfolk": "highland_moor", "fenfolk": "fen", "imperial": "karst", "wellfolk": "oasis", "forgefolk": "ashlands",
	"steppe_riders": "steppe", "hedgefolk": "witchwood", "canopy_kin": "jungle"}


func _stage() -> void:
	PoiBody.warm()
	lv = StageValley.new()
	root.add_child(lv)
	lv.world = StageWorld.new()
	lv.add_child(lv.world)
	lv.player_actor = StageActor.new()
	lv.add_child(lv.player_actor)
	lv.session = StageSession.new()
	lv.session.chronicle = StageClock.new()
	pl = StagePlaces.new()
	pl._lv = lv
	pl.moments = StageMoments.new(pl)
	pl.moments.prove = true
	p = Hands.new()
	p.t = self
	p.v = lv


func _play(kind: String, tale: int, key: int) -> void:
	var tag := "%s %d" % [kind, tale]
	var how: GDScript = load("res://tests/wild/moments/%s.gd" % kind)
	var consts := how.get_script_constant_map()
	var m := await _set_up(kind, tale, key)
	if m == null:
		_gate("PS1 " + tag, false, "it lives when he is near")
		return
	await to_hour(p, float(consts.get("HOUR", 10.0)))
	if tale == 0 or tale >= PlaceMoments.OWN:
		m = await _own_card(kind, m, tag)
		if m == null:
			return
	if tale == 0:                                              # (walked about for a while and nothing touched)
		await p.walk_keys(m.at(0.0, m.half.y + 2.0), 0.5, 10.0)
		await p.frames(120)
		_gate("PS3 " + tag, m.ended() == 0 and not m.spots().is_empty(), "planted: nothing done, nothing ended; there is a first thing to do", str(m.spots().map(func(s: Dictionary) -> String: return String(s["key"]))))
	var end_id := String(consts.get("END", ""))
	p.us = 0.0
	p.n = 0
	await how.call(&"wrong", self, p, m)
	pl.card = {}
	var wrong := m.ended() == 0 and pl.body >= 0.7
	var half := "nothing is kept half way"
	var half_ok := true
	if _has(how, "half"):
		await how.call(&"half", self, p, m)
		var was := _nums(m)
		m = await _reload()
		half_ok = m != null and was.size() > 1 and _nums(m) == was
		half = "%s after the load %s" % [was, _nums(m)]
	var purse := pl.purse
	await how.call(&"right", self, p, m)
	await until(p, func() -> bool: return m.ended() != 0, 4.0)
	var r := m.end_row()
	var win: Dictionary = r.get("win", {})
	var got := (not win.has("item") or int(pl.pack.get(String(win["item"]), 0)) >= 1) and (not win.has("pay_cp") or pl.purse > purse - 1)
	_gate("PS1 " + tag, wrong and half_ok and String(r.get("id", "")) == end_id and got and String(pl.card.get("title", "")) == String(r["title"]), "wrong once, right at last: its end, its card, what it gives",
		"end '%s' (%s), pack %s, body %.2f; half: %s; said %s" % [r.get("id", ""), r.get("title", ""), pl.pack, pl.body, half, pl.moments.said.slice(-2)])
	_gate("PS4 " + tag, p.us / maxf(float(p.n), 1.0) < MOST_US, "a frame of it costs little", "%.0f us over %d frames" % [p.us / maxf(float(p.n), 1.0), p.n])
	var over := m.ended()
	m = await _reload()
	var lasts: bool = not _has(how, "after") or bool(await how.call(&"after", self, p, m))
	_gate("PS2 " + tag, m != null and m.ended() == over and over != 0 and lasts, "after a load it is over still, and the place is another")


## From how many of eight sides (more than half is enough: he can go round), a step and a half before the place's own spot and looking at it, the key is the place's, and whether it is so
## from the side he comes from: [how many, from the front].
func _own_sides(m: PlaceMoment, more: Array = []) -> Array:
	var own := m.spot()
	var row: Dictionary = pl.wp.places[m.kind]
	var rm: Dictionary = pl.wp.valley.get("reach_m", {})
	var reach := float((rm.get("places", {}) as Dictionary).get(m.kind, (rm.get("templates", {}) as Dictionary).get(String(row.get("template", "")), rm.get("default", 6.0))))
	if PlaceMoments.at_mouth(m.kind):                       # there the key goes in
		reach = SettlementEntrances.REACH_M
	var far := 1.5 if reach < 12.0 else reach * 0.45        # who is called from far off (the standing stones, 13 m) is not asked at one of the stones
	var n := 0
	var front := false
	for q in 8:
		var d := Vector3(0.0, 0.0, 1.0).rotated(Vector3.UP, m.yaw + TAU * float(q) / 8.0)
		var at := own + d * far
		var cs: Array = []
		var at_thing := false
		for h: Dictionary in pl.moments.candidates(at) + more:                  # as ValleyPlaces.candidates weighs them
			var here := PlaceMoment.flat(h["pos"], at) <= maxf(ValleyPlaces.AT_THING_M, float(h["reach"]) * 0.7)
			at_thing = at_thing or here
			cs.append({"id": "moment", "pos": Vector3(h["pos"].x, at.y, h["pos"].z), "reach": float(h["reach"]), "fixed": true, "bias_deg": ValleyPlaces.MOMENT_DEG if here else -25.0})
		if not at_thing:
			cs.append({"id": "own", "pos": Vector3(own.x, at.y, own.z), "reach": reach, "fixed": true})
		if String(InteractPick.choose(cs, at, -d).get("id", "")) == "own":
			n += 1
			front = front or q == 0
	return [n, front]


## The kinds that lay their things down by themselves (moment_room.gd) must keep clear of the place's own spot wherever the body has come to lie.
func _own_card(kind: String, m: PlaceMoment, tag: String) -> PlaceMoment:
	var got := _own_sides(m)
	var planted := _own_sides(m, [{"pos": m.spot(), "reach": 20.0}])
	var bad: Array[String] = []
	if FileAccess.get_file_as_string("res://world/wild/moments/kinds/%s.gd" % kind).contains("moment_room.gd") and not PlaceMoments.at_mouth(kind):
		var row: Dictionary = pl.plan_list[0]
		for q in PoiBody.SHIFTS:
			var d := Vector2.from_angle(TAU * float(q) / float(PoiBody.SHIFTS)) * PoiBody.SHIFT_M
			pl.plan_list = [row.merged({"pos": Vector3(d.x, 0.0, d.y)}, true)]
			pl.moments.drop("p1")
			m = await moment(p, "p1")
			var aside := _own_sides(m)
			if int(aside[0]) < 5:
				bad.append("%d: %s" % [q, aside])
		pl.plan_list = [row]
		pl.moments.drop("p1")
		m = await moment(p, "p1")
	_gate("PS8 " + tag, int(got[0]) >= 5 and bad.is_empty() and int(planted[0]) == 0, "at its own spot the place's card can still be opened", "%d sides of 8, front %s; laid aside: %s" % [got[0], got[1], bad])
	return m


## Every end there is, also those the walkthrough does not come to. A quiet end (no title) has no card.
func _ends(kind: String, tale: int) -> void:
	var bad: Array[String] = []
	var src := FileAccess.get_file_as_string("res://world/wild/moments/kinds/%s.gd" % kind)
	var n := 0
	for e: Dictionary in PlaceMoments.doc_of(kind)["ends"]:
		var id := String(e["id"])
		var r := PlaceMoments.end_of(PlaceMoments.doc_of(kind), PlaceMoments.end_no(PlaceMoments.doc_of(kind), id), tale)
		if String(r.get("title", "")) == "":
			continue
		n += 1
		var m := await _set_up(kind, tale, 101)
		m.end(id)
		await p.frames(30)
		var win: Dictionary = r.get("win", {})
		if String(pl.card.get("title", "")) != String(r["title"]):
			bad.append(id + ": its card")
		for w in RegEx.create_from_string("\\{([a-z_]+)\\}").search_all(String(r["title"]) + String(r["text"])):      # a word the script fills: does it?
			if not src.contains('"%s":' % w.get_string(1)):
				bad.append("%s: nobody fills {%s}" % [id, w.get_string(1)])
		if win.has("item") and int(pl.pack.get(String(win["item"]), 0)) != int(win.get("count", 1)):
			bad.append(id + ": what it gives")
		var lay := _where(m)
		m = await _reload()
		await p.frames(30)
		var now := _where(m)
		for k: String in lay:                              # set down anew it stands where it stood: not on its own old self, nor in the air
			if now.has(k) and absf((lay[k] as Vector3).y - (now[k] as Vector3).y) > 0.2:
				bad.append("%s: %s lies at %s and after a load at %s" % [id, k, lay[k], now[k]])
		if String(m.end_row().get("id", "")) != id:
			bad.append(id + ": over after a load")
	_gate("PS7 %s %d" % [kind, tale], bad.is_empty(), "every end gives and stays", "%d ends; %s" % [n, bad])


## What it set down that is solid, and where.
static func _where(m: PlaceMoment) -> Dictionary:
	var out := {}
	for k: String in m._things:
		var n: Node3D = m._things[k]
		if not n.find_children("*", "StaticBody3D", true, false).is_empty():
			out[k] = n.global_position
	return out

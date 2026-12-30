extends SceneTree
## Waterfalls as they are heard (game/audio/world/falls_voice.gd, falls_near.gd; data/audio/places.json, falls). Nobody has listened: sums and players.
##   FV1  where they are: the home valley's from the numbers it is drawn by or from falls_heard(), the open country's records, a grotto's own plan
##   FV2  near it crashes, far off it only roars; a great fall is louder and heard farther than a small one, and none for ever
##   FV3  walking up to it, past it and away again nothing jumps, and nearer is never softer
##   FV4  behind a hill it is softer and duller; on open ground it is not
##   FV5  of five falls two are heard at most, the loudest, and who sounds stays while two are nearly alike
##   FV6  under a roof softer, in deep frost softer, under ground not at all; the two files loop and are read off the frame
## Each with a planted fault.
## godot --headless --path game --script res://audio/world/tests/test_falls_voice.gd

const CHECKS := 27                      # so many there are: one that an error swallowed is missed
const LAYER := preload("res://audio/world/places_voice.gd")
const DT := 1.0 / 60.0

class Ow extends Node3D:
	var rows: Array = []
	func falls_heard() -> Array: return rows

class Design extends RefCounted:
	var falls: Array = []

class Region extends RefCounted:
	var design := Design.new()

class World extends Node3D:
	var overworld: Node3D = null
	var region: Region = Region.new()
	var hill := 0.0
	func ground_y_at(x: float, _z: float) -> float: return hill if absf(x - 60.0) < 12.0 else 0.0

class Scene extends Node3D:
	var world: World = null


var _pass := 0
var _fail := 0
var ws: WorldSound
var layer: Node


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, cond: bool, what: String, got: Variant = "") -> void:
	print("  [%s] %s %s%s" % ["PASS" if cond else "FAIL", id, what, "" if str(got) == "" else ": " + str(got)])
	_pass += int(cond)
	_fail += int(not cond)


static func fall(id: String, foot: Vector3, half: float, height: float) -> Dictionary:
	return {"id": id, "foot": foot, "across": Vector3(0, 0, half), "height": height, "flow": 1.0, "hill": 0.0}


func _run() -> void:
	_where()
	await _mount({})
	await _near_and_far()
	await _no_jump()
	await _hill()
	await _few()
	await _shut_in()
	_unmount()
	for i in 4:                                        # (the mixer lets go of what it still plays)
		await process_frame
	print("FALLS VOICE: %d of %d" % [_pass, _pass + _fail])
	quit(1 if _fail > 0 or _pass < CHECKS else 0)


func _mount(change: Dictionary) -> void:
	ws = WorldSound.new()
	ws.bank = SoundBank.new()
	root.add_child(ws.bank)
	ws.bank.setup()
	root.add_child(ws)
	ws.set_process(false)
	layer = LAYER.new()
	ws.add_child(layer)
	layer.setup(ws)
	(layer.falls.cfg as Dictionary).merge(change, true)
	ws.facts.hour = 10.0
	ws.facts.wind = 0.2
	ws.facts.falls = [fall("home", Vector3(1000, 0, 0), 7.25, 12.5)] as Array[Dictionary]
	for i in 900:
		layer.tick(0.01, ws.facts)
		if not (layer._streams as Dictionary).values().has(null):
			break
		await process_frame
	ws.facts.falls = [] as Array[Dictionary]


func _unmount() -> void:
	for n: Node in [ws, ws.bank]:
		n.free()


## The loops stand still at `pos` for as long as they need.
func _settle(pos: Vector3, s := 8.0) -> Array:
	ws.facts.pos = pos
	for i in int(s / 0.05):
		layer.tick(0.05, ws.facts)
		if i % 10 == 0:                                # a frame now and then: birds that sing by the hundred in one leave the mixer no end
			await process_frame
	return (layer.falls.row() as Dictionary).get("home", [-80.0, -80.0, 0.0])


# ------------------------------------------------------------------------------------------------
func _where() -> void:
	var lv := Scene.new()
	lv.world = World.new()
	lv.add_child(lv.world)
	root.add_child(lv)
	lv.world.region.design.falls = [{"pos": Vector2(100, 50), "dir": Vector2(0, 1), "top_y": 9.0, "foot_y": 6.5, "drop": 2.5, "half_width": 8.0}]
	var rows := FallsNear.read(lv, Vector3(60, 0, 50))
	_ok("FV1", rows.size() == 1 and rows[0]["foot"] == Vector3(100, 6.5, 50) and is_equal_approx((rows[0]["across"] as Vector3).length(), 8.0) and is_zero_approx((rows[0]["across"] as Vector3).z) and rows[0]["height"] == 2.5,
		"a river's step in the open country, by its record", rows)
	_ok("FV1", FallsNear.read(lv, Vector3(900, 0, 50)).is_empty(), "one beyond hearing is not looked at")
	var ow := Ow.new()
	ow.rows = [fall("told", Vector3(20, 1, 40), 3.0, 6.0)]
	lv.world.overworld = ow
	lv.world.add_child(ow)
	_ok("FV1", FallsNear.read(lv, Vector3.ZERO).map(func(r: Dictionary) -> String: return r["id"]) == ["told", "river:100:50"], "whoever builds falls may tell them (falls_heard)")
	var home := VoxelOverworld.new()
	home.field = VoxelTerrainField.new()
	var h := FallsNear.home_rows(home)
	_ok("FV1", h.size() == 1 and absf((h[0]["foot"] as Vector3).x - ValleyLandscapeBuilder.WATERFALL_CENTER.x) < 6.0 and absf((h[0]["foot"] as Vector3).z - ValleyLandscapeBuilder.WATERFALL_CENTER.y) < 8.0
		and float(h[0]["height"]) > 10.0 and (h[0]["across"] as Vector3).length() > 6.0, "the home valley's stands where it is drawn", h)
	_ok("FV1", FallsNear.home_rows(null).is_empty() and FallsNear.home_rows(VoxelOverworldless.new()).is_empty(), "(planted) a world without one has none")
	home.free()
	var g := FallsNear.of_grotto("wp:waterfall_grotto", 5, Vector2(200, 100), 3.0, PI * 0.5)
	var at: Vector3 = g["foot"]
	_ok("FV1", Vector2(at.x, at.z).distance_to(Vector2(200, 100)) < 4.5 and float(g["height"]) > 3.0 and float(g["height"]) < 7.5 and absf((g["across"] as Vector3).x) < 0.01, "a grotto's, turned as its body lies", g)
	lv.free()


class VoxelOverworldless extends RefCounted:
	pass


func _near_and_far() -> void:
	ws.facts.falls = [fall("home", Vector3.ZERO, 7.25, 12.5)] as Array[Dictionary]
	var got := {}
	for d: float in [4.0, 30.0, 80.0, 150.0, 220.0, 400.0]:
		got[d] = await _settle(Vector3(d, 0, 0))
	_ok("FV2", float(got[4.0][0]) > -1.0 and float(got[4.0][0]) > float(got[4.0][1]) + 20.0, "at its foot the crash, no roar over the land", got)
	_ok("FV2", float(got[150.0][1]) > -28.0 and float(got[150.0][1]) > float(got[150.0][0]) + 20.0, "at 150 m the roar alone")
	_ok("FV2", float(got[30.0][0]) > -20.0 and float(got[30.0][1]) > -30.0, "between them both")
	_ok("FV2", float(got[400.0][1]) <= -79.0 and layer.falls.heard().is_empty(), "past its reach nothing, and its voice is free")
	var fv: FallsVoice = layer.falls
	var small := fall("s", Vector3.ZERO, 1.8, 4.5)
	var great := fall("g", Vector3.ZERO, 7.25, 12.5)
	var step := fall("r", Vector3.ZERO, 9.0, 2.5)
	_ok("FV2", fv.level(great, 3, 0).length() > fv.level(small, 3, 0).length() * 1.3 and fv.level(small, 3, 0).length() > fv.level(step, 3, 0).length() and fv.reach_of(great) > 2.0 * fv.reach_of(small),
		"loudness by height, reach by its whole sheet", [fv.reach_of(great), fv.reach_of(step), fv.reach_of(small)])
	_ok("FV2", not (fv.level(small, 150, 0).length() > 0.0), "(planted) the small one is not heard at 150 m")
	ws.facts.falls = [] as Array[Dictionary]
	await _settle(Vector3.ZERO)


## Walks from far off up to the fall, along its foot, and away on the other side. -> [largest step of a loop in a frame, times the whole grew softer on the way up]
func _walk() -> Array:
	var way := PackedVector3Array([Vector3(330, 0, 20), Vector3(3, 0, 12), Vector3(3, 0, -12), Vector3(-200, 0, -40)])
	ws.facts.falls = [fall("home", Vector3.ZERO, 7.25, 12.5)] as Array[Dictionary]
	await _settle(way[0])
	var worst := 0.0
	var softer := 0
	var was := Vector2.ZERO
	for k in way.size() - 1:
		var n := int(way[k].distance_to(way[k + 1]) / (6.0 * DT))
		for i in n:
			ws.facts.pos = way[k].lerp(way[k + 1], float(i) / n)
			layer.tick(DT, ws.facts)
			if i % 30 == 0:
				await process_frame
			var v: FallsVoice.Voice = layer.falls.voices[0]
			worst = maxf(worst, maxf(absf(v.amp.x - was.x), absf(v.amp.y - was.y)))
			softer += 1 if k == 0 and v.amp.length() < was.length() - 0.0001 else 0
			was = v.amp
	ws.facts.falls = [] as Array[Dictionary]
	await _settle(Vector3.ZERO)
	return [worst, softer]


func _no_jump() -> void:
	var fair := await _walk()
	_ok("FV3", float(fair[0]) < 0.02 and int(fair[1]) == 0, "at a run up to it, past it, away: the largest step of a loop in a frame, frames that grew softer on the way up", fair)
	var cfg: Dictionary = layer.falls.cfg
	var kept := cfg.duplicate()
	cfg.merge({"passes": [3.0, 3.01], "follow_s": 0.0}, true)
	var cut := await _walk()
	_ok("FV3", float(cut[0]) > 0.02, "(planted) a line where roar turns to crash is caught", cut)
	cfg.merge(kept, true)


func _hill() -> void:
	var w := World.new()
	var f := fall("home", Vector3.ZERO, 7.25, 12.5)
	var ground := Callable(w, &"ground_y_at")
	var ear := Vector3(120, 0, 0)
	var open := FallsNear.hill_between(ear, f, ground)
	w.hill = 14.0
	var behind := FallsNear.hill_between(ear, f, ground)
	_ok("FV4", open == 0.0 and behind == 1.0, "a hill of 14 m between is seen, open ground is none", [open, behind])
	_ok("FV4", FallsNear.hill_between(Vector3(12, 0, 0), f, ground) == 0.0, "(planted) one that is not between them does not count")
	ws.facts.falls = [f] as Array[Dictionary]
	var a := await _settle(Vector3(40, 0, 0))
	f["hill"] = 1.0
	layer.tick(DT, ws.facts)
	var at_once: Array = layer.falls.row()["home"]
	var b := await _settle(Vector3(40, 0, 0))
	_ok("FV4", float(b[0]) < float(a[0]) - 15.0 and db_to_linear(b[0]) ** 2 + db_to_linear(b[1]) ** 2 < 0.5 * (db_to_linear(a[0]) ** 2 + db_to_linear(a[1]) ** 2), "at 40 m a hill takes the crash and some of the roar", [a, b])
	_ok("FV4", absf(float(at_once[0]) - float(a[0])) < 0.5, "... not in one frame", at_once)
	w.free()
	ws.facts.falls = [] as Array[Dictionary]
	await _settle(Vector3.ZERO)


func _playing() -> int:
	var n := 0
	for p: Node in layer.falls.get_children():
		n += int((p as AudioStreamPlayer3D).playing)
	return n


func _few() -> void:
	var five: Array[Dictionary] = []
	for i in 5:
		five.append(fall("f%d" % i, Vector3(0, 0, 40.0 * i), 5.0, 8.0))
	ws.facts.falls = five
	await _settle(Vector3(15, 0, 40))
	var two: Array[String] = layer.falls.heard()
	_ok("FV5", two.size() == 2 and two.has("f1") and _playing() <= 4 and layer.falls.get_child_count() == 4, "of five, two", layer.falls.row())
	# He walks to and fro at the foot of the third: the second and the fourth are alike far off: each voice changes its fall once a way, not at every step.
	var changes := 0
	var was := two
	for i in 1200:
		ws.facts.pos = Vector3(15, 0, 80.0 + 3.0 * sin(i * 0.05))
		layer.tick(DT, ws.facts)
		changes += int(layer.falls.heard() != was)
		was = layer.falls.heard()
	_ok("FV5", changes <= 2, "pacing between two that are nearly alike he hears no coming and going", changes)
	var cfg: Dictionary = layer.falls.cfg
	cfg["stays"] = 1.0
	cfg["fade_s"] = 0.01
	changes = 0
	for i in 1200:
		ws.facts.pos = Vector3(15, 0, 80.0 + 3.0 * sin(i * 0.05))
		layer.tick(DT, ws.facts)
		changes += int(layer.falls.heard() != was)
		was = layer.falls.heard()
	_ok("FV5", changes > 2, "(planted) without that they come and go", changes)
	cfg["stays"] = 1.3
	cfg["fade_s"] = 2.5
	ws.facts.falls = [] as Array[Dictionary]
	await _settle(Vector3.ZERO)


func _shut_in() -> void:
	var f := ws.facts
	f.falls = [fall("home", Vector3.ZERO, 7.25, 12.5)] as Array[Dictionary]
	var open := await _settle(Vector3(20, 0, 0))
	f.temp_c = -14.0
	var frost := await _settle(Vector3(20, 0, 0))
	f.temp_c = 12.0
	f.roof = 1.0
	f.walls = 1.0
	f.place = SoundFacts.INSIDE
	var room := await _settle(Vector3(20, 0, 0))
	_ok("FV6", float(room[0]) < float(open[0]) - 6.0 and layer._lpf.cutoff_hz < 900.0 and layer.falls.voices[0].near.bus == &"Ambience", "under a roof softer, on the bus whose highs the walls take", [open, room])
	_ok("FV6", float(frost[0]) < float(open[0]) - 6.0, "in deep frost there is less of it", frost)
	f.roof = 0.0
	f.walls = 0.0
	f.place = SoundFacts.OPEN
	_ok("FV6", absf(float((await _settle(Vector3(20, 0, 0)))[0]) - float(open[0])) < 0.5, "(planted) out again and thawed it is as before")
	f.place = SoundFacts.DUNGEON
	f.dungeon_kind = "sewer"
	await _settle(Vector3(20, 0, 0))
	_ok("FV6", layer.falls.heard().is_empty() and _playing() == 0, "under ground there is none, nothing plays on")
	f.place = SoundFacts.OPEN
	var loops := true
	for key: String in [FallsVoice.NEAR, FallsVoice.FAR]:
		var s: Variant = (layer._streams as Dictionary).get(layer._path((layer.rule.layers[key] as PlacesRule.Row).cue))
		loops = loops and s is AudioStreamOggVorbis and (s as AudioStreamOggVorbis).loop
	_ok("FV6", loops, "both files are there and go round")
	await _settle(Vector3(20, 0, 0))
	var t0 := Time.get_ticks_usec()
	for i in 3000:
		layer.falls.tick(DT, f, Vector2.ONE, layer.falls.voices[0].near.stream, layer.falls.voices[0].far.stream)
	var us := (Time.get_ticks_usec() - t0) / 3000.0
	_ok("FV6", us < 120.0, "what a frame pays for it (us)", snappedf(us, 0.1))

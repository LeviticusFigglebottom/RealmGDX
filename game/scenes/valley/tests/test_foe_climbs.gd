extends SceneTree
## A man on a stone, a crate or a cart is no safe man (GT6, 1 January: on the thing in the middle of the crag's camp, 0.44 m high, he was
## out of both blades' reach). The live valley, the crag's three outlaws and the wood's wolves; he stands still and draws nothing.
##   FU1  on open ground in the camp the outlaws' blades land
##   FU2  in the middle of a low block (0.44 m) as broad as a cart: they step up and their blades land as often as on open ground
##   FU3  the same on one as high as a cart's side (1.1 m). Here he stands 1.7 m in from its edge and they climb; where he stands nearer the
##        edge they reach him from the ground with their blades, and nobody climbs (seen in the film of 1 January)
##   FU4  the wolves come up too
##   FU5  nobody stands in the block: each one's feet are on its top or on the ground beside it
##   FU6  on a thing higher than they climb (2.2 m) no blade comes, and nobody goes into it
##   FU8  he steps down and goes off: whoever was up there comes down after him, and nobody is left on or in it
##   FU9  one who flees, his way straight across it, goes round it: on it in no frame, in it in none
##   FU10 up there he may breathe: who has no bow leaves him after some seconds, out of a spear's throw, and one of them calls it out;
##        the bowman goes on shooting; he comes down and they are at him again
##   FU11 planted: leaves_him off: they go round below him as long as he stands there
##   FU7  planted: climbs_after off, as it was: on the low block no blade lands
## Run: godot --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_foe_climbs.gd

const FRAMES := 1500
const BROAD := 3.4

var _p := 0
var _f := 0
var lv: LivingValley
var a: RigActor
var _in_it := 0                    # frames somebody stood inside the block
var _up := 0                       # frames somebody stood on it


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(ok: bool, what: String) -> void:
	_p += int(ok)
	_f += int(not ok)
	print("  [%s] %s" % ["PASS" if ok else "FAIL", what])


func _both(n: int) -> void:
	for _i in n:
		await process_frame
		await physics_frame


## Blows of steel (or teeth) that took health from him in FRAMES, he on a block `h` high (0: none) at `at`, his foes `who`.
func _stands(at: Vector3, h: float, who: Array, first: float, then := Callable()) -> int:
	var ce := lv.combat_encounters
	at.y = lv.world.stand_y_at(at.x, at.z)
	var body: StaticBody3D = null
	if h > 0.0:
		body = StaticBody3D.new()
		body.collision_layer = 1
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(BROAD, h + 0.6, BROAD)
		cs.shape = b
		cs.position.y = h * 0.5 - 0.3
		body.add_child(cs)
		body.position = at
		lv.world.add_child(body)
		WalkRound.stand(body, Rect2(-BROAD * 0.5, -BROAD * 0.5, BROAD, BROAD))
	for k in who.size():
		var f: Dictionary = who[k]
		var p := at + Vector3(sin(k * 2.1), 0.0, cos(k * 2.1)) * first
		p.y = lv.world.stand_y_at(p.x, p.z)
		f["pos"] = p
		f["home_pos"] = p
		f["hp"] = float(f["max_hp"])
		f["is_up"] = false
		f["cooldown_t"] = 0.5
		ce._release_tokens(String(f["id"]))
		if String(f["kind"]) == "wolf":
			f["state"] = "patrol"
			f["aggro"] = false
	var landed := 0
	var place := at + Vector3(0.0, h + 0.02, 0.0)
	lv.world.teleport_player(a, place)
	_in_it = 0
	_up = 0
	for i in FRAMES:
		a.vitals.reset()
		a.velocity = Vector3.ZERO
		a.knock = Vector3.ZERO
		if String(who[0]["kind"]) == "wolf":
			_no_rest()
		if a.is_down() or a.global_position.distance_to(place) > 0.5:      # (he is here to be reached, wherever a blow sends him)
			if a.is_down():
				a.revive(place, 0.0)
			a.global_position = place
		await _both(1)
		if a.vitals.hp < a.vitals.max_hp - 0.5:
			var shot := false
			for f: Dictionary in who:
				shot = shot or bool(f.get("ranged", false)) and String(f["state"]) in ["active", "recover"]
			landed += int(not shot)
		for f: Dictionary in who:
			var d := (f["pos"] as Vector3) - at
			if h > 0.0 and maxf(absf(d.x), absf(d.z)) < BROAD * 0.5 - 0.05:
				_up += int(d.y > h - 0.06)
				_in_it += int(d.y < h - 0.35)
	if then.is_valid():
		await then.call(at, h, who)
	if body != null:
		WalkRound.gone(body.get_instance_id())
		body.queue_free()
	var near := who.map(func(f: Dictionary) -> String: return "%s %.1f m, %+.2f" % [f["state"], Vector2(f["pos"].x - at.x, f["pos"].z - at.z).length(), f["pos"].y - at.y])
	print("    block %.2f: %d blows landed, %d frames on it, %d in it; %s" % [h, landed, _up, _in_it, near])
	return landed


func _no_rest() -> void:
	var pl := ValleyLife.of(lv).provider("places") as ValleyPlaces
	if pl != null:
		pl._rests = ["%d:%d:%d" % [lv.session.get_instance_id(), ValleyPlaces.today(lv), int(ValleyPlaces.hour(lv) * 2.0)], false]
	lv.combat_encounters.set_wolves_wary(false)
	lv.combat_encounters.set_wolves_lie_low(false)


## Nearest that one without a bow is to him, at the end of a stand.
func _nearest(at: Vector3, who: Array) -> float:
	var n := INF
	for f: Dictionary in who:
		if not bool(f.get("ranged", false)):
			n = minf(n, Vector2(f["pos"].x - at.x, f["pos"].z - at.z).length())
	return n


func _up_and_down(at: Vector3, h: float, who: Array) -> void:
	var ce := lv.combat_encounters
	var far := _nearest(at, who)
	var bow := who.filter(func(f: Dictionary) -> bool: return bool(f.get("ranged", false)) and int(f["shots"]) + int(float(f["relocate_t"]) > 0.0) > 0).size()
	_ok(far >= 6.0 and ce.called_out > 0, "FU10 who cannot reach him leaves him: the nearest %.1f m off, %d calls" % [far, ce.called_out])
	_ok(bow >= 1, "FU10 the bowman shoots on")
	var off := at + Vector3(4.0, 0.0, 0.0)
	off.y = lv.world.stand_y_at(off.x, off.z) + 0.02
	lv.world.teleport_player(a, off)
	var back := INF
	for i in 720:
		a.vitals.reset()
		if a.is_down():
			a.revive(off, 0.0)
		a.global_position = off
		await _both(1)
		back = minf(back, _nearest(off, who))
	_ok(back < 2.5, "FU10 he comes down and they are at him again: %.1f m" % back)


func _about(f: Dictionary, at: Vector3, h: float) -> Array:
	var d := (f["pos"] as Vector3) - at
	var over := maxf(absf(d.x), absf(d.z)) < BROAD * 0.5 - 0.05
	return [over and d.y > h - 0.06, over and d.y < h - 0.35]


func _he_leaves(at: Vector3, h: float, who: Array) -> void:
	var was_up := who.filter(func(f: Dictionary) -> bool: return bool(f["is_up"])).size()
	var off := at + Vector3(7.0, 0.0, 0.0)
	off.y = lv.world.stand_y_at(off.x, off.z) + 0.02
	lv.world.teleport_player(a, off)
	for i in 420:
		a.vitals.reset()
		if a.is_down():
			a.revive(off, 0.0)
		a.global_position = off
		await _both(1)
	var left := who.filter(func(f: Dictionary) -> bool:
		var p: Vector3 = f["pos"]
		return absf(p.y - lv.world.stand_y_at(p.x, p.z)) > 0.06 or bool(f["is_up"]) or (_about(f, at, h)[0] or _about(f, at, h)[1]))
	_ok(was_up >= 1 and left.is_empty(), "FU8 he goes off: of %d who were up there %d are left on or in it" % [was_up, left.size()])
	# one flees: from one side of it to the other, the hero on it again
	var top := at + Vector3(0.0, h + 0.02, 0.0)
	lv.world.teleport_player(a, top)
	var f: Dictionary = who[0]
	lv.combat_encounters._release_tokens(String(f["id"]))
	var from := at + Vector3(-4.0, 0.0, 0.3)
	var to := at + Vector3(5.0, 0.0, 0.0)
	from.y = lv.world.stand_y_at(from.x, from.z)
	to.y = lv.world.stand_y_at(to.x, to.z)
	f["pos"] = from
	f["home_pos"] = to
	f["is_up"] = false
	f["state"] = "flee"
	f["aggro"] = true
	var on := 0
	var inside := 0
	var ran := 0
	while ran < 600 and String(f["state"]) == "flee":
		a.vitals.reset()
		a.global_position = top
		await _both(1)
		if String(f["state"]) == "flee":
			ran += 1
			on += int(_about(f, at, h)[0] or bool(f["is_up"]))
			inside += int(_about(f, at, h)[1])
	_ok(ran > 30 and ran < 600 and on == 0 and inside == 0, "FU9 one who flees goes round it: %d frames, %d on it, %d in it" % [ran, on, inside])


func _run() -> void:
	OS.set_environment("REALM_REGION", "0")
	var d := OS.get_user_data_dir().path_join("foe_climbs")
	DirAccess.make_dir_recursive_absolute(d)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = d.path_join("s")
	lv.prefs_dir = d.path_join("p")
	lv.quick_save_base = d.path_join("quick.rlmsav")
	lv.enable_autosave = false
	root.add_child(lv)
	await _both(40)
	a = lv.player_actor
	var ce := lv.combat_encounters
	lv.ai_director.set_hour(13.0)
	var men: Array = ce._fighters.filter(func(f: Dictionary) -> bool: return String(f["kind"]) == "bandit")
	var at: Vector3 = ce._bandit_home + Vector3(5.0, 0.0, -6.0)
	_ok(men.size() == 3, "three outlaws at the crag")
	var open := await _stands(at, 0.0, men, 5.0)
	_ok(open >= 3, "FU1 on open ground their blades land: %d" % open)
	var low := await _stands(at, 0.44, men, 5.0, _he_leaves)
	_ok(low >= 3 and low * 2 >= open, "FU2 on a low block too: %d" % low)
	_ok(_up > 30 and _in_it == 0, "FU5 who comes stands on it (%d frames), never in it (%d)" % [_up, _in_it])
	var cart := await _stands(at, 1.1, men, 5.0)
	_ok(cart >= 3 and cart * 2 >= open, "FU3 and as high as a cart's side: %d" % cart)
	_ok(_up > 30 and _in_it == 0, "FU5 who comes stands on it (%d frames), never in it (%d)" % [_up, _in_it])
	ce.called_out = 0
	var high := await _stands(at, 2.2, men, 5.0, _up_and_down)
	_ok(high == 0 and _in_it == 0, "FU6 on a thing higher than they climb no blade comes: %d; in it %d" % [high, _in_it])
	ce.leaves_him = false
	var under := {"m": 0.0}
	await _stands(at, 2.2, men, 5.0, func(p: Vector3, _h: float, who: Array) -> void: under.m = _nearest(p, who))
	_ok(float(under.m) < 5.0, "FU11 planted: as it was they stay below him: %.1f m" % float(under.m))
	ce.leaves_him = true
	ce.climbs_after = false
	var old := await _stands(at, 0.44, men, 5.0)
	_ok(old == 0, "FU7 planted: as it was no blade lands on the low block: %d" % old)
	ce.climbs_after = true
	# the wood's pack, its rest by day called off (_no_rest)
	var pack: Array = ce._wolves.filter(func(w: Dictionary) -> bool: return bool(w["alive"]) and not w.has("pack"))
	var wood: Vector3 = (pack[0]["home_pos"] as Vector3) if not pack.is_empty() else Vector3.ZERO
	var bites := await _stands(wood + Vector3(3.0, 0.0, 3.0), 0.0, pack, 6.0)
	var bites_up := await _stands(wood + Vector3(3.0, 0.0, 3.0), 0.44, pack, 6.0)
	_ok(bites >= 1 and bites_up >= 1, "FU4 the wolves bite on open ground (%d) and up on the block (%d)" % [bites, bites_up])
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(0 if _f == 0 else 1)

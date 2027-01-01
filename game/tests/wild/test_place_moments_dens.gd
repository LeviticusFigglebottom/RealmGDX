extends "res://tests/wild/test_place_moments.gd"
## Cloud Y (docs/cloud/y/MOMENTS.md): the moments that stand beside a den with its own beasts alive in it (BeastLairs): the termites', the bone
## pit's, the wolves' and the great boars'. test_place_moments.gd lends their body to a place without beasts; here the den is one (this country's own, or lent to one of its
## hunting grounds), monsters are on, and the moment is played by keys while its beasts are at home.
##   MD1  the den's beasts are live foes while he is at the moment, and the moment lives beside it
##        The home valley's wolves are no lair's beasts but the wood's own pack, and at night they are abroad: there the row asks that they live
##        and walk about while he is at the moment
##   MD2  the whole of it played, not one of them has noticed him, and none of them has fallen
##   MD3  it ends; the den's own card says what became of it (planted: before, it says what people say), and the den's row is as it was
##   MD4  no SCRIPT ERROR
## Env: Y_MOMENTS=<kind,kind> (default all four), Y_TALE=<0..2> (default: whichever comes), Y_END=2, Y_COUNTRY_SEED (5)
## Run: godot --headless --path game --script res://tests/wild/test_place_moments_dens.gd   (some minutes)

var _woke := 0
var _live_s := 0
var _id := ""
var _near_m := INF                        # how near one of the wood's own pack came to him
var _town_pack := false                   # the den is the home valley's: its wolves are the wood's own pack (`fight`: live_pack), not a lair's


func _run() -> void:
	var p := Hand.new(self, "y_moment_dens")
	var seed_s := OS.get_environment("Y_COUNTRY_SEED")
	var booted: bool = await p.boot(true, "old_empire", int(seed_s) if seed_s.is_valid_int() else 5)
	var v: LivingValley = p.v if booted else null
	p.hops = true
	if v == null or v.world == null or v.world.region == null:
		_gate("MD0", false, "New Journey boots with the country on")
		_done(p)
		return
	var pl := _pl(p)
	pl.ensure_plan(v)
	physics_frame.connect(_watch.bind(p))
	var only := OS.get_environment("Y_MOMENTS").split(",", false)
	for kind: String in (Array(only) if not only.is_empty() else ["termite_cathedral", "bone_pit", "wolf_den", "monster_lair"]):
		await _by_den(p, kind)
	_gate("MD4", p.trap.count == 0, "no SCRIPT ERROR", "%d %s" % [p.trap.count, str(p.trap.lines.slice(0, 6))])
	_done(p)


## Every frame: are they live, and has one of them noticed him?
func _watch(p: Variant) -> void:
	if _id == "" or not is_instance_valid(p.v):
		return
	if _town_pack:
		var up := 0
		for w: Dictionary in p.v.combat_encounters._wolves:
			if bool(w["alive"]) and not w.has("pack"):
				up += 1
				_near_m = minf(_near_m, PlaceMoment.flat(w["pos"], p.v.player_actor.global_position))
				_woke += int(bool(w["aggro"]))
		_live_s += int(up > 0)
		return
	var dens := _pl(p).dens
	if not dens.is_live(_id):
		return
	_live_s += 1
	for rec: Dictionary in (dens._up[_id]["lair"] as WildBestiary).occupants:
		if bool(rec.awake) or not bool(rec.alive):
			_woke += 1


## Nobody was taken from the den and nothing was cleared or driven off. It may have grown: a moment by night takes a day, and dens live by the day.
static func _as_it_was(was: Dictionary, now: Dictionary) -> bool:
	var ok := float(now.get("n", 0.0)) >= float(was.get("n", 0.0)) - 0.001 and float(now.get("n", 0.0)) <= float(was.get("n", 0.0)) + 1.0
	for k: String in was:
		if not k in ["n", "day"] and str(was[k]) != str(now.get(k)):
			print("    the den's %s was %s and is %s" % [k, was[k], now.get(k)])
			ok = false
	return ok


func _den_of(p: Variant, kind: String) -> Dictionary:
	var pl := _pl(p)
	for lent in 2:
		for r: Dictionary in pl.nest_bodies(pl.wn, pl.nest_list):
			if String(r["poi"]) == kind:
				return r
		if lent == 0 and _den_lent(pl, p.v, kind):
			print("  %s: none in this country; one of its hunting grounds is it for this run" % kind)
	return {}


func _by_den(p: Variant, kind: String) -> void:
	var v: LivingValley = p.v
	var pl := _pl(p)
	var r := _den_of(p, kind)
	_gate("MD0 " + kind, not r.is_empty(), "this country has the den, or one is lent")
	if r.is_empty():
		return
	var how: GDScript = load("res://tests/wild/moments/%s.gd" % kind)
	await to_hour(p, float(how.get_script_constant_map().get("HOUR", 10.0)))
	var id := String(r["id"])
	if OS.get_environment("Y_TALE").is_valid_int():
		pl.store(v).place(id)[PlaceMoments.TALE] = OS.get_environment("Y_TALE").to_int()
		pl.moments.drop(id)                               # (one of the last place's neighbours may live already, with the tale it took itself)
	var before: Dictionary = pl.nest_state(v, id).duplicate(true)
	_id = ""
	for q in 60:                                          # its body has a front: he is set down there, farther off than they look
		if pl.bodies.rows.has(id):
			break
		await p.frames(5)
	var yaw := float(pl.bodies.rows[id]["lie"]["yaw"])
	for more in 6:
		if await _stand_near(p, r["pos"], yaw, 38.0 if String(pl.wn.rec(id).get("fight", "")) != "" else 22.0):
			break
	var m := await moment(p, id)
	if m == null:
		_gate("MD1 " + kind, false, "the moment lives beside the den", "he %s, it %s" % [v.player_actor.global_position, r["pos"]])
		return
	_woke = 0
	_live_s = 0
	_near_m = INF
	_town_pack = String(pl.wn.rec(id).get("fight", "")) == "live_pack"
	_id = id
	var card := String(pl._nest_spec(v, id, {})["body"])
	var open := card.contains(PlaceMoments.card_line(kind, {PlaceMoments.TALE: m.told}))
	var hp := v.player_actor.vitals
	hp.hp = hp.max_hp
	await how.call(&"wrong", self, p, m)
	await p.close_all()
	await how.call(&"half", self, p, m)
	await p.close_all()
	await to_end(self, how, p, m)
	await until(p, func() -> bool: return m.ended() != 0, 4.0)
	await p.close_all()
	var tame := String(pl.wn.rec(id).get("fight", "")) == ""
	_gate("MD1 " + kind, _live_s > 600 or tame, ("a hunting ground: there is game, and nothing that bites" if tame else "its beasts are at home and alive all the while") if not _town_pack else "the wood's own pack is alive and abroad all the while, for it is night", "%s%d frames; the middle of the moment %.0f m from the den's" % ["the nearest came within %.0f m; " % _near_m if _town_pack else "", _live_s, PlaceMoment.flat(m.spots()[0]["at"] if not m.spots().is_empty() else v.player_actor.global_position, r["pos"])])
	_gate("MD2 " + kind, _woke == 0 and hp.hp >= hp.max_hp * 0.8, "none of them has gone for him, and none has fallen", "%d frames with one awake; health %.2f" % [_woke, hp.hp / hp.max_hp])
	_id = ""
	card = String(pl._nest_spec(v, id, {})["body"])
	_gate("MD3 " + kind, open and m.ended() != 0 and card.contains(String(m.end_row().get("after", "?"))) and _as_it_was(before, pl.nest_state(v, id)),
		"it ends, the den's card says what became of it, and the den is as it was", "end '%s', tale %d; %s" % [m.end_row().get("id", ""), m.tale, card.right(120)])

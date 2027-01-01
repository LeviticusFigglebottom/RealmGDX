extends "res://tests/wild/test_place_worth.gd"
## Cloud Y (docs/cloud/y/MOMENTS.md): the places' moments, played by keys in the living country from New Journey. A kind this country has not
## laid is worn by one of its other places, and that is written. He is set down 30 m off; days are passed by code, the walking, E, the cards,
## F5 and F9 are his. How each is played stands in game/tests/wild/moments/<kind>.gd:
##   const END                         the end `right` comes to
##   const WAY                         (optional) [[x, z], ..]: the body's own points he goes by on his way to a spot from outside
##   static func way(m) -> Array[Vector3] (optional) the same by the body's own hooks, to a spot inside it
##   static func wrong(t, p, m)        does it wrong once
##   static func half(t, p, m)         (optional) goes half way: what is kept then must be kept after a load
##   static func right(t, p, m)        does it right; gives the id of the place where it ended, when that is another one
##   static func after(t, p, m) -> bool (optional) what is different there for good
##   PM1  he walks up from the place's own spot, and at the thing the key says the moment's words
##   PM2  done wrong it is not over, and he has lost little
##   PM3  what is half done is so after F5 and F9
##   PM4  done right it is over: its card, what it gives, once
##   PM5  after F5 and F9 it is still over, the key offers it no more, the place's card says what became of it
##   PM6  the day after, or the one after that, the next town speaks of it (which of the two is told)
##   PM7  planted: before, neither the card nor the town says any of that
##   PM8  no SCRIPT ERROR; the moment costs a frame little (the worst `near` and `spots` of a frame, told)
## Env: Y_MOMENTS=<kind,kind> (default tor), Y_TALE=<0..2> (default: whichever comes), Y_END=2 (the second end: END_2, right_2, after_2, PICK_2 of a walkthrough), Y_NO_TOWN=1 leaves PM6 out (said), Y_COUNTRY_SEED (5), Y_NEAR=1: the one nearest
## to the start, also in the home valley, Y_SKIP=<n>: a borrowed
## place is not the first free one but so many on: other ground
## Run: godot --headless --path game --script res://tests/wild/test_place_moments.gd   (some minutes)


## His hand on a card; asked for the second end (Y_END=2) it takes the other choice where the walkthrough takes the first.
class Hand extends QP:
	var other := {}

	func _init(p_tree: SceneTree, p_tag: String) -> void:
		super(p_tree, p_tag)

	func press_card(id: String) -> bool:
		return await super(String(other.get(id, id)))


static func second() -> bool:
	return OS.get_environment("Y_END") == "2"


## The end the walkthrough goes for: END, or with Y_END=2 END_2 (not said: `other`).
static func end_for(consts: Dictionary) -> String:
	return String(consts.get("END_2", "other")) if second() else String(consts.get("END", ""))


## To the end by the walkthrough's own way: `right`, or for the second end `right_2` where it has one, else `right` with the choice PICK_2 says.
static func to_end(t: Variant, how: GDScript, p: Variant, m: PlaceMoment) -> Variant:
	if not second():
		return await how.call(&"right", t, p, m)
	if how.get_script_method_list().any(func(q: Dictionary) -> bool: return String(q["name"]) == "right_2"):
		return await how.call(&"right_2", t, p, m)
	p.other = how.get_script_constant_map().get("PICK_2", {"one": "other"})
	var there: Variant = await how.call(&"right", t, p, m)
	p.other = {}
	return there


func _run() -> void:
	var p := Hand.new(self, "y_moments")
	var wall := Time.get_ticks_msec()
	var seed_s := OS.get_environment("Y_COUNTRY_SEED")
	var booted: bool = await p.boot(true, "old_empire", int(seed_s) if seed_s.is_valid_int() else 5, {"monsters.pressure": "none"})
	var v: LivingValley = p.v if booted else null
	p.hops = true
	if v == null or v.world == null or v.world.region == null:
		_gate("PM0", false, "New Journey boots with the country on")
		_done(p)
		return
	var pl := _pl(p)
	pl.ensure_plan(v)
	land = WildCountry.RegionTerrain.new(v.world.region.get(&"design"), v.world.get(&"hamlet_places") if v.world.get(&"hamlet_places") is Array else [])
	var only := OS.get_environment("Y_MOMENTS").split(",", false)
	var kinds: Array = Array(only) if not only.is_empty() else ["tor"]
	var free: Array = pl.country_list.filter(func(r: Dictionary) -> bool: return not String(r["poi"]).contains(":") and String(r["poi"]) not in kinds and PoiBody.stands(r))
	for i in OS.get_environment("Y_SKIP").to_int():      # another ground than the first that is free
		free.pop_front()
	var wear := {}
	var todo: Array = []
	for k: String in kinds:
		var own: Array = pl.country_list.filter(func(r: Dictionary) -> bool: return String(r["poi"]) == k and PoiBody.stands(r))
		if OS.get_environment("Y_NEAR") != "":            # where he meets it first: the home valley's own (its dens and hunting grounds: test_place_moments_dens)
			own = pl.plan_list.filter(func(r: Dictionary) -> bool: return String(r["poi"]) == k and not pl.moments.row_of(String(r["id"])).is_empty())
			own.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return PlaceMoment.flat(x["pos"], v.player_actor.global_position) < PlaceMoment.flat(y["pos"], v.player_actor.global_position))
			if not own.is_empty():
				print("  %s: the nearest, %s at %s" % [k, own[0]["id"], own[0]["pos"]])
		if not PoiBody.has_body(k):                          # a dungeon's mouth of that kind, or another kind's that wears it
			var ms: Array = SettlementEntrances.entrances_of(v).filter(func(e: Dictionary) -> bool: return not e.has("body"))
			var mine: Array = ms.filter(func(e: Dictionary) -> bool: return String(e["poi"]) == k)
			ms = ms.filter(func(e: Dictionary) -> bool: return String(e["poi"]) not in kinds and not mouths.has(String(e["id"])))
			if mine.is_empty() and not ms.is_empty():
				mine = [ms[OS.get_environment("Y_SKIP").to_int() % ms.size()]]
				print("  %s: none in this country; the mouth of the %s wears it" % [k, mine[0]["poi"]])
			if not mine.is_empty():
				var at_m := OS.get_environment("Y_SKIP").to_int() % mine.size()
				mouths[String(mine[at_m]["id"])] = k
				todo.append([k, String(mine[at_m]["id"])])
			continue
		if own.is_empty() and not free.is_empty():
			var r: Dictionary = free.pop_front()
			print("  %s: none in this country; the place of the %s wears it" % [k, r["poi"]])
			wear[String(r["id"])] = k
			own = [r]
		if not own.is_empty():
			todo.append([k, String(own[0]["id"])])
	_dress(pl, v, wear)
	_dress_mouths(p)
	var mute := pl.plan_list.filter(func(r: Dictionary) -> bool: return bool(r.get("anchor", false)) and PoiBody.has_body(String(r["poi"])))
	var lying := mute.filter(func(r: Dictionary) -> bool: return String(pl._place_spec(v, String(r["id"]), {})["body"]).contains(PlaceMoments.card_line(String(r["poi"]), pl.store(v).place(String(r["id"])))) != pl.moments.may_live(r))
	_gate("PM9", mute.size() >= 4 and lying.is_empty() and mute.any(func(r: Dictionary) -> bool: return pl.moments.may_live(r)) and not mute.all(func(r: Dictionary) -> bool: return pl.moments.may_live(r)),
		"of the valley's own hand-built places those speak of a moment that have one, and no other", str(mute.map(func(r: Dictionary) -> String: return "%s %s" % [r["id"], pl.moments.may_live(r)])))
	_gate("PM0", todo.size() == kinds.size(), "every kind asked for has a place in this country", "%d of %d" % [todo.size(), kinds.size()])
	for t: Array in todo:
		await _play(p, String(t[0]), String(t[1]), wear)
	_gate("PM8", p.trap.count == 0, "no SCRIPT ERROR", "%d %s" % [p.trap.count, str(p.trap.lines.slice(0, 6))])
	print("  wall %.0f s" % ((Time.get_ticks_msec() - wall) / 1000.0))
	_done(p)


func _done(p: Variant) -> void:
	print("test_place_moments: %d/%d passed" % [checks - fails, checks])
	if p != null and p.v != null:
		await p.finish()
	quit(1 if fails > 0 else 0)


const RoomT := preload("res://world/wild/moments/moment_room.gd")
var mouths := {}                         # entrance id -> the kind it is played as

func _dress_mouths(p: Variant) -> void:
	var pl := _pl(p)
	var other := false
	for e: Dictionary in SettlementEntrances.entrances_of(p.v):
		if mouths.has(String(e["id"])) and String(e["poi"]) != String(mouths[String(e["id"])]):
			e["poi"] = mouths[String(e["id"])]
			other = true
	if other or mouths.keys().any(func(id: String) -> bool: return not pl.moments.built.has(id)):
		pl._stand_bodies(p.v, p.v.world)


func _pos(p: Variant, id: String) -> Vector3:
	return _pl(p).moments.row_of(id)["pos"] if mouths.has(id) else _pl(p).plan_row(id)["pos"]


## A mouth has no card: what people say, and what became of it, he is told as he comes up to it.
func _card_at(p: Variant, id: String, wear: Dictionary) -> String:
	if not mouths.has(id):
		return await super(p, id, wear)
	var m := await _near_it(p, id, wear)
	var ms := _pl(p).moments
	if m == null:
		return ""
	ms._greeted.clear()
	ms.said.clear()
	await p.walk_keys(m.at(0.0, PlaceMoment.flat(m.spot(), m.over(0.0, 0.0, 0.0)) + 4.5), 1.5, 30.0)
	for i in 120:
		if ms._greeted.has(id):
			break
		await p.frames(5)
	for line: String in ms.said:                               # (on the way he may slide over some ice that has a word of its own to say)
		if line == PlaceMoments.card_line(m.kind, m.state()):
			return line
	return ""


func _pl(p: Variant) -> ValleyPlaces:
	return ValleyLife.of(p.v).provider("places") as ValleyPlaces


## The live moment of a place, waited for: he stands near and its body is settled.
func moment(p: Variant, id: String) -> PlaceMoment:
	for i in 900:
		var ms := _pl(p).moments
		if ms.live.has(id):
			return ms.live[id]
		await p.frames(2)
	return null


## He walks to a spot of the moment by keys and stands there with the key's words before him: whether they are the moment's own.
func to_spot(p: Variant, m: PlaceMoment, key: String, secs := 30.0) -> bool:
	var how := load("res://tests/wild/moments/%s.gd" % m.kind) as GDScript
	var way: Array = how.get_script_constant_map().get("WAY", [])
	for tries in 4:
		var s := spot_of(m, key)
		if s.is_empty():
			return false
		var at: Vector3 = s["at"]
		# From outside the body, or when the straight way has failed: by the way in.
		var off := PoiBody.turn(Vector2(p.v.player_actor.global_position.x, p.v.player_actor.global_position.z) - m.mid, -m.yaw).abs()
		if tries > 0 or off.x > m.half.x - 1.0 or off.y > m.half.y - 1.0:
			for q: Array in way:                                    # the way in: a stair's foot, a gap in a wall
				await p.walk_keys(m.at(float(q[0]), float(q[1])), 0.8, 20.0)
			if how.get_script_method_list().any(func(f: Dictionary) -> bool: return String(f["name"]) == "way") and local_in(m, at):
				for q2: Vector3 in how.call(&"way", m):             # ... or by the body's own hooks, where every build has another
					await p.walk_keys(q2, 0.7, 15.0)
		if mouths.has(m.id) and RoomT.round_to(m, at, 1.0).size() > 2 and PlaceMoment.flat(p.v.player_actor.global_position, at) > 9.0:      # round the piece, not through its stair
			for q3: Vector3 in RoomT.round_to(m, at, RoomT.side_to(m, at)).slice(0, -1):
				await p.walk_keys(q3, 1.2, 15.0)
		var was_at: Vector3 = p.v.player_actor.global_position
		await p.walk_keys(at, 0.7, minf(secs, 12.0))
		for round_it in 6:                                       # a trunk or a fence's end in the straight way: he steps round it, as anybody does
			var he: Vector3 = p.v.player_actor.global_position
			if PlaceMoment.flat(he, at) <= 1.6:
				break
			if PlaceMoment.flat(he, was_at) < 1.0:
				var on := Vector3(at.x - he.x, 0.0, at.z - he.z).normalized()
				if round_it % 3 == 0:                            # knee-high, a fence: over it
					await _leap(p, at)
					was_at = p.v.player_actor.global_position
					await p.walk_keys(at, 0.7, minf(secs, 12.0))
					continue
				await p.walk_keys(he + on.rotated(Vector3.UP, 1.5 if round_it % 2 == 0 else -1.5) * (2.5 + 1.5 * float(round_it / 2)) + on * 0.5, 0.6, 4.0)
			was_at = p.v.player_actor.global_position
			await p.walk_keys(at, 0.7, minf(secs, 12.0))
		p.look_at(at)
		await p.frames(12)
		if p.hud_prompt().contains(VoiceWords.say(String(s["text"]))):
			return true
		if PlaceMoment.flat(p.v.player_actor.global_position, at) > 1.6:      # a wall between: from another side
			var side := Vector3(1.6, 0.0, 0.0).rotated(Vector3.UP, m.yaw + PI * 0.5 * float(tries))
			await p.walk_keys(at + side, 0.8, 6.0)
	print("    not at '%s': prompt '%s', %.1f m off, he %s, it %s" % [key, p.hud_prompt(), PlaceMoment.flat(p.v.player_actor.global_position, spot_of(m, key).get("at", Vector3.INF)), p.v.player_actor.global_position, spot_of(m, key).get("at", Vector3.INF)])
	return false


## Forward, and a jump on the way, by keys.
func _leap(p: Variant, to: Vector3) -> void:
	Input.action_press(&"move_forward")
	for i in 60:
		p.look_at(to)
		if i == 8:
			Input.action_press(&"jump")
		elif i == 16:
			Input.action_release(&"jump")
		await physics_frame
	Input.action_release(&"move_forward")


## Does a point lie within the body?
static func local_in(m: PlaceMoment, q: Vector3) -> bool:
	var l := m.local(q).abs()
	return l.x < m.half.x and l.y < m.half.y


static func spot_of(m: PlaceMoment, key: String) -> Dictionary:
	for s: Dictionary in m.spots():
		if String(s["key"]) == key:
			return s
	return {}


## To the spot, and E.
func do(p: Variant, m: PlaceMoment, key: String, secs := 30.0) -> bool:
	if not await to_spot(p, m, key, secs):
		return false
	await p.key("E")
	await p.frames(4)
	return true


## Waits until `ok` holds, at the most so many seconds of the game's own frames.
func until(p: Variant, ok: Callable, secs := 20.0) -> bool:
	for i in int(secs * 60.0):
		if bool(ok.call()):
			return true
		await physics_frame
	return false


## The clock put to an hour, the sky with it.
func to_hour(p: Variant, h: float) -> void:
	var v: LivingValley = p.v
	ValleyOrientation.pass_minutes(v, posmod(int(h * 60.0) - posmod(int(ValleyPlaces._tick(v)), 1440), 1440))
	await p.frames(30)


func card_words(p: Variant) -> String:
	return _card_words(p.v)


func _near_it(p: Variant, id: String, wear: Dictionary) -> PlaceMoment:
	var v: LivingValley = p.v
	var pl := _pl(p)
	pl.ensure_plan(v)
	if wear.has(id) and String(pl.plan_row(id).get("poi", "")) != String(wear[id]):
		_dress(pl, v, wear)
	_dress_mouths(p)
	var at := _pos(p, id)
	var q := v.player_actor.global_position
	if Vector2(q.x - at.x, q.z - at.z).length() > 45.0:
		for more in 6:
			if await _stand_near(p, at, float(pl.moments.row_of(id)["lie"]["yaw"]), 30.0):
				break
	if not pl.moments.built.has(id):
		await _up(p, pl, id)
	return await moment(p, id)


func _load(p: Variant, id: String, wear: Dictionary) -> PlaceMoment:
	await p.close_all()
	await p.key("F5")
	await p.frames(20)
	_pl(p).store(p.v).place(id).clear()                          # what the load does not bring back is gone
	await p.key("F9")
	await p.frames(90)
	return await _near_it(p, id, wear)


func _play(p: Variant, kind: String, id: String, wear: Dictionary) -> void:
	var v: LivingValley = p.v
	var how: GDScript = load("res://tests/wild/moments/%s.gd" % kind)
	var consts := how.get_script_constant_map()
	var tale := OS.get_environment("Y_TALE")
	if tale.is_valid_int():
		_pl(p).store(v).place(id)[PlaceMoments.TALE] = int(tale)
		_pl(p).moments.drop(id)
	await to_hour(p, float(consts.get("HOUR", 10.0)))
	var m := await _near_it(p, id, wear)
	_gate("PM0 " + kind, m != null, "it lives when he is near", "tale %d" % (m.tale if m != null else -1))
	if m == null:
		return
	var end_id := end_for(consts)
	var r := PlaceMoments.end_of(m.doc, PlaceMoments.end_no(m.doc, end_id), m.tale)
	var card := await _card_at(p, id, wear)
	await p.close_all()
	var pl := _pl(p)
	var town := _next_town(pl, v, _pos(p, id))
	var used: Dictionary = pl.store(v).slot(int(v.local_slot))["used"]
	for k: Variant in used.keys():
		if String(k).begins_with("did|") or String(k).begins_with("told"):
			used.erase(k)
	_gate("PM7 " + kind, card != "" and card.contains(PlaceMoments.card_line(kind, {PlaceMoments.TALE: m.tale})) and not card.contains(String(r["after"])) \
		and PlaceWord.heard(used, pl.wp, pl.told_rows(v), pl._news_towns(v), int(town["sid"]), ValleyPlaces.today(v) + 1).is_empty(), "planted: before, the card tells what people say, nothing of him, and the town is silent", card.right(140).replace("\n", " "))
	m = await moment(p, id)
	var first: Array = m.spots()
	var seen := not first.is_empty() and await to_spot(p, m, String(consts.get("FIRST", first[0]["key"] if not first.is_empty() else "")))
	_gate("PM1 " + kind, seen, "he walks up to it, and the key says its words", "'%s', %.0f m from the place's spot" % [p.hud_prompt(), PlaceMoment.flat(first[0]["at"], m.spot()) if not first.is_empty() else -1.0])
	var hp := v.player_actor.vitals
	hp.hp = hp.max_hp
	await how.call(&"wrong", self, p, m)
	await p.close_all()
	_gate("PM2 " + kind, m.ended() == 0 and hp.hp >= hp.max_hp * 0.7, "done wrong it is not over, and costs little", "health %.2f; said: %s" % [hp.hp / hp.max_hp, _pl(p).moments.said.slice(-2)])
	hp.hp = hp.max_hp
	if how.get_script_method_list().any(func(q: Dictionary) -> bool: return String(q["name"]) == "half"):
		await how.call(&"half", self, p, m)
		var was := _nums(m)
		m = await _load(p, id, wear)
		_gate("PM3 " + kind, m != null and was.size() > 1 and _nums(m) == was, "half done, it is so after F5 and F9", str(was))
	var had := _has(p, _pl(p))
	var there: Variant = await to_end(self, how, p, m)
	if there is String and there != "" and there != id:          # it ends at another place of its kind
		id = there
	m = await moment(p, id)
	r = PlaceMoments.end_of(m.doc, PlaceMoments.end_no(m.doc, end_id), m.tale)
	town = _next_town(_pl(p), v, _pos(p, id))
	await until(p, func() -> bool: return m.ended() != 0, 4.0)
	await p.frames(10)
	var told := card_words(p)
	await p.close_all()
	var got := _gained(had, _has(p, _pl(p)))
	var win: Dictionary = r.get("win", {})
	var thing := _pl(p).wp.item_name(String(win["item"])) if win.has("item") else ""
	_gate("PM4 " + kind, String(m.end_row().get("id", "")) == end_id and told.contains(String(r["title"])) and (thing == "" or got.any(func(g: String) -> bool: return g.begins_with(thing))),
		"done right it is over, told, and gives what it gives", "end '%s'; %s; card: %s" % [m.end_row().get("id", ""), ", ".join(got), told.left(120).replace("\n", " ")])
	var stays: StringName = &"after_2" if second() and how.get_script_method_list().any(func(q: Dictionary) -> bool: return String(q["name"]) == "after_2") else &"after"
	if how.get_script_method_list().any(func(q: Dictionary) -> bool: return String(q["name"]) == String(stays)):
		_gate("PM4b " + kind, bool(await how.call(stays, self, p, m)), "the place is another for good")
	var over := m.ended()
	m = await _load(p, id, wear)
	card = await _card_at(p, id, wear)
	await p.close_all()
	var still := not m.spots().any(func(s: Dictionary) -> bool: return first.any(func(f: Dictionary) -> bool: return f["key"] == s["key"])) or consts.has("AGAIN")
	_gate("PM5 " + kind, m.ended() == over and still and card.contains(String(r["after"])), "after F5 and F9 it is over, not offered again, and the card says what became of it", card.right(150).replace("\n", " "))
	if OS.get_environment("Y_NO_TOWN") == "" and r.has("heard"):
		await _days(p, 1)
		var said := await _town_talk(p, _pl(p), town, [String(r["heard"])] as Array[String])
		if said == "":                                               # six people with matters of their own: one voice a talk is the town's rule (OneVoice), so he asks once more the day after
			print("  %s: nobody spoke of it on the first day" % kind)
			await _days(p, 1)
			said = await _town_talk(p, _pl(p), town, [String(r["heard"])] as Array[String])
		if said == "":                                               # whose silence is it: does the town not know it, or did nobody get round to it?
			var u: Dictionary = _pl(p).store(v).slot(int(v.local_slot))["used"]
			print("  %s: the town would say today: %s; deeds kept: %s" % [kind, PlaceWord.heard(u, _pl(p).wp, _pl(p).told_rows(v), _pl(p)._news_towns(v), int(town["sid"]), ValleyPlaces.today(v)),
				u.keys().filter(func(k: Variant) -> bool: return String(k).begins_with("did|") or String(k).begins_with("told"))])
		_gate("PM6 " + kind, said != "", "the next town speaks of it", "%s: %s" % [town.get("name", "?"), said.left(160)])
	else:
		print("  PM6 %s: the town was not asked" % kind)


static func _nums(m: PlaceMoment) -> Dictionary:
	var out := {}
	var st := m.state()
	for k: String in st:
		if k.begins_with(PlaceMoment.PRE):
			out[k] = int(st[k])
	return out

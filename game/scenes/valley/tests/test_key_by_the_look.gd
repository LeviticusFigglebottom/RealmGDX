extends SceneTree
## In the village the interact key is for what he looks at, not for what stands at his elbow or before his feet
## (KeyChoice; the same in a dungeon: test_site_puzzles_by_hand PH5). Headless, in the real LivingValley at ten o'clock.
##   KL1  before every person and thing of the village, from eight sides and three distances, the view on it and his feet
##        turned a quarter away: the key is its own
##   KL2  of two people an arm's length apart the one he looks at answers, by the key and by the words alike
##   KL3  a fallen man's things at his elbow do not take the key from the person he looks at; looked at, they have it
##   KL4  body turned wholly away and the view on the person, by the game's own controller: in third person and in first the key
##        is theirs; planted, in third person it is not
##   KL7  somebody who stands by the wayside shrine and is looked at is spoken with; planted: "Kneel"
##   KL5  beside his horse, his eyes on her and somebody nearer at his back: the key is hers; his eyes on them, theirs. Planted, by nearness:
##        theirs both times
##   KL6  the same before the recruiting serjeant, the boatman's post, the sellswords' captain and the dice: the one rule for every
##        system that reads the key itself. Planted, by nearness: the neighbour at his back has the key
##   KL8  an unread book on a counter, looked at before the keeper, has the key; read, or not there, the keeper has it. Planted: the
##        book counts for nothing. And whatever gives way to a keeper somewhere has the key from another side
## Planted: the key by his feet again, and people by nearness again: KL1 and KL2 must find it.
##   godot --headless --path game --script res://scenes/valley/tests/test_key_by_the_look.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const U := preload("res://people/tests/t_util.gd")
const SitePlan := preload("res://world/grammar/valley_site_plan.gd")

var lv: LivingValley
var u: Object


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _settle(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _stand(at: Vector3, look: Vector3, feet := PI * 0.5) -> void:
	var yaw := atan2(look.x, look.z)
	lv.player_actor.global_position = at
	lv.player_actor.rotation.y = yaw + feet
	lv.player_actor.face_yaw = yaw + feet
	lv.player_ctrl.cam_yaw = yaw + PI


func _key() -> Dictionary:
	return InteractPick.choose(lv.interact_candidates(), lv.player_actor.global_position, lv.interact_forward())


static func _off(a: Vector3, b: Vector3) -> Vector3:
	return Vector3(a.x - b.x, 0.0, a.z - b.z)


## id -> place of everything the key finds in the village; what has no place of its own (the river goes along with him) is out.
func _things() -> Dictionary:
	var at := {}
	var gone := {}
	for x in range(-60, 61, 2):
		for z in range(-60, 61, 2):
			var p := Vector3(x, lv.world.ground_y_at(x, z) + 0.05, z)
			for k in 4:
				_stand(p, Vector3.FORWARD.rotated(Vector3.UP, k * PI * 0.5))
				for c: Dictionary in lv.interact_candidates():
					var id := String(c["id"])
					if at.has(id) and _off(at[id], c["pos"]).length() > 0.05:
						gone[id] = true
					at[id] = c["pos"]
					_kind[id] = String(c.get("piece", ""))
	for id: String in gone:
		at.erase(id)
	return at


## `only`: the things he looks at, all of `at` when empty.
func _wrongs(at: Dictionary, only := {}) -> Array:
	var n := 0
	var over := {}
	var in_front := {}
	var bad: Array[String] = []
	for id: String in (at if only.is_empty() else only):
		var to: Vector3 = at[id]
		for k in 8:
			for m: float in [0.8, 1.1, 1.4]:
				var from := to + Vector3(sin(k * PI / 4.0), 0.0, cos(k * PI / 4.0)) * m
				from.y = lv.world.ground_y_at(from.x, from.z) + 0.05
				var look := _off(to, from).normalized()
				var out := false
				for o: String in at:               # nobody stands inside another; one nearer in the same line may have it
					var off := _off(at[o], from)
					out = out or o != id and (off.length() < 0.45 or off.length() < m + 0.3 and look.dot(off.normalized()) > 0.95)
				if out:
					continue
				_stand(from, look)
				if not id.get_slice(":", 0) in ["talk", "combat"] and not _given_to_keeper(id, m) and not lv.interact_candidates().any(func(c: Dictionary) -> bool: return String(c["id"]) == id):
					continue                       # not in reach from this side (a wall, a bank); of people and fighters the lists name one, and it must be he
				n += 1
				var got := _key()
				var centred := float(got.get("angle_deg", 180.0)) <= InteractPick.CENTRE_DEG
				if centred and (id.begins_with("deeds:stall_shut") or id.begins_with("talk:") and bool(got.get("fixed", false)) and float(got["angle_deg"]) <= InteractPick.SAME_LINE_DEG):
					continue                       # both are in the middle of his view: a shut stall gives way, a counter goes before its keeper (InteractPick 4)
				if not at.has(String(got.get("id", ""))) and float(got.get("angle_deg", 180.0)) <= InteractPick.LOOK_DEG and float(got["distance_m"]) < m:
					in_front[id] = "%s, %d" % [got["id"], int(String(in_front.get(id, ", 0")).get_slice(", ", 1)) + 1]
					continue                       # nearer in the same line, as above, of what has no one place and so is not in `at` (the way out under his feet)
				if (String(_kind.get(id, "")) == "counter" or float(got.get("angle_deg", 180.0)) <= InteractPick.SAME_LINE_DEG) and String(got.get("id", "")).begins_with("home_keeper:") \
						and float(got.get("angle_deg", 180.0)) <= InteractPick.LOOK_DEG and float(got["distance_m"]) > m:
					over[id] = int(over.get(id, 0)) + 1      # he looks at both, the keeper behind the counter, or in one line with the piece: the keeper (HomeVisits)
					continue
				if String(got.get("id", "")) != id:
					bad.append("%s from %d, %.1f m: %s, %.2f m, %.0f degrees" % [id, k * 45, m, got.get("id", "nothing"), float(got.get("distance_m", 0.0)), float(got.get("angle_deg", 0.0))])
	return [n, bad, over, in_front]


## A piece in reach that is off the list because the keeper of its house has the key: lost to them, not out of reach.
func _given_to_keeper(id: String, m: float) -> bool:
	return id.begins_with("home_look:") and m <= HomeVisits.LOOK_REACH_M and String(_key().get("id", "")) == "home_keeper:" + id.get_slice(":", 1)


func _has_a_side(id: String, spot: Vector3) -> bool:
	for n in 36:
		for m: float in [0.5, 0.8, 1.1, 1.4]:
			var from := spot + Vector3.FORWARD.rotated(Vector3.UP, n * TAU / 36.0) * m
			from.y = lv.world.ground_y_at(from.x, from.z) + 0.05
			_stand(from, _off(spot, from).normalized())
			if String(_key().get("id", "")) == id:
				return true
	return false


## No counter of the village has a book today (skill_teachers.json `shelves`): one is laid there for this row and taken away.
func _book_on_the_counter(at: Dictionary) -> void:
	const BOOK := "estate_rolls"
	var shelves: Dictionary = SkillTeachers.rules()["shelves"]
	var book := ValleyTeachers._book_of(lv)
	var got := {"none": [], "laid": [], "planted": [], "read": [], "behind": []}
	var want := {"none": [], "laid": []}
	var lost: Array[String] = []
	for id: String in at:
		var site := id.get_slice(":", 1)
		var kid := "home_keeper:" + site
		if not id.begins_with("home_look:") or String(_kind.get(id, "")) != "counter" or not at.has(kid) or shelves.has(site + ":counter"):
			continue
		var line := _off(at[id], at[kid]).normalized()
		var from: Vector3 = (at[id] as Vector3) + line * 0.8 + line.cross(Vector3.UP) * 0.15
		from.y = lv.world.ground_y_at(from.x, from.z) + 0.05
		_stand(from, _off(at[id], from).normalized())
		if not lv.interact_candidates().any(func(c: Dictionary) -> bool: return String(c["id"]) == kid):
			continue
		want["none"].append(kid)
		want["laid"].append(id)
		got["none"].append(String(_key().get("id", "")))
		HomeVisits.planted_behind = true
		got["behind"].append(String(_key().get("id", "")))
		HomeVisits.planted_behind = false
		if got["none"].back() != kid:
			lost.append("%s from %s: %s" % [id, from, lv.interact_candidates().map(func(c: Dictionary) -> Array: return [c["id"], c.get("piece", ""), c["pos"], c.get("bias_deg", 0.0)])])
		shelves[site + ":counter"] = [BOOK]
		got["laid"].append(String(_key().get("id", "")))
		HomeVisits.planted_no_book = true
		got["planted"].append(String(_key().get("id", "")))
		HomeVisits.planted_no_book = false
		var mine: Dictionary = book._slots[lv.local_slot]
		var before: Array = (mine.get("read", []) as Array).duplicate()
		mine["read"] = before + [BOOK]
		got["read"].append(String(_key().get("id", "")))
		mine["read"] = before
		shelves.erase(site + ":counter")
	u.check(not (want["laid"] as Array).is_empty() and got["laid"] == want["laid"], "KL8 an unread book on the counter he looks at has the key, at %d counters" % (want["laid"] as Array).size(), got)
	u.check(got["none"] == want["none"] and got["read"] == want["none"], "KL8 without a book, or with one he has read, the keeper has it", [lost, got])
	u.check(got["behind"] != want["none"], "KL8 planted: what stands behind the counter counts, and the smith loses the key to his own counter", got["behind"])
	u.check(got["planted"] != want["laid"], "KL8 planted: the book counts for nothing, the keeper has the key", got["planted"])


## The other way about: his eyes on the keeper, a piece in front of them in one line with his look, or 4 to 12 degrees off it.
func _over_a_piece(at: Dictionary) -> Array:
	var tried: Array[String] = []
	var lost: Array[String] = []
	for kid: String in at:
		if not kid.begins_with("home_keeper:"):
			continue
		for n in 72:
			for m: float in [1.1, 1.3, 1.6]:
				var from: Vector3 = (at[kid] as Vector3) + Vector3.FORWARD.rotated(Vector3.UP, n * TAU / 72.0) * m
				var look := _off(at[kid], from).normalized()
				var before := at.keys().filter(func(id: String) -> bool:
					var o := _off(at[id], from)
					return id.begins_with("home_look:" + kid.get_slice(":", 1)) and o.length() > 0.45 and o.length() < m and (rad_to_deg(look.angle_to(o)) > 4.0 or rad_to_deg(look.angle_to(o)) < 0.9) and rad_to_deg(look.angle_to(o)) < 12.0)
				if before.is_empty():
					continue
				from.y = lv.world.ground_y_at(from.x, from.z) + 0.05
				_stand(from, look)
				var ids: Array = lv.interact_candidates().map(func(c: Dictionary) -> String: return String(c["id"]))
				if not ids.has(kid):
					continue
				tried.append("%s %d" % [kid.get_slice(":", 1), n * 5])
				var got := String(_key().get("id", ""))
				if got.begins_with("home_look:"):
					lost.append("%s from %d, %.1f m: %s (%s)" % [kid, n * 5, m, got, _kind.get(got, "")])
	return [tried, lost]


## A keeper behind a piece that is no counter, he stands a hand's breadth beside their line and looks at the piece: it has the key.
func _behind_a_piece(at: Dictionary) -> Array:
	var tried: Array[String] = []
	var lost: Array[String] = []
	for id: String in at:
		var kid := "home_keeper:" + id.get_slice(":", 1)
		if not id.begins_with("home_look:") or String(_kind.get(id, "")) == "counter" or not at.has(kid):
			continue
		var line := _off(at[id], at[kid])
		for m: float in [0.5, 0.8, 1.1]:
			if line.length() < 0.05:
				break
			var from: Vector3 = (at[id] as Vector3) + line.normalized() * m + line.normalized().cross(Vector3.UP) * 0.15
			from.y = lv.world.ground_y_at(from.x, from.z) + 0.05
			_stand(from, _off(at[id], from).normalized())
			var ids: Array = lv.interact_candidates().map(func(c: Dictionary) -> String: return String(c["id"]))
			if not ids.has(kid) or not ids.has(id) and not _given_to_keeper(id, m):
				continue
			tried.append(id)
			var got := String(_key().get("id", ""))
			if got == kid:
				lost.append("%s (%s), %.1f m: %s" % [id, _kind.get(id, ""), m, got])
	return [tried, lost]


func _run() -> void:
	u = U.new("key_by_the_look")
	var tmp := OS.get_user_data_dir().path_join("key_by_the_look")
	DirAccess.make_dir_recursive_absolute(tmp)
	lv = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	while lv.world == null or lv.player_actor == null or not bool(lv.get(&"_ready_done")):
		await process_frame
	await _settle(10)
	while lv.atmosphere_rig.get_hour() < 10.0 or lv.atmosphere_rig.get_hour() > 11.0:
		ValleyOrientation.pass_minutes(lv, 30)
		await _settle(60)
	await _settle(200)
	var at := _things()
	var w := _wrongs(at)
	u.check(at.size() > 12 and int(w[0]) > 100 and (w[1] as Array).is_empty(), "KL1 the key is for what he looks at (%d things, %d places)" % [at.size(), w[0]], "%d wrong %s" % [(w[1] as Array).size(), str((w[1] as Array))])
	for i in range(0, (w[1] as Array).size(), 6):
		print("    wrong: ", (w[1] as Array).slice(i, i + 6))      # the gate cuts a long line
	print("    ", at.keys())
	print("    over a counter the keeper goes first at %d of %d places; what gives way there: %s" % [(w[2] as Dictionary).values().reduce(func(a: int, b: int) -> int: return a + b, 0), w[0], w[2]])
	print("    in front without one place: not asked for %d things (what, how often): %s" % [(w[3] as Dictionary).size(), w[3]])
	var shut_in: Array = (w[2] as Dictionary).keys().filter(func(id: String) -> bool: return not _has_a_side(id, at[id]))
	u.check(not (w[2] as Dictionary).is_empty() and shut_in.is_empty(), "KL8 each of the %d pieces that give way to a keeper has the key from another side" % (w[2] as Dictionary).size(), shut_in)
	_book_on_the_counter(at)
	var faces := _over_a_piece(at)
	u.check((faces[0] as Array).size() > 2 and (faces[1] as Array).is_empty(), "KL1 he looks a keeper in the face over a piece, in line or a little beside: the keeper", faces)
	HomeVisits.planted_hidden = true
	var hid := _over_a_piece(at)
	HomeVisits.planted_hidden = false
	u.check(not (hid[1] as Array).is_empty(), "KL1 planted: hidden by the piece, as before", hid[1])
	var pieces := _behind_a_piece(at)
	u.check(not (pieces[0] as Array).is_empty() and (pieces[1] as Array).is_empty(), "KL1 a piece that is no counter is not lost to the keeper behind it", pieces)
	LivingValley.planted_feet_look = true
	var feet := _wrongs(at)
	LivingValley.planted_feet_look = false
	u.check((feet[1] as Array).size() > 20, "KL1 planted: by his feet it is often another's", (feet[1] as Array).size())
	var indoors := {}                              # the pieces of the open houses and who keeps them
	for id: String in at:
		if id.get_slice(":", 0) in ["home_look", "home_keeper"]:
			indoors[id] = at[id]
	HomeVisits.planted_keeper_first = true
	var kept := _wrongs(at, indoors)
	var behind := _behind_a_piece(at)
	HomeVisits.planted_keeper_first = false
	u.check(not (behind[1] as Array).is_empty(), "KL1 planted: the keeper first everywhere, and a piece before them is lost", behind)
	u.check(not (kept[1] as Array).is_empty() and (kept[1] as Array).all(func(t: String) -> bool: return not (w[1] as Array).has(t)), "KL1 planted: the keeper before the thing beside them that he looks at, at places that are right without it", kept[1])
	print("    planted, the keeper takes %d places: %s" % [(kept[1] as Array).size(), kept[1]])
	await _two()
	KeyChoice.planted_elbow = true
	var near := _pair()
	KeyChoice.planted_elbow = false
	u.check(near > 0, "KL2 planted: weighed as before, the neighbour answers", near)
	_by_the_shrine()
	_fallen()
	await _away()
	_beside_her()
	_beside_the_others()
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _settle(3)
	quit(u.finish())


var _kind := {}                                  # id -> what sort of piece it is, of the open houses
var _a: ValleyResidents.Agent
var _b: ValleyResidents.Agent


## Two of the village an arm's length apart on the green; how often the one he does not look at gets the key.
func _pair() -> int:
	var bad := 0
	for pair: Array in [[_a, _b], [_b, _a]]:
		var one: ValleyResidents.Agent = pair[0]
		for deg: int in [-50, -25, 0, 25, 50]:
			for m: float in [0.8, 1.1, 1.4]:
				var from := one.pos + Vector3(0, 0, 1).rotated(Vector3.UP, deg_to_rad(deg)) * m
				var o := _off((pair[1] as ValleyResidents.Agent).pos, from)
				var look := _off(one.pos, from).normalized()
				if o.length() < 0.45 or o.length() < m and look.dot(o.normalized()) > 0.95:
					continue
				_stand(from, look)
				var got := lv.interact_target()
				bad += int(String(got.get("key", "")) != one.key or not lv.interact_prompt().contains(String(got.get("name", "?"))))
	return bad


## Two of the village who stand and can be spoken with. By the hour somebody is always on the way: it is asked again until two stand
## (the row took the first two of that instant, and once there was one).
func _two() -> void:
	var out: Array = []
	for _i in 900:
		out = (ValleyTalk.of(lv).call(&"_residents") as ValleyResidents).agents.filter(func(a: ValleyResidents.Agent) -> bool: return a.phase == ValleyResidents.PH_AT and a.activity != "stall_front")
		var there: Array = ValleyTalk.of(lv).call(&"_candidates").map(func(c: Dictionary) -> String: return String(c["key"]))
		out = out.filter(func(a: ValleyResidents.Agent) -> bool: return there.has(a.key))
		if out.size() >= 2:
			break
		await physics_frame
	u.check(out.size() >= 2, "KL2 two of the village stand where they can be spoken with", out.size())
	_a = out[0]
	_b = out[1]
	var g := Vector3(0.0, 0.0, 30.0)
	g.y = lv.world.ground_y_at(g.x, g.z)
	_a.pos = g
	_b.pos = g + Vector3(0.7, 0.0, 0.0)
	(ValleyFirstHour.of(lv) as ValleyFirstHour).set(&"_still_s", 5.0)
	var bad := _pair()
	u.check(bad == 0, "KL2 of two side by side the one he looks at answers, words and key alike", bad)


## Somebody who stands by the wayside shrine, looked at from all sides: words and key are theirs (QA audit 13 row 9).
func _by_the_shrine() -> void:
	var sid := ""
	var shrine := Vector3(SitePlan.SHRINE_POS.x, 0.0, SitePlan.SHRINE_POS.y)
	for x in range(-2, 3):
		for z in range(-2, 3):
			var p := Vector3(shrine.x + x, 0.0, shrine.z + z)
			p.y = lv.world.ground_y_at(p.x, p.z) + 0.05
			for k in 4:
				_stand(p, Vector3.FORWARD.rotated(Vector3.UP, k * PI * 0.5))
				for c: Dictionary in lv.interact_candidates():
					if bool(c.get("fixed", false)) and not bool(c.get("person", false)) and _off(c["pos"], shrine).length() < 3.0 and float(c.get("bias_deg", 0.0)) >= 0.0:
						if String(c["id"]).begins_with("places:") or sid == "":
							sid = String(c["id"])
							shrine = c["pos"]
	var count := func() -> Array:
		var n := 0
		var in_line := 0
		var lost: Array[String] = []
		for k in 8:
			_a.pos = shrine + Vector3.FORWARD.rotated(Vector3.UP, k * PI / 4.0) * 0.9
			_a.pos.y = lv.world.ground_y_at(_a.pos.x, _a.pos.z)
			for j in 12:
				for m: float in [1.4, 2.2]:
					var from := _a.pos + Vector3.FORWARD.rotated(Vector3.UP, j * PI / 6.0 + 0.13) * m
					from.y = lv.world.ground_y_at(from.x, from.z) + 0.05
					var look := _off(_a.pos, from).normalized()
					_stand(from, look)
					n += 1
					var got := lv.interact_target()
					if bool(got.get("fixed", false)) and not bool(got.get("person", false)) and float(got.get("angle_deg", 180.0)) <= InteractPick.SAME_LINE_DEG:
						in_line += 1                  # a fixed thing in one line with them: the older rule (InteractPick 4)
						continue
					if String(got.get("key", "")) != _a.key or not lv.interact_prompt().contains(String(got.get("name", "?"))):
						lost.append("%d/%d, %.1f m: %s" % [k * 45, j * 30, m, got.get("id", "nothing")])
		return [n, lost, in_line]
	var now: Array = count.call()
	InteractPick.planted_things_first = true
	var then: Array = count.call()
	InteractPick.planted_things_first = false
	u.check(sid != "" and int(now[0]) > 60 and (now[1] as Array).is_empty(), "KL7 somebody by the wayside shrine (%s) is spoken with from %d places" % [sid, now[0]], now[1])
	u.check(int(now[2]) * 10 < int(now[0]), "KL7 in one line with a fixed thing at %d of them: that thing" % now[2], now[2])
	u.check((then[1] as Array).size() > 3, "KL7 planted: the shrine beside them has it", then[1])


func _fallen() -> void:
	var ce := lv.combat_encounters
	var from := _a.pos + Vector3(0.0, 0.05, 1.2)
	var drop: Dictionary = ce.call(&"_spawn_loot_drop", {"id": "planted_man", "archetype": "arming_sword", "material_tier": "iron", "pos": from + Vector3(-0.9, 0.0, 0.0)})
	_stand(from, _off(_a.pos, from).normalized())
	var t := lv.interact_target()
	u.check(String(t.get("key", "")) == _a.key, "KL3 a fallen man's things at his elbow do not take the key", t)
	_stand(from, Vector3.LEFT)
	t = lv.interact_target()
	u.check(String(t.get("kind", "")) == "combat", "KL3 looked at, they have it", [t, drop])
	(ce.get(&"_loot_drops") as Array).clear()      # or they lie in line behind the horse of KL5


## Him between two people, the view on one and his feet to the other; the controller runs, so in first person his body comes round.
func _away() -> void:
	for v: StringName in [&"tp", &"fp"]:
		lv.player_ctrl.set_view(v)
		_a.pos = Vector3(0.0, 0.0, 30.0)
		_a.pos.y = lv.world.ground_y_at(0.0, 30.0)
		_b.pos = _a.pos + Vector3(0.0, 0.0, 2.8)
		_stand(_a.pos + Vector3(0.0, 0.05, 1.5), Vector3.FORWARD, PI)
		await _settle(3)
		_a.pos = Vector3(0.0, _a.pos.y, 30.0)          # (they go about their day meanwhile)
		_b.pos = _a.pos + Vector3(0.0, 0.0, 2.8)
		var got := _key()
		LivingValley.planted_feet_look = true
		var old := _key()
		LivingValley.planted_feet_look = false
		u.check(String(got.get("key", "")) == _a.key and (String(old.get("key", "")) == (_b.key if v == &"tp" else _a.key)),
			"KL4 %s: his feet to one, his eyes on the other: the other (planted, by his feet: %s)" % [v, "the first" if v == &"tp" else "the same, for there they are one"], [got.get("id", ""), old.get("id", ""), _a.key, _b.key])


func _beside_her() -> void:
	var m := ValleyMounts.of(lv)
	var slot := lv.local_slot
	m.grant_horse(slot, "bramble", "earned")
	m.saddle_horse(slot)
	var hb := m.body(slot)
	var at := Vector3(0.0, 0.0, 30.0)
	at.y = lv.world.ground_y_at(at.x, at.z)
	hb.place(at, 0.0)
	var from := at + Vector3(1.4, 0.05, 0.0)
	_a.pos = from + Vector3(0.6, -0.05, 0.0)
	_b.pos = at + Vector3(0.0, 0.0, 12.0)
	(ValleyFirstHour.of(lv) as ValleyFirstHour).set(&"_still_s", 5.0)
	_stand(from, Vector3.LEFT, 0.0)
	var hers := m.interact_target(slot)
	var near := lv.interact_target()
	ValleyKeyGate.planted_nearer = true
	var old := m.interact_target(slot)
	ValleyKeyGate.planted_nearer = false
	u.check(String(hers.get("kind", "")) == "mount" and String(near.get("key", "")) == _a.key and old.is_empty(), "KL5 his eyes on his horse, somebody nearer at his back: the key is hers; planted, by nearness, it is not",
		[hers, near.get("id", ""), near.get("distance_m", 0.0), old])
	_stand(from, Vector3.RIGHT, 0.0)
	u.check(m.interact_target(slot).is_empty() and String(lv.interact_target().get("key", "")) == _a.key, "KL5 his eyes on them: theirs", [m.interact_target(slot), lv.interact_target().get("id", "")])


func _beside_the_others() -> void:
	var slot := lv.local_slot
	var sv := ValleyService.of(lv)
	var sw := ValleySellswords.of(lv)
	var fam := ValleyFamily.of(lv)
	var water := ValleyWater.of(lv)
	var rows: Array = [["the serjeant", sv.post_pos(), func() -> bool: return sv.near_post()],
		["the captain", sw.captain_pos(), func() -> bool: return sw.near_captain()],
		["the boatman's post", water.post_pos, func() -> bool: return String(water.interact_target(slot).get("kind", "")) == "post"],
		["the dice", fam.table_pos, func() -> bool: return String(fam.interact_target(slot).get("kind", "")) == "table"]]
	var tried: Array[String] = []
	var wrong: Array = []
	var by_nearness := 0
	for row: Array in rows:
		var at: Vector3 = row[1]
		var takes: Callable = row[2]
		if not at.is_finite():
			continue
		for k in 8:                                       # the first side from which it answers with nobody about
			var way := Vector3(sin(k * PI / 4.0), 0.0, cos(k * PI / 4.0))
			var from := at + way * 1.2
			_a.pos = at + Vector3(0.0, 0.0, 40.0)
			_b.pos = _a.pos + Vector3(2.0, 0.0, 0.0)
			(ValleyFirstHour.of(lv) as ValleyFirstHour).set(&"_still_s", 5.0)
			_stand(from, -way, 0.0)
			if not bool(takes.call()):
				continue
			_a.pos = from + way * 0.6
			_stand(from, way, 0.0)
			if String(lv.interact_target().get("key", "")) != _a.key:
				continue                                  # nobody can be spoken with on this side
			var theirs: bool = not bool(takes.call())
			_stand(from, -way, 0.0)
			var its := bool(takes.call())
			ValleyKeyGate.planted_nearer = true
			by_nearness += int(not bool(takes.call()))
			ValleyKeyGate.planted_nearer = false
			tried.append(String(row[0]))
			if not theirs or not its:
				wrong.append([row[0], k * 45, "eyes on the neighbour: theirs %s" % theirs, "eyes on it: its %s" % its])
			break
	u.check(tried.size() >= 3 and wrong.is_empty(), "KL6 the key goes with his eyes before %s too" % ", ".join(tried), wrong)
	u.check(by_nearness > 0, "KL6 planted: by nearness the neighbour at his back has it", by_nearness)

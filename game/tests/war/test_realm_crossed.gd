extends "res://tests/roadlife/test_region_ride.gd"
## Cloud CT: a realm as a whole, met on foot (docs/cloud/ct/REALM.md). New Journey, The Shattered Provinces, a world whose near country two
## realms share (asked for, no seed promised); he walks the road to the border post, over it, and back.
##   RC0  New Journey boots with the country open; he begins in his own land and nobody tells him so
##   RC1  the post: the guard hails him, E opens the card, it says by which law, how much and why; he pays by its button, the purse falls by it
##   RC2  over the border one line says whose land it is and who rules, by the Chronicle's own names, once; no deed is written
##   RC3  the next day, back past the bar without a word: written down, owed, a deed in the realm's ledger; round by the fields: nothing
##   RC4  the two realms at war (SETUP): no toll is taken, the guard shuts the bar, and the line over the border says so
##   RC5  the arms: two banners at the post, each land's own turned to the other, and one by each road into a country town; another owner
##        (SETUP), another banner; the hall in Belorgard has its own realm's
##   RC6  asked of the rulers, the people of a country town name the Chronicle's ruler or realm
##   RC7  no SCRIPT ERROR is the runner's gate
## Run: godot --headless --path game --script res://tests/war/test_realm_crossed.gd
##   -- plant=blind | free | deaf | council | blue     each must fail its own rows (RC3 | RC1 | RC2 | RC6 | RC5)

const WW := preload("res://tests/war/war_worlds.gd")
const Knobs := preload("res://core/journey_knobs.gd")
const Measure := preload("res://world/realm/here/measure_borders.gd")
const PRESET := "shattered_provinces"

var h: RealmHere = null
var pl: ValleyPlaces = null
var rc: RealmCollectors = null
var plant := ""


func _world() -> int:
	for sd: int in [3] + range(1, 21):
		var ch := WW.grow(PRESET, sd, "")
		var home := int(Knobs.first_town(ch).get("id", 0))
		WW.open(ch, home)
		var r := Measure.look(ch, RegionDesign.make_plan(sd, ch.call(&"get_settlements"), home, {}, "?", RegionSwitch.NEW_JOURNEYS))
		if int(r["borders"]) > 0 and int(r["war"]) == 0:
			print("  the world: %s, seed %d %s" % [PRESET, sd, str(r["who"])])
			return sd
	return 0


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("plant="):
			plant = a.get_slice("=", 1)
	if plant in ["blind", "free"]:
		BorderDesk.planted = plant
	elif plant == "deaf":
		RealmHere.planted = plant
	elif plant == "council":
		SettlementTalk.planted = plant
	elif plant == "blue":
		RealmArms.planted = plant
	var sd := _world()
	OS.set_environment("REALM_REGION", "1")
	var j := await LJ.begin(self, "realm_crossed", PRESET, sd)
	v = j.get("v")
	var up := bool(j.get("ok", false)) and v.world.region != null and v.world.region.design != null
	if not up:
		_gate("RC0", false, "New Journey boots the valley with the country open", String(j.get("error", "")))
		await _end(j)
		return
	v.enable_autosave = false
	v.world.arrival_timeout_s = 300.0
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0
	for _i in 90:
		await physics_frame
	rl = ValleyLife.of(v).provider("roadlife") as RoadLife
	pl = ValleyLife.of(v).provider("places") as ValleyPlaces
	h = RealmHere.of(v)
	rc = RealmCollectors.of(v.session)
	pl.ensure_plan(v)
	var ch: Object = v.session.chronicle
	var home := int(v.session.active_settlement_id)
	var mine := int(WW.row_of(ch, home)["owner"])
	_gate("RC0", h.started and h.here == mine and h.told.is_empty(), "he begins in his own land, and nobody tells him so", "realm %d, the town's %d, told %s" % [h.here, mine, str(h.told)])
	await _hall(ch, mine)
	var posts := BorderDesk.posts(v)
	if posts.is_empty():
		_gate("RC1", false, "a border post stands on a road", str(h.now(v)["towns"]))
		await _end(j)
		return
	var post: Dictionary = posts[0]
	for q: Dictionary in posts:                       # one he can come to out of his own land
		if mine in [int(q["site"]["realm"]), int(q["site"]["other"])]:
			post = q
			break
	while pl.hour(v) < 9.0 or pl.hour(v) > 11.0 or int(ch.call(&"get_tick")) < 0 or not _second_day():
		ValleyOrientation.pass_minutes(v, 60)
		await process_frame
	var way := _way(post)
	var to := int(BorderDesk.sides(post, _land(way[0]))["to"])
	var from := int(BorderDesk.sides(post, _land(way[0]))["from"])
	# SETUP: the law of the land behind the bar is pinned, that there is a toll to ask in whatever world was found.
	var book := RealmLawBook.of(v.session)
	book.pins[to] = ["tolls", "curfew"]
	book.pins[from] = ["tolls", "forest_law"]
	print("  the post %s at %s of %s; from %s to %s" % [post["id"], str(post["pos"]), str(post["site"]["story"]), _name(from), _name(to)])

	await _put(way, 0)
	await _settle(way[0])
	_gate("RC1", h.here == from, "he comes up the road in the land he sets out from", "%d, %d" % [h.here, from])
	h.told.clear()
	BorderDesk.last = {}
	await _walk(way, 0, _mid(way, post) - 2)
	var at := Vector2((post["pos"] as Vector3).x, (post["pos"] as Vector3).z)
	_gate("RC1", String(BorderDesk.last.get("did", "")) == "hailed", "the guard hails him before the bar", str(BorderDesk.last))
	await _stand(at, at - (post["face"] as Vector2))
	for _i in 60:
		await physics_frame
	var q := rc.toll_quote(0, to)
	var due := int(q["amount"])
	await LJ.press(self, v, &"interact")
	var said := _words()
	_gate("RC1", LJ.card_ids(v).has("border:pay") and LJ.card_ids(v).has("border:talk") and said.contains(String(q["law"])) and said.contains("%d copper" % due) and due > 0, "the card: the law, the sum, the other ways", "%s | %s" % [str(LJ.card_ids(v)), said.left(600)])
	var c0 := int(v.session.surfaces.coin_of(0))
	var paid := LJ.press_card(v, "border:pay")
	for _i in 4:
		await process_frame
	var c1 := int(v.session.surfaces.coin_of(0))
	_gate("RC1", paid and c1 == c0 - due and rc.border_passed(0, post["id"]), "paid by its button, out of the one purse", "%d -> %d, asked %d" % [c0, c1, due])
	LJ.press_card(v, "leave")
	for _i in 4:
		await process_frame
	await _banners(post, ch)

	var fid := rc._faction_key(to)
	var deeds0 := rc.log.filter(func(r: Dictionary) -> bool: return r["kind"] == "border_broken").size()
	BorderDesk.last = {}
	await _walk(way, _mid(way, post) - 2, way.size() - 1)
	await _settle(way[way.size() - 1])
	var row := _realm(to)
	var t0: Dictionary = h.told[0] if not h.told.is_empty() else {}
	_gate("RC2", h.told.size() == 1 and String(t0["text"]).contains(String(row["name"])) and String(t0["text"]).contains(String(row["leader_name"])) and String(t0["text"]).contains("evening bell"),
		"one line: whose land, who rules, the law that is other", str(h.told))
	_gate("RC2", rc.log.filter(func(r: Dictionary) -> bool: return r["kind"] == "border_broken").size() == deeds0, "he had settled: nothing is written down", str(BorderDesk.last))
	var fh := v.get_node_or_null(ValleyFirstHour.NODE_NAME) as ValleyFirstHour
	_gate("RC2", not t0.is_empty() and not fh.queue.any(func(e: Dictionary) -> bool: return e["kind"] == RealmHere.NOTICE), "said when there was room, not left waiting")

	await _day()
	var back := way.duplicate()
	back.reverse()
	h.told.clear()
	BorderDesk.last = {}
	await _walk(back, 0, back.size() - 1)
	var broke: Dictionary = BorderDesk.last
	_gate("RC3", String(broke.get("did", "")) == "broke" and rc.border_owed(0, from) > 0 and String(broke.get("deed", "")) == "Trespass", "back past the bar without a word: written down", "%s; owed %d; %s" % [str(broke), rc.border_owed(0, from), rc._faction_key(from)])
	await _day()
	BorderDesk.last = {}
	await _walk(_wide(way, 45.0), 0, way.size() - 1)
	_gate("RC3", String(BorderDesk.last.get("did", "")) == "unseen" and rc.border_owed(0, to) == 0 and h.here == to, "round by the fields nobody sees him", "%s, in %d" % [str(BorderDesk.last), h.here])

	await _war(ch, way, from, to, post)
	await _towns(ch)
	print("  %s (%s)" % ["the banner that took longest: %.1f ms" % (ValleyLife.of(v).provider("realm_arms") as RealmArms).built_ms, fid])
	await _end(j)


func _war(ch: Object, way: Array, from: int, to: int, post: Dictionary) -> void:
	print("  SETUP: %s declares war on %s: %s" % [_name(to), _name(from), str(ch.call(&"debug_declare_war", to, from))])
	await _day()
	pl._plan_key = ""
	pl.ensure_plan(v)
	h.now(v, true)
	var now := BorderDesk.posts(v).filter(func(r: Dictionary) -> bool: return r["id"] == post["id"])
	if now.is_empty() or not bool(now[0]["site"]["war"]):
		_gate("RC4", false, "the post stands in the war", str(now))
		return
	await _put(way, 0)
	await _settle(way[0])
	await _settle(way[0])
	h.told.clear()
	BorderDesk.last = {}
	var row: Dictionary = now[0]
	await _walk(way, 0, _mid(way, row) - 2)
	var hail: Dictionary = BorderDesk.last
	var at := Vector2((row["pos"] as Vector3).x, (row["pos"] as Vector3).z)
	await _stand(at, at - (row["face"] as Vector2))
	for _i in 60:
		await physics_frame
	await LJ.press(self, v, &"interact")
	var ids := LJ.card_ids(v)
	_gate("RC4", bool(hail.get("war", false)) and ids.has("border:talk") and not ids.has("border:pay") and _words().contains("The bar is down"), "in war no coin opens the bar", "%s | %s | %s" % [str(hail), str(ids), _words().left(400)])
	LJ.press_card(v, "border:talk")
	for _i in 4:
		await process_frame
	var won := bool(BorderDesk.last.get("won", false))
	_gate("RC4", String(BorderDesk.last.get("did", "")) == "talked" and rc.border_passed(0, row["id"]) == won and float(BorderDesk.last["odds"]) < 0.3, "he may still talk, once, and it is hard", str(BorderDesk.last))
	LJ.press_card(v, "leave")
	for _i in 4:
		await process_frame
	await _walk(way, _mid(way, row) - 2, way.size() - 1)
	await _settle(way[way.size() - 1])
	_gate("RC4", (String(BorderDesk.last.get("did", "")) == "broke") != won and h.told.size() == 1 and String(h.told[0]["text"]).contains("at war with"), "past him all the same: written down, and the line says it is war", "%s; %s" % [str(BorderDesk.last), str(h.told)])


## The hall's banner in Belorgard, and the realm's own arms on it.
func _hall(ch: Object, mine: int) -> void:
	var fac := ValleyLife.of(v).provider("factions") as ValleyFactionHall
	var root_n := v.get_node_or_null(ValleyFactionHall.PROPS_NODE)
	var s := root_n.get_child(0) if root_n != null and root_n.get_child_count() > 0 else null
	_gate("RC5", s != null and int(s.get_meta(&"realm", 0)) == mine and String(s.get_meta(&"blazon", "")) == String(RealmArms.arms_of(ch, _realm(mine))["blazon"]), "the realm's hall in the town has the realm's arms", "%s, %s" % [str(s), str(fac._banner_of)])
	await process_frame


func _banners(post: Dictionary, ch: Object) -> void:
	var ra := ValleyLife.of(v).provider("realm_arms") as RealmArms
	for _i in 100:                                   # their cloth is woven on a worker
		ra.stand(v)
		await create_timer(0.2).timeout
		if ra.up.keys().filter(func(id: String) -> bool: return id.begins_with(String(post["id"]))).size() == 2:
			break
	var two: Array = ra.up.keys().filter(func(id: String) -> bool: return id.begins_with(String(post["id"])))
	var ok := two.size() == 2
	var why := str(ra.up.keys())
	for id: String in two:
		var n: Node3D = ra.up[id]["node"]
		var land := int(h.at(v, Vector2(n.global_position.x, n.global_position.z)).get("realm", 0))
		var looks := Vector2(sin(n.global_rotation.y), cos(n.global_rotation.y))
		var there := Vector2(n.global_position.x, n.global_position.z) + looks * 60.0
		var other := int(h.at(v, there).get("realm", 0))
		var own := String(RealmArms.arms_of(ch, _realm(int(ra.up[id]["realm"])))["blazon"])
		why += " | %s in %d looks to %d: %s" % [_name(int(ra.up[id]["realm"])), land, other, n.get_meta(&"blazon")]
		ok = ok and land == int(ra.up[id]["realm"]) and other != land and String(n.get_meta(&"blazon")) == own
		var box := (n as MeshInstance3D).get_aabb()
		ok = ok and box.size.y > 3.0 and box.size.y < 3.6 and absf(box.position.y) < 0.13 and absf(n.global_position.y - v.world.ground_y_at(n.global_position.x, n.global_position.z)) < 0.4
	_gate("RC5", ok and (two.size() == 2 and int(ra.up[two[0]]["realm"]) != int(ra.up[two[1]]["realm"])), "two banners at the post, each land's own, turned to the other", why)
	var by := {}
	for g: Dictionary in ra._gates:
		by[int(g["town"])] = int(by.get(int(g["town"]), 0)) + 1
	var country: Array = (h.now(v)["towns"] as Dictionary).keys().filter(func(sid: int) -> bool: return sid != ValleyPlaces.home_sid(v.session))
	_gate("RC5", country.all(func(sid: int) -> bool: return by.has(sid)), "every country town has one by a road into it", "%s of %s; %s" % [str(by), str(country), str(country.map(func(sid: int) -> String: return "" if by.has(sid) else (preload("res://world/realm/tests/test_realm_arms.gd") as GDScript).call(&"why", (v.world.region as RegionPager).roadside, sid)))])


## SETUP: the town he stands before is another realm's from now on; what stands by its road changes with it.
func _taken(sid: int, ra: RealmArms) -> void:
	var to: int = (h.facts["realms"] as Dictionary).keys().filter(func(r: int) -> bool: return r != int(h.facts["towns"][sid]["owner"]))[0]
	var g: Dictionary = ra._gates.filter(func(r: Dictionary) -> bool: return int(r["town"]) == sid)[0]
	await _stand(g["at"] + g["face"] * 5.0, g["at"])
	for _i in 20:
		ra.stand(v)
		await create_timer(0.2).timeout
	var was := String((ra.up[g["id"]]["node"] as Node).get_meta(&"blazon")) if ra.up.has(g["id"]) else ""
	h.facts["towns"][sid]["owner"] = to
	RealmHere.planted = "stale"                          # the reading as set by hand is kept
	for _i in 20:
		ra.stand(v)
		await create_timer(0.2).timeout
	var isn := String((ra.up[g["id"]]["node"] as Node).get_meta(&"blazon")) if ra.up.has(g["id"]) else ""
	RealmHere.planted = ""
	h.now(v, true)
	_gate("RC5", was != "" and isn != "" and was != isn and isn == String(RealmArms.arms_of(v.session.chronicle, _realm(to))["blazon"]), "SETUP: the town is taken, and another banner stands by its road", "%s -> %s" % [was, isn])


func _towns(ch: Object) -> void:
	var talk := SettlementTalk.of(v)
	for hm: Dictionary in v.world.hamlet_places:
		var sid := int(hm["settlement_id"])
		if sid == ValleyPlaces.home_sid(v.session) or not (h.now(v)["towns"] as Dictionary).has(sid):
			continue
		await _day()
		await _stand(hm["pos"] + Vector2(3.0, 0.0), hm["pos"])
		for _k in 400:
			await physics_frame
			if not talk.crowd().drawn_agents().filter(func(a: SettlementCrowd.Agent) -> bool: return int(a.town.rec.get("settlement_id", 0)) == sid and a.age != "child").is_empty() and int(v.session.active_settlement_id) == sid:
				break
		var row := _realm(int(WW.row_of(ch, sid)["owner"]))
		var named := 0
		var n := 0
		var lines: Array = []
		for a: SettlementCrowd.Agent in talk.crowd().drawn_agents():
			if int(a.town.rec.get("settlement_id", 0)) != sid or a.age == "child" or n >= 6:
				continue
			if talk.talk_to_key(a.key).is_empty():
				continue
			var si: Dictionary = (talk.call(&"_store") as Object).get(&"settlement_info")
			var menu: Array = (talk.last_response.get("menu", []) as Array).map(func(r: Dictionary) -> String: return String(r["id"]))
			if not menu.has("topic:ruler"):
				lines.append("%s is not asked: %s" % [a.name, str(menu)])
				talk.close()
				n += 1
				continue
			var resp: Dictionary = talk.choose("topic:ruler")
			n += 1
			var t := " ".join(PackedStringArray((resp.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l["text"]))))
			lines.append(a.name + ": " + t)
			named += int(t.contains(String(row["name"])) or t.contains(String(row["leader_name"])) or t.contains(String(row["leader_name"]).get_slice(" ", 0)))
			if String(si["ruler"]) != String(row["leader_name"]) or String(si["faction"]) != String(row["name"]):
				named = -99
			talk.close()
		_gate("RC6", n > 0 and named >= 1, "%s: of %d people asked of the rulers %d name the Chronicle's" % [v.session.settlement_name(sid), n, named], "%s of %s | %s" % [row["leader_name"], row["name"], " | ".join(PackedStringArray(lines)).left(900)])
		await _taken(sid, ValleyLife.of(v).provider("realm_arms") as RealmArms)
		break


# ------------------------------------------------------------------ his feet

func _second_day() -> bool:
	return (v.get_node(ValleyFirstHour.NODE_NAME) as ValleyFirstHour).first_morning()


func _name(rid: int) -> String:
	return String(_realm(rid).get("name", "nobody"))


func _realm(rid: int) -> Dictionary:
	for r: Dictionary in v.session.chronicle.call(&"get_realms"):
		if int(r["id"]) == rid:
			return r
	return {}


func _land(p: Vector2) -> int:
	return int(h.at(v, p).get("realm", 0))


## The road past the post, a point every two metres, from 190 m before it to 190 m behind (or its ends), out of his own land where it can be.
func _way(post: Dictionary) -> Array:
	var r: Dictionary = rl.roads(v)[post["road"]]
	var at := Vector2((post["pos"] as Vector3).x, (post["pos"] as Vector3).z)
	var best := 0.0
	var bd := INF
	var s := 0.0
	while s <= float(r["len"]):
		var q: Vector2 = WarPlaces._point(r, s)[0]
		if q.distance_to(at) < bd:
			bd = q.distance_to(at)
			best = s
		s += 2.0
	var out: Array = []
	s = maxf(0.0, best - 190.0)
	while s <= minf(float(r["len"]), best + 190.0):
		out.append(WarPlaces._point(r, s)[0])
		s += 2.0
	if _land(out[0]) == _land(out[out.size() - 1]):
		print("  the road's two ends lie in one land: %s" % post["road"])
	return out


func _mid(way: Array, post: Dictionary) -> int:
	var at := Vector2((post["pos"] as Vector3).x, (post["pos"] as Vector3).z)
	var best := 0
	for i in way.size():
		if (way[i] as Vector2).distance_to(at) < (way[best] as Vector2).distance_to(at):
			best = i
	return best


## The same way, bowed out to the side by `off` metres in its middle.
func _wide(way: Array, off: float) -> Array:
	var out: Array = []
	for i in way.size():
		var d := ((way[mini(i + 1, way.size() - 1)] as Vector2) - (way[maxi(i - 1, 0)] as Vector2)).normalized()
		out.append((way[i] as Vector2) + Vector2(-d.y, d.x) * off * minf(1.0, 3.0 * minf(float(i), float(way.size() - 1 - i)) / float(way.size())))
	return out


func _put(way: Array, i: int) -> void:
	await _stand(way[i], way[mini(i + 1, way.size() - 1)])


func _walk(way: Array, a: int, b: int) -> void:
	for i in range(a, b + 1):
		await _put(way, i)
		h.look(v)


## He goes on his way for up to an hour: what is to be said waits for room among the notices.
func _settle(_p: Vector2) -> void:
	for _i in 40:
		await physics_frame
		h.look(v)
	var fh := v.get_node_or_null(ValleyFirstHour.NODE_NAME) as ValleyFirstHour
	for k in 12:
		if int(h.state.get("tell", -1)) < 0 or not h.told.is_empty():
			break
		print("  waits %d min: shown %s, ambient %s, arriving %s (%d since)" % [k * 5, str(fh.shown.map(func(m: int) -> int: return fh.now_min() - m)), str(fh.ambient_log.map(func(m: int) -> int: return fh.now_min() - m)), str(fh.arriving()), fh.shown_since_arrival])
		ValleyOrientation.pass_minutes(v, 5)
		for _i in 10:
			await physics_frame
			h.look(v)


func _day() -> void:
	ValleyOrientation.pass_minutes(v, 1440)
	for _i in 6:
		await physics_frame
	pl.ensure_plan(v)


func _words() -> String:
	return _all_words(v.hud_orchestrator.interaction_card)


static func _all_words(n: Node) -> String:
	if n is CanvasItem and not (n as CanvasItem).visible:
		return ""
	var out := ""
	if n is Label or n is Button:
		out = String(n.get(&"text")) + " / "
	elif n is RichTextLabel:
		out = (n as RichTextLabel).get_parsed_text() + " / "
	for c: Node in n.get_children():
		out += _all_words(c)
	return out

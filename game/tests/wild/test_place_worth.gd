extends "res://tests/wild/test_place_bodies_stand.gd"
## Cloud Y (docs/cloud/y/WORTH.md): is each kind of place worth the way there, for somebody who comes by without a quest. In the living
## country from New Journey; a kind this country has not laid is worn by one of its other places, and that is written. He is set down 30 m
## off, and in the next town beside its people; the days are passed by code; the walking, E, the card's buttons, F5 and F9 are his own.
##   WO1  what draws him in from the road: a trodden way, a smoke, crows, or its own height over the land, by the land's own heights
##        (woods and houses are not counted: said in the table)
##   WO2  what he can do there with his hands: every row of its card pressed, by day and after dark
##   WO3  what he carries away: goods, coin, health, a blessing, places on his map
##   WO4  what is different after a week: its card says what became of it, and says the same after F5 and F9
##   WO5  the next town speaks of it the day after
##   WO6  planted: before he did anything there its card says nothing of him, and with nothing done the town has nothing to say
##   WO7  no SCRIPT ERROR
##   WO8  in another town the valley's town and its places stay where they are (the session's active town is by then another: the fault of
##        25 December, when the town he visited was taken for the one at the middle of the land)
##   WO9  the one thing that lies there and nowhere else comes into his pack once; after the load the place still knows that it is gone
## Each kind ends in a line "ROW|kind|draws|hands|carries|week|heard": the table is made of these.
## Env: Y_DENS=<kind,kind> asks the dens instead (wolf_den, monster_lair, bone_pit, termite_cathedral): the watching from cover, the driving off by its
## card; the town and the week after. That a den is cleared by the sword is test_wild_country_nests' and the living den's.
## Env: Y_PRIDES=1 asks the places a town's pride came from (TownPrides, lane CT) for their line.
## Env: Y_MOUTHS=1 goes down the first dungeon of this country and comes up again: the town the day after, the words at the mouth a week
## later, before and after a load (what the fifteen mouths give is lane DB's table, docs/cloud/db/WORTH_MOUTHS.md). In by E, out by code.
## Env: Y_LANDS=<land,land> picks these lands in the wizard, for a den that lives in few.
## Env: Y_COUNTRY_SEED (5), Y_BODIES=<kind,kind> (default: the hermit; the table was made with all of them, five at a time)
## Run: godot --headless --path game --script res://tests/wild/test_place_worth.gd   (some minutes)

const WORDS: Array[String] = ["leave", "news", "talk", "gossip", "look", "read", "names", "ask"]      # asked and told, nothing done by hand
const DrawsTool := preload("res://world/wild/places/tools/place_draws.gd")

var land: WildCountry.RegionTerrain = null
var road_pts: PackedVector2Array = []


func _run() -> void:
	var p := QP.new(self, "y_worth")
	var wall := Time.get_ticks_msec()
	var seed_s := OS.get_environment("Y_COUNTRY_SEED")
	var lands := OS.get_environment("Y_LANDS").split(",", false)
	var more := {} if OS.get_environment("Y_DENS") != "" else {"monsters.pressure": "none"}
	if not lands.is_empty():
		more.merge({"biomes.enabled": Array(lands) + ["temperate_meadow", "mixed_forest"], "biomes.target_count": lands.size() + 2, "biomes.overlay_rate": 4.0})
	var booted: bool = await p.boot(true, "old_empire", int(seed_s) if seed_s.is_valid_int() else 5, more)
	var v: LivingValley = p.v if booted else null
	if v == null or v.world == null or v.world.region == null:
		_gate("WO0", false, "New Journey boots with the country on")
		_told(p)
		return
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	land = WildCountry.RegionTerrain.new(v.world.region.get(&"design"), v.world.get(&"hamlet_places") if v.world.get(&"hamlet_places") is Array else [])
	road_pts = DrawsTool.road_points(land)
	var only := OS.get_environment("Y_BODIES").split(",", false)
	var kinds: Array = Array(only) if not only.is_empty() else ["hermit_cottage"]
	var mouths := kinds.filter(func(k0: String) -> bool: return not PoiBody.has_body(k0))
	kinds = kinds.filter(func(k0: String) -> bool: return PoiBody.has_body(k0))
	if not mouths.is_empty():
		print("  these are the mouths of dungeons, never a place with a card: ", mouths)
	var free: Array = pl.country_list.filter(func(r: Dictionary) -> bool: return not String(r["poi"]).contains(":") and String(r["poi"]) not in kinds)
	var wear := {}
	var todo: Array = []
	for k: String in kinds:
		var own: Array = pl.country_list.filter(func(r: Dictionary) -> bool: return String(r["poi"]) == k)
		if own.is_empty() and not free.is_empty():
			var r: Dictionary = free.pop_front()
			print("  %s: none in this country; the place of the %s wears it" % [k, r["poi"]])
			wear[String(r["id"])] = k
			own = [r]
		if not own.is_empty():
			todo.append([k, String(own[0]["id"])])
	_dress(pl, v, wear)
	_gate("WO0", todo.size() == kinds.size(), "every kind asked for has a place in this country", "%d of %d" % [todo.size(), kinds.size()])
	if OS.get_environment("Y_DENS") != "":
		await _dens(p)
		todo.clear()
	if OS.get_environment("Y_PRIDES") != "":
		await _prides(p)
		todo.clear()
	if OS.get_environment("Y_MOUTHS") != "":
		await _mouth_told(p)
		todo.clear()
	for t: Array in todo:
		await _worth(p, String(t[0]), String(t[1]), wear)
	_gate("WO7", p.trap.count == 0, "no SCRIPT ERROR", "%d %s" % [p.trap.count, str(p.trap.lines.slice(0, 4))])
	print("  wall %.0f s" % ((Time.get_ticks_msec() - wall) / 1000.0))
	_told(p)


func _told(p: Variant) -> void:
	print("test_place_worth: %d/%d passed" % [checks - fails, checks])
	if p != null and p.v != null:
		await p.finish()
	quit(1 if fails > 0 else 0)


func _has(p: Variant, pl: ValleyPlaces) -> Dictionary:
	var v: LivingValley = p.v
	var slot_n := int(v.local_slot)
	var slot: Dictionary = pl.store(v).slot(slot_n)
	var items: Dictionary = p.items()
	var led: ItemLedger = v.session.m9_world.item_ledger                       # the pack's goods are kept beside its things
	for c: Variant in (led.slot_state(slot_n).get("commodities", {}) as Dictionary).values():
		if c is Dictionary:
			var nm := pl.wp.item_name(String((c as Dictionary).get("id", "")))
			items[nm] = int(items.get(nm, 0)) + int((c as Dictionary).get("count", 0))
	return {"items": items, "purse": p.purse(), "hp": v.player_actor.vitals.hp / v.player_actor.vitals.max_hp, "boons": (slot["boons"] as Dictionary).duplicate(), "map": (slot["discovered"] as Dictionary).size()}


func _gained(a: Dictionary, b: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k: String in b["items"]:
		var n := int(b["items"][k]) - int((a["items"] as Dictionary).get(k, 0))
		if n > 0:
			out.append("%s%s" % [k, " x%d" % n if n > 1 else ""])
	if int(b["purse"]) > int(a["purse"]):
		out.append("%d copper" % (int(b["purse"]) - int(a["purse"])))
	if float(b["hp"]) > float(a["hp"]) + 0.02:
		out.append("health")
	for k: String in b["boons"]:
		if (a["boons"] as Dictionary).get(k) != b["boons"][k]:
			out.append("blessing " + k)
	if int(b["map"]) > int(a["map"]):
		out.append("%d places on his map" % (int(b["map"]) - int(a["map"])))
	return out


## Days passed by code, to nine in the morning.
func _days(p: Variant, n: int) -> void:
	var v: LivingValley = p.v
	var now := int(ValleyPlaces._tick(v))
	var to_go := (floori(now / 1440.0) + n) * 1440 + 9 * 60 - now
	v.session.chronicle.call(&"run_to_tick", int(v.session.chronicle.call(&"now_tick")) + to_go if v.session.chronicle.has_method(&"now_tick") else p.chron() + to_go)
	ValleyOrientation._set_sky(v, int(ValleyPlaces._tick(v)))      # the sky with it: after a deed by night it stayed at night, and the town in its beds
	await p.frames(60)


## The place's card, opened by E at its spot: its words, "" when it did not open.
func _card_at(p: Variant, id: String, wear: Dictionary) -> String:
	var v: LivingValley = p.v
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	if wear.has(id) and String(pl.plan_row(id).get("poi", "")) != String(wear[id]):
		_dress(pl, v, wear)
	var at: Vector3 = pl.plan_row(id)["pos"]
	var q := v.player_actor.global_position
	if Vector2(q.x - at.x, q.z - at.z).length() > 45.0:
		var yaw := float(pl.moments.row_of(id)["lie"]["yaw"])
		for more in 6:
			if await _stand_near(p, at, yaw, 30.0):
				break
	if not pl.moments.built.has(id):                     # (the valley's own shrine and ring are no bodies)
		await _up(p, pl, id)
	var row_e := pl.wp.places[String(pl.plan_row(id)["poi"])] as Dictionary
	var title := String(row_e["title"]).trim_prefix("the ")
	var bare := String(row_e.get("template", "")) == "nest"      # a den's kind lent to a place: that card has no rows (a real den has its own card, test_place_moments_dens.gd)
	for _i in 4:
		await _come(p, at)
		await p.key("E")
		await p.frames(6)
		var text := _card_words(v)
		if ("leave" in p.card_ids() or bare and p.card_ids().is_empty()) and text.containsn(title):
			return text
		print("    not its card: '%s', prompt '%s'" % [text.left(160).replace("\n", " "), p.hud_prompt()])      # somebody met him there first
		if "leave" in p.card_ids():
			await p.press_card("leave")
		await p.close_all()
	if pl.moments.built.has(id):                         # the shrine at home is the faith's house too, and its key opens that: what the place's card would say is asked of it
		print("    the key there is another card's; the place's own, read and not opened: %s" % id)
		var spec := pl._place_spec(v, id, {})
		return "%s %s" % [spec["title"], spec["body"]]
	return ""


func _worth(p: Variant, kind: String, id: String, wear: Dictionary) -> void:
	var v: LivingValley = p.v
	var slot := int(v.local_slot)
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	if ValleyPlaces.hour(v) < 8.0 or ValleyPlaces.hour(v) > 14.0:
		await _days(p, 1)
	var draws: Array[String] = DrawsTool.draws(land, road_pts, id, kind, pl.plan_row(id)["pos"])
	_gate("WO1 " + kind, not draws.is_empty(), "something draws him in from the road", ", ".join(draws))

	var became: Array[String] = []
	var spoken: Array[String] = []
	for act: String in _acts_of(pl, kind):
		var w := PlaceWord.row(pl.wp, kind, act)
		if not w.is_empty():
			became.append(PlaceWord.fill(w["again"], pl.wp, kind, id))
			spoken.append(PlaceWord.fill(w["heard"], pl.wp, kind, id))
	var first := await _card_at(p, id, wear)
	pl = ValleyLife.of(v).provider("places") as ValleyPlaces
	var town := _next_town(pl, v, pl.plan_row(id)["pos"])
	var used: Dictionary = pl.store(v).slot(slot)["used"]
	for k: Variant in used.keys():                              # what he did at the kind before this one is told: not this one's
		if String(k).begins_with("did|") or String(k).begins_with("told"):
			used.erase(k)
	var clean := first != "" and not became.any(func(t: String) -> bool: return first.contains(t))
	clean = clean and PlaceWord.heard(used, pl.wp, pl.plan_list, pl._news_towns(v), int(town["sid"]), ValleyPlaces.today(v) + 1).is_empty()
	_gate("WO6 " + kind, clean, "planted: before he did anything there nothing is said of him", first.left(80).replace("\n", " "))
	var look0 := String(pl.bodies.made_of(id).get("vdigest", ""))
	var hands: Array[String] = []
	var asks: Array[String] = []
	var carries: Array[String] = []
	var late: Array[String] = []
	var knows := ""
	for round in 2:
		if round == 1:
			if late.is_empty():
				break
			await _clock(p, 19 if String(pl.wp.places[kind].get("hours", "")) == "dusk" else 22)
		var rows: Array = Array(p.card_ids()) if round == 0 else late.duplicate()
		for act: String in rows:
			if act == "leave" or act.begins_with("vigil") or v.session == null:
				continue
			if round == 1 or not act in p.card_ids():
				if await _card_at(p, id, wear) == "" or not act in p.card_ids():
					continue
			var need: int = 60 - p.purse()
			if need > 0:
				pl._pay(v, need)                                # what an act costs is given him beforehand, by code
			var body := v.player_actor.vitals
			body.hp = body.max_hp * 0.6
			pl.last_outcome = {}
			var s0 := _has(p, pl)
			await p.press_card(act)
			await p.frames(8)
			var out := pl.last_outcome
			var ok := bool(out.get("ok", not out.is_empty()))
			var got := _gained(s0, _has(p, pl))
			body.hp = body.max_hp
			await p.close_all()
			if not ok:
				if round == 0:
					late.append(act)
				else:
					print("    %s: %s" % [act, String(out.get("text", "nothing came of it")).left(120)])
				continue
			(asks if act in WORDS else hands).append(act)
			if act in WORDS and knows == "":
				knows = String(out.get("text", "")).replace(String(pl.wp.places[kind].get("line", "")), "").strip_edges().replace("\n", " ").replace("|", "/")
			for g in got:
				if not g in carries:
					carries.append(g)
			print("    %s: %s | %s" % [act, ", ".join(got), String(out.get("text", "")).left(110).replace("\n", " ")])
	await p.close_all()
	print("  kept: ", used.keys().filter(func(k: Variant) -> bool: return String(k).begins_with("did|")))
	_gate("WO2 " + kind, not hands.is_empty(), "there is something for his hands", "%s; asked: %s" % [", ".join(hands), ", ".join(asks)])
	_gate("WO3 " + kind, not carries.is_empty(), "he does not go away with nothing", ", ".join(carries))
	var lone := _lone(pl, kind)                                # [the act, the thing]
	var got_it := lone.size() == 2 and carries.has(pl.wp.item_name(lone[1])) and int((_has(p, pl)["items"] as Dictionary).get(pl.wp.item_name(lone[1]), 0)) == 1
	var look1 := String(pl.bodies.made_of(id).get("vdigest", ""))

	await _days(p, 1)
	var towns0 := str(pl._news_towns(v))
	var lay0 := str(pl.layout(v.world.landscape, v.session))
	var said := await _town_talk(p, pl, town, spoken)
	if int(town["sid"]) != ValleyPlaces.home_sid(v.session):
		var there := int(v.session.active_settlement_id)
		_gate("WO8 " + kind, there == int(town["sid"]) and str(pl._news_towns(v)) == towns0 and str(pl.layout(v.world.landscape, v.session)) == lay0,
			"in the next town, the valley's own town and places are still where they were", "he is in %d, the valley's own is %d" % [there, ValleyPlaces.home_sid(v.session)])
	_gate("WO5 " + kind, said != "", "the next town speaks of it", "%s, %d m off: %s" % [town.get("name", "?"), roundi(float(town["m"])), said])

	await _days(p, 6)
	print("  done on day %s, now %d" % [str(used.values().slice(0, 3)), ValleyPlaces.today(v)])
	var again := ""
	var text := await _card_at(p, id, wear)
	await p.close_all()
	for t in became:
		if text.contains(t):
			again = t
	pl = ValleyLife.of(v).provider("places") as ValleyPlaces
	var look2 := String(pl.bodies.made_of(id).get("vdigest", ""))
	await p.key("F5")
	await p.frames(10)
	(pl.store(v).slot(slot)["used"] as Dictionary).clear()
	await p.key("F9")
	await p.frames(60)
	var after := await _card_at(p, id, wear)
	await p.close_all()
	pl = ValleyLife.of(v).provider("places") as ValleyPlaces
	var gone := lone.size() == 2 and pl.store(v).place(id).has(WildPlaces.FIRST + lone[0])
	_gate("WO9 " + kind, got_it and gone, "one thing lies there that is its own, found once, and gone after a load as well", "%s: in the pack %s, gone after the load %s" % [str(lone), got_it, gone])
	_gate("WO4 " + kind, again != "" and after.contains(again), "after a week it shows what became of it, and after a load the same", ("" if after.contains(again) else "AFTER THE LOAD ITS CARD: " + after.left(300).replace("\n", " ") + " || ") + "%s | to look at: %s after the act, %s a week later" % [again if again != "" else "its card: " + text.left(300).replace("\n", " ") + " | after the load: " + after.left(300).replace("\n", " "), "changed" if look1 != look0 else "the same", "changed" if look2 != look0 else "as at first"])
	print("ROW|%s|%s|%s|%s|%s|%s" % [kind, ", ".join(draws), ", ".join(hands) + ("; asks: " + ", ".join(asks) if not asks.is_empty() else ""), ", ".join(carries) + ("; he is told: " + knows.left(110) if knows != "" else ""),
		again + (" (and looks other than at first)" if look2 != look0 else ""), said])


## The act of a kind that finds its own thing, and the thing: [act, item], [] for none.
static func _lone(pl: ValleyPlaces, kind: String) -> PackedStringArray:
	for c: Dictionary in pl.wp.choices_of(kind, ["day"] as Array[String]):
		var first: Dictionary = (c.get("effect", {}) as Dictionary).get("first", {})
		if not first.is_empty():
			return [String(c["id"]), String(first["item"])]
	return []


## The dens, one of each kind this world has: their card has rows of its own.
func _dens(p: Variant) -> void:
	var v: LivingValley = p.v
	var slot := int(v.local_slot)
	var seen := {}
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	for r: Dictionary in pl.told_rows():
		if (pl.wp.places.get(String(r["poi"]), {}) as Dictionary).get("template", "") == "nest" and not seen.has(String(r["poi"])):
			seen[String(r["poi"])] = r
	for k: String in OS.get_environment("Y_DENS").split(","):
		if not seen.has(k) and _den_lent(pl, v, k):
			print("  %s: none in this country; one of its hunting grounds is it for this run" % k)
			for r: Dictionary in pl.told_rows():
				if String(r["poi"]) == k:
					seen[k] = r
	_gate("WO0 dens", not seen.is_empty(), "this world has dens", str(seen.keys()))
	var want := OS.get_environment("Y_DENS")
	for kind: String in seen:
		if not kind in want.split(","):
			continue
		var id := String(seen[kind]["id"])
		var at: Vector3 = seen[kind]["pos"]
		if ValleyPlaces.hour(v) < 8.0 or ValleyPlaces.hour(v) > 14.0:
			await _days(p, 1)
		var draws: Array[String] = DrawsTool.draws(land, road_pts, id, kind, at)
		_gate("WO1 " + kind, not draws.is_empty(), "something draws him in from the road", ", ".join(draws))
		var used: Dictionary = pl.store(v).slot(slot)["used"]
		var first := await _den_card(p, id, at)
		var again_w := String(PlaceWord.row(pl.wp, kind, "drive")["again"])
		_gate("WO6 " + kind, first != "" and not first.contains(again_w), "planted: before he did anything there nothing is said of him", first.left(90).replace("\n", " "))
		var s0 := _has(p, pl)
		var hands: Array[String] = []
		var carries: Array[String] = []
		var words := ""
		for act: String in ["scout", "drive"]:
			if not act in p.card_ids() and await _den_card(p, id, at) == "":
				continue
			await p.press_card(act)
			await p.frames(8)
			words = String(pl.last_outcome.get("text", ""))
			print("    %s: %s" % [act, words.left(200).replace("\n", " ")])
			if act == "scout" or used.has("did|%s|%s" % [id, act]):
				hands.append(act)
			await p.close_all()
		carries = _gained(s0, _has(p, pl))
		_gate("WO2 " + kind, not hands.is_empty(), "there is something for his hands", ", ".join(hands))
		_gate("WO3 " + kind, not carries.is_empty(), "he does not go away with nothing", ", ".join(carries))
		var act2 := "drive"
		if not "drive" in hands:                       # too many to be driven: emptied by code, as the sword does it
			pl.clear_nest(v, id)
			act2 = "clear"
		var w := PlaceWord.row(pl.wp, kind, act2)
		await _days(p, 1)
		var town := _next_town(pl, v, at)
		var said := await _town_talk(p, pl, town, [String(w["heard"])] as Array[String])
		_gate("WO5 " + kind, said != "", "the next town speaks of it", "%s, %d m off: %s" % [town.get("name", "?"), roundi(float(town["m"])), said])
		await _days(p, 6)
		var text := await _den_card(p, id, at)
		await p.close_all()
		await p.key("F5")
		await p.frames(10)
		used.clear()
		await p.key("F9")
		await p.frames(60)
		pl = ValleyLife.of(v).provider("places") as ValleyPlaces
		var after := await _den_card(p, id, at)
		await p.close_all()
		_gate("WO4 " + kind, text.contains(String(w["again"])) and after.contains(String(w["again"])), "after a week it shows what became of it, and after a load the same", text.left(300).replace("\n", " "))
		print("ROW|%s|%s|%s|%s|%s|%s" % [kind, ", ".join(draws), ", ".join(hands) + ("" if act2 == "drive" else "; cleared by the sword"), ", ".join(carries), String(w["again"]), said])


## The whole of the open card's title and body (QP.card_text cuts it).
static func _card_words(v: LivingValley) -> String:
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if card == null or not bool(card.call(&"is_open")):
		return ""
	var spec: Dictionary = card.get(&"_spec")
	return "%s | %s" % [spec.get("title", ""), spec.get("body", "")]


## WO9: the place a town's pride came from says so on its card, and no other place of its kind does (planted: the same line asked elsewhere).
func _prides(p: Variant) -> void:
	var v: LivingValley = p.v
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	var lines := {}
	for r: Dictionary in pl.country_list:
		var t := TownPrides.told_at(v, String(r["id"]))
		if t != "":
			lines[String(r["id"])] = t
	_gate("WO9 0", not lines.is_empty() and lines.size() < pl.country_list.size() / 3, "some place here is where a town's pride came from, most are not", "%d of %d" % [lines.size(), pl.country_list.size()])
	for id: String in lines:
		var text := await _card_at(p, id, {})
		await p.close_all()
		_gate("WO9 " + String(pl.plan_row(id)["poi"]), text.contains(String(lines[id])), "its card says what is missing here", text.replace("\n", " ").left(400))
	for r: Dictionary in pl.country_list:
		if not lines.has(String(r["id"])) and PoiBody.has_body(String(r["poi"])):
			var text := await _card_at(p, String(r["id"]), {})
			await p.close_all()
			_gate("WO9p", text != "" and not lines.values().any(func(t: String) -> bool: return text.contains(t)), "planted: another place says nothing of the kind", String(r["poi"]))
			break


func _mouth_told(p: Variant) -> void:
	var v: LivingValley = p.v
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	var e := {}
	for r: Dictionary in SettlementEntrances.entrances_of(v):
		if e.is_empty() and not PlaceWord.row(pl.wp, String(r["poi"]), "down").is_empty():
			e = r
	_gate("WO0 mouth", not e.is_empty(), "this country has a dungeon's mouth", str(e.get("poi", "")))
	if e.is_empty():
		return
	var kind := String(e["poi"])
	var w := PlaceWord.row(pl.wp, kind, "down")
	var mouth_slot := int(e["slot"])
	_gate("WO6 " + kind, PlaceWord.mouth_again(v, mouth_slot) == "", "planted: before he was down there nothing is said of him")
	var into := await _go_down(p, e)
	var first := SettlementEntrances.enter_line(v, "")
	if into:
		v.action_toggle_dungeon()
	await p.frames(60)
	_gate("WO2 " + kind, into and not v._in_dungeon and first != "" and not first.contains(String(w["again"])), "he goes down by E and comes up again", first)
	await _days(p, 1)
	var town := _next_town(pl, v, Vector3((e["mouth"] as Vector2).x, 0, (e["mouth"] as Vector2).y))
	var said := await _town_talk(p, pl, town, [String(w["heard"])] as Array[String])
	_gate("WO5 " + kind, said != "", "the next town speaks of it", "%s, %d m off: %s" % [town.get("name", "?"), roundi(float(town["m"])), said])
	await _days(p, 6)
	await p.key("F5")
	await p.frames(10)
	(pl.store(v).slot(int(v.local_slot))["used"] as Dictionary).clear()
	await p.key("F9")
	await p.frames(120)
	into = await _go_down(p, e)
	var again := SettlementEntrances.enter_line(v, "")
	_gate("WO4 " + kind, into and again.contains(String(w["again"])), "after a week and a load he is told what shows of his last time", again)


## Set down before the mouth and in by E.
func _go_down(p: Variant, e: Dictionary) -> bool:
	var v: LivingValley = p.v
	var m: Vector2 = e["mouth"]
	var at := Vector3(m.x, float(e["y"]), m.y)
	for _i in 5:
		LJ.stand(v, at)
		await p.frames(20)
		await ground_ready(p, at, at)
		await p.frames(20)
		await p.key("E")
		await p.frames(90)
		if v._in_dungeon:
			return true
		print("    not down: '%s', card '%s', %s" % [p.hud_prompt(), _card_words(v).left(120), v.player_actor.global_position])
		var ids: PackedStringArray = p.card_ids()
		for id: String in ids:
			if id.contains("enter") or id.contains("down") or id.contains("in"):
				await p.press_card(id)
				await p.frames(90)
				break
		if v._in_dungeon:
			return true
		await p.close_all()
	return false


## A den that lives in lands this country has not got takes the place of one of the country's own grounds.
func _den_lent(pl: ValleyPlaces, v: LivingValley, kind: String) -> bool:
	for k: Dictionary in pl.wcn.kinds:
		if String((k["rec"] as Dictionary).get("poi", "")) != kind:
			continue
		for i in pl.country_nests.size():
			var r: Dictionary = pl.country_nests[i]
			if String((r["rec"] as Dictionary).get("poi", "")) == "" and String(r["id"]) != "":
				var rec: Dictionary = (k["rec"] as Dictionary).duplicate(true)
				rec["id"] = "country_" + String(k["id"])
				rec["source"] = "country"
				rec["kind"] = "nest"
				var row := r.duplicate(true)
				row.merge({"id": rec["id"], "kind": "nest", "kind_id": k["id"], "rec": rec}, true)
				row.erase("lay")
				var rows: Array = pl.country_nests.duplicate()
				rows[i] = row
				pl.country_nests = rows
				pl.wn.set_country(rows)
				pl.nest_list = pl.nest_list.filter(func(n: Dictionary) -> bool: return String(n["id"]) != String(r["id"])) + [{"id": rec["id"], "kind": "nest", "pos": row["pos"]}]
				pl._stand_bodies(v, v.world)
				return true
	return false


func _den_card(p: Variant, id: String, at: Vector3) -> String:
	var v: LivingValley = p.v
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	for k: String in OS.get_environment("Y_DENS").split(","):
		if pl.wn.rec(id).is_empty():
			_den_lent(pl, v, k)                                            # a load has laid the country's own again
	v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
	var q := v.player_actor.global_position
	if Vector2(q.x - at.x, q.z - at.z).length() > 45.0:
		for more in 6:
			if await _stand_near(p, at, 0.0, 24.0):
				break
	for _i in 6:
		await _come(p, at)
		await p.key("E")
		await p.frames(6)
		if "scout" in p.card_ids():
			return _card_words(v)
		print("    try %d: '%s', %.1f m off, a fight %s, health %.0f, card '%s'" % [_i, p.hud_prompt(), Vector2(v.player_actor.global_position.x - at.x, v.player_actor.global_position.z - at.z).length(), ValleyKeyGate.fight_on(v), v.player_actor.vitals.hp, _card_words(v).left(60)])
		await p.close_all()
		await _stand_near(p, at, _i * 1.1, 45.0)                      # its beasts are at him, and nobody creeps up in a fight: off again, till they have done
		v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
		await p.idle(8.0)
	print("    no card at %s: '%s', %.1f m off" % [id, p.hud_prompt(), v.player_actor.global_position.distance_to(at)])
	return ""


func _acts_of(pl: ValleyPlaces, kind: String) -> Array:
	var out := {}
	for st: Array in [["day"], ["night"], ["day", "occupied"], ["night", "occupied"], ["day", "fresh"]]:
		for c: Dictionary in pl.wp.choices_of(kind, Array(st, TYPE_STRING, &"", null)):
			out[String(c["id"])] = true
	return out.keys()


func _next_town(pl: ValleyPlaces, v: LivingValley, at: Vector3) -> Dictionary:
	var best := {"m": INF}
	for t: Dictionary in pl._news_towns(v):
		var m := (t["pos"] as Vector2).distance_to(Vector2(at.x, at.z))
		if m < float(best["m"]):
			best = t.merged({"m": m})
	return best


## Set down in the town beside its people, one after another until one of them speaks of it (six at the most): what they said of it.
func _town_talk(p: Variant, pl: ValleyPlaces, town: Dictionary, words: Array[String]) -> String:
	var v: LivingValley = p.v
	var home := int(town["sid"]) == ValleyPlaces.home_sid(v.session)
	var c: Vector2 = town["pos"]
	LJ.stand(v, Vector3(c.x, v.world.ground_y_at(c.x, c.y), c.y))
	for _w in 60:                                                # the land under him may still be being laid: till then E is nobody's
		await p.frames(20)
		if not v.world.is_held(v.player_actor):
			break
	for _w in 120:                                               # nor has the town its people at once; none after this long is a red of its own
		if home or not SettlementTalk.crowd_of(v).drawn_agents().is_empty():
			break
		await p.frames(30)
	var asked := {}
	var heard: Array[String] = []
	for _try in 40:
		await p.frames(30)
		if asked.size() >= 6:
			break
		var who := ""
		var at := Vector3.ZERO
		if home:
			for a: ValleyResidents.Agent in v.ai_director.residents.agents:
				if a.phase == ValleyResidents.PH_AT and a.activity != "stall_front" and a.age != "child" and not asked.has(a.key):
					who = a.key
					at = a.pos
					break
		else:
			var best := INF
			for a: SettlementCrowd.Agent in SettlementTalk.crowd_of(v).drawn_agents():
				var m := a.pos.distance_to(v.player_actor.global_position)
				if m < best and not asked.has(a.key):
					best = m
					who = a.key
					at = a.pos
		if who == "":
			continue
		asked[who] = true
		LJ.stand(v, at + Vector3(1.1, 0.0, 0.0), at)
		await p.frames(3)
		p.look_at(at)
		await p.frames(3)
		await p.key("E")
		await p.frames(6)
		var resp: Dictionary = {}
		if home and ValleyTalk.of(v).is_open():
			resp = ValleyTalk.of(v).last_response
		elif not home and SettlementTalk.of(v).is_open():
			resp = SettlementTalk.of(v).last_response
		for l: Dictionary in resp.get("lines", []):
			heard.append(String(l["text"]))
			if String(l["text"]) in words:
				await p.close_all()
				return "%s (person %d he spoke to)" % [String(l["text"]), asked.size()]
		await p.close_all()
	print("    in %s %d people, home %s: %s" % [town.get("name", "?"), asked.size(), home, " / ".join(heard).left(400)])
	return ""

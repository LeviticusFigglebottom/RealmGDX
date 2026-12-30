extends SceneTree
## Cloud CT (the lead, 30 December, 16:30 UTC): where no capital lies in reach the country has a governor's court, and it is never taken for the ruler's.
## New Journey by the menu's buttons in the country of number 5 (it asks for it itself); then by keys:
##   GV0  a place is ruled by a governor, the Chronicle's own of that province; its realm's capital is another place and stands nowhere in this country
##   GV1  on its ground he is told whose court it is; the journal and the map call it by the same name
##   GV2  in the hall hang the picture of the ruler of now and the realm's arms, on the wall that faces the door; the governor hears people before it
##   GV3  the key: the governor asks him, he answers; the ruler's name is not on the card
##   GV4  the court's page: the same name, who governs, in whose name, which capital; what only a ruler can give is refused, and the capital is named
##   GV5  the keepers speak of the governor and of the ruler far away; after F5 and F9 it is all the same
##   planted: "crowned", a governor who passes for the ruler, fails the names of GV1 and GV4
##   godot --headless --path game --script res://tests/townlife/test_town_governor.gd [-- preset=old_empire] [seed=11]

const ChartSource := preload("res://ui/map/chart_source.gd")
const LC := preload("res://tests/life/life_country.gd")

var c: RefCounted = null
var tl: TownLife = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_COUNTRY", "towns")          # governors begin with number 5; this journey asks for it itself
	_run.call_deferred()


func _run() -> void:
	var seed_v := 11
	var knobs := {"preset": "old_empire"}
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_v = int(a.get_slice("=", 1))
		elif a.begins_with("preset="):
			knobs["preset"] = a.get_slice("=", 1)
	c = LC.new()
	var up: bool = await c.boot_seed(self, "governor_%d" % seed_v, seed_v, knobs)
	tl = c.tl() if up else null
	await c.seconds(14.0 if up else 0.0)
	var rec := {}
	for x: Dictionary in TownCourt._records(c.v) if up else []:
		print("  PLACE %s, %s of the %s, ruled by '%s', %s" % [x["name"], x.get("tier", ""), x["culture"], x.get("ruled_by", ""), TownCourt.title_at(c.v, int(x.get("settlement_id", 0))) if int(x.get("settlement_id", 0)) != 0 else ""])
		if String(x.get("ruled_by", "")) == "governor" and not x.has("of"):
			rec = x
	if c.gate("GV0", not rec.is_empty(), "%s seed %d: a place is ruled by a governor" % [knobs["preset"], seed_v]):
		await _court(rec)
	quit(await c.end("TOWN GOVERNOR"))


## No {word} is left unfilled in it.
func _whole(t: String) -> bool:
	return RegEx.create_from_string("\\{[a-z_0-9]+\\}").search(t) == null


func _map_title(id: int) -> String:
	for p: Dictionary in ChartSource.places(c.v, c.v.local_slot, [{"id": id, "name": "x", "kind": "settlement", "pos": Vector2.ZERO, "pos_m": Vector2.ZERO}]):
		if int(p["id"]) == id:
			return String(p.get("title", ""))
	return ""


func _court(rec: Dictionary) -> void:
	var id := int(rec["settlement_id"])
	var sid := "s%d" % id
	var r := TownCourt.realm_in(c.v, id)
	var name_ := TownCourt.title_of(r)
	var gov: Dictionary = r.get("gov", {})
	var ruler := String(r.get("leader_name", ""))
	var office := false
	var province := 0
	for t: Dictionary in c.v.session.chronicle.call(&"get_settlements"):
		if int(t["id"]) == id:
			province = int(t["province"])
	for n: Dictionary in c.v.session.chronicle.call(&"get_notables", 0):
		office = office or (int(n["id"]) == int(gov.get("id", -1)) and int(n["liege"]) == int(r["id"]) and int(n["office"]) == (0 if bool(gov["acting"]) else province))
	var walked := TownCourt._records(c.v).any(func(x: Dictionary) -> bool: return int(x.get("settlement_id", 0)) == int(r.get("capital", 0)))
	c.gate("GV0", r.has("gov") and office and int(gov["id"]) != int(r["leader"]) and int(r["capital"]) != id and not walked,
		"%s, %s: %s governs for %s, who sits in %s" % [rec["name"], rec.get("tier", ""), gov.get("name", "nobody"), ruler, r.get("cap", "")], "office %s, capital walked %s" % [office, walked])
	var me: TownHearing = tl.handlers[TownHearing.PART]
	var mid: Vector2 = rec["pos"]
	var come: Vector2 = rec.get("arrival", mid)
	await c.pass_to_hour(9.0)
	await c.D.run_to(LC.LJ.ground(c.v, Vector3(come.x, 0.0, come.y)))
	for _i in 80:
		if String(me.last.get("sid", "")) == sid:
			break
		await c.seconds(0.5)
	var text := String(me.last.get("text", ""))
	var journal: Array = (c.v.session.surfaces.player_state(c.v.local_slot).get("journal", []) as Array).map(func(e: Dictionary) -> String: return String(e.get("title", "")))
	print("  TOLD %s\n  MAP %s" % [text, _map_title(id)])
	c.gate("GV1", text.contains(String(rec["name"])) and text.contains("governor") and not text.contains("{") and (ruler == "" or not text.contains(ruler)) and _map_title(id) == name_ and journal.count(name_) == 1, "told whose court it is; map and journal say '%s'" % name_, "journal %s" % str(journal))
	c.gate("planted", not _whole("a {ruler} b") and _whole("{ \"k\": 1 }"), "a word that is not filled is seen")
	TownCourt.planted = "crowned"
	var false_name := TownCourt.title_at(c.v, id)
	TownCourt.planted = ""
	c.gate("planted", false_name != name_ and false_name != "", "a governor who passes for the ruler has another name on the map", false_name)
	# ---- the hall
	if not me.seats(tl, c.v).has(sid):
		c.gate("GV2", false, "the court's hall is kept", str(me.seats(tl, c.v).keys()))
		return
	var door: Vector2 = me._seats[sid]["door"]
	var spot := me._ruler_at(sid)
	await c.D.run_to(LC.LJ.ground(c.v, Vector3((door + (spot - door) * 5.0).x, 0.0, (door + (spot - door) * 5.0).y)))
	if TownLife.hour_of(c.v) > 10.4:
		await c.pass_to_hour(8.6)
	await c.pass_to_hour(10.3)
	for _i2 in 200:
		await c.seconds(0.5)
		if me.present(tl, c.v, sid).size() >= 3 and me.two(tl, c.v, sid).size() == 2:
			break
	var court: TownCourt = tl.handlers[TownCourt.PART]
	var wall := court._walls.get(id) as GovernorWall
	var hangs: Dictionary = wall.hangs if is_instance_valid(wall) else {}
	var in_m := (Vector2(hangs["pos"].x, hangs["pos"].z).distance_to(door)) if not hangs.is_empty() else -1.0
	c.gate("GV2", not hangs.is_empty() and String(hangs["ruler"]) == ruler and int(hangs["realm"]) == int(r["id"]) and wall.has_node("Arms") and wall.has_node("Picture") == (ruler != "") and me._stand.has_person("ruler:" + sid),
		"the picture of %s and the arms hang %.1f m in from the door; %s stands before it with %d" % [ruler, in_m, gov["name"], me.present(tl, c.v, sid).size()], "hangs %s, tried %s, hour %.1f" % [hangs, str(wall.tried).left(300) if is_instance_valid(wall) else "no wall", TownLife.hour_of(c.v)])
	# ---- he is asked
	var said := ""
	for stop: float in [1.2, 2.0, 0.6, 2.8]:
		said = await c.walk_and_press(LC.LJ.ground(c.v, Vector3(spot.x, 0.0, spot.y)), stop)
		if tl.card_open() and String(tl.last_card.get("title", "")) == String(gov["name"]):
			break
		await _leave()
	var card := str(tl.last_card)
	print("  ASKED '%s' | %s | %s" % [said, tl.last_card.get("subtitle", ""), String(tl.last_card.get("body", "")).replace("\n\n", " / ")])
	var clicked: bool = tl.card_open() and await c.D.click("hearing:neither")
	c.gate("GV3", said.contains(String(gov["name"])) and clicked and _whole(card) and (ruler == "" or not card.contains(ruler)) and String(me.last.get("did", "")) == "said", "%s asks him, in the realm's name, and he answers" % gov["name"], "prompt '%s', clicked %s" % [said, clicked])
	# ---- the court's page
	var on: bool = await c.D.click("hearing:court")
	var page: Dictionary = tl.last_card.duplicate(true)
	print("  COURT %s | %s | %s" % [page.get("title", ""), String(page.get("body", "")).replace("\n", " / "), str(page.get("facts", []))])
	var asked: bool = on and await c.D.click("court:plea")
	var no := String(tl.last_card.get("body", ""))
	print("  PLEA %s" % no)
	c.gate("GV4", on and String(page["title"]) == name_ and str(page["facts"]).contains(String(gov["name"])) and str(page["facts"]).contains(String(r["cap"])) and asked and no.contains(String(r["cap"])) and no.contains("governor") and not no.contains("{") and _whole(str(page)),
		"the court's page by the same name; what only a ruler gives is refused, and %s is named" % r["cap"], "%s; %s" % [page.get("title", ""), str(c.D.card_ids())])
	await _leave()
	var about: Array = TownAbout.about_lines(tl, c.v, tl.town_of(c.v, sid))
	await c.save_load()
	tl = c.tl()
	await c.seconds(3.0)
	var after: Array = TownAbout.about_lines(tl, c.v, tl.town_of(c.v, sid))
	var line := about.filter(func(l: String) -> bool: return l.contains("governor"))
	print("  ABOUT %s" % str(line))
	c.gate("GV5", line.size() >= 1 and after.has(line[0]) and TownCourt.title_at(c.v, id) == name_ and _map_title(id) == name_, "the keepers speak of it, and F5 and F9 change nothing")


func _leave() -> void:
	for x: String in ["back", "leave"]:
		if tl.card_open():
			await c.D.click(x)
	if tl.card_open():
		await c.D.press(&"ui_cancel")

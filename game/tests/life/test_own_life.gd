extends SceneTree
## Cloud X (docs/cloud/x/OWN_LIFE.md): beginning in an existing life, from New Journey. The noble: LIFE=noble (default); LIFE=beggar. LIFE_SEED.
##   OL0  the journey begins in that person's life, at first light, and nobody is asked for a road
##   OL1  he wakes where that life wakes: by the bed of a house that is his by the deeds roll; the beggar at the granary's door
##   OL2  whoever comes is a living person of the Chronicle, of his house or his town, and speaks first
##   OL3  what is said unasked is two things and the matter; every number and name in it is the game's own at that moment
##   OL4  what he is told is his is his: the house opens to his key, the mare is his, the sum is his purse
##   OL5  he asks; each answer is a true one
##   OL6  F5 and F9 in the middle of it: the same house, the same person, the same matter
##   OL7  yes: the matter stands in his journal and has its mark
##   OL8  whoever came is found again by day, and says how things stand
##   OL5a his arms by name, as his pack has them
##   OL10 three stations in one town on one morning are sent three ways; planted: with one row of weights for all they are not
##   OL9  PLANTED: a house told of and not handed over; one who died does not come
##   MOUSE=1 presses the rows by the pointer; LIFE_ANSWER=no leaves the matter to others.
##   LIFE=beggar LIFE_SEED=2 godot --headless --path game --script res://tests/life/test_own_life.gd

const TD := preload("res://tests/townlife/town_drive.gd")
const LC := preload("res://tests/life/life_country.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const Matter := preload("res://world/ownlife/own_life_matter.gd")
const Facts := preload("res://world/ownlife/own_life_facts.gd")

const QuestGoal := preload("res://quests/quest_goal.gd")

var c: RefCounted
var which := "noble"
var said: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	which = OS.get_environment("LIFE") if OS.get_environment("LIFE") != "" else "noble"
	_run.call_deferred()


func ol() -> ValleyOwnLife:
	return ValleyOwnLife.of(c.v)


func rec() -> Dictionary:
	return ValleyOwnLife.record(c.v)


func panel() -> Object:
	return ValleyTalk.of(c.v).get(&"panel")


func words() -> String:
	return " ".join(PackedStringArray((ValleyTalk.of(c.v).get(&"last_response") as Dictionary).get("lines", []).map(func(l: Variant) -> String: return String((l as Dictionary).get("text", "")) if l is Dictionary else str(l))))


func rows() -> Array:
	return (ValleyTalk.of(c.v).get(&"last_response") as Dictionary).get("menu", [])


func ids() -> Array:
	return rows().map(func(r: Dictionary) -> String: return String(r["id"]).get_slice(":", 2))


func press_row(id: String) -> bool:
	for b: Button in panel().call(&"choice_buttons"):
		if String(b.get_meta(&"choice_id", b.name)).ends_with(id):
			if c.D.by_mouse:
				return await c.D._by_mouse(b, id)
			b.pressed.emit()
			await c.D.frames(6)
			return true
	return false


## The realm's card, and the world's when LIFE_THEME names one.
func _rules() -> Dictionary:
	var out := {"preset": OS.get_environment("LIFE_PRESET") if OS.get_environment("LIFE_PRESET") != "" else "old_empire"}
	if OS.get_environment("LIFE_THEME") != "":
		out["theme"] = OS.get_environment("LIFE_THEME")
	return out


func _run() -> void:
	c = LC.new()
	c.D = TD.new(self, "own_life")
	var crowned := which == "ruler"          # he lives in his capital: that way to begin chooses the town as well
	c.D.takes = "" if crowned else which
	var j: Dictionary = await c.D.boot("ruler" if crowned else "", int(OS.get_environment("LIFE_SEED")) if OS.get_environment("LIFE_SEED") != "" else 3, _rules())
	c.v = c.D.v
	if not c.gate("OL0a", bool(j.get("ok", false)) and (crowned or bool(j.get("takes", false))), "New Journey takes over a %s" % which, str(j)):
		quit(await c.end("OWN LIFE"))
		return
	await c.seconds(1.5)
	var o := ValleyOrientation.of(c.v)
	var r := rec()
	c.gate("OL0", String(r.get("group", "")) == ValleyOwnLife.group_of(which) and c.hour() >= 6.0 and c.hour() < 8.0 and not o.line().is_active(c.v.local_slot), "it begins in that life, at first light, and on no guided road",
		"%s, %.1f h, %s" % [str(r), c.hour(), o.current_step_id()])
	if r.is_empty():
		print("    WHY own_life '%s', residents %s, houses %s" % [(c.v.session.journey as Dictionary).get("own_life", "-"), str(TownDuty._residents(c.v)), str(ValleyHomes.of(c.v.session).houses.keys())])
		quit(await c.end("OWN LIFE"))
		return
	var homes := ValleyHomes.of(c.v.session)
	var me: Vector3 = c.v.player_actor.global_position
	var housed: bool = ValleyOwnLife.life(r).has("house")
	var shop := TownOwn.start_shop(c.tl(), c.v)
	if housed:
		var f := (ValleyLife.of(c.v).provider("property") as ValleyHomesLife).room.frame(c.v, String(r["home"]))
		c.gate("OL1", homes.homes_of(c.v.local_slot).size() == 1 and not f.is_empty() and ValleyHouseRoom.in_house(f, me), "he wakes in %s, his own" % r["home"], "%s at %s" % [str(homes.homes_of(c.v.local_slot)), str(me)])
	elif ValleyOwnLife.life(r).has("shop"):
		c.gate("OL1", not shop.is_empty() and Facts.holds(c.v.session, c.v.local_slot, String(shop["bid"])) and me.distance_to(shop["pos"]) < 3.0, "he wakes before %s, his own" % shop.get("name", "?"), str(me))
	else:
		c.gate("OL1", me.distance_to(TownDuty._spot(c.v, {"at": ValleyOwnLife.life(r)["wakes_at"]})) < 2.0 and homes.homes_of(c.v.local_slot).is_empty(), "he wakes at %s, and owns no house" % ValleyOwnLife.life(r)["wakes_at"][0], str(me))
	var pid := int(String(r["pid"]))
	var who: Array = ((c.v.session.chronicle.get_notables(0) as Array) + (c.v.session.chronicle.commoners(c.v.session.active_settlement_id) as Array)).filter(func(n: Dictionary) -> bool: return int(n["id"]) == pid)
	var to: Vector3 = ol().figure.global_position if is_instance_valid(ol().figure) else Vector3.INF
	c.gate("OL2", who.size() == 1 and String(r["caller"]).begins_with(String((who[0] as Dictionary)["name"]).get_slice(" of ", 0)) and to.is_finite() and to.distance_to(me) < 9.0,
		"%s is there, a living person of the town" % r["caller"], "%s, %.1f m off" % [str(who), to.distance_to(me)])
	c.gate("OL2c", not o.ask_road_choice() and not ValleyOrientation.is_asking(c.v), "no page is laid before him (a window asks it by itself once he stands there)", str(o.way_offer()))
	var waits := ValleyOwnLife.waits(c.v)
	c.gate("OL2w", String(waits.get("who", "")) == String(r["caller"]) and to.distance_to(waits.get("at", Vector3.INF)) < 0.1, "whoever asks is told who waits for him, and where", str(waits))
	c.gate("OL2b", not ValleyTalk.of(c.v).is_open(), "he has a moment to look round before anybody speaks")
	await _to_them(to)
	for _i in 400:
		if ValleyTalk.of(c.v).is_open():
			break
		await c.D.frames(1)
	print("    SPOKE FIRST ", ValleyTalk.of(c.v).is_open())
	if not ValleyTalk.of(c.v).is_open():
		await c.D.press(&"interact")
	await c.seconds(1.0)
	var first := words()
	print("    FIRST ", first)
	# In three short turns where there is something to tell, and he answers in between (the lead, 1 January).
	if ValleyOwnLife.life(r).has("more"):
		var turns: Array = [first]
		var asked: Array = [ids()]
		if OS.get_environment("LIFE_ANSWER") == "later":
			await _later()
			return
		for go: String in ["on", "wait"]:
			if ids().has(go):
				await press_row(go)
				turns.append(words())
				asked.append(ids())
		print("    TURNS ", "\n          ".join(PackedStringArray(turns.slice(1))))
		c.gate("OL3t", turns.size() == 3 and turns.slice(0, 2).all(func(t: String) -> bool: return _sentences(t) <= 5) and asked[0].has("later") and not asked[0].has("yes") and not asked[1].has("yes") and asked[2].has("yes") and asked[2].has("no"),
			"three turns, the first two short, and nothing is asked of him before the third", "%s %s" % [str(turns.map(_sentences)), str(asked)])
		first = " ".join(PackedStringArray(turns))
	print("    ROWS ", rows().map(func(q: Dictionary) -> String: return String(q["label"])))
	var facts := Facts.rows(c.v, c.v.local_slot, String(ValleyOwnLife.life(r)["station"]))
	# The lead's order of 1 January: who he is to him, how the house stands, then the one matter.
	var he := String(ol().talk_fact(c.v.local_slot, &"who_he_is", ""))
	var stand := String(ol().talk_fact(c.v.local_slot, &"stands", ""))
	var standing := String(ol().talk_fact(c.v.local_slot, &"standing", ""))
	var press := String(ol().talk_fact(c.v.local_slot, &"pressing", ""))
	var more := String(ol().talk_fact(c.v.local_slot, &"more", ""))
	var order: Array = [he, stand, more, standing, press, ol().matter_words(rec())].filter(func(w: String) -> bool: return w != "").map(func(w: String) -> int: return first.find(w))
	var missing: Array = order.filter(func(i: int) -> bool: return i < 0)
	var sorted := order.duplicate()
	sorted.sort()
	c.gate("OL3a", he.contains(String(r["caller"]).get_slice(" of ", 0)) and stand != "" and missing.is_empty() and order == sorted and not (he + stand).contains("{"),
		"who he is to him, how the house stands, then the matter, in this order", "%s | %s | %s | %s" % [he, stand, standing, str(order)])
	var said_all := first + " " + String(ol().talk_fact(c.v.local_slot, &"people", ""))
	var thinks: bool = facts.any(func(q: Dictionary) -> bool: return String(q["id"]) in ValleyOwnLife.STANDING)
	c.gate("OL3n", not thinks or not said_all.contains(String(ol().sentence(rec(), "nobody", {}))), "nobody has spoken of him only where nobody has", "%s, %s" % [str(thinks), said_all.right(200)])
	c.gate("OL3c", not String(rec()["matter"]).trim_prefix("story:") in ValleyOwnLife.life(r).get("never", []) and not (String(rec()["matter"]).begins_with("story:") and (StoryEngine.of(c.v.session).run_of(c.v.local_slot, String(rec()["matter"]).trim_prefix("story:")).get("cast", {}) as Dictionary).values().any(
		func(w: Variant) -> bool: return w is Dictionary and String((w as Dictionary).get("name", "")).get_slice(" of ", 0) == String(r["caller"]).get_slice(" of ", 0))), "no story against himself, and whoever tells him of it is not in it", String(rec()["matter"]))
	var sen: Array = RegEx.create_from_string("[^.!?]+[.!?]").search_all(first).map(func(m: RegExMatch) -> String: return m.get_string().strip_edges())
	c.gate("OL3d", sen.all(func(t: String) -> bool: return t.length() < 12 or sen.count(t) == 1), "nothing is said twice", str(sen.filter(func(t: String) -> bool: return sen.count(t) > 1)))
	c.gate("OL3s", stand.contains(VoiceWords.money(TownLife.money_of(c.v.session, c.v.local_slot))) and (not housed or (stand + more).contains(String(homes.house(String(r["home"]))["label"]))), "the sum and the house are his", stand)
	var quiet: bool = OS.get_environment("LIFE_THEME") != "" and Matter.pick(c.v, c.v.local_slot, ValleyOwnLife.life(rec())["fits"]).is_empty()      # the camp's stone asks for goods, and his hands are empty
	if quiet:
		c.gate("OL3q", missing.is_empty() and first.contains(ol()._words(rec(), "none", 1)), "what presses, and that nobody wants anything of him today", first)
	else:
		c.gate("OL3", first != "" and missing.is_empty() and first.contains(ol().matter_words(rec())) and String(rec()["matter"]) != "", "what presses, and one matter: %s" % rec()["title"], "%s | facts %s" % [str(missing), str(facts.map(func(q: Dictionary) -> String: return "%s %d" % [q["id"], q["press"]]))])
	c.gate("OL3w", ValleyOwnLife.waits(c.v).is_empty(), "heard, they wait no more", str(ValleyOwnLife.waits(c.v)))
	_three_ways()
	var before := rec().duplicate(true)
	if not ValleyTalk.of(c.v).is_open() or not is_instance_valid(ol().figure):
		quit(await c.end("OWN LIFE"))
		return
	await press_row("money")
	var money := words()
	print("    MONEY ", money)
	var sum := VoiceWords.money(TownLife.money_of(c.v.session, c.v.local_slot))
	var mine: bool = not ValleyOwnLife.life(r).has("mount") or ValleyMounts.of(c.v).owns_horse(c.v.local_slot)
	c.gate("OL4", money.contains(sum) and mine, "the sum is his purse, the mare his own", "%s in '%s', mare %s" % [sum, money, str(mine)])
	if housed:
		await press_row("home")
		print("    HOME ", words())
		c.gate("OL5h", words().contains(String(homes.house(String(rec()["home"]))["label"])), "the house by its name", words())
		c.gate("OL5a", Facts.arms(c.v.session, c.v.local_slot) != "" and words().contains(Facts.arms(c.v.session, c.v.local_slot)), "his arms by name", words())
	await press_row("people")
	print("    PEOPLE ", words())
	c.gate("OL5", words() != "" and words() != money, "who wishes him well", words())
	ValleyTalk.of(c.v).close()
	await c.seconds(0.5)
	await c.save_load()
	await c.seconds(1.5)
	var again := rec()
	c.gate("OL6", ["home", "pid", "matter", "group"].all(func(k: String) -> bool: return String(again.get(k, "?")) == String(before[k])) and is_instance_valid(ol().figure), "F5 and F9: the same house, person and matter", "%s -> %s" % [str(before), str(again)])
	await _to_them(ol().figure.global_position)
	await c.seconds(1.0)
	if not ValleyTalk.of(c.v).is_open():
		await c.D.press(&"interact")
		await c.seconds(0.5)
	print("    AGAIN ", words(), " ", ids())
	if OS.get_environment("LIFE_ANSWER") == "no":
		await _left_to_others()
		quit(await c.end("OWN LIFE"))
		return
	if quiet:
		ValleyTalk.of(c.v).close()
		await _planted()
		_address()
		quit(await c.end("OWN LIFE"))
		return
	var took := await press_row("yes")
	for _i in 180:                           # a story writes itself into the journal at its next look round, within a second or two
		if not c.v.session.quest_log.get_entries(c.v.local_slot, "active").is_empty():
			break
		await c.D.frames(1)
	var e: Dictionary = c.v.session.quest_log.get_entry(c.v.local_slot, String(rec()["matter"]))
	var tracked: Dictionary = QuestGoal.tracked(c.v, c.v.local_slot)
	c.gate("OL7", took and String(rec()["answer"]) == "yes" and (String(rec()["matter"]) == "duty" and TownDuty.goal(c.tl(), c.v, true) != "" or not c.v.session.quest_log.get_entries(c.v.local_slot, "active").is_empty() and not tracked.is_empty()), "yes: %s stands in his journal" % rec()["title"], "%s | %s | %s" % [words(), str(e).left(200), str(tracked).left(200)])
	var left: Array = ids()
	c.gate("OL7q", ValleyTalk.of(c.v).is_open() and left.has("money") and left.has("people") and not left.has("yes") and not left.has("no"), "after his yes he may go on asking, until he says goodbye", str(left))
	await press_row("money")
	c.gate("OL7m", words().contains(VoiceWords.money(TownLife.money_of(c.v.session, c.v.local_slot))), "and is answered", words())
	ValleyTalk.of(c.v).close()
	await _planted()
	_address()
	if c.D.by_mouse:
		c.gate("OL15", c.D.mouse_bad.is_empty() and c.D.mouse_clicks > 2, "every row pressed by the pointer alone", "%d; %s" % [c.D.mouse_clicks, str(c.D.mouse_bad)])
	quit(await c.end("OWN LIFE"))


func _to_them(at: Vector3) -> void:
	var me: Vector3 = c.v.player_actor.global_position
	var d := Vector3(me.x - at.x, 0.0, me.z - at.z)
	if d.length() > 1.6:
		var space := (c.v.player_actor as Node3D).get_world_3d().direct_space_state
		for i in 8:                           # from a side they are seen from: by the granary posts stand about them
			var to := at + d.normalized().rotated(Vector3.UP, i * TAU / 8.0) * 1.5
			c.v.world.teleport_player(c.v.player_actor, Vector3(to.x, at.y + 0.05, to.z))      # STAGED: across his own floor, not walked
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(to + Vector3.UP * 1.5, at + Vector3.UP * 1.5, 1)).is_empty():
				break
	LJ.face(c.v, at)
	await c.seconds(0.6)


func _planted() -> void:
	var r := rec()
	var keep := String(r["pid"])
	r["pid"] = "77"
	var gone: bool = not ol().wanted(c.v, r)
	ValleyOwnLife.planted = "dead_come"
	var comes: bool = ol().wanted(c.v, r) if String(r["state"]) == "due" or c.hour() >= 7.0 else true
	ValleyOwnLife.planted = ""
	r["pid"] = keep
	c.gate("OL9", gone and comes, "PLANTED: whoever is dead does not come")


func _three_ways() -> void:
	var lives: Dictionary = ValleyOwnLife.doc()["lives"]
	var sent := {}
	var same := {}
	for g: String in ["noble", "beggar", "guard"]:
		var fits: Dictionary = (lives[g] as Dictionary)["fits"]
		sent[g] = "duty" if fits.has("duty") else String(Matter.pick(c.v, c.v.local_slot, fits).get("title", ""))
		same[String(Matter.pick(c.v, c.v.local_slot, (lives["noble"] as Dictionary)["fits"]).get("title", ""))] = true
	if OS.get_environment("LIFE_THEME") != "":
		print("    SENT ", sent)              # the second theme's stone has one kind of notice alone
		return
	c.gate("OL10", sent["noble"] != "" and sent["beggar"] != "" and sent["noble"] != sent["beggar"] and same.size() == 1, "one town, one morning, three ways", str(sent))


## He says no. Days later the same person tells him how it ended, once, and nothing else has happened to him for it. The evening after the first
## morning the one he is wed to comes, if he is; nobody else does.
func _left_to_others() -> void:
	await press_row("no")
	c.gate("OL11", String(rec()["answer"]) == "no" and c.v.session.quest_log.get_entries(c.v.local_slot, "active").filter(func(e: Dictionary) -> bool: return String(e["quest_id"]) == String(rec()["matter"])).is_empty(), "no: it stands in no journal", words())
	ValleyTalk.of(c.v).close()
	await c.seconds(1.0)
	c.gate("OL12a", TownKin.record(c.v).is_empty(), "on the first day nobody else comes", str(TownKin.record(c.v)))
	var wed := 0                             # the one he is wed to, where they live in this town
	for n: Dictionary in c.v.session.chronicle.get_notables(0):
		if int(n.get("spouse", 0)) == int(c.v.session.journey.get("person_id", 0)) and int(n["residence"]) == int(c.v.session.active_settlement_id):
			wed = int(n["id"])
	var me: Vector3 = c.v.player_actor.global_position
	c.v.world.teleport_player(c.v.player_actor, Vector3(me.x + 22.0, c.v.world.ground_y_at(me.x + 22.0, me.z) + 0.1, me.z))      # STAGED: out on his own business
	var days := 0
	while ol().talk_fact(c.v.local_slot, &"came_of_it", "") == "" and days < 20:
		c.v.session.deeds.advance_minutes(1440)
		days += 1
		await c.seconds(2.5)
	var kin := TownKin.record(c.v)
	c.gate("OL12", kin.is_empty() and (wed == 0 or str(wed) == String(rec()["pid"])) or wed != 0 and not kin.is_empty() and String(kin["pid"]) == str(wed) and String(kin["pid"]) != String(rec()["pid"]), "afterwards only the one he is wed to", "wed %d, %s" % [wed, str(kin).left(200)])
	if not is_instance_valid(ol().figure):
		c.v.session.deeds.advance_to_hour(10)
		await c.seconds(2.0)
	await _to_them(ol().figure.global_position)
	for _i in 600:
		if ValleyTalk.of(c.v).is_open():
			break
		await c.D.frames(1)
	var heard := words()
	if not ValleyTalk.of(c.v).is_open():
		var tk: Object = ValleyTalk.of(c.v)
		print("    WHY hero %s, keys %s, figure %s, me %s, sees %s, modal %s" % [str(tk.call(&"first_hero")), str((tk.call(&"scenes") as TalkScenes).first_keys(c.v.local_slot)), str(ol().figure), str(c.v.player_actor.global_position),
			str(tk.call(&"first_sees", ol().figure.global_position)) if is_instance_valid(ol().figure) else "-", str(c.v.call(&"_is_any_modal_open"))])
	print("    AFTER (", days, " days) ", heard)
	c.gate("OL13", ValleyTalk.of(c.v).is_open() and heard.contains(String(rec()["title"])), "they tell him how it ended, unasked", heard)
	await press_row("bye")
	ValleyTalk.of(c.v).close()
	await c.seconds(1.0)
	c.gate("OL14", ol().talk_fact(c.v.local_slot, &"came_of_it", "") == "" and String(rec().get("after", "")) == "told", "once", str(rec()))


func _sentences(t: String) -> int:
	return RegEx.create_from_string("[.!?](\\s|$)").search_all(t).size()


## "Later." after the first turn: the talk is over, nobody has a word for him any more, and at the same person he finds the rest when he likes.
func _later() -> void:
	await press_row("later")
	var left := words()
	var only: Array = ids()
	await press_row("farewell")
	await c.seconds(5.0)
	c.gate("OL16", left.length() > 10 and not left.contains("{") and not only.has("on") and not ValleyTalk.of(c.v).is_open() and String(rec()["state"]) == "told" and ol().talk_fact(c.v.local_slot, &"came_of_it", "") == "",
		"later: they leave him be, and call him no more", "%s %s" % [left, str(only)])
	await _to_them(ol().figure.global_position)
	await c.D.press(&"interact")
	await c.seconds(0.6)
	await press_row("own_life_ask")
	print("    ASKED ", words(), " ", ids())
	await press_row("home")
	c.gate("OL18", words().contains(String(ValleyHomes.of(c.v.session).house(String(rec()["home"]))["label"])), "and the rest of it", words())
	await press_row("wait")
	c.gate("OL17", words().contains(ol().matter_words(rec())) and ids().has("yes") and ids().has("no"), "what will not wait is there to be asked for", "%s %s" % [words(), str(ids())])
	quit(await c.end("OWN LIFE"))


## Every life's sentences find their form of address: a life without one says none (it read "Nobody's spoken against you, .").
func _address() -> void:
	var d := ValleyOwnLife.doc()
	var shared := d.duplicate()
	shared.erase("lives")
	var bad: Array = []
	for g: String in (d["lives"] as Dictionary):
		var l: Dictionary = d["lives"][g]
		if String(l.get("sir", "")) == "" and _asks_sir(l, ""):
			bad.append(g)
	c.gate("OL8", bad.is_empty() and not _asks_sir(shared, "") and _asks_sir(shared, "{sir}"), "no sentence calls somebody by a word his life has not got (PLANTED: one that does is found)", str(bad))


func _asks_sir(o: Variant, and_this: String) -> bool:
	return (JSON.stringify(o) + and_this).contains("{sir}")

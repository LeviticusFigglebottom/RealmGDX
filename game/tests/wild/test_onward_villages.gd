extends SceneTree
## Cloud Y (docs/cloud/y/VILLAGES.md): the towns down the road are not Belorgard renamed. Played as a player does: New
## Journey by clicks, W held and the camera turned to the wayfarers' waystone, E, a card's button, F5, F9.
##
## On the one tree the roads to other towns are shut while the country is off (ValleyRoadTravel.roads_shut, Z for QA audit 2
## #2), because another town was Belorgard under another name. VW12 says so; the rest walks the trips by the developer's
## switch the travel tests use (rebuild_trips): what a player would meet if the lead opens the roads again.
##   VD1 VD2   the words (pure): every state, trouble and choice is whole, money stays small, no two towns share a line;
##             each fault planted in the data is found
##   VW0       New Journey boots; at home nothing of this is offered; the home town's people are listed
##   VW1.x     the road from the waystone: another town, its own words on the arrival card
##   VW2.x     nobody of the home town: no resident, no waiting companion, no stablemaster, no name on any prompt there
##   VW3.x     its own person by the road: walked to by keys, prompt, card; people, trade (the live board), news
##   VW4.x     the trouble: a choice, what it costs and pays, told once, then days of quiet
##   VW5       F5, F9: the answer is kept, the same people hold the same posts
##   VW6       two towns: other people, other words
##   VW7       home again: the home town's people are back and the elder is not there
##   VW8       some days on: what came of the choice is told once, with its thanks
##   VW9       the old rule planted back: the same survey finds the home town's people (the survey can fail)
##   VW10      no SCRIPT ERROR
##   VW12      without the switch the waystone offers no trip and says why: nobody meets this today
##   VW11      grain given in a famine (by code) is the Chronicle's own relief
##
## Run: godot --headless --path game --script res://tests/wild/test_onward_villages.gd   (some minutes)

const QP := preload("res://tests/qa/qa_play_lib.gd")
const STONE := "admiralty_wayfarer_post"

var checks := 0
var fails := 0
var p: Variant = null
var v: LivingValley = null
var home_names: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


# ------------------------------------------------------------------ the words

static func _strings(x: Variant, out: Array[String]) -> void:
	if x is String:
		out.append(x)
	elif x is Dictionary:
		for k: Variant in x:
			_strings(x[k], out)
	elif x is Array:
		for a: Variant in x:
			_strings(a, out)


static func faults_of(d: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var towns: Dictionary = (d.get("towns", {}) as Dictionary).merged(d.get("country_towns", {}))      # those of the open country as well
	for tr: Dictionary in SettlementPlanner.rules().get("trades", []):
		if not towns.has(String((d.get("country", {}) as Dictionary).get(String(tr["id"]), ""))):
			out.append("no elder for a town of " + String(tr["id"]))
	for slot_def: Dictionary in ValleyMap.HAMLET_SLOTS.slice(1):
		if not towns.has(String(slot_def["key"])):
			out.append("no words for " + String(slot_def["key"]))
	var said := {}
	for tk: String in towns:
		var e: Dictionary = towns[tk]
		for st: String in ValleyVillages.STATES:
			for part: String in ["arrive", "greet"]:
				if String((e.get(part, {}) as Dictionary).get(st, "")) == "":
					out.append("%s: no %s words when %s" % [tk, part, st])
		var whens := {}
		for t: Dictionary in e.get("troubles", []):
			whens[String(t["when"])] = int(whens.get(String(t["when"]), 0)) + 1
			if (t["choices"] as Array).size() < 2:
				out.append("%s.%s: no choice" % [tk, t["id"]])
			for c: Dictionary in t["choices"]:
				var at := "%s.%s.%s" % [tk, t["id"], c["id"]]
				if String(c.get("said", "")) == "" or String(c.get("later", "")) == "" or int(c.get("regard", 0)) == 0:
					out.append(at + ": no consequence")
				if int(c.get("gain", 0)) > int((d["rules"] as Dictionary)["gain_max_cp"]):
					out.append(at + ": pays too much")
				if int(c.get("gain", 0)) > 0 and (c.has("gift") or int(c.get("regard", 0)) > 0):
					out.append(at + ": pays twice")
				for g: String in [String(c.get("cost_good", "grain")), String((c.get("gift", {}) as Dictionary).get("good", "grain"))]:
					if not ValleySurfaces.BASE_PRICES.has(StringName(g)):
						out.append(at + ": no such good " + g)
		if int(whens.get("any", 0)) < 2:
			out.append(tk + ": the same trouble every time")
		for w: String in ["famine", "unrest", "siege"]:
			if not whens.has(w):
				out.append("%s: no trouble in %s" % [tk, w])
		var lines: Array[String] = []
		_strings(e, lines)
		for l: String in lines:
			if l.contains(" "):
				if said.has(l) and said[l] != tk:
					out.append("%s and %s share: %s" % [said[l], tk, l])
				said[l] = tk
	return out


func _data_checks() -> void:
	var d := ValleyVillages.doc()
	var f := faults_of(d)
	_gate("VD1", f.is_empty() and (d.get("towns", {}) as Dictionary).size() >= 3, "the words of every town are whole and its own", str(f))
	var plants := {
		"share:": func(x: Dictionary) -> void: x["towns"]["north_upland"]["find"] = x["towns"]["east_forest"]["find"],
		"no arrive": func(x: Dictionary) -> void: (x["towns"]["west_lakeland"]["arrive"] as Dictionary).erase("famine"),
		"pays too much": func(x: Dictionary) -> void: x["towns"]["east_forest"]["troubles"][0]["choices"][1]["gain"] = 300,
		"pays twice": func(x: Dictionary) -> void: x["towns"]["east_forest"]["troubles"][0]["choices"][0]["gain"] = 5,
		"no consequence": func(x: Dictionary) -> void: (x["towns"]["north_upland"]["troubles"][1]["choices"][0] as Dictionary).erase("later"),
		"no words for": func(x: Dictionary) -> void: (x["towns"] as Dictionary).erase("east_forest"),
		"no trouble in": func(x: Dictionary) -> void: x["towns"]["east_forest"]["troubles"][2]["when"] = "any",
		"no such good": func(x: Dictionary) -> void: x["towns"]["north_upland"]["troubles"][0]["choices"][0]["cost_good"] = "gold",
	}
	var missed: Array[String] = []
	for want: String in plants:
		var bad := d.duplicate(true)
		(plants[want] as Callable).call(bad)
		if not str(faults_of(bad)).contains(want):
			missed.append(want)
	_gate("VD2", missed.is_empty(), "each fault planted in the words is found (%d planted)" % plants.size(), str(missed))


# ------------------------------------------------------------------ the survey

## Every name the ground says: residents (drawn or not), the waiting companions' bodies, and the words of every
## candidate on a grid over the town, standing at each spot. A survey, not play: it moves the body.
func _survey() -> Dictionary:
	var words := {}
	var people: Array[String] = []
	for a: ValleyResidents.Agent in v.ai_director.residents.agents:
		people.append(a.speaker)
	var waiting: Array[String] = []
	var cl := ValleyLife.of(v).provider("companions") as ValleyCompanionLife
	for cid: String in (cl.doc.get("candidates", {}) as Dictionary):
		if cl.candidate_body(cid) != null:
			waiting.append(cid)
	var back := v.player_actor.global_position
	for ix in range(-14, 16):
		for iz in range(-14, 14):
			var at := Vector3(ix * 4.0, 0.0, iz * 4.0)
			at.y = v.world.ground_y_at(at.x, at.z) + 0.05
			v.player_actor.global_position = at
			for yaw: float in [0.0, PI]:
				v.player_actor.face_yaw = yaw
				v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
				for c: Dictionary in v.interact_candidates():
					var w := v.pick_words(c)
					if w != "":
						words[w] = at
				for sys: Node in [ValleyMounts.of(v), ValleyFamily.of(v)]:
					var w2 := String(sys.call(&"prompt_for", 0))
					if w2 != "":
						words[w2] = at
	v.player_actor.global_position = back
	await p.frames(5)
	return {"words": words, "people": people, "waiting": waiting}


## What of the home town the survey met.
func _of_home(s: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for who: String in s["people"]:
		if who in home_names:
			out.append(who)
	for cid: String in s["waiting"]:
		out.append("waiting " + cid)
	for w: String in s["words"]:
		for n: String in home_names + (["Belorgard", "Sunken Flagon", "Harrow's Stable", "Maud"] as Array[String]):
			if w.contains(n) and not w.contains("bound for"):      # a traveller on his way to Belorgard may say so
				out.append(w)
				break
	return out


# ------------------------------------------------------------------ the player's hands

## Every word of the open card (title, body, facts, notice), "" when none is open.
func _card() -> String:
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if card == null or not bool(card.call(&"is_open")):
		return ""
	var spec: Dictionary = card.get(&"_spec")
	var out: Array[String] = [String(spec.get("title", "")), String(spec.get("subtitle", "")), String(spec.get("body", ""))]
	for f: Dictionary in spec.get("facts", []):
		out.append("%s: %s" % [f.get("k", ""), f.get("v", "")])
	return "\n".join(out) + "\n" + String((spec.get("notice", {}) as Dictionary).get("text", ""))


func _villages() -> ValleyVillages:
	return ValleyLife.of(v).provider("villages") as ValleyVillages


func _walk_to_prompt(at: Vector3, want: String) -> bool:
	for _i in 6:
		await p.go(at, 1.8)
		if "pay" in p.card_ids() and "refuse" in p.card_ids():      # the realm's man at the bridge stopped him first (laws): paid, he lets him by
			await p.press_card("pay")
			await p.frames(6)
			await p.close_all()
			await p.go(at, 1.8)
		p.look_at(at)
		await p.frames(8)
		if p.hud_prompt().contains(want):
			return true
		await p.frames(40)
	return p.hud_prompt().contains(want)


## The road to the roster's place `idx`, from the wayfarers' waystone, by keys and buttons. The words of the cards on the way.
func _take_road(idx: int) -> String:
	await p.close_all()
	var stone: Variant = ValleyWaystoneStones.stone_of(v, STONE)
	if not (stone is Vector3) or not await _walk_to_prompt(stone, "wayfarers"):
		print("  no waystone prompt: '%s' at %s, %s" % [p.hud_prompt(), str(v.player_actor.global_position), p.clock_str()])
		return ""
	await p.key("E")
	await p.frames(6)
	if not await p.press_card("trip_%d" % idx):
		print("  no such road: ", p.card_ids())
		return ""
	var said := ""
	for _i in 240:
		await p.frames(5)
		if v.session.active_settlement_id == int(v.session.valley_map.hamlets[idx]["settlement_id"]) and _card() != "" and not p.card_ids().is_empty():
			break
	for _i in 6:                                    # the arrival card, or a meeting on the road first
		var txt: String = _card()
		if txt == "":
			break
		said += txt + "\n"
		var ids: PackedStringArray = p.card_ids()
		var pick := ""
		for want: String in ["ok", "ride", "listen", "leave", "help", "pay", "flee"]:
			for id: String in ids:
				if pick == "" and id == want:
					pick = id
		if pick == "" or not await p.press_card(pick):
			break
		await p.frames(10)
	await p.close_all()
	await p.frames(60)
	return said


## How far the companion's body stands from the player (INF when there is none).
func _follower_m() -> float:
	for n: Node in v.find_children("WarBand_0_*", "Node3D", true, false):
		return (n as Node3D).global_position.distance_to(v.player_actor.global_position)
	return INF


## Walks up to somebody out and about and presses E when the HUD says their name: {who, said (lines and menu)}.
func _talk() -> Dictionary:
	for a: ValleyResidents.Agent in v.ai_director.residents.agents:
		if a.phase != ValleyResidents.PH_AT or a.activity == "stall_front" or a.age == "child" or a.zone.begins_with("inn") or a.pos.length() > 50.0:
			continue
		var want := "Talk to " + a.speaker
		for _i in 2:
			await p.go(a.pos, 1.4)
			p.look_at(a.pos)
			await p.frames(6)
			if p.hud_prompt().contains(want):
				await p.key("E")
				await p.frames(8)
				var t := ValleyTalk.of(v)
				var said := ""
				for l: Dictionary in t.last_response.get("lines", []):
					said += String(l.get("text", "")) + " | "
				for m: Dictionary in t.last_response.get("menu", []):
					said += "[%s] " % String(m.get("label", ""))
				var open := t.is_open()
				var shut: int = await p.close_all()          # Esc leaves the talk (it opened the menu over it after any trip)
				return {"who": a.speaker if open else "", "said": said, "shut": shut < 99 and not t.is_open()}
	return {"who": "", "said": "", "shut": false}


## Meets the elder of the town stood in: everything asked, the first trouble answered with `prefer` when it can be.
func _meet(tag: String, prefer: Array) -> Dictionary:
	var pv := _villages()
	var who := String(ValleyVillages.elder(v).get("name", "?"))
	var at := pv.post_pos(v)
	var hs: Array = pv.rule("hours", [6, 22])
	for _i in 200:                                  # come before the post is kept, he waits for the hour (1.25 s a minute)
		var h := WildEncounters.hour_of(v)
		if h >= float(hs[0]) and h < float(hs[1]):
			break
		await p.idle(3.0)
	var near := await _walk_to_prompt(at, who)
	_gate("VW3." + tag, near, "the town's own %s is met by the road, by keys" % String(ValleyVillages.entry(v).get("office", "")),
		"%s at (%d,%d) %s, HUD '%s', body at %s" % [who, roundi(at.x), roundi(at.z), p.clock_str(), p.hud_prompt(), str(v.player_actor.global_position)])
	if not near:
		return {}
	await p.key("E")
	await p.frames(6)
	var hello: String = _card()
	var pages := {}
	for k: String in ["people", "trade", "news"]:
		await p.press_card("ask:" + k)
		await p.frames(4)
		pages[k] = _card()
	var tr := ValleyVillages.trade_of(v.session)
	_gate("VW3b." + tag, hello.contains(who) and String(pages["trade"]).contains(str(int(tr.get("price", -1)))) and pages["people"] != pages["trade"] and pages["news"] != pages["trade"],
		"the card has the person, the people, the trade at the live board's price and the news", "%s %s cp | %s | %s" % [tr.get("good", ""), tr.get("price", ""), String(pages["people"]).right(-20).left(240), String(pages["news"]).right(-20).left(200)])
	await p.press_card("ask:trouble")
	await p.frames(4)
	var trouble: String = _card()
	var tid := String(ValleyVillages.trouble_of(v, 0).get("id", ""))
	var pick := ""
	for want: String in prefer + Array(p.card_ids()):
		if pick == "" and p.card_ids().has("do:%s:%s" % [tid, want]):
			pick = want
		elif pick == "" and String(want).begins_with("do:"):
			pick = String(want).get_slice(":", 2)
	var purse0: int = p.purse()
	var tick0: int = p.tick()
	await p.press_card("do:%s:%s" % [tid, pick])
	await p.frames(10)
	var o := _villages().last_outcome.duplicate()
	var rec: Dictionary = VillagesLog.of(v.session).town(0, v.session.active_settlement_id)
	_gate("VW4." + tag, tid != "" and String(o.get("trouble", "")) == tid and _card().contains(String(o.get("said", "~")).left(30)) \
		and p.purse() - purse0 == int(o.get("money", 0)) and p.tick() - tick0 >= int(o.get("hours", 0)) * 60 - 15 and String(rec["choice"]) == pick and int(rec["regard"]) != 0,
		"the trouble has a choice, and it costs and pays what the button said", "%s -> %s: purse %+d, clock +%d min, regard %d | %s" % [tid, pick, p.purse() - purse0, p.tick() - tick0, int(rec["regard"]), String(o.get("said", ""))])
	await p.press_card("ask:back")
	await p.press_card("ask:trouble")
	await p.frames(4)
	_gate("VW4b." + tag, not str(p.card_ids()).contains("do:"), "then the town asks nothing new for some days", _card().left(160))
	await p.close_all()
	return {"who": who, "hello": hello, "pages": pages, "trouble": trouble, "tid": tid, "pick": pick}


func _run() -> void:
	# The trip that builds the valley anew as another town is the old valley's: with the country on a road leads to a real town of the same world
	# (test_town_towns_journey, test_wild_country_*), and nobody is moved. So these rows are of a journey without the country.
	OS.set_environment("REALM_REGION", "0")
	_data_checks()
	p = QP.new(self, "y_villages")
	var booted: bool = await p.boot(true)
	if not booted:
		_gate("VW0", false, "New Journey through the wizard by clicks boots the valley")
		_end()
		return
	v = p.v
	for a: ValleyResidents.Agent in v.ai_director.residents.agents:
		home_names.append(a.speaker)
	for cid: String in v.session.progression.companion_party.catalog:
		home_names.append(String((v.session.progression.companion_party.catalog[cid] as Dictionary).get("name", cid)))
	await p.close_all()
	await p.frames(120)
	var hour0 := ValleyOrientation.visible_minute(v) % 1440
	var home0 := await _survey()
	_gate("VW0", not AwayTown.is_away(v) and (home0["waiting"] as Array).size() > 0 and not _of_home(home0).is_empty() and ValleyVillages.entry(v).is_empty(),
		"at home the home town's people are met and no elder", "%d names, waiting %s, %d prompts" % [home_names.size(), str(home0["waiting"]), (home0["words"] as Dictionary).size()])
	var rt := ValleyRoadTravel.of(v)
	var why := rt.roads_shut()
	rt.rebuild_trips = true
	_gate("VW12", why != "" and rt.roads_shut() == "", "today the roads are shut while the country is off; opened here by the developer's switch", why)
	# One of them joins him first (his terms are another test's: the asking is by code), to see him come along.
	var cl := ValleyLife.of(v).provider("companions") as ValleyCompanionLife
	var joined := bool(cl.try_recruit(v, "comp_maren").get("ok", false))
	home_names.erase("Sister Maren")
	(home0["waiting"] as Array).erase("comp_maren")
	await p.frames(150)
	var got := {}
	for leg: Array in [["a", 1, ["measure", "keep"]], ["b", 3, ["days", "row"]]]:
		var tag := String(leg[0])
		var said := await _take_road(int(leg[1]))
		var sid := v.session.active_settlement_id
		var e := ValleyVillages.entry(v)
		var vars := ValleyVillages.vars_of(v)
		var arrive := ValleyVillages.fill(String((e.get("arrive", {}) as Dictionary).get(String(vars.get("state", "")), "~")), vars)
		_gate("VW1." + tag, AwayTown.is_away(v) and said.contains(arrive), "the road brings him to another town, in its own words",
			"%s (%s, %s) %s: %s" % [vars.get("town", ""), AwayTown.town_key(v), vars.get("state", ""), p.clock_str(), arrive])
		var s := await _survey()
		var bad := _of_home(s)
		_gate("VW2." + tag, (s["people"] as Array).size() == home0["people"].size() and bad.is_empty() and String(ValleyMounts.of(v).prompt_for(0)) == "" and v._last_district_name.contains("Belorgard") == false,
			"nobody of the home town stands there or is on the HUD", "met %s | there: %s | %d prompts | '%s'" % [str(bad), ", ".join((s["people"] as Array).slice(0, 6)), (s["words"] as Dictionary).size(), v._last_district_name])
		_gate("VW2c." + tag, joined and _follower_m() < 25.0, "who travels with him has come along", "Sister Maren %.0f m from him" % _follower_m())
		if tag == "a":
			print("  prompts there: ", (s["words"] as Dictionary).keys())
		var m := await _meet(tag, leg[2])
		m["people_there"] = s["people"]
		got[tag] = m
		if tag == "b":                              # the morning: people are out of doors
			var talk := await _talk()
			_gate("VW2d." + tag, bool(talk["shut"]) and String(talk["who"]) != "" and String(talk["who"]) in (s["people"] as Array) and not String(talk["said"]).contains("Belorgard"),
				"somebody of that town talks and speaks of that town, and Esc leaves the talk", str(talk).left(420))
		if tag == "a":
			var rec: Dictionary = VillagesLog.of(v.session).town(0, sid).duplicate()
			await p.key("F5")
			await p.frames(30)
			VillagesLog.of(v.session).answer(0, sid, "gone", "gone", 0, -4)
			await p.key("F9")
			await p.frames(90)
			var again: Array[String] = []
			for a: ValleyResidents.Agent in v.ai_director.residents.agents:
				again.append(a.speaker)
			_gate("VW5", VillagesLog.of(v.session).town(0, sid) == rec and v.session.active_settlement_id == sid and again == s["people"],
				"F5 and F9: the answer, the town and its people are as saved", "%s | %s" % [str(VillagesLog.of(v.session).town(0, sid)), str(rec)])
			# the old rule planted back on this ground: the same survey must find Belorgard's people
			AwayTown.planted_off = true
			v._mount_ai_stack()
			await p.frames(90)
			var old := _of_home(await _survey())
			_gate("VW9", old.size() >= 15, "with the old rule planted back the same survey finds the home town's people", "%d: %s" % [old.size(), ", ".join(old.slice(0, 12))])
			AwayTown.planted_off = false
			v._mount_ai_stack()
			await p.frames(90)
	var a: Dictionary = got["a"]
	var b: Dictionary = got["b"]
	var shared: Array[String] = []
	for who: String in a.get("people_there", []):
		if who in (b.get("people_there", []) as Array):
			shared.append(who)
	_gate("VW6", not a.get("pages", {}).is_empty() and not b.get("pages", {}).is_empty() and a["who"] != b["who"] and shared.is_empty() \
		and a["trouble"] != b["trouble"] and a["pages"]["people"] != b["pages"]["people"] and a["pages"]["trade"] != b["pages"]["trade"],
		"two towns: other people, other words", "%s / %s, shared %s | %s | %s" % [a.get("who"), b.get("who"), str(shared), String(a.get("trouble", "")).left(140), String(b.get("trouble", "")).left(140)])
	await _take_road(0)
	await p.frames(120)
	# At the hour of the first look: whoever has a house of their own sleeps in it by night (ValleyHomes.sleeps_at_home).
	var late: Array = (await _survey())["waiting"]
	var came: String = p.clock_str()
	var abed: Array = (home0["waiting"] as Array).filter(func(cid: String) -> bool: return ValleyHomes.sleeps_at_home(v, cid))
	var up: Array = (home0["waiting"] as Array).filter(func(cid: String) -> bool: return cid not in abed)
	ValleyLawLife.pass_minutes(v, posmod(hour0 - ValleyOrientation.visible_minute(v), 1440))
	await p.frames(120)
	var home1 := await _survey()
	print("INFO VW7: he comes home at %s, waiting %s; at %s, the hour he left: %s; before %s" % [came, late, p.clock_str(), home1["waiting"], home0["waiting"]])
	var back: Array[String] = []
	for who: String in home0["people"]:
		if not (who in home1["people"]):
			back.append(who)
	_gate("VW7", not AwayTown.is_away(v) and back.is_empty() and late == up and home1["waiting"] == home0["waiting"] and _villages().interact_candidates(v, Vector3(-33, 0, 6), Vector3.FORWARD).is_empty(),
		"home again: at the hour he left its people are back in place, whoever is not in bed waits when he comes, and the elder is gone", "missing %s, waiting %s; when he came %s, in bed %s" % [str(back), str(home1["waiting"]), str(late), str(abed)])
	# Two days go by (the clock run on by code; everything else by keys), then the first town again by the road.
	ValleyLawLife.pass_minutes(v, 2 * 1440 - (p.tick() % 1440) + 8 * 60)
	await p.frames(30)
	await _take_road(1)
	var pv := _villages()
	var who2 := String(ValleyVillages.elder(v).get("name", "?"))
	var near2 := await _walk_to_prompt(pv.post_pos(v), who2)
	await p.key("E")
	await p.frames(6)
	var e2 := ValleyVillages.entry(v)
	var c2 := ValleyVillages.choice_by_id(ValleyVillages.trouble_by_id(e2, String(a.get("tid", ""))), String(a.get("pick", "")))
	var later := ValleyVillages.fill(String(c2.get("later", "~")), ValleyVillages.vars_of(v))
	var first: String = _card()
	await p.close_all()
	await p.frames(10)
	await p.key("E")
	await p.frames(6)
	_gate("VW8", near2 and who2 == String(a.get("who", "")) and first.contains(later) and not _card().contains(later),
		"some days on the same person tells what came of it, once", first.left(300))
	await p.close_all()
	# A hungry town, by code: this valley has bread, so the famine's own trouble is put first in the words and answered.
	var real: Dictionary = ValleyVillages.doc()
	var hungry := real.duplicate(true)
	var tk := AwayTown.town_key(v)
	var fam: Array = (hungry["towns"][tk]["troubles"] as Array).filter(func(d: Dictionary) -> bool: return String(d["when"]) == "famine")
	(fam[0] as Dictionary)["when"] = "any"
	hungry["towns"][tk]["troubles"] = fam
	ValleyVillages._doc = hungry
	var rec2: Dictionary = VillagesLog.of(v.session).town(0, v.session.active_settlement_id)
	rec2["day"] = -1
	var gc: Dictionary = (fam[0]["choices"] as Array)[0]
	var no0 := _villages().why_not(v.session, 0, gc)
	v.session.surfaces.credit_goods(0, &"grain", 2 - v.session.surfaces.goods_of(0, &"grain"))
	var food0 := float(ValleyVillages.row_of(v.session, v.session.active_settlement_id).get("food_security", 0.0))
	var o2 := _villages().answer(v, String(fam[0]["id"]), String(gc["id"]))
	v.session.chronicle.call(&"run_to_tick", p.chron() + 1)
	_gate("VW11", no0 != "" and bool(o2.get("deed", false)) and v.session.surfaces.goods_of(0, &"grain") == 0 and _villages().answer(v, String(fam[0]["id"]), String(gc["id"])).is_empty(),
		"grain given in a famine leaves the pack, is the Chronicle's own relief, and is given once", "without grain: '%s' | %s | food %.3f -> %.3f" % [no0, str(o2), food0, float(ValleyVillages.row_of(v.session, v.session.active_settlement_id).get("food_security", 0.0))])
	ValleyVillages._doc = real
	await p.frames(10)
	_gate("VW10", p.trap.count == 0, "no SCRIPT ERROR", str(p.trap.lines.slice(0, 6)))
	_end()


func _end() -> void:
	print("test_onward_villages: %d/%d passed" % [checks - fails, checks])
	if p != null and p.v != null:
		await p.finish()
	quit(1 if fails > 0 else 0)

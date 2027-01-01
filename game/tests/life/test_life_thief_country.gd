extends SceneTree
## A thief's day in the country (cloud X, docs/cloud/x/thief.md), from New Journey, the near country, by keys and card buttons (life_country.gd says what
## is staged: the hours). It prints every line he is told, with the hour, and what is kept against him: read it, it is a story.
##   TH1  by day before eyes: named, charged, the watch comes, says what for
##   TH2  he resists and runs: it is on the sheet, the watchman loses him, nobody follows out of the town
##   TH3  the next place on the same day knows nothing; a day later some of its people and the road speak of a thief, without a name
##   TH4  back in the town: asked for again, its keepers cold; paid, the matter is closed and the next town has nothing to tell
##   TH5  by night the stalls are packed up: nobody's coppers lie about
##   TH6  a shutter forced unseen is talked of in the morning, by nobody's name; seen, it is charged like any theft
##   TH7  a curfew of that town is kept by that town's watch: first a lantern and a word, then the card, whose answer ends it
##   TH8  a second theft, and a week away: the bounty has worn off, but whom he robbed serves him with an eye on his hands, and no witness says he paid
##   godot --headless --path game --script res://tests/life/test_life_thief_country.gd [-- seed=1] [-- season]

const LC := preload("res://tests/life/life_country.gd")

var c: RefCounted = null
var town: Dictionary = {}
var next: Dictionary = {}
var told: Array = []                 # every line the player was shown
var heard: Array = []                # [kind, line] of the last round of talk
var cold := {}                       # how the stallkeepers met him then


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _slot() -> int:
	return c.v.local_slot


func say(what: String) -> void:
	print("  [d%d %02d:%02d] %s" % [c.tick() / 1440, int(c.hour()), int(fposmod(c.hour(), 1.0) * 60.0), what])


func head(t: String) -> void:
	print("\n== %s" % t)


func state(where: String) -> void:
	var law: ValleyLaw = c.law()
	var g: Dictionary = c.v.session.deeds.arrest_goal(_slot())
	say("%s | charges %s, asked here %d | bounty %d | warrant %s | purse %d" % [where, str(law.open_charges(_slot()).map(func(ch: Dictionary) -> String: return law.charge_line(ch))),
		law.charges_here(_slot()).size(), law.bounty(_slot()), "%s (here %s)" % [g.get("guard_name", "?"), g.get("here", "?")] if not g.is_empty() else "none", c.purse()])


## What twenty of the place say of it when he greets them: only the lines about his crime, and how the keepers meet him.
func talk(rec: Dictionary) -> void:
	var tk := SettlementTalk.of(c.v)
	var tw: SettlementCrowd.Town = c.life().towns_of(c.v).town(int(rec["settlement_id"]))
	var kinds := {}
	var lines: Array = []
	heard = []
	var n := 0
	for i in range(0, tw.agents.size(), maxi(1, tw.agents.size() / 20)):
		var r: Dictionary = tk.talk_to_key(tw.agents[i].key)
		tk.close()
		n += 1
		for l: Dictionary in r.get("lines", []):
			var k := String(l.get("kind", ""))
			if k in ["witness", "deed", "remember", "news"]:
				kinds[k] = int(kinds.get(k, 0)) + 1
				heard.append([k, String(l["text"])])
				if k != "news" and lines.size() < 9:
					lines.append("%s: %s" % [k, l["text"]])
	say("of %d people in %s: %s %s" % [n, rec["name"], str(kinds), str(lines)])
	var manners := {}
	var how := ""
	for pt: Dictionary in SettlementServices.points_of(SettlementServices.design_of(c.v), SettlementServices.kit_of(c.v)):
		if String(pt["kind"]) == "stall" and String(pt["settlement"]) == String(rec["id"]) and String(pt["seller"]) != "":
			var m := String(c.life().towns_of(c.v).seller_manner(pt)["manner"])
			manners[m] = int(manners.get(m, 0)) + 1
			if m != "" and how == "":
				how = "%s: %s" % [pt["seller"], c.life().towns_of(c.v).seller_manner(pt)["line"]]
	cold = manners
	say("its stallkeepers meet him so: %s %s" % [str(manners), how])


## Whether one of voices.json's "remember" rows of `kind` was among what he heard.
func spoke_of(kind: String, word: String) -> bool:
	return (SettlementVoice.doc()["remember"] as Array).any(func(r: Dictionary) -> bool: return String(r["kind"]) == kind and heard.any(func(h: Array) -> bool:
		return (word == "" or String(h[1]).contains(word)) and String(h[1]).similarity(String(r["t"])) > 0.45))


## What the first of the road's people near him has for news (by the road's own call, not by walking up to them).
func road() -> String:
	var rl := ValleyLife.of(c.v).provider("roadlife") as RoadLife
	var near: Array = rl.parties_near(c.v, c.v.player_actor.global_position, 2000.0) if rl != null else []
	# The eight nearest, not the one: since the villages have matters of their own (batch 9) the first he meets may well tell of those.
	var said := PackedStringArray()
	for p: Dictionary in near.slice(0, 8):
		said.append(rl._news(c.v, p, rl.vars_of(p)))
	say("on the road (%d parties): %s" % [near.size(), " | ".join(said)])
	return " | ".join(said)


## The realm's own watch asks by the curfew's law whoever is abroad after the bell ("Which have you?", RealmLawLife): he pays its fine, as who
## has no light does. Left unanswered the card lay before every stall and door until he was asked again a week later.
func horn() -> void:
	var ids: PackedStringArray = c.D.card_ids()
	if "light" in ids and "walk" in ids:
		for id: String in ["light", "pay", "home"]:
			if await c.D.click(id):
				say("THE REALM'S CURFEW: he answers '%s'" % id)
				break
		await c.seconds(0.5)


## One theft at a stall of `rec`: the one with most (or, `quiet`, fewest) people about.
func steal(rec: Dictionary, quiet := false) -> bool:
	var eyes: Array = c.life().towns_of(c.v).observers(c.v.session.deeds.ensure())
	var rows: Array = []
	for pt: Dictionary in SettlementServices.points_of(SettlementServices.design_of(c.v), SettlementServices.kit_of(c.v)):
		if String(pt["kind"]) == "stall" and String(pt["settlement"]) == String(rec["id"]) and String(pt["seller"]) != "":
			var n := eyes.filter(func(o: Dictionary) -> bool: return Vector2(o.pos.x - pt["pos"].x, o.pos.z - pt["pos"].z).length() < 14.0).size()
			rows.append([n if quiet else -n, rows.size(), pt])
	rows.sort()
	for r: Array in rows.slice(0, 5 if quiet else 14):
		var seq: int = c.v.session.deeds.next_seq()
		await c.walk_and_press(r[2]["pos"], 1.0)
		if "walk" in c.D.card_ids():
			await horn()
			await c.walk_and_press(r[2]["pos"], 1.0)
		var ids := Array(c.D.card_ids())
		var ok: bool = await c.D.click("steal")
		await c.D.frames(6)
		c.D.LJ.StallHand.shut(c.v)
		SettlementServices.of(c.v).close_card()
		if ok and c.v.session.deeds.next_seq() != seq:
			var last: Dictionary = (c.v.session.deeds.log as Array).back()
			say("STOLE at %s's stall, %d people within 14 m; seen by %d, cries %s, coin %s" % [r[2]["seller"], absi(int(r[0])), (last.get("witnesses", []) as Array).size(), last.get("cries", "-"), last.get("coin", "-")])
			return true
		say("no theft at %s: card %s" % [r[2]["seller"], str(ids)])
		await c.D.click("leave")
	return false


## Waits up to `s` seconds for the watch's card; how long it took, -1 when nobody came.
func watch_comes(s: float) -> float:
	var t := 0.0
	while t < s:
		if "arrest:jail" in c.D.card_ids():
			say("THE WATCH after %.0f s: %s | %s" % [t, c.card_text().left(420), str(c.D.card_ids())])
			return t
		await c.seconds(0.5)
		t += 0.5
	say("nobody came in %.0f s" % s)
	return -1.0


func days(n: int) -> void:
	for _i in n:
		ValleyLawLife.pass_minutes(c.v, 1440)
		await c.D.frames(3)


func _run() -> void:
	var seed_v := 1
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_v = int(a.trim_prefix("seed="))
	c = LC.new()
	if not c.gate("TH0", await c.boot_seed(self, "thief_day", seed_v, {}), "New Journey with the near country"):
		quit(await c.end("LIFE THIEF COUNTRY"))
		return
	c.v.hud.shown_hook = func(t: String) -> void:
		told.append(t)
		say("TOLD: %s" % t)
	var recs: Array = SettlementServices.design_of(c.v).settlement_recs.duplicate()
	recs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["buildings"] as Array).size() > (b["buildings"] as Array).size())
	town = recs[0]
	next = recs[1]
	var law: ValleyLaw = c.law()
	print("seed %d: town %s (%s, %d houses), next %s (%s); realms %d and %d" % [seed_v, town["name"], town["tier"], town["buildings"].size(), next["name"], next["tier"],
		law.realm_of(int(town["settlement_id"])), law.realm_of(int(next["settlement_id"]))])

	var slot := _slot()
	var charges := func() -> int: return law.open_charges(slot).size()

	head("1 by day, before eyes; he stands there")
	await c.pass_to_hour(11.0)
	await c.into(town)
	var did := await steal(town)
	state("right after")
	var n1: int = charges.call()
	var came := await watch_comes(150.0)
	c.gate("TH1", did and n1 == 1 and came >= 0.0, "seen, named and charged; the watch comes", "%d charges, after %.0f s" % [n1, came])
	if came >= 0.0:
		await c.D.click("arrest:resist")
		await c.seconds(1.0)
	state("after resisting")

	head("2 he runs for it, out of the town")
	var n2: int = charges.call()
	var p0: Vector2 = town["pos"]
	var away: Vector2 = (Vector2(next["pos"]) - p0).normalized()
	await c.go(p0 + away * 300.0)
	state("300 m out")
	var after := await watch_comes(20.0)
	c.gate("TH2", n2 == 2 and after < 0.0 and law.charges_here(slot).is_empty(), "resisting is on the sheet; out of the town nobody follows", "%d charges" % n2)

	head("3 the next place, the same day, and a day later")
	await c.into(next)
	await talk(next)
	var early := spoke_of("afar", String(town["name"]))
	await c.pass_to_hour(9.0)
	await c.pass_to_hour(11.0)
	state("in %s" % next["name"])
	await talk(next)
	var later := spoke_of("afar", String(town["name"]))
	var same_realm := law.realm_of(int(town["settlement_id"])) == law.realm_of(int(next["settlement_id"]))
	if await watch_comes(45.0) >= 0.0:
		await c.D.click("arrest:resist")          # the realm's own watch asks for him here too
	await c.go((Vector2(next["pos"]) + p0) * 0.5)
	var on_road := road()
	c.gate("TH3", not early and later and on_road.contains(String(town["name"])), "a day later the next place and the road speak of a thief", "the same day %s, a day later %s; same realm %s; road: %s" % [early, later, same_realm, on_road])

	head("4 back in the town where he did it")
	await c.into(town)
	state("in %s" % town["name"])
	await talk(town)
	var meets := cold.duplicate()
	var paid := false
	if await watch_comes(120.0) >= 0.0:
		paid = await c.D.click("arrest:pay")
		await c.seconds(1.0)
	state("after the watch")
	await talk(town)
	var mem := TownMemory.of(c.v.session)
	c.gate("TH4", int(meets.get("refuse", 0)) + int(meets.get("dear", 0)) + int(meets.get("warn", 0)) > 0 and paid and law.charges_here(slot).is_empty() and int(cold.get("refuse", 0)) + int(cold.get("dear", 0)) == 0
		and (same_realm or mem.made_good(slot, int(town["settlement_id"]))), "asked for and met coldly; paid, it is closed", "%s, then %s" % [str(meets), str(cold)])

	head("5 by night")
	await c.pass_to_hour(23.0)
	var purse0: int = c.purse()
	var got := await steal(town, true)
	c.gate("TH5", not got or c.purse() - purse0 <= 20, "the stalls are packed up", "stole %s, %d coppers" % [got, c.purse() - purse0])
	var before: int = charges.call()
	var forced := ""
	var tried := 0
	for b: Dictionary in c.tl().businesses(c.v):
		if String(b["sid"]) != "s%d" % int(town["settlement_id"]) or c.tl().is_open_now(c.v, b) or tried >= 6 or forced != "":
			continue
		tried += 1
		await c.D.go_to(b)
		await horn()
		await c.D.press(&"interact")
		await c.D.frames(3)
		if "act:break_in" in c.D.card_ids():
			var n := told.size()
			await c.D.click("act:break_in")
			# Since the locks (cloud X, ledger A30) the row opens the lock's own card and throws no die: he breaks it and takes what is there.
			# Broken before eyes and then emptied are two deeds, told one by one: the taking is asked about below, when it came to that.
			await c.D.click("locks:break")
			await c.D.frames(6)
			if "locks:take" in c.D.card_ids():
				n = told.size()
				await c.D.click("locks:take")
				await c.D.frames(6)
			forced = c.card_text().get_slice(" |", 0)
			say("he forces the shutter: %s" % c.card_text().left(400))
			c.gate("TH6a", told.slice(n).filter(func(t: String) -> bool: return t.contains("cries") or t.contains("Nobody saw you") or t.contains(" saw you")).size() == 1, "one deed is told once", str(told.slice(n)))
		await c.D.click("leave")
	var seen: bool = charges.call() > before
	state("after the shutter")
	await watch_comes(30.0)
	if "arrest:pay" in c.D.card_ids():
		await c.D.click("arrest:pay")

	head("6 the next morning")
	await c.pass_to_hour(9.5)
	state("morning")
	await talk(town)
	var loss := (mem.town(slot, int(town["settlement_id"])).get(TownMemory.ALL, {}) as Dictionary).has("loss")
	c.gate("TH6", forced != "" and (seen or loss and spoke_of("loss", "")), "a forced shutter is charged, or talked of in the morning without a name", "%s: seen %s, a loss %s" % [forced, seen, loss])
	if await watch_comes(60.0) >= 0.0:
		await c.D.click("arrest:pay")

	head("7 a curfew in this town (STAGED: its troubles)")
	c.law().answer_all(slot)      # STAGED: what the shutter left on the sheet is paid; the watch is after a wanted man for that, not for the hour
	await c.pass_to_hour(18.0)
	(ValleyNight.state(c.v.session) as Dictionary)["curfew"] = {}
	(ValleyNight.state(c.v.session) as Dictionary)["curfew_over"] = -1
	ValleyNight.step_curfew(c.v.session, ["unrest"], c.tick(), int(town["settlement_id"]))
	RealmLawBook.of(c.v.session).pins = {0: ["open_market"]}      # STAGED: the realm has no curfew of its own, whose card would come up first (test_curfew_country)
	await c.pass_to_hour(22.5)
	c.v.set_live_weather("clear")                                  # STAGED: in fog the watchman may lose him, and rightly
	var at_square: Vector2 = town["arrival"] if town.get("arrival") is Vector2 else p0
	await c.go(p0)
	var night := ValleyNightLife.of(c.v)
	var word := ""
	var waited := 0.0
	var n7 := told.size()
	while waited < 200.0 and night.mode != "card":
		await c.seconds(0.5)
		await horn()
		waited += 0.5
		if waited > 120.0 and waited < 120.6 and night.mode == "":
			await c.go(at_square)
	word = str(told.slice(n7)).left(300)
	say("the night's watch: mode %s after %.0f s | %s" % [night.mode, waited, c.card_text().left(300)])
	var carded: bool = night.mode == "card" and "go" in c.D.card_ids()
	var p1: int = c.purse()
	await c.D.click("fine")
	await c.seconds(1.0)
	c.gate("TH7", carded and night.mode == "" and c.purse() < p1 and night.last_stop == "fine" and told.slice(n7).any(func(t: String) -> bool: return t.contains(" of the watch")), "the town's own watch keeps its curfew, with a word first",
		"after %.0f s, %s, told %s" % [waited, night.last_stop, word])

	head("8 once more before eyes, then away for a week")
	await c.pass_to_hour(11.0)
	await steal(town)
	state("right after")
	await c.go(p0 + away * 300.0)
	await days(7)
	await c.into(town)
	state("a week later")
	await talk(town)
	c.gate("TH8", law.charges_here(slot).is_empty() and int(cold.get("warn", 0)) >= 1 and not heard.any(func(h: Array) -> bool: return String(h[0]) == "witness" and (String(h[1]).contains("answered for it") or String(h[1]).contains("It is paid now"))),
		"the bounty has worn off; whom he robbed has not forgotten", str(cold))
	if OS.get_cmdline_user_args().has("season"):
		head("9 a season later")
		await c.go(p0 + away * 300.0)
		await days(83)
		await c.into(town)
		state("a season later")
		await talk(town)
	quit(await c.end("LIFE THIEF COUNTRY"))

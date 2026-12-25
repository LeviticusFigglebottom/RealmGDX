extends SceneTree
## The talk of the country's three places in the running game (QA AUDIT_9 point 3; docs/cloud/x/voices.md). New Journey, seed 1, the near
## country: he runs into each place and talks with twenty of its people on two days, by the same path as the interact key.
##   TV1  what each says of their own accord is said once a day in the place, and not first again the next day
##   TV2  one in three names a shop, a town or a wild place that is there
##   TV3  no child speaks of prices, harvests or proclamations
##   TV4  after F5 and F9 they still have something to say
## It prints every sentence, and how often a greeting came twice.
##   godot --headless --path game --script res://tests/life/test_town_voices_live.gd

const LC := preload("res://tests/life/life_country.gd")
const ASKED := 20

var c: RefCounted = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _run() -> void:
	c = LC.new()
	if not c.gate("TV0", await c.boot_seed(self, "town_voices", 1, {}), "New Journey with the near country"):
		quit(await c.end("TOWN VOICES"))
		return
	var twice: Array = []
	var few: Array = []
	var grown: Array = []
	var places := 0
	var heard := 0
	var greets := {}
	var greet_twice := 0
	for rec: Dictionary in SettlementServices.design_of(c.v).settlement_recs:
		await c.pass_to_hour(10.0)
		await c.into(rec)
		var before := {}
		var n_place := 0
		for day in 2:
			if day == 1:
				await c.pass_to_hour(9.0)
				await c.pass_to_hour(10.0)
			var talk := SettlementTalk.of(c.v)
			var tw: SettlementCrowd.Town = null
			for t: SettlementCrowd.Town in talk.crowd().towns:
				if String(t.rec["id"]) == String(rec["id"]):
					tw = t
			var said := {}
			var see := 0
			var n := 0
			var step := maxi(1, tw.agents.size() / ASKED)
			for i in range(0, tw.agents.size(), step):
				var a: SettlementCrowd.Agent = tw.agents[i]
				if n >= ASKED:
					break
				var r: Dictionary = talk.talk_to_key(a.key)
				if r.is_empty():
					continue
				n += 1
				heard += 1
				var own := ""
				for l: Dictionary in r.get("lines", []):
					var text := String(l.get("text", ""))
					if String(l.get("kind", "")) == "place":
						own = text
					elif String(l.get("kind", "")) == "greet":
						greet_twice += int(greets.has(text))
						greets[text] = true
					if a.age == "child" and String(l.get("kind", "")) in ["town", "news"]:
						grown.append(text)
				talk.close()
				if own == "" or said.has(own) or String(before.get(a.key, "")) == own:
					twice.append("%s day %d: %s: %s" % [rec["name"], day, a.name, own])
				said[own] = true
				before[a.key] = own
				see += int(_names_somewhere(own, String(rec["name"]), talk, tw))
				print("  %s | day %d | %s (%s, %s): %s" % [rec["name"], day, a.name, a.age, a.r["role"], own])
			n_place = maxi(n_place, n)
			if see * 3 < n:
				few.append("%s day %d: %d of %d" % [rec["name"], day, see, n])
		places += int(n_place >= 8)
	c.gate("TV1", places == 3 and twice.is_empty(), "in %d places each says a thing of their own, once a day" % places, str(twice.slice(0, 5)))
	c.gate("TV2", few.is_empty(), "one in three names something one can go and see", str(few))
	c.gate("TV3", grown.is_empty(), "no child talks like an alderman", str(grown.slice(0, 4)))
	await c.save_load()
	await c.seconds(2.0)
	var again := SettlementTalk.of(c.v)
	var after := 0
	for t2: SettlementCrowd.Town in (again.crowd().towns if again != null and again.crowd() != null else []):
		for a2: SettlementCrowd.Agent in t2.agents.slice(0, 3):
			after += int((again.talk_to_key(a2.key).get("lines", []) as Array).any(func(l: Dictionary) -> bool: return String(l.get("kind", "")) == "place"))
			again.close()
	c.gate("TV4", after >= 3, "after F5 and F9 they still have something to say", str(after))
	print("  %d talks; %d greetings came a second time" % [heard, greet_twice])
	quit(await c.end("TOWN VOICES"))


## Whether `text` names a shop of the place, a neighbour town or a wild place, by the very lists the town has.
func _names_somewhere(text: String, _place: String, talk: SettlementTalk, tw: SettlementCrowd.Town) -> bool:
	var f: Dictionary = ((talk.book(tw).get("voice", {}) as Dictionary).get("facts", {}) as Dictionary)
	for g: Array in [["shops", "shop"], ["near", "near"], ["wild", "wild"]]:
		for x: Dictionary in f.get(g[0], []):
			if text.to_lower().contains(String(x[g[1]]).to_lower()):
				return true
	return false

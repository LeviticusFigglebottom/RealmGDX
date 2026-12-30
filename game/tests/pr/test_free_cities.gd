extends SceneTree
## Cloud PR gate: "Free Cities" is met in the first hour and has moved by day three. New Journey by its buttons, seed 1 (whose
## home belonged to a Kingdom until the monarchy left the preset's mix), played by held keys, E and clicks to the hearing.
##   FC01 a free city or a council rules his town, and nobody in it is a tyrant or a usurper: the seat's villain (if the ruler is
##        one) is a syndic, the plotter a guild master, each a living notable of the realm; nobody else holds those places
##   FC02 of the first eight townsfolk he speaks to three or more name a guild of the quarrel, unasked (those who sell greet as sellers first)
##   FC03 the notice board, opened by E, has the quarrel at its head; the button takes it up and the journal has it
##   FC04 the guild master sits at his table in the town (E answers), and his goods are dearer at the stall for it
##   FC05 the roads: toll clerks, rival carters and factors are drawn and beasts less than in The Old Empire; the same rules set by
##        hand give the same roads, and half the rules half of it; The Old Empire's weights are what they were
##   FC06 played by keys: both heads heard, a broker's table, the third man's offer, the hearing by day three, one quick save
##        and load on the way; the journal settles it, the board proclaims it, the good's price at the stall has moved, his
##        standing with the realm too
##   FC07 told afterwards: the townsfolk speak of how it ended
##   FC08 left alone it is settled on the third day without him, and a refused lead is not offered again
##   FC09 planted fault: the same world with a crown over it, or with few guilds, has no quarrel; without the preset's rules the
##        roads are The Old Empire's
##   FC11 sixty seeds: each of the three quarrels is met, and the hearing's odds are as the card says
##   FC12 the day after is not empty: the map names who is looking for him, and he hears the morning's word there, once
##   FC10 0 SCRIPT ERROR
##   godot --headless --path game --script res://tests/pr/test_free_cities.gd   (exit = failures)
##   --planted: the line asks for nothing of the world and hangs on no board (FC03 and FC09 must fail)

const U := preload("res://people/tests/t_util.gd")
const SP := preload("res://tests/stories/story_play_lib.gd")
const TITLE := "Two Halls, One Town"
const WANT := ["first_a", "hear", "broker", "supper", "share", "tell", "settle", "name"]
const AVOID := ["no", "later", "side", "other", "give_up", "take", "silent", "without"]
const TRADE_KINDS := ["toll_clerk", "rival_carters", "factor"]
const RULES := {"factions.guilds": "many", "economy.caravan_density": 1.6}

var u: Object


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _weights(ov: Dictionary, gov: String) -> Dictionary:
	var f := {"on_road": 1.0, "beasts_near": 0.6, "road_arterial": 1.0, "caravans_transit": 0.3, "trade_world": TownWorld.trade_level(ov, gov)}
	return WildEncounterDirector.weights(WildEncounterDirector.doc(), f)


## Words the first `n` townsfolk open with.
func _open_words(v: LivingValley, n: int) -> Array:
	var st: Object = v.session.deeds.store
	var pid := int(v.session.deeds.join_slot(v.local_slot))
	var ids: Array = st.persons.keys().filter(func(i: int) -> bool: return i != pid and String(st.token(int(st.persons[i].get("role", 0)))).begins_with("role."))
	ids.sort()
	return ids.slice(0, n).map(func(i: int) -> String:
		return " ".join(PackedStringArray((v.session.deeds.dialogue.choose(pid, i, "open") as Dictionary).get("lines", []).map(func(l: Dictionary) -> String: return String(l.get("text", ""))))))


func _realm(v: LivingValley) -> Dictionary:
	return StoryCast.realm_row(ValleyVillains.snapshot(v.session), int(ValleyVillains.snapshot(v.session)["realm"]))


func _go() -> void:
	u = U.new("free_cities")
	if "--planted" in OS.get_cmdline_user_args():
		var d := StoryEngine.line("halls").duplicate(true)
		d["requires"] = []
		(d["lead"] as Dictionary).erase("notice")
		StoryEngine.inject(d)
	var p := SP.new(self, "free_cities")
	var ok := await p.boot(1, "", KEY_1, true, "free_cities")
	u.check(ok, "FC00 New Journey, Free Cities, by its buttons")
	if not ok:
		quit(u.finish())
		return
	var v: LivingValley = p.v
	await p.idle(2.0)
	await _first_evening(p)
	_roads()
	var alone := StoryEngine.new()
	_alone(v, alone)
	await _played(p)
	var dawn: Dictionary = await p.morning_after("halls", TITLE)
	u.check(bool(dawn["ok"]), "FC12 the day after the hearing somebody comes because of it", dawn)
	u.check(p.trap.count == 0, "FC10 0 SCRIPT ERROR", p.trap.lines)
	await p.finish()
	quit(u.finish())


func _first_evening(p: Variant) -> void:
	var v: LivingValley = p.v
	var e := StoryEngine.of(v.session)
	# FC01 who rules, who the villains are
	var rl := _realm(v)
	var roll := VillainRoll.of(v.session)
	var snap := ValleyVillains.snapshot(v.session)
	var kinds: Array = roll.active_ids().map(func(id: String) -> String: return String(roll.villains[id]["kind"]))
	var real: bool = roll.active_ids().all(func(id: String) -> bool:
		var n := StoryCast.notable(snap, int(roll.villains[id]["person"]))
		return not n.is_empty() and (VillainRoll.role_slot_of(String(roll.villains[id]["kind"])) == "outlaw" or VillainRoll.role_slot_of(String(roll.villains[id]["kind"])) == "cult" or int(n.get("liege", 0)) == int(snap["realm"])))
	u.check(String(rl.get("government", "")) in ["free_city", "council"] and "monopolist" in kinds and not ("tyrant" in kinds) and not ("usurper" in kinds) and real,
		"FC01 no throne, no tyrant: a guild master instead", [rl.get("name", ""), rl.get("government", ""), kinds])
	# FC02 told unasked
	var facts := e.town_facts()
	v.session.deeds.update_town_pressure()
	var said := _open_words(v, 8)
	var told: Array = said.filter(func(t: String) -> bool: return t.contains(String(facts.get("quarrel_a", "?"))) or t.contains(String(facts.get("quarrel_b", "?"))))
	print("  first words: %s" % str(said))
	u.check(String(facts.get("quarrel", "")) == "open" and told.size() >= 3, "FC02 of the first eight he speaks to three or more name the guilds unasked", [facts, told.size(), said[0]])
	# FC03 the board
	await p.close_all()
	await p.go(ValleyDeeds.NOTICE_BOARD_POS, 1.8)
	for _n in 6:
		if p.prompt().to_lower().contains("notice"):
			break
		await p.idle(0.5)
	await p.key(KEY_E)
	await p.frames(8)
	var ids: PackedStringArray = p.card_ids()
	p.step("E at the notice board", "%s %s" % [p.card_line(), str(ids)])
	var top := String(ids[0]) if not ids.is_empty() else ""
	var words := str((p.card_spec().get("choices", []) as Array).slice(0, 1)) if p.card_open() else ""
	if top == "accept:story:halls":
		await p.press_card(top)
	await p.idle(1.5)
	await p.close_all()
	u.check(top == "accept:story:halls" and words.containsn(String(facts["quarrel_a"])) and p.journal_state("halls") == "active", "FC03 the quarrel is the first notice, and is taken up from there", [ids, words, p.journal_state("halls")])
	# FC04 the guild master's table
	var vv: ValleyVillains = ValleyLife.of(v).provider("villains")
	var counter: Array = vv.spots(v).filter(func(s: Dictionary) -> bool: return s["at"] == ValleyVillains.COUNTER_POS)
	var left: float = await p.go(ValleyVillains.COUNTER_POS, 1.6)
	var who := String(roll.villains[roll.live_of("monopolist")]["name"]) if roll.live_of("monopolist") != "" else "?"
	var pr: String = await p.find_prompt(ValleyVillains.COUNTER_POS, who)
	await p.key(KEY_E)
	await p.frames(8)
	var card: String = p.card_line()
	var has: PackedStringArray = p.card_ids()
	p.step("E at the table", "%s %s" % [card, str(has)])
	await p.press_card("lair:talk")
	await p.close_all()
	var m: Dictionary = v.session.surfaces.market.price_mult_bp
	v.session._sync_market_prices_from_chronicle(v.session.active_settlement_id)
	var dear := int(m[&"cloth"])
	var id := roll.live_of("monopolist")
	roll.villains[id]["state"] = "fallen"
	v.session._sync_market_prices_from_chronicle(v.session.active_settlement_id)
	var free := int(m[&"cloth"])
	roll.villains[id]["state"] = "rising"
	v.session._sync_market_prices_from_chronicle(v.session.active_settlement_id)
	u.check(counter.size() == 1 and pr.contains(who) and "lair:talk" in has and not ("lair:fight" in has) and roll.evidence(v.local_slot, id) > 0 and dear > free,
		"FC04 his table answers to E, talk gives evidence, and cloth is dearer for him", [left, pr, has, dear, free])


func _roads() -> void:
	var oe := _weights({}, "monarchy")
	var fc := _weights(RULES, "free_city")
	var own := _weights({"factions.guilds": "many", "economy.caravan_density": 1.6}, "council")
	var half := _weights({}, "free_city")
	var plain := WildEncounterDirector.weights(WildEncounterDirector.doc(), {"on_road": 1.0, "beasts_near": 0.6, "road_arterial": 1.0, "caravans_transit": 0.3})
	var share := func(w: Dictionary, ks: Array) -> float:
		var a := 0.0
		for k: String in w:
			a += float(w[k])
		return ks.reduce(func(s: float, k: String) -> float: return s + float(w[k]), 0.0) / a
	var trade := TRADE_KINDS + ["caravan", "broken_cart"]
	print("  roads: trade share %.2f -> %.2f, beasts %.2f -> %.2f" % [share.call(oe, trade), share.call(fc, trade), share.call(oe, ["beast_on_kill"]), share.call(fc, ["beast_on_kill"])])
	u.check(TRADE_KINDS.all(func(k: String) -> bool: return float(fc[k]) > 0.0 and float(oe[k]) == 0.0) and float(fc["beast_on_kill"]) < 0.5 * float(oe["beast_on_kill"])
		and str(fc) == str(own) and float(half["factor"]) > 0.0 and float(half["factor"]) < float(fc["factor"]) and str(oe) == str(plain),
		"FC05 the roads of a trade land, by its rules", [oe, fc])


## FC08, FC09 on engines of their own: nothing of the played world is touched.
func _alone(v: LivingValley, a: StoryEngine) -> void:
	var snap := ValleyStories.snapshot(v.session)
	var at := func(e: StoryEngine, d: int) -> void:
		var s := snap.duplicate()
		s["day"] = int(snap["day"]) + d
		s["tick"] = int(snap["tick"]) + d * 1440
		e.advance(s)
	a.join(0)
	at.call(a, 0)
	var first := String(a.run_of(0, "halls").get("state", ""))
	at.call(a, 2)
	var run := a.run_of(0, "halls")
	var b := StoryEngine.new()
	b.join(0)
	at.call(b, 0)
	b.choose(0, "halls", "no", {})
	at.call(b, 3)
	a.drain(0)
	var t := StoryEngine.new()              # taken off the board and then forgotten: settled all the same
	t.join(0)
	at.call(t, 0)
	var took := t.take_up(0, "halls") and int(t.board(0)[0]["days"]) == 2
	at.call(t, 2)
	took = took and String(t.run_of(0, "halls").get("ending", "")) == "alone"
	var c := StoryEngine.new()
	c.load_shared_dict(JSON.parse_string(JSON.stringify(a.save_shared_dict())))
	c.from_dict(0, JSON.parse_string(JSON.stringify(a.to_dict(0))))
	u.check(took and first == "lead" and String(run.get("state", "")) == "done" and String(run.get("ending", "")) == "alone" and ValleySurfaces.BASE_PRICES.has(StringName(String(a.good_bp.keys()[0]))) and c.digest() == a.digest()
		and String(b.run_of(0, "halls").get("state", "")) == "refused" and b.board(0).is_empty() and String(a.town_facts().get("quarrel_end", "")) == "alone",
		"FC08 left alone it is settled without him; refused it is over; kept in a save", [first, run.get("ending", ""), a.good_bp, b.run_of(0, "halls").get("state", ""), took, _differ(a, c), b.board(0), a.town_facts()])
	# sixty worlds: each of the three quarrels is met, and a broker with proof is believed about as often as the card says
	var sets := {}
	var won := 0
	for sd in 60:
		var w := StoryEngine.new()
		w.join(0)
		var s2 := snap.duplicate()
		s2["seed"] = 1000 + sd
		s2["tick"] = int(snap["day"]) * 1440 + 600
		w.advance(s2)
		var rn := w.run_of(0, "halls")
		sets[int(rn["set"])] = true
		rn["state"] = "active"
		rn["stage"] = "h8"
		rn["stage_day"] = w.day - 1
		(rn["vars"] as Dictionary).merge({"table": 1, "proof": 1})
		w.choose(0, "halls", "settle", {})
		won += int(String(rn["ending"]) == "peace")
	u.check(sets.size() == 3 and won >= 42 and won <= 59, "FC11 three quarrels, and the odds are as told (0.85)", [sets.keys(), won])
	var crown := snap.duplicate(true)
	for r: Dictionary in crown["realms"]:
		r["government"] = "monarchy"
	var few := snap.duplicate(true)
	few["guilds"] = 2
	var line := StoryEngine.line("halls")
	u.check(StoryEngine.requires_met(snap, line) and not StoryEngine.requires_met(crown, line) and not StoryEngine.requires_met(few, line) and TownWorld.trade_level({}, "monarchy") == 0.0
		and VillainRoll.new().candidate(ValleyVillains.snapshot(v.session).merged({"realms": crown["realms"]}, true), "usurper").get("kind", "usurper") == "usurper",
		"FC09 planted: a crown, or few guilds, and there is no quarrel and no guild master", [crown["realms"].size()])


func _played(p: Variant) -> void:
	var v: LivingValley = p.v
	var before := {"rep": ValleyRankVerbs.of(v.session).rep(v.local_slot).duplicate(true)}
	var good := String(StoryEngine.set_args(StoryEngine.of(v.session).run_of(v.local_slot, "halls")).get("good", "cloth"))
	var r: Dictionary = await p.play_line("halls", TITLE, WANT, AVOID, 40, 2)
	v = p.v
	var e := StoryEngine.of(v.session)
	var run := e.run_of(v.local_slot, "halls")
	var hist: Array = (run.get("history", []) as Array).map(func(h: Array) -> String: return "%s:%s" % [h[1], h[2]])
	print("  halls: %s ending %s %s" % [str(hist), run.get("ending", ""), str(r)])
	var procs: Array = v.session.quest_board.proclamations
	var rep: Dictionary = ValleyRankVerbs.of(v.session).rep(v.local_slot)
	var m: Dictionary = v.session.surfaces.market.price_mult_bp
	v.session._sync_market_prices_from_chronicle(v.session.active_settlement_id)
	var now := int(m[StringName(good)])
	var bp: Dictionary = e.good_bp.duplicate()
	e.good_bp = {}
	v.session._sync_market_prices_from_chronicle(v.session.active_settlement_id)
	var was := int(m[StringName(good)])
	e.good_bp = bp
	v.session._sync_market_prices_from_chronicle(v.session.active_settlement_id)
	u.check(String(run.get("state", "")) == "done" and p.journal_state("halls") == "completed" and ("h8:name" in hist or "h8:settle" in hist) and int(r["days"]) <= 3 and bool(r["saved"]),
		"FC06a played by keys from the first evening to the hearing by the third day, a save and load on the way", [hist, run.get("ending", ""), r])
	var lost: Array = p.lost.filter(func(x: Dictionary) -> bool: return bool(x["due"]))
	u.check(procs.any(func(x: Dictionary) -> bool: return String(x["title"]) == "The council has heard") and now != was and bp.has(good)
		and float(rep.get("standing", 0)) + float(rep.get("fame", 0)) > float((before["rep"] as Dictionary).get("standing", 0)) + float((before["rep"] as Dictionary).get("fame", 0)),
		"FC06b proclaimed on the board, a price moved, his standing risen", [was, now, bp, before["rep"], rep, lost])
	v.session.deeds.update_town_pressure()
	var f := e.town_facts()
	var c: Dictionary = preload("res://dialogue/dialogue_context.gd").bark_ctx(v.session.deeds.store, int(v.session.deeds.store.persons.keys()[1]))
	var says := {}
	for i in 24:
		says[String(v.session.deeds.dialogue.grammar.realise("world.quarrel.settled", c, i, {}))] = true
	u.check(String(f.get("quarrel_end", "")) == String(run.get("ending", "")) and says.size() >= 3 and not says.has(""), "FC07 the town speaks of how it ended", says.keys())


## Where two engines' saves part, a few words of each; "" when they are the same.
static func _differ(a: StoryEngine, b: StoryEngine) -> String:
	var x := RealmRng.canonical_json({"w": a.save_shared_dict(), "s": a.to_dict(0)})
	var y := RealmRng.canonical_json({"w": b.save_shared_dict(), "s": b.to_dict(0)})
	if x == y:
		return ""
	var i := 0
	while i < mini(x.length(), y.length()) and x[i] == y[i]:
		i += 1
	return "%s <> %s" % [x.substr(maxi(0, i - 80), 140), y.substr(maxi(0, i - 80), 140)]

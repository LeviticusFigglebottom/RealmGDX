extends SceneTree
## Cloud SK, the character sheet (docs/cloud/sk/SHEET.md) without a scene: real sessions, one a start, and what each card
## says of them. The words of three heroes are printed (SHEET.md's examples come from the live test's run).
##   SH1  a made-up hero from the forge: his youth, trade, way of fighting and goal in one card; whole; his best skills by name
##        and level; his purse (planted: another drive changes the goal line and nothing else)
##   SH2  a staff-bearer: other words, the magic skill by its own name; no line of a blow's numbers for a hand without a weapon skill
##   SH3  a taken-over merchant: whose life, of which town, whom he answers to; none of the creator's past is told of him
##   SH4  hungry, wounded, wanted and in debt: each said, the wound's cost, the fine's sum (planted: the same man with the needs
##        off is not hungry; the charge answered and the pay settled, the trouble card is {})
##   SH5  no line anywhere holds an abbreviation, a multiplier, a raw id, an unfilled word or a missing key (planted: the old
##        line and five more are each caught)
##   SH6  a second player's card is his own; a player who never joined, and no session at all, answer without a crash
##   SH7  the other theme tells the same lives in its own nouns: every id the first theme has words for has some there
## Run: godot --headless --path game --script res://tests/sk/test_sk_sheet.gd

const STARTS := {
	"smith": {"name": "Osric Tarn", "lifepath": {"raised": "raised.farmstead", "youth": "youth.apprentice", "became": "became.sellsword", "drive": "drive.debt"}, "discipline": "blade"},
	"mage": {"name": "Maud Fenwick", "lifepath": {"raised": "raised.cloister", "youth": "youth.scribe", "became": "became.hedge_witch", "drive": "drive.vow"}, "discipline": "staff"},
}

var checks := 0
var fails := 0
var all_lines: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## What must never stand in a player's line: why, or "" when it is clean.
static func bad(line: String) -> String:
	for rule: Array in [
		["(?i)\\b(AP|Lv|HP|SP|XP|cp|kg|str|dmg|stam|lvl)\\b\\.?", "abbreviation"], ["\\b\\d+(\\.\\d+)?s\\b", "abbreviation"],
		["\\d(\\.\\d+)?\\s*[x×]\\b|\\b[x×]\\s*\\d", "multiplier"], ["\\b[a-z0-9]+_[a-z0-9_]+\\b|\\b[a-z]+\\.[a-z]\\w*", "raw id"],
		["[{}|]|%[sd]|\\[missing|<null>", "unfilled"], ["\\+0\\b|\\(\\+", "signed number"]]:
		if RegEx.create_from_string(rule[0]).search(line) != null:
			return rule[1]
	return "empty" if line.strip_edges() == "" else ""


func _boot(opts: Dictionary) -> ValleySession:
	var s := ValleySession.new()
	var o := {"preset": "old_empire", "seed": 11, "jump_in_year": 2, "player_slots": [0]}
	o.merge(opts, true)
	var r := s.boot(o)
	if not bool(r.get("ok", false)):
		print("INFO boot: ", r.get("error", ""))
	return s


func _made(key: String, more := {}) -> ValleySession:
	var c := CreatorRules.default_creator()
	c.merge((STARTS[key] as Dictionary).duplicate(true), true)
	c = CreatorRules.finalize(c)
	var o := {"creator": c, "background": CreatorJourney.background_with_creator({"id": "x", "archetype": "market_craft", "character_name": c["name"]}, c)}
	o.merge(more, true)
	var s := _boot(o)
	_seed(s, c)
	return s


## The levels a start gives, as the valley's life seeds them (ValleySkillBookLife.seed_start; that one needs the scene).
static func _seed(s: ValleySession, c: Dictionary) -> void:
	var levels := {}
	for k: Variant in ((c.get("derived", {}) as Dictionary).get("skills", {}) as Dictionary):
		var to := String(ValleySkillBookLife.CREATOR_SKILL.get(String(k), ""))
		levels[to] = maxi(int(levels.get(to, 0)), int(c["derived"]["skills"][k]))
	SkillBook.of(s).register_slot(0)
	SkillBook.of(s).seed_slot(0, {"levels": levels})


func _say(tag: String, m: CharacterSheetModel) -> String:
	var out: Array = []
	for c: Dictionary in m.cards():
		print("SHEET %s | %s" % [tag, c["title"]])
		for l: String in c["lines"]:
			print("SHEET %s |   %s" % [tag, l])
			out.append(l)
		out.append(c["title"])
	all_lines.append_array(out)
	return " | ".join(PackedStringArray(out))


func _run() -> void:
	var s := _made("smith")
	var m := CharacterSheetModel.new(s, 0)
	var who := m.who_card()
	var good := m.good_at_card()
	var text := _say("smith", m)
	(s.journey["creator"]["lifepath"] as Dictionary)["drive"] = "drive.kin"
	var other := m.who_card()
	_gate("SH1", who["name"] == "Osric Tarn" and who["trade"] == "Sword for hire" and String(who["origin"]).contains("farm") and String(who["origin"]).contains("smith's apprentice")
		and String(who["way"]).contains("sword and shield") and String(who["goal"]).contains("debt") and m.health_card()["state"] == "whole"
		and (good["skills"] as Array).size() >= 3 and good["skills"][0]["skill"] == "blade" and text.contains("Blades") and text.contains("(level %d)" % int(good["skills"][0]["level"]))
		and not str(good["learning"]).contains("scouting") and int(m.means_card()["funds"]) == s.purse.coin(0) and m.trouble_card().is_empty() and who["goal"] != other["goal"] and who["origin"] == other["origin"],
		"a made-up hero is told in his own words", "best %s, planted goal: %s" % [good["skills"].map(func(r: Dictionary) -> String: return "%s %d" % [r["skill"], r["level"]]), other["goal"]])

	var s2 := _made("mage")
	var m2 := CharacterSheetModel.new(s2, 0)
	m2.body_fn = func() -> Dictionary: return {"hp": 100.0, "max_hp": 100.0, "stamina": 61.0, "max_stamina": 100.0, "family": "", "mods": {}, "will": 40.0, "max_will": 74.0}
	var t2 := _say("mage", m2)
	var ids: Array = (m2.numbers_card()["rows"] as Array).map(func(r: Dictionary) -> String: return r["id"])
	_gate("SH2", t2.contains("staff") and t2.contains("bells of a cloister") and (m2.good_at_card()["skills"] as Array).any(func(r: Dictionary) -> bool: return r["name"] == "Elements")
		and ids == ["will"] and t2.contains("Stamina: 61 of 100") and t2 != text, "a staff-bearer has other words, and only the number that is his", str(ids))

	# A resident of this very world, chosen as the menu's take-over would: a merchant when there is one.
	var tmp := _boot({})
	var pick := {}
	for n: Dictionary in tmp.chronicle.call(&"get_notables", 0):
		if int(n.get("residence", 0)) == tmp.active_settlement_id and (pick.is_empty() or (n["role"] == "merchant" and pick["role"] != "merchant")):
			pick = n
	var liege := ""
	for n: Dictionary in tmp.chronicle.call(&"get_notables", 0):
		if liege == "" and int(n.get("residence", 0)) == tmp.active_settlement_id and int(n["id"]) != int(pick["id"]):
			liege = String(n["name"])
	var c3 := CreatorRules.default_creator()
	c3["name"] = String(pick["name"])
	c3["taken_over"] = {"role": String(pick["role"]), "coin_cp": 450, "skills": {"trade": 24}}
	c3 = CreatorRules.finalize(c3)
	var s3 := _boot({"creator": c3, "adopt_person": int(pick["id"]), "settlement_id": tmp.active_settlement_id, "background": {"id": "t", "archetype": "adopt_notable", "adopt_person": int(pick["id"]),
		"character_name": String(pick["name"]), "takeover": true, "role": String(pick["role"]), "settlement_id": tmp.active_settlement_id,
		"social_ties": [{"person_name": liege, "relation": "liege"}]}})
	_seed(s3, c3)
	var m3 := CharacterSheetModel.new(s3, 0)
	var w3 := m3.who_card()
	var t3 := _say("taken", m3)
	_gate("SH3", bool(w3["taken_over"]) and String(w3["origin"]).contains(String(pick["name"])) and String(w3["origin"]).contains(s3.settlement_name()) and w3["trade"] != ""
		and String(w3["goal"]).contains(liege) and not t3.contains("outsider") and not t3.contains("grew up") and not t3.contains("You came here"), "a taken-over person is told as himself", "%s; role %s" % [w3["origin"], pick["role"]])

	# The hungry, wounded, wanted man: the first hero again, with needs full and a bad month behind him.
	(s.journey["creator"]["lifepath"] as Dictionary)["drive"] = "drive.debt"
	s.player_needs_mode = FullNeedsDiseaseSim.MODE_FULL
	s.livelihoods.needs_disease.set_mode(FullNeedsDiseaseSim.MODE_FULL)
	s.livelihoods.needs_disease.ensure_slot(0)
	var ns: Dictionary = s.livelihoods.needs_disease.state_of(0)
	s.livelihoods.needs_disease._slots[0]["hunger"] = 80.0
	s.journey["defeats"] = [{"slot": 0, "wound": "minor"}, {"slot": 0, "wound": ""}, {"slot": 1, "wound": "maimed"}, {"slot": 0, "wound": "moderate"}]
	m.body_fn = func() -> Dictionary: return {"hp": 20.0, "max_hp": 72.0, "stamina": 40.0, "max_stamina": 100.0, "family": "blade", "pierce": 0.12,
		"mods": {"family": "blade", "stamina_mult": 0.91, "poise_mult": 1.05, "reach_add_m": 0.12}, "breath": 0.8}
	var law := ValleyLaw.of(s)
	var cc := law.cc(0)
	cc.trials.record_crime(0, {"deed_kind": "Theft", "subtype": "", "faction_id": ValleyLaw.JURISDICTION, "bounty_delta": 40, "tick": law.now_tick(), "traced": true, "witness_ids": []})
	var wb := s.ensure_war_band(0)
	wb.members(0).append(wb._make_member(0, "hired", {"wage_cp": 3}, {"name": "Tam Holt"}))
	wb.members(0)[-1]["wage_cp"] = 3
	wb.members(0)[-1]["owed_cp"] = 9
	SpellCraft.of(s)._st(0)["licence_until"] = 0
	var h := m.health_card()
	var tr := m.trouble_card()
	var t4 := _say("wanted", m)
	var ok4: bool = h["state"] == "badly" and h["felt"] == ["famished"] and int(h["wound_cost"]) == 28 and int(h["max_hp"]) == 72 and t4.contains("starving") and t4.contains("28 of your 100") \
		and bool(tr["wanted"]) and t4.contains("theft") and int(tr["settle"]) == 40 and int(tr["owed"][0]["sum"]) == 9 and t4.contains("Tam Holt") \
		and t4.contains("9% less") and t4.contains("5% harder") and t4.contains("12%") and t4.contains("20% slower")
	s.player_needs_mode = NeedsSim.MODE_WET_COLD
	var off: Array = m.health_card()["felt"]
	s.player_needs_mode = FullNeedsDiseaseSim.MODE_FULL
	law.answer_all(0)
	cc.trials.resolve_crimes(0, cc.trials.crimes_by_slot[0].map(func(x: Dictionary) -> int: return int(x.crime_id)))
	cc.trials.wanted_by_slot[0] = false
	cc.trials.bounty_by_slot[0] = 0
	wb.members(0)[-1]["owed_cp"] = 0
	SpellCraft.of(s)._st(0)["licence_until"] = -1
	_gate("SH4", ok4 and off.is_empty() and m.trouble_card().is_empty(), "a hungry, wounded, wanted man in debt is told so",
		"state %s, felt %s, cost %s, trouble %s; planted: felt %s, after %s; %s" % [h["state"], h["felt"], h["wound_cost"], tr, off, m.trouble_card(), ns.keys().size()])

	var dirty: Array = []
	for l: String in all_lines:
		if bad(l) != "":
			dirty.append([bad(l), l])
	var planted := ["AP 12% · Poise 1.05x · Riposte 0.68s · Stamina 0.91x", "Blade · Lv 25", "Your swing costs 0.91x", "You are at became.sellsword", "You hold arming_sword", "[missing:sheet.x]", "Owed {money}"]
	var caught := planted.filter(func(l: String) -> bool: return bad(l) != "")
	_gate("SH5", dirty.is_empty() and all_lines.size() > 40 and caught.size() == planted.size(), "no abbreviation, multiplier, raw id or gap in any line",
		"%d lines, bad: %s; planted caught %d of %d" % [all_lines.size(), dirty, caught.size(), planted.size()])

	var two := _made("smith", {"player_slots": [0, 1], "creator_slots": {"1": CreatorRules.pregen_creator("hunter")}})
	var b := CharacterSheetModel.new(two, 1).who_card()
	var none := CharacterSheetModel.new(two, 7)
	var nil := CharacterSheetModel.new(null, 0)
	_gate("SH6", b["name"] == "Tamsin Reed" and String(b["origin"]).contains("snares") and CharacterSheetModel.new(two, 0).who_card()["name"] == "Osric Tarn"
		and none.who_card()["origin"] == "" and none.trouble_card().is_empty() and nil.snapshot().has("numbers"), "each player his own; nobody and nothing answer too",
		"%s; %s" % [b["name"], none.who_card()["lines"]])

	var gaps: Array = []
	var words := {}
	for th: String in ["fantasy", "prehistoric"]:
		words[th] = DataRoot.load_json("themes/%s/progression/sheet.json" % th)
	for sec: String in words["fantasy"]:
		if words["fantasy"][sec] is Dictionary:
			for id: String in words["fantasy"][sec]:
				if String((words["prehistoric"].get(sec, {}) as Dictionary).get(id, "")) == "":
					gaps.append(sec + ":" + id)
	for st: String in CreatorRules.STAGES:
		for o: Dictionary in CreatorRules.stage(st)["options"]:
			if not (words["fantasy"][st] as Dictionary).has(o["id"]):
				gaps.append(o["id"])
	m._words = words["prehistoric"]
	var old := m.who_card()
	_gate("SH7", gaps.is_empty() and old["trade"] == "Spear for hire" and not str(old["lines"]).contains("sword"), "both themes tell every life", "gaps %s; %s" % [gaps, old["way"]])
	print("sk_sheet: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 7 else 0)

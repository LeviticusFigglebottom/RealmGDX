class_name CharacterSheetModel
extends SessionCardsModel
## Cloud SK: who the player's character is, in a player's words, headless and per player slot. The interface lane draws
## it; this never draws. What each card says, when it is empty and three real examples: docs/cloud/sk/SHEET.md.
##   who_card()      name, trade, where he comes from, why he came or whose life he took over, how people here see him
##   health_card()   how he is in words, wounds and what they cost, hunger, tiredness, sickness, then health and stamina
##   good_at_card()  his three to five best skills with a word and a level, and what he is learning now
##   means_card()    purse, load, homes, companions and band: only what he has
##   trouble_card()  wanted, owed, a licence run out; {} when nothing is wrong
##   numbers_card()  every number with a plain name and one short line on what it does for him
##   cards()         the cards that say something, in the suggested order; snapshot() all six by name
## Every card is UiPanelModel.card ({id, title, lines, status, ...}); `lines` are whole sentences ready to draw, the other
## fields are the same facts one by one. A thing that is not so is left out, never drawn as a zero.
##
## `body_fn` () -> Dictionary: the hero's body as it is this moment (ValleyEconomyBinding.hero_body). Without it (no
## scene) health is the session's own record, stamina is not told and the weapon is his best trained one.
## Nouns of the theme come from data/themes/<theme>/progression/sheet.json, the rest from en_ui.json (`sheet.*`).

const FORMAT := "realm-character-sheet-model/1"
const WORDS_SUB := "progression/sheet.json"
const BEST_MIN := 3
const BEST_MAX := 5
const BEST_FROM := 10          # the least a start's own calling gives a skill
const NAMES_MAX := 4
## Health left, as a share of what he can have now: [at least, id, status].
const HEALTH_STEPS := [[0.97, "whole", "ready"], [0.7, "scratched", "info"], [0.35, "hurt", "caution"], [0.0, "badly", "critical"]]
## A skill's level (of 300): [at least, word].
const GOOD_STEPS := [[225, "grand"], [150, "master"], [100, "very_good"], [60, "good"], [25, "practised"], [1, "beginner"]]
## How a town sees him, by his standing there (-1000 to 1000): [at least, word].
const TOWN_STEPS := [[250, "loved"], [60, "liked"], [-60, "unknown"], [-300, "distrusted"], [-1001, "hated"]]
## The cold and the wet are felt from here on (as the HUD's own line has it, valley_hud.gd).
const COLD_FELT := 35.0
const WET_FELT := 45.0
const Defeat := preload("res://scenes/valley/valley_defeat.gd")
const JourneyKnobs := preload("res://core/journey_knobs.gd")
const PlayerWords := preload("res://ui/kit/player_words.gd")

var body_fn: Callable = Callable()
var valley: Node = null            # the LivingValley, where there is one: horses, shops and people are its to tell (HeroPageModel)

var _words: Dictionary = {}


func _init(p_session: Object, p_slot: int = 0, p_strings: UiStrings = null) -> void:
	super(p_session, p_slot, p_strings)


# ------------------------------------------------------------------ what it reads

func _word(section: String, id: String, fill: Dictionary = {}) -> String:
	if _words.is_empty():
		var d: Variant = DataPacks.theme_json(WORDS_SUB)
		_words = d if d is Dictionary else {"lines": {}}
	return VoiceWords.fill(String((_words.get(section, {}) as Dictionary).get(id, "")), fill)


func _journey() -> Dictionary:
	var j: Variant = session.get(&"journey") if session != null else null
	return j if j is Dictionary else {}


## The journey's lead slot alone has its background, its opening tie and the life it took over.
func _is_lead() -> bool:
	return session != null and CreatorRules.lead_slot(session) == player_slot


func _background() -> Dictionary:
	var bg: Variant = _journey().get("background") if _is_lead() else null
	return bg if bg is Dictionary else {}


func _body() -> Dictionary:
	var d: Variant = body_fn.call() if body_fn.is_valid() else null
	return d if d is Dictionary else {}


func _book() -> SkillBook:
	var b := SkillBook.of(session) if session != null else null
	return b if b != null and b.has_slot(player_slot) else null


func _progression() -> ProgressionWorld:
	return session.get(&"progression") as ProgressionWorld if session != null else null


func _here() -> String:
	return String(session.call(&"settlement_name")) if session != null and session.has_method(&"settlement_name") else ""


func _step(steps: Array, value: float) -> Array:
	for s: Array in steps:
		if value >= float(s[0]):
			return s
	return steps[-1]


func _done(id: String, title_key: String, lines: Array, st: Dictionary, fields: Dictionary) -> Dictionary:
	var c := card("sheet." + id, t(title_key), lines, st, true)
	c.merge(fields)
	return c


func _names(all: Array) -> String:
	if all.size() <= NAMES_MAX:
		return ", ".join(PackedStringArray(all))
	return t("sheet.means.more", {"names": ", ".join(PackedStringArray(all.slice(0, NAMES_MAX))), "count": all.size() - NAMES_MAX})


# ------------------------------------------------------------------ who he is

## {name, trade, origin, way, goal, taken_over, marks: [..], standing: [..]} beside the card.
func who_card() -> Dictionary:
	var c := CreatorRules.creator_for(session, player_slot)
	var bg := _background()
	var hero := PlayerWords.name_for(player_slot, String(c.get("name", bg.get("character_name", ""))))
	var f := {"name": hero, "trade": "", "origin": "", "way": "", "goal": "", "taken_over": false, "service": _service_line(),
		"standing": [], "marks": _marks()}
	var lines: Array = []
	if (_is_lead() and int(_journey().get("adopt_person", 0)) > 0) or c.get("taken_over") is Dictionary:
		var role := String((c.get("taken_over", {}) as Dictionary).get("role", "")) if c.get("taken_over") is Dictionary else ""
		var place := {"place": String(session.call(&"settlement_name", int(bg.get("settlement_id", 0))))}
		var who := _word("role", role, place)
		f["taken_over"] = true
		f["trade"] = _word("role_trade", role)
		f["origin"] = t("sheet.who.taken", {"name": hero, "role": who}) if who != "" else t("sheet.who.taken_plain", {"name": hero})
		var lord := _lord()
		if not lord.is_empty():
			f["goal"] = t("sheet.who.rules", {"realm": lord["realm"]}) if bool(lord["self"]) else t("sheet.who.answers", {"name": lord["name"]})
	elif not c.is_empty():
		var lp: Dictionary = c.get("lifepath", {})
		f["trade"] = _word("trade", String(lp.get("became", "")))
		if f["trade"] == "":
			f["trade"] = String(CreatorRules.option(String(lp.get("became", ""))).get("title", ""))
		f["origin"] = _two("raised", String(lp.get("raised", "")), "youth", String(lp.get("youth", "")))
		f["way"] = _two("became", String(lp.get("became", "")), "fights", String(c.get("discipline", "")))
		var drive := String(lp.get("drive", ""))
		f["goal"] = _word("drive", drive)
		if f["goal"] == "":
			f["goal"] = _titled("drive", drive)
	elif String(bg.get("summary", "")) != "" and session.has_method(&"recorded_name"):    # a journey from before the creator
		f["origin"] = String(bg["summary"]).replace(String(session.call(&"recorded_name")), _here())
	for k: String in ["origin", "way", "goal", "service"]:
		if String(f[k]) != "":
			lines.append(f[k])
	f["standing"] = _standing(bool(f["taken_over"]))
	lines.append_array(f["marks"])
	lines.append_array(f["standing"])
	return _done("who", "sheet.title.who", lines, status("info"), f)


## Two halves of a life as one sentence; a half a pack added without words is told by its own title.
func _two(sec_a: String, id_a: String, sec_b: String, id_b: String) -> String:
	var a := _word(sec_a, id_a)
	var b := _word(sec_b, id_b)
	if a != "" and b != "":
		return t("sheet.who.and", {"first": a, "second": b})
	var out: PackedStringArray = []
	for r: Array in [[a, sec_a, id_a], [b, sec_b, id_b]]:
		var s := t("sheet.who.alone", {"text": r[0]}) if r[0] != "" and r[1] == sec_a else _titled(r[1], r[2])
		if s != "":
			out.append(s)
	return " ".join(out)


func _titled(section: String, id: String) -> String:
	var row := CreatorRules.discipline(id) if section == "fights" else CreatorRules.option(id)
	return t("sheet.who.title_" + section, {"title": String(row["title"])}) if String(row.get("title", "")) != "" else ""


func _service_line() -> String:
	var logbook := ServiceLog.of(session) if session != null and session.get(&"game_session") != null else null
	var st: Dictionary = logbook.slot(player_slot) if logbook != null else {}
	if String(st.get("status", "")) != ServiceTerms.SERVING:
		return ""
	var days := maxi(0, int(st.get("end", 0)) - SpellCraft.of(session).today())
	return _word("lines", "service", {"rank": ServiceTerms.rank_word(int(st.get("rank", 0))), "realm": String(st.get("realm_name", "")), "days": days})


## The town he stands in, then the realm that holds it. One who has a place here (`settled`) is no unknown and no outsider:
## until his own standing says more, nothing is said.
func _standing(settled: bool) -> Array:
	var out: Array = []
	var p := _progression()
	var rv := ValleyRankVerbs.of(session) if p != null else null
	if rv == null or not p.faction_ledger.has_slot(player_slot):
		return out
	var town := p.faction_ledger.get_settlement_rep(player_slot, rv.place_of(player_slot))
	var seen := String(_step(TOWN_STEPS, float(town.get("standing", 0)))[1])
	if not town.is_empty() and not (settled and seen == "unknown"):
		out.append(t("sheet.who.town." + seen, {"place": _here()}))
	var r := rv.rep(player_slot)
	if not r.is_empty():
		var realm := rv.realm_name(rv.home_faction(player_slot))
		if int(r.get("rank_index", 0)) > 0:
			out.append(t("sheet.who.realm.rank", {"realm": realm, "rank": RankPrivileges.rank_label(int(r["rank_index"])).to_lower()}))
		elif int(r.get("standing", 0)) <= -100:
			out.append(t("sheet.who.realm.unwelcome", {"realm": realm}))
		elif not settled:
			out.append(t("sheet.who.realm.outsider", {"realm": realm}))
	return out


## Who holds the realm he lives in, today: {name, realm, self: he does}; {} where nobody is known to.
func _lord() -> Dictionary:
	var p := _progression()
	var rv := ValleyRankVerbs.of(session) if p != null else null
	var ch := session.get(&"chronicle") as Object if session != null else null
	if rv == null or ch == null or not ch.has_method(&"get_realms"):
		return {}
	var fid := rv.home_faction(player_slot)
	var lead := rv.leader_of(fid)
	for r: Dictionary in (ch.call(&"get_realms") if lead != 0 else []):
		if int(r.get("leader", 0)) == lead and String(r.get("leader_name", "")) != "":
			var gs := session.get(&"game_session") as GameSession
			return {"name": String(r["leader_name"]), "realm": rv.realm_name(fid), "self": gs != null and int(gs.slots.person_of(player_slot)) == lead}
	return {}


## What his deeds have left on his body (BodyMarks), where the journey shows it.
func _marks() -> Array:
	var out: Array = []
	var m9 := session.get(&"m9_world") as M9WorldState if session != null else null
	if m9 == null or String(JourneyKnobs.overrides_of(session).get("player.morphology", "tint")) == "off":
		return out
	for id: Variant in BodyMarks.ids():
		if BodyMarks.step_of(m9.caster_law_morph, player_slot, String(id)) > 0 and _word("marks", String(id)) != "":
			out.append(_word("marks", String(id)))
	return out


# ------------------------------------------------------------------ how he is

## {state, word, hp, max_hp, stamina, max_stamina (-1 without a body), wounds: [{severity, line}], wound_cost, felt: [..], sick: [..]}
func health_card() -> Dictionary:
	var b := _body()
	if not b.has("hp"):
		var surf: Variant = session.get(&"surfaces") if session != null else null
		if surf is ValleySurfaces and (surf as ValleySurfaces).has_player(player_slot):
			var ps: Dictionary = (surf as ValleySurfaces).player_state(player_slot)
			b = {"hp": float(ps.get("hp", 0)), "max_hp": float(ps.get("max_hp", 100))}
		else:
			return _done("health", "sheet.title.health", [t("error.action.not_ready")], status("idle"), {"state": ""})
	var top := maxf(1.0, float(b["max_hp"]))
	var step: Array = _step(HEALTH_STEPS, float(b["hp"]) / top)
	var state := "down" if bool(b.get("down", false)) or float(b["hp"]) <= 0.0 else String(step[1])
	var lines: Array = [t("sheet.health." + state)]
	var share := 1.0
	var wounds: Array = []
	for row_v: Variant in _journey().get("defeats", []):
		var sev := StringName((row_v as Dictionary).get("wound", ""))
		if int((row_v as Dictionary).get("slot", -1)) == player_slot and Defeat.WOUND_MAX_HP.has(sev):
			share *= float(Defeat.WOUND_MAX_HP[sev])
			var line := t("sheet.health.wound." + String(sev))
			wounds.append({"severity": String(sev), "line": line})
			if not line in lines:
				lines.append(line)
	var cost := 0
	if not wounds.is_empty() and body_fn.is_valid():      # the body carries them: its greatest health is what they left
		var whole := roundi(top / share)
		cost = whole - roundi(top)
		lines.append(t("sheet.health.wound.cost", {"lost": cost, "whole": whole}))
	var felt := _felt()
	for id: String in felt:
		lines.append(t("sheet.health.feel." + id))
	var sick := ValleyNeeds.felt_sicknesses(_needs_state())
	for s: String in sick:
		lines.append(t("sheet.health.sick", {"name": s.to_lower()}))
	lines.append(t("sheet.health.hp", {"now": ceili(float(b["hp"])), "max": roundi(top)}))
	var f := {"state": state, "word": t("sheet.health.word." + state), "hp": ceili(float(b["hp"])), "max_hp": roundi(top), "stamina": -1,
		"max_stamina": -1, "wounds": wounds, "wound_cost": cost, "felt": felt, "sick": sick}
	if b.has("stamina"):
		f["stamina"] = roundi(float(b["stamina"]))
		f["max_stamina"] = roundi(float(b["max_stamina"]))
		lines.append(t("sheet.health.stamina", {"now": f["stamina"], "max": f["max_stamina"]}))
	return _done("health", "sheet.title.health", lines, status("critical" if state == "down" else String(step[2]), "sheet.health.word." + state), f)


## Hunger, thirst and sickness are lived only in a journey whose needs are full.
func _needs_state() -> Dictionary:
	var lv: Variant = session.get(&"livelihoods") if session != null else null
	if not (lv is LivelihoodsSession) or session.get(&"player_needs_mode") != FullNeedsDiseaseSim.MODE_FULL or (lv as LivelihoodsSession).needs_disease == null:
		return {}
	return (lv as LivelihoodsSession).needs_disease.state_of(player_slot)


func _felt() -> Array[String]:
	var out := ValleyNeeds.felt(_needs_state())
	var n: Variant = session.get(&"needs") if session != null else null
	var st: Dictionary = (n as NeedsSim).state_of(player_slot) if n is NeedsSim else {}
	if float(st.get("cold", 0.0)) >= COLD_FELT:
		out.append("chilled")
	elif float(st.get("wetness", 0.0)) >= WET_FELT:
		out.append("soaked")
	return out


# ------------------------------------------------------------------ what he is good at

## {skills: [{skill, name, level, limit, word, line}], learning: {skill, name, level, have, need, line} or {}}
func good_at_card() -> Dictionary:
	var b := _book()
	var rows: Array = []
	var learning := {}
	if b != null:
		var ids := b.skill_order.filter(func(s: String) -> bool: return b.level(player_slot, s) > 0)
		var held := String(numbers_card().get("family", ""))
		held = "elements" if bool(_body().get("calls", false)) else held
		ids.sort_custom(func(x: String, y: String) -> bool:    # of those the same word is said of, the one he goes armed for stands first
			var lx := b.level(player_slot, x)
			var ly := b.level(player_slot, y)
			if (x == held) != (y == held) and _step(GOOD_STEPS, float(lx))[1] == _step(GOOD_STEPS, float(ly))[1]:
				return x == held
			return lx > ly or (lx == ly and b.skill_order.find(x) < b.skill_order.find(y)))
		for s: String in ids.slice(0, BEST_MAX):
			var lv := b.level(player_slot, s)
			if rows.size() >= BEST_MIN and lv < BEST_FROM:
				break                                        # past the first three, a bare start is not what he is good at
			var w := t("sheet.good.word." + String(_step(GOOD_STEPS, float(lv))[1]))
			rows.append({"skill": s, "name": b.word("skills", s), "level": lv, "limit": b.limit(player_slot, s), "word": w,
				"line": t("sheet.good.line", {"skill": b.word("skills", s), "word": w, "level": lv})})
		learning = _learning(b)
	var lines: Array = rows.map(func(r: Dictionary) -> String: return r["line"])
	if lines.is_empty():
		lines.append(t("sheet.good.none"))
	if not learning.is_empty():
		lines.append(learning["line"])
	return _done("good_at", "sheet.title.good", lines, status("info"), {"skills": rows, "learning": learning})


## The skill that last rose by doing; before any has, one he already has with the most practice toward its next level (never one he has not begun: the first
## steps on the road alone put a little into Scouting).
func _learning(b: SkillBook) -> Dictionary:
	var pick := ""
	var seen := b.recent(player_slot)
	seen.reverse()
	for e: Dictionary in seen:
		if String(e.get("kind", "")) == "level" and String(e.get("why", "")) != "seed" and b.skills.has(String(e.get("skill", ""))):
			pick = String(e["skill"])
			break
	var most := 0.0
	for s: String in (b.skill_order if pick == "" else []):
		var lv0 := b.level(player_slot, s)
		var part := 0.0 if lv0 <= 0 else (b.xp(player_slot, s) - float(b.total_xp_for(lv0))) / maxf(1.0, float(b.xp_step(lv0)))
		if part > most + 0.0001:
			most = part
			pick = s
	if pick == "":
		return {}
	var lv := b.level(player_slot, pick)
	var out := {"skill": pick, "name": b.word("skills", pick), "level": lv, "have": maxi(0, int(b.xp(player_slot, pick)) - b.total_xp_for(lv)), "need": b.xp_step(lv)}
	out["line"] = t("sheet.good.learning_stuck", {"skill": out["name"]}) if b.rate(player_slot, pick) <= 0.0 \
		else t("sheet.good.learning", {"skill": out["name"], "have": out["have"], "need": out["need"], "level": lv + 1})
	return out


# ------------------------------------------------------------------ what he has

## {funds, load_kg, cap_kg, homes: [..], companions: [..], band: [..], wages}
func means_card() -> Dictionary:
	var f := {"funds": coin(), "load_kg": 0.0, "cap_kg": ItemLedger.CARRY_CAPACITY_KG, "homes": [], "companions": [], "band": [], "wages": 0}
	var lines: Array = [t("sheet.means.funds", {"money": _capital(VoiceWords.money(coin()))})]
	var m9 := session.get(&"m9_world") as M9WorldState if session != null else null
	if m9 != null and m9.item_ledger != null and m9.item_ledger.is_slot_active(player_slot):
		f["load_kg"] = snappedf(float(m9.item_ledger.slot_state(player_slot).get("encumbrance_kg", 0.0)), 0.1)
		if f["load_kg"] > 0.0:
			lines.append(t("sheet.means.overloaded" if f["load_kg"] > f["cap_kg"] else "sheet.means.load", {"load": ("%.1f" % f["load_kg"]).trim_suffix(".0"), "cap": roundi(f["cap_kg"])}))
	var homes := _homes()
	if homes != null:
		for bid: int in homes.homes_of(player_slot):
			f["homes"].append(String(homes.house_by_bid(bid)["label"]))
			lines.append(t("sheet.means.home", {"label": f["homes"][-1]}))
	var p := _progression()
	if p != null and p.companion_party != null:
		f["companions"] = p.companion_party.get_party(player_slot).map(func(m: Dictionary) -> String: return String(m["name"]))
	if not f["companions"].is_empty():
		lines.append(t("sheet.means.friends", {"names": _names(f["companions"])}))
	var wb := _band()
	if wb != null:
		f["band"] = wb.living(player_slot).filter(func(m: Dictionary) -> bool: return String(m.get("companion_id", "")) == "").map(func(m: Dictionary) -> String: return String(m["name"]))
		f["wages"] = wb.wages_per_day(player_slot)
	if not f["band"].is_empty():
		lines.append(t("sheet.means.band_one" if f["band"].size() == 1 else "sheet.means.band", {"count": f["band"].size(), "names": _names(f["band"])}))
	if int(f["wages"]) > 0:
		lines.append(t("sheet.means.wages", {"money": VoiceWords.money(int(f["wages"]))}))
	return _done("means", "sheet.title.means", lines, status("info"), f)


static func _capital(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)


func _homes() -> ValleyHomes:
	return ValleyHomes.of(session) if session != null and session.get(&"game_session") != null else null


## The band as it stands; asking never makes one.
func _band() -> WarBand:
	var wb := WarBandSave.band_of(session)
	return wb if wb != null and wb.has_slot(player_slot) else null


# ------------------------------------------------------------------ what is wrong

## {wanted, settle, owed: [{what, sum, line}]} beside the card; {} when nothing is.
func trouble_card() -> Dictionary:
	var lines: Array = []
	var f := {"wanted": false, "settle": 0, "owed": [], "licence_out": false}
	var law := ValleyLaw.of(session) if session != null and session.get(&"game_session") != null else null
	if law != null:
		var rec := law.record(player_slot)
		if law.serving(player_slot):
			lines.append(_word("lines", "jailed", {"hours": ceili(law.minutes_left(player_slot) / 60.0)}))
		if bool(rec["wanted"]):
			f["wanted"] = true
			var crimes := law.charge_words(player_slot) if not (rec["charges"] as Array).is_empty() else ""
			lines.append(_word("lines", "wanted", {"crimes": crimes}) if crimes != "" else _word("lines", "wanted_plain"))
			if crimes != "":
				f["settle"] = law.fine_due(player_slot)
			if int(f["settle"]) > 0:
				lines.append(_capital(_word("lines", "settle", {"sum": f["settle"]})))
			elif int(rec["bounty"]) > 0:
				lines.append(t("sheet.trouble.bounty", {"money": VoiceWords.money(int(rec["bounty"]))}))
			if String(rec["guard_name"]) != "":
				lines.append(_word("lines", "comes", {"name": String(rec["guard_name"])}))
		if law.owed_hours(player_slot) > 0:
			lines.append(_word("lines", "hours_owed", {"hours": law.owed_hours(player_slot)}))
	var wb := _band()
	if wb != null and wb.owed(player_slot) > 0:
		f["owed"].append({"what": "wages", "sum": wb.owed(player_slot), "line": t("sheet.trouble.wages", {"money": VoiceWords.money(wb.owed(player_slot))})})
	var homes := _homes()
	for bid: int in (homes.homes_of(player_slot) if homes != null else [] as Array[int]):
		var due := int(homes.deed(bid).get("tax_arrears_cp", 0))
		if due > 0:
			f["owed"].append({"what": "home", "sum": due, "line": t("sheet.trouble.home_seized" if homes.is_seized(player_slot, bid) else "sheet.trouble.home_late",
				{"label": String(homes.house_by_bid(bid)["label"]), "money": VoiceWords.money(due)})})
	for o: Dictionary in f["owed"]:
		lines.append(o["line"])
	var craft := SpellCraft.of(session) if session != null else null
	if craft != null and craft.licence_until(player_slot) >= 0 and not craft.licensed(player_slot) and MagicLaw.sold(craft):
		f["licence_out"] = true
		lines.append(_word("lines", "licence"))
	return {} if lines.is_empty() else _done("trouble", "sheet.title.trouble", lines, status("warning"), f)


# ------------------------------------------------------------------ the numbers

## {family, weapon, rows: [{id, name, value, note, line}]}. Only what differs from anybody's body is a row, but for the
## armour his weapon goes through and his time to answer, which every fighter wants to know.
func numbers_card() -> Dictionary:
	var b := _body()
	var fam := String(b.get("family", ""))
	var mods: Dictionary = b.get("mods", {})
	if not body_fn.is_valid():
		fam = _best_family()
		mods = _mods_of(fam)
	var sk := _book()
	var rows: Array = []
	if fam != "":
		if b.has("pierce"):
			_row(rows, "pierce", _pct("pct", float(b["pierce"])))
		elif float(mods.get("pierce_add", 0.0)) >= 0.005:
			_row(rows, "pierce", _pct("more", float(mods["pierce_add"])))
		_row(rows, "poise", _pct("harder", float(mods.get("poise_mult", 1.0)) - 1.0))
		var cm := roundi(float(mods.get("reach_add_m", 0.0)) * 100.0)
		_row(rows, "reach", t("sheet.numbers.cm", {"cm": cm}) if cm > 0 and fam != "ranged" else "")
		_row(rows, "swing", _pct("less", 1.0 - float(mods.get("stamina_mult", 1.0))))
		if fam == "ranged":
			_row(rows, "draw", _pct("faster", float(mods.get("draw_mult", 1.0)) - 1.0))
		else:
			var key := fam + ".riposte_window_add_s"
			var s := float(CombatImpactFeel.riposte_rule().get("riposte_window_s", 0.0)) + (sk.fx(player_slot, key) if sk != null and sk.effect_keys.has(key) else 0.0)
			_row(rows, "riposte", t("sheet.numbers.seconds", {"s": ("%.2f" % s)}) if s > 0.0 else "")
	_row(rows, "back", _pct("harder", float(mods.get("backstab_mult", 1.0)) - 1.0))
	_row(rows, "block", _pct("less", 1.0 - float(mods.get("block_stamina_mult", 1.0))))
	_row(rows, "steady", _pct("less", 1.0 - float(mods.get("poise_taken_mult", 1.0))))
	var moves: Dictionary = b.get("moves", {})
	var breath := float(b.get("breath", 1.0)) - 1.0
	_row(rows, "breath", _pct("faster", breath) if breath > 0.0 else _pct("slower", -breath))
	_row(rows, "run", _pct("faster", float(moves.get("sprint_mult", 1.0)) - 1.0))
	_row(rows, "swim", _pct("faster", float(moves.get("swim_mult", 1.0)) - 1.0))
	_row(rows, "land", _pct("less", 1.0 - float(moves.get("land_mult", 1.0))))
	if b.has("will"):
		_row(rows, "will", t("sheet.numbers.of", {"now": roundi(float(b["will"])), "max": roundi(float(b["max_will"]))}))
	var weapon := sk.word("skills", fam) if sk != null and fam != "" else ""
	var lines: Array = rows.map(func(r: Dictionary) -> String: return r["line"])
	if weapon != "" and not lines.is_empty():
		lines.push_front(t("sheet.numbers.hand", {"skill": weapon}))
	return _done("numbers", "sheet.title.numbers", lines, status("info"), {"family": fam, "weapon": weapon, "rows": rows})


func _row(rows: Array, id: String, value: String) -> void:
	if value == "":
		return
	var r := {"id": id, "name": t("sheet.numbers.%s.name" % id), "value": value, "note": t("sheet.numbers.%s.note" % id)}
	r["line"] = t("sheet.numbers.line", r)
	rows.append(r)


## A share as "9% less"; "" when it rounds to nothing.
func _pct(how: String, share: float) -> String:
	var pct := roundi(share * 100.0)
	return t("sheet.numbers." + how, {"pct": pct}) if pct > 0 else ""


func _best_family() -> String:
	var b := _book()
	var best := ""
	for fam: String in WeaponSkills.CANONICAL_FAMILIES:
		if b != null and b.level(player_slot, fam) > (b.level(player_slot, best) if best != "" else 0):
			best = fam
	return best


func _mods_of(fam: String) -> Dictionary:
	var p := _progression()
	if fam == "" or p == null or p.weapon_skills == null:
		return {}
	return ValleySkillBookLife.weapon_felt(_book(), player_slot, p.weapon_skills.felt_combat_mods(player_slot, fam))


# ------------------------------------------------------------------ all of it

## The cards that say something, in the order they are best read.
func cards() -> Array:
	return [who_card(), health_card(), good_at_card(), means_card(), trouble_card(), numbers_card()].filter(
		func(c: Dictionary) -> bool: return not c.is_empty() and not (c["lines"] as Array).is_empty())


func snapshot() -> Dictionary:
	return {"format": FORMAT, "slot": player_slot, "who": who_card(), "health": health_card(), "good_at": good_at_card(),
		"means": means_card(), "trouble": trouble_card(), "numbers": numbers_card()}

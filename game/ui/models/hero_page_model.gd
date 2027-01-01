extends RefCounted
## The Character page's first leaf, "You": what stands beside the hero, for every life alike (a newcomer with a purse, a merchant with two
## shops, a ruler with thirty holdings). Headless; the page draws it. Every line is asked of the running game at the moment it is read, and a
## thing that is not so is no line: nothing here says "0 of" anything.
##   who()     his life in two or three sentences
##   regard()  {text, person}: how the town sees him, and the one person who sees it otherwise (0: nobody does)
##   ails()    [{text, helps}]: what is wrong, and what mends it ("" where nothing does)
##   best()    the three things he does best
##   waits()   {text, skill} of what there is to choose, {} for nothing
##   yours()   [{id, title, rows: [{text, note, site, weight}]}]: houses, land, trade, horses, men, arms, money; `site` is the map's place, 0 for none
##   first_of(groups, n)  the n rows that matter most, in the groups' order
##   people()  those in this town who think most of him, well or ill: [{id, name, role, text, sub}]
## MULTIPLAYER_READY: reads for the sheet's player slot.

const FIRST := 5
const BEST := 3
const PEOPLE_MAX := 12
const THINKS := 250                # of 1000: from here on what one person thinks of him is worth a sentence
const E := preload("res://people/people_enums.gd")

var sheet: CharacterSheetModel
var valley: Node = null            # LivingValley: horses, shops and a house of his own making are the valley's to tell
var slot := 0


func _init(p_sheet: CharacterSheetModel, p_valley: Node = null) -> void:
	sheet = p_sheet
	valley = p_valley
	slot = p_sheet.player_slot


func _t(key: String, with := {}) -> String:
	return sheet.t("sheet.page." + key, with)


func _sub(name: String, more := {}) -> String:
	return _t(name, more)


# ------------------------------------------------------------------ who he is

func hero_name() -> String:
	return String(sheet.who_card().get("name", ""))


func who() -> Array[String]:
	var c := sheet.who_card()
	var out: Array[String] = []
	for k: String in ["origin", "way", "goal", "service"]:
		if String(c.get(k, "")) != "":
			out.append(String(c[k]))
	for m: Variant in c.get("marks", []):
		out.append(String(m))
	return out


func regard() -> Dictionary:
	var lines: Array = sheet.who_card().get("standing", [])
	if lines.is_empty():
		return {}
	var text := String(lines[0])
	var town := _town_view()
	for p: Dictionary in people():
		var well := int(p["opinion"]) > 0
		if (town == "unknown" or town == "") or (well != (town in ["liked", "loved"])):
			return {"text": "%s %s" % [text, _t("regard.well" if well else "regard.ill", {"name": p["name"], "role": p["role"]})], "person": int(p["id"])}
	return {"text": text, "person": 0}


## All he is told of the town and the realm, for the page on his standing.
func standing_lines() -> Array:
	return sheet.who_card().get("standing", [])


## The realm he lives in: on the page of his standing it stands for everyone, a stranger too.
func home_realm() -> String:
	var rv := ValleyRankVerbs.of(sheet.session) if sheet.session != null and sheet.session.get(&"progression") != null else null
	return rv.home_faction(slot) if rv != null else ""


func _town_view() -> String:
	var rv := ValleyRankVerbs.of(sheet.session) if sheet.session != null and sheet.session.get(&"progression") != null else null
	if rv == null:
		return ""
	var led := (sheet.session.get(&"progression") as ProgressionWorld).faction_ledger
	if not led.has_slot(slot):
		return ""
	var rep := led.get_settlement_rep(slot, rv.place_of(slot))
	return "" if rep.is_empty() else String(sheet._step(CharacterSheetModel.TOWN_STEPS, float(rep.get("standing", 0)))[1])


# ------------------------------------------------------------------ what is wrong

func ails() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var h := sheet.health_card()
	if String(h.get("state", "whole")) not in ["whole", ""]:
		out.append({"text": String((h["lines"] as Array)[0]), "helps": _t("helps.hurt")})
	if int(h.get("wound_cost", 0)) > 0:
		out.append({"text": sheet.t("sheet.health.wound.cost", {"lost": h["wound_cost"], "whole": int(h["max_hp"]) + int(h["wound_cost"])}), "helps": ""})
	for id: String in h.get("felt", []):
		out.append({"text": sheet.t("sheet.health.feel." + id), "helps": _t("helps." + id)})
	for s: String in h.get("sick", []):
		out.append({"text": sheet.t("sheet.health.sick", {"name": s.to_lower()}), "helps": _t("helps.sick")})
	var tr := sheet.trouble_card()
	var settle := CharacterSheetModel._capital(sheet._word("lines", "settle", {"sum": tr.get("settle", 0)})) if int(tr.get("settle", 0)) > 0 else ""
	for l: String in tr.get("lines", []):
		if l == settle and not out.is_empty():
			out[-1]["helps"] = l             # what he is wanted for, and what would end it
		else:
			out.append({"text": l, "helps": ""})
	return out


# ------------------------------------------------------------------ what he does best, and what there is to choose

func best() -> Array:
	return (sheet.good_at_card().get("skills", []) as Array).slice(0, BEST)


func waits() -> Dictionary:
	var b := sheet._book()
	if b == null:
		return {}
	var pend := b.pending(slot)
	if not pend.is_empty():
		var id := String((pend[0] as Dictionary)["skill"])
		return {"text": _t("waits.perk", {"skill": b.word("skills", id).to_lower()}), "skill": id}
	var free := b.free_points(slot)
	if int(free["attr"]) > 0:
		return {"text": _t("waits.attr"), "skill": ""}
	var top := best()
	if int(free["focus"]) > 0 and not top.is_empty():
		return {"text": _t("waits.focus"), "skill": String((top[0] as Dictionary)["skill"])}
	return {}


# ------------------------------------------------------------------ what is his

func yours() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for g: Array in [["houses", _houses()], ["land", _land()], ["trade", _trade()], ["horses", _horses()], ["men", _men()], ["arms", _arms()], ["money", _money()]]:      # theme-lint: ok (kinds of rows, their words are data)
		if not (g[1] as Array).is_empty():
			out.append({"id": g[0], "title": _t("group." + String(g[0])), "rows": g[1]})
	return out


static func count_of(groups: Array) -> int:
	return groups.reduce(func(n: int, g: Dictionary) -> int: return n + (g["rows"] as Array).size(), 0)


static func first_of(groups: Array, n := FIRST) -> Array:
	var all: Array = []
	for g: Dictionary in groups:
		for r: Dictionary in g["rows"]:
			all.append({"row": r, "at": all.size()})
	var top := all.duplicate()
	top.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var wa := int((a["row"] as Dictionary)["weight"])
		var wb := int((b["row"] as Dictionary)["weight"])
		return wa > wb or (wa == wb and int(a["at"]) < int(b["at"])))
	top = top.slice(0, n)
	top.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["at"]) < int(b["at"]))
	return top.map(func(a: Dictionary) -> Dictionary: return a["row"])


static func _row(text: String, note := "", weight := 10, site := 0) -> Dictionary:
	return {"text": text, "note": note, "weight": weight, "site": site}


func _houses() -> Array:
	var out: Array = []
	var homes := sheet._homes()
	var p := sheet._progression()
	for d: Dictionary in (p.property_deeds.get_slot_deeds(slot) if p != null and p.property_deeds != null else []):
		var bid := int(d["building_id"])
		var town := homes.town_name(bid) if homes != null else String(d["settlement_name"])
		var label := String(d["label"])
		var text := label if town == "" or label.contains(town) else _t("at", {"what": label, "place": town})
		var due := int(d["tax_arrears_cp"])
		var note := ""
		if due > 0:
			note = _t("note.owed", {"money": VoiceWords.money(due)})
		elif homes != null and homes.lodger_name(bid) != "" and homes.rent_of(slot, bid) > 0:
			note = _t("note.let", {"name": homes.lodger_name(bid)})
		elif bool(d["hearth_home"]):
			note = _t("note.hearth")
		out.append(_row(text, note, 90 if bool(d["hearth_home"]) or due > 0 else 50, int(d["settlement_id"])))
	var own := ValleyHomestead.of(valley) if valley != null else null
	if own != null and own.phase(slot) in ["building", "home"]:
		out.append(_row(_t("own_house" if own.phase(slot) == "home" else "own_house_building"), "", 80))
	return out


func _land() -> Array:
	var out: Array = []
	var b := ValleyEconomyBinding.of(valley) if valley != null else null
	var rt := b.realm_treasury() if b != null and b._slot() == slot else {}
	if not rt.is_empty():
		out.append(_row(_t("realm", {"realm": rt["realm"]}), _t("note.treasury", {"money": VoiceWords.money(int(rt["treasury"]))}), 100))
	var m := ValleyManor.of(sheet.session) if sheet.session != null and sheet.session.get(&"game_session") != null else null
	for eid: int in (m.estates_of(slot) if m != null else [] as Array[int]):
		var est: Dictionary = m.sim.estates[eid]
		var chest := int(est.get("treasury_cp", 0))
		out.append(_row(String(est["name"]), _t("note.chest", {"money": VoiceWords.money(chest)}) if chest > 0 else "", 85, int(est.get("chronicle_settlement_id", 0))))
	return out


func _trade() -> Array:
	var out: Array = []
	if sheet.session == null or valley == null:
		return out
	var parts: Dictionary = TownLifeLog.of(sheet.session).slot(slot)["parts"]
	var owned: Dictionary = (parts.get("own", {}) as Dictionary).get("owned", {})
	var ids := owned.keys()
	ids.sort()
	for bid: Variant in ids:
		var e: Dictionary = owned[bid]
		var till := int(e.get("till", 0))
		out.append(_row(String(e["name"]), _t("note.till", {"money": VoiceWords.money(till)}) if till > 0 else "", 70 if till > 0 else 65, int(e.get("town_id", 0))))
	return out


func _horses() -> Array:
	var out: Array = []
	var vm := ValleyMounts.of(valley) if valley != null else null
	var mine: Dictionary = vm.owned.get(slot, {}) if vm != null else {}
	var ids := mine.keys()
	ids.sort()
	for hv: Variant in ids:
		var hid := String(hv)
		if String(mine[hv]) == ValleyMounts.TAKEN or vm.is_gone(slot, hid):
			continue                         # one he rode off on is not his, one stolen from him is not there
		var st := vm.horse_state(slot, hid)
		out.append(_row(_t("horse", {"name": st["name"]}), _t("note.lent") if vm.is_lent(slot, hid) else _t("note.horse_" + String(st["state"])), 60))      # theme-lint: ok (the key of a word)
	return out


func _men() -> Array:
	var out: Array = []
	var f := sheet.means_card()
	var n: int = (f["band"] as Array).size()
	if n > 0:
		out.append(_row(_t("band_one" if n == 1 else "band", {"count": VoiceWords.number(n)}), _t("note.wages", {"money": VoiceWords.money(int(f["wages"]))}) if int(f["wages"]) > 0 else "", 75))
	if not (f["companions"] as Array).is_empty():
		out.append(_row(_t("friends", {"names": sheet._names(f["companions"])}), "", 55))
	return out


## The weapons and the mail he has by name; clothes, boots and gloves are no arms.
func _arms() -> Array:
	const WORN := ["feet", "hands", "legs", "cloak", "arms"]
	var m9 := sheet.session.get(&"m9_world") as M9WorldState if sheet.session != null else null
	var by := {&"weapon": [], &"shield": [], &"armour": []}      # theme-lint: ok (kinds of GearCatalog, never shown)
	for it: ItemModel in (m9.item_ledger.list_items(slot) if m9 != null and m9.item_ledger != null and m9.item_ledger.is_slot_active(slot) else []):
		var kind := GearCatalog.kind(it)
		if by.has(kind) and not GearCatalog.slots_for(it).any(func(w: String) -> bool: return w.get_slice(":", 0) in WORN) and not (by[kind] as Array).has(it.display_name):
			(by[kind] as Array).append(it.display_name)
	var names: Array = []
	for k: StringName in by:
		names.append_array(by[k])
	return [_row(CharacterSheetModel._capital(sheet._names(names)), "", 30)] if not names.is_empty() else []


func _money() -> Array:
	var c := sheet.coin()
	return [_row(CharacterSheetModel._capital(VoiceWords.money(c)), _t("note.purse") if c > 0 else "", 95)]      # theme-lint: ok (the key of a word)


# ------------------------------------------------------------------ the people

func _deeds() -> ValleyDeeds:
	return sheet.session.get(&"deeds") as ValleyDeeds if sheet.session != null else null


func _store() -> PersonStore:
	var d := _deeds()
	return d.store as PersonStore if d != null else null


func _me(st: PersonStore) -> int:
	for r: Dictionary in st.players():
		if int(r["slot"]) == slot:
			return int(r["person"])
	return 0


func people() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var st := _store()
	var me := _me(st) if st != null else 0
	if me == 0:
		return out
	for pid: int in st.rels:
		if pid == me or not st.persons.has(pid) or st.is_player(pid) or (int(st.persons[pid]["flags"]) & E.P_ALIVE) == 0:
			continue
		var op := st.opinion(pid, me)
		if absi(op) < THINKS:
			continue
		out.append({"id": pid, "name": st.display_name(pid), "opinion": op, "role": role_word(st, pid), "text": _t("thinks." + _thinks(op), {"name": st.first_name(pid)})})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return absi(int(a["opinion"])) > absi(int(b["opinion"])) or (absi(int(a["opinion"])) == absi(int(b["opinion"])) and int(a["id"]) < int(b["id"])))
	return out.slice(0, PEOPLE_MAX)


static func _thinks(op: int) -> String:
	return "love" if op >= 600 else ("like" if op > 0 else ("hate" if op <= -600 else "dislike"))


static func role_word(st: PersonStore, pid: int) -> String:
	return TownFolk.role_word(String(st.token(int(st.persons[pid]["role"]))).trim_prefix("role."))


## What of his doing they know, the heaviest first: seen with their own eyes, or heard of.
func knows_of(pid: int) -> Array[String]:
	const GOOD := [&"Rescue", &"Heal", &"Gift", &"Repair", &"Build", &"Extinguish", &"Free", &"Spared", &"Escort", &"Mediate"]
	var out: Array[String] = []
	var st := _store()
	var me := _me(st) if st != null else 0
	for r: Dictionary in (st.info_of(pid) if me != 0 else []):
		var ev := st.event(int(r["event"]))
		var k := int(ev.get("deed_kind", -1)) if not ev.is_empty() else -1
		if k <= 0 or k >= E.DEED_KINDS.size() or PersonStore._actor(ev, E.R_AGENT) != me:
			continue
		var kind: StringName = E.DEED_KINDS[k]
		var what := ""
		if kind in GOOD:
			what = _t("deed." + String(kind).to_lower())
		elif DeedJudge.is_crime(kind, StringName(st.token(int(ev["subkind"])))):
			what = DeedJudge.charge_word(st, ev)
		if what == "":
			continue
		var line := _t("knows.saw" if int(r["hops"]) == 0 else "knows.heard", {"name": st.first_name(pid), "what": what})
		if not line in out:
			out.append(line)
		if out.size() >= 3:
			break
	return out

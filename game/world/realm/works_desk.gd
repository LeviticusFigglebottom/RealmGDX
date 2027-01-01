class_name WorksDesk
extends RefCounted
## Cloud PR (SIM_CONTRACT 20.29; the lead, 30 December: "a player who rules chooses which town and which work"): the ruler sees to his towns.
## Asked for at the map table beside the envoys; one card lists his towns by what they lack, the worst first, a second one town: five kinds of
## work with their price, or the reason why not. The rules and prices are the Chronicle's (players.cpp directive_check, sys_economy.cpp
## works_check); this reads and orders. What follows is every crown's: the board, the talk, the people at the heap (TownWorks). No draws.
## SAVE: nothing of its own.

const TOWNS_SHOWN := 6
const FIRST := 25                  # DIR_WORKS_ROOFS; the kinds stand in TownYear.WORK_KINDS' order


static func _w(key: String) -> String:
	return ValleyWarCampaign.words("own_works." + key)


static func kind_id(work: int) -> String:
	return "works_" + String(TownYear.WORK_KINDS[work])


## The towns of the slot's realm, the one worst off first: [{id, name, people, unrest, wanted (TownYear.WORK_KINDS), cost, busy}]; [] for one who does not rule.
static func towns(desk: DirectiveDesk, slot: int) -> Array:
	var ch := desk._chronicle() if desk != null else null
	var pid := desk.person_of(slot) if desk != null else 0
	if ch == null or pid == 0 or not desk.is_ruler(slot) or not ch.has_method(&"riot_state"):      # (a library from before both has neither)
		return []
	var mine := int((ch.call(&"directive_check", pid, FIRST, 0) as Dictionary).get("faction", 0))
	var out: Array = []
	for t: Dictionary in ch.call(&"get_settlements"):
		if int(t["owner"]) != mine or int(t["population"]) <= 0:
			continue
		var c: Dictionary = ch.call(&"directive_check", pid, FIRST + 1, int(t["id"]))
		out.append({"id": int(t["id"]), "name": String(t["name"]), "people": int(t["population"]), "unrest": float(t["unrest"]), "prosperity": float(t["prosperity"]),
			"wanted": int(c.get("wanted", 0)), "cost": int(c.get("cost", 0)), "busy": String(c.get("reason", "")) == "active", "besieged": bool(t["besieged"])})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["id"] < b["id"] if is_equal_approx(a["unrest"] - a["prosperity"], b["unrest"] - b["prosperity"]) else a["unrest"] - a["prosperity"] > b["unrest"] - b["prosperity"])
	return out


static func mood(unrest: float) -> String:
	return _w("mood.calm" if unrest < 0.15 else ("mood.restless" if unrest < 0.4 else "mood.angry"))


## The card: every town (`town` 0), or one of them.
static func spec(c: ValleyWarCampaign, slot: int, town: int, said := "") -> Dictionary:
	var desk := c._desk()
	var out := {"title": _w("title"), "subtitle": "", "body": _w("body"), "facts": [], "choices": [], "show_hints": true, "realm_material": ValleyWarCampaign.words("card_material")}
	var choices: Array = out["choices"]
	var list := towns(desk, slot)
	if list.is_empty():
		out["body"] = _w("not_ruler")
	for t: Dictionary in list:
		if town == 0 and choices.size() < TOWNS_SHOWN:
			choices.append({"id": "town:%d" % int(t["id"]), "text": String(t["name"]),
				"hint": _w("busy") if bool(t["busy"]) else _w("town_hint") % [_w("lacks." + String(TownYear.WORK_KINDS[int(t["wanted"])])) if int(t["wanted"]) != 0 else "", mood(float(t["unrest"]))], "enabled": true})
		if town != 0 and int(t["id"]) == town:
			_one(desk, slot, t, out)
	if said != "":
		out["body"] = said
	if town != 0:
		choices.append({"id": "towns", "text": _w("back"), "hint": "", "enabled": true})
	choices.append({"id": "close", "text": _w("close"), "hint": "", "enabled": true})
	return out


static func _one(desk: DirectiveDesk, slot: int, t: Dictionary, out: Dictionary) -> void:
	out["subtitle"] = String(t["name"])
	out["body"] = _w("one." + (String(TownYear.WORK_KINDS[int(t["wanted"])]) if int(t["wanted"]) != 0 else "road"))
	out["facts"] = [{"k": _w("fact.people"), "v": str(int(t["people"]))}, {"k": _w("fact.mood"), "v": mood(float(t["unrest"]))},
		{"k": _w("fact.treasury"), "v": ValleyWarCampaign.words("treasury") % int(float(desk.realm_state(slot).get("treasury", 0.0)))}]
	for work: int in TownYear.WORK_KINDS:
		var k: Dictionary = desk._chronicle().call(&"directive_check", desk.person_of(slot), FIRST + work - 1, int(t["id"]))
		var ok := bool(k.get("ok", false))
		(out["choices"] as Array).append({"id": "%s:%d" % [kind_id(work), int(t["id"])], "text": _w("work." + String(TownYear.WORK_KINDS[work])),
			"hint": _w("cost") % int(k.get("cost", 0)) if ok else _w("no." + String(k.get("reason", ""))), "enabled": ok})


static func choose(c: ValleyWarCampaign, slot: int, town: int, choice_id: String) -> Dictionary:
	if choice_id.begins_with("town:"):
		c.show_works(slot, int(choice_id.get_slice(":", 1)))
		return {"ok": true}
	if choice_id == "towns":
		c.show_works(slot)
		return {"ok": true}
	if choice_id == "close" or c._desk() == null:
		return {"ok": true}
	var r := c._desk().issue(slot, choice_id)
	c.show_works(slot, town, _w("ordered") if bool(r.get("ok", false)) else String(r.get("reason_text", "")))
	return r

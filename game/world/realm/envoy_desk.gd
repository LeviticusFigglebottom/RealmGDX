class_name EnvoyDesk
extends RefCounted
## Envoys in peace (cloud U, docs/cloud/u/WAR.md "Envoys"): what a ruler can say to his neighbours besides war. Asked for at the map
## table; one card lists the courts within reach, a second one court: a gift, a pact, the breaking of a pact, each with its price or
## the reason why not. The rules and the prices are the Chronicle's (players.cpp envoy_check); this reads and orders. No draws.
## SAVE: nothing of its own; pacts are the Chronicle's treaties.

const COURTS_SHOWN := 6


static func _w(key: String) -> String:
	return ValleyWarCampaign.words("envoys." + key)


static func regard(opinion: int) -> String:
	if opinion >= 300:
		return _w("regard.friend")
	if opinion >= 100:
		return _w("regard.warm")
	if opinion > -100:
		return _w("regard.even")
	return _w("regard.cold") if opinion > -300 else _w("regard.bitter")


static func _state(c: Dictionary) -> String:
	return _w("state.pact") if bool(c.pact) else _w("state.war") if bool(c.at_war) else _w("state.none")


## The card: every court (`realm` 0), or one of them.
static func spec(c: ValleyWarCampaign, slot: int, realm: int) -> Dictionary:
	var desk := c._desk()
	var courts: Array = desk.courts(slot) if desk != null else []
	var out := {"title": _w("title"), "subtitle": "", "body": _w("body"), "facts": [], "choices": [], "show_hints": true, "realm_material": ValleyWarCampaign.words("card_material")}
	var choices: Array = out["choices"]
	if desk == null or not desk.is_ruler(slot):
		out["body"] = _w("not_ruler")
		courts = []
	elif courts.is_empty():
		out["body"] = _w("nobody")
	for k: Dictionary in courts:
		if realm == 0 and choices.size() < COURTS_SHOWN:
			choices.append({"id": "court:%d" % int(k.realm), "text": _w("court") % RealmWatch._sentence_case(String(k.realm_name)),
				"hint": _w("court_hint") % [String(k.ruler_name), int(k.men), _state(k)], "enabled": true})
		if realm != 0 and int(k.realm) == realm:
			_one(c, slot, k, out)
	choices.append({"id": "close", "text": _w("close"), "hint": "", "enabled": true})
	return out


static func _one(c: ValleyWarCampaign, slot: int, k: Dictionary, out: Dictionary) -> void:
	var town := int(k.town)
	out["subtitle"] = String(k.realm_name)
	out["body"] = _w("one") % [String(k.ruler_name), String(k.realm_name), _state(k)]
	out["facts"] = [{"k": _w("fact.regard"), "v": regard(int(k.opinion))}, {"k": _w("fact.men"), "v": ValleyWarCampaign.words("stands.men") % int(k.men)},
		{"k": _w("fact.treasury"), "v": ValleyWarCampaign.words("treasury") % int(float(c._desk().realm_state(slot).get("treasury", 0.0)))}]
	var choices: Array = out["choices"]
	var why := ""
	match String(k.gift_reason):
		"active":
			why = _w("gift_again") % ValleyWarCampaign.when(int(k.gift_again), c._now())
		"treasury":
			why = _w("gift_poor")
		"at_war":
			why = _w("at_war")
	choices.append({"id": "envoy_gift:%d" % town, "text": _w("gift") % int(k.gift_cost), "hint": _w("gift_hint") if bool(k.gift_ok) else why, "enabled": bool(k.gift_ok)})
	if bool(k.pact):
		choices.append({"id": "break_pact:%d" % town, "text": _w("break"), "hint": _w("break_hint"), "enabled": true})
	else:
		why = ""
		match String(k.pact_reason):
			"cold":
				why = _w("pact_cold")
			"pacted":
				why = _w("pact_bound")
			"at_war":
				why = _w("at_war")
		choices.append({"id": "envoy_pact:%d" % town, "text": _w("pact"), "hint": _w("pact_hint") if bool(k.pact_ok) else why, "enabled": bool(k.pact_ok)})
	choices.append({"id": "courts", "text": _w("back"), "hint": "", "enabled": true})


static func choose(c: ValleyWarCampaign, slot: int, realm: int, choice_id: String) -> Dictionary:
	if choice_id.begins_with("court:"):
		c.show_envoys(slot, int(choice_id.get_slice(":", 1)))
		return {"ok": true}
	if choice_id == "courts":
		c.show_envoys(slot)
		return {"ok": true}
	if choice_id == "close" or c._desk() == null:
		return {"ok": true}
	var r := c._desk().issue(slot, choice_id)
	c._tell(slot, "envoy_sent" if bool(r.get("ok", false)) else "envoy_refused", String(r.get("text", "")) if bool(r.get("ok", false)) else String(r.get("reason_text", "")))
	c.show_envoys(slot, realm)
	return r

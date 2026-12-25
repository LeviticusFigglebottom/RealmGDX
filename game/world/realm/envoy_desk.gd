class_name EnvoyDesk
extends RefCounted
## Envoys in peace (cloud U, docs/cloud/u/WAR.md "Envoys"): what a ruler can say to his neighbours besides war. Asked for at the map
## table; one card lists the courts within reach, a second one court: a gift, a pact, the breaking of a pact, each with its price or
## the reason why not. The rules and the prices are the Chronicle's (players.cpp envoy_check); this reads and orders. No draws.
## SAVE: nothing of its own; pacts are the Chronicle's treaties.

const COURTS_SHOWN := 6


static func _w(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return ValleyWarCampaign.words("envoys." + key)


static func regard(opinion: int) -> String:
	var zzt := Time.get_ticks_usec()
	if opinion >= 300:
		return _w("regard.friend")
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd regard:18")
	if opinion >= 100:
		return _w("regard.warm")
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd regard:20")
	if opinion > -100:
		return _w("regard.even")
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd regard:22")
	return _w("regard.cold") if opinion > -300 else _w("regard.bitter")


static func _state(c: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return _w("state.pact") if bool(c.pact) else _w("state.war") if bool(c.at_war) else _w("state.none")


## The card: every court (`realm` 0), or one of them.
static func spec(c: ValleyWarCampaign, slot: int, realm: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var desk := c._desk()
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd spec:32")
	var courts: Array = desk.courts(slot) if desk != null else []
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd spec:33")
	var out := {"title": _w("title"), "subtitle": "", "body": _w("body"), "facts": [], "choices": [], "show_hints": true, "realm_material": ValleyWarCampaign.words("card_material")}
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd spec:34")
	var choices: Array = out["choices"]
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd spec:35")
	if desk == null or not desk.is_ruler(slot):
		out["body"] = _w("not_ruler")
		courts = []
	elif courts.is_empty():
		out["body"] = _w("nobody")
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd spec:40")
	for k: Dictionary in courts:
		if realm == 0 and choices.size() < COURTS_SHOWN:
			choices.append({"id": "court:%d" % int(k.realm), "text": _w("court") % RealmWatch._sentence_case(String(k.realm_name)),
				"hint": _w("court_hint") % [String(k.ruler_name), int(k.men), _state(k)], "enabled": true})
		if realm != 0 and int(k.realm) == realm:
			_one(c, slot, k, out)
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd spec:46")
	choices.append({"id": "close", "text": _w("close"), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd spec:47")
	return out


static func _one(c: ValleyWarCampaign, slot: int, k: Dictionary, out: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var town := int(k.town)
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd _one:52")
	out["subtitle"] = String(k.realm_name)
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd _one:53")
	out["body"] = _w("one") % [String(k.ruler_name), String(k.realm_name), _state(k)]
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd _one:54")
	out["facts"] = [{"k": _w("fact.regard"), "v": regard(int(k.opinion))}, {"k": _w("fact.men"), "v": ValleyWarCampaign.words("stands.men") % int(k.men)},
		{"k": _w("fact.treasury"), "v": ValleyWarCampaign.words("treasury") % int(float(c._desk().realm_state(slot).get("treasury", 0.0)))}]
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd _one:56")
	var choices: Array = out["choices"]
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd _one:57")
	var why := ""
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd _one:58")
	match String(k.gift_reason):
		"active":
			why = _w("gift_again") % ValleyWarCampaign.when(int(k.gift_again), c._now())
		"treasury":
			why = _w("gift_poor")
		"at_war":
			why = _w("at_war")
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd _one:65")
	choices.append({"id": "envoy_gift:%d" % town, "text": _w("gift") % int(k.gift_cost), "hint": _w("gift_hint") if bool(k.gift_ok) else why, "enabled": bool(k.gift_ok)})
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd _one:66")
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
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd _one:78")
	choices.append({"id": "courts", "text": _w("back"), "hint": "", "enabled": true})


static func choose(c: ValleyWarCampaign, slot: int, realm: int, choice_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if choice_id.begins_with("court:"):
		c.show_envoys(slot, int(choice_id.get_slice(":", 1)))
		return {"ok": true}
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd choose:85")
	if choice_id == "courts":
		c.show_envoys(slot)
		return {"ok": true}
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd choose:88")
	if choice_id == "close" or c._desk() == null:
		return {"ok": true}
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd choose:90")
	var r := c._desk().issue(slot, choice_id)
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd choose:91")
	c._tell(slot, "envoy_sent" if bool(r.get("ok", false)) else "envoy_refused", String(r.get("text", "")) if bool(r.get("ok", false)) else String(r.get("reason_text", "")))
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd choose:92")
	c.show_envoys(slot, realm)
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd choose:93")
	return r


# ------------------------------------------------------------------ embassies at his own court

static func _e(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return ValleyWarCampaign.words("embassy." + key)


static func _key(k: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return "%d|%d" % [int(k.realm), int(k.since)]


## The embassy of `key` while it waits for the slot's answer, else {}.
static func waiting(c: ValleyWarCampaign, slot: int, key: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for k: Dictionary in (c._desk().embassies(slot) if c._desk() != null else []):
		if _key(k) == key:
			return k
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd waiting:111")
	return {}


## Once a Chronicle minute: a new embassy is told and asked in; one that was let wait, again after a day.
static func step(c: ValleyWarCampaign, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	if c._desk() == null:
		return
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd step:118")
	var told: Dictionary = c.slot_state(slot)["told"]
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd step:119")
	for k: Dictionary in c._desk().embassies(slot):
		var key := _key(k)
		var shut := int(told.get("embassy_wait|" + key, -1))
		if not c._told(slot, "embassy|" + key):
			c._mark(slot, "embassy|" + key)
			# Told by the envoy himself, who walks in (WarMessenger); at the board once he is heard, or his hour is over.
			offer(c, slot, k, key, _e("told_demand") % [String(k.realm_name), int(k.coin)] if bool(k.demand) else _e("told_offer") % String(k.realm_name))
		elif shut >= 0 and c._now() - shut >= 1440:
			told.erase("embassy_wait|" + key)
			offer(c, slot, k, key)


static func offer(c: ValleyWarCampaign, slot: int, k: Dictionary, key: String, news := "") -> void:
	var zzt := Time.get_ticks_usec()
	if k.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd offer:134")
	var ask := bool(k.demand)
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd offer:135")
	var way := "demand" if ask else "offer"
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd offer:136")
	var until := ValleyWarCampaign.when(int(k.until), c._now())
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd offer:137")
	var poor := ask and int(k.treasury) < int(k.coin)
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd offer:138")
	var yes := {"id": "pay_demand:%d" % int(k.town), "text": _e("pay"), "hint": _e("poor") % int(k.treasury) if poor else _e("pay_hint") % int(k.coin), "enabled": not poor} if ask \
		else {"id": "envoy_pact:%d" % int(k.town), "text": _e("take"), "hint": _e("take_hint"), "enabled": true}
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd offer:140")
	c._enqueue({"slot": slot, "kind": "embassy", "key": key, "text": news, "from": int(k.realm), "from_name": String(k.realm_name), "until": int(k.until), "spec": {
		"title": _e("title_" + way), "subtitle": String(k.realm_name), "body": _e("body_demand") % [String(k.realm_name), int(k.coin), until] if ask else _e("body_offer") % [String(k.realm_name), until],
		"facts": [{"k": _w("fact.ruler"), "v": String(k.ruler_name)}, {"k": _w("fact.men"), "v": ValleyWarCampaign.words("stands.men") % int(k.men)},
			{"k": ValleyWarCampaign.words("stands.fact.host"), "v": ValleyWarCampaign.words("stands.men") % int(k.our_men)}],
		"choices": [yes, {"id": "send_home:%d" % int(k.town), "text": _e("home_" + way), "hint": _e("home_" + way + "_hint"), "enabled": true},
			{"id": "embassy_later", "text": _e("later"), "hint": _e("later_hint"), "enabled": true}],
		"show_hints": true, "realm_material": ValleyWarCampaign.words("card_material")}})


static func answer(c: ValleyWarCampaign, slot: int, key: String, choice_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if choice_id == "embassy_later" or c._desk() == null:
		c._mark(slot, "embassy_wait|" + key)
		return {"ok": true}
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd answer:153")
	var r := c._desk().issue(slot, choice_id)
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd answer:154")
	if bool(r.get("ok", false)):
		c._tell(slot, "embassy_answered", String(r.get("text", "")))
		c.poll()
	else:
		c._mark(slot, "embassy_wait|" + key)
		c._tell(slot, "envoy_refused", String(r.get("reason_text", "")))
	zzt = LoadTrace.zz(zzt, "envoy_desk.gd answer:160")
	return r

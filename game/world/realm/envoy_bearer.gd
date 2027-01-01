class_name EnvoyBearer
extends RefCounted
## Cloud W, for MQ's small matter that can grow into a war: a strong neighbour asks a tribute of the ruler the player serves, its envoy
## waits five days, and somebody has to carry that ruler's answer to him. The rules are the Chronicle's (players.cpp bear_answer,
## politics.court_subjects); this asks and sends, and holds nothing. No draws, no node, nothing of its own in a save.
##
##   var k := EnvoyBearer.waiting(session, slot)        {} when no envoy waits, else {key, realm, realm_name, ruler_name, town, coin,
##                                                      price_cp, pays (what his own ruler answers), our_ruler_name, capital, men, our_men,
##                                                      since, until (Chronicle minutes)}
##   var r := EnvoyBearer.carry(session, slot, way)     {ok, error, paid, war, way}; war: their heralds ride because of it
##
## The ways: AS_IS word for word, in the ruler's own temper; KINDER half the sting and an eighth of the wars; RUDER half as much again
## of both; PAID the sum out of his own purse, whatever his ruler said. Nobody carries it: on the fifth day a cool letter goes, and a
## quarter of the wars come of it.

const AS_IS := "bear_as_is"
const KINDER := "bear_kinder"
const RUDER := "bear_ruder"
const PAID := "bear_paid"
const WAYS: Array[String] = [AS_IS, KINDER, RUDER, PAID]
const CP_PER_COIN := 10            # the Chronicle's coin in coppers, where its realm does not say (politics.tax_cp_per_coin)   # theme-lint: ok (compiled token)


static func waiting(session: Object, slot: int) -> Dictionary:
	var desk := _desk(session)
	if desk == null:
		return {}
	var now := int(session.get(&"chronicle").call(&"get_tick"))
	for k: Dictionary in desk.court_embassies(slot):
		if now < int(k["until"]):
			return k.merged({"key": "%d|%d" % [int(k["realm"]), int(k["since"])], "price_cp": int(k["coin"]) * _cp_per_coin(session, slot)})   # theme-lint: ok (compiled token)
	return {}


static func carry(session: Object, slot: int, way: String) -> Dictionary:
	var k := waiting(session, slot)
	if k.is_empty() or not way in WAYS:
		return {"ok": false, "error": "nobody_waits", "paid": false, "war": false, "way": way}
	var own := way == PAID
	var purse: ValleyPurse = session.get(&"purse")   # theme-lint: ok (compiled token)
	if own and purse.reconcile(slot) < int(k["price_cp"]):   # theme-lint: ok (compiled token)
		return {"ok": false, "error": "purse", "paid": false, "war": false, "way": way}   # theme-lint: ok (compiled token)
	var r := _desk(session).issue(slot, "%s:%d" % [way, int(k["town"])])
	if not bool(r.get("ok", false)):
		return {"ok": false, "error": String(r.get("reason", "")), "paid": false, "war": false, "way": way}
	if own:
		(session.get(&"surfaces") as ValleySurfaces).credit_coin(slot, -int(k["price_cp"]))   # theme-lint: ok (compiled token)
		purse.adopt(slot)   # theme-lint: ok (compiled token)
	return {"ok": true, "error": "", "paid": own or bool(k["pays"]), "war": at_war(session, slot, int(k["realm"])), "way": way}


## Is the realm he serves at war with `realm` now?
static func at_war(session: Object, slot: int, realm: int) -> bool:
	var me := _desk(session).person_of(slot)
	for w: Dictionary in session.get(&"chronicle").call(&"war_terms", me):
		if int(w["realm"]) == realm:
			return true
	return false


static func _desk(session: Object) -> DirectiveDesk:
	return session.call(&"directive_desk") if session != null and session.has_method(&"directive_desk") else null


static func _cp_per_coin(session: Object, slot: int) -> int:   # theme-lint: ok (compiled token)
	var k: Array = session.get(&"chronicle").call(&"court_embassies", _desk(session).person_of(slot))
	return int((k[0] as Dictionary).get("cp_per_coin", CP_PER_COIN)) if not k.is_empty() else CP_PER_COIN   # theme-lint: ok (compiled token)

class_name CragCamp
extends RefCounted
## The outlaws' camp on the Watchtower Crag is a place with a card and a camp with three living men in it (ValleyCombatEncounters), and the
## two must say the same. While a man of it stands: the card never empties it; who goes in among them by the card has them up and about him;
## who pays has peace there, until the days he paid for are over, or a blow falls. Whoever has killed one of them cannot pay any more.
## At Wilkin's wagon the key is the wagon's. Every other camp of the country is fought on its card, as before.
## Kept in the place's own record: `peace_until`, the first day without it. Words: wild_places.json valley.crag.

const PEACE := "peace_until"
const TRUCE_ID := "crag_paid"
const TRUCE_M := 34.0
const SAME_M := 25.0                     # a camp so near the outlaws' own fire is theirs
const MEN: Array[String] = ["bandit_skirmisher", "bandit_cleaver", "bandit_marksman"]

var _blood := -1.0                       # what the men have left, added up; less than that, and somebody has struck one


static func _ce(lv: Node) -> Object:
	var ce: Variant = lv.get(&"combat_encounters") if lv != null else null
	return ce as Object if ce is Object and is_instance_valid(ce) and (ce as Object).has_method(&"get_target_status") else null


static func home(lv: Node) -> Vector3:
	var ce := _ce(lv)
	var h: Variant = ce.get(&"_bandit_home") if ce != null else null
	return h if h is Vector3 else Vector3.INF


static func is_it(lv: Node, p: Dictionary) -> bool:
	var h := home(lv)
	if String(p.get("poi", "")) != "bandit_camp" or h == Vector3.INF:
		return false
	var at: Vector3 = p["pos"]
	return Vector2(at.x - h.x, at.z - h.z).length() < SAME_M


## {alive, dead, hp} of the three.
static func men(lv: Node) -> Dictionary:
	var out := {"alive": 0, "dead": 0, "hp": 0.0}
	var ce := _ce(lv)
	for id: String in MEN:
		var s: Dictionary = ce.call(&"get_target_status", id) if ce != null else {}
		if s.is_empty():
			continue
		if bool(s.get("alive", false)):
			out["alive"] += 1
			out["hp"] += float(s.get("hp", 0.0))
		else:
			out["dead"] += 1
	return out


## Is this the crag's camp, and does somebody still stand in it?
static func held(lv: Node, p: Dictionary) -> bool:
	return is_it(lv, p) and int(men(lv)["alive"]) > 0


static func words(vp: ValleyPlaces) -> Dictionary:
	return vp.wp.valley.get("crag", {})


## Its rows on the card: what the card says of the men is true of them.
static func rows(lv: Node, vp: ValleyPlaces, p: Dictionary, choices: Array) -> void:
	if not held(lv, p):
		return
	var w := words(vp)
	for c: Dictionary in choices:
		match String(c["id"]):
			"raid":
				c["text"] = String(w["go_in"])
				c["hint"] = WildPlaces.fill(String(w["go_in_hint"]), {"n": String((w["count"] as Array)[clampi(int(men(lv)["alive"]), 0, 3)])})
				c["enabled"] = true
			"pay":
				if int(men(lv)["dead"]) > 0:
					c["enabled"] = false
					c["hint"] = String(w["no_money"])


## The choice made at the crag: {} when it goes on as at any camp.
static func chosen(lv: Node, vp: ValleyPlaces, p: Dictionary, choice: String) -> Dictionary:
	if not held(lv, p):
		return {}
	if choice == "pay" and int(men(lv)["dead"]) > 0:
		return {"ok": false, "text": String(words(vp)["no_money"])}
	if choice != "raid":
		return {}
	vp.store(lv).place(String(p["id"])).erase(PEACE)
	_ce(lv).call(&"clear_truce", TRUCE_ID)
	_ce(lv).call(&"_alert_bandit_camp", "")
	var text := String(words(vp)["they_are_up"])
	vp._toast(lv, text)
	return {"ok": true, "text": text, "live": true, "close": true}


## He has paid: who was after him goes home.
static func paid(lv: Node, vp: ValleyPlaces, p: Dictionary, days: int) -> void:
	if not held(lv, p):
		return
	vp.store(lv).place(String(p["id"]))[PEACE] = ValleyPlaces.today(lv) + days
	_ce(lv).call(&"stand_down")


## Twice a second: the peace he has paid for stands while its days last and no blow has fallen.
func tick(lv: Node, vp: ValleyPlaces) -> void:
	var ce := _ce(lv)
	if ce == null or not ce.has_method(&"set_truce"):
		return
	var now := men(lv)
	var struck := _blood >= 0.0 and float(now["hp"]) < _blood - 0.5
	_blood = float(now["hp"])
	var until := -1
	for p: Dictionary in vp.plan_list:
		if String(p["poi"]) != "bandit_camp" or not is_it(lv, p):
			continue
		var pst: Dictionary = vp.store(lv).place(String(p["id"]))
		if not pst.has(PEACE):
			continue
		if struck:
			pst.erase(PEACE)
			vp._toast(lv, String(words(vp)["broken"]))
		else:
			until = maxi(until, int(pst[PEACE]))
	if until > ValleyPlaces.today(lv) and int(now["alive"]) > 0:
		ce.call(&"set_truce", TRUCE_ID, home(lv), TRUCE_M)
	else:
		ce.call(&"clear_truce", TRUCE_ID)


## Does he stand where the key is the wagon's?
static func at_wagon(lv: Node, pos: Vector3) -> bool:
	var wg := ValleyWagon.of(lv)
	if wg == null or wg.root == null or not is_instance_valid(wg.root):
		return false
	var at := wg.root.global_position
	return Vector2(at.x - pos.x, at.z - pos.z).length() <= ValleyWagon.REACH_M and not wg.interact_candidates(lv, pos, Vector3.ZERO).is_empty()

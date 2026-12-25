class_name TownFates
extends RefCounted
## What the walked town still says of thrones and realms (cloud PR, spec ledger S07): who came to rule and how, which
## realm is gone, the plague at the door. It is the Chronicle's own memory (Chronicle.get_fates, SIM_CONTRACT §20.15):
## a thing nobody living in the town or its realm still holds in mind is not spoken of. Pure reads; no draws.

## So many days back a person tells it unasked, and when asked for news.
const UNASKED_DAYS := 90
const ASKED_DAYS := 360
## One in this many of the townsfolk brings it up unasked.
const TELLERS := 4
const R := preload("res://people/people_rng.gd")


## The matters worth telling here, the town's own realm first, newest first: [{what (heir | coup | claim | fallen |
## plague), line (the symbol's tail), days, ago ("a month ago"), event, realm, ruler, old_ruler, conqueror, home}].
## At most one throne a realm, and only while that ruler still sits on it.
static func of(session: Object) -> Array:
	var zzt := Time.get_ticks_usec()
	var ch: Variant = session.get(&"chronicle") if session != null else null
	zzt = LoadTrace.zz(zzt, "town_fates.gd of:20")
	if not (ch is Object) or not is_instance_valid(ch) or not (ch as Object).has_method(&"get_fates") or not (ch as Object).has_method(&"get_realms"):
		return []
	zzt = LoadTrace.zz(zzt, "town_fates.gd of:22")
	var sid := int(session.get(&"active_settlement_id")) if session.get(&"active_settlement_id") != null else 0
	zzt = LoadTrace.zz(zzt, "town_fates.gd of:23")
	var owner := 0
	zzt = LoadTrace.zz(zzt, "town_fates.gd of:24")
	for s: Variant in (ch as Object).call(&"get_settlements"):
		if s is Dictionary and int((s as Dictionary).get("id", 0)) == sid:
			owner = int((s as Dictionary).get("owner", 0))
			break
	zzt = LoadTrace.zz(zzt, "town_fates.gd of:28")
	var sits := {}
	zzt = LoadTrace.zz(zzt, "town_fates.gd of:29")
	for r: Variant in (ch as Object).call(&"get_realms"):
		if r is Dictionary and bool((r as Dictionary).get("alive", false)):
			sits[int((r as Dictionary).get("id", 0))] = int((r as Dictionary).get("leader", 0))
	zzt = LoadTrace.zz(zzt, "town_fates.gd of:32")
	return pick((ch as Object).call(&"get_fates", sid, ASKED_DAYS), owner, sits)


## `rows` are get_fates' (newest first); `sits` {realm: its ruler now}.
static func pick(rows: Array, owner: int, sits: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var ours: Array = []
	zzt = LoadTrace.zz(zzt, "town_fates.gd pick:38")
	var others: Array = []
	zzt = LoadTrace.zz(zzt, "town_fates.gd pick:39")
	var seen := {}
	zzt = LoadTrace.zz(zzt, "town_fates.gd pick:40")
	for r: Dictionary in rows:
		var what := String(r.get("what", ""))
		var realm := int(r.get("realm", 0))
		if what == "plague":
			if not bool(r.get("here", false)) or seen.has("plague"):
				continue
			seen["plague"] = true
		elif what == "fallen":
			if String(r.get("realm_name", "")) == "" or String(r.get("conqueror_name", "")) == "":
				continue
		else:
			if seen.has(realm) or String(r.get("ruler_name", "")) == "":
				continue
			seen[realm] = true
			# A player on the throne is not told of himself, and a ruler since gone is old news.
			if bool(r.get("ruler_is_player", false)) or int(sits.get(realm, 0)) != int(r.get("ruler", 0)):
				continue
		var how := String(r.get("how", ""))
		var line := what
		if what == "heir":
			line = "heir.%s" % (how if how in ["died", "battle", "gallows"] and String(r.get("old_ruler_name", "")) != "" else "sits")
		elif what in ["coup", "claim"] and String(r.get("old_ruler_name", "")) == "":
			line = "heir.sits"
		elif what == "fallen" and bool(r.get("here", false)):
			line = "fallen.here"
		var home := what == "plague" or realm == owner or line == "fallen.here"
		(ours if home else others).append({"what": what, "line": line, "days": int(r.get("days", 0)), "ago": ago(int(r.get("days", 0))),
			"event": int(r.get("event", 0)), "realm": String(r.get("realm_name", "")), "ruler": String(r.get("ruler_name", "")),
			"old_ruler": String(r.get("old_ruler_name", "")), "conqueror": String(r.get("conqueror_name", "")), "home": home})
	zzt = LoadTrace.zz(zzt, "town_fates.gd pick:69")
	return ours + others


## Does this person bring it up unasked? The same few for as long as it is news (`always`: a town's fall, TownFalls).
static func brings_up(npc: int, f: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return (int(f.get("days", 9999)) <= UNASKED_DAYS or bool(f.get("always", false))) and posmod(R.mix64(npc ^ (int(f.get("event", 0)) * 0x9E37)), TELLERS) == 0


static func ago(days: int) -> String:
	var zzt := Time.get_ticks_usec()
	if days <= 2:
		return "just now"
	zzt = LoadTrace.zz(zzt, "town_fates.gd ago:80")
	if days <= 12:
		return "a few days ago"
	zzt = LoadTrace.zz(zzt, "town_fates.gd ago:82")
	if days <= 24:
		return "two weeks ago"
	zzt = LoadTrace.zz(zzt, "town_fates.gd ago:84")
	if days <= 45:
		return "a month ago"
	zzt = LoadTrace.zz(zzt, "town_fates.gd ago:86")
	if days <= 75:
		return "two months ago"
	zzt = LoadTrace.zz(zzt, "town_fates.gd ago:88")
	return "some months back" if days <= 270 else "last year"

class_name TownReasons
extends RefCounted
## Why the carts have stopped (cloud U; SPEC_LEDGER V154, S06): what troubles the town, and what lies behind it, as somebody who hears
## the news would tell it. The trouble is a Chronicle event that touched this town in the last weeks (a lost caravan, a fire, a war of its
## realm, a siege, hunger, a plague, a price that jumped); the reason is the Chronicle's own chain of causes (`why_events`), never a guess:
## where the chain is empty the teller says that nobody knows. Pure reads; no draws. The words: data/themes/<theme>/realm/war_words.json
## "reasons.*". Asked in a talk (DialogueService "topic:reasons") of those who hear the news: KNOWING.

const DAYS := 60
const BACK := 6000
const MOST := 3
const KNOWING: Array[String] = ["role.merchant", "role.official", "role.noble", "role.guard", "role.priest"]     # theme-lint: ok (compiled role tokens)
## Trouble kinds, the gravest first: one line for each kind at most.
const TROUBLE: Array[String] = ["SiegeLaid", "Sacked", "WarDeclared", "Succession", "PlotRevealed", "FireStarted", "BuildingBurned", "Famine", "Plague", "CaravanLost", "CaravanDelayed", "MonsterRaid", "PriceShock", "Revolt"]
## A trouble of the whole realm, not of the town's own ground.
const REALM_WIDE: Array[String] = ["WarDeclared", "Revolt", "Succession", "PlotRevealed"]


static func knows(role: String, building: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return KNOWING.has(role) or building == "tavern" or building == "market"     # theme-lint: ok (building token)


const WAYS := 12                      # ways to say each step, in the theme's war_words.json (reasons.<step>.0 ..)


static func _w(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return ValleyWarCampaign.words("reasons." + key)


## [{event, kind, cause (event id, 0: none), root, text}], the gravest first, at most MOST. `teller` picks among the ways to say it.
static func rows(ch: Object, sid: int, teller := 0) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_reasons.gd rows:33")
	if ch == null or sid == 0 or not ch.has_method(&"why_events"):
		return out
	zzt = LoadTrace.zz(zzt, "town_reasons.gd rows:35")
	var now := int(ch.call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "town_reasons.gd rows:36")
	var realm := 0
	zzt = LoadTrace.zz(zzt, "town_reasons.gd rows:37")
	for t: Dictionary in ch.call(&"get_settlements"):
		if int(t.id) == sid:
			realm = int(t.get("owner", 0))
	zzt = LoadTrace.zz(zzt, "town_reasons.gd rows:40")
	var last := {}
	zzt = LoadTrace.zz(zzt, "town_reasons.gd rows:41")
	for ev: Dictionary in ch.call(&"events_since", maxi(0, int(ch.call(&"event_count")) - BACK), 0.0, false):
		if now - int(ev.get("tick", 0)) > DAYS * 1440:
			continue
		var kind := String(DirectiveDesk._event_kind_name(int(ev.get("kind", 0))))
		if not TROUBLE.has(kind) or (kind == "Succession" and int(ev.get("subkind", 0)) == 0):      # a crown that passed by right is no trouble
			continue
		var here := int(ev.get("place", 0)) == sid
		var actors: Array = Array(ev.get("actors", [])).map(func(a: Variant) -> int: return ValleyWarCampaign._actor_id(a))
		if not here and kind in ["CaravanLost", "CaravanDelayed"] and actors.has(sid):
			here = true
		if here or (REALM_WIDE.has(kind) and realm != 0 and actors.slice(0, 2).has(realm)):
			last[kind] = ev
	zzt = LoadTrace.zz(zzt, "town_reasons.gd rows:53")
	for kind: String in TROUBLE:
		if last.has(kind) and out.size() < MOST:
			out.append(_row(ch, kind, last[kind], teller))
	zzt = LoadTrace.zz(zzt, "town_reasons.gd rows:56")
	return out


static func _row(ch: Object, kind: String, ev: Dictionary, teller: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var chain: Array = ch.call(&"why_events", int(ev.id))
	zzt = LoadTrace.zz(zzt, "town_reasons.gd _row:61")
	var body := func(e: Dictionary) -> String: return ValleyWarCampaign._sentence(DirectiveDesk._body(String(e.get("text", "")), int(e.get("tick", 0))))
	zzt = LoadTrace.zz(zzt, "town_reasons.gd _row:62")
	var way := func(step: int) -> int: return posmod(teller * [1, 5, 7, 11][step] + step, WAYS)      # not the same three words together from two mouths
	zzt = LoadTrace.zz(zzt, "town_reasons.gd _row:63")
	var out := {"event": int(ev.id), "kind": kind, "cause": 0, "root": 0, "text": _w("what.%d" % way.call(0)) % String(body.call(ev))}
	zzt = LoadTrace.zz(zzt, "town_reasons.gd _row:64")
	if chain.size() < 2:
		out["text"] += " " + _w("nobody_knows.%d" % way.call(3))
		return out
	zzt = LoadTrace.zz(zzt, "town_reasons.gd _row:67")
	out["cause"] = int(chain[1].id)
	zzt = LoadTrace.zz(zzt, "town_reasons.gd _row:68")
	out["text"] += " " + _w("because.%d" % way.call(1)) % String(body.call(chain[1]))
	zzt = LoadTrace.zz(zzt, "town_reasons.gd _row:69")
	if chain.size() > 2:
		out["root"] = int(chain[-1].id)
		out["text"] += " " + _w("behind.%d" % way.call(2)) % String(body.call(chain[-1]))
	zzt = LoadTrace.zz(zzt, "town_reasons.gd _row:72")
	return out

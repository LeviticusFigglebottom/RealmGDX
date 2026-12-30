class_name ChroniclerShelf
extends RefCounted
## Who writes the F11 book, and the other side's book a player may own (order G025, docs/cloud/mq/CHRONICLERS.md). A
## GameSession subsystem ("chroniclers", chunk PLYR, per slot).
##
## Per slot:
##   hands  settlement id (text) -> the writer who keeps that town's book for this reader, until that person dies
##          (ChroniclerVoice's writer Dictionary, with `before`: the name of the dead one they took over from)
##   tellings  the tellings bought, oldest first: {settlement, day, tick, title, writer, rows (as told), people}: written once,
##          read the same for ever, whatever the world does afterwards. Bounded (regulation.books_max).
##
## The writers are living people of the Chronicle, chosen by rule (role, home, realm, then the lowest id): no draw.
## With history.chronicler_bias at 0 nobody holds the pen: hands_for answers [] and the book is the plain one.

const _JourneyKnobs := preload("res://core/journey_knobs.gd")

const SUB_NAME := "chroniclers"
const META := &"chronicler_shelf"
const SCHEMA_VERSION := 1
const KNOB := "history.chronicler_bias"
const TICKS_PER_DAY := 1440
const PERSON_KEYS: Array[String] = ["id", "age", "home_id", "realm"]

var _slots: Dictionary = {}


static func blank() -> Dictionary:
	return {"hands": {}, "tellings": []}


static func of(session: Object) -> ChroniclerShelf:
	if session == null:
		return null
	var cur: ChroniclerShelf = session.get_meta(META) as ChroniclerShelf if session.has_meta(META) else null
	if cur == null:
		cur = ChroniclerShelf.new()
		session.set_meta(META, cur)
	var gs: Variant = session.get(&"game_session")
	if gs is Object and gs != null and (gs as Object).call(&"get_subsystem", SUB_NAME) != cur:
		(gs as Object).call(&"register_subsystem", SUB_NAME, cur)
	return cur


func slot(s: int) -> Dictionary:
	if not _slots.has(s):
		_slots[s] = blank()
	return _slots[s]


## history.chronicler_bias of this journey (0 = the plain voice, 1 = the default, 2 = at its strongest).
static func bias_of(session: Object) -> float:
	var v: Variant = _JourneyKnobs.overrides_of(session).get(KNOB, 1.0)
	return clampf(float(v), 0.0, 2.0) if (v is float or v is int) and is_finite(float(v)) else 1.0


# ------------------------------------------------------------------ choosing the writers

## The world the writers live in, read once: {people, realms, settlements, ctx}.
static func world_of(chronicle: Object, world_seed: int, focus_id: int) -> Dictionary:
	var realms: Array = chronicle.call(&"get_realms")
	var setls: Array = chronicle.call(&"get_settlements")
	var guests: Dictionary = {}
	if chronicle.has_method(&"players"):
		for p: Dictionary in chronicle.call(&"players"):
			guests[int(p.get("person", 0))] = true           # a player keeps no town's book
	var people: Array = (chronicle.call(&"get_notables", 0) as Array).filter(func(n: Dictionary) -> bool: return not guests.has(int(n["id"])))
	return {"people": people, "realms": realms, "settlements": setls, "ctx": ChroniclerVoice.context(setls, realms, world_seed, focus_id)}


## The realms this one has a quarrel with, the bitterest first: those it fights now, the one it broke from, those that
## broke from it.
static func foes_of(realm_id: int, realms: Array) -> Array[int]:
	var out: Array[int] = []
	var mine: Dictionary = {}
	for r: Dictionary in realms:
		if int(r["id"]) == realm_id:
			mine = r
	for e: Variant in mine.get("enemies", []):
		if not out.has(int(e)):
			out.append(int(e))
	if int(mine.get("origin", 0)) != 0 and not out.has(int(mine["origin"])):
		out.append(int(mine["origin"]))
	for r: Dictionary in realms:
		if int(r.get("origin", 0)) == realm_id and not out.has(int(r["id"])):
			out.append(int(r["id"]))
	return out


static func _may_write(n: Dictionary) -> int:
	if int(n.get("age", 0)) < int(ChroniclerVoice.reg("min_age", 16)):
		return 0
	return int((ChroniclerVoice.section("writers").get("roles", {}) as Dictionary).get(String(n.get("role", "")), 0))


static func _writer(n: Dictionary, w: Dictionary, foes: Array[int], town_side := false) -> Dictionary:
	var home := ""
	for s: Dictionary in w["settlements"]:
		if int(s["id"]) == int(n.get("residence", 0)):
			home = ChronicleFormat.tell_twin(String(s.get("name", "")))
	var realm := _realm_of(n, w)
	var traits: Array = []
	for t: Variant in n.get("traits", []):
		traits.append(int(t))
	return {"id": int(n["id"]), "name": String(n["name"]), "role": String(n["role"]), "age": int(n["age"]), "home": home,
		"home_id": int(n.get("residence", 0)), "realm": realm, "realm_name": String((w["ctx"]["realm_names"] as Dictionary).get(realm, "")),
		"traits": traits, "voice": ChroniclerVoice.voice_of(traits, String(n["role"])), "foes": foes, "town_side": town_side}


static func _realm_of(n: Dictionary, w: Dictionary) -> int:
	var over := int(n.get("liege", 0))  # theme-lint: ok (Chronicle person key)
	return over if (w["ctx"]["realm_names"] as Dictionary).has(over) else int((w["ctx"]["owner"] as Dictionary).get(int(n.get("residence", 0)), 0))


## Who keeps the book of this town: somebody who lives there and can write, else somebody of its realm, else anybody.
static func pick_home(w: Dictionary, settlement_id: int) -> Dictionary:
	var realm := int((w["ctx"]["owner"] as Dictionary).get(settlement_id, 0))
	var best: Dictionary = {}
	var top := 0
	for n: Dictionary in w["people"]:
		var pen := _may_write(n)
		if pen <= 0:
			continue
		var score := pen + (1000 if int(n.get("residence", 0)) == settlement_id else 0) + (100 if _realm_of(n, w) == realm else 0)
		if score > top or (score == top and int(n["id"]) < int(best["id"])):
			top = score
			best = n
	return _writer(best, w, foes_of(realm, w["realms"])) if not best.is_empty() else {}


## Who tells the same years from the other side: somebody of the realm the town's own realm quarrels with (its worst
## enemy first, else the greatest other realm), of another temper than the town's writer; when one realm holds
## everything, somebody of another town.
static func pick_other(w: Dictionary, settlement_id: int, home_writer: Dictionary) -> Dictionary:
	var realm := int((w["ctx"]["owner"] as Dictionary).get(settlement_id, 0))
	var against := foes_of(realm, w["realms"])
	var others: Array = (w["realms"] as Array).filter(func(r: Dictionary) -> bool:
		return bool(r.get("alive", false)) and int(r["id"]) != realm and not against.has(int(r["id"])))
	others.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["settlements"]) > int(b["settlements"]) if int(a["settlements"]) != int(b["settlements"]) else int(a["id"]) < int(b["id"]))
	for r: Dictionary in others:
		against.append(int(r["id"]))
	for side: int in against + ([0] as Array[int]):
		var best: Dictionary = {}
		var top := -1
		for n: Dictionary in w["people"]:
			var pen := _may_write(n)
			if pen <= 0 or int(n["id"]) == int(home_writer.get("id", 0)):
				continue
			if (side != 0 and _realm_of(n, w) != side) or (side == 0 and int(n.get("residence", 0)) == settlement_id):
				continue
			var tr: Array = Array(n.get("traits", []))
			var top_trait := 0
			for t: Variant in tr:
				top_trait = maxi(top_trait, absi(int(t)))
			var score := pen * 5 + top_trait + (200 if ChroniclerVoice.voice_of(tr, String(n["role"])) != String(home_writer.get("voice", "")) else 0)
			if score > top or (score == top and int(n["id"]) < int(best["id"])):
				top = score
				best = n
		if not best.is_empty():
			var foes := foes_of(side, w["realms"])
			if side != 0:
				foes.erase(realm)
				foes.insert(0, realm)
			return _writer(best, w, foes, side == 0)
	return {}


# ------------------------------------------------------------------ the hands that lie on the reader's table

## The hands of the book just opened: the town's own first, then every book of these years the slot owns. [] at bias 0.
## Each: {id, title, byline, stands, preface, rows, people, count_left_out, writer}. `book` is ChronicleBook's data.
static func hands_for(book: Dictionary, player_slot: int, session: Object) -> Array:
	var bias := bias_of(session)
	var chronicle: Object = session.get(&"chronicle") as Object if session != null else null
	if bias <= 0.0 or chronicle == null or book.is_empty():
		return []
	var shelf := of(session)
	var sid := int(book.get("settlement_id", 0))
	var w := world_of(chronicle, int(session.get(&"world_seed")), sid)
	var writer := shelf.keeper(w, player_slot, sid)
	if writer.is_empty():
		return []
	var mine: Array = shelf.tellings_of(player_slot, sid)
	var out: Array = [_hand(book, writer, w, bias, String((mine[-1]["writer"] as Dictionary)["name"]) if not mine.is_empty() else "", true)]
	for i in range(mine.size() - 1, -1, -1):
		out.append(mine[i])
	return out


## The living keeper of a town's book for this reader. When the one who kept it has died another takes over, and says so.
func keeper(w: Dictionary, player_slot: int, settlement_id: int) -> Dictionary:
	var hands: Dictionary = slot(player_slot)["hands"]
	var key := str(settlement_id)
	var old: Dictionary = hands.get(key, {})
	if not old.is_empty():
		for n: Dictionary in w["people"]:
			if int(n["id"]) == int(old["id"]):
				var now := _writer(n, w, foes_of(_realm_of(n, w), w["realms"]))
				now["voice"] = old["voice"]                       # the hand stays the hand, though its owner ages and moves
				now["before"] = String(old.get("before", ""))
				hands[key] = now
				return now
	var fresh := pick_home(w, settlement_id)
	if fresh.is_empty():
		return {}
	fresh["before"] = String(old.get("name", ""))
	hands[key] = fresh
	return fresh


static func _hand(book: Dictionary, writer: Dictionary, w: Dictionary, bias: float, rival: String, home: bool) -> Dictionary:
	var page := ChroniclerVoice.section("page")
	var ctx: Dictionary = w["ctx"]
	var voice: Dictionary = ChroniclerVoice.section("voices").get(String(writer["voice"]), {})
	var chapters: Dictionary = book.get("chapters", {})
	var rows := ChroniclerVoice.tell_rows(chapters.get("annals", []), writer, ctx, bias)
	var wid := int(writer["id"])
	var args := {"name": String(writer["name"]), "role": String(writer["role"]).replace("_", " "), "home": String(writer["home"]),
		"leaning": String(voice.get("label", "")), "realm": String(writer["realm_name"]), "place": String(book.get("settlement_name", "")),
		"rival": rival, "Rival": rival, "old": String(writer.get("before", ""))}
	for f: Variant in writer["foes"]:
		if not args.has("foe") and (ctx["realm_names"] as Dictionary).has(int(f)):
			args["foe"] = String(ctx["realm_names"][int(f)])
	var stands := "stands_town" if bool(writer.get("town_side", false)) else ("stands_foe" if args.has("foe") else "stands")
	var preface := String(RealmRng.pick_from(voice.get("preface", [""]), int(ctx["seed"]), wid, RealmRng.STREAM_CNT_TEXT, 0, 3))
	if home and String(args["old"]) != "":
		preface = String(page.get("succession", ""))
	elif rival != "":
		preface += " " + String(RealmRng.pick_from(page.get("jibe_home" if home else "jibe", [""]), int(ctx["seed"]), wid, RealmRng.STREAM_CNT_TEXT, 0, 4))
	var people: Array = []
	for n: Dictionary in chapters.get("notables", []):
		var side := 1 if int(n["id"]) == wid else ChroniclerVoice.side_of_place(writer, int(n.get("residence", 0)), ctx)
		var words: PackedStringArray = []
		for part: String in String(n.get("trait_summary", "")).split(", ", false):
			words.append(ChroniclerVoice.trait_word(part.get_slice(" (", 0).to_lower(), side))
		people.append({"name": n["name"], "role": n["role"], "age": n["age"], "residence_name": n["residence_name"], "nature": ", ".join(words)})
	return {"id": "home" if home else "other", "title": "" if home else String(voice.get("title", "")).format(args), "byline": String(page.get("byline", "")).format(args),
		"stands": String(page.get(stands, "")).format(args), "preface": preface.format(args), "rows": rows, "people": people, "writer": writer}


# ------------------------------------------------------------------ the other side's book, for sale

func tellings_of(player_slot: int, settlement_id: int) -> Array:
	return (slot(player_slot)["tellings"] as Array).filter(func(b: Dictionary) -> bool: return int(b["settlement"]) == settlement_id)


static func price() -> int:
	return int(ChroniclerVoice.reg("price", 14))


## What a trader can put on the table for this slot: {title, name, price}; {} when the plain voice rules, nobody of the
## other side can write, or the slot bought this town's within edition_days.
static func offer(session: Object, player_slot: int) -> Dictionary:
	var w := _sale_world(session, player_slot)
	if w.is_empty():
		return {}
	var writer: Dictionary = w["other"]
	var place := ""
	for s: Dictionary in w["settlements"]:
		if int(s["id"]) == int(w["sid"]):
			place = ChronicleFormat.tell_twin(String(s["name"]))
	var title := String((ChroniclerVoice.section("voices").get(String(writer["voice"]), {}) as Dictionary).get("title", "")).format({"place": place})
	return {"title": title, "name": String(writer["name"]), "price": price()}


static func _sale_world(session: Object, player_slot: int) -> Dictionary:
	var chronicle: Object = session.get(&"chronicle") as Object if session != null else null
	if chronicle == null or bias_of(session) <= 0.0:
		return {}
	var shelf := of(session)
	var sid := int(session.get(&"active_settlement_id"))
	@warning_ignore("integer_division")
	var day := int(chronicle.call(&"get_tick")) / TICKS_PER_DAY
	for b: Dictionary in shelf.tellings_of(player_slot, sid):
		if day - int(b["day"]) < int(ChroniclerVoice.reg("edition_days", 60)):
			return {}
	var w := world_of(chronicle, int(session.get(&"world_seed")), sid)
	var home := shelf.keeper(w, player_slot, sid)
	var other := pick_other(w, sid, home)
	if other.is_empty():
		return {}
	w.merge({"sid": sid, "day": day, "home": home, "other": other})
	return w


## Puts the other side's book on this slot's shelf, written out as of today. Returns the book ({} when none is to be had).
## The coin is the trader's business (ValleyRumours).
static func take(session: Object, player_slot: int) -> Dictionary:
	var w := _sale_world(session, player_slot)
	if w.is_empty():
		return {}
	var data: Dictionary = session.call(&"build_chronicle_book", player_slot, int(w["sid"]))  # theme-lint: ok (ValleySession API name)
	var h := _hand(data, w["other"], w, bias_of(session), String((w["home"] as Dictionary).get("name", "")), false)
	var rows: Array = []
	for r: Dictionary in h["rows"]:
		rows.append({"id": int(r["id"]), "tick": int(r["tick"]), "date": String(r["date"]), "tag": String(r["tag"]), "place_name": String(r["place_name"]),
			"prose": String(r["prose"]), "told": String(r["told"]), "under": String(r["under"]), "why": (r["why"] as Array).slice(0, 3),
			"worldline": bool(r["worldline"]), "great": bool(r["great"]), "omitted": bool(r["omitted"])})
	h["rows"] = rows
	h["settlement"] = int(w["sid"])
	h["day"] = int(w["day"])
	var tellings: Array = of(session).slot(player_slot)["tellings"]
	for i in range(tellings.size() - 1, -1, -1):
		if int(tellings[i]["settlement"]) == int(w["sid"]):
			tellings.remove_at(i)                                   # the new edition takes the old one's place
	tellings.append(h)
	while tellings.size() > int(ChroniclerVoice.reg("tellings_max", 4)):
		tellings.remove_at(0)
	return h


# ------------------------------------------------------------------ GameSession subsystem (PLYR, per slot)

func save_chunk_tag() -> String:
	return "PLYR"


func save_chunk_scope() -> String:
	return "slot"


func on_join_slot(_s: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(s: int) -> void:
	_slots.erase(s)


func to_dict(s: int = -1) -> Dictionary:
	if s < 0 or not _slots.has(s):
		return {}
	return {"schema_version": SCHEMA_VERSION, "hands": (_slots[s]["hands"] as Dictionary).duplicate(true), "tellings": (_slots[s]["tellings"] as Array).duplicate(true)}


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	if not (s is int):
		return {"ok": false, "error": "PLYR.chroniclers needs a slot"}
	var si := int(s)
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].chroniclers is not a Dictionary" % si}
	var dd: Dictionary = d
	if dd.is_empty():
		_slots.erase(si)
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("hands") is Dictionary) or not (dd.get("tellings") is Array):
		return {"ok": false, "error": "PLYR[%d].chroniclers: bad schema" % si}
	var hands: Dictionary = {}
	for k: Variant in (dd["hands"] as Dictionary).keys():
		var hw := _clean_writer(dd["hands"][k])
		if hw.is_empty():
			return {"ok": false, "error": "PLYR[%d].chroniclers: writer of %s malformed" % [si, str(k)]}
		hands[String(k)] = hw
	var tellings: Array = []
	for b: Variant in dd["tellings"]:
		if not (b is Dictionary) or not ((b as Dictionary).get("rows") is Array) or not ((b as Dictionary).get("people") is Array):
			return {"ok": false, "error": "PLYR[%d].chroniclers: telling malformed" % si}
		var bd: Dictionary = (b as Dictionary).duplicate(true)
		bd["writer"] = _clean_writer(bd.get("writer"))
		if (bd["writer"] as Dictionary).is_empty():
			return {"ok": false, "error": "PLYR[%d].chroniclers: telling without a writer" % si}
		bd["settlement"] = int(bd.get("settlement", 0))
		bd["day"] = int(bd.get("day", 0))
		for r: Variant in bd["rows"]:
			if not (r is Dictionary) or not (r as Dictionary).has("told"):
				return {"ok": false, "error": "PLYR[%d].chroniclers: leaf malformed" % si}
			(r as Dictionary)["id"] = int((r as Dictionary).get("id", 0))
			(r as Dictionary)["tick"] = int((r as Dictionary).get("tick", 0))
		for p: Variant in bd["people"]:
			if not (p is Dictionary):
				return {"ok": false, "error": "PLYR[%d].chroniclers: person malformed" % si}
			(p as Dictionary)["age"] = int((p as Dictionary).get("age", 0))
		tellings.append(bd)
	_slots[si] = {"hands": hands, "tellings": tellings}
	return {"ok": true, "error": ""}


static func _clean_writer(v: Variant) -> Dictionary:
	if not (v is Dictionary) or not (v as Dictionary).has("id") or not ((v as Dictionary).get("traits") is Array) or not ((v as Dictionary).get("foes") is Array):
		return {}
	var w: Dictionary = (v as Dictionary).duplicate(true)
	for k: String in PERSON_KEYS:
		w[k] = int(w.get(k, 0))                 # a save's JSON numbers come back as floats
	w["traits"] = (w["traits"] as Array).map(func(x: Variant) -> int: return int(x))
	w["foes"] = (w["foes"] as Array).map(func(x: Variant) -> int: return int(x))
	return w


func state_hash(s: int) -> String:
	return RealmRng.hash_variant(to_dict(s))

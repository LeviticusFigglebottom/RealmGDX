class_name SiteHistory
extends RefCounted
## Cloud DB, spec ledger P24 (docs/cloud/db/LOOT.md "The thing with a true line"): one find a dungeon takes its line from
## a killing in this world's own generated past. Names, place and year are read out of the Chronicle's event log, from
## the log's own sentence of that event (Chronicle.events_since `text`, and the battle a fallen commander fell in from
## Chronicle.why_events); nothing is made up, and what the log does not say is not said. Only what happened before the
## first player joined counts: so one world gives one site the same thing whenever it is opened.
##
## How somebody died says which row of loot.json `history` it is (`how`): a commander fallen in battle and a man hanged
## come first (a person has a name) with a caravan master slain on the road, then a battle or a plundered caravan, then a
## town put to the torch or a realm taken. A world
## with nothing of the kind gives the row "h_plain", whose line is the catalogue's own.
##
## The world remembers each killing once told in the one registry (SiteLootBook.taken, key "hist:<event id>"), so two
## dungeons of one world never tell the same. RealmRng STREAM_CNT_LOOT only.

const PLAIN := "h_plain"
const KEY := "hist:"
const TICKS_PER_YEAR := 518400
const K_PICK := 0x0D4
const VAULT := "sunken_vault"                # the Sunken Vault stands in no roster; this is its site id here

## `how` -> [the log's tag, the sentence as the compiled Chronicle writes it (theme.cpp describe)], best first.
const HOWS: Array = [
	["slain", "DEATH", "^(?<victim>.+) \\((?<role>[^()]+)\\) dies aged \\d+ at (?<place>.+)$"],
	["fallen", "FALLEN", "^(?<victim>.+) \\((?<role>[^()]+)\\) falls leading the host of (?<realm>.+)$"],
	["hanged", "GALLOWS", "^(?<victim>.+) is hanged at (?<place>.+) by order of (?<killer>.+)$"],
	["battle", "BATTLE", "^(?<killer>.+) defeats (?<victim>.+?)(?: near (?<place>.+))? \\((?<n>\\d+) fall\\)$"],
	["raid", "RAID", "^a caravan of (?<victim>.+) is plundered by (?<killer>.+)$"],
	["sack", "SACK", "^(?<killer>.+) puts (?<victim>.+) to the torch$"],
	["realm", "FALL", "^(?<victim>.+) is no more \\(taken by (?<killer>.+)\\)$"],
]
const RANKS: Array = [["slain", "fallen", "hanged"], ["battle", "raid"], ["sack", "realm"]]   # a named person, then the nameless, then a town or a realm
const TAKES := "^(?<killer>.+) takes (?<place>.+) \\(pop \\d+\\) from (?<victim>.+)$"

static var fault := ""                       # planted faults (tests/test_db_history.gd): "invent" gives the victim a made-up name

static var _re: Dictionary = {}


static func _rx(pattern: String) -> RegEx:
	if not _re.has(pattern):
		_re[pattern] = RegEx.create_from_string(pattern)
	return _re[pattern]


## The log's sentence without its tag: {how, <the names in it>} or {} when it tells of no killing.
static func read_line(text: String) -> Dictionary:
	var t := ChronicleFormat.collapse_spaces(text).strip_edges()
	for h: Array in HOWS:
		if not t.begins_with(String(h[1]) + " "):
			continue
		var m := _rx(String(h[2])).search(t.substr(String(h[1]).length() + 1))
		if m == null:
			continue
		var out := {how = String(h[0])}
		for n: Variant in m.names.keys():
			out[String(n)] = m.get_string(String(n))
		return out
	return {}


## Every killing of the world's generated past, in the log's order: [{event, how, killer, victim, year, place, realm, n, log}].
static func killings(chronicle: Object) -> Array:
	var out: Array = []
	if chronicle == null or not chronicle.has_method(&"events_since"):
		return out
	var told := {}
	for e_v: Variant in chronicle.call(&"events_since", 0, 0.0, false):
		var e: Dictionary = e_v
		var text := String(e.get("text", ""))
		if text.begins_with("PLAYER "):          # from here on it is a player's story, not the world's past
			break
		if bool(e.get("secret", false)):
			continue
		var r := read_line(text)
		if r.is_empty() or not _whole(chronicle, int(e.get("id", 0)), r):
			continue
		@warning_ignore("integer_division")
		var year := int(e.get("tick", 0)) / TICKS_PER_YEAR
		var k := {event = int(e.get("id", 0)), how = String(r.how), killer = String(r.get("killer", "")), victim = String(r.get("victim", "")),
			year = year, place = String(r.get("place", "")), realm = String(r.get("realm", "")),
			n = String(r.get("n", "")), log = ChronicleFormat.collapse_spaces(text).strip_edges()}
		var line := "%s|%s|%s|%d" % [k.how, k.killer, k.victim, int(k.year)]
		if told.has(line):                       # two caravans of one town in one year read the same
			continue
		told[line] = true
		out.append(k)
	return out


## Fills in what the sentence leaves to its cause: who a fallen commander fought (the battle he fell in), and the town
## whose fall ended a realm. False when a killing has no killer in the log.
static func _whole(chronicle: Object, event_id: int, r: Dictionary) -> bool:
	if String(r.how) in ["slain", "fallen", "realm"] and chronicle.has_method(&"why_events"):
		var chain: Array = chronicle.call(&"why_events", event_id)
		var causes: Array = Array(((chain[0] as Dictionary).get("causes", []))) if not chain.is_empty() else []
		for c_v: Variant in chain:
			if not causes.has(int((c_v as Dictionary).get("id", 0))):   # its own cause, not what led to that
				continue
			var t := ChronicleFormat.collapse_spaces(String((c_v as Dictionary).get("text", ""))).strip_edges()
			if String(r.how) == "slain":         # a death is a killing only when a host's raid on his caravan brought it
				var raid := read_line(t)
				if String(raid.get("how", "")) == "raid":
					r["killer"] = raid.killer
					break
				continue
			if String(r.how) == "fallen":
				var b := read_line(t)
				if String(b.get("how", "")) == "battle" and r.realm in [b.killer, b.victim]:
					r["killer"] = b.victim if b.killer == r.realm else b.killer
					break
			elif t.begins_with("CAPTURE "):
				var m := _rx(TAKES).search(t.substr(8))
				if m != null and m.get_string("killer") == r.killer and m.get_string("victim") == r.victim:
					r["place"] = m.get_string("place")
					break
	return String(r.get("killer", "")) != "" and String(r.get("victim", "")) != ""


static func _key(k: Dictionary) -> String:
	return KEY + RealmRng.to_hex64(int(k.event))


## The killing a dungeon's find tells of: a person's death before a nameless one, drawn by the site, the next one on when
## another dungeon has told it already. {} when the world's past has none left.
static func pick(chronicle: Object, world_seed: int, site_id: String, save: SiteDungeonSave = null) -> Dictionary:
	var all := killings(chronicle)
	for rank: Array in RANKS:
		var row: Array = all.filter(func(k: Dictionary) -> bool: return rank.has(String(k.how)))
		if row.is_empty():
			continue
		var at := RealmRng.draw_int_range(world_seed, SiteLootRoller.site_eid(site_id), RealmRng.STREAM_CNT_LOOT, K_PICK, 0, 0, row.size() - 1)
		for i in row.size():
			var k: Dictionary = row[(at + i) % row.size()]
			if save == null or not SiteLootBook.is_taken(save, _key(k)):
				return k
	return {}


## The find of site `site_id` as SiteLootGrant makes it: {cls "history", id, killing}, `killing` {} for the plain row.
static func find_for(session: Object, site_id: String) -> Dictionary:
	var ch: Object = session.get(&"chronicle") as Object if session != null else null
	var seed_v := int(session.get(&"world_seed")) if session != null and session.get(&"world_seed") != null else 1
	var k := pick(ch, seed_v, site_id, SiteDungeonSave.of(session)) if ch != null else {}
	if k.is_empty():
		return {cls = "history", id = PLAIN, killing = {}}
	if fault == "invent":
		k["victim"] = "Aldo of Nowhere"
	return {cls = "history", id = "h_" + String(k.how), killing = k}


## The world remembers that this find's killing has been told (SiteLootBook.taken).
static func mark_told(session: Object, f: Dictionary, site_id: String) -> void:
	var save := SiteDungeonSave.of(session)
	var k: Dictionary = f.get("killing", {}) if f.get("killing") is Dictionary else {}
	if save != null and not k.is_empty():
		SiteLootBook.take(save, _key(k), site_id)


## A place outside the site dungeons gives its one find: made, put into the pack, told of once. The ledger's result with
## `line` (what the card says). The Sunken Vault has no session of its own: VaultJourney uses find_for and put.
static func give(session: Object, slot: int, site_id: String, place: String) -> Dictionary:
	var led := SiteLoot.ledger_of(session, slot)
	var save := SiteDungeonSave.of(session)
	if led == null or save == null or SiteLootBook.is_taken(save, KEY + site_id):
		return {"ok": false, "error": "told already"}
	var f := find_for(session, site_id)
	var r := put(led, slot, f, site_id, place)
	if bool(r.get("ok", false)):
		mark_told(session, f, site_id)
		SiteLootBook.take(save, KEY + site_id, site_id)
	return r


## Makes the find `f` into the pack over the ledger's own command.
static func put(led: ItemLedger, slot: int, f: Dictionary, site_id: String, place: String) -> Dictionary:
	var r: Dictionary = led.submit_command(slot, "add_site_find", {site_id = site_id, place = place, finds = [f], cp = 0, goods = []})
	if bool(r.get("ok", false)):
		r["line"] = line_of(led.get_item(slot, int((r.item_ids as Array)[0])))
	return r


# ------------------------------------------------------------------ its words

## `tpl` with the killing's names in it, the walked town's far twin told apart as everywhere (ChronicleFormat).
static func fill(tpl: String, k: Dictionary) -> String:
	var out := tpl
	for w: String in ["killer", "victim", "place", "realm", "n"]:
		out = out.replace("{%s}" % w, ChronicleFormat.tell_twin(String(k.get(w, ""))))
	return ChronicleFormat.capitalize_first(out)


## Name and line of a row for its killing: {name, line}. A row says `line_no_place` when the log names no place.
static func words(row: Dictionary, k: Dictionary) -> Dictionary:
	if k.is_empty():
		return {name = String(row.get("name", "")), line = String(row.get("past", ""))}
	var tpl := String(row.get("line", ""))
	if String(k.get("place", "")) == "" and row.has("line_no_place"):
		tpl = String(row["line_no_place"])
	return {name = fill(String(row.get("name", "")), k), line = fill(tpl, k)}


## The find said in one breath, for a message: "The Rope That Hanged ...: Year 1. ...".
static func sentence(f: Dictionary) -> String:
	var k: Dictionary = f.get("killing", {})
	var w := words(SiteLootCatalog.get_default().row("history", String(f.get("id", PLAIN))), k)
	return "%s. %s%s" % [w.name, "Year %d: " % int(k.year) if not k.is_empty() else "", w.line]


## What the card says of an item with a true line: "Year 1: ...". "" for anything else.
static func line_of(it: ItemModel) -> String:
	if it == null or String(SiteLootGrant.meta(it).get("cls", "")) != "history":
		return ""
	for i in range(it.history.size() - 1, -1, -1):
		var ev: Dictionary = it.history[i]
		if String(ev.get("kind", "")) == "history":
			return "Year %d: %s" % [int(ev.year), String(ev.details)]
	return ""

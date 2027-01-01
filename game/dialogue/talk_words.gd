class_name TalkWords
extends RefCounted
## What people say when nothing in particular is the matter: whole sentences from data/dialogue/everyday.json, by trade, temper and hour,
## in place of the grammar's "Morning." and "Hm?". TalkMenu asks; whose turn it is, it keeps (`turn`: one count for each list and
## journey, so that no sentence comes again, from anybody, before the list is through).

const PATH := "dialogue/everyday.json"
const COLD := -200                    # an opinion below this (of 1000) is greeted by the grammar, which knows how to be curt
const GRIEF_DAYS := 5
const LATE := [22, 5]                 # hours
const TEMPERS := {"timid": [0, -1], "merry": [1, 1], "sour": [1, -1], "greedy": [3, 1], "pious": [4, 1], "hot": [7, 1]}      # which of a Person's eight traits (TextGrammar.POLES), and its sign
const STRONG := 50                    # of 100: from here on a trait is heard in a greeting

const OPENS := "(?i)^(it|it's|that|that's|he|she|he's|she's|they|they're|they've|i was)\\b"      # a sentence that leans on something said before it

static var _doc: Dictionary = {}
static var planted_glue := false      # tests only: the grammar's greeting stays


static func doc() -> Dictionary:
	if _doc.is_empty():
		var j: Variant = DataRoot.load_json(PATH)
		_doc = j if j is Dictionary else {}
	return _doc


## The list a greeting is taken from: [its name in the journey's count, its sentences].
static func greeting(ctx: Dictionary, first: bool, again: bool) -> Array:
	var d := doc()
	var t := String(ctx.get("trade", "commoner"))
	if not (d["anywhere"] as Array).has(t) and not bool(ctx.get("working", false)):
		t = "commoner"
	if again:
		return ["again|" + t, (d["again_today"]["any"] as Array) + (d["again_today"].get(t, []) as Array)]
	if bool(ctx.get("asleep", false)):
		return ["asleep", d["asleep"]]
	if t != "child" and bool(ctx.get("outside", false)) and is_late(ctx):
		return ["night", d["night"]]
	var k := "first" if first else "known"
	if not (d[k] as Dictionary).has(t):
		t = "commoner"
	var out: Array = d[k][t]
	if first and t != "child":
		var temper := temper_of(ctx)
		if temper != "":
			return ["first|%s|%s" % [t, temper], (d["first_temper"][temper] as Array) + out]
	return ["%s|%s" % [k, t], out]


## A word of their own (`p`: SettlementVoice.pick) with what it is about said first, where its sentence does not name it.
static func with_subject(p: Dictionary, kid: bool, turn: int) -> String:
	var text := String(p["text"])
	var d: Dictionary = TalkMenu.doc()["subject"]
	var all: Array = []
	var known := String(p.get("known", ""))
	if known != "":
		known = "our " + known.trim_prefix("its ") if known.begins_with("its ") else known
		all = d["known_kid" if kid else "known"]
	elif d.has(String(p.get("matter", ""))):
		var m: Dictionary = d[String(p["matter"])]
		if RegEx.create_from_string("(?i)" + String(m["names"])).search(text) == null or RegEx.create_from_string(OPENS).search(text) != null:
			all = m["kid" if kid else "say"]
	return text if all.is_empty() or planted_glue else String(all[posmod(turn, all.size())]).format({"known": known}) + " " + text


## {dead: Person, his: the hero did it and they know} of one who has lost husband, wife, kin or lover in the last GRIEF_DAYS; {} for all others.
static func grief(ctx: Dictionary) -> Dictionary:
	var st: Object = ctx["store"]
	var npc := int(ctx["npc"])
	var persons: Dictionary = st.get(&"persons")
	if npc <= 0 or planted_glue:
		return {}
	var now := int(st.get(&"tick"))
	for r: Dictionary in st.call(&"relationships", npc):
		var p: Dictionary = persons.get(int(r.to), {})
		if p.is_empty() or (int(r.bonds) & (PeopleEnums.B_SPOUSE | PeopleEnums.B_KIN | PeopleEnums.B_LOVER)) == 0 or (int(p.flags) & PeopleEnums.P_ALIVE) != 0 \
				or int(p.death_tick) < 0 or now - int(p.death_tick) > GRIEF_DAYS * 1440 or bool(st.call(&"is_player", int(r.to))):
			continue
		return {"dead": int(r.to), "his": _he_did_it(st, npc, int(r.to), int(ctx["pid"]))}
	return {}


static func _he_did_it(st: Object, npc: int, dead: int, pid: int) -> bool:
	for r: Dictionary in st.call(&"info_of", npc):
		var ev: Dictionary = (st.get(&"events") as Dictionary).get(int(r.event), {})
		if not ev.is_empty() and int(ev.get("deed_kind", -1)) == PeopleEnums.deed_kind(&"Kill") and PeopleSim._actor(ev, PeopleEnums.R_AGENT) == pid and PeopleSim._actor(ev, PeopleEnums.R_VICTIM) == dead:
			return true
	return false


static func is_late(ctx: Dictionary) -> bool:
	var h := posmod(TalkMenu.now_of(ctx), 1440) / 60
	return h >= LATE[0] or h < LATE[1]


## The strongest of the tempers one hears; "" for an even one.
static func temper_of(ctx: Dictionary) -> String:
	var tr: Array = Array(((ctx["store"] as Object).get(&"persons") as Dictionary)[int(ctx["npc"])].traits)
	var best := ""
	var most := STRONG - 1
	for k: String in TEMPERS:
		var v := int(tr[TEMPERS[k][0]]) * int(TEMPERS[k][1])
		if v > most:
			most = v
			best = k
	return best


## What they say of themselves at the `n`th day he asks: work, home, what they want, and round again with the next words.
## `own`: what the grammar says; its line about a habit, and its wish, are this person's own and take their turn.
static func about(ctx: Dictionary, n: int, own: Array) -> String:
	var t := String(ctx.get("trade", "commoner"))
	var a: Dictionary = doc()["about"]
	var three: Array = a.get(t, a["commoner"])
	var deep := n % 3
	if deep > 0 and own.size() > (2 if deep == 1 else 1) and (n / 3 + absi(String(ctx.get("key", "")).hash())) % 2 == 0:
		return String((own[1] if deep == 1 else own.back())["text"])
	var l: Array = three[deep]
	return String(l[(n / 3 + absi(String(ctx.get("key", "")).hash())) % l.size()])

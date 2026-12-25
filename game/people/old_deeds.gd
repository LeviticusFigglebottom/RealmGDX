extends RefCounted
## A player's mark, years on (cloud PR, brief item 5): what somebody did for or against a town in the Chronicle is still
## to be met there ten years later by whoever walks in.
##   a word     a resident tells it (tale; ValleyTalk._consequence_line), to the doer as "you", to others by his name
##   a name     the tithe granary is called after who filled it or who burnt it (granary; the prompt and the card)
##   a custom   the town keeps the day of it every year (custom; the notice board says which day, and on it everyone tells)
##   a record   the Chronicle book keeps it among the town's annals however much has happened since (ChronicleBook)
## Read-only and stored nowhere: it is all in the Chronicle's own event log (its DEED events), which every save carries,
## so the same history gives the same marks. No RNG: who tells which deed follows from the person and the day.

const PlayerNames := preload("res://ui/kit/player_words.gd")

const TICKS_PER_DAY := 1440
const DAYS_PER_YEAR := 360
const TICKS_PER_MONTH := TICKS_PER_DAY * 30
const TICKS_PER_YEAR := TICKS_PER_DAY * DAYS_PER_YEAR
## Younger than this a deed is news (ValleyDeedConsequences.talk_line), not a tale.
const OLD_TICKS := TICKS_PER_YEAR
const MIN_IMPORTANCE := 0.3        # a deed is recorded at 0.35 (chronicle/src/players.cpp)
## Chronicle deed subkinds (core_tokens.h DS_*).
const KINDS := {1: "grain", 3: "raid", 4: "burn", 5: "raiders", 6: "feud", 7: "debt", 8: "missing"}
## How the record names the doer: "DEED      <name> <verb>...".
const VERBS := [" delivers ", " raids ", " sets fire ", " slays ", " mediates ", " settles ", " brings home "]
## Less grain than this (Chronicle units, 400 a measure) feeds a household, not a town: no name, no custom for it.
const GRAIN_OF_NOTE := 1200

## {you}: told to the doer. {who}: told of him to anyone else. {n} is "nine years".
const TALES := {
	"grain": {
		"you": ["You filled our granary {n} ago. My children grew on that bread.", "It's you. {N} on, and we still say a grace for the grain you brought.",
			"I'd know you anywhere. You brought grain when the bins were low, {n} back.", "You'll not pay for bread at my table. Not after the grain, {n} ago."],
		"who": ["{who} filled our granary once, {n} ago. We ate because of it.", "Ask at the granary who {who} was. It's {n} since, and we've not forgotten.",
			"My mother saved a handful of the grain {who} brought. {N} old, and she won't sow it.", "There was a hungry time, {n} back. {who} came with grain."]},
	"burn": {
		"you": ["I know your face. The granary burnt {n} ago, and I smell it yet.", "{N}, and you walk in here as if the granary never burnt.",
			"We buried people after the fire you lit. {N} doesn't change that.", "Keep your hands where I can see them. We remember the granary, {n} on."],
		"who": ["{who} burnt our granary {n} ago. We still count the bins every night.", "The winter after {who} lit the granary was the worst I've known. That was {n} back.",
			"No one names a child after {who} here. Not since the fire, {n} ago.", "You'll see folk look twice at a stranger with a torch. That's {who}'s doing, {n} back."]},
	"raiders": {
		"you": ["You cut down the raiders {n} ago. I've walked the crag road alone ever since.", "It was you who cleared the road, {n} back. The watch still drinks to it.",
			"My boy plays at being you, the day you killed the raiders. {N} ago, and he wasn't even there.", "{N} without a raid. We know whom to thank."],
		"who": ["{who} killed the raiders' captain {n} ago. The road's been ours since.", "Before {who} came we barred the gate at noon. That's {n} ago now.",
			"The watch tells every recruit about {who} and the raiders. {N} on, it's grown a little.", "It was {who} who cleared the crag road, {n} back."]},
	"feud": {
		"you": ["Two families share a well here because of you. {N} now.", "You made peace between them {n} ago. It held.",
			"I never thought that feud would end. You ended it, {n} back.", "They married, you know. The two houses you reconciled, {n} ago."],
		"who": ["{who} talked two houses out of a feud here, {n} ago. It held.", "Those two families were at knives until {who} sat them down. {N} back, that was.",
			"If you've a quarrel, settle it as {who} did ours, {n} ago: at one table.", "We've had no blood feud since {who} ended the last. {N} now."]},
	"debt": {
		"you": ["You paid what wasn't yours to pay, {n} ago. That house still stands.", "Someone here kept their roof because of you. {N} now.",
			"I don't forget who settled that debt, {n} back.", "The lender still grumbles about you. {N}, and he was paid in full."],
		"who": ["{who} paid another man's debt here, {n} ago, and asked nothing.", "There's a house in this town still standing because {who} paid for it. {N} back.",
			"People say {who} was rich. I say kind. It's {n} since.", "When a lender presses too hard here, someone says {who}'s name. {N} on."]},
	"missing": {
		"you": ["You brought our people home, {n} ago. One of them was mine.", "{N} since you brought them back. Sit, please.",
			"We'd stopped looking. You hadn't. That was {n} ago.", "There are three at my table who'd not be there but for you, {n} back."],
		"who": ["{who} brought our missing home, {n} ago, when we'd stopped looking.", "One of those {who} brought back still lives here. {N} now.",
			"We keep a lamp lit for the lost. It's worked once: {who}, {n} ago.", "{N} back, people went missing. {who} went and fetched them."]},
	"raid": {
		"you": ["A cart never reached us, {n} ago. I've always had a thought about whose work it was.", "You were seen near that caravan. {N} is not so long.",
			"The carters spit when they hear your name. {N}, and they still do.", "I lost a brother's wages on that caravan, {n} ago. Good day."],
		"who": ["{who} robbed a caravan bound for us, {n} ago. The carters still ask for guards.", "Carts come in pairs here since {who} took one. {N} back.",
			"If you meet {who} on the road, hold on to your purse. {N} ago we didn't.", "We went without for a season because of {who}. {N} ago now."]},
}
## The day the town keeps, by deed.
const DAYS_KEPT := {"grain": "Bread Day", "burn": "Ash Night", "raiders": "Clear Road Day", "feud": "One Table Day", "missing": "Homecoming"}
const WHY_KEPT := {"grain": "{who} filled the granary", "burn": "{who} burnt the granary", "raiders": "{who} killed the raiders' captain",
	"feud": "{who} ended the feud", "missing": "{who} brought the missing home"}

static var _cache := {}               # Chronicle instance id -> {n, last, rows}


## Every deed in the Chronicle's log, oldest first: {kind, place, person, who, tick, amount, event}. The log is read once
## and then only its new end; a log that is not the same one any more (a loaded save) is read again.
static func deeds(ch: Object) -> Array:
	var zzt := Time.get_ticks_usec()
	if ch == null:
		return []
	zzt = LoadTrace.zz(zzt, "old_deeds.gd deeds:78")
	var n := int(ch.call(&"event_count"))
	zzt = LoadTrace.zz(zzt, "old_deeds.gd deeds:79")
	var key := ch.get_instance_id()
	zzt = LoadTrace.zz(zzt, "old_deeds.gd deeds:80")
	var c: Dictionary = _cache.get(key, {})
	zzt = LoadTrace.zz(zzt, "old_deeds.gd deeds:81")
	if not c.is_empty():
		var same := int(c.n) <= n
		if same and int(c.n) > 0:
			var seam: Array = ch.call(&"events_since", int(c.n) - 1, 0.0, false) if n - int(c.n) < 64 else []
			same = not seam.is_empty() and _stamp(seam[0]) == String(c.last)
		if same and int(c.n) == n:
			return c.rows
		if not same:
			c = {}
	zzt = LoadTrace.zz(zzt, "old_deeds.gd deeds:90")
	var rows: Array = c.get("rows", [])
	zzt = LoadTrace.zz(zzt, "old_deeds.gd deeds:91")
	for ev_v: Variant in ch.call(&"events_since", int(c.get("n", 0)), MIN_IMPORTANCE, false):
		var ev: Dictionary = ev_v
		var raw := String(ev.get("text", ""))
		if not raw.begins_with("DEED ") or bool(ev.get("secret", false)) or not KINDS.has(int(ev.get("subkind", 0))):
			continue
		var actors: Array = ev.get("actors", [])
		rows.append({"kind": String(KINDS[int(ev.subkind)]), "place": int(ev.get("place", 0)), "event": int(ev.get("id", 0)),
			"person": int((actors[0] as Dictionary).get("id", 0)) if not actors.is_empty() else 0,
			"who": _doer(raw), "tick": int(ev.get("tick", 0)), "amount": int(ev.get("payload1", 0))})
	zzt = LoadTrace.zz(zzt, "old_deeds.gd deeds:100")
	var last := ""
	zzt = LoadTrace.zz(zzt, "old_deeds.gd deeds:101")
	if n > 0:
		var tail: Array = ch.call(&"events_since", n - 1, 0.0, false)
		last = _stamp(tail[0]) if not tail.is_empty() else ""
	zzt = LoadTrace.zz(zzt, "old_deeds.gd deeds:104")
	if _cache.size() > 8:
		_cache.clear()
	zzt = LoadTrace.zz(zzt, "old_deeds.gd deeds:106")
	_cache[key] = {"n": n, "last": last, "rows": rows}
	zzt = LoadTrace.zz(zzt, "old_deeds.gd deeds:107")
	return rows


static func _stamp(ev: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return "%d|%d|%d|%s" % [int(ev.get("id", 0)), int(ev.get("tick", 0)), int(ev.get("place", 0)), String(ev.get("text", ""))]


static func _doer(raw: String) -> String:
	var zzt := Time.get_ticks_usec()
	var body := raw.trim_prefix("DEED").strip_edges()
	zzt = LoadTrace.zz(zzt, "old_deeds.gd _doer:116")
	for v: String in VERBS:
		var at := body.find(v)
		if at > 0:
			return body.left(at)
	zzt = LoadTrace.zz(zzt, "old_deeds.gd _doer:120")
	return "a stranger"


## The deeds done in town `sid` a year ago or more, newest first, one of each kind (the newest of it).
static func of_town(ch: Object, sid: int) -> Array:
	var zzt := Time.get_ticks_usec()
	if ch == null:
		return []
	zzt = LoadTrace.zz(zzt, "old_deeds.gd of_town:127")
	var now := int(ch.call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "old_deeds.gd of_town:128")
	var seen := {}
	zzt = LoadTrace.zz(zzt, "old_deeds.gd of_town:129")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "old_deeds.gd of_town:130")
	var all := deeds(ch)
	zzt = LoadTrace.zz(zzt, "old_deeds.gd of_town:131")
	for i in range(all.size() - 1, -1, -1):
		var d: Dictionary = all[i]
		if int(d.place) != sid or now - int(d.tick) < OLD_TICKS or seen.has(d.kind):
			continue
		seen[d.kind] = true
		out.append(d)
	zzt = LoadTrace.zz(zzt, "old_deeds.gd of_town:137")
	return out


static func person_of_slot(ch: Object, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	if ch != null and ch.has_method(&"players"):
		for p_v: Variant in ch.call(&"players"):
			if p_v is Dictionary and int((p_v as Dictionary).get("slot", -1)) == slot:
				return int((p_v as Dictionary).get("person", 0))
	zzt = LoadTrace.zz(zzt, "old_deeds.gd person_of_slot:145")
	return 0


## The doer's name as `slot` reads it: the journey's own name for his own hero, else the record's.
static func name_of(ch: Object, d: Dictionary, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	if int(d.person) != 0 and int(d.person) == person_of_slot(ch, slot) and PlayerNames.hero_name(slot) != "":
		return PlayerNames.hero_name(slot)
	zzt = LoadTrace.zz(zzt, "old_deeds.gd name_of:152")
	return String(d.who)


const _NUM := ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"]


## "a year", "nine years", "forty years or so".
static func years_words(ticks: int) -> String:
	var zzt := Time.get_ticks_usec()
	@warning_ignore("integer_division")
	zzt = LoadTrace.zz(zzt, "old_deeds.gd years_words:161")
	var n := maxi(1, ticks / TICKS_PER_YEAR)
	zzt = LoadTrace.zz(zzt, "old_deeds.gd years_words:162")
	if n == 1:
		return "a year"
	zzt = LoadTrace.zz(zzt, "old_deeds.gd years_words:164")
	if n < _NUM.size():
		return "%s years" % _NUM[n]
	zzt = LoadTrace.zz(zzt, "old_deeds.gd years_words:166")
	return "%d years" % n if n < 100 else "a hundred years and more"


static func _fill(line: String, who: String, n: String) -> String:
	var zzt := Time.get_ticks_usec()
	var t := line.replace("{who}", who).replace("{n}", n).replace("{N}", n.left(1).to_upper() + n.substr(1))
	zzt = LoadTrace.zz(zzt, "old_deeds.gd _fill:171")
	return t.left(1).to_upper() + t.substr(1)


## What resident `npc` tells `slot`'s player of the old days on opening a talk ("" most of the time: about one resident
## in three has a tale on any day; on a day the town keeps, everybody has that one).
static func tale(ch: Object, sid: int, slot: int, npc: int) -> String:
	var zzt := Time.get_ticks_usec()
	var ds := of_town(ch, sid)
	zzt = LoadTrace.zz(zzt, "old_deeds.gd tale:178")
	if ds.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "old_deeds.gd tale:180")
	var now := int(ch.call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "old_deeds.gd tale:181")
	@warning_ignore("integer_division")
	zzt = LoadTrace.zz(zzt, "old_deeds.gd tale:182")
	var day := now / TICKS_PER_DAY
	zzt = LoadTrace.zz(zzt, "old_deeds.gd tale:183")
	var pick := posmod(npc * 7 + day * 5, 3 * ds.size())
	zzt = LoadTrace.zz(zzt, "old_deeds.gd tale:184")
	var d: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "old_deeds.gd tale:185")
	for k: Dictionary in ds:
		if DAYS_KEPT.has(k.kind) and _of_note(k) and is_kept_today(k, now):
			d = k
			break
	zzt = LoadTrace.zz(zzt, "old_deeds.gd tale:189")
	if d.is_empty():
		if pick >= ds.size():
			return ""
		d = ds[pick]
	zzt = LoadTrace.zz(zzt, "old_deeds.gd tale:193")
	var mine := int(d.person) != 0 and int(d.person) == person_of_slot(ch, slot)
	zzt = LoadTrace.zz(zzt, "old_deeds.gd tale:194")
	var pool: Array = (TALES[d.kind] as Dictionary)["you" if mine else "who"]
	zzt = LoadTrace.zz(zzt, "old_deeds.gd tale:195")
	return _fill(String(pool[posmod(npc + day, pool.size())]), String(d.who), years_words(now - int(d.tick)))


static func _of_note(d: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return String(d.kind) != "grain" or int(d.amount) >= GRAIN_OF_NOTE


## What the granary is called: {} (nothing done to it, or not of note), else {title, line}.
static func granary(ch: Object, sid: int, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for d: Dictionary in of_town(ch, sid):
		if not (String(d.kind) in ["grain", "burn"]) or not _of_note(d):
			continue
		var who := name_of(ch, d, slot)
		var first := who.get_slice(" ", 0)
		@warning_ignore("integer_division")
		var year := int(d.tick) / TICKS_PER_YEAR
		if String(d.kind) == "grain":
			return {"title": "%s Granary" % possessive(first), "line": "Cut over the door: \"%s filled this house in Year %d.\"" % [who, year]}
		return {"title": "%s Fire" % possessive(first), "line": "Nobody here calls it the tithe granary now. %s set it alight in Year %d." % [who, year]}
	zzt = LoadTrace.zz(zzt, "old_deeds.gd granary:214")
	return {}


static func possessive(first: String) -> String:
	var zzt := Time.get_ticks_usec()
	return first + ("'" if first.ends_with("s") else "'s")


static func day_of_year(tick: int) -> int:
	var zzt := Time.get_ticks_usec()
	@warning_ignore("integer_division")
	zzt = LoadTrace.zz(zzt, "old_deeds.gd day_of_year:223")
	return posmod(tick / TICKS_PER_DAY, DAYS_PER_YEAR)


static func is_kept_today(d: Dictionary, now: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return day_of_year(int(d.tick)) == day_of_year(now)


## The days this town keeps: [{name, when, why, days_to}], the soonest first, two at most.
static func customs(ch: Object, sid: int, slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "old_deeds.gd customs:233")
	if ch == null:
		return out
	zzt = LoadTrace.zz(zzt, "old_deeds.gd customs:235")
	var now := int(ch.call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "old_deeds.gd customs:236")
	for d: Dictionary in of_town(ch, sid):
		if not DAYS_KEPT.has(d.kind) or not _of_note(d):
			continue
		var doy := day_of_year(int(d.tick))
		@warning_ignore("integer_division")
		var raw := "Y%d M%02d D%02d" % [0, doy / 30 + 1, doy % 30 + 1]
		out.append({"name": String(DAYS_KEPT[d.kind]), "when": PlayerNames.date_words(raw).get_slice(",", 0),
			"why": _fill(String(WHY_KEPT[d.kind]), name_of(ch, d, slot), ""), "days_to": posmod(doy - day_of_year(now), DAYS_PER_YEAR),
			"years": years_words(now - int(d.tick))})
	zzt = LoadTrace.zz(zzt, "old_deeds.gd customs:245")
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.days_to) < int(b.days_to))
	zzt = LoadTrace.zz(zzt, "old_deeds.gd customs:246")
	return out.slice(0, 2)

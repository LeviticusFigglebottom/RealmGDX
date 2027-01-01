extends RefCounted
## What the walked town says about its own troubles (cloud P; docs/VISION.md section 2.1): barks, greetings, a talk
## topic, the shopkeeper's price talk and the notice board's words for each TownPressure matter (siege, famine, fire,
## ruins, war, hunger, unrest, want, plenty) at each TownStory stage (coming, here, easing, over), and the quiet talk
## of a town with nothing wrong. Pure presentation: it reads the PersonStore (town_story, town_names, people, events,
## info) and realises theme grammar symbols; it never changes sim state.
##
## Symbols (data/themes/<theme>/dialogue/town.json; the symbol name is the line's localisation key):
##   town.<reason>.<stage>         what a person says of it (greetings, the "How are things?" topic)
##   town.bark.<reason>.<stage>    a short shout of it for a caption (town.bark.quiet in a quiet town)
##   town.price.<reason>           a shopkeeper on what it does to prices (town.price.quiet when nothing is wrong)
##   town.notice.<reason>.<stage>  the notice board's posting
##   town.deed.<key>               a remark on what the player did about it (fought_fire, brought_grain, rebuilt,
##                                 set_fire, stole_in_need, gave, left)
##   town.quiet                    talk of a quiet town
## Lines carry voice tags (voice.json: traits, mood, opinion of the player, role) and `when` predicates on the
## context below, so a timid baker and a bold guard say different things about the same siege.
##
## The town talks of TownStory.live_matters: plenty or want that has lasted SETTLED_DAYS is ordinary life again.
## Who speaks of what: each speaker weighs the town's matters by stage (here over coming over easing over over), by
## how bad it is, by what their role cares about (a guard about the siege, a merchant about hunger), by temper (the
## timid speak of what is coming, the bold of what is here) and by their losses (kin dead in the last LOSS_DAYS).
##
## Context added under `town`: reason, stage, days, since, settlement, realm, ruler, enemy, building, loss, deed.

const Story := preload("res://people/town_story.gd")
const Ctx := preload("res://dialogue/dialogue_context.gd")
const E := preload("res://people/people_enums.gd")
const R := preload("res://people/people_rng.gd")

const STAGE_W := {"here": 4.0, "coming": 2.5, "easing": 1.8, "over": 1.0}
const ROLE_CARE := {
	"role.guard": {"siege": 2.5, "war": 2.5, "unrest": 2.5, "fire": 1.5},
	"role.soldier": {"siege": 2.5, "war": 2.5, "unrest": 2.0},
	"role.merchant": {"hunger": 2.0, "famine": 2.0, "want": 2.0, "plenty": 2.0, "siege": 1.5},
	"role.farmer": {"hunger": 2.0, "famine": 2.5, "plenty": 1.5},
	"role.priest": {"plague": 2.5, "famine": 1.5, "fire": 1.5, "ruins": 1.5, "unrest": 1.5},
	"role.laborer": {"ruins": 2.0, "fire": 1.5, "want": 1.5},
	"role.artisan": {"ruins": 2.0, "want": 1.5, "plenty": 1.5},
	"role.noble": {"war": 2.0, "unrest": 2.0, "siege": 1.5},
	"role.official": {"plague": 1.5, "unrest": 2.0, "famine": 1.5, "war": 1.5},
}
## A fire is what a town talks of that evening and the next day, before its other cares.
const FRESH_FIRE_DAYS := 2
const FRESH_FIRE_W := 40.0          # against three other cares at once (hunger here, a famine and unrest coming) 16 left it to a coin
## Matters a death in the family makes personal.
const GRIEF := ["siege", "fire", "ruins", "war", "famine", "plague"]
const LOSS_DAYS := 60
const DEED_DAYS := 30
## How long the town holds it against a player that they left while a hard matter was here.
const LEFT_DAYS := 60
## Which player deeds a matter brings to mind: deed key -> matters it speaks to.
const DEED_FOR := {
	"fought_fire": ["fire", "ruins"], "rebuilt": ["ruins", "fire"], "set_fire": ["fire", "ruins"],
	"brought_grain": ["famine", "hunger", "want", "siege"], "stole_in_need": ["famine", "hunger", "siege", "want"],
	"gave": ["famine", "hunger", "want", "ruins", "fire", "siege"],
}


## Has the theme words for this matter? (A villain's rule, "tyrant", is a matter of the town's with songs, and no sentence: whoever was asked
## how things are said nothing.)
static func has_words(grammar: Object, m: Dictionary) -> bool:
	return grammar == null or grammar.has_symbol("town.%s.%s" % [String(m.reason), String(m.stage)])


## The matter `speaker` would talk about now ({} when the town has none): {reason, stage, days, since}.
static func pick_matter(store: Object, speaker: int, seed: int, grammar: Object = null) -> Dictionary:
	var ms: Array = Story.live_matters(store.town_story, int(store.tick)).filter(func(m: Dictionary) -> bool: return has_words(grammar, m))
	if ms.is_empty():
		return {}
	var p: Dictionary = store.persons.get(speaker, {})
	var role := String(store.token(int(p.get("role", 0)))) if not p.is_empty() else ""
	var tr: Array = p.get("traits", []) if not p.is_empty() else []
	var lost := loss_of(store, speaker) != ""
	var care: Dictionary = ROLE_CARE.get(role, {})
	var ws: Array = []
	var n := ms.size()
	for i in n:
		var m: Dictionary = ms[i]
		var r := String(m.reason)
		var st := String(m.stage)
		var w := float(STAGE_W.get(st, 1.0)) * (1.0 + 0.6 * float(n - i) / float(n)) * float(care.get(r, 1.0))
		if st == "coming" and E.pole(tr, &"timid") >= 40:
			w *= 1.8
		if st == "here" and E.pole(tr, &"bold") >= 40:
			w *= 1.3
		if (st == "easing" or st == "over") and E.pole(tr, &"kind") >= 40:
			w *= 1.3
		if r == "fire" and st in ["here", "easing"] and int(m.get("since", 99)) < FRESH_FIRE_DAYS:
			w *= FRESH_FIRE_W
		if lost and r in GRIEF and st != "coming":
			w *= 1.6
		if r == "siege" and st == "here":
			w *= n      # a host before the walls is not drowned by however long a list of other troubles
		ws.append(w)
	var tot := 0.0
	for w: float in ws:
		tot += w
	var x := R.Local.new(R.mix64(seed ^ speaker)).unit() * tot
	for i in n:
		x -= float(ws[i])
		if x <= 0.0:
			return ms[i]
	return ms[n - 1]


## First name of kin (spouse or blood) of `speaker` who died in the last LOSS_DAYS, or "".
static func loss_of(store: Object, speaker: int) -> String:
	var kin := {}
	for r: Dictionary in store.relationships(speaker):
		if int(r.bonds) & (E.B_KIN | E.B_SPOUSE):
			kin[int(r.to)] = true
	if kin.is_empty():
		return ""
	var death := E.event_kind(&"Death")
	var cutoff := int(store.tick) - LOSS_DAYS * Story.DAY
	var best := 0
	var who := 0
	for id_v: Variant in store.events:
		var ev: Dictionary = store.events[id_v]
		if int(ev.kind) != death or int(ev.tick) < cutoff:
			continue
		for a: Array in ev.actors:
			if kin.has(int(a[0])) and int(id_v) > best:
				best = int(id_v)
				who = int(a[0])
	return store.first_name(who) if who != 0 else ""


## Whether `holder` knows of event `ev_id` (an Info row: saw it, or heard it at the nightly mingling).
static func knows(store: Object, holder: int, ev_id: int) -> bool:
	for r: Dictionary in store.info.get(holder, []):
		if int(r.event) == ev_id:
			return true
	return false


## What `speaker` knows the player did about the town's troubles lately, worst-placed first for `matter`:
## {key, event} or {} (deed keys of DEED_FOR, or "left" when the player was away while a hard matter was here).
static func player_deed(store: Object, speaker: int, player: int, matter: Dictionary) -> Dictionary:
	if player == 0 or not store.persons.has(player):
		return {}
	var reason := String(matter.get("reason", ""))
	var cutoff := int(store.tick) - DEED_DAYS * Story.DAY
	var deed_ev := E.event_kind(&"Deed")
	var best := {}
	var best_id := 0
	for id_v: Variant in store.events:
		var ev: Dictionary = store.events[id_v]
		if int(ev.kind) != deed_ev or int(ev.tick) < cutoff or (ev.actors as Array).is_empty() or int(ev.actors[0][0]) != player:
			continue
		var key := _deed_key(store, ev)
		if key == "" or not (reason in (DEED_FOR[key] as Array)):
			continue
		if int(id_v) > best_id and knows(store, speaker, int(id_v)):
			best_id = int(id_v)
			best = {"key": key, "event": int(id_v)}
	if not best.is_empty():
		return best
	var left := Story.left_during(store.town_story, int(store.town_story.get("sid", 0)), player)
	if not left.is_empty() and int(store.tick) - int(left[1]) <= LEFT_DAYS * Story.DAY \
			and (reason == String(left[0]) or reason == "" or not (reason in Story.HARD)):
		return {"key": "left", "event": 0}
	return {}


static func _deed_key(store: Object, ev: Dictionary) -> String:
	var dk := String(E.DEED_KINDS[int(ev.get("deed_kind", 0))]) if int(ev.get("deed_kind", 0)) < E.DEED_KINDS.size() else ""
	var sub := String(store.token(int(ev.get("subkind", 0))))
	match dk:
		"Extinguish":
			return "fought_fire"
		"Build", "Repair":
			return "rebuilt"
		"Arson":
			return "set_fire"
		"Theft", "Pickpocket":
			return "stole_in_need"
		"Gift":
			return "brought_grain" if sub == "grain" else "gave"
	return ""


## The list `sym` is said from: a child has a child's words for it, whatever it is.
static func _childs(ctx: Dictionary, grammar: Object, sym: String, of: String) -> String:
	if String((ctx["speaker"] as Dictionary).get("age_band", "")) != "child":
		return sym
	var own := "town.child." + ("deed" if sym.begins_with("town.deed.") else of)
	return own if grammar.has_symbol(own) else sym


## The `town` context block for `matter` as `speaker` sees it.
static func town_ctx(store: Object, speaker: int, matter: Dictionary, deed: Dictionary = {}) -> Dictionary:
	var nm: Dictionary = store.town_names
	var si: Dictionary = store.settlement_info
	var t := {
		"reason": String(matter.get("reason", "")), "stage": String(matter.get("stage", "")),
		"days": int(matter.get("days", 0)), "since": int(matter.get("since", 0)),
		"settlement": String(nm.get("settlement", si.get("name", ""))),
		"deed": String(deed.get("key", "")),
	}
	for k: String in ["realm", "ruler", "enemy", "building"]:
		if String(nm.get(k, "")) != "":
			t[k] = String(nm[k])
	var loss := loss_of(store, speaker)
	if loss != "":
		t["loss"] = loss
	return t


static var planted_ever_dear := false      # tests: as it was, a war long over still made iron dear


## Whether a trouble still lies on the prices: not when it is over, and a war not once there is peace (cloud W: a week after it the
## innkeeper blamed it for iron that was cheap again).
static func presses(matter: Dictionary) -> bool:
	var st := String(matter.stage)
	return st != Story.OVER and not (st == Story.EASING and String(matter.reason) == "war")


## One line for `purpose` ("bark": short, town.bark.*; "greet", "talk", "prices", "notice") from `speaker` to `player` (0: nobody in
## particular). Returns {text, symbol, reason, stage, deed} or {} when there is nothing to say for that purpose
## (a greeting in a quiet town, a theme without the symbol). `memory` (a DialogueMemory) keeps a line from being
## said again within its window.
static func line(store: Object, grammar: Object, speaker: int, player: int, purpose: String, seed: int,
		memory: Object = null, overrides: Dictionary = {}, max_len: int = 0) -> Dictionary:
	if store == null or grammar == null or not store.persons.has(speaker):
		return {}
	var matter := pick_matter(store, speaker, seed, grammar)
	if matter.is_empty() and not Story.live_matters(store.town_story, int(store.tick)).is_empty():
		return {}                            # there is something, and nobody has words for it: not that all is well
	var deed := player_deed(store, speaker, player, matter) if player != 0 and purpose != "notice" else {}
	var sym := ""
	match purpose:
		"prices":
			sym = "town.price.%s" % String(matter.reason) if not matter.is_empty() and (presses(matter) or planted_ever_dear) else "town.price.quiet"
			if not grammar.has_symbol(sym):
				sym = "town.price.quiet"
		"notice":
			if matter.is_empty():
				return {}
			sym = "town.notice.%s.%s" % [String(matter.reason), String(matter.stage)]
		"greet":
			if not deed.is_empty():
				sym = "town.deed.%s" % String(deed.key)
			elif not matter.is_empty() and String(matter.stage) in ["here", "coming"]:
				sym = "town.%s.%s" % [String(matter.reason), String(matter.stage)]
			else:
				return {}
		"bark":
			sym = "town.bark.%s.%s" % [String(matter.reason), String(matter.stage)] if not matter.is_empty() else "town.bark.quiet"
		_:
			sym = "town.%s.%s" % [String(matter.reason), String(matter.stage)] if not matter.is_empty() else "town.quiet"
	var ctx: Dictionary = Ctx.bark_ctx(store, speaker, player, overrides)
	sym = _childs(ctx, grammar, sym, "quiet" if matter.is_empty() else String(matter.reason)) if purpose != "notice" else sym
	if not grammar.has_symbol(sym):
		return {}
	ctx["town"] = town_ctx(store, speaker, matter, deed)
	# a shout is said plainly: the voice picks the line (tags), no hedge or oath is wrapped round it
	var opts := {"address": false, "quirk_tics": false, "transforms": purpose != "bark" and not sym.begins_with("town.child.")}      # (nor does a child swear by heaven)
	if memory != null:
		opts["memory"] = memory
	# A caption has room for so many characters (AmbientBarkGate max_chars): try a few draws for one that fits.
	var text := ""
	for k in (6 if max_len > 0 else 1):
		var t: String = grammar.realise(sym, ctx, seed + k * 0x9E3779B1, opts)
		if t != "" and (max_len <= 0 or t.length() <= max_len):
			text = t
			break
	if text == "":
		return {}
	return {"text": text, "symbol": sym, "reason": String(matter.get("reason", "")), "stage": String(matter.get("stage", "")),
		"deed": String(deed.get("key", ""))}


## The notice board's posting for `reason` at `stage`: {title, text} or {} (a theme without the symbol).
static func notice(store: Object, grammar: Object, reason: String, stage: String, seed: int) -> Dictionary:
	var sym := "town.notice.%s.%s" % [reason, stage]
	if grammar == null or not grammar.has_symbol(sym):
		return {}
	var ctx: Dictionary = Ctx.bark_ctx(store, 0, 0)
	ctx["town"] = town_ctx(store, 0, {"reason": reason, "stage": stage})
	var text: String = grammar.realise(sym, ctx, seed, {"address": false, "quirk_tics": false, "transforms": false})
	if text == "":
		return {}
	var title := ""
	if grammar.has_symbol("town.notice.title.%s" % reason):
		title = grammar.realise("town.notice.title.%s" % reason, ctx, seed, {"transforms": false})
	return {"title": title if title != "" else String(ctx.town.get("settlement", "")), "text": text}


## The deed remark alone (the talk topic's second line): {} when the speaker knows of nothing the player did.
static func deed_line(store: Object, grammar: Object, speaker: int, player: int, matter: Dictionary, seed: int,
		memory: Object = null, overrides: Dictionary = {}) -> Dictionary:
	var deed := player_deed(store, speaker, player, matter)
	if deed.is_empty():
		return {}
	var sym := "town.deed.%s" % String(deed.key)
	var ctx: Dictionary = Ctx.bark_ctx(store, speaker, player, overrides)
	sym = _childs(ctx, grammar, sym, "deed")
	if not grammar.has_symbol(sym):
		return {}
	ctx["town"] = town_ctx(store, speaker, matter, deed)
	var opts := {"address": false, "quirk_tics": false}
	if memory != null:
		opts["memory"] = memory
	var text: String = grammar.realise(sym, ctx, seed, opts)
	return {} if text == "" else {"text": text, "symbol": sym, "deed": String(deed.key)}

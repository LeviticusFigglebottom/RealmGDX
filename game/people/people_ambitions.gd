class_name PeopleAmbitions
extends RefCounted
## What people are after, and what becomes of it (people lane; GAME_PLAN 4.8, spec row G046). A Person's two ambition
## slots (PersonStore row `ambitions`) hold {template, target, progress 0..1000, since, moved, cause, sit}; nightly(),
## called by PeopleSim.nightly, moves each on by what the town itself did that day: coin laid by at work (none in hard
## times, less after a robbery), what others give, standing, liking, a wrongdoer's end. Somebody who stands in the way
## stops it: after `blocked_after_days` an `ambition_blocked` Situation opens (at most `blocked_open_most` in a town); when its
## day comes and nothing has changed, the ambition is given up. It ends in one event either way:
##   AmbitionFulfilled / AmbitionThwarted  actors [[holder, AGENT], [the other, TARGET]], subkind the template,
##   payload [progress, days it took], causes [what it grew from, the player's deed that tipped it]
## and the holder, the other one and their people know of it, so it goes round (and weighs on their mood while they remember it). Then they rest, and want the next thing.
##
## A player tips it by ordinary deeds: a gift to them counts as coin, the wrongdoer they fell is an answer, whoever they
## make the seller think well of may buy. A quest tells its outcome with settle(). Data: people/data/ambitions.json.
## Deterministic: PeopleRng by seed, person and day; ids ascending. No fields outside the row.

const E := preload("res://people/people_enums.gd")
const R := preload("res://people/people_rng.gd")
const D := preload("res://people/people_data.gd")
const DATA := "ambitions.json"
const FULL := 1000
const DAY := 1440
const HOT := 40                    # so hot or so cruel: who stood in the way is a rival from then on


static func cfg() -> Dictionary:
	return D.local(DATA)


static func _num(key: String) -> int:
	return int((cfg()["settings"] as Dictionary)[key])


static func _spec(template: String) -> Dictionary:
	return (cfg()["templates"] as Dictionary).get(template, {})


## The template of a row ("" when the slot is empty).
static func template_of(row: Dictionary) -> String:
	var n := int(row.get("template", 0))
	if n > 0:
		for id: String in cfg()["templates"]:
			if int(_spec(id)["n"]) == n:
				return id
	return ""


## The words for what is wanted: said by themselves, or `told` by others.
static func want(store: Object, template: String, target: int, told := false) -> String:
	var sp := _spec(template)
	if ThemeData.active_id() != ThemeData.DEFAULT_ID:
		var words: Variant = DataRoot.load_json(ThemeData.rel("people/ambitions.json"))      # what they call it in this theme
		if words is Dictionary and (words as Dictionary).get("wants", {}).has(template):
			sp = (words as Dictionary)["wants"][template]
	return String(sp.get("told", sp.get("want", "")) if told else sp.get("want", "")).replace("{target}",
		String(store.first_name(target)) if target != 0 and store.persons.has(target) else "them")


## What `id` is after now, the nearest to its end first: [{template, target, progress, blocked, want}].
static func of(store: Object, id: int) -> Array:
	var out: Array = []
	for a: Dictionary in (store.persons.get(id, {}) as Dictionary).get("ambitions", []):
		var t := template_of(a)
		if t != "":
			out.append({"template": t, "target": int(a["target"]), "progress": int(a["progress"]), "blocked": int(a.get("sit", 0)) != 0,
				"want": want(store, t, int(a["target"]))})
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return int(x["progress"]) > int(y["progress"]) if x["progress"] != y["progress"] else String(x["template"]) < String(y["template"]))
	return out


## Did `id` once come by what `template` names?
static func has_got(store: Object, id: int, template: String) -> bool:
	var rows: Array = (store.persons.get(id, {}) as Dictionary).get("ambitions", [])
	return not rows.is_empty() and int(_spec(template).get("n", -1)) in (rows[0].get("done", []) as Array)


## How the last of their wishes ended, while it is fresh to them (a week): the event, or {}.
static func lately(s: Object, id: int) -> Dictionary:
	var best := {}
	for r: Dictionary in s.info.get(id, []):
		var ev: Dictionary = s.events.get(int(r["event"]), {})
		if not ev.is_empty() and E.EVENT_KINDS[int(ev["kind"])] in [&"AmbitionFulfilled", &"AmbitionThwarted"] and _actor(ev, E.R_AGENT) == id \
				and s.tick - int(ev["tick"]) < 7 * DAY and int(ev["id"]) > int(best.get("id", 0)):
			best = ev
	return best


# ------------------------------------------------------------------ the night's step

static func nightly(s: Object) -> void:
	var ids: Array = s.persons.keys()
	ids.sort()
	var holders := 0
	var first := not ids.any(func(id: int) -> bool: return (s.persons[id]["ambitions"] as Array).any(func(a: Dictionary) -> bool: return int(a["since"]) > 0))
	_bury(s)
	for id: int in ids:
		if _able(s, id) and not of(s, id).is_empty():
			holders += 1
	for id: int in ids:
		if not _able(s, id):
			continue
		var had := not of(s, id).is_empty()
		if had or holders < _num("holders_most"):
			_begin(s, id)
			if not had and not of(s, id).is_empty():
				holders += 1
		if not first:
			for i in 2:
				_step(s, id, s.persons[id]["ambitions"][i])
	if first:
		_one_is_far_along(s, ids)


## The town was not born the day he came: one of those who want what another has is all but there, and has been told no for some days.
## So he hears of one in his first week, another one in another world. The rest begin as they begin.
static func _one_is_far_along(s: Object, ids: Array) -> void:
	var may: Array = []
	for id: int in ids:
		for a: Dictionary in s.persons[id]["ambitions"]:
			if int(a["target"]) != 0 and String(_spec(template_of(a)).get("drive", "")) in ["coin", "post"] \
					and _in_the_way(s, id, a, String(_spec(template_of(a))["drive"]), _num("seller_at")) != 0:
				may.append([id, a])
	if may.is_empty():
		return
	var pick: Array = may[R.below(R.rng(s.seed, may.size(), R.PPL_DECISION, 7, 0, 46), may.size())]
	pick[1]["progress"] = _num("seller_at")
	pick[1]["moved"] = s.tick - _num("asked_before_days") * DAY
	s._touch("persons", pick[0])


static func _able(s: Object, id: int) -> bool:
	var f := int(s.persons[id]["flags"])
	return f & E.P_ALIVE and not f & (E.P_PLAYER | E.P_OUTLAW | E.P_CAPTIVE) and not s.is_visitor(id) \
		and not String((s.extra.get(id, {}) as Dictionary).get("age_band", "adult")) in ["child", "youth"]      # another town's people and the young want nothing here


## Whoever is dead asks nothing and stands in nobody's way: a situation of theirs is over (and makes room for the next).
static func _bury(s: Object) -> void:
	for sit: Dictionary in s.open_situations():
		if int(sit["kind"]) == E.situation_kind(&"ambition_blocked") and [int(sit["wanting"][0]), int(sit["subjects"][0])].any(func(id: int) -> bool:
				return not s.persons.has(id) or not int(s.persons[id]["flags"]) & E.P_ALIVE):
			_close(s, int(sit["id"]))
			for a: Dictionary in (s.persons.get(int(sit["wanting"][0]), {}) as Dictionary).get("ambitions", []):
				if int(a.get("sit", 0)) == int(sit["id"]):      # who lives on asks again, of whoever stands there now
					a["sit"] = 0
					a["moved"] = s.tick
					s._touch("persons", int(sit["wanting"][0]))


## Fills an empty slot: a named one's own wishes first; then, for the ambitious, what their trade would like.
static func _begin(s: Object, id: int) -> void:
	var c := cfg()
	var rows: Array = s.persons[id]["ambitions"]
	var key := String((s.extra.get(id, {}) as Dictionary).get("key", ""))
	var wishes: Array = (c["cast"] as Dictionary).get(key, [])
	if wishes.is_empty() and E.pole(s.persons[id]["traits"], &"ambitious") >= _num("ambitious_from"):
		wishes = wishes + ((c["by_role"] as Dictionary).get(String(s.token(int(s.persons[id]["role"]))), []) as Array).map(func(t: String) -> Array: return [t])
	var done: Array = rows[0].get("done", [])
	for row: Dictionary in rows:
		if int(row["template"]) != 0 or (int(row["since"]) > 0 and s.tick - int(row["since"]) < _num("rest_days") * DAY):
			continue
		for w: Array in wishes:
			var t := String(w[0])
			var n := int(_spec(t)["n"])
			var target := int(s.person_by_key(StringName(String(w[1])))) if w.size() > 1 else 0
			if rows.any(func(o: Dictionary) -> bool: return int(o["template"]) == n or (int(o.get("last", 0)) == n and s.tick - int(o["since"]) < _num("rest_days") * DAY)) or (n in done and not bool(_spec(t).get("again", false))) \
					or (w.size() > 1 and not _wishable(s, id, t, target)):
				continue
			row["template"] = n
			row["target"] = target
			row["since"] = s.tick
			row["moved"] = s.tick
			row["cause"] = _wrong_done(s, id) if String(_spec(t)["drive"]) == "justice" else 0
			row["sit"] = 0
			row["progress"] = 0 if String(_spec(t)["drive"]) in ["seat", "justice", "heart"] else \
				_num("start_from") + R.below(R.rng(s.seed, id, R.PPL_DECISION, n, s.day_of(s.tick), 46), _num("start_span"))
			s._touch("persons", id)
			break


## The last thing that was done to `id` and is no deed of a friend's: what they want an answer for.
static func _wrong_done(s: Object, id: int) -> int:
	var best := 0
	for r: Dictionary in s.info.get(id, []):
		if s.events.has(int(r["event"])) and _actor(s.events[int(r["event"])], E.R_VICTIM) == id:
			best = maxi(best, int(r["event"]))
	return best


static func _wishable(s: Object, id: int, template: String, target: int) -> bool:
	if target == 0 or not s.persons.has(target) or not int(s.persons[target]["flags"]) & E.P_ALIVE:
		return false
	if String(_spec(template)["drive"]) == "heart":
		return _single(s, id) and _single(s, target) and int(s.persons[target]["wealth"]) > int(s.persons[id]["wealth"])
	return true


static func _single(s: Object, id: int) -> bool:
	for to: int in s.rels.get(id, {}):
		if int(s.rels[id][to]["bonds"]) & E.B_SPOUSE:
			return false
	return true


## Who has the post of the dead `id` now, 0 while nobody has.
static func _heir(s: Object, id: int) -> int:
	var key := String((s.extra.get(id, {}) as Dictionary).get("key", ""))
	if not key.begins_with(TownLives.LATE):
		return 0
	var now := int(s.person_by_key(StringName(key.substr(key.find("_", TownLives.LATE.length()) + 1))))
	return now if now != id and s.persons.has(now) and int(s.persons[now]["flags"]) & E.P_ALIVE else 0


static func _step(s: Object, id: int, a: Dictionary) -> void:
	var t := template_of(a)
	var drive := String(_spec(t).get("drive", "seat"))
	if t == "" or drive == "seat":
		return
	var target := int(a["target"])
	var gone: bool = target != 0 and (not s.persons.has(target) or not int(s.persons[target]["flags"]) & E.P_ALIVE)
	if drive == "justice":
		if gone or int(s.persons[target]["flags"]) & E.P_CAPTIVE:
			_end(s, id, a, true, _last_deed_on(s, target))
		return
	if drive == "heart" and not gone and not (_single(s, id) and _single(s, target)):      # one of them has married somebody else
		_end(s, id, a, false, 0)
		return
	if gone and drive == "post" and not (s.lives as Dictionary).is_empty():      # the town's own lives fill a post that has fallen empty (TownLives)
		var heir := _heir(s, target)
		if heir == id:
			_end(s, id, a, true, 0)
		elif heir != 0:
			a["target"] = heir
			s._touch("persons", id)
		return
	if gone:                                   # nobody holds it any more, or there is nobody left to win
		if drive == "heart":
			_end(s, id, a, false, 0)
			return
		if drive == "post":
			_end(s, id, a, true, _last_deed_on(s, target))
			return
		a["target"] = 0
		target = 0
	var gift := _gifts(s, id)
	var was := int(a["progress"])
	var blocker := _in_the_way(s, id, a, drive, was)
	var now := was
	if blocker == 0:
		now = clampi(was + _gain(s, id, t, drive, target) + int(gift[0]), 0, FULL)
	else:
		now = clampi(was + int(gift[0]), 0, maxi(was, _num("seller_at")))
	if int(gift[1]) != 0:
		a["cause"] = int(gift[1])
	if now != was:
		a["progress"] = now
		s._touch("persons", id)
	if blocker == 0:
		if now > was:
			a["moved"] = s.tick
		if int(a["sit"]) != 0:
			_close(s, int(a["sit"]))
			a["sit"] = 0
		if now >= FULL and not _news_is_fresh(s) and not _another_is_first(s, a):
			_end(s, id, a, true, int(a["cause"]))
		return
	if int(a["sit"]) != 0:
		var sit: Dictionary = s.situations.get(int(a["sit"]), {})
		if sit.is_empty() or s.tick >= int(sit["due"]):
			_end(s, id, a, false, 0, blocker)
	elif s.tick - int(a["moved"]) >= _num("blocked_after_days") * DAY and _open_now(s) < _num("blocked_open_most"):
		var ambitious := maxi(0, E.pole(s.persons[id]["traits"], &"ambitious"))
		a["sit"] = s.open_situation(&"ambition_blocked", [id], [blocker, target if target != blocker else 0], s.settlement_id,
			int(float((cfg()["settings"] as Dictionary)["urgency"]) * E.FX_ONE), s.tick + _num("blocked_due_days") * DAY,
			E.FX_ONE * 3 / 10 + E.FX_ONE * ambitious / 200, [int(a["cause"]), 0], StringName(t))
		s._touch("persons", id)


## Did another's wish end in the last days? Then this one's day is a little later: news that comes by the handful is no news.
static func _news_is_fresh(s: Object) -> bool:
	for e: int in s.events:
		if E.EVENT_KINDS[int(s.events[e]["kind"])] in [&"AmbitionFulfilled", &"AmbitionThwarted"] and s.tick - int(s.events[e]["tick"]) < _num("apart_days") * DAY:
			return true
	return false


## Of those who have what they need and wait for their day, whoever has waited longest is first.
static func _another_is_first(s: Object, a: Dictionary) -> bool:
	for id: int in s.persons:
		if not _able(s, id):
			continue
		for o: Dictionary in s.persons[id]["ambitions"]:
			if int(o["template"]) != 0 and int(o["progress"]) >= FULL and int(o["moved"]) < int(a["moved"]) \
					and _in_the_way(s, id, o, String(_spec(template_of(o))["drive"]), FULL) == 0:
				return true
	return false


static func _open_now(s: Object) -> int:
	var n := 0
	for sit: Dictionary in s.open_situations():
		n += 1 if int(sit["kind"]) == E.situation_kind(&"ambition_blocked") else 0
	return n


static func _close(s: Object, sit: int) -> void:
	if s.situations.has(sit) and int(s.situations[sit]["state"]) == E.S_OPEN:
		s.situations[sit]["state"] = E.S_CLOSED
		s._touch("situations", sit)


## Who stops it now, 0 when nobody does.
static func _in_the_way(s: Object, id: int, a: Dictionary, drive: String, progress: int) -> int:
	var target := int(a["target"])
	match drive:
		"coin":
			# whoever has it sells when the coin is there and they think well of them; a greedy one asks for more liking
			if target != 0 and progress >= _num("seller_at") \
					and int(s.opinion(target, id)) < _num("willing_opinion") + 3 * maxi(0, E.pole(s.persons[target]["traits"], &"greedy")):
				return target
		"post":
			if target != 0 and progress >= _num("seller_at"):
				return target
		"gifts":
			# the last of the coin is the richest one's to give, or to keep
			if progress >= _num("seller_at"):
				var rich := _richest(s, id)
				if rich != 0 and int(s.opinion(rich, id)) + 3 * E.pole(s.persons[rich]["traits"], &"kind") < _num("willing_opinion") / 6:
					return rich
		"heart":
			if progress >= _num("heart_opinion") * 9 / 10 and progress < _num("heart_opinion"):
				for to: int in _sorted(s.rels.get(target, {})):
					if int(s.rels[target][to]["bonds"]) & E.B_KIN and s.persons.has(to) and int(s.opinion(to, id)) < 0:
						return to
	return 0


static func _gain(s: Object, id: int, template: String, drive: String, target: int) -> int:
	var h := R.rng(s.seed, id, R.PPL_DECISION, int(_spec(template)["n"]) + 100, s.day_of(s.tick), 46)
	var traits: Array = s.persons[id]["traits"]
	match drive:
		"coin":
			if int(s.town_pressure) <= _num("hard_times"):
				return 0                       # bread first
			# about a coin a day, more for who holds on to it, set against its price
			var pence := 30 + R.below(h, 40) + maxi(0, E.pole(traits, &"greedy")) + int(s.persons[id]["wealth"]) / E.FX_ONE / 3
			return pence * FULL / 100 / maxi(1, int(_spec(template)["price"])) - _robbed(s, id)
		"gifts":
			if int(s.town_pressure) <= _num("hard_times"):
				return 0
			var givers := 0
			for o: int in s.persons:
				givers += 1 if o != id and _able(s, o) and int(s.opinion(o, id)) + 4 * E.pole(s.persons[o]["traits"], &"kind") > 250 else 0
			return (20 + R.below(h, 40)) * givers / maxi(1, int(_spec(template)["price"]) / 10)
		"post":
			return 8 + R.below(h, 10) + maxi(0, E.pole(traits, &"loyal")) / 20
		"heart":
			# an evening's talk: they come to like each other the more, the more alike they are
			var apart := 0
			for i in 8:
				apart += absi(int(traits[i]) - int(s.persons[target]["traits"][i]))
			s.nudge_rel(target, id, clampi(14 - apart / 60 + R.below(h, 5), 0, 16), 1)
			return int(s.opinion(target, id)) - _progress_of(s, id, template) + (FULL if int(s.opinion(target, id)) >= _num("heart_opinion") else 0)
	return 0


static func _progress_of(s: Object, id: int, template: String) -> int:
	for a: Dictionary in s.persons[id]["ambitions"]:
		if template_of(a) == template:
			return int(a["progress"])
	return 0


static func _richest(s: Object, but: int) -> int:
	var best := 0
	for o: int in _sorted(s.persons):
		if o != but and _able(s, o) and (best == 0 or int(s.persons[o]["wealth"]) > int(s.persons[best]["wealth"])):
			best = o
	return best


static func _sorted(d: Dictionary) -> Array:
	var out := d.keys()
	out.sort()
	return out


## The day's gifts to `id`: [permille of what they save for, the player's deed or 0].
static func _gifts(s: Object, id: int) -> Array:
	var sum := 0
	var deed := 0
	for ev: Dictionary in _today(s, id, [&"Gift"]):
		if s.persons.has(_actor(ev, E.R_AGENT)):
			sum += int(ev["payload"][0]) * _num("gift_permille_a_coin")
			deed = int(ev["id"]) if s.is_player(_actor(ev, E.R_AGENT)) else deed
	return [sum, deed]


static func _robbed(s: Object, id: int) -> int:
	return 60 * _today(s, id, [&"Theft", &"Pickpocket"]).size()


## The deeds done to `id` since the night before (they remember them: the holder's own facts).
static func _today(s: Object, id: int, kinds: Array[StringName]) -> Array:
	var out: Array = []
	for r: Dictionary in s.info.get(id, []):
		var ev: Dictionary = s.events.get(int(r["event"]), {})
		if not ev.is_empty() and s.tick - int(ev["tick"]) < DAY and int(ev["tick"]) <= s.tick and int(ev["deed_kind"]) > 0 \
				and E.DEED_KINDS[int(ev["deed_kind"])] in kinds and (_actor(ev, E.R_TARGET) == id or _actor(ev, E.R_VICTIM) == id):
			out.append(ev)
	return out


static func _actor(ev: Dictionary, role: int) -> int:
	for a: Array in ev["actors"]:
		if int(a[1]) == role:
			return int(a[0])
	return 0


## The last deed that struck `id` down or took them, 0 when nobody's.
static func _last_deed_on(s: Object, id: int) -> int:
	var keys := _sorted(s.events)
	keys.reverse()
	for e: int in keys:
		var ev: Dictionary = s.events[e]
		if int(ev["deed_kind"]) > 0 and E.DEED_KINDS[int(ev["deed_kind"])] in [&"Kill", &"Defeat", &"Imprison"] and _actor(ev, E.R_VICTIM) == id:
			return e
	return 0


# ------------------------------------------------------------------ how it ends

## A quest's word for it: `holder` has what the template names (`won`) or never will. `deed` is the player's deed or 0.
## Works for who had no such wish in their row too (the seat's rivals). Returns the event.
static func settle(store: Object, holder: int, template: String, won: bool, deed: int = 0) -> int:
	if not store.persons.has(holder) or _spec(template).is_empty():
		return 0
	for a: Dictionary in store.persons[holder]["ambitions"]:
		if template_of(a) == template:
			var sit: Dictionary = store.situations.get(int(a.get("sit", 0)), {})
			return _end(store, holder, a, won, deed, int(sit["subjects"][0]) if not sit.is_empty() else 0)
	return _tell(store, holder, 0, template, won, 0, 0, 0, deed)


static func _end(s: Object, id: int, a: Dictionary, won: bool, deed: int, blocker := 0) -> int:
	var t := template_of(a)
	var other := blocker if blocker != 0 else int(a["target"])
	_close(s, int(a["sit"]))
	var ev := _tell(s, id, other, t, won, FULL if won else int(a["progress"]), (s.tick - int(a["since"])) / DAY, int(a["cause"]) if int(a["cause"]) != deed else 0, deed)
	var first: Dictionary = s.persons[id]["ambitions"][0]
	if won and not int(a["template"]) in first.get("done", []):
		first["done"] = (first.get("done", []) as Array) + [int(a["template"])]
	a["last"] = int(a["template"])             # what is just over is not wanted again the next night in the other slot
	a["template"] = 0
	a["target"] = 0
	a["progress"] = 0
	a["since"] = s.tick
	for k: String in ["moved", "cause", "sit"]:
		a.erase(k)
	return ev


static func _tell(s: Object, id: int, other: int, template: String, won: bool, progress: int, days: int, cause: int, deed: int) -> int:
	var actors: Array = [[id, E.R_AGENT]]
	if other != 0:
		actors.append([other, E.R_TARGET])
	var ev: int = s.emit_event(&"AmbitionFulfilled" if won else &"AmbitionThwarted", actors, s.settlement_id, E.FX_ONE / 2, StringName(template),
		[cause, deed], [progress, days])
	var p: Dictionary = s.persons[id]
	var there: bool = other != 0 and s.persons.has(other)
	if there and won and String(_spec(template)["drive"]) == "heart":
		for pair: Array in [[id, other], [other, id]]:
			s.nudge_rel(pair[0], pair[1], 100, 10, E.B_SPOUSE)
		s.persons[id]["spouse"] = other                       # whom nobody else may court now (ValleyFamily.court_status)
		s.persons[other]["spouse"] = id
		s._touch("persons", id)
		s._touch("persons", other)
		s.emit_event(&"Married", [[id, E.R_AGENT], [other, E.R_TARGET]], s.settlement_id, E.FX_ONE / 2, &"", [ev, 0])
	elif there and won and String(_spec(template)["drive"]) == "coin":
		s.persons[other]["wealth"] = int(s.persons[other]["wealth"]) + int(_spec(template)["price"]) * E.FX_ONE
		s._touch("persons", other)
	elif there and not won:
		var hard := E.pole(p["traits"], &"hot") >= HOT or E.pole(p["traits"], &"cruel") >= HOT
		s.nudge_rel(id, other, -260 if hard else -140, 0, E.B_RIVAL if hard else 0)
	var by := _actor(s.events.get(deed, {"actors": []}), E.R_AGENT)
	if s.is_player(by):
		s.nudge_rel(id, by, 180 if won else -180, 4)
	# they know it, and so do the other one and their own people; from there it goes round the town
	s.add_info(id, ev, 0, 255, 0, 0, _num("salience"))
	if there:
		s.add_info(other, ev, 0, 255, 0, 0, _num("salience"))
	for to: int in _sorted(s.rels.get(id, {})):
		if not s.is_player(to) and (int(s.rels[id][to]["bonds"]) & (E.B_KIN | E.B_SPOUSE | E.B_LOVER) or int(s.rels[id][to]["opinion"]) >= 400):
			s.add_info(to, ev, 1, 220, 0, id, _num("salience"))
	return ev

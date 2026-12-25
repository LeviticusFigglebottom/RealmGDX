class_name ValleyHands
extends RefCounted
## Lane N (docs/cloud/n/reach/hands.md): hired hands. Neighbours of Belorgard, by name and kin, who work the player's strip
## and pen or keep his stall for a wage each week. What one is like at work comes from his traits in the town's store
## (PersonStore): how quick, how honest, how bold, how loyal. Each keeps a mood that remembers how he was treated: the
## wage on its day or late, a word, something over, the wound tended or the wage stopped. A happy one speaks for a cousin;
## an unhappy one says so once, then leaves, and his kin hear of it. Raiders in the fields hurt who is out there.
##
## The rules are static and pure (a hand's record, his traits and a draw in; events out); the instance is ValleyLand's
## (land.hands): it stands the hands at their work (ValleyLand.places, so the interact key, the prompt and the card are
## the land's own), does their day's work through the same farm, pen and stall rules the player's own work uses, and
## tells what happened. Data and words: data/ai/valley_hands.json. The day comes from LivelihoodsSession.before_day, once
## for every day that passes, before the crops grow and the stall trades. Record (ValleyLandSave, key `hands`):
##   {n, threat (HOST or days left of the outlaws), crop, shed {good: qty}, list [hand], gone {key: days}, vouched {key: by}}
##   hand {key, job, wage, start, and the counters of COUNTERS}
## Draws: RealmRng on ValleyLand's stream, by the record's own day count. Bounded: rules max_land, max_stall, shed_max.

const DATA_PATH := "ai/valley_hands.json"
const EID := 0x4A4D5
const PLACE := "hiring"
const HAND := "hand:"
const HOST := 99                 # record `threat`: a host stands about the town (else the days the outlaws still lurk)
const E := preload("res://people/people_enums.gd")
const COUNTERS: Array[String] = ["days", "since", "account", "mood", "hurt", "stopped", "kept", "scold", "praise", "bonus", "low", "quiet", "taken", "told", "found", "spoke", "tended", "answered", "staff", "carry", "brought"]

static var _doc: Dictionary = {}
## People of other places who may be hired like the town's own (lane DG: the settlers of a player's hamlet): rows of the
## data's `people` shape (kin and cousin may be ""). Whoever adds them does so before ValleyLand.build, on every load: a
## hand whose row is not known then is dropped from the save's list.
static var extra_rows: Array[Dictionary] = []

var land: ValleyLand = null
var log_lines: Array[String] = []         # what was told, newest last (tests)
var _shown: Dictionary = {}                # place id -> true while its body stands


func _init(p_land: ValleyLand) -> void:
	var zzt := Time.get_ticks_usec()
	land = p_land


# ------------------------------------------------------------------ data

static func data() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _doc.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_doc = raw as Dictionary if raw is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_hands.gd data:47")
	return _doc


static func rule(key: String) -> Variant:
	var zzt := Time.get_ticks_usec()
	return (data().get("rules", {}) as Dictionary).get(key, 0)


static func word(key: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	return VoiceWords.fill(String((data().get("words", {}) as Dictionary).get(key, key)), args)


static func people() -> Array:
	var zzt := Time.get_ticks_usec()
	return (data().get("people", []) as Array) + extra_rows


static func person_row(key: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for p: Dictionary in people():
		if String(p["key"]) == key:
			return p
	zzt = LoadTrace.zz(zzt, "valley_hands.gd person_row:66")
	return {}


# ------------------------------------------------------------------ the rules (pure)

static func new_record() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"n": 0, "threat": 0, "crop": "", "shed": {}, "list": [], "gone": {}, "vouched": {}}


static func new_hand(key: String, job: String, vouched: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var h := {"key": key, "job": job, "wage": wage_of(key, vouched)}
	zzt = LoadTrace.zz(zzt, "valley_hands.gd new_hand:77")
	for c: String in COUNTERS:
		h[c] = 0
	zzt = LoadTrace.zz(zzt, "valley_hands.gd new_hand:79")
	h["mood"] = int(rule("cousin_mood_start")) if vouched else int(rule("mood_start"))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd new_hand:80")
	return h


static func wage_of(key: String, vouched: bool) -> int:
	var zzt := Time.get_ticks_usec()
	var w := int(person_row(key).get("wage_week", 60))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd wage_of:85")
	return int(round(w * float(rule("cousin_wage_share")))) if vouched else w


## Copper owed today: the wage for the days since he was last paid, and what he laid out for seed and fodder.
static func owed(h: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	return int(h["wage"]) * int(h["since"]) / 7 + int(h["account"])


static func trait_of(traits: Array, pole: StringName) -> float:
	var zzt := Time.get_ticks_usec()
	return float(E.pole(traits, pole))


## The share of a full day's work he gets through.
static func pace(traits: Array, h: Dictionary) -> float:
	var zzt := Time.get_ticks_usec()
	var p := 0.72 + trait_of(traits, &"ambitious") / 220.0 + float(int(h["mood"]) - 50) / 250.0
	zzt = LoadTrace.zz(zzt, "valley_hands.gd pace:100")
	if int(h["scold"]) > 0:
		p += float(rule("scold_pace"))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd pace:102")
	return clampf(p, 0.4, 1.15)


static func minutes(traits: Array, h: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	return int(round(float(rule("day_min")) * pace(traits, h)))


## The chance a day that he keeps a measure for himself.
static func steal_chance(traits: Array, h: Dictionary) -> float:
	var zzt := Time.get_ticks_usec()
	if int(h["quiet"]) > 0 or int(h["taken"]) >= int(rule("steal_max_untold")):
		return 0.0
	zzt = LoadTrace.zz(zzt, "valley_hands.gd steal_chance:113")
	return clampf((trait_of(traits, &"greedy") - trait_of(traits, &"honest")) / 250.0 + float(50 - int(h["mood"])) / 250.0, 0.0, float(rule("steal_top")))


static func _mood(h: Dictionary, by: int) -> void:
	var zzt := Time.get_ticks_usec()
	h["mood"] = clampi(int(h["mood"]) + by, 0, 100)


## One day of a hand's life beside the work: the wage that grows, the mood, the wound. Returns events: "due" | "late" |
## "warn" | "well" | "left_unpaid" | "left" | "cousin" | "tell". `chance`: Callable(salt, p) -> bool.
static func live_day(h: Dictionary, traits: Array, chance: Callable) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_hands.gd live_day:124")
	h["days"] = int(h["days"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_hands.gd live_day:125")
	for c: String in ["scold", "praise", "bonus", "quiet"]:
		h[c] = maxi(0, int(h[c]) - 1)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd live_day:127")
	if int(h["hurt"]) > 0:
		h["hurt"] = int(h["hurt"]) - 1
		if int(h["stopped"]) == 0:
			h["since"] = int(h["since"]) + 1
		if int(h["hurt"]) == 0:
			h["stopped"] = 0
			h["tended"] = 0
			out.append("well")
	else:
		h["since"] = int(h["since"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_hands.gd live_day:137")
	var rest := 50 + int(trait_of(traits, &"loyal") / 5.0)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd live_day:138")
	_mood(h, signi(rest - int(h["mood"])))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd live_day:139")
	var late := int(h["since"]) - 7
	zzt = LoadTrace.zz(zzt, "valley_hands.gd live_day:140")
	if late == 0:
		out.append("due")
	zzt = LoadTrace.zz(zzt, "valley_hands.gd live_day:142")
	if late >= int(rule("late_after_days")):
		_mood(h, -int(rule("late_mood")))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd live_day:144")
	if late == int(rule("warn_late_days")) - 1:
		out.append("late")
	zzt = LoadTrace.zz(zzt, "valley_hands.gd live_day:146")
	if late >= int(rule("leave_late_days")):
		out.append("left_unpaid")
		return out
	zzt = LoadTrace.zz(zzt, "valley_hands.gd live_day:149")
	if int(h["mood"]) < int(rule("mood_warn")):
		h["low"] = int(h["low"]) + 1
		if int(h["low"]) == 1:
			out.append("warn")
		elif int(h["low"]) > int(rule("mood_leave_after")):
			out.append("left")
			return out
	else:
		h["low"] = 0
	zzt = LoadTrace.zz(zzt, "valley_hands.gd live_day:158")
	if int(h["taken"]) >= 3 and int(h["told"]) == 0 and bool(chance.call(5, 0.4)):
		h["told"] = 1
		out.append("tell")
	zzt = LoadTrace.zz(zzt, "valley_hands.gd live_day:161")
	if int(h["mood"]) >= int(rule("cousin_mood")) and int(h["days"]) >= int(rule("cousin_after_days")) and int(h["spoke"]) == 0:
		h["spoke"] = 1
		out.append("cousin")
	zzt = LoadTrace.zz(zzt, "valley_hands.gd live_day:164")
	return out


## The week's faces on the bench: people not at work for the player, nor gone from him lately; who was spoken for first,
## then by the week's draw. `draw`: Callable(salt) -> int.
static func seekers(rec: Dictionary, draw: Callable) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var busy := {}
	zzt = LoadTrace.zz(zzt, "valley_hands.gd seekers:171")
	for h: Dictionary in rec["list"]:
		busy[String(h["key"])] = true
	zzt = LoadTrace.zz(zzt, "valley_hands.gd seekers:173")
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_hands.gd seekers:174")
	var rest: Array = []
	zzt = LoadTrace.zz(zzt, "valley_hands.gd seekers:175")
	var i := 0
	zzt = LoadTrace.zz(zzt, "valley_hands.gd seekers:176")
	for p: Dictionary in people():
		var k := String(p["key"])
		i += 1
		if busy.has(k) or int((rec["gone"] as Dictionary).get(k, 0)) > 0:
			continue
		if (rec["vouched"] as Dictionary).has(k):
			out.append(k)
		else:
			rest.append([int(draw.call(i)), k])
	zzt = LoadTrace.zz(zzt, "valley_hands.gd seekers:185")
	rest.sort()
	zzt = LoadTrace.zz(zzt, "valley_hands.gd seekers:186")
	for r: Array in rest:
		out.append(String(r[1]))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd seekers:188")
	return out.slice(0, int(rule("seeking")))


## Kin of somebody who left the player badly will not come.
static func refuses(rec: Dictionary, key: String) -> String:
	var zzt := Time.get_ticks_usec()
	for g: Variant in rec["gone"]:
		if int(rec["gone"][g]) > 0 and String(person_row(String(g)).get("cousin", "")) == key:
			return String(g)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd refuses:196")
	return ""


# ------------------------------------------------------------------ how he is treated (pure; ValleyUpland's hand too)

static func greeting(h: Dictionary, a: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if int(h["hurt"]) > 0:
		return word("greet_hurt", a)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd greeting:204")
	if int(h["low"]) > 0:
		return word("greet_warned", a)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd greeting:206")
	if int(h["since"]) > 7 + int(rule("late_after_days")):
		return word("greet_due", a)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd greeting:208")
	return word("greet_high" if int(h["mood"]) >= 65 else ("greet_low" if int(h["mood"]) < 38 else "greet_mid"), a)


## What the player may do for or to a hand now, as rows of his card. `a`: the words' arguments, `have`: the player's purse,
## `put_by`: is there something to count, `threat`: the record's.
static func treat_rows(h: Dictionary, a: Dictionary, have: int, put_by: bool, threat: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var key := String(h["key"])
	zzt = LoadTrace.zz(zzt, "valley_hands.gd treat_rows:215")
	var c: Array = []
	zzt = LoadTrace.zz(zzt, "valley_hands.gd treat_rows:216")
	var add := func(id: String, text_key: String, hint_key := "", on := true, more := {}) -> void:
		var m := a.duplicate()
		m.merge(more, true)
		c.append({"id": "%s:%s" % [id, key], "text": word(text_key, m), "enabled": on, "hint": word(hint_key, m) if hint_key != "" else ""})
	zzt = LoadTrace.zz(zzt, "valley_hands.gd treat_rows:220")
	if int(h["found"]) == 1:
		add.call("pass", "pass")
		add.call("dock", "dock", "", true, {"sum": VoiceWords.money(_dock_cp(h))})
	zzt = LoadTrace.zz(zzt, "valley_hands.gd treat_rows:223")
	if owed(h) > 0:
		var can := have >= owed(h)
		c.append({"id": "pay:" + key, "text": word("pay", a), "enabled": can, "hint": (word("pay_hint_due" if int(h["since"]) >= 7 else "pay_hint_early")) if can else ValleyLand.line("short") % [have, owed(h)]})
	zzt = LoadTrace.zz(zzt, "valley_hands.gd treat_rows:226")
	if int(h["hurt"]) > 0:
		if int(h["tended"]) == 0:
			var cp := int(rule("tend_cp"))
			add.call("tend", "tend", "tend_hint", have >= cp, {"sum": VoiceWords.money(cp)})
		if int(h["answered"]) == 0:
			add.call("wage_on", "keep_wage")
			add.call("wage_off", "stop_wage")
	else:
		if int(h["bonus"]) == 0:
			var bc := _bonus_cp(h)
			add.call("bonus", "bonus", "bonus_hint", have >= bc, {"sum": VoiceWords.money(bc)})
		if int(h["praise"]) == 0:
			add.call("praise", "praise")
		if int(h["scold"]) == 0:
			add.call("scold", "scold")
		if String(h["job"]) == "land":
			if int(h["found"]) == 0 and put_by:
				add.call("count", "count")
			if int(h["kept"]) == 1:
				add.call("send_out", "send_out")
			elif threat > 0:
				add.call("keep_in", "keep_in", "keep_in_hint")
		elif int(h["found"]) == 0:
			add.call("count", "count_till")
	zzt = LoadTrace.zz(zzt, "valley_hands.gd treat_rows:250")
	add.call("send_off", "send_off", "send_off_hint", have >= owed(h))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd treat_rows:251")
	return c


## One of treat_rows' choices done to `h`. `pay`: Callable(cp) -> bool takes it from the player, `have`: his purse. The
## result is ValleyLand._choose's; `regard` in it names the deed the hand's opinion of the player goes by (rule `opinion`).
static func treat(h: Dictionary, what: String, a: Dictionary, have: int, pay: Callable) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var is_hurt := int(h["hurt"]) > 0
	zzt = LoadTrace.zz(zzt, "valley_hands.gd treat:258")
	match what:
		"pay":
			var cp := owed(h)
			if cp <= 0 or not bool(pay.call(cp)):
				return {"ok": false, "line": ValleyLand.line("short") % [have, cp]}
			var late := int(h["since"]) > 7 + int(rule("late_after_days"))
			var due := int(h["since"]) >= 7
			if due:
				_mood(h, 2 if late else 6)
			h["since"] = 0
			h["account"] = 0
			h["brought"] = 0
			return {"ok": true, "paid": cp, "line": word("paid", a), "regard": "paid" if due else ""}
		"bonus":
			var bc := _bonus_cp(h)
			if int(h["bonus"]) > 0 or is_hurt or not bool(pay.call(bc)):
				return {"ok": false, "line": ValleyLand.line("short") % [have, bc]}
			h["bonus"] = 7
			_mood(h, int(rule("bonus_mood")))
			return {"ok": true, "paid": bc, "line": word("bonus_done", a), "regard": "bonus"}
		"praise":
			if int(h["praise"]) > 0:
				return {"ok": false, "line": ""}
			h["praise"] = int(rule("praise_every_days"))
			_mood(h, int(rule("praise_mood")))
			return {"ok": true, "line": word("praise_done", a)}
		"scold":
			if int(h["scold"]) > 0:
				return {"ok": false, "line": ""}
			h["scold"] = int(rule("scold_days"))
			_mood(h, int(rule("scold_mood")))
			return {"ok": true, "line": word("scold_done", a)}
		"keep_in", "send_out":
			var kept := 1 if what == "keep_in" else 0
			if int(h["kept"]) == kept:
				return {"ok": false, "line": ""}
			h["kept"] = kept
			if kept == 1:
				_mood(h, int(rule("kept_in_mood")))
			return {"ok": true, "line": word(what + "_done", a)}
		"tend":
			if not is_hurt or int(h["tended"]) == 1 or not bool(pay.call(int(rule("tend_cp")))):
				return {"ok": false, "line": ValleyLand.line("short") % [have, int(rule("tend_cp"))]}
			h["tended"] = 1
			h["hurt"] = maxi(1, int(h["hurt"]) / 2)
			_mood(h, int(rule("tended_mood")))
			return {"ok": true, "line": word("tend_done", a), "regard": "tended"}
		"wage_on", "wage_off":
			if not is_hurt or int(h["answered"]) > 0:
				return {"ok": false, "line": ""}
			h["stopped"] = 1 if what == "wage_off" else 0
			h["answered"] = 1
			_mood(h, int(rule("wage_stopped_mood" if what == "wage_off" else "wage_kept_mood")))
			return {"ok": true, "line": word("stop_wage_done" if what == "wage_off" else "keep_wage_done", a), "regard": "stopped" if what == "wage_off" else ""}
		"count":
			if int(h["taken"]) == 0:
				return {"ok": true, "short": 0, "line": word("count_ok", a)}
			h["found"] = 1
			return {"ok": true, "short": int(h["taken"]), "line": word("count_short", a)}
		"pass", "dock":
			if int(h["found"]) == 0:
				return {"ok": false, "line": ""}
			if what == "dock":
				h["account"] = int(h["account"]) - _dock_cp(h)
			_mood(h, int(rule("pass_mood" if what == "pass" else "dock_mood")))
			_forgive(h)
			return {"ok": true, "line": word(what + "_done", a), "regard": "docked" if what == "dock" else ""}
		"send_off":
			if not bool(pay.call(owed(h))):
				return {"ok": false, "line": ValleyLand.line("short") % [have, owed(h)]}
			return {"ok": true, "gone": true, "line": word("send_off_done", a), "regard": "sent_off"}
	zzt = LoadTrace.zz(zzt, "valley_hands.gd treat:329")
	return {"ok": false, "line": ""}


# ------------------------------------------------------------------ the save

static func validate(d: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if not d.has("hands"):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_hands.gd validate:337")
	if not (d["hands"] is Dictionary):
		return "hands must be a Dictionary"  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd validate:339")
	var r: Dictionary = d["hands"]
	zzt = LoadTrace.zz(zzt, "valley_hands.gd validate:340")
	for k: String in ["n", "threat"]:
		if not ValleyLandSave._whole(r.get(k, 0)) or int(r.get(k, 0)) < 0:
			return "hands.%s must be a whole number" % k  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd validate:343")
	for m: String in ["shed", "gone"]:
		if not (r.get(m, {}) is Dictionary):
			return "hands.%s must be a Dictionary" % m  # l10n: ok (a save's fault, for the log)
		for v: Variant in (r.get(m, {}) as Dictionary).values():
			if not ValleyLandSave._whole(v) or int(v) < 0:
				return "hands.%s holds a value that is not a whole number" % m  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd validate:349")
	if not (r.get("vouched", {}) is Dictionary) or not (r.get("list", []) is Array):
		return "hands.list must be an Array"  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd validate:351")
	for h_v: Variant in r.get("list", []):
		if not (h_v is Dictionary):
			return "a hand must be a Dictionary"  # l10n: ok (a save's fault, for the log)
		var h: Dictionary = h_v
		if not (h.get("key") is String) or not (String(h.get("job", "")) in ["land", "stall"]):
			return "a hand needs a key and a job"  # l10n: ok (a save's fault, for the log)
		for c: String in ["wage"] + COUNTERS:
			if not ValleyLandSave._whole(h.get(c, 0)):
				return "a hand's %s must be a whole number" % c  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd validate:360")
	return ""


static func put(out: Dictionary, rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var r: Dictionary = rec.get("hands", {})
	zzt = LoadTrace.zz(zzt, "valley_hands.gd put:365")
	if r.is_empty() or (r["list"] as Array).is_empty() and (r["shed"] as Dictionary).is_empty() and (r["gone"] as Dictionary).is_empty() and (r["vouched"] as Dictionary).is_empty():
		return                      # who never hired anybody keeps the old bytes
	zzt = LoadTrace.zz(zzt, "valley_hands.gd put:367")
	var list: Array = []
	zzt = LoadTrace.zz(zzt, "valley_hands.gd put:368")
	for h: Dictionary in r["list"]:
		var w := {"key": String(h["key"]), "job": String(h["job"]), "wage": int(h["wage"])}
		for c: String in COUNTERS:
			if int(h[c]) != 0:
				w[c] = int(h[c])
		list.append(w)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd put:374")
	var vouched := {}
	zzt = LoadTrace.zz(zzt, "valley_hands.gd put:375")
	for k: Variant in r["vouched"]:
		vouched[String(k)] = String(r["vouched"][k])
	zzt = LoadTrace.zz(zzt, "valley_hands.gd put:377")
	out["hands"] = {"n": int(r["n"]), "threat": int(r["threat"]), "crop": String(r["crop"]), "shed": ValleyLandSave._int_map(r["shed"]),
		"gone": ValleyLandSave._int_map(r["gone"]), "vouched": vouched, "list": list}
	zzt = LoadTrace.zz(zzt, "valley_hands.gd put:379")
	if String(r.get("usual", "")) != "":
		out["hands"]["usual"] = String(r["usual"])


static func take(rec: Dictionary, d: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if not d.has("hands"):
		return
	zzt = LoadTrace.zz(zzt, "valley_hands.gd take:386")
	var r: Dictionary = d["hands"]
	zzt = LoadTrace.zz(zzt, "valley_hands.gd take:387")
	var out := new_record()
	zzt = LoadTrace.zz(zzt, "valley_hands.gd take:388")
	out["n"] = int(r.get("n", 0))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd take:389")
	out["threat"] = int(r.get("threat", 0))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd take:390")
	out["crop"] = String(r.get("crop", ""))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd take:391")
	if String(r.get("usual", "")) != "":
		out["usual"] = String(r["usual"])      # what grew there before a promise to a neighbour stood in for it
	zzt = LoadTrace.zz(zzt, "valley_hands.gd take:393")
	out["shed"] = ValleyLandSave._int_map(r.get("shed", {}))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd take:394")
	out["gone"] = ValleyLandSave._int_map(r.get("gone", {}))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd take:395")
	out["vouched"] = (r.get("vouched", {}) as Dictionary).duplicate()
	zzt = LoadTrace.zz(zzt, "valley_hands.gd take:396")
	for h_v: Dictionary in r.get("list", []):
		if person_row(String(h_v["key"])).is_empty():
			continue                # somebody the data no longer knows
		var h := {"key": String(h_v["key"]), "job": String(h_v["job"]), "wage": int(h_v["wage"])}
		for c: String in COUNTERS:
			h[c] = int(h_v.get(c, 0))
		(out["list"] as Array).append(h)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd take:403")
	rec["hands"] = out


# ------------------------------------------------------------------ the instance: who, where

func rec_of(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var r := land._ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd rec_of:410")
	if not r.has("hands"):
		r["hands"] = new_record()
	zzt = LoadTrace.zz(zzt, "valley_hands.gd rec_of:412")
	return r["hands"]


func hand(slot: int, key: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for h: Dictionary in rec_of(slot)["list"]:
		if String(h["key"]) == key:
			return h
	zzt = LoadTrace.zz(zzt, "valley_hands.gd hand:419")
	return {}


func _count(slot: int, job: String) -> int:
	var zzt := Time.get_ticks_usec()
	return (rec_of(slot)["list"] as Array).filter(func(h: Dictionary) -> bool: return String(h["job"]) == job).size()


## The town's person for a hand's key, added with his kin the first time he is met (0 without a town).
func person_id(key: String) -> int:
	var zzt := Time.get_ticks_usec()
	var s := land._session()
	zzt = LoadTrace.zz(zzt, "valley_hands.gd person_id:429")
	var dl: Variant = s.get(&"deeds") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_hands.gd person_id:430")
	if not (dl is ValleyDeeds):
		return 0
	zzt = LoadTrace.zz(zzt, "valley_hands.gd person_id:432")
	var id := (dl as ValleyDeeds).person_by_key(key)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd person_id:433")
	var p := person_row(key)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd person_id:434")
	if id != 0 or p.is_empty():
		return id
	zzt = LoadTrace.zz(zzt, "valley_hands.gd person_id:436")
	var st: Object = (dl as ValleyDeeds).ensure()
	zzt = LoadTrace.zz(zzt, "valley_hands.gd person_id:437")
	id = int(st.call(&"add_person", {"key": key, "name": String(p["name"]), "first": String(p["first"]), "sex": String(p["sex"]), "role": "role.laborer", "job": "laborer",
		"traits": p["traits"], "age_band": String(p["age_band"]), "wealth": 6, "home": st.get(&"venue"), "location": st.get(&"venue")}))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd person_id:439")
	var kin := (dl as ValleyDeeds).person_by_key(String(p["kin"])) if String(p["kin"]) != "" else 0
	zzt = LoadTrace.zz(zzt, "valley_hands.gd person_id:440")
	if kin != 0:
		st.call(&"set_rel", id, kin, 450, 220, E.B_KIN)
		st.call(&"set_rel", kin, id, 450, 220, E.B_KIN)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd person_id:443")
	return id


func traits_of(key: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var s := land._session()
	zzt = LoadTrace.zz(zzt, "valley_hands.gd traits_of:448")
	var id := person_id(key)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd traits_of:449")
	if id == 0:
		return person_row(key).get("traits", [0, 0, 0, 0, 0, 0, 0, 0])
	zzt = LoadTrace.zz(zzt, "valley_hands.gd traits_of:451")
	return Array(((s.deeds.store as Object).call(&"person", id) as Dictionary).get("traits", [0, 0, 0, 0, 0, 0, 0, 0]))


func full_name(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return land.asker_name(key) if person_id(key) != 0 else String(person_row(key).get("name", key))


func first(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	var s := land._session()
	zzt = LoadTrace.zz(zzt, "valley_hands.gd first:460")
	var id := person_id(key)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd first:461")
	return String((s.deeds.store as Object).call(&"first_name", id)) if id != 0 else String(person_row(key).get("first", key))


func _args(h: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var k := String(h["key"])
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _args:466")
	return {"name": full_name(k), "first": first(k), "owed": VoiceWords.money(owed(h)), "n": int(h["taken"]), "left": int(h["hurt"])}


## What a deed of the player's does to a hand's opinion of him, and a share of it to his kin's.
func _regard(slot: int, key: String, what: String) -> void:
	var zzt := Time.get_ticks_usec()
	var by: Dictionary = rule("opinion")
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _regard:472")
	person_id(key)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _regard:473")
	land._regard(slot, key, int(by.get(what, 0)), 15)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _regard:474")
	land._regard(slot, String(person_row(key)["kin"]), int(round(float(by.get(what, 0)) * float(by.get("kin_share", 0.4)))), 0)


func _tell(slot: int, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	log_lines.append(text)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _tell:479")
	if log_lines.size() > 60:
		log_lines.pop_front()
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _tell:481")
	if slot == land._slot():
		land._toast(text)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _tell:483")
	var s := land._session()
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _tell:484")
	if s != null and s.surfaces != null and s.surfaces.has_player(slot):
		s.surfaces.submit(slot, &"add_journal", {"kind": "hands", "title": word("journal"), "body": text})
		s.surfaces.flush()


func _draw(slot: int, salt: int, lo: int, hi: int, at: int = -1) -> int:
	var zzt := Time.get_ticks_usec()
	return RealmRng.draw_int_range(land._seed(), EID + slot, ValleyLand.STREAM, at if at >= 0 else int(rec_of(slot)["n"]), salt, lo, hi)


func _chance(slot: int, salt: int, p: float) -> bool:
	var zzt := Time.get_ticks_usec()
	return p > 0.0 and RealmRng.draw_chance(land._seed(), EID + slot, ValleyLand.STREAM, int(rec_of(slot)["n"]), salt, p)


## This week's faces on the bench for `slot`.
func bench(slot: int) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var week := land._day() / int(rule("look_every_days"))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd bench:500")
	return seekers(rec_of(slot), func(salt: int) -> int: return _draw(slot, 900 + salt, 0, 1 << 20, week))


func _homestead() -> ValleyHomestead:
	var zzt := Time.get_ticks_usec()
	return land.host.get_node_or_null(ValleyHomestead.NODE_NAME) as ValleyHomestead if land.host != null else null


func has_land(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var r := land._ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd has_land:509")
	return land.rented(slot) or int(r["hens"]) + int(r["goats"]) > 0


func has_stall(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var hs := _homestead()
	zzt = LoadTrace.zz(zzt, "valley_hands.gd has_stall:514")
	return hs != null and not hs.business(slot).is_empty()


## Where a hand of the local player's is now: [place id near, row of data `at`], or [] when he is not at work.
func _post(slot: int, h: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	if int(h["hurt"]) > 0 or int(h["kept"]) == 1:
		return []
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _post:521")
	var at: Dictionary = data().get("at", {})
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _post:522")
	var hr := land._hour()
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _post:523")
	var posts: Array = ["stall"] if String(h["job"]) == "stall" else (["field", "pen"] if land.rented(slot) else ["pen"])
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _post:524")
	for p: String in posts:
		var row: Dictionary = at[p]
		var hrs: Array = row["hours"]
		var from := float(hrs[0]) if land.rented(slot) or p != "pen" else 7.0
		if hr >= from and hr < float(hrs[1]):
			return [p, row]
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _post:530")
	return []


func _post_pos(slot: int, post: Array) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var base := Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _post_pos:535")
	if String(post[0]) == "stall":
		var hs := _homestead()
		var site: Dictionary = hs.sites.get(hs.site_of(slot), {}) if hs != null else {}
		base = site.get("table", Vector3.INF)
	else:
		base = land.place_pos(String(post[0]))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _post_pos:541")
	if not base.is_finite():
		return base
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _post_pos:543")
	var off: Array = (post[1] as Dictionary)["offset"]
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _post_pos:544")
	return StandIns.low_ground(land.world, base + Vector3(float(off[0]), 0.0, float(off[1])))


## The hands at their work and the folk on the bench, put where the hour has them (every tick of the land's).
func sync() -> void:
	var zzt := Time.get_ticks_usec()
	if land.world == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_hands.gd sync:551")
	var slot := land._slot()
	zzt = LoadTrace.zz(zzt, "valley_hands.gd sync:552")
	var want := {}
	zzt = LoadTrace.zz(zzt, "valley_hands.gd sync:553")
	if land.slots.has(slot) and (land.slots[slot] as Dictionary).has("hands"):
		var side := 0
		for h: Dictionary in rec_of(slot)["list"]:
			var post := _post(slot, h)
			if post.is_empty():
				continue
			var pos := _post_pos(slot, post)
			if not pos.is_finite():
				continue
			pos += Vector3(1.6 * side, 0.0, 0.0) if String(h["job"]) == "land" else Vector3.ZERO
			side += 1 if String(h["job"]) == "land" else 0
			want[HAND + String(h["key"])] = {"pos": pos, "row": post[1], "key": String(h["key"])}
	zzt = LoadTrace.zz(zzt, "valley_hands.gd sync:565")
	for id: String in land.places.keys():
		if id.begins_with(HAND) and not want.has(id):
			land.places.erase(id)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd sync:568")
	for id2: String in want:
		var w: Dictionary = want[id2]
		var nm := full_name(String(w["key"]))
		land.places[id2] = {"id": id2, "kind": "hand", "label": nm, "pos": w["pos"], "reach": float((data()["at"] as Dictionary).get("reach_m", 2.0)), "row": {"prompt": {"trade": word("talk", {"name": nm})}}}
	zzt = LoadTrace.zz(zzt, "valley_hands.gd sync:572")
	_draw_bodies(slot, want)


func _draw_bodies(slot: int, want: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if not land.visuals or not StandIns.shown():
		return
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _draw_bodies:578")
	var si := land.keepers()
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _draw_bodies:579")
	var bodies := {}
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _draw_bodies:580")
	for id: String in want:
		var row: Dictionary = want[id]["row"]
		bodies[id] = [String(want[id]["key"]), want[id]["pos"], StringName(String(row["pose"])), StringName(String(row["holds"])), (want[id]["pos"] as Vector3) + Vector3(-1.0, 0.0, -1.0)]
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _draw_bodies:583")
	var at := land.place_pos(PLACE)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _draw_bodies:584")
	if at.is_finite() and land.keeper_here(PLACE):
		var i := 0
		for k: String in bench(slot):
			var p := StandIns.low_ground(land.world, at + Vector3(-1.4 + 1.4 * i, 0.0, -1.3))
			bodies["seek:" + k] = [k, p, &"idle_look" if i != 1 else &"lean_rest", &"", at]
			i += 1
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _draw_bodies:590")
	for old: String in _shown.keys():
		if not bodies.has(old) or not (bodies[old][1] as Vector3).is_equal_approx(_shown[old]):
			si.drop_person(old)
			_shown.erase(old)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _draw_bodies:594")
	for id2: String in bodies:
		if _shown.has(id2):
			continue
		var b: Array = bodies[id2]
		var pr := person_row(String(b[0]))
		var sd := absi(hash(String(b[0]))) % 1000003          # one face for one person, on the bench and at work
		si.person(id2, {role = &"farmer", sex = StringName(String(pr["sex"])), age_band = StringName(String(pr["age_band"])), person_seed = sd, lineage_seed = absi(hash(String(pr["kin"]))) % 9973 + 1},
			b[1], StandIns.yaw_to(b[1], b[4]), b[2], b[3])
		_shown[id2] = b[1]


# ------------------------------------------------------------------ the day (LivelihoodsSession.before_day)

## One day of `slot`'s hands, before the night's growth and the stall's trade.
func day(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	if not land.slots.has(slot) or not (land.slots[slot] as Dictionary).has("hands"):
		return
	zzt = LoadTrace.zz(zzt, "valley_hands.gd day:611")
	var rec := rec_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd day:612")
	rec["n"] = int(rec["n"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_hands.gd day:613")
	for g: Variant in (rec["gone"] as Dictionary).keys():
		rec["gone"][g] = int(rec["gone"][g]) - 1
		if int(rec["gone"][g]) <= 0:
			(rec["gone"] as Dictionary).erase(g)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd day:617")
	if (rec["list"] as Array).is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_hands.gd day:619")
	_danger(slot, rec)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd day:620")
	var i := 0
	zzt = LoadTrace.zz(zzt, "valley_hands.gd day:621")
	for h: Dictionary in (rec["list"] as Array).duplicate():
		i += 1
		var key := String(h["key"])
		var tr := traits_of(key)
		if int(h["hurt"]) == 0 and int(h["kept"]) == 0:
			var did := _work_stall(slot, h) if String(h["job"]) == "stall" else _work_land(slot, rec, h, minutes(tr, h))
			h["did"] = did
			_steal(slot, rec, h, tr, i)
		else:
			h["did"] = [] as Array[String]
		for ev: String in live_day(h, tr, func(salt: int, p: float) -> bool: return _chance(slot, salt + 20 * i, p)):
			_event(slot, rec, h, ev)


func _event(slot: int, rec: Dictionary, h: Dictionary, ev: String) -> void:
	var zzt := Time.get_ticks_usec()
	var key := String(h["key"])
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _event:637")
	var a := _args(h)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _event:638")
	match ev:
		"left", "left_unpaid":
			_gone(slot, h)
			_regard(slot, key, "unpaid" if ev == "left_unpaid" else "sent_off")
			_tell(slot, word("news_" + ev, a))
		"cousin":
			var c := String(person_row(key).get("cousin", ""))
			if c == "" or not hand(slot, c).is_empty() or (rec["gone"] as Dictionary).has(c) or trait_of(traits_of(key), &"loyal") <= 0.0:
				return
			rec["vouched"][c] = key
			_tell(slot, word("news_cousin", {"name": a["name"], "cousin": full_name(c)}))
		_:
			_tell(slot, word("news_" + ev, a))


func _gone(slot: int, h: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var rec := rec_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _gone:655")
	(rec["list"] as Array).erase(h)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _gone:656")
	rec["gone"][String(h["key"])] = int(rule("gone_days"))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _gone:657")
	(rec["vouched"] as Dictionary).erase(String(h["key"]))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _gone:658")
	if int(h["staff"]) > 0 and has_stall(slot):
		_homestead()._liv().homesteads.fire_staff(slot, ValleyHomestead.SHOP_ID, int(h["staff"]))


## Armed men about the fields: a siege, or a host at war with the valley's lord within reach of the town (the Chronicle's
## own parties: ValleyManor's outlook counts the same ones).
func armed_men(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s := land._session()
	zzt = LoadTrace.zz(zzt, "valley_hands.gd armed_men:666")
	if s == null or s.chronicle == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_hands.gd armed_men:668")
	var sid := int(s.get(&"active_settlement_id"))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd armed_men:669")
	var st := ValleySiege.state_of(s)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd armed_men:670")
	if st != null and not st.siege.is_empty() and int(st.siege.sid) == sid and not ValleySiege.truce_on(s, slot):
		return 2
	zzt = LoadTrace.zz(zzt, "valley_hands.gd armed_men:672")
	var row := ValleySiege.town_row(s, sid)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd armed_men:673")
	if bool(row.get("besieged", false)):
		return 2
	zzt = LoadTrace.zz(zzt, "valley_hands.gd armed_men:675")
	return 0


## The day's danger to who works in the fields, and to what is put by there: a host about the town for as long as it
## stands there, or, while their captain lives, the outlaws of the crag, who look the fields over a day before they come.
func _danger(slot: int, rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var out: Array = (rec["list"] as Array).filter(func(h: Dictionary) -> bool: return String(h["job"]) == "land" and int(h["hurt"]) == 0)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _danger:682")
	var was := int(rec["threat"])
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _danger:683")
	var men := armed_men(slot) > 0
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _danger:684")
	var outlaws := (land._session().deeds as ValleyDeeds).captain_alive()
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _danger:685")
	if men:
		rec["threat"] = HOST
	elif was == HOST or (was > 0 and not outlaws):
		rec["threat"] = 0
	elif was > 0:
		rec["threat"] = was - 1
	elif outlaws and not out.is_empty() and _chance(slot, 2, float(rule("outlaws_chance"))):
		rec["threat"] = int(rule("outlaws_days"))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _danger:693")
	if int(rec["threat"]) == 0:
		if was > 0:
			for k: Dictionary in rec["list"]:
				if int(k["kept"]) == 1:          # nobody has to be told that it is over
					k["kept"] = 0
					_tell(slot, word("news_safe", _args(k)))
		return
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _danger:700")
	if was == 0:                             # the first day he asks; they come after it
		if not out.is_empty():
			_tell(slot, word("news_threat" if men else "news_outlaws", _args(out[0])))
		return
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _danger:704")
	if not _chance(slot, 3, float(rule("raid_chance"))):
		return
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _danger:706")
	if not men:
		rec["threat"] = 1                    # they have what they came for: tomorrow they are gone
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _danger:708")
	var lost := 0
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _danger:709")
	for g: Variant in (rec["shed"] as Dictionary).keys():
		var n := int(ceil(float(int(rec["shed"][g])) * float(rule("raid_shed_share"))))
		lost += n
		_shed_add(rec, String(g), -n)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _danger:713")
	if lost > 0:
		_tell(slot, word("news_raided", {"n": lost}))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _danger:715")
	var i := 0
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _danger:716")
	for h: Dictionary in out:
		i += 1
		if int(h["kept"]) == 1 or not _chance(slot, 6 + i, float(rule("raid_hurt")) * (1.0 + trait_of(traits_of(String(h["key"])), &"bold") / 100.0)):
			continue
		var hd: Array = rule("hurt_days")
		h["hurt"] = _draw(slot, 8 + i, int(hd[0]), int(hd[1]))
		h["answered"] = 0
		_tell(slot, word("news_hurt", _args(h)))


func _shed_add(rec: Dictionary, good: String, n: int) -> void:
	var zzt := Time.get_ticks_usec()
	var left := maxi(0, int((rec["shed"] as Dictionary).get(good, 0)) + n)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _shed_add:728")
	if left == 0:
		(rec["shed"] as Dictionary).erase(good)
	else:
		rec["shed"][good] = left


static func shed_count(rec: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_hands.gd shed_count:736")
	for v: Variant in (rec["shed"] as Dictionary).values():
		n += int(v)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd shed_count:738")
	return n


## The strip and the pen, one task after the other while his minutes last; what he has not finished by evening he goes on
## with the next day (`carry`: a slow hand turns the strip in two). Returns what he did.
func _work_land(slot: int, rec: Dictionary, h: Dictionary, minutes_left: int) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var need: Dictionary = rule("tasks_min")
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _work_land:745")
	var did: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _work_land:746")
	var begun := int(h["carry"])
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _work_land:747")
	h["carry"] = 0
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _work_land:748")
	for _i in 8:
		var t := _next_task(slot, rec, did)
		if t == "":
			return did
		if t in ["till", "harvest", "sow"]:       # the beasts and the rows want their work every day; these can be half done
			minutes_left += begun
			begun = 0
		if int(need[t]) > minutes_left:
			if t in ["till", "harvest", "sow"]:
				h["carry"] = maxi(0, minutes_left)
			did.append("short")
			return did
		if not _do_task(slot, rec, h, t):
			return did
		minutes_left -= int(need[t])
		did.append(t)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _work_land:764")
	return did


## What the land wants next, the beasts first (they eat every day), then the strip.
func _next_task(slot: int, rec: Dictionary, did: Array[String]) -> String:
	var zzt := Time.get_ticks_usec()
	var lr := land._ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _next_task:770")
	var room := shed_count(rec) < int(rule("shed_max"))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _next_task:771")
	if int(lr["hens"]) + int(lr["goats"]) > 0:
		if int(lr["fed_day"]) < land._day() and not did.has("feed"):
			return "feed"
		if room and not did.has("collect") and (int(lr["eggs"]) + int(lr["milk"])) >= int(ValleyLand.cfg("pen").get("per_measure", 1)):
			return "collect"
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _next_task:776")
	if not land.rented(slot):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _next_task:778")
	var pl := land._plot(slot)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _next_task:779")
	var alive := bool(pl.get("alive", false))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _next_task:780")
	if alive and int(pl.get("stage", -1)) >= 3:
		return "harvest" if room else ""
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _next_task:782")
	if alive:
		return "water" if not did.has("water") and not did.has("sow") and float(pl.get("soil_moisture", 1.0)) < 0.8 else ""
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _next_task:784")
	if pl.is_empty() or not bool(pl.get("tilled", false)):
		return "till" if not land.crops_in_season().is_empty() else ""
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _next_task:786")
	return "sow" if _crop(slot, rec) != "" else ""


## What he sows: what his master has promised a neighbour, if it grows here now; else what grew there before (`usual` once a
## promise stood in between) while its season lasts, else plain food, else the first that will grow.
static func crop_for(can: Array, before: String, usual: String, wished: String) -> String:
	var zzt := Time.get_ticks_usec()
	var best := ""
	zzt = LoadTrace.zz(zzt, "valley_hands.gd crop_for:793")
	for c: String in can:
		if wished != "" and ValleyLand.good_of(FarmingFishingSim.CROPS[c]) == wished \
				and (best == "" or int(FarmingFishingSim.CROPS[c]["growth_days"]) < int(FarmingFishingSim.CROPS[best]["growth_days"])):
			best = c
	zzt = LoadTrace.zz(zzt, "valley_hands.gd crop_for:797")
	if best != "":
		return best
	zzt = LoadTrace.zz(zzt, "valley_hands.gd crop_for:799")
	for old: String in [usual, before]:
		if old in can:
			return old
	zzt = LoadTrace.zz(zzt, "valley_hands.gd crop_for:802")
	for c2: String in can:
		if ValleyLand.good_of(FarmingFishingSim.CROPS[c2]) == "grain":
			return c2
	zzt = LoadTrace.zz(zzt, "valley_hands.gd crop_for:805")
	return String(can[0]) if not can.is_empty() else ""


## The good his master has promised a neighbour and still owes ("" none).
func _wished(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var o: Dictionary = land.slot_state(slot).get("order", {})
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _wished:811")
	return String(o.get("good", "")) if int(o.get("taken", 0)) == 1 else ""


func _crop(slot: int, rec: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return crop_for(land.crops_in_season(), String(rec["crop"]), String(rec.get("usual", "")), _wished(slot))


## `c` lies in the ground: it is what grew there last, and what it stood in for (a promise) is kept in mind.
static func sown(rec: Dictionary, c: String, wished: String) -> void:
	var zzt := Time.get_ticks_usec()
	var for_wish := wished != "" and ValleyLand.good_of(FarmingFishingSim.CROPS[c]) == wished
	zzt = LoadTrace.zz(zzt, "valley_hands.gd sown:821")
	if not for_wish:
		rec.erase("usual")
	elif String(rec["crop"]) != "" and String(rec["crop"]) != c and not rec.has("usual"):
		rec["usual"] = String(rec["crop"])
	zzt = LoadTrace.zz(zzt, "valley_hands.gd sown:825")
	rec["crop"] = c


## What stands on the strip, seen by the hand: another crop than he sowed is his master's own choice from now on.
static func _found(rec: Dictionary, cid: String) -> void:
	var zzt := Time.get_ticks_usec()
	if cid != "" and cid != String(rec["crop"]):
		rec.erase("usual")
		rec["crop"] = cid


func _do_task(slot: int, rec: Dictionary, h: Dictionary, t: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var s := land._session()
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _do_task:837")
	var farm: FarmingFishingSim = s.livelihoods.farming_fishing
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _do_task:838")
	var d := s.livelihoods.current_day
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _do_task:839")
	var lr := land._ensure_slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _do_task:840")
	match t:
		"feed":
			if int((rec["shed"] as Dictionary).get("grain", 0)) > 0:
				_shed_add(rec, "grain", -int(ValleyLand.cfg("pen").get("feed_grain", 1)))
			else:
				h["account"] = int(h["account"]) + int(ValleyLand.cfg("pen").get("fodder_cp", 3))
			lr["fed_day"] = land._day()
			return true
		"collect":
			var got := land.gather_pen(lr)
			h["brought"] = int(h["brought"]) + int(got[0])
			_shed_add(rec, String(ValleyLand.cfg("pen").get("good", "meat_fish")), int(got[0]))
			return int(got[0]) > 0
		"harvest":
			_found(rec, String(land._plot(slot).get("crop_id", "")))
			var r := farm.harvest_plot(slot, ValleyLand.PLOT_ID, d)
			if not bool(r.get("ok", false)):
				return false
			var n := ValleyLand.measures_cut(lr, r)
			h["brought"] = int(h["brought"]) + n
			_shed_add(rec, ValleyLand.good_of(r), n)
			return true
		"till":
			var cid := String(land._plot(slot).get("crop_id", ""))
			_found(rec, cid)
			if land._plot(slot).is_empty():
				farm.create_plot(slot, ValleyLand.PLOT_ID, land._land_of(ValleyLand.cfg("field")))
			return bool(farm.till_plot(slot, ValleyLand.PLOT_ID, d).get("ok", false))
		"sow":
			var c := _crop(slot, rec)
			if not bool(farm.plant_crop(slot, ValleyLand.PLOT_ID, c, d, land.season()).get("ok", false)):
				return false
			h["account"] = int(h["account"]) + int((ValleyLand.cfg("field").get("seed_cp", {}) as Dictionary).get(c, 4))
			sown(rec, c, _wished(slot))
			return true
		"water":
			return bool(farm.water_plot(slot, ValleyLand.PLOT_ID).get("ok", false))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _do_task:877")
	return false


## The stall: his place at the counter, and the counter kept filled: from what is put by in the shed, then from the market
## with the till's own coin, while a sale still pays more than the good cost.
func _work_stall(slot: int, h: Dictionary) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var did: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _work_stall:884")
	var hs := _homestead()
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _work_stall:885")
	if hs == null or hs.business(slot).is_empty():
		return did
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _work_stall:887")
	var s := land._session()
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _work_stall:888")
	var sim := hs._liv().homesteads
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _work_stall:889")
	if int(h["staff"]) == 0:
		var r := sim.hire_staff(slot, ValleyHomestead.SHOP_ID, full_name(String(h["key"])), "hand", clampi(1 + int(round(pace(traits_of(String(h["key"])), h) * 3.0)), 1, 5), 0)
		h["staff"] = int((r.get("staff", {}) as Dictionary).get("staff_id", 0))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _work_stall:892")
	var biz: Dictionary = (sim.ensure_slot(slot)["businesses"] as Dictionary)[ValleyHomestead.SHOP_ID]
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _work_stall:893")
	var kind := String(biz["kind"])
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _work_stall:894")
	var good := ValleyHomestead.shop_good(kind)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _work_stall:895")
	var per := maxi(1, int(((ValleyHomestead.cfg().get("shop", {}) as Dictionary).get("units_per_good", {}) as Dictionary).get(kind, 1)))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _work_stall:896")
	var want := maxi(0, int(rule("stall_goods")) - int(biz["stock_units"]) / per)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _work_stall:897")
	var rec := rec_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _work_stall:898")
	var owed := maxi(0, land.promised(slot, good) - s.surfaces.goods_of(slot, StringName(good)))      # grown for a neighbour: it stays in the shed
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _work_stall:899")
	var n := clampi(int((rec["shed"] as Dictionary).get(good, 0)) - owed, 0, want)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _work_stall:900")
	_shed_add(rec, good, -n)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _work_stall:901")
	var sf := s.surfaces
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _work_stall:902")
	if n < want and sf.exchange == null and sf.market_closed_reason == "" and sf.buy_price_for(slot, StringName(good)) * 11 < int(biz["unit_price_cp"]) * per * 10:
		var more := sf.units_for(slot, &"buy", StringName(good), mini(want - n, hs.market_has(good)), int(biz["treasury_cp"]))
		if more > 0:
			var cost := sf.trade_total(slot, &"buy", StringName(good), more)
			biz["treasury_cp"] = int(biz["treasury_cp"]) - cost
			sf.credit_coin(slot, cost)
			var had := sf.goods_of(slot, StringName(good))
			sf.submit(slot, &"buy", {source = &"market", good = StringName(good), qty = more})
			sf.flush()
			var got := sf.goods_of(slot, StringName(good)) - had
			sf.credit_goods(slot, StringName(good), -got)
			if got == 0:
				sf.credit_coin(slot, -cost)
				biz["treasury_cp"] = int(biz["treasury_cp"]) + cost
			land._reconcile(slot)
			n += got
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _work_stall:918")
	if n > 0:
		sim.stock_business(slot, ValleyHomestead.SHOP_ID, n * per)
		sim.set_business_open(slot, ValleyHomestead.SHOP_ID, true)
		h["brought"] = int(h["brought"]) + n
		did.append("stock")
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _work_stall:923")
	return did


## A light-fingered hand keeps a measure (from the shed) or a few coppers (from the till).
func _steal(slot: int, rec: Dictionary, h: Dictionary, traits: Array, i: int) -> void:
	var zzt := Time.get_ticks_usec()
	if not _chance(slot, 40 + i, steal_chance(traits, h)):
		return
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _steal:930")
	if String(h["job"]) == "stall":
		var hs := _homestead()
		if hs == null or hs.business(slot).is_empty():
			return
		var biz: Dictionary = (hs._liv().homesteads.ensure_slot(slot)["businesses"] as Dictionary)[ValleyHomestead.SHOP_ID]
		if int(biz["treasury_cp"]) < 12:
			return
		biz["treasury_cp"] = int(biz["treasury_cp"]) - int(rule("steal_coin"))
		h["taken"] = int(h["taken"]) + 1
		return
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _steal:940")
	var goods := (rec["shed"] as Dictionary).keys()
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _steal:941")
	goods.sort()
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _steal:942")
	if goods.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _steal:944")
	_shed_add(rec, String(goods[0]), -1)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _steal:945")
	h["taken"] = int(h["taken"]) + 1


# ------------------------------------------------------------------ the cards (ValleyLand.card_spec, _choose)

func shed_words(rec: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var parts: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_hands.gd shed_words:952")
	var goods := (rec["shed"] as Dictionary).keys()
	zzt = LoadTrace.zz(zzt, "valley_hands.gd shed_words:953")
	goods.sort()
	zzt = LoadTrace.zz(zzt, "valley_hands.gd shed_words:954")
	for g: Variant in goods:
		parts.append("%d %s" % [int(rec["shed"][g]), ValleySurfaces.display_name(StringName(String(g)))])
	zzt = LoadTrace.zz(zzt, "valley_hands.gd shed_words:956")
	return ", ".join(parts)


## The strip's and the pen's card: what the hands have put by is there to be taken.
func shed_rows(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	if not land._ensure_slot(slot).has("hands") or shed_count(rec_of(slot)) == 0:
		return []
	zzt = LoadTrace.zz(zzt, "valley_hands.gd shed_rows:963")
	return [{"id": "shed", "text": word("take_shed", {"list": shed_words(rec_of(slot))}), "enabled": true, "hint": ""}]


func _state_words(h: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var a := _args(h)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _state_words:968")
	var parts: Array[String] = [word("fact_" + String(h["job"]))]
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _state_words:969")
	if int(h["hurt"]) > 0:
		parts.append(word("fact_hurt", a))
	elif int(h["kept"]) == 1:
		parts.append(word("fact_in"))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _state_words:973")
	if owed(h) > 0:
		parts.append(word("fact_due") if int(h["since"]) >= 7 else word("fact_owed", a))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _state_words:975")
	return ", ".join(parts)


## {body, facts, choices} of the hiring bench or of one hand (`key`).
func card(slot: int, key: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _hand_card(slot, key) if key != "" else _bench_card(slot)


func _bench_card(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rec := rec_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _bench_card:985")
	var facts: Array = []
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _bench_card:986")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _bench_card:987")
	var lines: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _bench_card:988")
	for h: Dictionary in rec["list"]:
		var k := String(h["key"])
		facts.append({"k": first(k), "v": _state_words(h)})
		if _post(slot, h).is_empty():           # not at his work: he is spoken with here
			choices.append({"id": "hand:" + k, "text": word("talk", {"name": full_name(k)}), "enabled": true, "hint": _state_words(h)})
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _bench_card:993")
	var can_land := has_land(slot)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _bench_card:994")
	var can_stall := has_stall(slot)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _bench_card:995")
	if not can_land and not can_stall:
		lines.append(word("need_place"))
	elif land.keeper_here(PLACE):
		var who := bench(slot)
		if who.is_empty():
			lines.append(word("nobody"))
		for k2: String in who:
			var p := person_row(k2)
			lines.append(word("seeking_one", {"name": full_name(k2), "kin_word": String(p["kin_word"]), "says": String(p["says"]), "folk": String(p["folk"])}))
			var v := (rec["vouched"] as Dictionary).has(k2)
			if v:
				lines.append(word("vouched", {"by": first(String(rec["vouched"][k2])), "name": first(k2)}))
			var a := {"name": full_name(k2), "wage": wage_of(k2, v)}
			for job: String in ["land", "stall"]:
				if (job == "land" and not can_land) or (job == "stall" and not can_stall):
					continue
				var full := _count(slot, job) >= int(rule("max_" + job))
				choices.append({"id": "hire:%s:%s" % [job, k2], "text": word("hire_" + job, a), "enabled": not full, "hint": word("full_hint") if full else word("hire_hint")})
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _bench_card:1013")
	return {"body": "\n".join(lines), "facts": facts, "choices": choices}


func _hand_card(slot: int, key: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var h := hand(slot, key)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _hand_card:1018")
	if h.is_empty():
		return {"body": "", "facts": [], "choices": []}
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _hand_card:1020")
	var rec := rec_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _hand_card:1021")
	var a := _args(h)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _hand_card:1022")
	var lines: Array[String] = [greeting(h, a)]
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _hand_card:1023")
	if int(h["days"]) > 0 and int(h["hurt"]) == 0 and int(h["kept"]) == 0:
		var did: Array = h.get("did", [])
		var said: Array[String] = []
		for t: String in did:
			said.append(word("did_" + t, {"crop": String((FarmingFishingSim.CROPS.get(String(rec["crop"]), {}) as Dictionary).get("name", word("seed_none")))}))
		lines.append(word("did", {"did": ", ".join(said) if not said.is_empty() else word("did_none")}))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _hand_card:1029")
	if String(h["job"]) == "land" and shed_count(rec) > 0:
		lines.append(word("shed", {"list": shed_words(rec)}))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _hand_card:1031")
	if int(h["found"]) == 1:
		lines.append(word("count_short", a))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _hand_card:1033")
	var c := treat_rows(h, a, land._purse(slot), shed_count(rec) > 0, int(rec["threat"]))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _hand_card:1034")
	return {"body": " ".join(lines), "facts": [{"k": full_name(key), "v": String(person_row(key)["kin_word"])}, {"k": word("fact_work"), "v": _state_words(h)},
		{"k": word("fact_brought"), "v": word("brought_" + String(h["job"]), {"n": int(h["brought"])})}], "choices": c}


static func _bonus_cp(h: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	return maxi(1, int(round(float(h["wage"]) * float(rule("bonus_share")))))


static func _dock_cp(h: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	return mini(owed(h), int(h["taken"]) * (int(rule("steal_coin")) if String(h["job"]) == "stall" else int(rule("dock_measure_cp"))))


## One choice of a hand's or the bench's; the same shape as ValleyLand._choose's results.
func choose(slot: int, choice_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rec := rec_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd choose:1049")
	if choice_id == "shed":
		return _take_shed(slot, rec)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd choose:1051")
	var parts := choice_id.split(":")
	zzt = LoadTrace.zz(zzt, "valley_hands.gd choose:1052")
	if parts[0] == "hire":
		return _hire(slot, rec, parts[1], parts[2])
	zzt = LoadTrace.zz(zzt, "valley_hands.gd choose:1054")
	var key := parts[1]
	zzt = LoadTrace.zz(zzt, "valley_hands.gd choose:1055")
	var h := hand(slot, key)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd choose:1056")
	if h.is_empty():
		return {"ok": false, "line": ""}
	zzt = LoadTrace.zz(zzt, "valley_hands.gd choose:1058")
	if parts[0] == "count":
		land.pass_time(int(rule("count_min")))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd choose:1060")
	var out := treat(h, parts[0], _args(h), land._purse(slot), func(cp: int) -> bool: return land._pay(slot, cp))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd choose:1061")
	if String(out.get("regard", "")) != "":
		_regard(slot, key, String(out["regard"]))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd choose:1063")
	if bool(out.get("gone", false)):
		_gone(slot, h)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd choose:1065")
	return out


static func _forgive(h: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	h["found"] = 0
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _forgive:1070")
	h["taken"] = 0
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _forgive:1071")
	h["told"] = 0
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _forgive:1072")
	h["quiet"] = int(rule("steal_quiet_days"))


func _hire(slot: int, rec: Dictionary, job: String, key: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (key in bench(slot)) or not (job in ["land", "stall"]) or _count(slot, job) >= int(rule("max_" + job)) or not (has_land(slot) if job == "land" else has_stall(slot)):
		return {"ok": false, "line": ""}
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _hire:1078")
	person_id(key)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _hire:1079")
	var kin := refuses(rec, key)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _hire:1080")
	if kin != "":
		return {"ok": false, "line": word("will_not", {"name": full_name(key), "kin": first(kin)})}
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _hire:1082")
	(rec["list"] as Array).append(new_hand(key, job, (rec["vouched"] as Dictionary).has(key)))
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _hire:1083")
	(rec["vouched"] as Dictionary).erase(key)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _hire:1084")
	return {"ok": true, "hired": key, "line": word("hired", {"name": full_name(key)})}


func _take_shed(slot: int, rec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if shed_count(rec) == 0:
		return {"ok": false, "line": ""}
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _take_shed:1090")
	var said := shed_words(rec)
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _take_shed:1091")
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _take_shed:1092")
	for g: Variant in (rec["shed"] as Dictionary).keys():
		land._give(slot, StringName(String(g)), int(rec["shed"][g]))
		n += int(rec["shed"][g])
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _take_shed:1095")
	(rec["shed"] as Dictionary).clear()
	zzt = LoadTrace.zz(zzt, "valley_hands.gd _take_shed:1096")
	return {"ok": true, "qty": n, "line": word("took_shed", {"list": said})}

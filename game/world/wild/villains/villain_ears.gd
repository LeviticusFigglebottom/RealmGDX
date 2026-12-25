class_name VillainEars
extends RefCounted
## Cloud Y part 2: how a crime of the player's reaches the live villains, and what they want of whoever did it
## (docs/cloud/y/VILLAINS.md, "What the villains hear"). Pure, over a VillainRoll: ValleyVillains hands in the facts of
## a deed (ValleyDeeds.deed_recorded) and the clock, and carries out what an answer costs or pays in the world.
##
## How word travels (never at once): a theft somebody can put a name to is talk by the evening; a hood somebody saw takes
## a good part of a day and may be lost on the way; a theft nobody saw is known only to those who live by such things,
## seldom, and oftener the more of them there are. A strong villain has more ears, so hears sooner.
##
## Whom it concerns: a theft the outlaw (it is his market) and the tyrant (it is his levy); a fire the tyrant and the
## usurper; whoever the watch is after, the cult. At most MAX_PER_DEED of them move over one deed.
##
## Bounds (VISION 2.1): one messenger at a time; QUIET_MIN between two; word older than STALE_MIN is dropped; a
## messenger waits WAIT_MIN and then takes silence for an answer; an outlaw paid or served asks nothing for
## LICENCE_DAYS. Somebody in town speaks of an answer at most TALK_MAX times, once a day, for TALK_DAYS. Without a
## crime nothing here ever holds a thing.
##
## Per player slot: slots[slot]["ear"] of the roll (LAIR, villains), absent until the first crime.

const ROUTES := {
	"named": {"after_min": 240, "chance": 1.0},
	"hood": {"after_min": 600, "chance": 0.7},
	"unseen": {"after_min": 1200, "chance": 0.35},
}
const PRACTICE := 0.15           # each earlier crime nobody could name makes the next easier to hear of
const CHANCE_MAX := 0.9
const JITTER_MIN := 120          # one messenger is slower than another
const MAX_PER_DEED := 2
const QUIET_MIN := 36 * 60
const STALE_MIN := 5 * 1440
const WAIT_MIN := 3 * 1440
const LICENCE_DAYS := 10
const JOB_DAYS := 3
const JOB_AFTER_MIN := 180       # the runner comes with the pay this long after the job is done
const FAVOUR_MIN := 3 * 1440
const TALK_DAYS := 6
const TALK_MAX := 3
const KEEP_TOLD := 4

## Sums, in the money's small unit. A grab from a stall is 4 to 20 (ValleyDeeds.THEFT_COIN .. THEFT_MAX_COIN) and wares worth 30.
const SHARE_MIN := 4
const SHARE_MAX := 12
const WARES_CP := 10             # the runner's price for one lifted good: less than the fence, and no waiting for dark
const JOB_CP := 35
const FINE_MIN := 10
const FINE_MAX := 30
const RETAINER_CP := 40
const INFORM_CP := 30
const FAVOUR_CP := 20
const OWN_UP_X := 3              # owning up costs this many times what was taken, on the watch's sheet

const BLAME_HEAT := 0.4          # patrols sent after the wrong thieves still find their camp
const BLAME_CUT := 2.0
const SQUEEZE_SUPPORT := 0.05    # a keeper fined for being robbed is one more at the night meeting
const RETAINER_SUPPORT := 0.1    # a claimant's friends in a tyrant's town help those who mean to rise
const STATES: Array[String] = ["first", "job_done", "favour"]
const ROLES: Array[String] = ["outlaw", "tyrant", "cult", "usurper"]


static func has_ear(r: VillainRoll, s: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return r.slots.has(s) and not ((r.slots[s] as Dictionary).get("ear", {}) as Dictionary).is_empty()


## The slot's state, made on the first crime.
static func ear(r: VillainRoll, s: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sl := r._slot(s)
	zzt = LoadTrace.zz(zzt, "villain_ears.gd ear:68")
	if (sl.get("ear", {}) as Dictionary).is_empty():
		sl["ear"] = {"heard": [], "word": {}, "quiet_until": -1, "unnamed": 0, "licence": {}, "job": {}, "favour": {}, "told": []}
	zzt = LoadTrace.zz(zzt, "villain_ears.gd ear:70")
	return sl["ear"]


## The messenger waiting for the slot now, or {}.
static func word(r: VillainRoll, s: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (ear(r, s)["word"] as Dictionary) if has_ear(r, s) else {}


static func role_of(r: VillainRoll, vid: String) -> String:
	var zzt := Time.get_ticks_usec()
	return VillainRoll.role_slot_of(String((r.villains.get(vid, {}) as Dictionary).get("kind", "")))


## How a deed record's news travels: "named", "hood" or "unseen". A robbed keeper knows the face at their own counter.
static func route_of(rec: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var seen := not (rec.get("witnesses", []) as Array).is_empty()
	zzt = LoadTrace.zz(zzt, "villain_ears.gd route_of:85")
	if bool(rec.get("identified", true)) and (seen or String(rec.get("kind", "")) == "Theft"):
		return "named"
	zzt = LoadTrace.zz(zzt, "villain_ears.gd route_of:87")
	return "hood" if seen else "unseen"


static func concerns(r: VillainRoll, s: int, vid: String, kind: String, day: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if not r.is_active(vid) or r.joined(s, vid):
		return false
	zzt = LoadTrace.zz(zzt, "villain_ears.gd concerns:93")
	match role_of(r, vid):
		"outlaw":
			return kind == "Theft" and (not has_ear(r, s) or int((ear(r, s)["licence"] as Dictionary).get(vid, -1)) < day)
		"tyrant", "cult":
			return true
		"usurper":
			return kind == "Arson"
	zzt = LoadTrace.zz(zzt, "villain_ears.gd concerns:100")
	return false


## A crime of slot `s`: {kind, route, ev, keeper, keeper_name, taken, tick}. Returns the ids of the villains it will reach.
static func hear(r: VillainRoll, s: int, seed_v: int, fact: Dictionary) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var kind := String(fact.get("kind", ""))
	zzt = LoadTrace.zz(zzt, "villain_ears.gd hear:106")
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "villain_ears.gd hear:107")
	if not (kind in ["Theft", "Arson"]):
		return out
	zzt = LoadTrace.zz(zzt, "villain_ears.gd hear:109")
	var route := String(fact.get("route", "unseen"))
	zzt = LoadTrace.zz(zzt, "villain_ears.gd hear:110")
	var tick := int(fact.get("tick", 0))
	zzt = LoadTrace.zz(zzt, "villain_ears.gd hear:111")
	var day := tick / VillainRoll.TICKS_PER_DAY
	zzt = LoadTrace.zz(zzt, "villain_ears.gd hear:112")
	var going: Array = []
	zzt = LoadTrace.zz(zzt, "villain_ears.gd hear:113")
	for vid: String in r.active_ids():
		if not concerns(r, s, vid, kind, day):
			continue
		var person := int((r.villains[vid] as Dictionary).get("person", 0))
		var rt: Dictionary = ROUTES[route]
		var chance := float(rt["chance"])
		if route != "named" and has_ear(r, s):
			chance = minf(CHANCE_MAX, chance + PRACTICE * float(ear(r, s)["unnamed"]))
		if role_of(r, vid) == "tyrant":
			chance = 1.0             # the levy is counted: the loss is known, whoever did it
		if not RealmRng.draw_chance(seed_v, person, RealmRng.STREAM_PPL_RUMOUR, tick, s * 2, chance):
			continue
		var late := int(round(float(rt["after_min"]) * (1.4 - r.power(vid)))) \
			+ RealmRng.draw_int_range(seed_v, person, RealmRng.STREAM_PPL_RUMOUR, tick, s * 2 + 1, 0, JITTER_MIN)
		going.append({"vid": vid, "kind": kind, "route": route, "ev": int(fact.get("ev", 0)), "keeper": int(fact.get("keeper", 0)),
			"keeper_name": String(fact.get("keeper_name", "")), "taken": int(fact.get("taken", 0)), "n": 1, "tick": tick, "hear": tick + late})
	zzt = LoadTrace.zz(zzt, "villain_ears.gd hear:129")
	var e := ear(r, s)
	zzt = LoadTrace.zz(zzt, "villain_ears.gd hear:130")
	if route != "named":
		e["unnamed"] = mini(9, int(e["unnamed"]) + 1)
	zzt = LoadTrace.zz(zzt, "villain_ears.gd hear:132")
	var job: Dictionary = e["job"]
	zzt = LoadTrace.zz(zzt, "villain_ears.gd hear:133")
	if kind == "Theft" and not job.is_empty() and int(job["done"]) < 0 and int(fact.get("keeper", 0)) != int(job["keeper"]):
		job["done"] = tick
	zzt = LoadTrace.zz(zzt, "villain_ears.gd hear:135")
	going.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["hear"]) < int(b["hear"]) or (int(a["hear"]) == int(b["hear"]) and String(a["vid"]) < String(b["vid"])))
	zzt = LoadTrace.zz(zzt, "villain_ears.gd hear:137")
	for g: Dictionary in going.slice(0, MAX_PER_DEED):
		var vid := String(g["vid"])
		out.append(vid)
		var had := false
		for h: Dictionary in (e["heard"] as Array) + ([e["word"]] if not (e["word"] as Dictionary).is_empty() else []):
			if String(h["vid"]) == vid and String(h["kind"]) == kind:      # one matter with one villain, however often
				h["n"] = mini(9, int(h["n"]) + 1)
				h["taken"] = int(h["taken"]) + int(g["taken"])
				had = true
		if not had:
			(e["heard"] as Array).append(g)
	zzt = LoadTrace.zz(zzt, "villain_ears.gd hear:148")
	return out


## The clock moved. ctx: {hunted: bool (the watch wants the slot), busy: bool (in the lock-up)}. Returns what happened:
## {} | {what: "word", vid} (a messenger has come) | {what: "lapsed" | "job_failed", vid}.
static func step(r: VillainRoll, s: int, now: int, ctx: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not has_ear(r, s):
		return {}
	zzt = LoadTrace.zz(zzt, "villain_ears.gd step:156")
	var e := ear(r, s)
	zzt = LoadTrace.zz(zzt, "villain_ears.gd step:157")
	var day := now / VillainRoll.TICKS_PER_DAY
	zzt = LoadTrace.zz(zzt, "villain_ears.gd step:158")
	var w: Dictionary = e["word"]
	zzt = LoadTrace.zz(zzt, "villain_ears.gd step:159")
	if not w.is_empty():
		if not r.is_active(String(w["vid"])):
			e["word"] = {}                                  # nobody left to send him: he has gone home
			return {}
		if now < int(w["until"]):
			return {}
		return _lapse(r, s, w, now)
	zzt = LoadTrace.zz(zzt, "villain_ears.gd step:166")
	var job: Dictionary = e["job"]
	zzt = LoadTrace.zz(zzt, "villain_ears.gd step:167")
	if not job.is_empty():
		if not r.is_active(String(job["vid"])):
			e["job"] = {}
		elif int(job["done"]) >= 0 and now >= int(job["done"]) + JOB_AFTER_MIN and not bool(ctx.get("busy", false)):
			e["job"] = {}
			return _send(r, s, job.merged({"n": 1}), "job_done", now)
		elif int(job["done"]) < 0 and day > int(job["due"]):
			e["job"] = {}
			r._grudge_add(s, String(job["vid"]), 1.0)
			_tell(r, s, "outlaw.first.choices.job.failed", job, day)
			return {"what": "job_failed", "vid": String(job["vid"])}
	zzt = LoadTrace.zz(zzt, "villain_ears.gd step:178")
	var fav: Dictionary = e["favour"]
	zzt = LoadTrace.zz(zzt, "villain_ears.gd step:179")
	if not fav.is_empty() and now >= int(fav["due"]) and not bool(ctx.get("busy", false)):
		e["favour"] = {}
		if r.is_active(String(fav["vid"])):
			return _send(r, s, fav.merged({"n": 1}), "favour", now)
	zzt = LoadTrace.zz(zzt, "villain_ears.gd step:183")
	if (e["heard"] as Array).is_empty() or now < int(e["quiet_until"]) or bool(ctx.get("busy", false)):
		return {}
	zzt = LoadTrace.zz(zzt, "villain_ears.gd step:185")
	var keep: Array = []
	zzt = LoadTrace.zz(zzt, "villain_ears.gd step:186")
	var next := {}
	zzt = LoadTrace.zz(zzt, "villain_ears.gd step:187")
	for h: Dictionary in e["heard"]:
		var vid := String(h["vid"])
		if now - int(h["tick"]) > STALE_MIN or not concerns(r, s, vid, String(h["kind"]), day):
			continue
		if int(h["hear"]) > now:
			keep.append(h)
		elif role_of(r, vid) == "cult" and not bool(ctx.get("hunted", false)):
			continue                                    # they take in the hunted; the rest may look after themselves
		elif next.is_empty() or int(h["hear"]) < int(next["hear"]):
			if not next.is_empty():
				keep.append(next)
			next = h
		else:
			keep.append(h)
	zzt = LoadTrace.zz(zzt, "villain_ears.gd step:201")
	e["heard"] = keep
	zzt = LoadTrace.zz(zzt, "villain_ears.gd step:202")
	return _send(r, s, next, "first", now) if not next.is_empty() else {}


static func _send(r: VillainRoll, s: int, from: Dictionary, stage: String, now: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var vid := String(from["vid"])
	zzt = LoadTrace.zz(zzt, "villain_ears.gd _send:207")
	ear(r, s)["word"] = {"vid": vid, "role": role_of(r, vid), "stage": stage, "kind": String(from.get("kind", "Theft")),
		"route": String(from.get("route", "named")), "ev": int(from.get("ev", 0)), "keeper": int(from.get("keeper", 0)),
		"keeper_name": String(from.get("keeper_name", "")), "taken": int(from.get("taken", 0)), "n": int(from.get("n", 1)),
		"tick": int(from.get("tick", now)), "since": now, "until": now + WAIT_MIN}
	zzt = LoadTrace.zz(zzt, "villain_ears.gd _send:211")
	return {"what": "word", "vid": vid}


static func _lapse(r: VillainRoll, s: int, w: Dictionary, now: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var vid := String(w["vid"])
	zzt = LoadTrace.zz(zzt, "villain_ears.gd _lapse:216")
	var day := now / VillainRoll.TICKS_PER_DAY
	zzt = LoadTrace.zz(zzt, "villain_ears.gd _lapse:217")
	match "%s.%s" % [String(w["role"]), String(w["stage"])]:
		"outlaw.first":
			r._grudge_add(s, vid, 0.5)
		"tyrant.first":
			var v: Dictionary = r.villains[vid]
			v["support"] = clampf(float(v.get("support", 0.0)) + SQUEEZE_SUPPORT, 0.0, 1.0)
		"cult.favour":
			r._grudge_add(s, vid, 1.0)
	zzt = LoadTrace.zz(zzt, "villain_ears.gd _lapse:225")
	_tell(r, s, "%s.%s.lapsed" % [String(w["role"]), String(w["stage"])], w, day)
	zzt = LoadTrace.zz(zzt, "villain_ears.gd _lapse:226")
	_close(r, s, now)
	zzt = LoadTrace.zz(zzt, "villain_ears.gd _lapse:227")
	return {"what": "lapsed", "vid": vid, "keeper": int(w["keeper"]) if String(w["role"]) == "tyrant" else 0, "fine": fine_of(w)}


static func _close(r: VillainRoll, s: int, now: int) -> void:
	var zzt := Time.get_ticks_usec()
	var e := ear(r, s)
	zzt = LoadTrace.zz(zzt, "villain_ears.gd _close:232")
	e["word"] = {}
	zzt = LoadTrace.zz(zzt, "villain_ears.gd _close:233")
	e["quiet_until"] = now + QUIET_MIN


# ------------------------------------------------------------------ the answers

static func share_of(w: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	return clampi(int(w.get("taken", 0)) / 2, SHARE_MIN, SHARE_MAX)


static func fine_of(w: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	return FINE_MAX if String(w.get("kind", "")) == "Arson" else clampi(int(w.get("taken", 0)) * 2, FINE_MIN, FINE_MAX)


## What the slot may answer now: [{id, cost, enabled}]. ctx: {funds, wares (lifted goods carried), hunted}.
static func choices(r: VillainRoll, s: int, ctx: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var w := word(r, s)
	zzt = LoadTrace.zz(zzt, "villain_ears.gd choices:249")
	if w.is_empty():
		return []
	zzt = LoadTrace.zz(zzt, "villain_ears.gd choices:251")
	var funds := int(ctx.get("funds", 0))
	zzt = LoadTrace.zz(zzt, "villain_ears.gd choices:252")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "villain_ears.gd choices:253")
	var add := func(id: String, cost: int, enabled := true) -> void:
		out.append({"id": id, "cost": cost, "enabled": enabled})
	zzt = LoadTrace.zz(zzt, "villain_ears.gd choices:255")
	match "%s.%s" % [String(w["role"]), String(w["stage"])]:
		"outlaw.first":
			add.call("share", share_of(w), funds >= share_of(w))
			add.call("sell", WARES_CP * int(ctx.get("wares", 0)), int(ctx.get("wares", 0)) > 0)
			add.call("job", JOB_CP)
			add.call("refuse", 0)
		"outlaw.job_done":
			add.call("take", JOB_CP)
			add.call("join", JOB_CP)
		"tyrant.first":
			add.call("pay", fine_of(w), funds >= fine_of(w))
			if not bool(ctx.get("hunted", false)):
				add.call("own_up", own_up_of(w))
			if r.live_of("outlaw") != "":
				add.call("blame", 0)
			add.call("silent", fine_of(w))
		"cult.first":
			add.call("hood", 0)
			add.call("ask", 0)
			add.call("inform", 0)
			add.call("refuse", 0)
		"cult.favour":
			add.call("give", FAVOUR_CP, funds >= FAVOUR_CP)
			add.call("refuse", 0)
		"usurper.first":
			add.call("retainer", RETAINER_CP)
			add.call("proof", 0)
			add.call("sell_out", INFORM_CP)
			add.call("refuse", 0)
	zzt = LoadTrace.zz(zzt, "villain_ears.gd choices:284")
	return out


static func own_up_of(w: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	return maxi(FINE_MIN, int(w.get("taken", 0)) * OWN_UP_X) if String(w.get("kind", "")) == "Theft" else 200


## The slot's answer to the messenger. Changes the roll and says what the world owes for it:
##   {ok, why, key (the choice's words), word, pay (into the slot's money, negative out of it), wares (true: the lifted goods
##    go), keeper_opinion, keeper_fine, crime {kind, subtype, bounty}, hood, accuse (vid), recruit (vid), foe (vid)}
static func answer(r: VillainRoll, s: int, id: String, now: int, ctx: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var w := word(r, s).duplicate(true)
	zzt = LoadTrace.zz(zzt, "villain_ears.gd answer:296")
	var row := {}
	zzt = LoadTrace.zz(zzt, "villain_ears.gd answer:297")
	for c: Dictionary in choices(r, s, ctx):
		if String(c["id"]) == id:
			row = c
	zzt = LoadTrace.zz(zzt, "villain_ears.gd answer:300")
	if row.is_empty():
		return {"ok": false, "why": "bad_choice"}
	zzt = LoadTrace.zz(zzt, "villain_ears.gd answer:302")
	if not bool(row["enabled"]):
		return {"ok": false, "why": "funds"}
	zzt = LoadTrace.zz(zzt, "villain_ears.gd answer:304")
	var e := ear(r, s)
	zzt = LoadTrace.zz(zzt, "villain_ears.gd answer:305")
	var vid := String(w["vid"])
	zzt = LoadTrace.zz(zzt, "villain_ears.gd answer:306")
	var v: Dictionary = r.villains[vid]
	zzt = LoadTrace.zz(zzt, "villain_ears.gd answer:307")
	var day := now / VillainRoll.TICKS_PER_DAY
	zzt = LoadTrace.zz(zzt, "villain_ears.gd answer:308")
	var cost := int(row["cost"])
	zzt = LoadTrace.zz(zzt, "villain_ears.gd answer:309")
	var key := "%s.%s.choices.%s" % [String(w["role"]), String(w["stage"]), id]
	zzt = LoadTrace.zz(zzt, "villain_ears.gd answer:310")
	var out := {"ok": true, "why": "", "key": key, "word": w, "cost": cost}
	zzt = LoadTrace.zz(zzt, "villain_ears.gd answer:311")
	match "%s.%s.%s" % [String(w["role"]), String(w["stage"]), id]:
		"outlaw.first.share":
			out["pay"] = -cost
			_feed(v, 0.5)
			r._grudge_add(s, vid, -1.0)
			(e["licence"] as Dictionary)[vid] = day + LICENCE_DAYS
		"outlaw.first.sell":
			out["pay"] = cost
			out["wares"] = true
			_feed(v, 0.5)
			r.add_evidence(s, vid)                       # you have seen where the goods go, and whose hand takes them
			(e["licence"] as Dictionary)[vid] = day + LICENCE_DAYS / 2
		"outlaw.first.job":
			e["job"] = {"vid": vid, "keeper": int(w["keeper"]), "keeper_name": String(w["keeper_name"]), "due": day + JOB_DAYS, "done": -1}
			(e["licence"] as Dictionary)[vid] = day + LICENCE_DAYS
		"outlaw.first.refuse", "cult.favour.refuse":
			r._grudge_add(s, vid, 1.0)
		"outlaw.job_done.take":
			out["pay"] = cost
			_feed(v, 1.0)
			r._grudge_add(s, vid, -1.0)
		"outlaw.job_done.join":
			out["pay"] = cost
			r.act(s, vid, "join", {"day": day})           # vouched for by his own runner: the watch hears nothing of it
			out["recruit"] = vid
		"tyrant.first.pay":
			out["pay"] = -cost
			out["keeper_opinion"] = 150
			_feed(v, 0.5)
		"tyrant.first.own_up":
			out["keeper_opinion"] = 100
			out["crime"] = {"kind": String(w["kind"]), "subtype": "owned_up", "bounty": cost}
			v["support"] = clampf(float(v.get("support", 0.0)) + SQUEEZE_SUPPORT, 0.0, 1.0)
		"tyrant.first.blame":
			var foe := r.live_of("outlaw")
			var f: Dictionary = r.villains[foe]
			f["heat"] = float(f["heat"]) + BLAME_HEAT
			f["followers"] = maxf(0.0, float(f["followers"]) - BLAME_CUT)
			(r._slot(s)["joined"] as Dictionary).erase(foe)
			r._grudge_add(s, foe, 2.0)
			r._note(day, foe, "clash", {"foe": String(v["name"])})
			out["foe"] = foe
		"tyrant.first.silent":
			out["keeper_fine"] = cost
			v["support"] = clampf(float(v.get("support", 0.0)) + SQUEEZE_SUPPORT, 0.0, 1.0)
		"cult.first.hood":
			out["hood"] = true
			_feed(v, 1.0)
			e["favour"] = {"vid": vid, "due": now + FAVOUR_MIN, "kind": String(w["kind"]), "route": String(w["route"])}
		"cult.first.ask", "usurper.first.proof":
			r.add_evidence(s, vid)
		"cult.first.inform", "usurper.first.sell_out":
			r.add_evidence(s, vid)
			var ex := r.act(s, vid, "expose", {"day": day})
			if bool(ex["ok"]):
				out["accuse"] = vid
			else:
				r._grudge_add(s, vid, 2.0)                # the watch knew already; he does not care who told it first
			out["pay"] = cost
		"cult.favour.give":
			out["pay"] = -cost
			_feed(v, 1.0)
			r._grudge_add(s, vid, -1.0)
		"usurper.first.retainer":
			out["pay"] = cost
			r.act(s, vid, "join", {"day": day})
			r.add_evidence(s, vid)
			out["recruit"] = vid
			var ty := r.live_of("tyrant")
			if ty != "":
				var t: Dictionary = r.villains[ty]
				t["support"] = clampf(float(t.get("support", 0.0)) + RETAINER_SUPPORT, 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "villain_ears.gd answer:383")
	_tell(r, s, key, w.merged({"foe": out.get("foe", ""), "cost": cost}), day)
	zzt = LoadTrace.zz(zzt, "villain_ears.gd answer:384")
	_close(r, s, now)
	zzt = LoadTrace.zz(zzt, "villain_ears.gd answer:385")
	return out


static func _feed(v: Dictionary, n: float) -> void:
	var zzt := Time.get_ticks_usec()
	v["followers"] = minf(float(v["cap"]), float(v["followers"]) + n)


# ------------------------------------------------------------------ what is said of it afterwards

static func _tell(r: VillainRoll, s: int, key: String, w: Dictionary, day: int) -> void:
	var zzt := Time.get_ticks_usec()
	var t: Array = ear(r, s)["told"]
	zzt = LoadTrace.zz(zzt, "villain_ears.gd _tell:396")
	t.append({"key": key, "vid": String(w.get("vid", "")), "keeper": int(w.get("keeper", 0)), "keeper_name": String(w.get("keeper_name", "")),
		"foe": String(w.get("foe", "")), "cost": int(w.get("cost", fine_of(w))), "day": day, "said": 0, "last": -1})
	zzt = LoadTrace.zz(zzt, "villain_ears.gd _tell:398")
	while t.size() > KEEP_TOLD:
		t.pop_front()


## The newest answer the town still speaks of on `day`, when `npc` is the one asked: {key, vid, ...} or {}. The keeper it
## was about speaks of it first-hand ("mine": true). Counts as said.
static func say(r: VillainRoll, s: int, npc: int, day: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not has_ear(r, s):
		return {}
	zzt = LoadTrace.zz(zzt, "villain_ears.gd say:407")
	var t: Array = ear(r, s)["told"]
	zzt = LoadTrace.zz(zzt, "villain_ears.gd say:408")
	for i in range(t.size() - 1, -1, -1):
		var row: Dictionary = t[i]
		var since := day - int(row["day"])
		if since < 1 or since > TALK_DAYS or int(row["said"]) >= TALK_MAX or int(row["last"]) == day:
			continue
		var mine := npc != 0 and npc == int(row["keeper"])
		if VillainRoll.word("word.%s.%s" % [String(row["key"]), "talk_keeper" if mine else "talk"]).begins_with("word."):
			if not mine or VillainRoll.word("word.%s.talk" % String(row["key"])).begins_with("word."):
				continue
			mine = false
		row["said"] = int(row["said"]) + 1
		row["last"] = day
		return row.merged({"mine": mine})
	zzt = LoadTrace.zz(zzt, "villain_ears.gd say:421")
	return {}


## The last thing between the slot and villain `vid`, for the villain's own greeting. {} when nothing.
static func between(r: VillainRoll, s: int, vid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not has_ear(r, s):
		return {}
	zzt = LoadTrace.zz(zzt, "villain_ears.gd between:428")
	var t: Array = ear(r, s)["told"]
	zzt = LoadTrace.zz(zzt, "villain_ears.gd between:429")
	for i in range(t.size() - 1, -1, -1):
		var row: Dictionary = t[i]
		if String(row["vid"]) == vid or String(row["foe"]) == vid:
			return row
	zzt = LoadTrace.zz(zzt, "villain_ears.gd between:433")
	return {}


# ------------------------------------------------------------------ the save

const _INTS: Array[String] = ["ev", "keeper", "taken", "n", "tick", "hear", "since", "until", "due", "done", "day", "said", "last", "cost"]


static func _clean(d: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (d is Dictionary):
		return {}
	zzt = LoadTrace.zz(zzt, "villain_ears.gd _clean:444")
	var out: Dictionary = (d as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "villain_ears.gd _clean:445")
	for k: String in _INTS:
		if out.has(k):
			out[k] = int(out[k])
	zzt = LoadTrace.zz(zzt, "villain_ears.gd _clean:448")
	return out


static func to_save(e: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return RealmRng.encode_json_safe(e, false)


## A saved ear, back in shape. A row no rule of this build knows is left out, never an error: the rest of the slot's
## grudges must load. (Whether its villain still lives is step()'s question: the slot may be read before the villains.)
static func from_save(raw: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (raw is Dictionary) or (raw as Dictionary).is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "villain_ears.gd from_save:460")
	var dec: Dictionary = RealmRng.decode_json_safe_checked(raw)
	zzt = LoadTrace.zz(zzt, "villain_ears.gd from_save:461")
	var d: Dictionary = dec["value"] if bool(dec.get("ok", false)) and dec["value"] is Dictionary else raw
	zzt = LoadTrace.zz(zzt, "villain_ears.gd from_save:462")
	var out := {"heard": [], "word": {}, "quiet_until": int(d.get("quiet_until", -1)), "unnamed": int(d.get("unnamed", 0)), "licence": {},
		"job": {}, "favour": {}, "told": []}
	zzt = LoadTrace.zz(zzt, "villain_ears.gd from_save:464")
	for h: Variant in d.get("heard", []):
		var c := _clean(h)
		if String(c.get("vid", "")) != "" and ROUTES.has(String(c.get("route", ""))) and c.has("hear") and c.has("tick") and c.has("kind"):
			(out["heard"] as Array).append(c)
	zzt = LoadTrace.zz(zzt, "villain_ears.gd from_save:468")
	var w := _clean(d.get("word", {}))
	zzt = LoadTrace.zz(zzt, "villain_ears.gd from_save:469")
	if String(w.get("vid", "")) != "" and String(w.get("role", "")) in ROLES and String(w.get("stage", "")) in STATES and w.has("until"):
		out["word"] = w
	zzt = LoadTrace.zz(zzt, "villain_ears.gd from_save:471")
	for k: Variant in (d.get("licence", {}) as Dictionary).keys():
		(out["licence"] as Dictionary)[String(k)] = int((d["licence"] as Dictionary)[k])
	zzt = LoadTrace.zz(zzt, "villain_ears.gd from_save:473")
	for part: String in ["job", "favour"]:
		var p := _clean(d.get(part, {}))
		if String(p.get("vid", "")) != "" and p.has("due"):
			out[part] = p
	zzt = LoadTrace.zz(zzt, "villain_ears.gd from_save:477")
	for t: Variant in d.get("told", []):
		var c := _clean(t)
		if c.has("key") and c.has("day"):
			(out["told"] as Array).append(c)
	zzt = LoadTrace.zz(zzt, "villain_ears.gd from_save:481")
	return out

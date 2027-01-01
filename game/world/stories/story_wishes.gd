class_name StoryWishes
extends RefCounted
## Cloud PR (the lead, 30 December, "a second month"; INTERFACE's page, batch 13): things worth wanting. When his purse first passes the
## price of something he has not got, somebody who knows of it says so, once, and never nags; from then on it stands among his wishes,
## with its price, who told him and where it is. Words: data/stories/stories.json `wishes`; prices are the things' own.
##
##   wishes(session, slot)          the told ones, as they stand: {id, title, price, who, told_tick, where, sid, pos, lacks, had}
##   lay_aside(session, slot, id)   he will not have it: not told again, not shown
##   word_from(session, slot, run)  after a story: who has a word for him and where ({} for nobody)
##   poll(lv)                       once a day, from ValleyStories.sync: tells at most one
##
## A told wish is kept whole in the story engine's slot ("wishes"), so a page needs no scene to read it; whether he has it by now is
## asked of the books that know (houses, holdings, rank), or was noted by the last poll (a plot, a hand, a horse stand in the scene).

const FROM_DAY := 3                # nobody tells a man of houses on his first two days
const GAP_DAYS := 2                # and nobody the day after somebody else has
const IDS: Array[String] = ["hand", "plot", "mount", "house", "holding", "seat"]
const HOLDING := "rustic_cottage"  # the least of the holdings (ManorEstateSim.ESTATE_TIERS)
const TELLERS := {"hand": "farmer", "plot": "official", "mount": "herder", "house": "elder", "holding": "official", "seat": "noble"}      # theme-lint: ok (rules of StoryCast by which somebody is found, not words shown)


static func _e(session: Object) -> StoryEngine:
	return StoryEngine.of(session) if session != null else null


static func _kept(session: Object, slot: int) -> Dictionary:
	var e := _e(session)
	return e._slot(slot).get_or_add("wishes", {}) if e != null and e.slots.has(slot) else {}


static func wishes(session: Object, slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var kept := _kept(session, slot)
	for id: String in IDS:
		var w: Dictionary = kept.get(id, {})
		if w.is_empty() or bool(w.get("aside", false)):
			continue
		var p: Array = w["pos"]
		out.append({"id": id, "title": StoryEngine.word("wishes.%s.title" % id), "price": int(w["price"]), "who": String(w["who"]), "told_tick": int(w["told_tick"]),
			"where": String(w["where"]), "sid": String(w["sid"]), "pos": Vector3(float(p[0]), float(p[1]), float(p[2])) if p.size() == 3 else null,
			"lacks": lacks(session, slot, id), "had": bool(w.get("had", false)) or has(session, slot, id)})
	return out


static func lay_aside(session: Object, slot: int, id: String) -> bool:
	var w: Dictionary = _kept(session, slot).get(id, {})
	if w.is_empty() or bool(w.get("aside", false)):
		return false
	w["aside"] = true
	return true


## After a story is settled: {name, where, sid, pos} of whoever has a word for him about it, {} for nobody.
static func word_from(run: Dictionary) -> Dictionary:
	var af := StoryEngine.after_of(run, StoryEngine.word_waiting(run))
	if af.is_empty():
		return {}
	return {"name": String(((run.get("cast", {}) as Dictionary).get(String(af["who"]), {}) as Dictionary).get("name", "")), "where": StoryEngine.where_name(String(af["at"])),
		"sid": TownLife.VALLEY_SID, "pos": ValleyStories.anchor_pos(String(af["at"]))}


## Has he got it, as far as the books say (a plot, a hand and a horse are the scene's: `had` of the last poll).
static func has(session: Object, slot: int, id: String) -> bool:
	match id:
		"house":
			var h := ValleyHomes.of(session)
			return h != null and h.site_ids().any(func(s: String) -> bool: return h.owner_of(int(h.house(s)["bid"])) == slot)
		"holding":
			var m := ValleyManor.of(session)
			return m != null and not m.estates_of(slot).is_empty()
		"seat":
			var c := ValleyCouncil.of(session)
			return c != null and String(c.rank_check(slot).get("reason", "")) == "max"
	return false


## What he still lacks for it, one sentence ("" when it is only money): the hall's own words.
static func lacks(session: Object, slot: int, id: String) -> String:
	if id != "seat":
		return ""
	var c := ValleyCouncil.of(session)
	return String(c.rank_check(slot).get("text", "")) if c != null else ""


## The cheapest house the town would sell him today for money alone: its id, 0 for none.
static func _house_for(h: ValleyHomes, slot: int) -> Dictionary:
	var best := {}
	for s: String in h.site_ids():
		var r := h.house(s)
		var bid := int(r["bid"])
		if h.owner_of(bid) >= 0 or h.is_ruin_for_nobody(bid) or h.standing_of(slot, bid) < h.min_standing_of(bid) or r.has("town"):
			continue
		var price := int(h.deed(bid).get("deed_value", 0))
		if price > 0 and (best.is_empty() or price < int(best["price"])):
			best = {"price": price, "pos": r["door"], "where": String(r["label"])}
	return best


## The thing as it is offered now: {price, pos, where (words, "" for the data's own), had}, {} when it is not to be had here.
static func _offer(lv: LivingValley, slot: int, id: String) -> Dictionary:
	var s: Object = lv.session
	match id:
		"house":
			var h := ValleyHomes.of(s)
			return _house_for(h, slot) if h != null else {}
		"holding":
			var m := ValleyManor.of(s)
			var stone: Variant = ValleyWaystoneStones.stone_of(lv, "assize_exchequer_pillar")
			return {"price": int((ManorEstateSim.ESTATE_TIERS[HOLDING] as Dictionary)["deed_price_cp"]), "pos": stone if stone is Vector3 else null} if m != null else {}
		"seat":
			var c := ValleyCouncil.of(s)
			var need := int(c.rank_check(slot).get("next_index", 0)) if c != null and String(c.rank_check(slot).get("reason", "")) != "no_realm" else 0
			return {"price": 0, "pos": ValleyStories.anchor_pos("hall")} if need >= 2 else {}      # when he belongs to it: before, it is nobody's business
		"plot":
			var hs := lv.get_node_or_null(ValleyHomestead.NODE_NAME) as ValleyHomestead
			var site: Dictionary = hs.sites.get(hs.site_of(slot), {}) if hs != null else {}
			return {"price": ValleyHomestead.plot_price(), "pos": site["table"], "had": hs.state.has(slot)} if site.get("table") is Vector3 else {}
		"hand":
			var land := lv.get_node_or_null(ValleyLand.NODE_NAME) as ValleyLand
			if land == null or land.hands == null or not (land.hands.has_land(slot) or land.hands.has_stall(slot)):
				return {}                                     # (nobody hires a hand for nothing to do)
			var wage := 0
			for hv: Variant in (ValleyHands.data().get("people", []) as Array):
				var ww := int((hv as Dictionary).get("wage_week", 0)) if hv is Dictionary else 0
				wage = ww if wage == 0 or ww > 0 and ww < wage else wage
			var at := land.place_pos(ValleyHands.PLACE)
			return {"price": wage, "pos": at, "had": int((land._ensure_slot(slot).get("hands", {}) as Dictionary).get("n", 0)) > 0} if wage > 0 and at.is_finite() else {}
		"mount":
			var vm := ValleyMounts.of(lv)
			return {"price": ValleyMounts.price_cp(), "pos": vm.stable_anchor(), "had": vm.owns_horse(slot)} if vm != null and vm.stable_anchor() != Vector3.ZERO else {}
	return {}


## Once a day: notes what he has got since, and tells him of one thing he can pay for by now and has not been told of.
static func poll(lv: Node) -> String:
	if not lv is LivingValley or AwayTown.is_away(lv):
		return ""
	var v := lv as LivingValley
	var slot := int(v.local_slot)
	var e := _e(v.session)
	if e == null or not e.slots.has(slot) or e.day < 0:
		return ""
	var kept := _kept(v.session, slot)
	var newest := -1000000
	for w: Dictionary in kept.values():
		newest = maxi(newest, int(w["told_tick"]) / StoryEngine.TICKS_PER_DAY)
	var may := e.journey_day(slot, e.day) >= FROM_DAY and not e.quiet(slot) and not e.story_day(slot) and e.day - newest >= GAP_DAYS and not bool(v.get(&"_in_dungeon"))
	var purse := ValleyManor.of(v.session).purse_of(slot) if ValleyManor.of(v.session) != null else 0
	var best := ""
	var got := {}
	for id: String in IDS:
		if kept.has(id) and not (id in ["plot", "mount", "hand"]) or not kept.has(id) and not may:
			continue
		var o := _offer(v, slot, id)
		if o.is_empty():
			continue
		if kept.has(id):
			kept[id]["had"] = bool(o.get("had", false))
			continue
		if bool(o.get("had", false)) or has(v.session, slot, id) or int(o["price"]) > purse:
			continue
		if best == "" or int(o["price"]) > int(got["price"]):          # of several the dearest he can pay: what he could not yesterday
			best = id
			got = o
	if best == "":
		return ""
	var who := _teller(e, v.session, best)
	var where := String(got.get("where", ""))
	where = where if where != "" else StoryEngine.word("wishes.%s.where" % best)
	var pos: Variant = got.get("pos")
	kept[best] = {"price": int(got["price"]), "who": who, "told_tick": e.now_min if e.now_min >= 0 else e.day * StoryEngine.TICKS_PER_DAY, "where": where, "sid": TownLife.VALLEY_SID,
		"pos": [snappedf((pos as Vector3).x, 0.01), snappedf((pos as Vector3).y, 0.01), snappedf((pos as Vector3).z, 0.01)] if pos is Vector3 else [], "had": false, "aside": false}
	var text := StoryEngine.word("wishes.%s.says" % best, {"who": who, "where": where, "price": VoiceWords.money(int(got["price"]))})
	ValleyFirstHour.tell(lv, text, "story", 6.0)
	ValleyTownSights._journal(v.session, slot, StoryEngine.word("wishes.%s.title" % best), text)
	return best


## Somebody of the town who would know: cast like a story's people, by name.
static func _teller(e: StoryEngine, session: Object, id: String) -> String:
	var c := StoryCast.cast_role(ValleyStories.snapshot(session), "wish_" + id, "who", {"rule": String(TELLERS[id]), "fallback": "figure:townsfolk"}, {})
	return String(c.get("name", ""))

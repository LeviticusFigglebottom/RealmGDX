class_name PlaceWord
extends RefCounted
## What comes of what he did at a wild place (the lead, 25 December: whether anybody in the next hamlet speaks of it, and what is different
## when he comes again after a week). Words and days: data/surfacing/place_word.json. Nothing is kept but days, in what the places keep
## already: slot `used` "did|<place>|<act>" (the day he last did it) and "told|<place>|<act>|<town>" (the day that town spoke of it), so a
## save and a load keep both.
##   note     ValleyPlaces, when an act was granted, a den driven off or cleared
##   say      ValleyTalk and SettlementTalk, when a talk opens: one line, of the newest deed this town may know and has not spoken of
##   unsaid   ResidentTalk, when that line had to give way to a more pressing one: the town still has it to tell
##   came_out LivingValley, when he comes up out of a dungeon; mouth_again: the words on going in once more
##   again    ValleyPlaces' card: what became of it, from again_days on

const REL := "surfacing/place_word.json"
const KIND := "place_word"           # the line's kind in a talk
const DAY_KEY := "told_day|places"

static var _doc: Dictionary = {}


static func doc() -> Dictionary:
	if _doc.is_empty():
		var v: Variant = DataRoot.load_json(REL)
		_doc = v if v is Dictionary else {}
	return _doc


static func rule(key: String, dflt: float) -> float:
	return float((doc().get("rules", {}) as Dictionary).get(key, dflt))


## The words for an act at a kind of place: its own, else its template's: {heard, again}, {} when nobody speaks of it.
static func row(wp: WildPlaces, poi: String, act: String) -> Dictionary:
	if act.begins_with(PlaceMoments.TOLD):
		return PlaceMoments.word_row(poi, act)
	var own: Dictionary = (doc()["places"] as Dictionary).get(poi, {})
	if own.has(act):
		return own[act]
	var tpl := String((wp.places.get(poi, {}) as Dictionary).get("template", ""))
	return ((doc()["templates"] as Dictionary).get(tpl, {}) as Dictionary).get(act, {})


static func fill(raw: Variant, wp: WildPlaces, poi: String, id: String) -> String:
	var t := String((raw as Array)[posmod(hash(id), (raw as Array).size())]) if raw is Array else String(raw)
	return WildPlaces.fill(t, {"title": String((wp.places.get(poi, {}) as Dictionary).get("title", ""))})


static func note(used: Dictionary, wp: WildPlaces, id: String, poi: String, act: String, day: int) -> void:
	if not row(wp, poi, act).is_empty():
		used["did|%s|%s" % [id, act]] = day


## The line this town has for him today, and what it is of: {text, key}, {} for none. `towns`: [{sid, pos (x, z)}]; `places`: rows of the plan.
static func heard(used: Dictionary, wp: WildPlaces, places: Array, towns: Array, sid: int, day: int) -> Dictionary:
	if int(used.get(DAY_KEY, -1)) == day:
		return {}
	var at := {}
	for p: Dictionary in places:
		at[String(p["id"])] = p
	var best := {}
	var best_day := -1
	for k: Variant in used.keys():
		var parts := String(k).split("|")
		if parts.size() != 3 or parts[0] != "did" or not at.has(parts[1]):
			continue
		var since := day - int(used[k])
		if since < int(rule("heard_from_days", 1)) or since > int(rule("heard_to_days", 16)) or int(used.get("told|%s|%s|%d" % [parts[1], parts[2], sid], -1)) >= int(used[k]):
			continue
		if not _hears(at[parts[1]], towns, sid, since) or int(used[k]) < best_day or (int(used[k]) == best_day and String(k) > String(best["of"])):
			continue
		var poi := String((at[parts[1]] as Dictionary)["poi"])
		var words := row(wp, poi, parts[2])
		if words.is_empty():
			continue
		best_day = int(used[k])
		best = {"text": fill(words["heard"], wp, poi, parts[1]), "key": "told|%s|%s|%d" % [parts[1], parts[2], sid], "of": String(k)}
	return best


## Is this the place's nearest town, or one near enough that word has come by now?
static func _hears(p: Dictionary, towns: Array, sid: int, since: int) -> bool:
	var pos: Vector3 = p["pos"]
	var mine := INF
	var least := INF
	for t: Dictionary in towns:
		var m := (t["pos"] as Vector2).distance_to(Vector2(pos.x, pos.z))
		least = minf(least, m)
		if int(t["sid"]) == sid:
			mine = m
	return is_finite(mine) and (mine <= least + 0.5 or (since >= int(rule("far_days", 4)) and mine <= rule("far_m", 1500.0)))


## The mouth of the dungeon behind `mouth_slot` in this country (its kind is one of the 88 too): {id, poi, mouth, ...}, {} for none.
static func _mouth(lv: Node, mouth_slot: int) -> Dictionary:
	for e: Dictionary in SettlementEntrances.entrances_of(lv):
		if int(e["slot"]) == mouth_slot:
			return e
	return {}


## He has come out of a dungeon again (LivingValley.action_toggle_dungeon, not on a load): somebody has seen it.
static func came_out(lv: Node, mouth_slot: int) -> void:
	var pl := _places(lv)
	var e := _mouth(lv, mouth_slot)
	if pl != null and not e.is_empty():
		note(pl.store(lv).slot(int(lv.get(&"local_slot")))["used"], pl.wp, String(e["id"]), String(e["poi"]), "down", ValleyPlaces.today(lv))


## What the mouth shows of his last time down there, for the words on going in; "" too soon or never been.
static func mouth_again(lv: Node, mouth_slot: int) -> String:
	var pl := _places(lv)
	var e := _mouth(lv, mouth_slot)
	return again(pl.store(lv).slot(int(lv.get(&"local_slot")))["used"], pl.wp, String(e["id"]), String(e["poi"]), ValleyPlaces.today(lv)) if pl != null and not e.is_empty() else ""


static func _places(lv: Node) -> ValleyPlaces:
	var vl := ValleyLife.of(lv)
	var pl := vl.provider("places") as ValleyPlaces if vl != null else null
	return pl if pl != null and pl.store(lv) != null else null


static func say(host: Variant, out: Dictionary, sid: int, opening: bool) -> Dictionary:
	if not opening or bool(out.get("closed", false)) or int(out.get("npc", 0)) == 0 or not (host is Node) or not is_instance_valid(host) or OneVoice.spoken(out):
		return out
	var lv := host as Node
	var pl := _places(lv)
	if pl == null:
		return out
	var used: Dictionary = pl.store(lv).slot(int(lv.get(&"local_slot")))["used"]
	var day := ValleyPlaces.today(lv)
	var h := heard(used, pl.wp, pl.told_rows(lv), pl._news_towns(lv), sid, day)
	if h.is_empty():
		return out
	var lines: Array = out.get("lines", [])
	lines.append({"who": int(out["npc"]), "text": String(h["text"]), "kind": KIND, "marks": {String(h["key"]): int(used.get(String(h["key"]), -1)), DAY_KEY: int(used.get(DAY_KEY, -1))}})
	used[String(h["key"])] = day
	used[DAY_KEY] = day
	out["lines"] = lines
	return out


## The talk's menu says one thing when a talk opens, the most pressing. Where this line had to give way (what the speaker remembers of him, a wish)
## the town has not told him yet: its days are as they were, and the next one he speaks to tells it. `made`: the lines there were, `shown`: those
## that were said. True when it waits.
static func unsaid(used: Dictionary, made: Array, shown: Array) -> bool:
	for l: Dictionary in made:
		if l.has("marks") and not shown.any(func(s: Dictionary) -> bool: return String(s.get("text", "")) == String(l["text"])):
			for k: String in l["marks"]:
				if int(l["marks"][k]) < 0:
					used.erase(k)
				else:
					used[k] = int(l["marks"][k])
			return true
	return false


static func put_back(lv: Node, made: Array, shown: Array) -> bool:
	if not made.any(func(l: Dictionary) -> bool: return l.has("marks")):
		return false
	var pl := _places(lv)
	return pl != null and unsaid(pl.store(lv).slot(int(lv.get(&"local_slot")))["used"], made, shown)


## What has become of what he did there, for the card: of the newest deed that is old enough, "" for none.
static func again(used: Dictionary, wp: WildPlaces, id: String, poi: String, day: int) -> String:
	var newest := -1
	var act := ""
	for k: Variant in used.keys():                          # two deeds of one day: by their names, since a load gives the keys in another order
		var parts := String(k).split("|")
		if parts.size() == 3 and parts[0] == "did" and parts[1] == id and (int(used[k]) > newest or (int(used[k]) == newest and parts[2] < act)) and not row(wp, poi, parts[2]).is_empty():
			newest = int(used[k])
			act = parts[2]
	return fill(row(wp, poi, act)["again"], wp, poi, id) if act != "" and day - newest >= int(rule("again_days", 6)) else ""

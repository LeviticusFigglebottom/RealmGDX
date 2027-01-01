class_name SettlementVoice
extends RefCounted
## What one person of a country town says of their own accord as a talk opens (data/themes/<theme>/settlements/voices.json): by their
## age, calling, house and household, by the hour and the weather, by the town's own matter as it touches them, and of places one
## can go to: a shop with its keeper, the next town, a wild place in reach. Asked by SettlementTalk; the older talk of the place
## (SettlementPeople.talk) stays under "Rumours?", and is all there is where a theme has no voices.
##
## Pure: `town_facts` gathers what the town has, `pick` chooses. A row is used only where each of its {tokens} is known. In one
## day no row is said twice while there is another that fits, and no sentence at all.

const E := preload("res://people/people_enums.gd")
const REL := "settlements/voices.json"
const S_VOICE := 0x5601CE
const REACH_M := 1300.0            # a wild place farther off is nobody's daily talk
const SEE := ["{shop}", "{near}", "{wild}"]


static func doc() -> Dictionary:
	var v: Variant = ThemeData.load_json(REL)
	return v if v is Dictionary else {}


## What everybody of a town may speak of. `shops` TownModel businesses, `wild` [{title, pos: Vector3}], `crises` the town's, `past` past_of's.
## `prides`: TownPride.voices (what the town is proud of, and what is said of the neighbours').
static func town_facts(rec: Dictionary, cast: Dictionary, all_recs: Array, shops: Array, wild: Array, crises: Array, past := {}, prides: Array = []) -> Dictionary:
	var c: Vector2 = rec["pos"]
	var houses := {}
	for r: Dictionary in cast["residents"]:
		var hh := String(r["household"])
		if not houses.has(hh):
			houses[hh] = []
		(houses[hh] as Array).append(r)
	var type_of := {}
	for b: Dictionary in rec["buildings"]:
		type_of[String(b["id"])] = b
	var out := {"rec": rec, "houses": houses, "buildings": type_of, "crises": crises, "fresh": int(past.get("fire", -1)) == 0, "shops": [], "near": [], "wild": [], "work_name": {}, "past": past, "prides": prides,
		"doors": (rec["buildings"] as Array).size()}
	for s: Dictionary in shops:
		out["work_name"][String(s.get("building_id", ""))] = _the(String(s["name"]))
		var keeper := _first(String(s.get("keeper", "")))
		if keeper != "" and s.get("pos") is Vector3:
			var at := Vector2((s["pos"] as Vector3).x, (s["pos"] as Vector3).z)
			(out["shops"] as Array).append({"shop": _the(String(s["name"])), "keeper": keeper, "kind": String(s["kind"]), "shopdir": _dir(at - c)})
	for o: Dictionary in SettlementPeople.nearest(rec, all_recs, 3):
		if String(o.get("name", "")) != "":
			(out["near"] as Array).append({"near": String(o["name"]), "neardir": _dir(Vector2(o["pos"]) - c)})
	for w: Dictionary in wild:
		var d := Vector2((w["pos"] as Vector3).x, (w["pos"] as Vector3).z) - c
		if d.length() <= REACH_M and String(w["title"]).begins_with("the "):
			(out["wild"] as Array).append({"wild": String(w["title"]), "wilddir": _dir(d), "wildfar": _far(d.length())})
	return out


## The house `bid` burns today: whose it is, in words, for the rows with {burnt} (the shop's name, else the family's), and in the facts as `burnt`.
static func burnt(facts: Dictionary, cast: Dictionary, bid: String) -> void:
	facts["burnt"] = ""
	facts["burnt_bid"] = bid
	if bid == "":
		return
	facts["burnt"] = String((facts["work_name"] as Dictionary).get(bid, ""))
	if String(facts["burnt"]) != "":
		return
	for r: Dictionary in cast["residents"]:
		var fam := String(r["name"]).get_slice(" ", 1)
		if String(r.get("home", "")) == bid and fam != "" and not String(r["name"]).contains(" of "):
			facts["burnt"] = "the %s house" % fam
			return


const YEAR := 360
const FRESH_DAYS := 2              # so long a fire is the matter of the day (rows with "matter"), and only then a thing of the past
const SAW_AGE := 6                 # who was younger has it from others

static var _read := {}             # the Chronicle's instance -> {n, last, rows}: read on from where it was read to


## What happened in settlement `sid` within living memory: {what: days ago}, the newest of each kind (voices.json "past").
static func past_of(ch: Object, sid: int) -> Dictionary:
	if ch == null or sid == 0 or not ch.has_method(&"events_since") or not ch.has_method(&"event_count"):
		return {}
	var cfg: Dictionary = doc().get("past", {})
	var kinds: Dictionary = cfg.get("kinds", {})
	var n := int(ch.call(&"event_count"))
	var c: Dictionary = _read.get(ch.get_instance_id(), {})
	if not c.is_empty() and (int(c["n"]) > n or TownFalls.last_stamp(ch, int(c["n"])) != String(c["last"])):
		c = {}                      # another history under the same object
	var rows: Array = c.get("rows", [])
	if c.is_empty() or int(c["n"]) != n:
		for ev: Dictionary in ch.call(&"events_since", int(c.get("n", 0)), 0.0, false):
			var k := int(ev.get("kind", 0))
			var what := String(kinds.get(String(E.EVENT_KINDS[k]), "")) if k > 0 and k < E.EVENT_KINDS.size() else ""
			if what != "" and int(ev.get("place", 0)) != 0 and not bool(ev.get("secret", false)):
				rows.append([int(ev["place"]), what, int(ev.get("tick", 0))])
		if _read.size() > 4:
			_read.clear()
		_read[ch.get_instance_id()] = {"n": n, "last": TownFalls.last_stamp(ch, n), "rows": rows}
	var now := int(ch.call(&"get_tick"))
	var out := {}
	for r: Array in rows:                  # oldest first
		var days := (now - int(r[2])) / 1440
		if int(r[0]) == sid and days <= int(cfg.get("years", 70)) * YEAR:
			out[r[1]] = days
	return out


## The next thing `r` says on `day`: {text, see, id}, {} when nothing fits. `said` is that day's own dictionary, kept by the caller.
## `now`: {hour, wet}. `seed`: the journey's. `heard`: rows he has heard anywhere; another that fits as well is said before them.
static func pick(facts: Dictionary, r: Dictionary, now: Dictionary, day: int, said: Dictionary, seed: int, heard: Dictionary = {}) -> Dictionary:
	var d := doc()
	var who := RealmRng.hash_string(String(r["id"])) & 0x7FFFFFFF
	var nth := int(said.get("n:" + String(r["id"]), 0))
	var salt := day * 64 + nth
	var asked := float(int(said.get("asked", 0)))
	# Cloud U: a town with a host before its walls speaks of that first, and more than of any other matter.
	var foremost := ""
	for f: Variant in (d.get("matter_first", []) as Array):
		if foremost == "" and (facts["crises"] as Array).has(String(f)):
			foremost = String(f)
	var matter := not (facts["crises"] as Array).is_empty() and float(int(said.get("matter", 0))) <= asked * float(d.get("fresh_share" if bool(facts.get("fresh", false)) else ("matter_share_first" if foremost != "" else "matter_share"), 0.3))
	var see := float(int(said.get("see", 0))) <= asked * float(d.get("see_share", 0.4))
	var own := _own(facts, r)
	var rows: Array = []
	var all: Array = d.get("rows", [])
	var prides: Array = facts.get("prides", [])
	var n_all := all.size()
	all = all + prides
	var proud := float(int(said.get("pride", 0))) <= asked * float(d.get("pride_share", 0.25))
	for i in all.size():
		var row: Dictionary = all[i]
		if i >= n_all and (not proud or heard.has(String(row["t"]))):
			continue                # their pride now and then, and each word of it to him once
		if _fits(row, facts, r, now):
			# What is wanted first: the town's matter, then a place to go to; what somebody said today comes last.
			var k := RealmRng.draw_f01(seed, who, S_VOICE, salt, 10 + i)
			k += 0.0 if row.has("matter") == matter else 4.0 if matter else 2.0
			k += 0.0 if _sees(row) == see or (matter and row.has("matter")) else 1.0
			k += 1.5 if foremost != "" and matter and String(row.get("matter", "")) != foremost else 0.0
			k -= 0.9 if row.has("past") else 0.0
			k -= 0.6 if row.has("job") or row.has("when") else 0.0
			k += 0.9 if heard.has(int(i)) and i < n_all else 0.0
			k -= 3.0 if i >= n_all else 0.0         # first of all, but for the town's trouble; and their own before the neighbours'
			k -= 2.0 if bool(row.get("own", false)) and int(said.get("proud", 0)) < 2 else 0.0
			k += 16.0 * float(int(said.get("r:%d" % i, 0))) + (8.0 if int(said.get("l:" + String(r["id"]), -1)) == i else 0.0)
			rows.append([k, i])
	rows.sort()
	for q: Array in rows:
		var row2: Dictionary = all[int(q[1])]
		var text := _say(row2, facts, own, seed, who, salt, said)
		if text == "" or said.has("t:" + text):
			continue
		said["t:" + text] = true
		said["r:%d" % int(q[1])] = int(said.get("r:%d" % int(q[1]), 0)) + 1
		said["n:" + String(r["id"])] = nth + 1
		said["l:" + String(r["id"])] = int(q[1])
		heard[int(q[1]) if int(q[1]) < n_all else String(row2["t"])] = true
		said["pride"] = int(said.get("pride", 0)) + int(int(q[1]) >= n_all)
		if bool(row2.get("own", false)):
			said["proud"] = int(said.get("proud", 0)) + 1
		said["asked"] = int(asked) + 1
		said["see"] = int(said.get("see", 0)) + int(_sees(row2))
		said["matter"] = int(said.get("matter", 0)) + int(row2.has("matter"))
		return {"text": text, "see": _sees(row2), "id": int(q[1]), "matter": String(row2.get("matter", "")), "known": String(row2.get("known", ""))}
	return {}


## What `r` says first to a player they have had to do with: `mem` one row of TownMemory.to_tell. "" when no line of voices.json "remember" fits
## that has not been said here today.
static func recall(facts: Dictionary, r: Dictionary, mem: Dictionary, day: int, said: Dictionary, seed: int, you := "") -> String:
	var n := int(mem["n"])
	var days := int(mem["days"])
	var rows := (doc().get("remember", []) as Array).filter(func(x: Dictionary) -> bool:
		var span: Array = x.get("days", [0, 1000000])
		return String(x["kind"]) == String(mem["kind"]) and (x["who"] as Array).has(String(r["age_band"])) and n >= int(x.get("least", 1)) and n <= int(x.get("most", 1000000)) \
			and days >= int(span[0]) and days <= int(span[1]) and (not x.has("answered") or bool(x["answered"]) == (String(mem["what"]) == TownMemory.ANSWERED)) \
			and (not x.has("night") or bool(x["night"]) == bool(mem.get("night", false))) and not said.has("m:" + String(x["t"])))
	return _first_unsaid(rows, facts, r, {"n": _number(n), "what": String(mem["what"]), "beast": String(mem.get("beast", mem["what"])), "ago": _since(days)}.merged({"you": you} if you != "" else {}), day, said, seed)


## What somebody on the road says of a theft in a town (`mem`: TownMemory.on_the_road), "" without words for it.
static func road_line(mem: Dictionary) -> String:
	var rows := (doc().get("remember", []) as Array).filter(func(x: Dictionary) -> bool: return String(x["kind"]) == ({"afar_blood": "road_blood", "afar_beast": "road_beast"}.get(String(mem.get("kind", "afar")), "road")))
	return "" if rows.is_empty() else String(rows[posmod(int(mem["days"]) + int(mem["n"]), rows.size())]["t"]).format({"what": mem["what"], "ago": _since(int(mem["days"])), "beast_c": RumourMill.cap(String(mem.get("beast", "")))})


## How one he robbed, and never made it good to, serves him.
static func sore_line(turn: int) -> String:
	var rows: Array = doc().get("sore", [])
	return "" if rows.is_empty() else String(rows[posmod(turn, rows.size())])


## How `r` says good day in their own way, "" when every such line has been heard here today (voices.json "greet"). To one they have had to do
## with (`known`) nobody says what is said to a stranger ("new").
static func greet(facts: Dictionary, r: Dictionary, now: Dictionary, day: int, said: Dictionary, seed: int, known := false) -> String:
	var rows := (doc().get("greet", []) as Array).filter(func(x: Dictionary) -> bool: return _fits(x, facts, r, now) and not (known and bool(x.get("new", false))))
	return _first_unsaid(rows, facts, r, {}, day, said, seed)


static func _first_unsaid(rows: Array, facts: Dictionary, r: Dictionary, more: Dictionary, day: int, said: Dictionary, seed: int) -> String:
	var own := _own(facts, r)
	own.merge(more, true)
	if rows.is_empty():
		return ""
	var who := RealmRng.hash_string(String(r["id"])) & 0x7FFFFFFF
	var from := RealmRng.draw_int_range(seed, who, S_VOICE, day * 64 + 63, 5, 0, rows.size() - 1)
	for i in rows.size():
		var row: Dictionary = rows[(from + i) % rows.size()]
		if String(row["t"]).contains("{what") and String(more.get("what", "")) == "":
			continue
		var text := _say(row, facts, own, seed, who, day * 64 + 63, said)
		if text != "" and not said.has("t:" + text):
			said["t:" + text] = true
			said["m:" + String(row["t"])] = true      # one of them has said it: not the next child with another name in it
			return text
	return ""


static func _since(days: int) -> String:
	return ["earlier today", "yesterday", "two days ago"][maxi(days, 0)] if days <= 2 else TownFalls.ago(days)


## The next day's `said`: only what each of them said last is still remembered, so that they do not begin with it again.
static func next_day(said: Dictionary) -> Dictionary:
	var out := {}
	for k: String in said:
		if k.begins_with("l:"):
			out[k] = said[k]
	return out


static func _sees(row: Dictionary) -> bool:
	return bool(row.get("see", false)) or SEE.any(func(t: String) -> bool: return String(row["t"]).contains(t))


static func _fits(row: Dictionary, facts: Dictionary, r: Dictionary, now: Dictionary) -> bool:
	if row.has("who") and not (row["who"] as Array).has(String(r["age_band"])):
		return false
	if row.has("job"):
		var jobs: Array = row["job"] if row["job"] is Array else [row["job"]]
		if String(r["age_band"]) == "child" or not (jobs.has(String(r["role"])) or jobs.has(String(r.get("calling", "")))):
			return false
	if bool(row.get("working", false)) and String(r["work"]) == "":
		return false
	if row.has("matter") and not (facts["crises"] as Array).has(String(row["matter"])):
		return false
	if String(row["t"]).contains("{burnt") and String(r["home"]) == String(facts.get("burnt_bid", "?")):
		return false                # nobody tells of the own house as of another's
	if row.has("past"):
		var ago := int((facts["past"] as Dictionary).get(String(row["past"]), -1))
		if ago < 0 or (ago < FRESH_DAYS and String(row["past"]) == "fire") or (float(int(r.get("age", 0))) - float(ago) / YEAR >= SAW_AGE) != bool(row["saw"]):
			return false
	var h := float(now.get("hour", 12.0))
	match String(row.get("when", "")):
		"morning": return h >= 4.0 and h < 9.0
		"evening": return h >= 18.0 and h < 23.0
		"wet": return bool(now.get("wet", false))
	return true


## What is this one's alone.
static func _own(facts: Dictionary, r: Dictionary) -> Dictionary:
	var rec: Dictionary = facts["rec"]
	var out := {"doors": _number(int(facts["doors"]))}
	if String(rec.get("name", "")) != "":
		out["place"] = String(rec["name"])
	if String(facts.get("burnt", "")) != "":
		out["burnt"] = facts["burnt"]
	for k: String in ["centre", "goods"]:
		var w := SettlementPeople._trade_name(rec, "centre") if k == "centre" else SettlementPeople._goods_name(rec)
		if w != "":
			out[k] = w
	if int(r.get("age", 0)) > 0:
		out["age"] = str(int(r["age"]))
	var house: Array = (facts["houses"] as Dictionary).get(String(r["household"]), [])
	if house.size() > 1:
		out["folkn"] = _number(house.size())
		out["mates"] = house.filter(func(o: Dictionary) -> bool: return o != r and (String(o["age_band"]) != "child" or String(r["age_band"]) == "child")) \
			.map(func(o: Dictionary) -> String: return _first(String(o["name"])))
	var b: Dictionary = (facts["buildings"] as Dictionary).get(String(r["home"]), {})
	if not b.is_empty():
		var fam := String(r["name"]).get_slice(" ", 1)
		out["home"] = String((facts["work_name"] as Dictionary).get(String(r["home"]), "the %s house" % fam if fam != "" and not String(r["name"]).contains(" of ") else "our house"))
	if (facts["work_name"] as Dictionary).has(String(r["work"])):
		out["work"] = facts["work_name"][String(r["work"])]
	return out


## The row's sentence with its tokens filled, "" when one of them is not known. A shop, a town and a place are drawn for the one who speaks, and
## those named least today come first.
static func _say(row: Dictionary, facts: Dictionary, own: Dictionary, seed: int, who: int, salt: int, said: Dictionary) -> String:
	var t := String(row["t"])
	var v := own.duplicate()
	var mates: Array = own.get("mates", [])
	if not mates.is_empty():
		v["mate"] = mates[RealmRng.draw_int_range(seed, who, S_VOICE, salt, 2, 0, mates.size() - 1)]
	var named: Array[String] = []
	for g: Array in [["shops", "shop"], ["near", "near"], ["wild", "wild"]]:
		if not t.contains("{" + String(g[1])) and not (g[1] == "shop" and t.contains("{keeper}")):
			continue
		var best: Dictionary = {}
		var bk := INF
		var list: Array = facts[g[0]]
		for i in list.size():
			if g[1] == "shop" and row.has("shop") and not (row["shop"] as Array).has(list[i]["kind"]):
				continue
			var k := 4.0 * float(int(said.get("s:" + String(list[i][g[1]]), 0))) + RealmRng.draw_f01(seed, who, S_VOICE, salt, 1000 + i)
			if String(list[i][g[1]]) in [own.get("home", ""), own.get("work", "")]:
				k += 100.0                        # nobody is sent to the speaker's own door
			if k < bk:
				bk = k
				best = list[i]
		if best.is_empty() or bk >= 100.0:
			return ""
		v.merge(best, true)
		named.append("s:" + String(best[g[1]]))
	if row.has("past"):
		v["ago"] = TownFalls.ago(int(facts["past"][row["past"]]))
	v.erase("mates")
	for k2: String in v.keys():
		v[k2 + "_c"] = _cap(String(v[k2]))
	var out := _cap(t.format(v)) if not t.is_empty() else ""
	if out.contains("{"):
		return ""
	var again := RegEx.create_from_string("([.!?] )(the |our )")          # a name at the head of a sentence
	for m: RegExMatch in again.search_all(out):
		out = out.substr(0, m.get_start(2)) + _cap(m.get_string(2)) + out.substr(m.get_end(2))
	for n: String in named:
		said[n] = int(said.get(n, 0)) + 1
	return out


static func _cap(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)


static func _first(name: String) -> String:
	return name.get_slice(" ", 0)


## A shop's name inside a sentence: "The Posting Yard" is "the Posting Yard".
static func _the(name: String) -> String:
	return "the " + name.substr(4) if name.begins_with("The ") else name


static func _dir(d: Vector2) -> String:
	return String((SettlementPeople._data(SettlementPeople.TALK_REL).get("directions", {}) as Dictionary).get(SettlementPeople._dir8(d), ""))


static func _far(m: float) -> String:
	for row: Array in doc().get("far", []):
		if m <= float(row[0]):
			return String(row[1])
	return ""


static func _number(n: int) -> String:
	var w: Array = doc().get("numbers", [])
	return String(w[n]) if n >= 0 and n < w.size() else str(n)

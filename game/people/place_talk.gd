extends RefCounted
## The people of the open country's places talk (people lane; words: cloud Y, data/surfacing/place_voices.json, docs/cloud/y/VOICES.md).
## Whoever has a voice there stands in the people's book under a name of their own and speaks in the common talk panel (ValleyTalk): how they
## greet the first time, again, by night and when their matter is settled; what one can ask them; and one thing to do for or against
## them, with its step at a thing of the place and its two ways, one of them perhaps in the town.
## What has happened between them and the player is the place's shared state, "voices": slot -> {name, met, asked, thing, way, day}.
##
##   PlaceTalk.voice("lighthouse", "lightkeeper")      # the row, {} where nobody has words yet: then the place's card opens, as before

const REL := "surfacing/place_voices.json"
const KEY := "place:"                    # a person's key in the book: place:<place id>/<slot>
const PRE := "placetalk:"                # a choice of the panel
const AT := "#voice:"                    # an interact target at a thing: <place id>#voice:<slot>/<way or "step">
const NIGHT := [21.0, 5.5]
const WORDS := {"ask": "\"Is something the matter?\"", "taken": "{title}: {objective}", "again": "\"Remind me.\"", "bye": "\"Good day to you.\"", "short": "That would cost {cost} copper, and you have not got it."}


static func doc() -> Dictionary:
	return PoiStyle._json(REL)


static func voice(kind: String, slot: String) -> Dictionary:
	return {} if kind == "" else (doc().get("voices", {}) as Dictionary).get("%s/%s" % [kind, slot.get_slice("@", 0)], {})


static func is_one(key: String) -> bool:
	return key.begins_with(KEY)


static func places(host: Node) -> ValleyPlaces:
	var life := ValleyLife.of(host) if host != null else null
	return life.provider("places") as ValleyPlaces if life != null else null


## [place id, slot] of a key of the book or of a figure's id (<place id>/<slot>).
static func apart(key: String) -> Array:
	var s := key.trim_prefix(KEY)
	var i := s.rfind("/")
	return [s.left(i), s.substr(i + 1)]


static func _row(vp: ValleyPlaces, id: String, slot: String) -> Dictionary:
	return voice(String(vp.plan_row(id).get("poi", "")), slot)


## What is between the player and somebody there. Written into the save's place.
static func _told(vp: ValleyPlaces, host: Node, id: String, slot: String) -> Dictionary:
	var st := vp.store(host).place(id)
	return (st.get_or_add("voices", {}) as Dictionary).get_or_add(slot, {})


## One name, the same for ever: by their face's seed, of the names their row has for their sex.
static func name_of(row: Dictionary, person: Dictionary) -> String:
	var names: Dictionary = row.get("names", {})
	var of: Array = names.get(String(person.get(&"sex", "m")), [])
	if of.is_empty():
		for k: String in names:
			of = names[k]
	return String(of[int(person.get(&"person_seed", 0)) % of.size()]) if not of.is_empty() else ""


# ------------------------------------------------------------------ who can be spoken to

## Whoever is spoken to there as ValleyTalk's candidate, {} without a voice.
static func candidate(vp: ValleyPlaces, person: String) -> Dictionary:
	var who := apart(person)
	var row := _row(vp, who[0], who[1])
	if row.is_empty() or not is_instance_valid(vp.bodies):
		return {}
	var p := vp.bodies.folk_person(person)
	return {"key": KEY + person, "name": name_of(row, p), "pos": vp.bodies.folk_pos(person), "role": String(p.get(&"role", "commoner")),
		"age": String(p.get(&"age_band", "adult")), "activity": "place"}


## Speaks with somebody of a place in the common panel; false without a voice: then the place's card opens.
static func open(vp: ValleyPlaces, host: Node, person: String) -> bool:
	var c := candidate(vp, person)
	return not c.is_empty() and ValleyTalk.of(host).open_with(c)


## What the key says over them: by their work, and by name once they have met.
static func called(vp: ValleyPlaces, host: Node, person: String, title: String) -> String:
	var who := apart(person)
	if not _all(vp, host, who[0]).get(who[1], {}).has("met"):
		return title
	return String(candidate(vp, person).get("name", title))


## What is told of all of them there; reading writes nothing.
static func _all(vp: ValleyPlaces, host: Node, id: String) -> Dictionary:
	return (vp.store(host).places.get(id, {}) as Dictionary).get("voices", {})


# ------------------------------------------------------------------ the talk

static func _fill(host: Node, vp: ValleyPlaces, id: String, text: String) -> String:
	var s: Variant = host.get(&"session")
	var town := String(s.settlement_name(int(s.active_settlement_id))) if s != null else ""
	var e: Dictionary = vp.wp.places.get(String(vp.plan_row(id).get("poi", "")), {})
	return WildPlaces.fill(text, {"town": town, "place": String(e.get("title", ""))})


static func _pick(of: Variant, n: int) -> String:
	if of is Array:
		return String(of[posmod(n, (of as Array).size())]) if not (of as Array).is_empty() else ""
	return String(of)


## The end of the place's own moment, as Y's act keeps it for this slot ("did|<place>|moment_<end>-<tale>"); "" before it.
static func _moment(used: Dictionary, id: String) -> String:
	var pre := "did|%s|moment_" % id
	for k: Variant in used:
		if String(k).begins_with(pre):
			return String(k).trim_prefix(pre).get_slice("-", 0)
	return ""


static func _answer(a: Dictionary, vp: ValleyPlaces, host: Node, id: String, n: int) -> String:
	if a["says"] is Array:
		return _pick(a["says"], n)
	var by: Dictionary = a["says"]
	var end := _moment(vp.store(host).slot(vp._slot(host))["used"], id)
	if end != "" and (by.get("done", {}) as Dictionary).has(end):
		return _pick(by["done"][end], n)
	return _pick(by.get("before", by.values()[0]), n)


static func _menu(host: Node, vp: ValleyPlaces, id: String, slot: String) -> Array:
	var row := _row(vp, id, slot)
	var t := _told(vp, host, id, slot)
	var menu: Array = []
	if row.has("thing"):
		if not t.has("thing"):
			menu.append({"id": PRE + "thing", "label": String((row["thing"] as Dictionary).get("label", WORDS["ask"]))})
		elif not t.has("way"):
			menu.append({"id": PRE + "thing", "label": WORDS["again"]})
	for a: Dictionary in row.get("asks", []):
		menu.append({"id": PRE + "ask:" + String(a["id"]), "label": _fill(host, vp, id, String(a["label"]))})
	menu.append({"id": "farewell", "label": WORDS["bye"]})
	return menu


## Their own greeting and their own questions instead of the town's.
static func decorate(talk: ResidentTalk, resp: Dictionary, npc: int, opening: bool) -> Dictionary:
	var host := talk.host_node()
	var vp := places(host)
	var who := apart(talk._resident_key(npc))
	var row := _row(vp, who[0], who[1]) if vp != null else {}
	if row.is_empty() or bool(resp.get("closed", false)):
		return resp
	if opening:
		var t := _told(vp, host, who[0], who[1])
		var g: Dictionary = row["greet"]
		var h := vp.hour(host)
		var day := vp.today(host)
		var how := "after" if t.has("way") and g.has("after") else ("first" if not t.has("met") else ("night" if (h >= NIGHT[0] or h < NIGHT[1]) and g.has("night") else "again"))
		var lines: Array = [{"who": npc, "text": _fill(host, vp, who[0], _pick(g[how], day)), "kind": "place"}]
		if row.has("thing") and not t.has("thing"):
			lines.append({"who": npc, "text": _fill(host, vp, who[0], String(row["thing"]["hook"])), "kind": "place"})
		t["met"] = day
		resp["lines"] = lines
	resp["menu"] = _menu(host, vp, who[0], who[1])
	return resp


## A choice of theirs; the talk goes on.
static func choose(talk: ResidentTalk, choice: String) -> Dictionary:
	var host := talk.host_node()
	var vp := places(host)
	var npc := talk.talking
	var key := talk._resident_key(npc)
	var what := choice.trim_prefix(PRE)
	var says := ""
	if what.begins_with("town:"):
		return _town_way(talk, vp, host, npc, what.trim_prefix("town:"))
	if vp == null or not is_one(key):
		return {}
	var who := apart(key)
	var row := _row(vp, who[0], who[1])
	var t := _told(vp, host, who[0], who[1])
	if what == "thing":
		var th: Dictionary = row["thing"]
		says = String(th["ask"])
		if not t.has("thing"):
			t["thing"] = "asked" if th.has("step") else "step"
			_note(vp, host, who[0], th, String(th["objective"]))
	else:
		for a: Dictionary in row.get("asks", []):
			if String(a["id"]) == what.trim_prefix("ask:"):
				says = _answer(a, vp, host, who[0], vp.today(host))
	return _resp(talk, npc, says, _menu(host, vp, who[0], who[1]), _fill(host, vp, who[0], says))


static func _resp(talk: ResidentTalk, npc: int, says: String, menu: Array, filled: String) -> Dictionary:
	return {"npc": npc, "player": talk._player_person(), "speaker": String(talk.last_response.get("speaker", "")), "closed": false, "outcome": "",
		"lines": [{"who": npc, "text": filled, "kind": "place"}] if says != "" else [], "menu": menu}


## What he has to do now: on the screen, and in the journal.
static func _note(vp: ValleyPlaces, host: Node, id: String, th: Dictionary, objective: String) -> void:
	var title := _fill(host, vp, id, String(th["title"]))
	var body := _fill(host, vp, id, objective)
	vp._toast(host, WildPlaces.fill(WORDS["taken"], {"title": title, "objective": body}))
	var s: Variant = host.get(&"session")
	if s != null and s.surfaces != null:
		s.surfaces.submit(vp._slot(host), &"add_journal", {"kind": &"discovery", "title": title, "body": body})
		s.surfaces.flush()


# ------------------------------------------------------------------ at the things of the place, and in the town

## The steps and ways open at the hooks near `pos`: [{id, label, pos}], ids for ValleyPlaces' own interact targets.
static func things_near(vp: ValleyPlaces, host: Node, pos: Vector3, reach: float) -> Array:
	var out: Array = []
	if not is_instance_valid(vp.bodies):
		return out
	for id: String in vp.bodies.rows:
		var all: Dictionary = _all(vp, host, id)
		for slot: String in all:
			var th: Dictionary = _row(vp, id, slot).get("thing", {})
			for o: Dictionary in _open(th, all[slot]):
				if not String(o["at"]).begins_with("spot:"):
					continue
				for h: Dictionary in vp.bodies.hooks_of(id, String(o["at"]).trim_prefix("spot:")):
					if (h["pos"] as Vector3).distance_to(pos) <= reach:
						out.append({"id": "%s%s%s/%s" % [id, AT, slot, o["id"]], "label": _fill(host, vp, id, String(o["label"])), "pos": h["pos"]})
						break
	return out


## What can be done next in somebody's matter.
static func _open(th: Dictionary, t: Dictionary) -> Array:
	match String(t.get("thing", "")):
		"asked":
			return [(th["step"] as Dictionary).merged({"id": "step"})] if th.has("step") else []
		"step":
			return th.get("ways", []) if not t.has("way") else []
	return []


## The label of a target of things_near.
static func label_of(vp: ValleyPlaces, host: Node, target: String) -> String:
	var id := target.get_slice(AT, 0)
	var rest := target.get_slice(AT, 1).split("/")
	for o: Dictionary in _open(_row(vp, id, rest[0]).get("thing", {}), _told(vp, host, id, rest[0])):
		if String(o["id"]) == rest[1]:
			return _fill(host, vp, id, String(o["label"]))
	return ""


## Done at the thing: the place's card says how it went.
static func use(vp: ValleyPlaces, host: Node, target: String) -> void:
	var id := target.get_slice(AT, 0)
	var rest := target.get_slice(AT, 1).split("/")
	var said := _do(vp, host, id, rest[0], rest[1])
	vp.open_card(host, "place", id, {"title": _fill(host, vp, id, String(_row(vp, id, rest[0])["thing"]["title"])), "text": said})


static func _do(vp: ValleyPlaces, host: Node, id: String, slot: String, what: String) -> String:
	var th: Dictionary = _row(vp, id, slot).get("thing", {})
	var t := _told(vp, host, id, slot)
	for o: Dictionary in _open(th, t):
		if String(o["id"]) != what:
			continue
		if what == "step":
			t["thing"] = "step"
			_note(vp, host, id, th, String(o["objective"]))
			return _fill(host, vp, id, String(o["says"]))
		var cost := int(o.get("cost", 0))
		if cost > 0 and vp._money(host) < cost:
			return WildPlaces.fill(WORDS["short"], {"cost": str(cost)})
		vp._pay(host, int(o.get("pay", 0)) - cost)
		t["way"] = what
		t["day"] = vp.today(host)
		_note(vp, host, id, th, String(o["did"]))
		return _fill(host, vp, id, String(o["says"]))
	return ""


## What stays to be seen of it, and later what came of it: a line each on the place's card.
static func card_lines(vp: ValleyPlaces, host: Node, id: String) -> String:
	var out: Array[String] = []
	var all: Dictionary = _all(vp, host, id)
	for slot: String in all:
		for w: Dictionary in (_row(vp, id, slot).get("thing", {}) as Dictionary).get("ways", []):
			if String(all[slot].get("way", "")) != String(w["id"]):
				continue
			out.append(_fill(host, vp, id, String(w.get("stays", ""))))
			var later: Dictionary = w.get("after", {})
			if vp.today(host) - int(all[slot]["day"]) >= int(later.get("days", 0)):
				out.append(_fill(host, vp, id, String(later.get("text", ""))))
	var folk: Dictionary = (vp.store(host).places.get(id, {}) as Dictionary).get("folk", {})
	for slot: String in folk:
		if (folk[slot] as Dictionary).has("gone"):
			out.append(_fill(host, vp, id, String(_row(vp, id, slot).get("gone", ""))))
	return "\n".join(out.filter(func(s: String) -> bool: return s != ""))


## A way that goes through the town is a row of whoever one speaks to there.
static func town_rows(talk: ResidentTalk, out: Dictionary, npc: int) -> Dictionary:
	var host := talk.host_node()
	var vp := places(host)
	if vp == null or bool(out.get("closed", false)) or is_one(talk._resident_key(npc)):
		return out
	var rows: Array = []
	for id: String in vp.store(host).places:
		var all: Dictionary = _all(vp, host, id)
		for slot: String in all:
			for o: Dictionary in _open(_row(vp, id, slot).get("thing", {}), all[slot]):
				if String(o["at"]) == "town":
					rows.append({"id": "%stown:%s/%s/%s" % [PRE, id, slot, o["id"]], "label": _fill(host, vp, id, String(o["label"]))})
	if rows.is_empty():
		return out
	var menu: Array = (out.get("menu", []) as Array).duplicate()
	for i in mini(rows.size(), 2):
		menu.insert(0, rows[i])
	out["menu"] = menu
	return out


static func _town_way(talk: ResidentTalk, vp: ValleyPlaces, host: Node, npc: int, what: String) -> Dictionary:
	var way := what.get_slice("/", what.get_slice_count("/") - 1)
	var who := apart(what.trim_suffix("/" + way))
	var said := _do(vp, host, who[0], who[1], way)
	var menu: Array = (talk.last_response.get("menu", []) as Array).filter(func(m: Dictionary) -> bool: return String(m["id"]) != PRE + "town:" + what)
	return _resp(talk, npc, said, menu, said)


# ------------------------------------------------------------------ the body while one speaks (ValleyTalk's portrait and hold)

static func _bodies(host: Node) -> PoiBodyStand:
	var vp := places(host)
	return vp.bodies if vp != null and is_instance_valid(vp.bodies) else null


static func rig(host: Node, key: String) -> VoxelRig:
	var b := _bodies(host)
	return b.folk_rig(key.trim_prefix(KEY)) if b != null else null


static func hold(host: Node, key: String, to: Node3D) -> bool:
	var b := _bodies(host)
	return b != null and to != null and b.hold_folk(key.trim_prefix(KEY), to.global_position)


static func let_go(host: Node, key: String) -> void:
	var b := _bodies(host)
	if b != null:
		b.let_folk(key.trim_prefix(KEY))


static func looks(host: Node, key: String, yaw: float) -> void:
	var b := _bodies(host)
	if b != null:
		b.folk_looks(key.trim_prefix(KEY), yaw)


## Which way he stands or will stand: to the player on his feet, as he sits when he sits.
static func stands_to(host: Node, key: String, to: Vector3) -> float:
	var b := _bodies(host)
	return b.folk_faces(key.trim_prefix(KEY), to) if b != null else 0.0

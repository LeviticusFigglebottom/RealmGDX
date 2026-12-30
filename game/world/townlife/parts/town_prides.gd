class_name TownPrides
extends RefCounted
## Cloud CT part "pride" (docs/cloud/ct/PRIDES.md): what a country town is proud of stands on its square. Walked up to it opens a page:
## what it is, what he did there before, who looks after it and when, where it came from (that place can be marked on his map), and the
## things to do, which are the same acts as "Only here" at the card of the house that looks after it (TownLife.do_act: one purse, once a
## day). Belorgard's shop tells of the neighbours' prides and marks the way.
## The rows are TownPride's. Kept per slot in TownLifeLog.part "pride": {town sid: pride id}.

const PART := "pride"
const NODE := "TownPrides"
const POLL_S := 1.0
const ChartSource := preload("res://ui/map/chart_source.gd")

var _spots: Dictionary = {}            # sid -> {pos: Vector2, yaw}, for the design `_of`
var _of := 0
var _t := 0.0
var _bodies: StandIns = null
var _drawn := ""
var last_sound: Dictionary = {}        # the receipt of the last sound made (tests)


# ------------------------------------------------------------------ which town has which

## What this journey's towns were given before, over all its players: the first who has a word on a town has it.
static func kept(session: Object) -> Dictionary:
	var log := TownLifeLog.of(session)
	var out: Dictionary = {}
	for s: int in (log._slots.keys() if log != null else []):
		out.merge(((log.slot(s)["parts"] as Dictionary).get(PART, {}) as Dictionary))
	return out


static func _keep(tl: TownLife, lv: Node) -> void:
	var rec := TownLifeLog.of(lv.get(&"session")).part(TownLife._slot(lv), PART)
	for e: Dictionary in tl.towns(lv):
		var id := String(((e["town"] as Dictionary).get("identity", {}) as Dictionary).get("pride", ""))
		if id != "" and not rec.has(e["town"]["sid"]):
			rec[String(e["town"]["sid"])] = id


# ------------------------------------------------------------------ where it stands

func spot_of(lv: Node, town: Dictionary) -> Dictionary:
	var d := SettlementServices.design_of(lv)
	if d == null:
		return {}
	if _of != d.get_instance_id():
		_of = d.get_instance_id()
		_spots.clear()
	var sid := String(town.get("sid", ""))
	if not _spots.has(sid):
		_spots[sid] = {}
		var r := TownPride.of_town(town)
		for rec: Dictionary in d.settlement_recs:
			if "s%d" % int(rec.get("settlement_id", 0)) == sid and not r.is_empty():
				_spots[sid] = TownPride.spot(rec, float(r["thing"]["half"]), TownPride.solids_of(d, rec), float(r["thing"].get("deep", 0.0)))
	return _spots[sid]


## The country town nearest to `at` whose middle is within `within` metres, {} for none.
static func _town_near(tl: TownLife, lv: Node, at: Vector2, within: float) -> Dictionary:
	var out: Dictionary = {}
	var best2 := within * within
	var ax := at.x
	var az := at.y
	for e: Dictionary in tl.towns(lv):
		var t: Dictionary = e["town"]
		var c: Variant = t.get("centre", null)
		if c is Vector2:
			var cv := c as Vector2
			var dx := cv.x - ax
			var dz := cv.y - az
			var d2 := dx * dx + dz * dz
			if d2 < best2 and (t.get("identity", {}) as Dictionary).has("pride"):
				best2 = d2
				out = t
	return out


func tick(tl: Object, lv: Node, dt: float) -> void:
	_t -= dt
	var body: Variant = lv.get(&"player_actor")
	if _t > 0.0 or not (body is Node3D) or not is_instance_valid(body) or not (body as Node3D).is_inside_tree():
		return
	_t = POLL_S
	if SettlementServices.design_of(lv) == null or bool(lv.get(&"_in_dungeon")):
		return
	_keep(tl as TownLife, lv)
	if StandIns.shown():
		_draw(tl as TownLife, lv, Vector2((body as Node3D).global_position.x, (body as Node3D).global_position.z))


func _draw(tl: TownLife, lv: Node, at: Vector2) -> void:
	var t := _town_near(tl, lv, at, TownPride.rule("draw_m"))
	var w: Object = lv.get(&"world")
	var key := "" if t.is_empty() else "%s|%s|%d" % [t["sid"], t["identity"]["pride"], w.get_instance_id()]
	if key == _drawn and (key == "" or is_instance_valid(_bodies)):
		return
	_drawn = key
	if _bodies != null and is_instance_valid(_bodies):
		_bodies.queue_free()
	_bodies = null
	var s := spot_of(lv, t) if key != "" else {}
	if s.is_empty():
		return
	_bodies = StandIns.make(lv, NODE)
	var thing: Dictionary = TownPride.of_town(t)["thing"]
	var p := StandIns.low_ground(w, Vector3(s["pos"].x, 0.0, s["pos"].y), minf(float(thing["half"]), 1.5))
	_bodies.prop(String(thing["model"]), p, float(s["yaw"]), true)
	var b: Dictionary = thing.get("beast", {})
	if not b.is_empty():
		var m := AiVoxelModels.marker(String(thing["model"]), "beast")
		_bodies.beast(String(b["species"]), p + Basis(Vector3.UP, float(s["yaw"])) * m, float(s["yaw"]), String(b["clip"]))


# ------------------------------------------------------------------ the interact key

func part_candidates(tl: Object, lv: Node, pos: Vector3) -> Array:
	var at := Vector2(pos.x, pos.z)
	var t := _town_near(tl as TownLife, lv, at, 60.0)
	var s := spot_of(lv, t) if not t.is_empty() else {}
	if s.is_empty():
		return []
	var reach := TownPride.rule("reach_m") + float(TownPride.of_town(t)["thing"]["half"]) * 0.6
	return [{"id": t["sid"], "pos": Vector3(s["pos"].x, pos.y, s["pos"].y), "reach": reach, "bias_deg": 0.0}] if at.distance_to(s["pos"]) <= reach else []


func part_prompt(tl: Object, lv: Node, id: String) -> String:
	return String((TownPride.of_town((tl as TownLife).town_of(lv, id)).get("thing", {}) as Dictionary).get("prompt", ""))


func part_open(tl: Object, lv: Node, id: String) -> void:
	_page(tl as TownLife, lv, id, "")


## Everything the words of the town `t` may ask for.
static func _args(tl: TownLife, lv: Node, t: Dictionary) -> Dictionary:
	var idn: Dictionary = t["identity"]
	var h := tl.business(lv, String(idn["host"]))
	var out := {"town": t["name"], "neighbour": idn.get("neighbour", ""), "house": h.get("name", ""), "keeper": h.get("keeper", ""), "hours": TownBoard.hours_words(TownBoard._hours(tl, lv, h))}
	var w := wild_of(lv, t)
	if not w.is_empty():
		out.merge({"wild": w["title"], "dir": w["dir"]})
	return out


## The place of the country the pride is tied to: the nearest of the row's kinds, {id, title, pos, dir} or {}.
static func wild_of(lv: Node, t: Dictionary) -> Dictionary:
	var vp := ValleyLife.of(lv).provider("places") as ValleyPlaces if lv is LivingValley else null
	var want: Dictionary = TownPride.of_town(t).get("wild", {})
	if vp == null or want.is_empty():
		return {}
	vp.ensure_plan(lv)
	var best: Dictionary = {}
	var least := TownPride.rule("wild_m")
	var c: Vector2 = t["centre"]
	for p: Dictionary in vp.country_list:
		var at := Vector2(p["pos"].x, p["pos"].z)
		if (want["poi"] as Array).has(String(p["poi"])) and at.distance_to(c) < least:
			least = at.distance_to(c)
			best = p
	return {} if best.is_empty() else {"id": String(best["id"]), "title": vp.titled([best])[0]["title"], "pos": best["pos"], "dir": SettlementVoice._dir(Vector2(best["pos"].x, best["pos"].z) - c)}


## What is to be seen of a town's pride at the place `id` of the country (ValleyPlaces' card), "" where none came from there.
static func told_at(lv: Node, id: String) -> String:
	var tl := ValleyLife.of(lv).provider("townlife") as TownLife if lv is LivingValley else null
	for e: Dictionary in (tl.towns(lv) if tl != null else []):
		if String(wild_of(lv, e["town"]).get("id", "")) == id:
			return TownModel.fill(String((TownPride.of_town(e["town"])["wild"] as Dictionary)["there"]), {"town": e["town"]["name"]})
	return ""


## What he did there last, by the business's own record: an act's id, "" for nothing.
static func done_there(tl: TownLife, lv: Node, h: Dictionary, r: Dictionary) -> String:
	var done: Dictionary = tl.state_of(lv, h).get("done", {})
	var out := ""
	for a: Dictionary in (r["acts"] as Array):
		if done.has(a["id"]) and (out == "" or int(done[a["id"]]) > int(done[out])):
			out = a["id"]
	return out


func _page(tl: TownLife, lv: Node, sid: String, said: String) -> void:
	var t := tl.town_of(lv, sid)
	var r := TownPride.of_town(t)
	var h := tl.business(lv, String((t.get("identity", {}) as Dictionary).get("host", "")))
	if r.is_empty() or h.is_empty():
		tl.put_down()
		return
	var args := _args(tl, lv, t)
	var body: Array = []
	if said != "":
		body.append(said)
	else:
		body.append(TownModel.fill(String(r["thing"]["body"]), args))
		var was := done_there(tl, lv, h, r)
		if was != "":
			body.append(TownModel.fill(String((r["after"] as Dictionary).get(was, "")), args))
		elif args.has("wild"):
			body.append(TownModel.fill(String(r["wild"]["t"]), args))
		var m := _matter(lv, sid)
		if m != "":
			body.append(m)
	var open := tl.is_open_now(lv, h)
	body.append(TownPride.word("about" if open else "shut", args))
	var choices: Array = []
	var st := tl.state_of(lv, h)
	if not tl.banned(st):
		for e: Dictionary in TownModel.acts_for(h, tl.act_ctx(lv, h, st)):
			var a: Dictionary = e["act"]
			if (r["acts"] as Array).any(func(x: Dictionary) -> bool: return x["id"] == a["id"]):
				choices.append({"id": "%s:act:%s" % [PART, a["id"]], "text": TownModel.priced(String(a["label"]), int(a.get("cost", 0))), "enabled": bool(e["enabled"]), "hint": TownLife._act_hint(a, String(e["why"]), "")})
	if args.has("wild"):
		choices.append({"id": PART + ":wild", "text": TownPride.word("mark", args), "enabled": true, "hint": ""})
	choices.append({"id": "leave", "text": TownPride.word("leave"), "enabled": true, "hint": ""})
	tl.open_part_page(lv, {"bid": PART + ":" + sid, "sid": sid, "kind": "", "name": "", "keeper": ""}, PART,
		{"title": r["thing"]["title"], "subtitle": t["name"], "body": "\n\n".join(PackedStringArray(body)), "facts": [], "choices": choices, "show_hints": true})


## One line while the village has a matter of its own (cloud MQ's hamlets), so that the square knows of it too.
static func _matter(lv: Node, sid: String) -> String:
	var b := ValleyHamlets.book(lv)
	for run: Dictionary in (b.runs(TownLife._slot(lv)).values() if b != null else []):
		if "s" + String(run["sid"]) == sid and HamletBook.open(run):
			return String((TownPride.doc().get("matters", {}) as Dictionary).get(String(run["matter"]), ""))
	return ""


# ------------------------------------------------------------------ the answers

func choose(tl: Object, lv: Node, biz: Dictionary, id: String) -> Dictionary:
	var t := tl as TownLife
	var sid := String(biz["sid"])
	var a := id.split(":")
	match a[1]:
		"act":
			var town := t.town_of(lv, sid)
			var out := t.do_act(lv, t.business(lv, String((town["identity"] as Dictionary)["host"])), a[2])
			if bool(out["ok"]):
				_sound(lv, town)
			_page(t, lv, sid, String(out["text"]))
			return out
		"wild":
			var tw := t.town_of(lv, sid)
			var w := wild_of(lv, tw)
			if w.is_empty():
				return {"ok": false, "text": ""}
			ChartSource.set_pin(lv, TownLife._slot(lv), Vector2(w["pos"].x, w["pos"].z), String(w["title"]))
			var said := TownPride.word("marked", {"wild": w["title"], "dir": w["dir"]})
			_page(t, lv, sid, said)
			return {"ok": true, "text": said}
		"home":
			return {"ok": true, "text": _home(t, lv, biz, "")}
		"town":
			var to := t.town_of(lv, a[2])
			ChartSource.set_pin(lv, TownLife._slot(lv), to["centre"], String(to["name"]))
			var told := TownPride.word("town_marked", {"near": to["name"]})
			_home(t, lv, biz, told)
			return {"ok": true, "text": told}
	return {"ok": true, "text": ""}


## What is struck, poured or hummed there is heard.
func _sound(lv: Node, town: Dictionary) -> void:
	var s: Array = TownPride.of_town(town).get("sound", [])
	var au: Variant = lv.get(&"audio_bridge")
	if s.is_empty() or not (au is WorldAudioBridge) or not is_instance_valid(au):
		return
	var at: Vector2 = spot_of(lv, town)["pos"]
	last_sound = (au as WorldAudioBridge).play_deed(StringName(String(s[0])), Vector3(at.x, float((lv.get(&"world") as Object).call(&"ground_y_at", at.x, at.y)) + 1.0, at.y),
		TownLife._slot(lv), float(s[3]), float(s[1]), float(s[2]), 0.0)


# ------------------------------------------------------------------ at home

## Belorgard's shopkeeper is asked what the places round about are like.
func extra_choices(tl: Object, lv: Node, biz: Dictionary, _st: Dictionary) -> Array:
	if String(biz.get("sid", "")) != TownLife.VALLEY_SID or String(biz.get("kind", "")) != "general_shop" or _round(tl as TownLife, lv).is_empty():
		return []
	return [{"id": PART + ":home", "text": TownPride.word("ask_home"), "enabled": true, "hint": TownPride.word("ask_home_hint", {"town": biz.get("town", "")})}]


## The nearest country towns with a pride, seen from home: [town].
static func _round(tl: TownLife, lv: Node) -> Array:
	var out: Array = tl.towns(lv).map(func(e: Dictionary) -> Dictionary: return e["town"]) \
		.filter(func(t: Dictionary) -> bool: return String((t.get("identity", {}) as Dictionary).get("pride", "")) != "")
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["centre"] as Vector2).length_squared() < (b["centre"] as Vector2).length_squared())
	return out.slice(0, int(TownPride.rule("told_in_home")))


func _home(tl: TownLife, lv: Node, biz: Dictionary, said: String) -> String:
	var body: Array = [said] if said != "" else []
	var choices: Array = []
	for t: Dictionary in _round(tl, lv):
		var r := TownPride.of_town(t)
		body.append(TownPride.word("home_row", {"near": t["name"], "dir": SettlementVoice._dir(t["centre"]), "known": r["known"]}) + " " + TownPride.near_line(t, {"entity": 0}))
		choices.append({"id": "%s:town:%s" % [PART, t["sid"]], "text": TownPride.word("mark_town", {"near": t["name"]}), "enabled": true, "hint": ""})
	choices.append({"id": "back", "text": TownCatalog.word("back"), "enabled": true, "hint": ""})
	var text := "\n\n".join(PackedStringArray(body))
	tl.show_page(lv, PART, {"title": TownPride.word("home_title"), "subtitle": String(biz.get("keeper", "")), "body": text, "facts": [], "choices": choices, "show_hints": true})
	return text

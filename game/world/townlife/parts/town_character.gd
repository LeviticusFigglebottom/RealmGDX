class_name TownCharacter
extends RefCounted
## Cloud CT part "character" (docs/cloud/ct/UNLIKE.md): what makes each country place unlike the last one of its size (PlaceCharacter),
## in the game. Read on the board and heard from a keeper who is asked about the place, one sentence each (line_of; TownBoard, TownAbout),
## and its custom kept: at its hour some of its people come together at the thing the table names (SettlementCrowd.keep_customs, behind
## every other call on them), and who walks up to them takes part with the key, once a day.
## Kept per slot in TownLifeLog.part "character": towns {sid: {custom, who, sight}}, did {sid: the day he last took part}.

const PART := "character"
const POLL_S := 1.0

static var planted := ""              # tests: "empty", nobody comes together, as it was

var _all: Dictionary = {}             # sid -> PlaceCharacter's six things
var _places: Dictionary = {}          # sid -> what they were made of
var _key: Array = []
var _t := 0.0


# ------------------------------------------------------------------ which place has what

## What this journey's places had before, over all its players: the first who has a word on a place has it.
static func kept(session: Object) -> Dictionary:
	var log := TownLifeLog.of(session)
	var out: Dictionary = {}
	for s: int in (log._slots.keys() if log != null else []):
		out.merge(((log.slot(s)["parts"] as Dictionary).get(PART, {}) as Dictionary).get("towns", {}) as Dictionary)
	return out


## {sid: the six things} for the country's places, made when the towns were planned anew.
func all(tl: TownLife, lv: Node) -> Dictionary:
	var d := SettlementServices.design_of(lv)
	if d == null:
		return {}
	var towns := tl.towns(lv)
	var crowd := SettlementTalk.crowd_of(lv)
	var vp := ValleyLife.of(lv).provider("places") as ValleyPlaces if lv is LivingValley else null
	if vp != null:
		vp.ensure_plan(lv)
	var key := [d.get_instance_id(), tl.region_plans, crowd.get_instance_id() if crowd != null else 0, vp.country_list.size() if vp != null else 0, TownLifeLog.of(lv.get(&"session")).get_instance_id()]
	if key == _key:
		return _all
	_key = key
	_places = {}
	var casts := {}
	for tw: SettlementCrowd.Town in (crowd.towns if crowd != null else []):
		casts[String(tw.rec["id"])] = tw.cast
	var recs := {}
	for r: Dictionary in d.settlement_recs:
		recs[String(r["id"])] = r
	var by := {}
	for e: Dictionary in towns:
		if bool((e["town"] as Dictionary).get("own_people", false)):
			by[String(e["town"]["sid"])] = e
	var list: Array = []
	for id: String in recs:
		var sid := "s%d" % int(recs[id].get("settlement_id", 0))
		if by.has(sid) and not _places.has(sid) and String(recs[id].get("of", "")) == "":
			_places[sid] = {"sid": sid, "rec": recs[id], "town": by[sid]["town"], "businesses": by[sid]["businesses"], "cast": casts[id] if casts.has(id) else SettlementPeople.cast(recs[id], d.seed_val)}
			list.append(_places[sid])
	var wild: Array = []
	var rows: Array = vp.country_list if vp != null else []
	var titled: Array = vp.titled(rows) if vp != null else []
	for i in rows.size():
		wild.append({"id": String(rows[i]["id"]), "poi": String(rows[i]["poi"]), "title": String(titled[i]["title"]), "pos": Vector2(rows[i]["pos"].x, rows[i]["pos"].z)})
	_all = PlaceCharacter.compose(list, wild, TownLife._seed(lv.get(&"session")), d.seed_val, kept(lv.get(&"session")))
	_keep(lv)
	return _all


func _keep(lv: Node) -> void:
	var towns: Dictionary = TownLifeLog.of(lv.get(&"session")).part(TownLife._slot(lv), PART).get_or_add("towns", {})
	for sid: String in _all:
		var had: Dictionary = towns.get_or_add(sid, {})
		for k: String in ["custom", "who", "sight"]:
			if String(_all[sid][k]) != "":
				had[k] = String(_all[sid][k])


static func of(tl: TownLife) -> TownCharacter:
	return tl.handlers.get(PART, null) as TownCharacter


## The one sentence of the place, "" for a town that is not the country's.
static func line_of(tl: TownLife, lv: Node, sid: String) -> String:
	var me := of(tl)
	var got: Dictionary = me.all(tl, lv).get(sid, {}) if me != null else {}
	return PlaceCharacter.line(got, tl.town_of(lv, sid)) if not got.is_empty() else ""


# ------------------------------------------------------------------ the custom, kept

func tick(tl: Object, lv: Node, dt: float) -> void:
	_t -= dt
	if _t > 0.0 or bool(lv.get(&"_in_dungeon")):
		return
	_t = POLL_S
	var crowd := SettlementTalk.crowd_of(lv)
	if crowd == null or SettlementServices.design_of(lv) == null:
		return
	var got := all(tl as TownLife, lv)
	for sid: String in got:
		var row := PlaceCharacter.custom_row(String(got[sid]["custom"]))
		var kept_by := {} if row.is_empty() or planted == "empty" or not _held(tl as TownLife, lv, sid, row) else PlaceCharacter.hours_of(row, _places[sid], TownLife._seed(lv.get(&"session")))
		crowd.keep_customs(int(sid.trim_prefix("s")), TownHearing.hours(tl as TownLife, lv, sid, kept_by))


static func _held(tl: TownLife, lv: Node, sid: String, row: Dictionary) -> bool:
	var now := tl.crises_at(lv, sid)
	return not (row["off"] as Array).any(func(c: Variant) -> bool: return now.has(String(c)))


## How many of them stand there now.
func gathered(lv: Node, sid: String) -> int:
	var crowd := SettlementTalk.crowd_of(lv)
	var n := 0
	for tw: SettlementCrowd.Town in (crowd.towns if crowd != null else []):
		if "s%d" % int(tw.rec.get("settlement_id", 0)) != sid or not tw.live:
			continue
		for key: String in tw.customs:
			var a: SettlementCrowd.Agent = tw.by_key.get(key, null)
			n += int(a != null and a.phase == SettlementCrowd.PH_AT and a.place_kind == String(tw.customs[key][0][2]))
	return n


# ------------------------------------------------------------------ the interact key

func part_candidates(tl: Object, lv: Node, pos: Vector3) -> Array:
	var h := int(TownLife.hour_of(lv))
	var at := Vector2(pos.x, pos.z)
	for sid: String in all(tl as TownLife, lv):
		var row := PlaceCharacter.custom_row(String(_all[sid]["custom"]))
		if row.is_empty() or h < int(row["hour"]) or h >= int(row["hour"]) + int(PlaceCharacter.rule("hours")):
			continue
		var c := PlaceCharacter.spot(row, _places[sid]["rec"])
		if at.distance_to(c) <= PlaceCharacter.rule("reach_m") and gathered(lv, sid) >= int(PlaceCharacter.rule("least")):
			return [{"id": sid, "pos": Vector3(c.x, pos.y, c.y), "reach": PlaceCharacter.rule("reach_m"), "bias_deg": 0.0 if _done(lv, sid) else PlaceCharacter.rule("bias_deg")}]      # afterwards what else stands there goes first again
	return []


static func _done(lv: Node, sid: String) -> bool:
	return int((TownLifeLog.of(lv.get(&"session")).part(TownLife._slot(lv), PART).get("did", {}) as Dictionary).get(sid, -1)) == TownLife.today(lv)


func part_prompt(tl: Object, lv: Node, id: String) -> String:
	return String(PlaceCharacter.custom_row(String((all(tl as TownLife, lv).get(id, {}) as Dictionary).get("custom", ""))).get("prompt", ""))


func part_open(tl: Object, lv: Node, id: String) -> void:
	_page(tl as TownLife, lv, id, "")


func _page(tl: TownLife, lv: Node, sid: String, said: String) -> void:
	var row := PlaceCharacter.custom_row(String((all(tl, lv).get(sid, {}) as Dictionary).get("custom", "")))
	if row.is_empty():
		tl.put_down()
		return
	var act: Dictionary = row["act"]
	var done := _done(lv, sid)
	var body: Array = [said if said != "" else String(row["after"] if done else row["body"])]
	var choices: Array = []
	if done:
		body.append(PlaceCharacter.word("gathered", {"hour": "%02d:00" % int(row["hour"])}))
	else:
		var short := int(act.get("cost", 0)) > TownLife.money_of(lv.get(&"session"), TownLife._slot(lv))
		choices.append({"id": PART + ":join", "text": TownModel.priced(String(act["label"]), int(act.get("cost", 0))), "enabled": not short, "hint": PlaceCharacter.word("short") if short else String(act["hint"])})
	choices.append({"id": "leave", "text": PlaceCharacter.word("leave"), "enabled": true, "hint": ""})
	tl.open_part_page(lv, {"bid": PART + ":" + sid, "sid": sid, "kind": "", "name": "", "keeper": ""}, PART,
		{"title": row["title"], "subtitle": tl.town_of(lv, sid)["name"], "body": "\n\n".join(PackedStringArray(body)), "facts": [], "choices": choices, "show_hints": true})


func choose(tl: Object, lv: Node, biz: Dictionary, _id: String) -> Dictionary:
	var t := tl as TownLife
	var sid := String(biz["sid"])
	var row := PlaceCharacter.custom_row(String((all(t, lv).get(sid, {}) as Dictionary).get("custom", "")))
	if row.is_empty() or _done(lv, sid) or int((row["act"] as Dictionary).get("cost", 0)) > TownLife.money_of(lv.get(&"session"), TownLife._slot(lv)):
		return {"ok": false, "text": ""}
	var act: Dictionary = (row["act"] as Dictionary).merged({"id": "custom_" + String(row["id"])})
	(TownLifeLog.of(lv.get(&"session")).part(TownLife._slot(lv), PART).get_or_add("did", {}) as Dictionary)[sid] = TownLife.today(lv)
	# Whoever looks after the place's pride hears of it: the friendship it makes is with that house.
	var host := t.business(lv, String((t.town_of(lv, sid)["identity"] as Dictionary).get("host", "")))
	if host.is_empty():
		host = (_places[sid]["businesses"] as Array)[0]
	var st := t.state_of(lv, host)
	var res := TownModel.resolve(host, act, {"seed": TownLife._seed(lv.get(&"session")), "slot": TownLife._slot(lv), "serial": TownLife.today(lv)})
	t._pass_time(lv, int(act["minutes"]))
	t.apply_effects(lv, host, st, res["effects"])
	TownLifeLog.of(lv.get(&"session")).set_biz(TownLife._slot(lv), String(host["bid"]), st)
	_page(t, lv, sid, String(res["text"]))
	return {"ok": true, "text": String(res["text"])}

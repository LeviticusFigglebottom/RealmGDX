class_name TownWorks
extends RefCounted
## Cloud PR (the lead, 30 December; SIM_CONTRACT 20.26): the crown's works in a town, as one meets them. What a crown does not need goes out
## as wages, and while a player is in the world the Chronicle names what they are paid for (EK_TOWN_WORKS: roofs, granary, well, road, bridge).
## Here the board of a country town says so, and any keeper asked about the town; in the player's own town TownYear has it in a greeting.
## Words: data/themes/<theme>/towns/year.json `board_*`, `hand`.
##
## They are seen, too: in a country town three to five without a trade of their own stand at the place of the work in its hours (WorksCrew,
## SettlementCrowd.set_to_work), by a heap of what they work with. At the heap, while somebody is at it, the interact key offers an hour's
## work: the hour passes, he has the coin of an hour like the others, at most `hand.most` times a day, and who stood there minds it (TownMemory).
## The events come back with the Chronicle, so the crew is asked for anew after a load; kept is only how often he worked today: TownLifeLog
## part "works" {day, n}.
## The player's own town has no crew: its people are a cast of some twenty by name, each with a trade, a shop or an errand to be found at
## (ValleyResidents, belorgard_residents.json), and nobody among them is free to be sent.

const PART := "works"
const NODE := "TownWorksHeap"
const LOOK_S := 1.0
const LOOK_BACK := 3000            # events, as TownYear
const DRAW_M := 140.0

var _wait := 0.0
var _read := {}                    # {of, hour, count, rows}: the works among the Chronicle's last events, read once an hour
var _heap: StandIns = null
var _drawn := ""


## The works of the town `sid` (a Chronicle settlement) on `today`: TownYear.work_of's rows, the running one first; [] when there is none.
static func now(ch: Object, sid: int, today: int) -> Array:
	var out: Array = TownYear.rows(ch, sid, today).filter(func(r: Dictionary) -> bool: return r.has("work") and today <= int(r["last"]))
	out.reverse()                     # the newest first
	return out


## What the board says of it, "" when there is nothing.
static func notice(ch: Object, sid: int, today: int) -> String:
	var l := now(ch, sid, today)
	if l.is_empty():
		return ""
	var left := int(l[0]["last"]) - today + 1
	return String(TownYear.doc().get("board_" + String(l[0]["work"]), "")).format({"who": l[0]["who"], "days": TownYear.age_words(left) if left > 1 else "", "until": TownYear.until_words(left)})


func about_more(_tl: Object, lv: Node, sid: String) -> Array:
	var s: Object = lv.get(&"session")
	var ch: Variant = s.get(&"chronicle") if s != null else null
	if not (ch is Object):
		return []
	var home := sid == TownLife.VALLEY_SID
	var n := notice(ch, int(s.get(&"active_settlement_id")) if home else int(sid.trim_prefix("s")), TownLife.today(lv))
	return [n] if n != "" else []


# ------------------------------------------------------------------ those who are at it

func tick(_tl: Object, lv: Node, dt: float) -> void:
	_wait -= dt
	if _wait > 0.0 or lv == null:
		return
	_wait = LOOK_S
	look(lv)


## Each country town whose day is known is told who is at the crown's works there, or that nobody is any more.
## Not before it is known who sells and who fetches the water there (Town.ctx): after a load a matter's call lays a day without it, and the
## crew drawn then was another than before the save.
func look(lv: Node) -> void:
	var sc := SettlementTalk.crowd_of(lv)
	var s: Variant = lv.get(&"session")
	var ch: Variant = (s as Object).get(&"chronicle") if s is Object else null
	if sc == null or not (ch is Object) or WorksCrew.rules().is_empty():
		return
	var today := TownLife.today(lv)
	var rows := _works(ch)
	for tw: SettlementCrowd.Town in sc.towns:
		if String(tw.working.get("work", "")) == RiotCrew.RISEN:      # nobody mends anything while they stand before the granary
			continue
		if tw.day.is_empty() or tw.ctx.is_empty() or not (CityDay.has_day(tw.rec) or VillageDay.has_day(tw.rec)):
			continue
		var w := running(rows, int(tw.rec.get("settlement_id", 0)), today)
		if String(w.get("id", "")) == String(tw.working.get("id", "")):
			continue
		var d := SettlementServices.design_of(lv)
		sc.set_to_work(tw.idx, WorksCrew.of(tw.rec, tw.cast, tw.ctx, w, d.bridges if d != null else [], sc.seed_val) if not w.is_empty() else {})
	if StandIns.shown():
		_draw(lv, sc)


## The newest of the works `evs` (events) that still lasts in the town `sid` on `today`, as TownYear.work_of has it; {} for none.
static func running(evs: Array, sid: int, today: int) -> Dictionary:
	for i in range(evs.size() - 1, -1, -1):
		var w := TownYear.work_of(evs[i], sid, today) if sid != 0 else {}
		if not w.is_empty() and today <= int(w["last"]):
			return w
	return {}


func _works(ch: Object) -> Array:
	if not ch.has_method(&"events_since"):
		return []
	var n := int(ch.call(&"event_count"))
	var hour := int(ch.call(&"get_tick")) / 60
	if int(_read.get("of", 0)) != ch.get_instance_id() or int(_read["hour"]) != hour or n < int(_read["count"]):
		var rows: Array = (ch.call(&"events_since", maxi(0, n - LOOK_BACK), 0.03, false) as Array).filter(func(e: Dictionary) -> bool: return int(e["kind"]) == TownYear.WORKS)
		_read = {"of": ch.get_instance_id(), "hour": hour, "count": n, "rows": rows}
	return _read["rows"]


## Who of `tw` is at it now: they stand there, they are not on their way.
static func at_it(tw: SettlementCrowd.Town) -> Array:
	return tw.agents.filter(func(a: SettlementCrowd.Agent) -> bool: return a.place_kind == WorksCrew.KIND and a.phase == SettlementCrowd.PH_AT) if tw.live and not tw.working.is_empty() else []


## The heap of the nearest of them, for as long as the work lasts.
func _draw(lv: Node, sc: SettlementCrowd) -> void:
	var body: Variant = lv.get(&"player_actor")
	if not (body is Node3D) or not is_instance_valid(body) or not (body as Node3D).is_inside_tree():
		return
	var at := Vector2((body as Node3D).global_position.x, (body as Node3D).global_position.z)
	var best: SettlementCrowd.Town = null
	for tw: SettlementCrowd.Town in sc.towns:
		if tw.working.has("at") and String(tw.working["work"]) != RiotCrew.RISEN and at.distance_to(tw.working["at"]) < (at.distance_to(best.working["at"]) if best != null else DRAW_M):
			best = tw
	var w: Object = lv.get(&"world")
	var key := "%s|%d" % [best.working["id"], w.get_instance_id()] if best != null else ""
	if key == _drawn and (key == "" or is_instance_valid(_heap)):
		return
	_drawn = key
	if _heap != null and is_instance_valid(_heap):
		_heap.queue_free()
	_heap = null
	if best == null:
		return
	_heap = StandIns.make(lv, NODE)
	var p: Vector2 = best.working["at"]
	var f: Vector2 = best.working["face"]
	var h: Array = (WorksCrew.rules()["heap"] as Dictionary)[String(best.working["work"])]
	_heap.prop(String(h[0]), StandIns.low_ground(w, Vector3(p.x, 0.0, p.y), 0.7), atan2(f.x, f.y), true, float(h[1]))


# ------------------------------------------------------------------ the key: an hour's work

static func _hand() -> Dictionary:
	return TownYear.doc().get("hand", {})


## The town whose works stand within `reach` of `pos` and have somebody at them, null for none.
static func _near(lv: Node, pos: Vector3, reach: float) -> SettlementCrowd.Town:
	var sc := SettlementTalk.crowd_of(lv)
	for tw: SettlementCrowd.Town in sc.towns if sc != null else []:
		if tw.live and tw.working.has("at") and String(tw.working["work"]) != RiotCrew.RISEN and Vector2(pos.x, pos.z).distance_to(tw.working["at"]) <= reach and not at_it(tw).is_empty():
			return tw
	return null


func part_candidates(_tl: Object, lv: Node, pos: Vector3) -> Array:
	if _hand().is_empty():
		return []
	var reach := float(_hand()["reach_m"])
	var tw := _near(lv, pos, reach)
	if tw == null:
		return []
	var at: Vector2 = tw.working["at"]
	return [{"id": TownCity.sid_of(tw), "pos": Vector3(at.x, pos.y, at.y), "reach": reach, "bias_deg": 0.0}]


func part_prompt(_tl: Object, _lv: Node, _id: String) -> String:
	return String(_hand()["prompt"])


func part_open(tl: Object, lv: Node, id: String) -> void:
	_page(tl as TownLife, lv, id, "", false)


static func _town(lv: Node, sid: String) -> SettlementCrowd.Town:
	var sc := SettlementTalk.crowd_of(lv)
	for tw: SettlementCrowd.Town in sc.towns if sc != null else []:
		if TownCity.sid_of(tw) == sid:
			return tw
	return null


## How many hours he has worked there today.
static func done_today(lv: Node) -> int:
	var r := TownLifeLog.of(lv.get(&"session")).part(TownLife._slot(lv), PART)
	return int(r.get("n", 0)) if int(r.get("day", -1)) == TownLife.today(lv) else 0


func _page(tl: TownLife, lv: Node, sid: String, said: String, worked: bool) -> void:
	var tw := _town(lv, sid)
	if tw == null or not tw.working.has("at"):
		tl.put_down()
		return
	var h := _hand()
	var work := String(tw.working["work"])
	var who := at_it(tw)
	var enough := done_today(lv) >= int(h["most"])
	var a := {"who": String((who[0] as SettlementCrowd.Agent).name).get_slice(" ", 0) if not who.is_empty() else "", "coin": TownYear.age_words(int(h["coin"]))}      # theme-lint: ok (keys of year.json `hand`)
	var body := said
	if said == "":
		body = String((h["enough" if enough else "seen"] as Dictionary)[work])
	elif who.is_empty():
		body += "\n\n" + String(h["over"])
	elif enough:
		body += "\n\n" + String((h["enough"] as Dictionary)[work])
	var choices: Array = []
	if not who.is_empty() and not enough:
		choices.append({"id": PART + ":hour", "text": String(h["again" if worked else "row"]), "hint": StoryEngine.begin_well(String(h["hint"]), a).format(a), "enabled": true})
	choices.append({"id": "leave", "text": String(h["leave"]), "hint": "", "enabled": true})
	tl.open_part_page(lv, {"bid": PART + ":" + sid, "sid": sid, "kind": "", "name": "", "keeper": ""}, PART,
		{"title": String((h["title"] as Dictionary)[work]), "subtitle": String(tw.rec.get("name", "")), "body": StoryEngine.begin_well(body, a).format(a), "facts": [], "choices": choices, "show_hints": true})


## His answer on the card: the hour passes (for one player alone, as at every other work), he is paid like the others, and they mind it.
func choose(tl: Object, lv: Node, biz: Dictionary, _id: String) -> Dictionary:
	var t := tl as TownLife
	var sid := String(biz["sid"])
	var tw := _town(lv, sid)
	var h := _hand()
	var slot := TownLife._slot(lv)
	var who := at_it(tw) if tw != null else []
	if who.is_empty() or done_today(lv) >= int(h["most"]):
		_page(t, lv, sid, String(h["over"]) if who.is_empty() else "", false)
		return {"ok": false, "text": ""}
	var no := ValleyRest.fight_refusal(lv, slot)
	if no != "":
		_page(t, lv, sid, no, false)
		return {"ok": false, "text": no}
	var work := String(tw.working["work"])
	var names := who.map(func(a: SettlementCrowd.Agent) -> String: return a.name)
	var today := TownLife.today(lv)
	var n := done_today(lv) + 1
	var rec := TownLifeLog.of(lv.get(&"session")).part(slot, PART)
	rec["day"] = today
	rec["n"] = n
	t._pass_time(lv, 60)
	var paid := t.apply_effects(lv, {"sid": sid}, {}, [{"coin": int(h["coin"])}, {"tire": float(h["tire"])}] + ([{"fame": int(h["fame"])}] if n == 1 else []))      # theme-lint: ok (the effect schema key)
	for nm: String in names:
		TownMemory.note(lv.get(&"session"), slot, int(tw.rec.get("settlement_id", 0)), nm, "worked", String((h["what"] as Dictionary)[work]))
	var pool: Array = (h["after"] as Dictionary)[work]
	var text := String(pool[(n - 1) % pool.size()])
	_page(t, lv, sid, text, true)
	return {"ok": true, "text": text, "applied": paid, "minded": names}

class_name RealmLawLife
extends RefCounted
## The realm's laws where a player meets them in the walked town (cloud U laws, docs/cloud/u/LAWS.md): a ValleyLife
## provider ("realm_laws") over RealmLawBook, which holds the rules.
##   PAGE      "Read the laws of ..." on the notice board's card: every law by name, what it asks, why it stands, whom
##             it pleases; the clerk sells a licence to cast and a hunter's leave, and gives the alms; the other
##             realms' laws by name
##   CURFEW    the bell's hour is told to whoever is out of doors in the town; after it a guard within STOP_M who sees
##             them stops them: hold up a light, show a place in the host, say you are going in (once a night, an hour's
##             grace), pay, or walk on and have the fine posted on your name (the assize takes it)
##   WELL, WOOD, SPELL, BED, STALL, ARREST   small static answers the other systems ask for, each naming its law
## Per player slot (lv.local_slot); no singletons. The only draw: whether a forester saw a poacher (PPL_Witness).

const NAME := "realm_laws"
const TICK_S := 0.5
const STOP_M := 7.0            # a guard this near, with a clear sight, stops whoever is out after the bell
const OUT_S := 3.0             # ... and has been out this long under his eyes
const TICKS_PER_DAY := 1440
const ROOF_M := 7.0            # a roof within this above the head: nobody is abroad under one
const SEEN_KEY := 0x504F       # "PO": the draw of a poacher seen

var _card: InteractionCardPresenter = null
var _kind := ""                # page | abroad | curfew
var _guard := ""               # the first name of the guard who asks
var _slot := 0
var _acc := 0.0
var _out_s := 0.0
var last_line := ""            # tests: the last thing said here
var stops: Array = []          # tests: {tick, guard, again} each stop of the watch


## What the first person he speaks with says of a law that has changed (RealmLawBook.tell), "" when there is nothing new.
static func told(lv: Node, slot: int, sid: int, job: String, who: int) -> String:
	var s: Variant = lv.get(&"session") if lv != null and is_instance_valid(lv) else null
	var b := RealmLawBook.of(s as Object) if s is Object else null
	return b.tell(slot, sid, job, who) if b != null and sid != 0 else ""


static func of(lv: Node) -> RealmLawLife:
	var vl := ValleyLife.of(lv)
	return vl.provider(NAME) as RealmLawLife if vl != null else null


static func book(lv: Node) -> RealmLawBook:
	return RealmLawBook.of(lv.get(&"session")) if lv != null and is_instance_valid(lv) else null


# ------------------------------------------------------------------ answers other systems ask for

## The bed under guest right, "" where it does not stand.
static func bed_line(lv: Node) -> String:
	var b := book(lv)
	if b == null or not b.stands("guest_right"):
		return ""
	var s: Object = lv.get(&"session")
	var slot := int(lv.get(&"local_slot"))
	var d: Object = s.get(&"deeds")
	if d != null and d.get(&"store") != null and not (d.call(&"arrest_goal", slot) as Dictionary).is_empty():
		return b.line("bed_wanted", "guest_right")
	return b.line("bed", "guest_right", {"rate": (s.get(&"surfaces") as ValleySurfaces).room_rate(&"")})


## The laws that speak on an arrest card, one fact each.
static func sheet_facts(session: Object, charges: Array) -> Array:
	var b := RealmLawBook.of(session)
	var out: Array = []
	if b == null:
		return out
	var said := {}
	for c: Dictionary in charges:
		var l := b.crime_line(String(c.get("kind", ""))) if String(c.get("subtype", "")) != ValleyLaw.RESIST_SUBKIND else ""
		if l != "" and not said.has(l):
			said[l] = true
			out.append({"k": b.line("sheet_law"), "v": l})
	return out


## What a drawn bucket costs, taken from the purse: the words, "" where no water right stands.
static func at_well(lv: Node, slot: int) -> String:
	var b := book(lv)
	if b == null or not b.stands("water_rights"):
		return ""
	return b.line("well_paid" if b.pay(slot, -b.n_of("water_rights", "bucket_cp")) else "well_poor", "water_rights")


static func well_suffix(lv: Node) -> String:
	var b := book(lv)
	return b.line("well_prompt", "water_rights") if b != null and b.stands("water_rights") else ""


## The forest law on a hunting ground's card, {} where it does not stand.
static func hunt_fact(lv: Node, slot: int) -> Dictionary:
	var b := book(lv)
	if b == null or not b.stands("forest_law"):
		return {}
	var left := b.days_left(slot, "hunt_until")
	return {"k": b.line("hunt_fact", "forest_law"), "v": b.line("hunt_fact_leave" if left > 0 else "hunt_fact_v", "forest_law", {"days": left} if left > 0 else {})}


## Game was taken by `slot`: against the forest law without leave, a forester may have seen it (one draw) and the watch
## has a poacher's name. Returns what is said, "" where the game was theirs to take.
static func took_game(lv: Node, slot: int) -> String:
	var b := book(lv)
	if b == null or not b.stands("forest_law") or b.days_left(slot, "hunt_until") > 0:
		return ""
	var s: Object = lv.get(&"session")
	var st := b.slot_state(slot)
	var n := int(st.get("game", 0))
	st["game"] = n + 1
	var p := float(b.n_of("forest_law", "seen_chance_bp")) / 10000.0
	if not RealmRng.draw_chance(int(s.get(&"world_seed")), slot + 1, RealmRng.STREAM_PPL_WITNESS, SEEN_KEY + n, b._now() / 60, p):
		return b.line("poach_unseen", "forest_law")
	var d: Object = s.get(&"deeds")
	var lw := ValleyLaw.of(s)
	var a: Variant = lv.get(&"player_actor")
	if d != null and lw != null:
		var rec: Dictionary = d.call(&"record", slot, &"Poach", {"pos": (a as Node3D).global_position if a is Node3D else Vector3.ZERO,
			"magnitude": 0.5, "place_key": "", "report_to": ValleyDeeds.WATCH_CAPTAIN_KEY})
		if int(rec.get("event", 0)) != 0:
			lw.post_bounty(slot, int(rec.event))      # the forester names him: no other witness is needed
	return b.line("poach_seen", "forest_law")


# ------------------------------------------------------------------ the page

static func open_page(lv: Node, notice := "") -> void:
	var life := of(lv)
	var b := book(lv)
	if life == null or b == null:
		return
	var spec := b.page(int(lv.get(&"local_slot")), notice)
	if not spec.is_empty():
		life._present(lv, "page", spec)


func _present(lv: Node, kind: String, spec: Dictionary) -> void:
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "RealmLawCard"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice.bind(weakref(lv)))
		_card.dismissed.connect(_on_dismissed.bind(weakref(lv)))
	_kind = kind
	_slot = int(lv.get(&"local_slot"))
	var orch: Variant = lv.get(&"hud_orchestrator")
	_card.bind(orch if orch != null and is_instance_valid(orch) else null, _slot)
	_card.present(spec)
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func card_kind() -> String:
	return _kind if _card != null and is_instance_valid(_card) and _card.is_open() else ""


func _close(lv: Node) -> void:
	_kind = ""
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func _on_choice(id: String, ref: WeakRef) -> void:
	var lv: Node = ref.get_ref() as Node
	var b := book(lv)
	if b == null:
		return
	match _kind:
		"curfew":
			_close(lv)
			_say(lv, String(answer(lv, _slot, id).get("line", "")))
		"page", "abroad":
			if id == "abroad":
				_present(lv, "abroad", b.abroad_page())
			elif id == "back":
				open_page(lv)
			elif id in ["licence", "hunt", "alms"]:
				var r := b.ask(_slot, id)
				if id == "licence" and bool(r.get("ok", false)):
					b.apply()
				_say(lv, String(r.get("line", "")))
				open_page(lv, String(r.get("line", "")))
			else:
				_close(lv)


## Esc on the watch's question: he takes it that you are going in (the first time), or that you are not.
func _on_dismissed(ref: WeakRef) -> void:
	var lv: Node = ref.get_ref() as Node
	var was := _kind
	_kind = ""
	if lv == null or was != "curfew":
		return
	var b := book(lv)
	if b != null and b.stands("curfew"):
		_say(lv, String(answer(lv, _slot, "home" if int((b.slot_state(_slot).curfew as Dictionary).get("asked", 0)) <= 1 else "walk").get("line", "")))


func _say(lv: Node, text: String) -> void:
	if text == "":
		return
	last_line = text
	var h: Variant = lv.get(&"hud")
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", text)


# ------------------------------------------------------------------ the curfew

static func night_of(now_min: float) -> int:
	return floori((now_min - 720.0) / float(TICKS_PER_DAY))


static func is_after_bell(now_min: float, from_h: int, until_h: int) -> bool:
	var h := fposmod(now_min, 1440.0) / 60.0
	return h >= float(from_h) or h < float(until_h)


## The slot's record of this night (kept in its slips, saved): {night, asked, home_by, clear, bell}.
func _night(b: RealmLawBook, slot: int, now: float) -> Dictionary:
	var cf: Dictionary = b.slot_state(slot).curfew
	if int(cf.get("night", -1)) != night_of(now):
		cf.clear()
		cf.merge({"night": night_of(now), "asked": 0, "home_by": 0, "clear": 0, "bell": 0})
	return cf


func on_valley_tick(lv: Node, dt: float) -> void:
	_acc += dt
	if _acc < TICK_S:
		return
	var step := _acc
	_acc = 0.0
	var b := book(lv)
	if b == null or not b.stands("curfew") or bool(lv.get(&"_in_dungeon")):
		_out_s = 0.0
		return
	var now := TownLife.now_min(lv)
	if not is_after_bell(now, b.n_of("curfew", "from_hour"), b.n_of("curfew", "until_hour")):
		_out_s = 0.0
		return
	var slot := int(lv.get(&"local_slot"))
	var cf := _night(b, slot, now)
	if int(cf.clear) != 0 or not _abroad(lv):
		_out_s = 0.0
		return
	if int(cf.bell) == 0:
		cf["bell"] = 1
		ValleyFirstHour.tell(lv, b.line("curfew_bell", "curfew"), "curfew")
	if now < float(int(cf.home_by)) or _busy(lv, slot):
		return
	var g := _guard_near(lv)
	_out_s = _out_s + step if not g.is_empty() else 0.0
	if _out_s >= OUT_S:
		_out_s = 0.0
		stop(lv, slot, String(g.name))


## Whose town of the open country the player stands in: one with a watch of its own (CityDay.has_day; a village has none), null out on
## the road and in Belorgard, which has its own guards. T, 25 December: beyond Belorgard's middle no bell rang for him, no watch stopped
## him, and a banished man walked the streets of every other town of that realm.
static func country_town(lv: Node) -> SettlementCrowd.Town:
	var a: Variant = lv.get(&"player_actor")
	var crowd := SettlementTalk.crowd_of(lv)
	if crowd == null or not (a is Node3D) or not is_instance_valid(a):
		return null
	var p := Vector2((a as Node3D).global_position.x, (a as Node3D).global_position.z)
	for tw: SettlementCrowd.Town in crowd.towns:
		if tw.live and CityDay.has_day(tw.rec) and p.distance_to(tw.rec["pos"]) <= float(tw.rec.get("radius", 0.0)) + 10.0:
			return tw
	return null


## The name of the realm that holds settlement `sid`, "" for nobody's.
static func realm_of(lv: Node, sid: int) -> String:
	var ch: Object = lv.get(&"session").get(&"chronicle")
	var owner := 0
	for s: Dictionary in ch.call(&"get_settlements"):
		if int(s["id"]) == sid:
			owner = int(s.get("owner", 0))
	for r: Dictionary in ch.call(&"get_realms") if owner != 0 else []:
		if int(r["id"]) == owner:
			return String(r["name"])
	return ""


## A town of the country that keeps the law's hour: the book reads the laws of the realm whose town he is in (RealmLawBook.home_realm),
## so its curfew is that town's own; one in trouble has its own bell and its own fine besides (TownCity), and that goes first.
func _keeps_the_hour(lv: Node) -> bool:
	var tw := country_town(lv)
	return tw != null and int(tw.day.get("curfew_from", -1)) < 0


## Out of doors in Belorgard or in a town of the country with a watch, and no roof over the head.
func _abroad(lv: Node) -> bool:
	var a: Variant = lv.get(&"player_actor")
	if not (a is Node3D) or not is_instance_valid(a) or not (a as Node3D).is_inside_tree():
		return false
	var p := (a as Node3D).global_position
	if Vector2(p.x, p.z).length() > RealmLawBook.CAST_TOWN_M and not _keeps_the_hour(lv):
		return false
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0.0, 2.1, 0.0), p + Vector3(0.0, ROOF_M, 0.0), 1)
	return (a as Node3D).get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _busy(lv: Node, slot: int) -> bool:
	var lw := ValleyLaw.of(lv.get(&"session"))
	return _busy_but_for_warrant(lv, slot) or (lw != null and lw.refuses_rest(slot))


## A card, a fight, a fall or the cell; a warrant is no reason to look away from a banished man (PlotLife).
func _busy_but_for_warrant(lv: Node, slot: int) -> bool:
	if card_kind() != "" or (lv.has_method(&"_is_any_modal_open") and bool(lv.call(&"_is_any_modal_open"))):
		return true
	var a := lv.get(&"player_actor") as RigActor
	if a != null and a.is_down():
		return true
	var lw := ValleyLaw.of(lv.get(&"session"))
	if lw != null and lw.serving(slot):
		return true
	var ce: Variant = lv.get(&"combat_encounters")
	return ce is Object and is_instance_valid(ce) and (ce as Object).has_method(&"is_player_in_combat") and bool((ce as Object).call(&"is_player_in_combat", slot))


## The nearest guard out of doors who has the player in sight within STOP_M: {name}, {} for none.
func _guard_near(lv: Node) -> Dictionary:
	var s: Object = lv.get(&"session")
	var d: Object = s.get(&"deeds") if s != null else null
	var pr: ValleyDeedsPresenter = lv.call(&"_deeds_presenter") if d != null and lv.has_method(&"_deeds_presenter") else null
	if pr == null or d.get(&"store") == null:
		return {}
	var st: Object = d.get(&"store")
	var at := (lv.get(&"player_actor") as Node3D).global_position + Vector3(0.0, 1.4, 0.0)
	var best := STOP_M
	var out := {}
	for o: Dictionary in pr.observers():
		var id := int(o.id)
		var far := (o.pos as Vector3).distance_to(at)
		if far <= best and st.persons.has(id) and st.token(int(st.persons[id].role)) == &"role.guard" and pr._los(o.pos, at):
			best = far
			out = {"name": String(st.call(&"first_name", id)), "id": id}
	var tw := country_town(lv) if out.is_empty() else null
	for a: SettlementCrowd.Agent in tw.agents if tw != null else []:
		if a.r.has("watch") and a.phase != SettlementCrowd.PH_INDOORS:
			var eye := Vector3(a.pos2.x, at.y, a.pos2.y)
			if eye.distance_to(at) <= best and pr._los(eye, at):
				best = eye.distance_to(at)
				out = {"name": a.name, "id": 0}
	return out


## The watch stops `slot`: the card with what may be answered.
func stop(lv: Node, slot: int, guard: String) -> void:
	var b := book(lv)
	var cf := _night(b, slot, TownLife.now_min(lv))
	var again := int(cf.asked) > 0
	cf["asked"] = int(cf.asked) + 1
	_guard = guard
	stops.append({"tick": b._now(), "guard": guard, "again": again})
	_present(lv, "curfew", stop_card(lv, slot, guard, again))


func stop_card(lv: Node, slot: int, guard: String, again: bool) -> Dictionary:
	var b := book(lv)
	var fine := b.n_of("curfew", "fine_cp")
	var v := {"guard": guard, "hour": ValleyRest.clock_text(int(TownLife.now_min(lv)))}
	var light := has_light(lv, slot)
	var choices: Array = [{"id": "light", "text": b.line("curfew_light"), "enabled": light, "hint": b.line("curfew_light_hint" if light else "curfew_no_light")}]
	if String(ServiceLog.of(lv.get(&"session")).slot(slot).status) == ServiceTerms.SERVING:
		choices.append({"id": "serve", "text": b.line("curfew_serve"), "enabled": true, "hint": b.line("curfew_serve_hint")})
	var who := ValleyStories.night_call(lv)
	if who != "":
		choices.append({"id": "called", "text": b.line("curfew_called", "", {"who": who}), "enabled": true, "hint": b.line("curfew_called_hint")})
	if not again:
		choices.append({"id": "home", "text": b.line("curfew_home"), "enabled": true, "hint": b.line("curfew_home_hint")})
	choices.append({"id": "pay", "text": b.line("curfew_pay", "curfew"), "enabled": b.have(slot) >= fine, "hint": b.line("curfew_pay_hint")})
	choices.append({"id": "walk", "text": b.line("curfew_walk"), "enabled": true, "hint": b.line("curfew_walk_hint", "", {"fine": walk_fine(b)})})
	return {"title": b.line("curfew_title", "curfew", v), "subtitle": b.line("curfew_sub", "curfew", v),
		"body": b.line("curfew_body_again" if again else "curfew_body", "curfew", v), "facts": [], "choices": choices, "show_hints": true, "realm_material": RealmLaws.material("watch")}


static func walk_fine(b: RealmLawBook) -> int:
	return b.n_of("curfew", "fine_cp") * maxi(1, b.n_of("curfew", "walk_on_mult"))


## A torch or a lantern in the pack or the hands.
static func has_light(lv: Node, slot: int) -> bool:
	var m9: Variant = (lv.get(&"session") as Object).get(&"m9_world")
	var led: ItemLedger = (m9 as M9WorldState).item_ledger if m9 is M9WorldState else null
	if led == null or not led.is_slot_active(slot):
		return false
	for it: ItemModel in led.list_items(slot):
		if it.base_id in ["torch", "lantern"]:
			return true
	return false


## The answer to the watch: light | serve | called | home | pay | walk. {ok, line, paid, posted}.
func answer(lv: Node, slot: int, id: String) -> Dictionary:
	var b := book(lv)
	var now := TownLife.now_min(lv)
	var cf := _night(b, slot, now)
	var v := {"guard": _guard}
	match id:
		"light":
			if not has_light(lv, slot):
				return {"ok": false, "line": b.line("curfew_no_light")}
			cf["clear"] = 1
			return {"ok": true, "line": b.line("curfew_ok_light", "curfew", v)}
		"serve":
			cf["clear"] = 1
			return {"ok": true, "line": b.line("curfew_ok_serve", "curfew", v)}
		"called":
			if ValleyStories.night_call(lv) == "":
				return {"ok": false, "line": ""}
			cf["clear"] = 1
			v["who"] = ValleyStories.night_call(lv)
			return {"ok": true, "line": b.line("curfew_ok_called", "curfew", v)}
		"home":
			cf["home_by"] = int(now) + b.n_of("curfew", "grace_min")
			return {"ok": true, "line": b.line("curfew_ok_home", "curfew", v)}
		"pay":
			if not b.pay(slot, -b.n_of("curfew", "fine_cp")):
				return {"ok": false, "line": b.line("short", "", {"cost": b.n_of("curfew", "fine_cp"), "have": b.have(slot)})}
			cf["clear"] = 1
			return {"ok": true, "paid": b.n_of("curfew", "fine_cp"), "line": b.line("curfew_ok_pay", "curfew", v)}
		"walk":
			cf["clear"] = 1
			var cp := walk_fine(b)
			var sf := (lv.get(&"session") as Object).get(&"surfaces") as ValleySurfaces
			sf.submit(slot, &"issue_fine", {"jurisdiction": StringName(ValleyLaw.JURISDICTION), "amount": cp, "reason": b.line("curfew_reason", "curfew").to_lower()})
			sf.flush()
			v["fine"] = cp
			return {"ok": true, "posted": cp, "line": b.line("curfew_ok_walk", "curfew", v)}
	return {"ok": false, "line": ""}

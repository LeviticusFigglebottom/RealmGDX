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


static func of(lv: Node) -> RealmLawLife:
	var zzt := Time.get_ticks_usec()
	var vl := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd of:34")
	return vl.provider(NAME) as RealmLawLife if vl != null else null


static func book(lv: Node) -> RealmLawBook:
	var zzt := Time.get_ticks_usec()
	return RealmLawBook.of(lv.get(&"session")) if lv != null and is_instance_valid(lv) else null


# ------------------------------------------------------------------ answers other systems ask for

## The bed under guest right, "" where it does not stand.
static func bed_line(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd bed_line:46")
	if b == null or not b.stands("guest_right"):
		return ""
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd bed_line:48")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd bed_line:49")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd bed_line:50")
	var d: Object = s.get(&"deeds")
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd bed_line:51")
	if d != null and d.get(&"store") != null and not (d.call(&"arrest_goal", slot) as Dictionary).is_empty():
		return b.line("bed_wanted", "guest_right")
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd bed_line:53")
	return b.line("bed", "guest_right", {"rate": (s.get(&"surfaces") as ValleySurfaces).room_rate(&"")})


## The laws that speak on an arrest card, one fact each.
static func sheet_facts(session: Object, charges: Array) -> Array:
	var zzt := Time.get_ticks_usec()
	var b := RealmLawBook.of(session)
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd sheet_facts:59")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd sheet_facts:60")
	if b == null:
		return out
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd sheet_facts:62")
	var said := {}
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd sheet_facts:63")
	for c: Dictionary in charges:
		var l := b.crime_line(String(c.get("kind", ""))) if String(c.get("subtype", "")) != ValleyLaw.RESIST_SUBKIND else ""
		if l != "" and not said.has(l):
			said[l] = true
			out.append({"k": b.line("sheet_law"), "v": l})
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd sheet_facts:68")
	return out


## What a drawn bucket costs, taken from the purse: the words, "" where no water right stands.
static func at_well(lv: Node, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd at_well:74")
	if b == null or not b.stands("water_rights"):
		return ""
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd at_well:76")
	return b.line("well_paid" if b.pay(slot, -b.n_of("water_rights", "bucket_cp")) else "well_poor", "water_rights")


static func well_suffix(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd well_suffix:81")
	return b.line("well_prompt", "water_rights") if b != null and b.stands("water_rights") else ""


## The forest law on a hunting ground's card, {} where it does not stand.
static func hunt_fact(lv: Node, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd hunt_fact:87")
	if b == null or not b.stands("forest_law"):
		return {}
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd hunt_fact:89")
	var left := b.days_left(slot, "hunt_until")
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd hunt_fact:90")
	return {"k": b.line("hunt_fact", "forest_law"), "v": b.line("hunt_fact_leave" if left > 0 else "hunt_fact_v", "forest_law", {"days": left} if left > 0 else {})}


## Game was taken by `slot`: against the forest law without leave, a forester may have seen it (one draw) and the watch
## has a poacher's name. Returns what is said, "" where the game was theirs to take.
static func took_game(lv: Node, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd took_game:97")
	if b == null or not b.stands("forest_law") or b.days_left(slot, "hunt_until") > 0:
		return ""
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd took_game:99")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd took_game:100")
	var st := b.slot_state(slot)
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd took_game:101")
	var n := int(st.get("game", 0))
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd took_game:102")
	st["game"] = n + 1
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd took_game:103")
	var p := float(b.n_of("forest_law", "seen_chance_bp")) / 10000.0
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd took_game:104")
	if not RealmRng.draw_chance(int(s.get(&"world_seed")), slot + 1, RealmRng.STREAM_PPL_WITNESS, SEEN_KEY + n, b._now() / 60, p):
		return b.line("poach_unseen", "forest_law")
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd took_game:106")
	var d: Object = s.get(&"deeds")
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd took_game:107")
	var lw := ValleyLaw.of(s)
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd took_game:108")
	var a: Variant = lv.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd took_game:109")
	if d != null and lw != null:
		var rec: Dictionary = d.call(&"record", slot, &"Poach", {"pos": (a as Node3D).global_position if a is Node3D else Vector3.ZERO,
			"magnitude": 0.5, "place_key": "", "report_to": ValleyDeeds.WATCH_CAPTAIN_KEY})
		if int(rec.get("event", 0)) != 0:
			lw.post_bounty(slot, int(rec.event))      # the forester names him: no other witness is needed
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd took_game:114")
	return b.line("poach_seen", "forest_law")


# ------------------------------------------------------------------ the page

static func open_page(lv: Node, notice := "") -> void:
	var zzt := Time.get_ticks_usec()
	var life := of(lv)
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd open_page:121")
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd open_page:122")
	if life == null or b == null:
		return
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd open_page:124")
	var spec := b.page(int(lv.get(&"local_slot")), notice)
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd open_page:125")
	if not spec.is_empty():
		life._present(lv, "page", spec)


func _present(lv: Node, kind: String, spec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "RealmLawCard"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice.bind(weakref(lv)))
		_card.dismissed.connect(_on_dismissed.bind(weakref(lv)))
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _present:136")
	_kind = kind
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _present:137")
	_slot = int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _present:138")
	var orch: Variant = lv.get(&"hud_orchestrator")
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _present:139")
	_card.bind(orch if orch != null and is_instance_valid(orch) else null, _slot)
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _present:140")
	_card.present(spec)
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _present:141")
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func card_kind() -> String:
	var zzt := Time.get_ticks_usec()
	return _kind if _card != null and is_instance_valid(_card) and _card.is_open() else ""


func _close(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	_kind = ""
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _close:151")
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _close:153")
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func _on_choice(id: String, ref: WeakRef) -> void:
	var zzt := Time.get_ticks_usec()
	var lv: Node = ref.get_ref() as Node
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _on_choice:159")
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _on_choice:160")
	if b == null:
		return
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _on_choice:162")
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
	var zzt := Time.get_ticks_usec()
	var lv: Node = ref.get_ref() as Node
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _on_dismissed:184")
	var was := _kind
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _on_dismissed:185")
	_kind = ""
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _on_dismissed:186")
	if lv == null or was != "curfew":
		return
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _on_dismissed:188")
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _on_dismissed:189")
	if b != null and b.stands("curfew"):
		_say(lv, String(answer(lv, _slot, "home" if int((b.slot_state(_slot).curfew as Dictionary).get("asked", 0)) <= 1 else "walk").get("line", "")))


func _say(lv: Node, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	if text == "":
		return
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _say:196")
	last_line = text
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _say:197")
	var h: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _say:198")
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", text)


# ------------------------------------------------------------------ the curfew

static func night_of(now_min: float) -> int:
	var zzt := Time.get_ticks_usec()
	return floori((now_min - 720.0) / float(TICKS_PER_DAY))


static func is_after_bell(now_min: float, from_h: int, until_h: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var h := fposmod(now_min, 1440.0) / 60.0
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd is_after_bell:210")
	return h >= float(from_h) or h < float(until_h)


## The slot's record of this night (kept in its slips, saved): {night, asked, home_by, clear, bell}.
func _night(b: RealmLawBook, slot: int, now: float) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var cf: Dictionary = b.slot_state(slot).curfew
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _night:216")
	if int(cf.get("night", -1)) != night_of(now):
		cf.clear()
		cf.merge({"night": night_of(now), "asked": 0, "home_by": 0, "clear": 0, "bell": 0})
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _night:219")
	return cf


func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_acc += dt
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd on_valley_tick:224")
	if _acc < TICK_S:
		return
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd on_valley_tick:226")
	var step := _acc
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd on_valley_tick:227")
	_acc = 0.0
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd on_valley_tick:228")
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd on_valley_tick:229")
	if b == null or not b.stands("curfew") or bool(lv.get(&"_in_dungeon")):
		_out_s = 0.0
		return
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd on_valley_tick:232")
	var now := TownLife.now_min(lv)
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd on_valley_tick:233")
	if not is_after_bell(now, b.n_of("curfew", "from_hour"), b.n_of("curfew", "until_hour")):
		_out_s = 0.0
		return
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd on_valley_tick:236")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd on_valley_tick:237")
	var cf := _night(b, slot, now)
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd on_valley_tick:238")
	if int(cf.clear) != 0 or not _abroad(lv):
		_out_s = 0.0
		return
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd on_valley_tick:241")
	if int(cf.bell) == 0:
		cf["bell"] = 1
		ValleyFirstHour.tell(lv, b.line("curfew_bell", "curfew"), "curfew")
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd on_valley_tick:244")
	if now < float(int(cf.home_by)) or _busy(lv, slot):
		return
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd on_valley_tick:246")
	var g := _guard_near(lv)
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd on_valley_tick:247")
	_out_s = _out_s + step if not g.is_empty() else 0.0
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd on_valley_tick:248")
	if _out_s >= OUT_S:
		_out_s = 0.0
		stop(lv, slot, String(g.name))


## Out of doors in the town: near its middle, and no roof over the head.
func _abroad(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var a: Variant = lv.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _abroad:256")
	if not (a is Node3D) or not is_instance_valid(a) or not (a as Node3D).is_inside_tree():
		return false
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _abroad:258")
	var p := (a as Node3D).global_position
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _abroad:259")
	if Vector2(p.x, p.z).length() > RealmLawBook.CAST_TOWN_M:
		return false
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _abroad:261")
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0.0, 2.1, 0.0), p + Vector3(0.0, ROOF_M, 0.0), 1)
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _abroad:262")
	return (a as Node3D).get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _busy(lv: Node, slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var lw := ValleyLaw.of(lv.get(&"session"))
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _busy:267")
	return _busy_but_for_warrant(lv, slot) or (lw != null and lw.refuses_rest(slot))


## A card, a fight, a fall or the cell; a warrant is no reason to look away from a banished man (PlotLife).
func _busy_but_for_warrant(lv: Node, slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if card_kind() != "" or (lv.has_method(&"_is_any_modal_open") and bool(lv.call(&"_is_any_modal_open"))):
		return true
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _busy_but_for_warrant:274")
	var a := lv.get(&"player_actor") as RigActor
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _busy_but_for_warrant:275")
	if a != null and a.is_down():
		return true
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _busy_but_for_warrant:277")
	var lw := ValleyLaw.of(lv.get(&"session"))
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _busy_but_for_warrant:278")
	if lw != null and lw.serving(slot):
		return true
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _busy_but_for_warrant:280")
	var ce: Variant = lv.get(&"combat_encounters")
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _busy_but_for_warrant:281")
	return ce is Object and is_instance_valid(ce) and (ce as Object).has_method(&"is_player_in_combat") and bool((ce as Object).call(&"is_player_in_combat", slot))


## The nearest guard out of doors who has the player in sight within STOP_M: {name}, {} for none.
func _guard_near(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _guard_near:287")
	var d: Object = s.get(&"deeds") if s != null else null
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _guard_near:288")
	var pr: ValleyDeedsPresenter = lv.call(&"_deeds_presenter") if d != null and lv.has_method(&"_deeds_presenter") else null
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _guard_near:289")
	if pr == null or d.get(&"store") == null:
		return {}
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _guard_near:291")
	var st: Object = d.get(&"store")
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _guard_near:292")
	var at := (lv.get(&"player_actor") as Node3D).global_position + Vector3(0.0, 1.4, 0.0)
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _guard_near:293")
	var best := STOP_M
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _guard_near:294")
	var out := {}
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _guard_near:295")
	for o: Dictionary in pr.observers():
		var id := int(o.id)
		var far := (o.pos as Vector3).distance_to(at)
		if far <= best and st.persons.has(id) and st.token(int(st.persons[id].role)) == &"role.guard" and pr._los(o.pos, at):
			best = far
			out = {"name": String(st.call(&"first_name", id)), "id": id}
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd _guard_near:301")
	return out


## The watch stops `slot`: the card with what may be answered.
func stop(lv: Node, slot: int, guard: String) -> void:
	var zzt := Time.get_ticks_usec()
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd stop:307")
	var cf := _night(b, slot, TownLife.now_min(lv))
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd stop:308")
	var again := int(cf.asked) > 0
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd stop:309")
	cf["asked"] = int(cf.asked) + 1
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd stop:310")
	_guard = guard
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd stop:311")
	stops.append({"tick": b._now(), "guard": guard, "again": again})
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd stop:312")
	_present(lv, "curfew", stop_card(lv, slot, guard, again))


func stop_card(lv: Node, slot: int, guard: String, again: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd stop_card:317")
	var fine := b.n_of("curfew", "fine_cp")
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd stop_card:318")
	var v := {"guard": guard, "hour": ValleyRest.clock_text(int(TownLife.now_min(lv)))}
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd stop_card:319")
	var light := has_light(lv, slot)
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd stop_card:320")
	var choices: Array = [{"id": "light", "text": b.line("curfew_light"), "enabled": light, "hint": b.line("curfew_light_hint" if light else "curfew_no_light")}]
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd stop_card:321")
	if String(ServiceLog.of(lv.get(&"session")).slot(slot).status) == ServiceTerms.SERVING:
		choices.append({"id": "serve", "text": b.line("curfew_serve"), "enabled": true, "hint": b.line("curfew_serve_hint")})
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd stop_card:323")
	if not again:
		choices.append({"id": "home", "text": b.line("curfew_home"), "enabled": true, "hint": b.line("curfew_home_hint")})
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd stop_card:325")
	choices.append({"id": "pay", "text": b.line("curfew_pay", "curfew"), "enabled": b.have(slot) >= fine, "hint": b.line("curfew_pay_hint")})
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd stop_card:326")
	choices.append({"id": "walk", "text": b.line("curfew_walk"), "enabled": true, "hint": b.line("curfew_walk_hint", "", {"fine": walk_fine(b)})})
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd stop_card:327")
	return {"title": b.line("curfew_title", "curfew", v), "subtitle": b.line("curfew_sub", "curfew", v),
		"body": b.line("curfew_body_again" if again else "curfew_body", "curfew", v), "facts": [], "choices": choices, "show_hints": true, "realm_material": RealmLaws.material("watch")}


static func walk_fine(b: RealmLawBook) -> int:
	var zzt := Time.get_ticks_usec()
	return b.n_of("curfew", "fine_cp") * maxi(1, b.n_of("curfew", "walk_on_mult"))


## A torch or a lantern in the pack or the hands.
static func has_light(lv: Node, slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var m9: Variant = (lv.get(&"session") as Object).get(&"m9_world")
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd has_light:338")
	var led: ItemLedger = (m9 as M9WorldState).item_ledger if m9 is M9WorldState else null
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd has_light:339")
	if led == null or not led.is_slot_active(slot):
		return false
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd has_light:341")
	for it: ItemModel in led.list_items(slot):
		if it.base_id in ["torch", "lantern"]:
			return true
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd has_light:344")
	return false


## The answer to the watch: light | serve | home | pay | walk. {ok, line, paid, posted}.
func answer(lv: Node, slot: int, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd answer:350")
	var now := TownLife.now_min(lv)
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd answer:351")
	var cf := _night(b, slot, now)
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd answer:352")
	var v := {"guard": _guard}
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd answer:353")
	match id:
		"light":
			if not has_light(lv, slot):
				return {"ok": false, "line": b.line("curfew_no_light")}
			cf["clear"] = 1
			return {"ok": true, "line": b.line("curfew_ok_light", "curfew", v)}
		"serve":
			cf["clear"] = 1
			return {"ok": true, "line": b.line("curfew_ok_serve", "curfew", v)}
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
	zzt = LoadTrace.zz(zzt, "realm_law_life.gd answer:378")
	return {"ok": false, "line": ""}

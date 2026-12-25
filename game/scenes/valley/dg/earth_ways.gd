class_name EarthWays
extends RefCounted
## Lane DG: the ways digging matters, on the walked valley's interact key (a ValleyLife provider, "earth_ways").
## docs/cloud/dg/WAYS.md says what each one is for the player.
##   cell    out of the lock-up by a hole under its bars (EarthWaysCell; its rows stand on the lock-up's own card)
##   siege   a sap under the besiegers' palisade (EarthWaysSiege)
##   grave   a man nobody has buried, and mounds to rob or to leave (EarthWaysGrave)
##   fallen  who died in a raid of the player's own place (ValleyHamletFallen)
##   cache   a buried chest, and what the player buries himself (EarthWaysCache)
##   cellar  a room under his own house, or one everybody forgot (EarthWaysCellar)
##   ditch   what fire and water make of dug ground (EarthWaysDitch)
##   (EarthWaysHeap, in the site dungeons: a pick or spade at the dungeons lane's fallen passage)
## The ground is asked through EarthWaysEarth only. Numbers and words: data/ai/earth_ways.json. State: EarthWaysSave.
## Per player slot; draws are RealmRng's; time passes by the living clock.

const DATA := "earth_ways"
const PROVIDER := "earth_ways"
const STREAM := RealmRng.STREAM_PLR_GATHER
const DRAW_ENTITY := 41000        # this lane's own entity range on the gather stream
const TICK_S := 0.5

var cell := EarthWaysCell.new()
var siege := EarthWaysSiege.new()
var grave := EarthWaysGrave.new()
var cache := EarthWaysCache.new()
var ditch := EarthWaysDitch.new()
var cellar := EarthWaysCellar.new()
var fallen: ValleyHamletFallen = null      # the dead of the player's own place, kept with it
var last_line := ""               # tests: the last thing a way said
var lines: Array[String] = []     # tests: the last few, newest last
var _card: InteractionCardPresenter = null
var _card_part := ""
var _card_ref: Dictionary = {}
var _acc := 0.0
var _to_close: Array = []         # [cells, material, tries]: ground still open because somebody stood in it a moment ago


static func of(lv: Node) -> EarthWays:
	var zzt := Time.get_ticks_usec()
	var vl := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "earth_ways.gd of:40")
	return vl.provider(PROVIDER) as EarthWays if vl != null else null


static func data() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return AiData.load_doc(DATA)


static func cfg(section: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return data().get(section, {}) as Dictionary


static func num(section: String, key: String) -> float:
	var zzt := Time.get_ticks_usec()
	return float(cfg(section).get(key, 0.0))


static func word(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String(cfg("words").get(key, ""))


static func state(lv: Node) -> EarthWaysSave.State:
	var zzt := Time.get_ticks_usec()
	var s: Variant = lv.get(&"session") if lv != null else null
	zzt = LoadTrace.zz(zzt, "earth_ways.gd state:61")
	return EarthWaysSave.state_of(s as Object) if s is Object else null


static func slot_of(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return int(lv.get(&"local_slot"))


static func tick_of(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "earth_ways.gd tick_of:70")
	var ch: Variant = s.get(&"chronicle") if s != null else null
	zzt = LoadTrace.zz(zzt, "earth_ways.gd tick_of:71")
	return int((ch as Object).call(&"get_tick")) if ch != null else 0


static func minute_of_day(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var ll := ValleyLawLife.of(lv)
	zzt = LoadTrace.zz(zzt, "earth_ways.gd minute_of_day:76")
	return ll.minute_of_day(lv) if ll != null else posmod(tick_of(lv), 1440)


## Hour window [from, to) that may run past midnight.
static func in_hours(minute: int, w: Array) -> bool:
	var zzt := Time.get_ticks_usec()
	return w.size() == 2 and AiData.in_window(minute, int(w[0]) * 60, int(w[1]) * 60)


## A chance drawn on this lane's stream; the slot's own counter keeps the draws apart and is saved.
static func draw(lv: Node, slot: int, what: int, p: float) -> bool:
	var zzt := Time.get_ticks_usec()
	return RealmRng.draw_chance(_seed(lv), DRAW_ENTITY + slot, STREAM, what * 100000 + _next(lv, slot), 0, p)


static func draw_int(lv: Node, slot: int, what: int, lo: int, hi: int) -> int:
	var zzt := Time.get_ticks_usec()
	return RealmRng.draw_int_range(_seed(lv), DRAW_ENTITY + slot, STREAM, what * 100000 + _next(lv, slot), 0, lo, hi)


static func _seed(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return int((lv.get(&"session") as Object).get(&"world_seed"))


static func _next(lv: Node, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var ss := state(lv).of_slot(slot)
	zzt = LoadTrace.zz(zzt, "earth_ways.gd _next:99")
	ss["seq"] = int(ss.get("seq", 0)) + 1
	zzt = LoadTrace.zz(zzt, "earth_ways.gd _next:100")
	return int(ss["seq"])


# ------------------------------------------------------------------ tools and the pack

static func ledger(lv: Node) -> ItemLedger:
	var zzt := Time.get_ticks_usec()
	return ledger_of(lv.get(&"session"))


static func ledger_of(s: Object) -> ItemLedger:
	var zzt := Time.get_ticks_usec()
	var m9: Variant = s.get(&"m9_world") if s != null else null
	zzt = LoadTrace.zz(zzt, "earth_ways.gd ledger_of:111")
	var led: Variant = (m9 as Object).get(&"item_ledger") if m9 is Object else null
	zzt = LoadTrace.zz(zzt, "earth_ways.gd ledger_of:112")
	return led as ItemLedger if led is ItemLedger else null


static func tool_item(led: ItemLedger, slot: int, tool: String) -> ItemModel:
	var zzt := Time.get_ticks_usec()
	var thing := String((cfg("tools").get(tool, {}) as Dictionary).get("thing", ""))
	zzt = LoadTrace.zz(zzt, "earth_ways.gd tool_item:117")
	if thing == "" or led == null or not led.is_slot_active(slot):
		return null
	zzt = LoadTrace.zz(zzt, "earth_ways.gd tool_item:119")
	for it: ItemModel in led.list_items(slot):
		if it.base_id == "kit." + thing:
			return it
	zzt = LoadTrace.zz(zzt, "earth_ways.gd tool_item:122")
	return null


## What the slot digs the open ground with: the pick, else the spade, "" with neither.
static func best_tool(lv: Node, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	return tool_in(ledger(lv), slot)


static func tool_in(led: ItemLedger, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	for t: String in ["pick", "spade"]:
		if tool_item(led, slot, t) != null:
			return t
	zzt = LoadTrace.zz(zzt, "earth_ways.gd tool_in:134")
	return ""


static func earth_tool(tool: String) -> StringName:
	var zzt := Time.get_ticks_usec()
	return StringName(String((cfg("tools").get(tool, {}) as Dictionary).get("earth", tool)))


## Makes `thing` and puts it in the slot's pack. False when there is no room or no ledger.
static func give_thing(lv: Node, slot: int, thing: String, wealth := "poor") -> bool:
	var zzt := Time.get_ticks_usec()
	var led := ledger(lv)
	zzt = LoadTrace.zz(zzt, "earth_ways.gd give_thing:144")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "earth_ways.gd give_thing:145")
	if led == null or not led.is_slot_active(slot):
		return false
	zzt = LoadTrace.zz(zzt, "earth_ways.gd give_thing:147")
	var ctx := GearMaker.context(s, int(led.slot_state(slot).get("person_id", 0)), wealth, posmod(tick_of(lv), 100000))
	zzt = LoadTrace.zz(zzt, "earth_ways.gd give_thing:148")
	var it := GearMaker.make(led.data, "kit." + thing, ctx)
	zzt = LoadTrace.zz(zzt, "earth_ways.gd give_thing:149")
	var g := PlayerGear.of(s, slot)
	zzt = LoadTrace.zz(zzt, "earth_ways.gd give_thing:150")
	return it != null and g != null and bool(g.take_new(it, false).get("ok", false))


static func purse(lv: Node, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	return int(((lv.get(&"session") as Object).get(&"surfaces") as Object).call(&"coin_of", slot))


## Adds (or takes) coin, one purse everywhere. False when the purse is too short.
static func pay(lv: Node, slot: int, cp: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "earth_ways.gd pay:160")
	if cp < 0 and purse(lv, slot) < -cp:
		return false
	zzt = LoadTrace.zz(zzt, "earth_ways.gd pay:162")
	(s.get(&"surfaces") as Object).call(&"credit_coin", slot, cp)
	zzt = LoadTrace.zz(zzt, "earth_ways.gd pay:163")
	var pv: Variant = s.get(&"purse")
	zzt = LoadTrace.zz(zzt, "earth_ways.gd pay:164")
	if pv is ValleyPurse:
		(pv as ValleyPurse).reconcile(slot)
	zzt = LoadTrace.zz(zzt, "earth_ways.gd pay:166")
	var d: Variant = s.get(&"deeds")
	zzt = LoadTrace.zz(zzt, "earth_ways.gd pay:167")
	if d != null:
		(d as Object).call(&"reconcile_purse", slot)
	zzt = LoadTrace.zz(zzt, "earth_ways.gd pay:169")
	return true


static func deeds(lv: Node) -> ValleyDeeds:
	var zzt := Time.get_ticks_usec()
	return (lv.get(&"session") as Object).get(&"deeds") as ValleyDeeds


static func observers(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var pr: Object = lv.call(&"_deeds_presenter") if lv.has_method(&"_deeds_presenter") else null
	zzt = LoadTrace.zz(zzt, "earth_ways.gd observers:178")
	return pr.call(&"observers") if pr != null else []


static func sight(lv: Node) -> Callable:
	var zzt := Time.get_ticks_usec()
	var pr: Object = lv.call(&"_deeds_presenter") if lv.has_method(&"_deeds_presenter") else null
	zzt = LoadTrace.zz(zzt, "earth_ways.gd sight:183")
	return Callable(pr, &"_los") if pr != null else Callable()


static func journal(lv: Node, slot: int, title: String, body: String) -> void:
	var zzt := Time.get_ticks_usec()
	var surf: Variant = (lv.get(&"session") as Object).get(&"surfaces")
	zzt = LoadTrace.zz(zzt, "earth_ways.gd journal:188")
	if surf is ValleySurfaces and (surf as ValleySurfaces).has_player(slot):
		(surf as ValleySurfaces).submit(slot, &"add_journal", {"kind": "deed", "title": title, "body": body})
		(surf as ValleySurfaces).flush()


## The nearest open standing ground to a landmark and an offset, as every other placed thing here finds its own.
static func find_ground(lv: Node, near: String, offset: Array, room := 0.0) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var w := lv.get(&"world") as ValleyWorld
	zzt = LoadTrace.zz(zzt, "earth_ways.gd find_ground:196")
	if w == null or w.landscape == null:
		return Vector3.INF
	zzt = LoadTrace.zz(zzt, "earth_ways.gd find_ground:198")
	var at: Variant = w.landscape.landmarks.get(near, null)
	zzt = LoadTrace.zz(zzt, "earth_ways.gd find_ground:199")
	if not (at is Vector3):
		return Vector3.INF
	zzt = LoadTrace.zz(zzt, "earth_ways.gd find_ground:201")
	var want := Vector2((at as Vector3).x + float(offset[0]), (at as Vector3).z + float(offset[1]))
	zzt = LoadTrace.zz(zzt, "earth_ways.gd find_ground:202")
	var gp := ValleyGroundedProps.of(lv)
	zzt = LoadTrace.zz(zzt, "earth_ways.gd find_ground:203")
	for ring in 40:
		var steps := maxi(1, ring * 8)
		for k in steps:
			var a := TAU * float(k) / float(steps)
			var p := want + Vector2(cos(a), sin(a)) * float(ring) * 0.75
			var ok := w.world_bounds.grow(-8.0).has_point(p) and w.is_walkable(Vector3(p.x, 0.0, p.y))
			if ok and gp.world == w:
				ok = gp._blocked(p, {"road_min": 2.5}) == ""
			if ok and room > 0.0:
				var hr := w.height_range_at(p.x, p.y, room, room)
				ok = hr.y - hr.x <= 0.75
			if ok:
				return Vector3(p.x, EarthWaysEarth.base_y(lv, p.x, p.y), p.y)
	zzt = LoadTrace.zz(zzt, "earth_ways.gd find_ground:216")
	return Vector3.INF


# ------------------------------------------------------------------ the interact key

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	if state(lv) == null or lv.get(&"world") == null or EarthWaysEarth.node(lv) == null:
		return []
	zzt = LoadTrace.zz(zzt, "earth_ways.gd interact_candidates:224")
	var lw := ValleyLaw.of(lv.get(&"session"))
	zzt = LoadTrace.zz(zzt, "earth_ways.gd interact_candidates:225")
	if lw != null and lw.serving(slot_of(lv)):
		return []                                 # in the lock-up its own card has the rows
	zzt = LoadTrace.zz(zzt, "earth_ways.gd interact_candidates:227")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "earth_ways.gd interact_candidates:228")
	fallen = ValleyHamlet.of(lv).fallen if lv is LivingValley else null
	zzt = LoadTrace.zz(zzt, "earth_ways.gd interact_candidates:229")
	for nm: String in ["siege", "grave", "cellar", "cache"] + (["fallen"] if fallen != null else []):
		for c: Dictionary in _part(nm).call(&"candidates", lv, pos):
			c["part"] = nm
			c["id"] = "earth_ways:%s:%s" % [nm, String(c.get("ref", ""))]
			c["fixed"] = true
			out.append(c)
	zzt = LoadTrace.zz(zzt, "earth_ways.gd interact_candidates:235")
	return out


func _part(nm: String) -> Object:
	var zzt := Time.get_ticks_usec()
	match nm:
		"siege":
			return siege
		"grave":
			return grave
		"cache":
			return cache
		"cellar":
			return cellar
		"fallen":
			return fallen
	zzt = LoadTrace.zz(zzt, "earth_ways.gd _part:250")
	return null


func interact_prompt(_lv: Node, t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return "[@interact] %s" % String(t.get("words", "")) if String(t.get("words", "")) != "" else ""


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	if _part(String(t.get("part", ""))) == null:
		return false
	zzt = LoadTrace.zz(zzt, "earth_ways.gd use_interact_target:260")
	open(lv, String(t["part"]), t)
	zzt = LoadTrace.zz(zzt, "earth_ways.gd use_interact_target:261")
	return true


## Opens (or refreshes) `part`'s card for the thing `ref`; `notice` is what the last choice came to.
func open(lv: Node, part: String, ref: Dictionary, notice := "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var spec: Dictionary = _part(part).call(&"card", lv, slot_of(lv), ref)
	zzt = LoadTrace.zz(zzt, "earth_ways.gd open:267")
	if spec.is_empty():
		close_card()
		return {}
	zzt = LoadTrace.zz(zzt, "earth_ways.gd open:270")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "EarthWaysCard"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice.bind(weakref(lv)))
		_card.dismissed.connect(_on_dismissed)
	zzt = LoadTrace.zz(zzt, "earth_ways.gd open:276")
	_card_part = part
	zzt = LoadTrace.zz(zzt, "earth_ways.gd open:277")
	_card_ref = ref
	zzt = LoadTrace.zz(zzt, "earth_ways.gd open:278")
	var orch: Variant = lv.get(&"hud_orchestrator")
	zzt = LoadTrace.zz(zzt, "earth_ways.gd open:279")
	_card.bind(orch if orch != null and is_instance_valid(orch) else null, slot_of(lv))
	zzt = LoadTrace.zz(zzt, "earth_ways.gd open:280")
	spec["show_hints"] = true
	zzt = LoadTrace.zz(zzt, "earth_ways.gd open:281")
	if not spec.has("realm_material"):
		spec["realm_material"] = "manuscript"
	zzt = LoadTrace.zz(zzt, "earth_ways.gd open:283")
	if notice != "":
		spec["notice"] = {"title": String(spec.get("title", "")), "text": notice}
	zzt = LoadTrace.zz(zzt, "earth_ways.gd open:285")
	return _card.present(spec)


func close_card() -> void:
	var zzt := Time.get_ticks_usec()
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	zzt = LoadTrace.zz(zzt, "earth_ways.gd close_card:291")
	_card_part = ""


func _on_dismissed() -> void:
	var zzt := Time.get_ticks_usec()
	_card_part = ""


func _on_choice(id: String, lv_ref: WeakRef) -> void:
	var zzt := Time.get_ticks_usec()
	var lv := lv_ref.get_ref() as Node
	zzt = LoadTrace.zz(zzt, "earth_ways.gd _on_choice:300")
	if lv == null or not is_instance_valid(lv) or _card_part == "":
		return
	zzt = LoadTrace.zz(zzt, "earth_ways.gd _on_choice:302")
	var part := _card_part
	zzt = LoadTrace.zz(zzt, "earth_ways.gd _on_choice:303")
	var ref := _card_ref
	zzt = LoadTrace.zz(zzt, "earth_ways.gd _on_choice:304")
	if id == "leave" or id == "":
		close_card()
		return
	zzt = LoadTrace.zz(zzt, "earth_ways.gd _on_choice:307")
	var r: Dictionary = _part(part).call(&"choose", lv, slot_of(lv), ref, id)
	zzt = LoadTrace.zz(zzt, "earth_ways.gd _on_choice:308")
	var line := String(r.get("line", ""))
	zzt = LoadTrace.zz(zzt, "earth_ways.gd _on_choice:309")
	if bool(r.get("close", false)):
		close_card()
		say(lv, line, slot_of(lv))
	else:
		_keep(line)
		open(lv, part, ref, line)


func _keep(line: String) -> void:
	var zzt := Time.get_ticks_usec()
	if line == "":
		return
	zzt = LoadTrace.zz(zzt, "earth_ways.gd _keep:320")
	last_line = line
	zzt = LoadTrace.zz(zzt, "earth_ways.gd _keep:321")
	lines.append(line)
	zzt = LoadTrace.zz(zzt, "earth_ways.gd _keep:322")
	if lines.size() > 24:
		lines.pop_front()


func say(lv: Node, line: String, slot := -1) -> void:
	var zzt := Time.get_ticks_usec()
	if line == "":
		return
	zzt = LoadTrace.zz(zzt, "earth_ways.gd say:329")
	_keep(line)
	zzt = LoadTrace.zz(zzt, "earth_ways.gd say:330")
	if slot >= 0 and slot != slot_of(lv):
		return
	zzt = LoadTrace.zz(zzt, "earth_ways.gd say:332")
	var hud: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "earth_ways.gd say:333")
	if hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", line)


## Puts earth back into `cells`; what cannot be yet (somebody still stands there) is tried again for some seconds.
func close_ground(lv: Node, cells: Array[Vector3i], mat: int) -> void:
	var zzt := Time.get_ticks_usec()
	EarthWaysEarth.fill(lv, -1, cells, mat)
	zzt = LoadTrace.zz(zzt, "earth_ways.gd close_ground:340")
	if EarthWaysEarth.gone(lv, cells) > 0.0:
		_to_close.append([cells, mat, 60])


func _close_on(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var keep: Array = []
	zzt = LoadTrace.zz(zzt, "earth_ways.gd _close_on:346")
	for q: Array in _to_close:
		EarthWaysEarth.fill(lv, -1, q[0] as Array[Vector3i], int(q[1]))
		q[2] = int(q[2]) - 1
		if int(q[2]) > 0 and EarthWaysEarth.gone(lv, q[0] as Array[Vector3i]) > 0.0:
			keep.append(q)
	zzt = LoadTrace.zz(zzt, "earth_ways.gd _close_on:351")
	_to_close = keep


# ------------------------------------------------------------------ the frame

func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_acc += dt
	zzt = LoadTrace.zz(zzt, "earth_ways.gd on_valley_tick:358")
	if _acc < TICK_S:
		return
	zzt = LoadTrace.zz(zzt, "earth_ways.gd on_valley_tick:360")
	_acc = 0.0
	zzt = LoadTrace.zz(zzt, "earth_ways.gd on_valley_tick:361")
	if state(lv) == null or lv.get(&"world") == null or lv.get(&"player_actor") == null:
		return
	zzt = LoadTrace.zz(zzt, "earth_ways.gd on_valley_tick:363")
	var slot := slot_of(lv)
	zzt = LoadTrace.zz(zzt, "earth_ways.gd on_valley_tick:364")
	if not _to_close.is_empty():
		_close_on(lv)
	zzt = LoadTrace.zz(zzt, "earth_ways.gd on_valley_tick:366")
	cell.tick(lv, slot, self)
	zzt = LoadTrace.zz(zzt, "earth_ways.gd on_valley_tick:367")
	siege.tick(lv, slot, self)
	zzt = LoadTrace.zz(zzt, "earth_ways.gd on_valley_tick:368")
	grave.tick(lv, slot, self)
	zzt = LoadTrace.zz(zzt, "earth_ways.gd on_valley_tick:369")
	cache.tick(lv, slot, self)
	zzt = LoadTrace.zz(zzt, "earth_ways.gd on_valley_tick:370")
	cellar.tick(lv, slot, self)
	zzt = LoadTrace.zz(zzt, "earth_ways.gd on_valley_tick:371")
	ditch.tick(lv, slot, self)

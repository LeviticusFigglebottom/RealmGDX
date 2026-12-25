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
	var _qt := ValleyLife.QB()
	var _qr: EarthWays = of_q46(lv)
	ValleyLife.QE("earth_ways.of", _qt)
	return _qr


static func of_q46(lv: Node) -> EarthWays:
	var vl := ValleyLife.of(lv)
	return vl.provider(PROVIDER) as EarthWays if vl != null else null


static func data() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = data_q46()
	ValleyLife.QE("earth_ways.data", _qt)
	return _qr


static func data_q46() -> Dictionary:
	return AiData.load_doc(DATA)


static func cfg(section: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = cfg_q46(section)
	ValleyLife.QE("earth_ways.cfg", _qt)
	return _qr


static func cfg_q46(section: String) -> Dictionary:
	return data().get(section, {}) as Dictionary


static func num(section: String, key: String) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = num_q46(section, key)
	ValleyLife.QE("earth_ways.num", _qt)
	return _qr


static func num_q46(section: String, key: String) -> float:
	return float(cfg(section).get(key, 0.0))


static func word(key: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = word_q46(key)
	ValleyLife.QE("earth_ways.word", _qt)
	return _qr


static func word_q46(key: String) -> String:
	return String(cfg("words").get(key, ""))


static func state(lv: Node) -> EarthWaysSave.State:
	var _qt := ValleyLife.QB()
	var _qr: EarthWaysSave.State = state_q46(lv)
	ValleyLife.QE("earth_ways.state", _qt)
	return _qr


static func state_q46(lv: Node) -> EarthWaysSave.State:
	var s: Variant = lv.get(&"session") if lv != null else null
	return EarthWaysSave.state_of(s as Object) if s is Object else null


static func slot_of(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = slot_of_q46(lv)
	ValleyLife.QE("earth_ways.slot_of", _qt)
	return _qr


static func slot_of_q46(lv: Node) -> int:
	return int(lv.get(&"local_slot"))


static func tick_of(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = tick_of_q46(lv)
	ValleyLife.QE("earth_ways.tick_of", _qt)
	return _qr


static func tick_of_q46(lv: Node) -> int:
	var s: Object = lv.get(&"session")
	var ch: Variant = s.get(&"chronicle") if s != null else null
	return int((ch as Object).call(&"get_tick")) if ch != null else 0


static func minute_of_day(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = minute_of_day_q46(lv)
	ValleyLife.QE("earth_ways.minute_of_day", _qt)
	return _qr


static func minute_of_day_q46(lv: Node) -> int:
	var ll := ValleyLawLife.of(lv)
	return ll.minute_of_day(lv) if ll != null else posmod(tick_of(lv), 1440)


## Hour window [from, to) that may run past midnight.
static func in_hours(minute: int, w: Array) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = in_hours_q46(minute, w)
	ValleyLife.QE("earth_ways.in_hours", _qt)
	return _qr


static func in_hours_q46(minute: int, w: Array) -> bool:
	return w.size() == 2 and AiData.in_window(minute, int(w[0]) * 60, int(w[1]) * 60)


## A chance drawn on this lane's stream; the slot's own counter keeps the draws apart and is saved.
static func draw(lv: Node, slot: int, what: int, p: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = draw_q46(lv, slot, what, p)
	ValleyLife.QE("earth_ways.draw", _qt)
	return _qr


static func draw_q46(lv: Node, slot: int, what: int, p: float) -> bool:
	return RealmRng.draw_chance(_seed(lv), DRAW_ENTITY + slot, STREAM, what * 100000 + _next(lv, slot), 0, p)


static func draw_int(lv: Node, slot: int, what: int, lo: int, hi: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = draw_int_q46(lv, slot, what, lo, hi)
	ValleyLife.QE("earth_ways.draw_int", _qt)
	return _qr


static func draw_int_q46(lv: Node, slot: int, what: int, lo: int, hi: int) -> int:
	return RealmRng.draw_int_range(_seed(lv), DRAW_ENTITY + slot, STREAM, what * 100000 + _next(lv, slot), 0, lo, hi)


static func _seed(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _seed_q46(lv)
	ValleyLife.QE("earth_ways._seed", _qt)
	return _qr


static func _seed_q46(lv: Node) -> int:
	return int((lv.get(&"session") as Object).get(&"world_seed"))


static func _next(lv: Node, slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _next_q46(lv, slot)
	ValleyLife.QE("earth_ways._next", _qt)
	return _qr


static func _next_q46(lv: Node, slot: int) -> int:
	var ss := state(lv).of_slot(slot)
	ss["seq"] = int(ss.get("seq", 0)) + 1
	return int(ss["seq"])


# ------------------------------------------------------------------ tools and the pack

static func ledger(lv: Node) -> ItemLedger:
	var _qt := ValleyLife.QB()
	var _qr: ItemLedger = ledger_q46(lv)
	ValleyLife.QE("earth_ways.ledger", _qt)
	return _qr


static func ledger_q46(lv: Node) -> ItemLedger:
	return ledger_of(lv.get(&"session"))


static func ledger_of(s: Object) -> ItemLedger:
	var _qt := ValleyLife.QB()
	var _qr: ItemLedger = ledger_of_q46(s)
	ValleyLife.QE("earth_ways.ledger_of", _qt)
	return _qr


static func ledger_of_q46(s: Object) -> ItemLedger:
	var m9: Variant = s.get(&"m9_world") if s != null else null
	var led: Variant = (m9 as Object).get(&"item_ledger") if m9 is Object else null
	return led as ItemLedger if led is ItemLedger else null


static func tool_item(led: ItemLedger, slot: int, tool: String) -> ItemModel:
	var _qt := ValleyLife.QB()
	var _qr: ItemModel = tool_item_q46(led, slot, tool)
	ValleyLife.QE("earth_ways.tool_item", _qt)
	return _qr


static func tool_item_q46(led: ItemLedger, slot: int, tool: String) -> ItemModel:
	var thing := String((cfg("tools").get(tool, {}) as Dictionary).get("thing", ""))
	if thing == "" or led == null or not led.is_slot_active(slot):
		return null
	for it: ItemModel in led.list_items(slot):
		if it.base_id == "kit." + thing:
			return it
	return null


## What the slot digs the open ground with: the pick, else the spade, "" with neither.
static func best_tool(lv: Node, slot: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = best_tool_q46(lv, slot)
	ValleyLife.QE("earth_ways.best_tool", _qt)
	return _qr


static func best_tool_q46(lv: Node, slot: int) -> String:
	return tool_in(ledger(lv), slot)


static func tool_in(led: ItemLedger, slot: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = tool_in_q46(led, slot)
	ValleyLife.QE("earth_ways.tool_in", _qt)
	return _qr


static func tool_in_q46(led: ItemLedger, slot: int) -> String:
	for t: String in ["pick", "spade"]:
		if tool_item(led, slot, t) != null:
			return t
	return ""


static func earth_tool(tool: String) -> StringName:
	var _qt := ValleyLife.QB()
	var _qr: StringName = earth_tool_q46(tool)
	ValleyLife.QE("earth_ways.earth_tool", _qt)
	return _qr


static func earth_tool_q46(tool: String) -> StringName:
	return StringName(String((cfg("tools").get(tool, {}) as Dictionary).get("earth", tool)))


## Makes `thing` and puts it in the slot's pack. False when there is no room or no ledger.
static func give_thing(lv: Node, slot: int, thing: String, wealth := "poor") -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = give_thing_q46(lv, slot, thing, wealth)
	ValleyLife.QE("earth_ways.give_thing", _qt)
	return _qr


static func give_thing_q46(lv: Node, slot: int, thing: String, wealth := "poor") -> bool:
	var led := ledger(lv)
	var s: Object = lv.get(&"session")
	if led == null or not led.is_slot_active(slot):
		return false
	var ctx := GearMaker.context(s, int(led.slot_state(slot).get("person_id", 0)), wealth, posmod(tick_of(lv), 100000))
	var it := GearMaker.make(led.data, "kit." + thing, ctx)
	var g := PlayerGear.of(s, slot)
	return it != null and g != null and bool(g.take_new(it, false).get("ok", false))


static func purse(lv: Node, slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = purse_q46(lv, slot)
	ValleyLife.QE("earth_ways.purse", _qt)
	return _qr


static func purse_q46(lv: Node, slot: int) -> int:
	return int(((lv.get(&"session") as Object).get(&"surfaces") as Object).call(&"coin_of", slot))


## Adds (or takes) coin, one purse everywhere. False when the purse is too short.
static func pay(lv: Node, slot: int, cp: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = pay_q46(lv, slot, cp)
	ValleyLife.QE("earth_ways.pay", _qt)
	return _qr


static func pay_q46(lv: Node, slot: int, cp: int) -> bool:
	var s: Object = lv.get(&"session")
	if cp < 0 and purse(lv, slot) < -cp:
		return false
	(s.get(&"surfaces") as Object).call(&"credit_coin", slot, cp)
	var pv: Variant = s.get(&"purse")
	if pv is ValleyPurse:
		(pv as ValleyPurse).reconcile(slot)
	var d: Variant = s.get(&"deeds")
	if d != null:
		(d as Object).call(&"reconcile_purse", slot)
	return true


static func deeds(lv: Node) -> ValleyDeeds:
	var _qt := ValleyLife.QB()
	var _qr: ValleyDeeds = deeds_q46(lv)
	ValleyLife.QE("earth_ways.deeds", _qt)
	return _qr


static func deeds_q46(lv: Node) -> ValleyDeeds:
	return (lv.get(&"session") as Object).get(&"deeds") as ValleyDeeds


static func observers(lv: Node) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = observers_q46(lv)
	ValleyLife.QE("earth_ways.observers", _qt)
	return _qr


static func observers_q46(lv: Node) -> Array:
	var pr: Object = lv.call(&"_deeds_presenter") if lv.has_method(&"_deeds_presenter") else null
	return pr.call(&"observers") if pr != null else []


static func sight(lv: Node) -> Callable:
	var _qt := ValleyLife.QB()
	var _qr: Callable = sight_q46(lv)
	ValleyLife.QE("earth_ways.sight", _qt)
	return _qr


static func sight_q46(lv: Node) -> Callable:
	var pr: Object = lv.call(&"_deeds_presenter") if lv.has_method(&"_deeds_presenter") else null
	return Callable(pr, &"_los") if pr != null else Callable()


static func journal(lv: Node, slot: int, title: String, body: String) -> void:
	var _qt := ValleyLife.QB()
	journal_q46(lv, slot, title, body)
	ValleyLife.QE("earth_ways.journal", _qt)


static func journal_q46(lv: Node, slot: int, title: String, body: String) -> void:
	var surf: Variant = (lv.get(&"session") as Object).get(&"surfaces")
	if surf is ValleySurfaces and (surf as ValleySurfaces).has_player(slot):
		(surf as ValleySurfaces).submit(slot, &"add_journal", {"kind": "deed", "title": title, "body": body})
		(surf as ValleySurfaces).flush()


## The nearest open standing ground to a landmark and an offset, as every other placed thing here finds its own.
static func find_ground(lv: Node, near: String, offset: Array, room := 0.0) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = find_ground_q46(lv, near, offset, room)
	ValleyLife.QE("earth_ways.find_ground", _qt)
	return _qr


static func find_ground_q46(lv: Node, near: String, offset: Array, room := 0.0) -> Vector3:
	var w := lv.get(&"world") as ValleyWorld
	if w == null or w.landscape == null:
		return Vector3.INF
	var at: Variant = w.landscape.landmarks.get(near, null)
	if not (at is Vector3):
		return Vector3.INF
	var want := Vector2((at as Vector3).x + float(offset[0]), (at as Vector3).z + float(offset[1]))
	var gp := ValleyGroundedProps.of(lv)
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
	return Vector3.INF


# ------------------------------------------------------------------ the interact key

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q46(lv, pos, _fwd)
	ValleyLife.QE("earth_ways.interact_candidates", _qt)
	return _qr


func interact_candidates_q46(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	if state(lv) == null or lv.get(&"world") == null or EarthWaysEarth.node(lv) == null:
		return []
	var lw := ValleyLaw.of(lv.get(&"session"))
	if lw != null and lw.serving(slot_of(lv)):
		return []                                 # in the lock-up its own card has the rows
	var out: Array = []
	fallen = ValleyHamlet.of(lv).fallen if lv is LivingValley else null
	for nm: String in ["siege", "grave", "cellar", "cache"] + (["fallen"] if fallen != null else []):
		for c: Dictionary in _part(nm).call(&"candidates", lv, pos):
			c["part"] = nm
			c["id"] = "earth_ways:%s:%s" % [nm, String(c.get("ref", ""))]
			c["fixed"] = true
			out.append(c)
	return out


func _part(nm: String) -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = _part_q46(nm)
	ValleyLife.QE("earth_ways._part", _qt)
	return _qr


func _part_q46(nm: String) -> Object:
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
	return null


func interact_prompt(_lv: Node, t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = interact_prompt_q46(_lv, t)
	ValleyLife.QE("earth_ways.interact_prompt", _qt)
	return _qr


func interact_prompt_q46(_lv: Node, t: Dictionary) -> String:
	return "[@interact] %s" % String(t.get("words", "")) if String(t.get("words", "")) != "" else ""


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q46(lv, t)
	ValleyLife.QE("earth_ways.use_interact_target", _qt)
	return _qr


func use_interact_target_q46(lv: Node, t: Dictionary) -> bool:
	if _part(String(t.get("part", ""))) == null:
		return false
	open(lv, String(t["part"]), t)
	return true


## Opens (or refreshes) `part`'s card for the thing `ref`; `notice` is what the last choice came to.
func open(lv: Node, part: String, ref: Dictionary, notice := "") -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_q46(lv, part, ref, notice)
	ValleyLife.QE("earth_ways.open", _qt)
	return _qr


func open_q46(lv: Node, part: String, ref: Dictionary, notice := "") -> Dictionary:
	var spec: Dictionary = _part(part).call(&"card", lv, slot_of(lv), ref)
	if spec.is_empty():
		close_card()
		return {}
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "EarthWaysCard"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice.bind(weakref(lv)))
		_card.dismissed.connect(_on_dismissed)
	_card_part = part
	_card_ref = ref
	var orch: Variant = lv.get(&"hud_orchestrator")
	_card.bind(orch if orch != null and is_instance_valid(orch) else null, slot_of(lv))
	spec["show_hints"] = true
	if not spec.has("realm_material"):
		spec["realm_material"] = "manuscript"
	if notice != "":
		spec["notice"] = {"title": String(spec.get("title", "")), "text": notice}
	return _card.present(spec)


func close_card() -> void:
	var _qt := ValleyLife.QB()
	close_card_q46()
	ValleyLife.QE("earth_ways.close_card", _qt)


func close_card_q46() -> void:
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	_card_part = ""


func _on_dismissed() -> void:
	var _qt := ValleyLife.QB()
	_on_dismissed_q46()
	ValleyLife.QE("earth_ways._on_dismissed", _qt)


func _on_dismissed_q46() -> void:
	_card_part = ""


func _on_choice(id: String, lv_ref: WeakRef) -> void:
	var _qt := ValleyLife.QB()
	_on_choice_q46(id, lv_ref)
	ValleyLife.QE("earth_ways._on_choice", _qt)


func _on_choice_q46(id: String, lv_ref: WeakRef) -> void:
	var lv := lv_ref.get_ref() as Node
	if lv == null or not is_instance_valid(lv) or _card_part == "":
		return
	var part := _card_part
	var ref := _card_ref
	if id == "leave" or id == "":
		close_card()
		return
	var r: Dictionary = _part(part).call(&"choose", lv, slot_of(lv), ref, id)
	var line := String(r.get("line", ""))
	if bool(r.get("close", false)):
		close_card()
		say(lv, line, slot_of(lv))
	else:
		_keep(line)
		open(lv, part, ref, line)


func _keep(line: String) -> void:
	var _qt := ValleyLife.QB()
	_keep_q46(line)
	ValleyLife.QE("earth_ways._keep", _qt)


func _keep_q46(line: String) -> void:
	if line == "":
		return
	last_line = line
	lines.append(line)
	if lines.size() > 24:
		lines.pop_front()


func say(lv: Node, line: String, slot := -1) -> void:
	var _qt := ValleyLife.QB()
	say_q46(lv, line, slot)
	ValleyLife.QE("earth_ways.say", _qt)


func say_q46(lv: Node, line: String, slot := -1) -> void:
	if line == "":
		return
	_keep(line)
	if slot >= 0 and slot != slot_of(lv):
		return
	var hud: Variant = lv.get(&"hud")
	if hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", line)


## Puts earth back into `cells`; what cannot be yet (somebody still stands there) is tried again for some seconds.
func close_ground(lv: Node, cells: Array[Vector3i], mat: int) -> void:
	var _qt := ValleyLife.QB()
	close_ground_q46(lv, cells, mat)
	ValleyLife.QE("earth_ways.close_ground", _qt)


func close_ground_q46(lv: Node, cells: Array[Vector3i], mat: int) -> void:
	EarthWaysEarth.fill(lv, -1, cells, mat)
	if EarthWaysEarth.gone(lv, cells) > 0.0:
		_to_close.append([cells, mat, 60])


func _close_on(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_close_on_q46(lv)
	ValleyLife.QE("earth_ways._close_on", _qt)


func _close_on_q46(lv: Node) -> void:
	var keep: Array = []
	for q: Array in _to_close:
		EarthWaysEarth.fill(lv, -1, q[0] as Array[Vector3i], int(q[1]))
		q[2] = int(q[2]) - 1
		if int(q[2]) > 0 and EarthWaysEarth.gone(lv, q[0] as Array[Vector3i]) > 0.0:
			keep.append(q)
	_to_close = keep


# ------------------------------------------------------------------ the frame

func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q46(lv, dt)
	ValleyLife.QE("earth_ways.on_valley_tick", _qt)


func on_valley_tick_q46(lv: Node, dt: float) -> void:
	_acc += dt
	if _acc < TICK_S:
		return
	_acc = 0.0
	if state(lv) == null or lv.get(&"world") == null or lv.get(&"player_actor") == null:
		return
	var slot := slot_of(lv)
	if not _to_close.is_empty():
		_close_on(lv)
	cell.tick(lv, slot, self)
	siege.tick(lv, slot, self)
	grave.tick(lv, slot, self)
	cache.tick(lv, slot, self)
	cellar.tick(lv, slot, self)
	ditch.tick(lv, slot, self)

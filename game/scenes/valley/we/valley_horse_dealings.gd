class_name ValleyHorseDealings
extends RefCounted
## Horses as goods in the walked valley (cloud WE, docs/cloud/we/horse.md; spec row A17): a ValleyLife provider, so all of it is on the
## ordinary interact key and the ordinary cards. What is remembered is HorseBook's (per slot, saved with the horses);
## the horses themselves are ValleyMounts' bodies; numbers and words are HorseStock's.
##   - Horses that belong to somebody stand at a rail of their own. The prompt names the owner, the card says who is near
##     enough to see, and riding off is a Theft deed (ValleyDeeds.record: witnesses, the hood, the watch and the court are
##     the town's own law, ValleyLaw; there is no second one). Her owner misses her, asks aloud and in talk, offers
##     something for her, and knows her under the player by her coat, as far as the light and the weather let anyone
##     see (WeatherActs.sight). Ways out: her own rail, her owner's hand, a price, the hooded man, or another road.
##   - The player's own horse left loose at night, out of the town, in a lawless time, may be led off: never without a
##     sign first, never out of a stall. Prints, the stablemaster, the inn and the market say where; the whistle is
##     answered; she is had back by coin, by word, by night or by force, and after some days the stablemaster has her.
##   - Saddlebags: an ItemLedger container that goes where she goes.

const TICK_S := 0.5
const RAIL_PROP := "hitching_rail"
const NEAR_M := 6.0
const ROWS := 6
const E := preload("res://people/people_enums.gd")
const Witness := preload("res://people/crime_witness.gd")

var _card: InteractionCardPresenter = null
var _kind := ""
var _hid := ""
var _page := 0
var _acc := 0.0
var _said: Dictionary = {}           # horse -> the game minute her owner last cried out at a face he could not name
var _known: Dictionary = {}          # "slot:horse" -> true: her loss was told this sitting
var _den: StandIns = null
var _den_key := ""
var _fight := ""                     # the fighter who has her rope in his hand
var last_line := ""
var _away := false                    # he is in another town (AwayTown), and they are not there
var last_take: Dictionary = {}       # tests: the last deed
var steal_chance := -1.0             # tests: >= 0 takes the place of the rule's chance


static func of(lv: Node) -> ValleyHorseDealings:
	var zzt := Time.get_ticks_usec()
	var vl := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd of:41")
	return vl.provider("horses") as ValleyHorseDealings if vl != null else null


func book(lv: Node) -> HorseBook:
	var zzt := Time.get_ticks_usec()
	return HorseBook.of(lv.get(&"session") as Object)


static func mounts(lv: Node) -> ValleyMounts:
	var zzt := Time.get_ticks_usec()
	return lv.get_node_or_null(NodePath(ValleyMounts.NODE_NAME)) as ValleyMounts


static func _slot(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return int(lv.get(&"local_slot"))


static func _law(lv: Node) -> ValleyLaw:
	var zzt := Time.get_ticks_usec()
	return ValleyLaw.of(lv.get(&"session") as Object)


static func _now(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var lw := _law(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _now:62")
	return lw.now_tick() if lw != null else 0


static func _deeds(lv: Node) -> ValleyDeeds:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _deeds:67")
	return s.get(&"deeds") as ValleyDeeds if s != null else null


static func _flat(a: Vector3, b: Vector3) -> float:
	var zzt := Time.get_ticks_usec()
	return Vector2(a.x - b.x, a.z - b.z).length()


static func _residents(lv: Node) -> ValleyResidents:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _residents:76")
	if ai == null or not is_instance_valid(ai):
		return null
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _residents:78")
	return (ai as Object).get(&"residents") as ValleyResidents


static func _minute(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var r := _residents(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _minute:83")
	return r.clock.minute_of_day() if r != null and r.clock != null else posmod(_now(lv), 1440)


## The owner's name as the town says it ("" when nobody of that key lives here).
func owner_name(lv: Node, hid: String, first := false) -> String:
	var zzt := Time.get_ticks_usec()
	var d := _deeds(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd owner_name:89")
	var key := String(HorseStock.horse(hid).get("owner", ""))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd owner_name:90")
	if d == null or key == "":
		return ""
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd owner_name:92")
	var id := d.person_by_key(key)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd owner_name:93")
	return "" if id == 0 else String(d.store.first_name(id) if first else d.store.display_name(id))


func vars(lv: Node, hid: String, more: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var v := HorseStock.vars_of(hid)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd vars:98")
	v["owner"] = owner_name(lv, hid)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd vars:99")
	v["first"] = owner_name(lv, hid, true)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd vars:100")
	v.merge(more, true)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd vars:101")
	return v


func _say(lv: Node, line: String, long := false) -> void:
	var zzt := Time.get_ticks_usec()
	if line == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _say:107")
	last_line = line
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _say:108")
	var hud: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _say:109")
	if hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", line, 7.0 if long else 4.5)


static func _journal(lv: Node, title: String, body: String) -> void:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _journal:115")
	var surf: ValleySurfaces = s.get(&"surfaces") as ValleySurfaces if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _journal:116")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _journal:117")
	if surf != null and surf.has_player(slot):
		surf.submit(slot, &"add_journal", {kind = &"deed", title = title, body = body})
		surf.flush()


# ------------------------------------------------------------------ the rails (ValleyMounts.build)

## Sets each owned horse at a rail of her own on the ground of this world, once per world.
func build(lv: Node, vm: ValleyMounts) -> void:
	var zzt := Time.get_ticks_usec()
	_den = null
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd build:127")
	_den_key = ""
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd build:128")
	_fight = ""
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd build:129")
	vm.rails.clear()
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd build:130")
	var gp := ValleyGroundedProps.of(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd build:131")
	if gp.world != vm.world:
		return
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd build:133")
	for hid: String in HorseStock.ids("owned"):
		var r: Dictionary = HorseStock.horse(hid).get("rail", {})
		var w: Array = r.get("want", [0.0, 0.0])
		var rec := gp._place({"id": RAIL_PROP, "kind": "rail", "mech": hid, "prop": RAIL_PROP, "want": Vector2(float(w[0]), float(w[1])),
			"search": float(r.get("search", 12.0)), "face": "road", "road_min": float(r.get("road_min", 1.2))})
		if rec.is_empty():
			push_warning("ValleyHorseDealings: no ground for %s's rail near %s" % [hid, w])
			continue
		var xf := Transform3D(Basis(Vector3.UP, float(rec["yaw"])), rec["pos"])
		var fp: Rect2 = rec["footprint"]
		var c := xf * Vector3(fp.get_center().x, 0.0, fp.get_center().y)
		gp._keep.append(Vector3(c.x, c.z, fp.size.length() * 0.5 + 0.3))
		var mk: Array = (AiVoxelModels.model(RAIL_PROP).get("markers", {}) as Dictionary).get("horse", [0, 0, 24])
		var at := xf * (Vector3(float(mk[0]), 0.0, float(mk[2])) / 16.0)
		# She stands before it with her head over the rail.
		vm.rails[hid] = {"pos": rec["pos"], "yaw": wrapf(float(rec["yaw"]) + PI, -PI, PI), "stand": at, "use": rec["use"]}
		var body := PropSolids.body([{"model": RAIL_PROP, "xf": Transform3D.IDENTITY}], 1.0, "Rail_" + hid)
		if body != null:
			body.transform = xf
			vm.add_child(body)
		if vm.visuals:
			var me := AiVoxelModels.mesh(RAIL_PROP)
			if me != null:
				var mi := MeshInstance3D.new()
				mi.name = "Prop_rail_" + hid
				mi.mesh = me
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.transform = xf
				vm.add_child(mi)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd build:162")
	settle(lv, vm, _slot(lv))


## Puts every horse of the book where the book says she is: home at her rail, sold away, or held by the man who took her. After a
## load as after a deed.
func settle(lv: Node, vm: ValleyMounts, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd settle:169")
	if b == null or vm.terrain == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd settle:171")
	_away = AwayTown.is_away(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd settle:172")
	for hid: String in vm.rails:
		if (vm.owned.get(slot, {}) as Dictionary).has(hid):
			continue
		var hb := vm.body(slot, hid)
		# In another town her owner is at home, and so is she; one he took and rode there is with him.
		var st := String(b.other(slot, hid)["st"])
		var home := st != "sold" and not (st == "home" and AwayTown.is_away(lv))
		vm.show_horse(hb, home)
		if home:
			_at_rail(vm, hid, hb)
		else:
			hb.mode = &"idle"                # sold away, or in the other town: she must not count as one that stands in the stable
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd settle:184")
	var t := b.theft(slot)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd settle:185")
	if not t.is_empty() and not bool(t["found"]):
		_at_den(vm, slot, t)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd settle:187")
	for hid2: Variant in (vm.owned.get(slot, {}) as Dictionary):
		_weigh(lv, slot, String(hid2))


func _at_rail(vm: ValleyMounts, hid: String, hb: HorseBody) -> void:
	var zzt := Time.get_ticks_usec()
	hb.owner_slot = -1
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _at_rail:193")
	hb.mode = &"idle"
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _at_rail:194")
	hb.stamina = MountData.rf("stamina_max", 100.0)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _at_rail:195")
	hb.place(vm.rails[hid]["stand"], float(vm.rails[hid]["yaw"]))


func _at_den(vm: ValleyMounts, slot: int, t: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var hb := vm.body(slot, String(t["horse"]))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _at_den:200")
	var d: Array = t["den"]
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _at_den:201")
	vm.show_horse(hb, true)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _at_den:202")
	hb.mode = &"idle"
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _at_den:203")
	hb.place(Vector3(float(d[0]), 0.0, float(d[1])), 0.0)


# ------------------------------------------------------------------ the interact key

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var vm := mounts(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd interact_candidates:210")
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd interact_candidates:211")
	if vm == null or b == null or vm.terrain == null or AwayTown.is_away(lv):      # the home town's horses stand there, not on another town's ground
		return []
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd interact_candidates:213")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd interact_candidates:214")
	if vm.is_mounted(slot):
		return []
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd interact_candidates:216")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd interact_candidates:217")
	for hid: String in vm.rails:
		var o := b.other(slot, hid)
		if owner_name(lv, hid) == "" or _his_own(vm, slot, hid) or AwayTown.is_away(lv):
			continue                                 # (in another town: her rail and her owner are at home)
		if String(o["st"]) == "home":
			var hb := vm.body(slot, hid)
			if _flat(hb.global_position, pos) <= NEAR_M:
				var f := hb.forward() * HorseBody.BODY_HALF
				var q := Geometry3D.get_closest_point_to_segment(pos, hb.global_position - f, hb.global_position + f)
				out.append({"id": "horses:" + hid, "pos": Vector3(q.x, pos.y, q.z), "reach": 1.9, "fixed": true, "what": "untie", "horse": hid})
		elif String(o["st"]) == "taken":
			var rail: Vector3 = vm.rails[hid]["pos"]
			if _flat(rail, pos) <= NEAR_M and _flat(vm.body(slot, hid).global_position, rail) <= HorseStock.rule("taking", "rail_m", 9.0):
				out.append({"id": "horses:rail:" + hid, "pos": Vector3(rail.x, pos.y, rail.z), "reach": 2.2, "fixed": true, "what": "tie_back", "horse": hid})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd interact_candidates:231")
	var t := b.theft(slot)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd interact_candidates:232")
	if not t.is_empty() and not bool(t["found"]):
		var hid2 := String(t["horse"])
		var at: Array = t["at"]
		var spot := Vector3(float(at[0]), pos.y, float(at[1]))
		if bool(t["told"]) and _flat(spot, pos) <= NEAR_M:
			out.append({"id": "horses:tracks", "pos": spot, "reach": 3.0, "fixed": true, "what": "tracks", "horse": hid2})
		var den: Array = t["den"]
		var dp := Vector3(float(den[0]), pos.y, float(den[1]))
		if _fight == "" and _flat(dp, pos) <= NEAR_M:
			out.append({"id": "horses:den", "pos": dp, "reach": HorseStock.rule("stolen", "den_reach_m", 3.2), "fixed": true, "what": "den", "horse": hid2})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd interact_candidates:242")
	return out


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return "[@interact] " + HorseStock.word("horse", String(t.get("what", "")), vars(lv, String(t.get("horse", ""))))


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var hid := String(t.get("horse", ""))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd use_interact_target:251")
	match String(t.get("what", "")):
		"untie":
			open_take(lv, hid)
		"tie_back":
			give_back(lv, _slot(lv), hid, "tied")
		"tracks":
			open_tracks(lv)
		"den":
			open_den(lv)
		_:
			return false
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd use_interact_target:262")
	return true


# ------------------------------------------------------------------ cards

func _present(lv: Node, kind: String, hid: String, spec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "HorseCardPresenter"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice.bind(weakref(lv)))
		_card.dismissed.connect(_on_dismissed.bind(weakref(lv)))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _present:274")
	_kind = kind
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _present:275")
	_hid = hid
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _present:276")
	var orch: Variant = lv.get(&"hud_orchestrator")
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _present:277")
	_card.bind(orch if orch != null and is_instance_valid(orch) else null, _slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _present:278")
	spec["show_hints"] = true
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _present:279")
	spec["realm_material"] = "forge_iron"
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _present:280")
	var r := _card.present(spec)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _present:281")
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _present:283")
	return r


func _on_dismissed(lv_ref: WeakRef) -> void:
	var zzt := Time.get_ticks_usec()
	var lv: Node = lv_ref.get_ref() as Node
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _on_dismissed:288")
	if lv != null and is_instance_valid(lv) and lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func close_card() -> void:
	var zzt := Time.get_ticks_usec()
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd close_card:295")
	_kind = ""


func card_kind() -> String:
	var zzt := Time.get_ticks_usec()
	return _kind if _card != null and is_instance_valid(_card) and _card.is_open() else ""


func _on_choice(id: String, lv_ref: WeakRef) -> void:
	var zzt := Time.get_ticks_usec()
	var lv: Node = lv_ref.get_ref() as Node
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _on_choice:304")
	if lv != null and is_instance_valid(lv):
		choose(lv, id)


## What the open card's button does (the buttons call this).
func choose(lv: Node, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var kind := _kind
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd choose:311")
	var hid := _hid
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd choose:312")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd choose:313")
	if kind == "bags" and id != "leave":
		var r := _bag_choice(lv, slot, hid, id)
		_say(lv, String(r.get("line", "")))
		open_bags(lv, slot, hid)
		return r
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd choose:318")
	close_card()
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd choose:319")
	match kind:
		"take":
			if id == "ride":
				return take(lv, slot, hid)
		"den":
			return _den_choice(lv, slot, id)
		"sale":
			var vm := mounts(lv)
			if id.begins_with("buy:"):
				var r2 := buy(lv, slot, id.trim_prefix("buy:"))
				_say(lv, String(r2.get("line", "")))
				return r2
			if id == "back":
				vm.open_stable_card(slot)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd choose:333")
	return {"ok": id != "", "choice": id}


# ------------------------------------------------------------------ another's horse

## How many people out of doors stand where the deed could be seen: within the witness rule's reach (CrimeWitness), as
## far as this light and weather let anyone see, with a clear line.
func eyes_on(lv: Node, at: Vector3) -> int:
	var zzt := Time.get_ticks_usec()
	var pr: Object = lv.call(&"_deeds_presenter") if lv.has_method(&"_deeds_presenter") else null
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd eyes_on:342")
	if pr == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd eyes_on:344")
	var reach := 18.0 * WeatherActs.sight(lv, float(_minute(lv)))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd eyes_on:345")
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd eyes_on:346")
	for o: Dictionary in pr.call(&"observers"):
		var p: Vector3 = o["pos"]
		if p.distance_to(at) <= reach and bool(pr.call(&"_los", p, at + Vector3(0.0, 1.2, 0.0))):
			n += 1
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd eyes_on:350")
	return n


func open_take(lv: Node, hid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var v := vars(lv, hid, {"price": VoiceWords.money(int(HorseStock.horse(hid).get("price_cp", 0)))})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_take:355")
	var n := eyes_on(lv, mounts(lv).body(_slot(lv), hid).global_position)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_take:356")
	var facts: Array = [{"k": HorseStock.word("take", "whose"), "v": v["owner"]}, {"k": HorseStock.word("take", "worth"), "v": v["price"]}]
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_take:357")
	facts.append_array(HorseStock.facts(hid))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_take:358")
	facts.append({"k": HorseStock.word("take", "eyes"),
		"v": HorseStock.word("take", "eyes_none" if n == 0 else ("eyes_one" if n == 1 else "eyes_many"), {"n": n})})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_take:360")
	return _present(lv, "take", hid, {"title": HorseStock.word("take", "title", v), "subtitle": HorseStock.word("take", "subtitle", v),
		"body": HorseStock.word("take", "body", v), "facts": facts, "choices": [
			{"id": "ride", "text": HorseStock.word("take", "ride"), "hint": HorseStock.word("take", "ride_hint"), "enabled": true},
			{"id": "leave", "text": HorseStock.word("take", "leave"), "hint": "", "enabled": true}]})


## One of the rails' horses that he has paid for: nobody can steal her from himself.
static func _his_own(vm: ValleyMounts, slot: int, hid: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var mine: Dictionary = vm.owned.get(slot, {})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _his_own:369")
	return mine.has(hid) and String(mine[hid]) != ValleyMounts.TAKEN


## A journey was opened in the same valley: what was cried out in the one before counts for nothing.
func on_loaded(_lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	_said.clear()
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd on_loaded:375")
	_known.clear()
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd on_loaded:376")
	_fight = ""


## The deed: Theft from her owner, before whoever sees it; then he is up and away on her.
func take(lv: Node, slot: int, hid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var vm := mounts(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd take:382")
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd take:383")
	var d := _deeds(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd take:384")
	var o := b.other(slot, hid)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd take:385")
	if d == null or String(o["st"]) != "home" or vm.is_mounted(slot) or _his_own(vm, slot, hid):
		return {"ok": false, "error": "not_here"}
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd take:387")
	var rec := _deed(lv, slot, hid, vm.body(slot, hid).global_position)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd take:388")
	var ow := d.person_by_key(String(HorseStock.horse(hid)["owner"]))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd take:389")
	var named := bool(rec.get("identified", true))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd take:390")
	b.set_other(slot, hid, {"st": "taken", "ev": int(rec.get("event", 0)), "tick": _now(lv), "named": named, "asked": -1,
		"known": named and not (d.store.info_row(ow, int(rec.get("event", 0))) as Dictionary).is_empty(), "times": int(o["times"]), "paid": bool(o["paid"])})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd take:392")
	if not vm.owned.has(slot):
		vm.owned[slot] = {}
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd take:394")
	(vm.owned[slot] as Dictionary)[hid] = ValleyMounts.TAKEN
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd take:395")
	vm.body(slot, hid).owner_slot = slot
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd take:396")
	vm.mount(slot, hid)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd take:397")
	b.st(slot)["active"] = hid
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd take:398")
	var v := vars(lv, hid)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd take:399")
	_say(lv, HorseStock.word("take", "unseen" if (rec.get("witnesses", []) as Array).is_empty() else "seen", v))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd take:400")
	_journal(lv, HorseStock.word("take", "journal"), HorseStock.word("take", "journal_body", v))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd take:401")
	last_take = rec
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd take:402")
	return {"ok": true, "rec": rec}


## One Theft of `hid` on the town's own law, by whoever sees it now. An owner who does not see it has no name for the watch.
func _deed(lv: Node, slot: int, hid: String, at: Vector3) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d := _deeds(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _deed:408")
	var pr: Object = lv.call(&"_deeds_presenter")
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _deed:409")
	var ow := d.person_by_key(String(HorseStock.horse(hid)["owner"]))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _deed:410")
	var obs: Array = pr.call(&"observers")
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _deed:411")
	var los := Callable(pr, &"_los")
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _deed:412")
	var chest := at + Vector3(0.0, 1.2, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _deed:413")
	var hers := obs.filter(func(r: Dictionary) -> bool: return int(r.get("id", 0)) == ow)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _deed:414")
	var saw := not Witness.witnesses(d.ensure(), d.join_slot(slot), 0, chest, hers, los).is_empty()
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _deed:415")
	return d.record(slot, &"Theft", {"victim": ow, "pos": chest, "observers": obs, "los": los, "subkind": "horse",
		"magnitude": HorseStock.rule("taking", "magnitude", 1.5), "place_key": "market", "flags": 0 if saw else E.DF_UNSEEN_BY_VICTIM})


## She goes home. how: tied (at her rail), given (into her owner's hand), kept (paid for), watch, led (found alone).
func give_back(lv: Node, slot: int, hid: String, how: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var vm := mounts(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd give_back:422")
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd give_back:423")
	var o := b.other(slot, hid).duplicate()
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd give_back:424")
	if String(o["st"]) != "taken":
		return {"ok": false, "error": "not_taken"}
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd give_back:426")
	if String(vm.riding.get(slot, "")) == hid:
		vm.dismount(slot, true)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd give_back:428")
	(vm.owned.get(slot, {}) as Dictionary).erase(hid)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd give_back:429")
	if how == "tied" or how == "given":
		var lw := _law(lv)
		if lw != null:
			lw.forgive(slot, int(o["ev"]))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd give_back:433")
	o["st"] = "home"
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd give_back:434")
	o["known"] = false
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd give_back:435")
	o["times"] = int(o["times"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd give_back:436")
	o["asked"] = -1
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd give_back:437")
	b.set_other(slot, hid, o)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd give_back:438")
	if String(b.st(slot)["active"]) == hid:
		b.st(slot)["active"] = ""
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd give_back:440")
	_at_rail(vm, hid, vm.body(slot, hid))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd give_back:441")
	var key := {"tied": "tied", "given": "settled", "watch": "watch", "led": "took_home"}.get(how, "settled") as String
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd give_back:442")
	_say(lv, HorseStock.word("owner", key, vars(lv, hid)))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd give_back:443")
	if how != "led":
		_journal(lv, HorseStock.word("take", "journal"), HorseStock.word("owner", "settled", vars(lv, hid)))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd give_back:445")
	return {"ok": true, "how": how}


# ------------------------------------------------------------------ the owner's talk (ValleyTalk)

func _taken_from(lv: Node, slot: int, key: String) -> String:
	var zzt := Time.get_ticks_usec()
	for hid: String in HorseStock.ids("owned"):
		if String(HorseStock.horse(hid)["owner"]) == key and String(book(lv).other(slot, hid)["st"]) == "taken":
			return hid
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _taken_from:454")
	return ""


## The owner's rows when one is spoken to, and what is asked of the inn and the market when his own horse is gone.
func decorate_talk(lv: Node, slot: int, key: String, npc: int, resp: Dictionary, opening: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if npc == 0 or bool(resp.get("closed", false)) or book(lv) == null:
		return resp
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd decorate_talk:461")
	for r: Variant in (resp.get("menu", []) as Array):
		if String((r as Dictionary).get("id", "")).begins_with("horse:"):
			return resp
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd decorate_talk:464")
	var rows: Array = []
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd decorate_talk:465")
	var hid := _taken_from(lv, slot, key)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd decorate_talk:466")
	if hid != "":
		var o := book(lv).other(slot, hid)
		var v := vars(lv, hid, {"n": VoiceWords.money(reward(hid))})
		var missed := bool(o["known"]) or _now(lv) - int(o["tick"]) >= int(HorseStock.rule("taking", "notice_min", 45))
		if missed and opening:
			var lines: Array = resp.get("lines", [])
			lines.append({"who": npc, "text": HorseStock.word("owner", "open_know" if bool(o["known"]) else ("open_ask_again" if bool(o["paid"]) else "open_ask"), v), "kind": "horse"})
			resp["lines"] = lines
		if missed:
			var near := _is_near(lv, slot, hid)
			if near:
				rows.append({"id": "horse:give", "label": HorseStock.word("owner", "give_know" if bool(o["known"]) else "give", v)})
			else:
				rows.append({"id": "horse:bring", "label": HorseStock.word("owner", "bring", v)})
			if bool(o["known"]):
				rows.append({"id": "horse:keep", "label": HorseStock.word("owner", "keep", {"n": VoiceWords.money(keep_price(hid))})})
			else:
				rows.append({"id": "horse:deny", "label": HorseStock.word("owner", "deny", v)})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd decorate_talk:484")
	var t := book(lv).theft(slot)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd decorate_talk:485")
	if not t.is_empty() and bool(t["told"]) and not bool(t["found"]) and _hears(lv, npc) != "":
		rows.append({"id": "horse:word", "label": HorseStock.word("word", "row")})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd decorate_talk:487")
	if rows.is_empty():
		return resp
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd decorate_talk:489")
	var m: Array = (resp.get("menu", []) as Array).duplicate()
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd decorate_talk:490")
	for i in rows.size():
		m.insert(i, rows[i])
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd decorate_talk:492")
	resp["menu"] = m
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd decorate_talk:493")
	return resp


## Who hears of a stolen horse, by trade: the inn, or the market ("" for anybody else).
func _hears(lv: Node, npc: int) -> String:
	var zzt := Time.get_ticks_usec()
	var job := String((_deeds(lv).store.extra as Dictionary).get(npc, {}).get("job", ""))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _hears:499")
	return "inn" if job == "innkeeper" else ("market" if job in ["merchant", "broker", "caravaner", "weaver"] else "")


static func reward(hid: String) -> int:
	var zzt := Time.get_ticks_usec()
	return roundi(float(HorseStock.horse(hid).get("price_cp", 0)) * HorseStock.rule("taking", "reward_share", 0.12))


static func keep_price(hid: String) -> int:
	var zzt := Time.get_ticks_usec()
	return roundi(float(HorseStock.horse(hid).get("price_cp", 0)) * HorseStock.rule("taking", "buy_share", 1.2))


func _is_near(lv: Node, slot: int, hid: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var a := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _is_near:512")
	return a != null and _flat(a.global_position, mounts(lv).body(slot, hid).global_position) <= HorseStock.rule("taking", "lead_m", 30.0)


## The answer to a "horse:" row: {line, back: bool} (`back`: the matter is over).
func talk_answer(lv: Node, slot: int, key: String, npc: int, choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if choice == "horse:word":
		return {"line": word_of(lv, slot, _hears(lv, npc))}
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd talk_answer:519")
	var hid := _taken_from(lv, slot, key)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd talk_answer:520")
	if hid == "":
		return {"line": ""}
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd talk_answer:522")
	var o := book(lv).other(slot, hid)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd talk_answer:523")
	var lw := _law(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd talk_answer:524")
	match choice:
		"horse:give":
			if not _is_near(lv, slot, hid):
				return {"line": HorseStock.word("owner", "r_bring", vars(lv, hid))}
			var pays := not bool(o["known"]) and not bool(o["paid"])
			give_back(lv, slot, hid, "given")
			if pays:
				var row := book(lv).other(slot, hid).duplicate()
				row["paid"] = true
				book(lv).set_other(slot, hid, row)
				lw.pay(slot, reward(hid))
				return {"line": HorseStock.word("owner", "r_reward", vars(lv, hid, {"n": VoiceWords.money(reward(hid))})), "paid": reward(hid)}
			return {"line": HorseStock.word("owner", "r_know" if bool(o["known"]) else "r_back", vars(lv, hid))}
		"horse:keep":
			var price := keep_price(hid)
			if lw.purse(slot) < price:
				return {"line": HorseStock.word("owner", "r_short", vars(lv, hid))}
			lw.pay(slot, -price)
			lw.forgive(slot, int(o["ev"]))
			(mounts(lv).owned[slot] as Dictionary)[hid] = "bought"
			(book(lv).st(slot)["others"] as Dictionary).erase(hid)
			return {"line": HorseStock.word("owner", "r_keep", vars(lv, hid)), "paid": -price}
		"horse:bring":
			return {"line": HorseStock.word("owner", "r_bring", vars(lv, hid))}
		"horse:deny":
			return {"line": HorseStock.word("owner", "r_deny", vars(lv, hid))}
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd talk_answer:550")
	return {"line": ""}


# ------------------------------------------------------------------ the hooded man (ValleyLawLife's card)

func fence_rows(lv: Node, slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd fence_rows:557")
	var vm := mounts(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd fence_rows:558")
	if vm == null or book(lv) == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd fence_rows:560")
	for hid: Variant in (vm.owned.get(slot, {}) as Dictionary):
		if String(vm.owned[slot][hid]) == ValleyMounts.TAKEN:
			var near := _is_near(lv, slot, String(hid))
			out.append({"id": "horse_sell:" + String(hid), "text": HorseStock.word("fence", "row", vars(lv, String(hid))), "enabled": near,
				"hint": HorseStock.word("fence", "row_hint", {"n": VoiceWords.money(fence_quote(lv, slot, String(hid)))}) if near else HorseStock.word("fence", "far")})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd fence_rows:565")
	return out


static func _as_goods(hid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"item_id": hid, "name": String(HorseStock.horse(hid).get("name", hid)), "base_value_cp": int(HorseStock.horse(hid).get("price_cp", 0)),
		"stolen": true, "notoriety": HorseStock.rule("taking", "fence_notoriety", 0.6)}


func fence_quote(lv: Node, slot: int, hid: String) -> int:
	var zzt := Time.get_ticks_usec()
	var lw := _law(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd fence_quote:575")
	var c := lw.cc(slot)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd fence_quote:576")
	var g := _as_goods(hid)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd fence_quote:577")
	return lw.fence_pay(slot, int(c.underworld.quote_fence_value(slot, ValleyLaw.SYNDICATE, int(g["base_value_cp"]), float(g["notoriety"])).get("buy_payout_cp", 0))) if c != null else 0


## He buys her as he buys any stolen goods (UnderworldSim.fence_goods: his cut, his heat, his lockdown).
func fence_sell(lv: Node, slot: int, hid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var vm := mounts(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd fence_sell:583")
	if String((vm.owned.get(slot, {}) as Dictionary).get(hid, "")) != ValleyMounts.TAKEN or not _is_near(lv, slot, hid):
		return {"ok": false, "line": HorseStock.word("fence", "far")}
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd fence_sell:585")
	var r := _law(lv).fence_thing(slot, _as_goods(hid))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd fence_sell:586")
	if not bool(r.get("ok", false)):
		return r
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd fence_sell:588")
	(vm.owned[slot] as Dictionary).erase(hid)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd fence_sell:589")
	var o := book(lv).other(slot, hid).duplicate()
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd fence_sell:590")
	o["st"] = "sold"
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd fence_sell:591")
	o["tick"] = _now(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd fence_sell:592")
	book(lv).set_other(slot, hid, o)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd fence_sell:593")
	vm.show_horse(vm.body(slot, hid), false)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd fence_sell:594")
	r["line"] = HorseStock.word("fence", "sold", vars(lv, hid, {"n": VoiceWords.money(int(r["paid"]))}))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd fence_sell:595")
	return r


# ------------------------------------------------------------------ the stablemaster

func maud_topics(lv: Node, slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = [{"id": "maud:breeds", "label": HorseStock.word("maud", "topic_breeds")}, {"id": "maud:rails", "label": HorseStock.word("maud", "topic_rails")}]
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd maud_topics:602")
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd maud_topics:603")
	var t := b.theft(slot) if b != null else {}
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd maud_topics:604")
	if not t.is_empty() and bool(t["told"]) and not bool(t["found"]):
		out.push_front({"id": "maud:gone", "label": HorseStock.word("maud", "topic_gone")})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd maud_topics:606")
	return out


## Her answer to one of the topics above ({} for any other): {lines, trade}. `asked` counts how often it was asked.
func maud_answer(lv: Node, slot: int, topic: String, asked: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var lines: Array = []
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd maud_answer:612")
	match topic:
		"breeds":
			var ks: Array = HorseStock.words("breeds").keys()
			lines.append(String((HorseStock.words("breeds")[ks[asked % ks.size()]] as Dictionary).get("told", "")))
		"rails":
			var owned := HorseStock.ids("owned")
			if asked % (owned.size() + 1) == owned.size():
				lines.append(HorseStock.word("maud", "rails_all"))
			else:
				lines.append(HorseStock.word("maud", "rails", vars(lv, owned[asked % (owned.size() + 1)])))
		"gone":
			lines.append(word_of(lv, slot, "maud"))
		_:
			return {}
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd maud_answer:626")
	return {"lines": lines, "trade": false}


## What she adds to the stable's greeting while somebody has an eye on his horse.
func maud_warning(lv: Node, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd maud_warning:632")
	if b == null or b.is_gone(slot, String(b.st(slot)["sign_horse"])):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd maud_warning:634")
	var at := int(b.st(slot)["sign_tick"])
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd maud_warning:635")
	return HorseStock.word("maud", "warn") if at >= 0 and _now(lv) - at <= int(HorseStock.rule("stolen", "sign_days", 3)) * 1440 else ""


## The rows about horses on the stable's card (ValleyMounts.card_choices): the others for sale, saddlebags for each
## of his own, the one Maud bought back.
func stable_rows(lv: Node, slot: int, awake: bool, shut: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd stable_rows:642")
	var lw := _law(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd stable_rows:643")
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd stable_rows:644")
	if lw == null or b == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd stable_rows:646")
	var t := b.theft(slot)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd stable_rows:647")
	if not t.is_empty() and bool(t["found"]):
		var hid := String(t["horse"])
		var cp := found_price(hid)
		out.append({"id": "horse_found", "text": HorseStock.word("maud", "take_back", vars(lv, hid, {"n": VoiceWords.money(cp)})),
			"hint": shut if not awake else HorseStock.word("maud", "take_back_hint"), "enabled": awake and lw.purse(slot) >= cp})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd stable_rows:652")
	out.append({"id": "horse_sale", "text": HorseStock.word("sale", "row"), "hint": shut if not awake else HorseStock.word("sale", "row_hint"), "enabled": awake})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd stable_rows:653")
	for h: Variant in (mounts(lv).owned.get(slot, {}) as Dictionary):
		var hid2 := String(h)
		if String(mounts(lv).owned[slot][h]) == ValleyMounts.TAKEN or b.is_gone(slot, hid2) or b.has_bags(slot, hid2):
			continue
		var cp2 := int(HorseStock.rule("bags", "price_cp", 35))
		out.append({"id": "horse_bags:" + hid2, "text": HorseStock.word("bags", "buy", vars(lv, hid2, {"price": VoiceWords.money(cp2)})),
			"hint": shut if not awake else HorseStock.word("bags", "hint", {"n": roundi(HorseStock.load_kg(hid2))}), "enabled": awake and lw.purse(slot) >= cp2})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd stable_rows:660")
	return out


## One of those rows was pressed: {ok, line, card} (`card`: another card has opened in its place).
func stable_choice(lv: Node, slot: int, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if id == "horse_sale":
		open_sale(lv, slot)
		return {"ok": true, "line": "", "card": true}
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd stable_choice:668")
	if id == "horse_found":
		var hid := String(book(lv).theft(slot).get("horse", ""))
		var cp := found_price(hid)
		var lw := _law(lv)
		if lw.purse(slot) < cp:
			return {"ok": false, "line": HorseStock.word("sale", "short", {"n": VoiceWords.money(lw.purse(slot))})}
		lw.pay(slot, -cp)
		book(lv).st(slot)["theft"] = {}
		mounts(lv).stall_again(slot, hid)
		return {"ok": true, "line": HorseStock.word("maud", "given_back")}
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd stable_choice:678")
	if id.begins_with("horse_bags:"):
		return fit_bags(lv, slot, id.trim_prefix("horse_bags:"))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd stable_choice:680")
	return {}


static func found_price(hid: String) -> int:
	var zzt := Time.get_ticks_usec()
	return roundi(float(MountData.horse(hid).get("price_cp", 0)) * HorseStock.rule("stolen", "found_share", 0.25))


func open_sale(lv: Node, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var lw := _law(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_sale:689")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_sale:690")
	var facts: Array = []
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_sale:691")
	for hid: String in HorseStock.ids("sale"):
		var v := vars(lv, hid, {"price": VoiceWords.money(ValleyMounts.price_cp(hid))})
		if (mounts(lv).owned.get(slot, {}) as Dictionary).has(hid):
			choices.append({"id": "own:" + hid, "text": HorseStock.word("sale", "owned", v), "hint": "", "enabled": false})
			continue
		var words: Array = []
		for f: Dictionary in HorseStock.facts(hid):
			words.append("%s: %s" % [f["k"], f["v"]])
		facts.append({"k": v["name"], "v": "%s, %s" % [v["mark"], v["of"]]})
		choices.append({"id": "buy:" + hid, "text": HorseStock.word("sale", "buy", v), "hint": "%s %s." % [v["told"], ". ".join(words)],
			"enabled": lw != null and lw.purse(slot) >= ValleyMounts.price_cp(hid)})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_sale:702")
	choices.append({"id": "back", "text": HorseStock.word("sale", "back"), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_sale:703")
	return _present(lv, "sale", "", {"title": HorseStock.word("sale", "title"), "subtitle": HorseStock.word("sale", "short", {"n": VoiceWords.money(lw.purse(slot) if lw != null else 0)}),
		"body": HorseStock.word("sale", "body"), "facts": facts, "choices": choices})


func buy(lv: Node, slot: int, hid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not bool(HorseStock.horse(hid).get("for_sale", false)) or not mounts(lv).master_awake():
		return {"ok": false, "error": "not_for_sale", "line": MountData.line("asleep")}
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd buy:710")
	var r := mounts(lv).buy_horse(slot, hid)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd buy:711")
	if bool(r.get("ok", false)):
		mounts(lv).saddle_horse(slot, hid)
		book(lv).st(slot)["active"] = hid
		r["line"] = HorseStock.word("sale", "bought", vars(lv, hid))
	else:
		r["line"] = HorseStock.word("sale", "short", {"n": VoiceWords.money(maxi(0, int(r.get("purse", 0))))})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd buy:717")
	return r


# ------------------------------------------------------------------ the frame

func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_acc += dt
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd on_valley_tick:724")
	if _acc < TICK_S:
		return
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd on_valley_tick:726")
	_acc = 0.0
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd on_valley_tick:727")
	var vm := mounts(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd on_valley_tick:728")
	var a := lv.get(&"player_actor") as RigActor
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd on_valley_tick:729")
	if vm == null or vm.terrain == null or a == null or not is_instance_valid(a) or book(lv) == null or bool(lv.get(&"_in_dungeon")):
		return
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd on_valley_tick:731")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd on_valley_tick:732")
	_with_their_owners(lv, vm, slot)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd on_valley_tick:733")
	_tick_others(lv, vm, slot, a)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd on_valley_tick:734")
	_tick_own(lv, vm, slot, a)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd on_valley_tick:735")
	_tick_den(lv, vm, slot, a)


## The home people's horses stand where their people do: with the wide country off every town is walked on this same ground, and their
## owners stay at home when he is in another (AwayTown).
func _with_their_owners(lv: Node, vm: ValleyMounts, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var away := AwayTown.is_away(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _with_their_owners:742")
	if away == _away:
		return
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _with_their_owners:744")
	_away = away
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _with_their_owners:745")
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _with_their_owners:746")
	for hid: String in vm.rails:
		if (vm.owned.get(slot, {}) as Dictionary).has(hid) or String(b.other(slot, hid)["st"]) != "home":
			continue
		vm.show_horse(vm.body(slot, hid), not away)
		if not away:
			_at_rail(vm, hid, vm.body(slot, hid))


func _tick_others(lv: Node, vm: ValleyMounts, slot: int, a: RigActor) -> void:
	var zzt := Time.get_ticks_usec()
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_others:756")
	var now := _now(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_others:757")
	for hid: Variant in (b.st(slot)["others"] as Dictionary).keys():
		var o: Dictionary = b.other(slot, String(hid))
		if String(o["st"]) == "sold" and now - int(o["tick"]) >= int(HorseStock.rule("taking", "back_days", 14)) * 1440 and vm.rails.has(hid) and not _away:
			o["st"] = "home"
			o["known"] = false
			vm.show_horse(vm.body(slot, String(hid)), not _away)
			_at_rail(vm, String(hid), vm.body(slot, String(hid)))
			_journal(lv, HorseStock.word("take", "journal"), HorseStock.word("owner", "sold_word", vars(lv, String(hid))))
		if String(o["st"]) == "taken":
			_tick_taken(lv, vm, slot, a, String(hid), o, now)


func _tick_taken(lv: Node, vm: ValleyMounts, slot: int, a: RigActor, hid: String, o: Dictionary, now: int) -> void:
	var zzt := Time.get_ticks_usec()
	var lw := _law(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_taken:771")
	if lw != null and lw.was_answered(slot, int(o["ev"])):
		give_back(lv, slot, hid, "watch")           # he has paid the watch or sat for her: she goes home with them
		return
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_taken:774")
	var res := _residents(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_taken:775")
	var who: ValleyResidents.Agent = res.agent(String(HorseStock.horse(hid)["owner"])) if res != null else null
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_taken:776")
	if who == null or (who.phase != ValleyResidents.PH_AT and who.phase != ValleyResidents.PH_WALK):
		return
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_taken:778")
	var hb := vm.body(slot, hid)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_taken:779")
	var eye := who.pos + Vector3(0.0, 1.55, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_taken:780")
	var mark := hb.global_position + Vector3(0.0, 1.2, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_taken:781")
	var ridden := vm.is_mounted(slot) and String(vm.riding[slot]) == hid
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_taken:782")
	var pr: Object = lv.call(&"_deeds_presenter")
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_taken:783")
	if eye.distance_to(mark) <= HorseStock.rule("taking", "know_m", 16.0) * WeatherActs.sight(lv, float(_minute(lv))) and bool(pr.call(&"_los", eye, mark)):
		_owner_sees(lv, slot, hid, o, who, res, ridden or _flat(a.global_position, hb.global_position) <= HorseStock.rule("taking", "alone_m", 9.0), now)
		return
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_taken:786")
	var ask := int(HorseStock.rule("taking", "ask_every_min", 180))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_taken:787")
	if not bool(o["known"]) and now - int(o["tick"]) >= int(HorseStock.rule("taking", "notice_min", 45)) \
			and (int(o["asked"]) < 0 or now - int(o["asked"]) >= ask) and who.pos.distance_to(a.global_position) <= HorseStock.rule("taking", "ask_m", 30.0):
		o["asked"] = now
		var asks: Array = HorseStock.words("owner").get("ask", [])
		_cry(lv, res, who, a, String(asks[(now / maxi(1, ask)) % asks.size()]).format(vars(lv, hid)))


## Her owner has her in sight. With her rider by, the face under the deed is known now (or, under a hood, only the horse is); left
## standing, she is led home.
func _owner_sees(lv: Node, slot: int, hid: String, o: Dictionary, who: ValleyResidents.Agent, res: ValleyResidents, by: bool, now: int) -> void:
	var zzt := Time.get_ticks_usec()
	var a := lv.get(&"player_actor") as RigActor
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _owner_sees:798")
	if not by:
		_cry(lv, res, who, a, HorseStock.word("owner", "know_loose", vars(lv, hid)))
		give_back(lv, slot, hid, "led")
		return
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _owner_sees:802")
	if bool(o["known"]) or now - int(_said.get(hid, -100000)) < 60:
		return
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _owner_sees:804")
	_said[hid] = now
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _owner_sees:805")
	_cry(lv, res, who, a, HorseStock.word("owner", "know", vars(lv, hid)))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _owner_sees:806")
	var d := _deeds(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _owner_sees:807")
	var ow := d.person_by_key(who.key)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _owner_sees:808")
	if _law(lv).disguised(slot):
		return                               # under a hood only the horse is known: no second charge for the one deed
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _owner_sees:810")
	if bool(o["named"]) and int(o["ev"]) != 0 and d.store.events.has(int(o["ev"])):
		d.store.add_info(ow, int(o["ev"]), 0, 255, 0, 0, 230)     # the town's law takes it from here (ValleyLaw.charge_known_live)
		o["known"] = true
	else:
		var rec := _deed(lv, slot, hid, mounts(lv).body(slot, hid).global_position)
		if bool(rec.get("identified", true)) and not (d.store.info_row(ow, int(rec.get("event", 0))) as Dictionary).is_empty():
			o["ev"] = int(rec["event"])
			o["named"] = true
			o["known"] = true
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _owner_sees:819")
	if bool(o["known"]):
		_say(lv, HorseStock.word("owner", "know_toast", vars(lv, hid)), true)


func _cry(_lv: Node, res: ValleyResidents, who: ValleyResidents.Agent, a: RigActor, line: String) -> void:
	var zzt := Time.get_ticks_usec()
	last_line = line
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _cry:825")
	if res.gate != null:
		res.gate.say(who.speaker, line, {"speaker_pos": who.pos, "listener_pos": a.global_position, "listener_forward": Vector3(sin(a.face_yaw), 0.0, cos(a.face_yaw)),
			"priority": AmbientBarkGate.PRIORITY_BARK, "head_node": who.rig if (who.drawn and who.rig != null) else null, "head_height": 1.7})


# ------------------------------------------------------------------ his own horse: the sign, the night, the word

## A lawless time: the crag's captain still has the road, or the town is under arms.
func lawless(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var d := _deeds(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd lawless:835")
	return d != null and (d.captain_alive() or ValleySiegeLook.stalls_shut(lv.get(&"session")))


func _tick_own(lv: Node, vm: ValleyMounts, slot: int, a: RigActor) -> void:
	var zzt := Time.get_ticks_usec()
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_own:840")
	var s := b.st(slot)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_own:841")
	var now := _now(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_own:842")
	var turn := HorseBook.night_of(now)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_own:843")
	if not b.theft(slot).is_empty():
		s["night"] = turn
		_tick_theft(lv, vm, slot, a, now)
		return
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_own:847")
	if int(s["night"]) < 0:
		s["night"] = turn
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_own:849")
	if vm.is_mounted(slot):
		s["left_tick"] = now
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_own:851")
	var new_night := turn > int(s["night"])
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_own:852")
	var hour := _minute(lv) / 60
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_own:853")
	for h: Variant in (vm.owned.get(slot, {}) as Dictionary):
		var hid := String(h)
		if String(vm.owned[slot][h]) == ValleyMounts.TAKEN:
			continue
		var hb := vm.body(slot, hid)
		var risk := HorseBook.at_risk({"loose": hb.mode == &"idle", "town_m": Vector2(hb.global_position.x, hb.global_position.z).length(),
			"lawless": lawless(lv), "last_theft": int(s["last_theft"]), "now": now})
		if not bool(risk["risk"]):
			continue
		var gap := _flat(a.global_position, hb.global_position)
		if new_night:
			var at := turn * 1440 + 120
			var p := steal_chance if steal_chance >= 0.0 else HorseStock.rule("stolen", "chance", 0.35)
			if b.was_warned(slot, hid, at) and int(s["left_tick"]) < at and gap > HorseStock.rule("stolen", "watch_m", 45.0) \
					and RealmRng.draw_chance(vm._world_seed(), AiData.key_id(hid), RealmRng.STREAM_POL_JUSTICE, turn, slot, p):
				steal(lv, slot, hid)
				break
		elif (hour >= int(HorseStock.rule("stolen", "sign_from_h", 16)) or hour < int(HorseStock.rule("stolen", "to_h", 5))) and not vm.is_mounted(slot) \
				and gap <= HorseStock.rule("stolen", "sign_m", 9.0) \
				and (int(s["sign_tick"]) < 0 or String(s["sign_horse"]) != hid or now - int(s["sign_tick"]) > int(HorseStock.rule("stolen", "sign_days", 3)) * 1440):
			s["sign_tick"] = now
			s["sign_horse"] = hid
			_say(lv, HorseStock.word("theft", "sign", vars(lv, hid)), true)
			_journal(lv, HorseStock.word("theft", "sign_journal"), HorseStock.word("theft", "sign_journal_body", vars(lv, hid)))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_own:877")
	s["night"] = turn


## Somebody has led her off: she stands with him, some way out, until she is had back.
func steal(lv: Node, slot: int, hid: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var vm := mounts(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd steal:883")
	var hb := vm.body(slot, hid)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd steal:884")
	var den := den_for(lv, slot, hid, hb.global_position)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd steal:885")
	if den == Vector3.INF:
		return false
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd steal:887")
	var now := _now(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd steal:888")
	var s := book(lv).st(slot)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd steal:889")
	s["theft"] = {"horse": hid, "tick": now, "at": [roundi(hb.global_position.x), roundi(hb.global_position.z)],
		"den": [roundi(den.x), roundi(den.z)], "told": false, "vouched": false, "found": false}
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd steal:891")
	s["last_theft"] = now
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd steal:892")
	s["sign_tick"] = -1
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd steal:893")
	s["sign_horse"] = ""
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd steal:894")
	_at_den(vm, slot, s["theft"])
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd steal:895")
	return true


## Dry, level, open ground off the road, some way from where she stood and from the town: the first such place on a
## round that starts where the seed says. INF when this land has none.
func den_for(lv: Node, slot: int, hid: String, from: Vector3) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var vm := mounts(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd den_for:902")
	var gp := ValleyGroundedProps.of(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd den_for:903")
	var hb := vm.body(slot, hid)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd den_for:904")
	var r: Array = HorseStock.rule_v("stolen", "den_m", [85.0, 150.0])
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd den_for:905")
	var a0 := TAU * float(RealmRng.draw_int_range(vm._world_seed(), AiData.key_id(hid), RealmRng.STREAM_CNT_BIOME_POI, _now(lv) / 1440, slot, 0, 359)) / 360.0
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd den_for:906")
	for i in 72:
		var ang := a0 + float(i) * 2.399963
		var d := lerpf(float(r[0]), float(r[1]), float(i % 9) / 8.0)
		var p := Vector2(from.x + cos(ang) * d, from.z + sin(ang) * d).round()
		if p.length() < HorseStock.rule("stolen", "town_m", 42.0) + 20.0 or not vm.terrain.inside(p.x, p.y):
			continue
		var at := Vector3(p.x, vm.terrain.ground_y(p.x, p.y), p.y)
		if not vm.world.is_walkable(at) or gp._blocked(p, {"road_min": 4.0}) != "" or hb.refuses_at(at, 0.0):
			continue
		return at
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd den_for:916")
	return Vector3.INF


func _where(t: Dictionary, from: Vector3) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var den: Array = t["den"]
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _where:921")
	var dp := Vector3(float(den[0]), 0.0, float(den[1]))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _where:922")
	var d := _flat(from, dp)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _where:923")
	return {"dir": String(ThemeData.table(HorseStock.WORDS).get("dir_to", "{dir}")).format({"dir": HorseStock.dir_word(from, dp)}),
		"far": HorseStock.word("theft", "far_near" if d < 110.0 else ("far_mid" if d < 170.0 else "far_long"))}


## What the stable, the inn or the market knows of her, from where the speaker stands. Asking Maud also makes her swear.
func word_of(lv: Node, slot: int, who: String) -> String:
	var zzt := Time.get_ticks_usec()
	var t := book(lv).theft(slot)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd word_of:930")
	if t.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd word_of:932")
	var a := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd word_of:933")
	var v := vars(lv, String(t["horse"]), _where(t, a.global_position))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd word_of:934")
	if who == "maud":
		t["vouched"] = true
		return HorseStock.word("maud", "gone", v)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd word_of:937")
	return HorseStock.word("word", who, v)


func _tell_gone(lv: Node, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var t := book(lv).theft(slot)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tell_gone:942")
	if bool(t["told"]):
		return
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tell_gone:944")
	t["told"] = true
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tell_gone:945")
	var v := vars(lv, String(t["horse"]))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tell_gone:946")
	_say(lv, HorseStock.word("theft", "gone", v), true)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tell_gone:947")
	_journal(lv, HorseStock.word("theft", "gone_journal", v), HorseStock.word("theft", "gone_journal_body", v))


## The whistle for a horse somebody has: near enough she answers, and he hears where from.
func whistle(lv: Node, slot: int, hid: String, reach: float) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var vm := mounts(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd whistle:953")
	var a := lv.get(&"player_actor") as RigActor
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd whistle:954")
	var hb := vm.body(slot, hid)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd whistle:955")
	a.play_gesture(&"whistle")
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd whistle:956")
	var t := book(lv).theft(slot)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd whistle:957")
	var d := _flat(a.global_position, hb.global_position)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd whistle:958")
	if bool(t["found"]):
		_say(lv, HorseStock.word("horse", "call_stabled", vars(lv, hid)))
		return {"ok": false, "error": "stabled"}
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd whistle:961")
	if d > reach:
		_say(lv, HorseStock.word("horse", "call_gone", vars(lv, hid)))
		_tell_gone(lv, slot)
		return {"ok": false, "error": "stolen", "answered": false}
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd whistle:965")
	var hv := vm.voice(slot, hid)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd whistle:966")
	if hv != null:
		hv.neigh(&"call")
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd whistle:968")
	_say(lv, HorseStock.word("horse", "call_held", vars(lv, hid, {"dir": String(ThemeData.table(HorseStock.WORDS).get("dir_from", "{dir}")).format({"dir": HorseStock.dir_word(a.global_position, hb.global_position)})})))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd whistle:969")
	return {"ok": false, "error": "stolen", "answered": true}


func _tick_theft(lv: Node, vm: ValleyMounts, slot: int, a: RigActor, now: int) -> void:
	var zzt := Time.get_ticks_usec()
	var t := book(lv).theft(slot)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_theft:974")
	if bool(t["found"]):
		return
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_theft:976")
	var at: Array = t["at"]
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_theft:977")
	if _flat(a.global_position, Vector3(float(at[0]), 0.0, float(at[1]))) <= 14.0:
		_tell_gone(lv, slot)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_theft:979")
	if _fight == "" and now - int(t["tick"]) >= int(HorseStock.rule("stolen", "found_days", 10)) * 1440:
		t["found"] = true
		t["told"] = true
		vm.stall_again(slot, String(t["horse"]))
		var v := vars(lv, String(t["horse"]), {"n": VoiceWords.money(found_price(String(t["horse"])))})
		_say(lv, "%s: %s" % [String(MountData.master().get("name", "")), HorseStock.word("maud", "found", v)], true)
		_journal(lv, HorseStock.word("den", "journal", v), HorseStock.word("maud", "found", v))


func open_tracks(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var t := book(lv).theft(_slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_tracks:990")
	var at: Array = t["at"]
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_tracks:991")
	var v := vars(lv, String(t["horse"]), _where(t, Vector3(float(at[0]), 0.0, float(at[1]))))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_tracks:992")
	return _present(lv, "tracks", String(t["horse"]), {"title": HorseStock.word("theft", "tracks_title", v), "subtitle": "",
		"body": HorseStock.word("theft", "tracks_body", v), "choices": [{"id": "leave", "text": HorseStock.word("theft", "tracks_done"), "hint": "", "enabled": true}]})


func asleep(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var w: Array = HorseStock.rule_v("stolen", "asleep", [23, 4])
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd asleep:998")
	var h := _minute(lv) / 60
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd asleep:999")
	return h >= int(w[0]) or h < int(w[1])


static func den_price(hid: String) -> int:
	var zzt := Time.get_ticks_usec()
	return roundi(float(MountData.horse(hid).get("price_cp", 0)) * HorseStock.rule("stolen", "buy_share", 0.4))


func open_den(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var t := book(lv).theft(_slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_den:1008")
	var hid := String(t["horse"])
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_den:1009")
	var v := vars(lv, hid, {"n": VoiceWords.money(den_price(hid))})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_den:1010")
	var night := asleep(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_den:1011")
	var ch: Array = []
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_den:1012")
	if night:
		ch.append({"id": "quiet", "text": HorseStock.word("den", "quiet"), "hint": HorseStock.word("den", "quiet_hint"), "enabled": true})
	else:
		ch.append({"id": "pay", "text": HorseStock.word("den", "pay", v), "hint": HorseStock.word("den", "pay_hint"), "enabled": _law(lv).purse(_slot(lv)) >= den_price(hid)})
		ch.append({"id": "word", "text": HorseStock.word("den", "word"), "hint": HorseStock.word("den", "word_on" if bool(t["vouched"]) else "word_off"), "enabled": bool(t["vouched"])})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_den:1017")
	ch.append({"id": "force", "text": HorseStock.word("den", "force"), "hint": HorseStock.word("den", "force_hint"), "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_den:1018")
	ch.append({"id": "leave", "text": HorseStock.word("den", "leave"), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_den:1019")
	t["told"] = true
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_den:1020")
	return _present(lv, "den", hid, {"title": HorseStock.word("den", "title_asleep" if night else "title"), "subtitle": "",
		"body": HorseStock.word("den", "body_asleep" if night else "body", v), "choices": ch})


func _den_choice(lv: Node, slot: int, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var t := book(lv).theft(slot)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _den_choice:1026")
	if t.is_empty():
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _den_choice:1028")
	var hid := String(t["horse"])
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _den_choice:1029")
	match id:
		"pay":
			var lw := _law(lv)
			if lw.purse(slot) < den_price(hid):
				_say(lv, HorseStock.word("den", "r_short", vars(lv, hid)))
				return {"ok": false, "error": "short"}
			lw.pay(slot, -den_price(hid))
			return recover(lv, slot, "r_pay")
		"word":
			return recover(lv, slot, "r_word") if bool(t["vouched"]) else {"ok": false, "error": "no_word"}
		"quiet":
			return recover(lv, slot, "r_quiet") if asleep(lv) else {"ok": false, "error": "awake"}
		"force":
			return _draw_steel(lv, slot, t)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _den_choice:1043")
	return {"ok": false, "choice": id}


## She is his again, standing where she was kept, with whatever is in her bags.
func recover(lv: Node, slot: int, how: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var vm := mounts(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd recover:1049")
	var t := book(lv).theft(slot)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd recover:1050")
	if t.is_empty():
		return {"ok": false, "error": "none"}
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd recover:1052")
	var hid := String(t["horse"])
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd recover:1053")
	book(lv).st(slot)["theft"] = {}
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd recover:1054")
	book(lv).st(slot)["active"] = hid
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd recover:1055")
	vm.body(slot, hid).befriend(lv.get(&"player_actor") as Node3D)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd recover:1056")
	_say(lv, HorseStock.word("den", how, vars(lv, hid)), true)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd recover:1057")
	_journal(lv, HorseStock.word("den", "journal", vars(lv, hid)), HorseStock.word("den", how, vars(lv, hid)))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd recover:1058")
	return {"ok": true, "how": how, "horse": hid}


## He will not let go kindly: a real fighter, on the valley's own spawn and brain (ValleyCombatEncounters).
func _draw_steel(lv: Node, slot: int, t: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ce: ValleyCombatEncounters = lv.get(&"combat_encounters") as ValleyCombatEncounters
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _draw_steel:1064")
	if ce == null or not is_instance_valid(ce):
		return {"ok": false, "error": "nobody"}
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _draw_steel:1066")
	var den: Array = t["den"]
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _draw_steel:1067")
	var vm := mounts(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _draw_steel:1068")
	var p := Vector3(float(den[0]) + 1.6, 0.0, float(den[1]))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _draw_steel:1069")
	p.y = vm.terrain.ground_y(p.x, p.z)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _draw_steel:1070")
	var kit: Dictionary = (WildEncounterDirector.doc().get("fighter_kits", {}) as Dictionary).get("bandit_skirmisher", {})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _draw_steel:1071")
	var spec := kit.duplicate()
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _draw_steel:1072")
	var id := "we_horse_%d_%d" % [slot, int(t["tick"])]
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _draw_steel:1073")
	spec.merge({"id": id, "display_name": "", "kind": "bandit", "faction": "horse_thief", "role": &"bandit", "gear_kit": &"outlaw", "hostile": true, "pos": p,
		"patrol_points": [p], "person_seed": vm._world_seed() * 131 + int(t["tick"]), "sex": &"m", "loot_index": 0, "with_trail": false,
		"side": "b", "friendly": false, "brain_id": "bandit_skirmisher"}, true)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _draw_steel:1076")
	var f := ce.spawn_battle_fighter(spec)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _draw_steel:1077")
	if f.is_empty():
		return {"ok": false, "error": "nobody"}
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _draw_steel:1079")
	f["aggro"] = true
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _draw_steel:1080")
	f["state"] = "chase"
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _draw_steel:1081")
	_fight = id
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _draw_steel:1082")
	_say(lv, HorseStock.word("den", "r_force", vars(lv, String(t["horse"]))))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _draw_steel:1083")
	return {"ok": true, "fight": id}


func _tick_den(lv: Node, vm: ValleyMounts, slot: int, a: RigActor) -> void:
	var zzt := Time.get_ticks_usec()
	var t := book(lv).theft(slot)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_den:1088")
	if _fight != "":
		var ce: ValleyCombatEncounters = lv.get(&"combat_encounters") as ValleyCombatEncounters
		var f: Dictionary = (ce.get(&"_targets_by_id") as Dictionary).get(_fight, {}) if ce != null and is_instance_valid(ce) else {}
		if t.is_empty() or f.is_empty() or a.is_down():
			if not f.is_empty():
				ce.remove_battle_fighter(_fight)
			_fight = ""                              # beaten: he keeps her, and the way to her is as it was
		elif not bool(f.get("alive", true)):
			_deeds(lv).record(slot, &"Kill", {"pos": a.global_position, "observers": [], "magnitude": 0.8, "subkind": "bandit", "flags": E.DF_SELF_DEFENCE})
			_fight = ""
			recover(lv, slot, "r_won")
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_den:1099")
	if not StandIns.shown():
		return
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_den:1101")
	var key := "" if t.is_empty() or bool(t["found"]) or _fight != "" else "%s:%s:%s" % [t["horse"], t["den"], asleep(lv)]
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_den:1102")
	if key == _den_key:
		return
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_den:1104")
	_den_key = key
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_den:1105")
	if _den != null and is_instance_valid(_den):
		_den.queue_free()
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_den:1107")
	_den = null
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_den:1108")
	if key == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_den:1110")
	var den: Array = t["den"]
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_den:1111")
	var hb := vm.body(slot, String(t["horse"]))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_den:1112")
	_den = StandIns.make(lv, "HorseThief")
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_den:1113")
	var at := StandIns.low_ground(vm.world, Vector3(float(den[0]) + 1.5, 0.0, float(den[1]) + 0.6))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_den:1114")
	_den.person("thief", {"role": &"commoner", "gear_kit": &"outlaw", "wealth": &"poor", "sex": &"m"}, at, StandIns.yaw_to(at, a.global_position), &"lean_rest" if asleep(lv) else &"idle_look")
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_den:1115")
	_den.prop("bedroll", StandIns.low_ground(vm.world, at + Vector3(1.4, 0.0, 1.0), 0.4), 0.6)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _tick_den:1116")
	hb.idle_t = 0.0


# ------------------------------------------------------------------ saddlebags

func _ledger(lv: Node, slot: int) -> ItemLedger:
	var zzt := Time.get_ticks_usec()
	var lw := _law(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _ledger:1123")
	return lw.ledger(slot) if lw != null else null


func fit_bags(lv: Node, slot: int, hid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var vm := mounts(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd fit_bags:1128")
	var lw := _law(lv)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd fit_bags:1129")
	var cp := int(HorseStock.rule("bags", "price_cp", 35))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd fit_bags:1130")
	var how := String((vm.owned.get(slot, {}) as Dictionary).get(hid, ""))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd fit_bags:1131")
	if how == "" or how == ValleyMounts.TAKEN or book(lv).is_gone(slot, hid):
		return {"ok": false, "error": "not_owned", "line": HorseStock.word("bags", "taken")}
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd fit_bags:1133")
	if not vm.master_awake():
		return {"ok": false, "error": "closed", "line": MountData.line("asleep")}
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd fit_bags:1135")
	if book(lv).has_bags(slot, hid):
		return {"ok": false, "error": "fitted", "line": HorseStock.word("bags", "fitted", vars(lv, hid))}
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd fit_bags:1137")
	if lw.purse(slot) < cp or _ledger(lv, slot) == null:
		return {"ok": false, "error": "short", "line": HorseStock.word("sale", "short", {"n": VoiceWords.money(lw.purse(slot))})}
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd fit_bags:1139")
	lw.pay(slot, -cp)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd fit_bags:1140")
	(book(lv).st(slot)["bags"] as Dictionary)[hid] = true
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd fit_bags:1141")
	_ledger(lv, slot).ensure_away(slot, HorseBook.bag_id(hid), {"horse": hid})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd fit_bags:1142")
	return {"ok": true, "paid": cp, "line": HorseStock.word("bags", "bought")}


## What her bags weigh (kg).
func bag_kg(lv: Node, slot: int, hid: String) -> float:
	var zzt := Time.get_ticks_usec()
	var led := _ledger(lv, slot)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd bag_kg:1148")
	var kg := 0.0
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd bag_kg:1149")
	if led == null or not book(lv).has_bags(slot, hid):
		return 0.0
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd bag_kg:1151")
	for r: Dictionary in led.goods_rows(slot, HorseBook.bag_id(hid)):
		kg += float(r["count"]) * float(r["unit_kg"])
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd bag_kg:1153")
	for it: ItemModel in led.list_away(slot, HorseBook.bag_id(hid)):
		kg += it.effective_weight_kg()
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd bag_kg:1155")
	return kg


## Full bags tire her sooner (HorseBody.laden).
func _weigh(lv: Node, slot: int, hid: String) -> void:
	var zzt := Time.get_ticks_usec()
	var hb := mounts(lv).body(slot, hid)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _weigh:1161")
	if hb != null:
		hb.laden = clampf(bag_kg(lv, slot, hid) / maxf(1.0, HorseStock.load_kg(hid)), 0.0, 1.0)


func _bag_rows(lv: Node, slot: int, hid: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var led := _ledger(lv, slot)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _bag_rows:1167")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _bag_rows:1168")
	var cid := HorseBook.bag_id(hid)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _bag_rows:1169")
	var seen := {}
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _bag_rows:1170")
	for side: String in ["put", "take"]:
		seen.clear()
		for r: Dictionary in led.goods_rows(slot, "" if side == "put" else cid):
			var gid := String(r["id"])
			if seen.has(gid):
				continue
			seen[gid] = true
			out.append({"id": "%s:%s" % [side, gid], "text": HorseStock.word("bags", side, {"what": ValleyHomesLife.good_word(gid), "n": led.goods_count(slot, gid, "" if side == "put" else cid)}), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _bag_rows:1178")
	for it: ItemModel in led.list_away(slot, cid):
		out.append({"id": "take_item:%d" % it.item_id, "text": HorseStock.word("bags", "take_item", {"what": it.display_name}), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _bag_rows:1180")
	var worn: Array = (led.slot_state(slot).get("equipment", {}) as Dictionary).values()
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _bag_rows:1181")
	for it2: ItemModel in led.list_items(slot):
		if not led.is_away(slot, it2.item_id) and not it2.item_id in worn:
			out.append({"id": "put_item:%d" % it2.item_id, "text": HorseStock.word("bags", "put_item", {"what": it2.display_name}), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _bag_rows:1184")
	return out


func open_bags(lv: Node, slot: int, hid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var led := _ledger(lv, slot)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_bags:1189")
	if led == null or not book(lv).has_bags(slot, hid) or book(lv).is_gone(slot, hid):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_bags:1191")
	_reconcile(lv, slot)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_bags:1192")
	led.ensure_away(slot, HorseBook.bag_id(hid), {"horse": hid})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_bags:1193")
	var rows := _bag_rows(lv, slot, hid)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_bags:1194")
	var pages := maxi(1, ceili(float(rows.size()) / float(ROWS)))
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_bags:1195")
	_page = posmod(_page if _kind == "bags" else 0, pages)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_bags:1196")
	var ch: Array = rows.slice(_page * ROWS, (_page + 1) * ROWS)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_bags:1197")
	if pages > 1:
		ch.append({"id": "more", "text": HorseStock.word("bags", "more", {"page": _page + 1, "pages": pages}), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_bags:1199")
	ch.append({"id": "leave", "text": HorseStock.word("bags", "leave"), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_bags:1200")
	var kg := bag_kg(lv, slot, hid)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd open_bags:1201")
	return _present(lv, "bags", hid, {"title": HorseStock.word("bags", "title", vars(lv, hid)), "subtitle": "", "body": HorseStock.word("bags", "body_empty" if kg <= 0.0 else "body"),
		"facts": [{"k": HorseStock.word("bags", "weight"), "v": HorseStock.word("bags", "weight_v", {"n": snappedf(kg, 0.1), "max": roundi(HorseStock.load_kg(hid))})}, {"k": HorseStock.word("traits", "wind"), "v": HorseStock.word("bags", "heavy")}],
		"choices": ch})


## The purse's goods are mirrored in the pack (ValleyPurse): in step before and after a move, as the house chest does.
static func _reconcile(lv: Node, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var p: Variant = (lv.get(&"session") as Object).get(&"purse")
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _reconcile:1209")
	if p is ValleyPurse:
		(p as ValleyPurse).reconcile(slot)


## One row of the bags: as much of a good as fits, or all of it out; one thing in or out. A move in the one ledger, its marks kept.
func _bag_choice(lv: Node, slot: int, hid: String, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var led := _ledger(lv, slot)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _bag_choice:1216")
	var cid := HorseBook.bag_id(hid)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _bag_choice:1217")
	if id == "more":
		_page += 1
		return {"ok": true}
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _bag_choice:1220")
	var what := id.get_slice(":", 1)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _bag_choice:1221")
	var room := HorseStock.load_kg(hid) - bag_kg(lv, slot, hid)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _bag_choice:1222")
	var full := HorseStock.word("bags", "full", {"max": roundi(HorseStock.load_kg(hid))})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _bag_choice:1223")
	_reconcile(lv, slot)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _bag_choice:1224")
	var r := {"ok": false, "line": ""}
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _bag_choice:1225")
	match id.get_slice(":", 0):
		"put":
			var unit := 0.0
			for g: Dictionary in led.goods_rows(slot):
				if String(g["id"]) == what:
					unit = maxf(unit, float(g["unit_kg"]))
			var n := led.goods_count(slot, what)
			if unit > 0.0:
				n = mini(n, floori(room / unit + 0.0001))
			if n <= 0:
				r = {"ok": false, "error": "full", "line": full}
			else:
				n = led.move_goods(slot, what, n, "", cid)
				r = {"ok": n > 0, "n": n, "line": HorseStock.word("bags", "stored", {"what": "%d %s" % [n, ValleyHomesLife.good_word(what)]})}
		"take":
			var n2 := led.move_goods(slot, what, led.goods_count(slot, what, cid), cid, "")
			r = {"ok": n2 > 0, "n": n2, "line": HorseStock.word("bags", "taken_out", {"what": "%d %s" % [n2, ValleyHomesLife.good_word(what)]})}
		"put_item":
			var it := led.get_item(slot, int(what))
			if it == null or it.effective_weight_kg() > room + 0.0001:
				r = {"ok": false, "error": "full", "line": full}
			else:
				r = led.submit_command(slot, "put_away", {"item_id": it.item_id, "container_id": cid, "place": {"horse": hid}})
				r["line"] = HorseStock.word("bags", "stored", {"what": it.display_name})
		"take_item":
			var it2 := led.get_item(slot, int(what))
			if it2 != null and led.list_away(slot, cid).has(it2):
				r = led.submit_command(slot, "take_up", {"item_id": it2.item_id})
				r["line"] = HorseStock.word("bags", "taken_out", {"what": it2.display_name})
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _bag_choice:1254")
	_reconcile(lv, slot)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _bag_choice:1255")
	_weigh(lv, slot, hid)
	zzt = LoadTrace.zz(zzt, "valley_horse_dealings.gd _bag_choice:1256")
	return r

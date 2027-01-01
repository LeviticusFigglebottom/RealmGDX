class_name CountryPines
extends RefCounted
## Lane N (docs/cloud/n/reach/wishes.md): a stand of wood by a town of the country, a ValleyLife provider ("pines"). Halungard's pines
## (ValleyUpland) lie in a scene of their own that no journey through the open country comes to; here every town has its wood, at a stake, a
## block and a stack on open ground beyond its last houses, some minutes from its middle. The rules, the card and the save are ValleyUpland's
## (key KEY of ValleyLand's record, with the town's id); what differs:
##   - its reeve sells to whoever has a house or an estate in that town, not to one whose strip in Belorgard is carried;
##   - who wants the work comes from the farms about: three a week, by name, of the town's people, none of them of its drawn cast;
##   - no cart comes by for the timber: he stacks it, has it sold there, or shoulders it himself.
## One wood a player. By day the hand stands at the stack; E on the stack is the wood's card, on the hand his page of it.
## Per player slot (lv.local_slot). Draws by RealmRng: who wants work, and ValleyUpland's own days.

const KEY := "pines"
const PROVIDER := "pines"
const SALT := 0x50494E45
const NEAR_M := 90.0
const REACH_M := 2.8
const HAND_AT := Vector3(1.0, 0.0, 0.9)

## Planted faults for the tests: "anyone" (sold to a man with no roof there), "forgets" (what is done at the stack is not kept).
static var planted := ""

var last_line := ""
var last_result: Dictionary = {}
var _spots: Dictionary = {}          # settlement record id -> Vector3 (INF: none)
var _design := 0
var _sid := 0                        # the town whose wood the card shows
var _sub := ""
var _card: InteractionCardPresenter = null
var _lv: Node = null
var _root: Node3D = null
var _sig := ""
var _people: StandIns = null
var _acc := 0.0


# ------------------------------------------------------------------ whose, and where

static func rec_of(land: ValleyLand, slot: int) -> Dictionary:
	return (land._ensure_slot(slot) as Dictionary).get(KEY, {})


static func town_of(land: ValleyLand, slot: int) -> int:
	return int(rec_of(land, slot).get("sid", 0))


static func has_roof(s: ValleySession, slot: int, sid: int) -> bool:
	if planted == "anyone":
		return true
	var h := ValleyHomes.of(s)
	var m := ValleyManor.of(s)
	return h != null and h.homes_of(slot).any(func(bid: int) -> bool: return int(h.house_by_bid(bid).get("sid", 0)) == sid and h.door_open_for(slot, bid)) \
		or m != null and m.sim != null and m.estates_of(slot).any(func(e: int) -> bool: return int((m.sim.estates[e] as Dictionary)["chronicle_settlement_id"]) == sid)


## The foot of the wood of settlement `rec`: the first level open ground from `near_m` beyond its houses, looked for from a side the town's
## own number gives; Vector3.INF for none. From the plan and the ground alone, so it is there before the place is.
func spot(lv: Node, rec: Dictionary) -> Vector3:
	var w := lv.get(&"world") as ValleyWorld
	var design: RegionDesign = w.region.design
	if _design != design.get_instance_id():
		_design = design.get_instance_id()
		_spots.clear()
	var id := String(rec["id"])
	if _spots.has(id):
		return _spots[id]
	var c: Dictionary = ValleyUpland.data().get("country", {})
	var mid: Vector2 = rec["pos"]
	var out := 0.0
	for b: Dictionary in rec["buildings"]:
		out = maxf(out, mid.distance_to(b["pos"]) + (b["half"] as Vector2).length())
	var most := out + float(c.get("far_m", 70.0))
	var keep := RegionSites.keep_outs(design.sites, Rect2(mid - Vector2.ONE * most, Vector2.ONE * most * 2.0))
	var turn := float(posmod(int(rec["settlement_id"]), 24)) * TAU / 24.0
	var r := out + float(c.get("near_m", 14.0))
	while r <= most:
		for k in 24:
			var ang := turn + float((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0) * TAU / 24.0
			var p := mid + Vector2(sin(ang), cos(ang)) * r
			if _open(w, keep, p):
				_spots[id] = Vector3(p.x, w.terrain_y_at(p.x, p.y), p.y)
				return _spots[id]
		r += 6.0
	_spots[id] = Vector3.INF
	return Vector3.INF


static func _open(w: ValleyWorld, keep: Array, p: Vector2) -> bool:
	if not w.ground_can_be_at(p.x, p.y) or w.road_edge_at(p.x, p.y) < 2.5 or w.river_edge_at(p.x, p.y) < 4.0:
		return false
	for r: Rect2 in keep[0]:
		if r.grow(2.5).has_point(p):
			return false
	for c: Vector3 in keep[1]:
		if Vector2(c.x, c.y).distance_to(p) < c.z + 2.5:
			return false
	var y := w.terrain_y_at(p.x, p.y)
	if w.water_level_at(p.x, p.y) > y - 0.3:
		return false
	for o: Vector2 in [Vector2(1.8, 0), Vector2(-1.8, 0), Vector2(0, 1.8), Vector2(0, -1.8)]:
		if absf(w.terrain_y_at(p.x + o.x, p.y + o.y) - y) > 0.45:
			return false
	return true


## The town's record whose wood is within `reach` of `pos`.
func _near(lv: Node, pos: Vector3, reach: float) -> Dictionary:
	var w := lv.get(&"world") as ValleyWorld
	if w == null or w.region == null or w.region.design == null:
		return {}
	for rec: Dictionary in w.region.design.settlement_recs:
		if int(rec.get("settlement_id", 0)) == 0 or (rec["pos"] as Vector2).distance_to(Vector2(pos.x, pos.z)) > 420.0:
			continue
		var at := spot(lv, rec)
		if at.is_finite() and Vector2(at.x - pos.x, at.z - pos.z).length() <= reach:
			return rec
	return {}


## Where the wood of `rec` lies, for whoever asks in the town: [paces from its middle, which of the eight winds]; [] for a town without.
static func whereabouts(lv: Node, rec: Dictionary) -> Array:
	var p := ValleyLife.of(lv).provider(PROVIDER) as CountryPines
	var at := p.spot(lv, rec) if p != null and not rec.is_empty() else Vector3.INF
	if not at.is_finite():
		return []
	var d := Vector2(at.x, at.z) - (rec["pos"] as Vector2)
	return [roundi(d.length() / 0.75 / 10.0) * 10, posmod(roundi(atan2(d.x, -d.y) / (TAU / 8.0)), 8)]


# ------------------------------------------------------------------ the people of the farms about

static func _who(rec: Dictionary, seed_v: int, n: int) -> Dictionary:
	var cul := String(rec.get("culture", "hearthfolk"))
	var ent := (RealmRng.hash_string("%s:pines:%d" % [String(rec["id"]), n])) & 0x7FFFFFFF
	var sex := "f" if RealmRng.draw_int_range(seed_v, ent, ValleyLand.STREAM, 0, 1, 0, 1) == 0 else "m"
	var first := SettlementPeople._name(cul, "given_f" if sex == "f" else "given_m", seed_v, ent)
	var traits: Array = []
	for k in 8:
		traits.append(RealmRng.draw_int_range(seed_v, ent, ValleyLand.STREAM, 0, 10 + k, -70, 70))
	return {"key": "pines_%d_%d" % [int(rec["settlement_id"]), n], "first": first, "name": "%s %s" % [first, SettlementPeople._name(cul, "family", seed_v, ent)], "sex": sex, "age_band": "adult", "traits": traits}


## Three who want the work this week, none who left him lately, no given name twice.
static func seekers(rec: Dictionary, seed_v: int, day: int, gone: Dictionary) -> Array:
	var out: Array = []
	for i in 9:
		var w := _who(rec, seed_v, posmod(day / 7 * 3 + i, 12))
		if out.size() < 3 and not gone.has(w["key"]) and not out.any(func(o: Dictionary) -> bool: return String(o["first"]) == String(w["first"])):
			out.append(w)
	return out


static func _heads(rec: Dictionary, seed_v: int) -> Array:
	var out: Array = []
	var cast := SettlementPeople.cast(rec, seed_v)
	for hh: Dictionary in cast.get("households", []):
		for r: Dictionary in cast["residents"]:
			if String(r["id"]) == String((hh["members"] as Array)[0]) and out.size() < 5:
				out.append(HamletPeople.plain_name(String(r["name"])))
	return out


# ------------------------------------------------------------------ the card

func _ctx(lv: Node, slot: int, rec: Dictionary) -> Dictionary:
	var land := ValleyLand.of(lv)
	var sid := int(rec["settlement_id"])
	var seed_v := land._seed()
	var ctx := land.upland.context(slot, ValleyUpland.THERE, sid)
	var mine := rec_of(land, slot)
	if mine.is_empty() or (int(mine["bought"]) == 0 and int(mine["sid"]) != sid):
		mine = ValleyUpland.new_record()
		mine["sid"] = sid
	ctx["rec"] = mine
	ctx["miss"] = [] if has_roof(land._session(), slot, sid) else ["miss_roof", {}]
	var heads := _heads(rec, seed_v)
	ctx["reeve"] = String(mine["reeve"]) if String(mine["reeve"]) != "" else (String(heads[0]) if not heads.is_empty() else ValleyUpland.ScreenWords.w("valley.upland.the_reeve"))
	ctx["folk"] = (mine["folk"] as Array) if not (mine["folk"] as Array).is_empty() else heads.slice(1)
	ctx["seekers"] = seekers(rec, seed_v, int(ctx["day"]), mine["gone"])
	return ctx


func _open_card(lv: Node, rec: Dictionary, sub: String, notice := "") -> void:
	_lv = lv
	_sid = int(rec["settlement_id"])
	_sub = sub
	var slot := int(lv.get(&"local_slot"))
	var ctx := _ctx(lv, slot, rec)
	var town := SettlementServices.place_name(rec)
	ValleyUpland.in_town = town
	ValleyUpland.visit(ctx)
	var c := ValleyUpland.rows(ctx, sub)
	ValleyUpland.in_town = ""
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "CountryPinesCard"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice)
	_card.bind(lv.get(&"hud_orchestrator") as Object, slot)
	_card.present({"title": String(c["title"]), "subtitle": town, "body": String(c["body"]), "facts": c["facts"], "show_hints": true, "realm_material": "forge_iron",
		"notice": {"title": String(c["title"]), "text": notice} if notice != "" else {},
		"choices": (c["choices"] as Array) + [{"id": "leave", "text": ValleyUpland.ScreenWords.w("valley.land.leave"), "enabled": true, "hint": ""}]})


func _rec_by_sid(lv: Node, sid: int) -> Dictionary:
	for r: Dictionary in (lv.get(&"world") as ValleyWorld).region.design.settlement_recs:
		if int(r.get("settlement_id", 0)) == sid:
			return r
	return {}


func _on_choice(id: String) -> void:
	if id == "leave" or id == "" or _lv == null or not is_instance_valid(_lv):
		_card.dismiss()
		return
	last_result = choose(_lv, _sid, id)
	last_line = String(last_result.get("line", ""))
	_open_card(_lv, _rec_by_sid(_lv, _sid), String(last_result.get("sub", _sub)), last_line)


func choose(lv: Node, sid: int, id: String) -> Dictionary:
	var slot := int(lv.get(&"local_slot"))
	var land := ValleyLand.of(lv)
	var rec := _rec_by_sid(lv, sid)
	var ctx := _ctx(lv, slot, rec)
	ValleyUpland.in_town = SettlementServices.place_name(rec)
	var out := ValleyUpland.act(ctx, id)
	ValleyUpland.in_town = ""
	if not bool(out.get("ok", false)) or planted == "forgets":
		return out
	if int((ctx["rec"] as Dictionary)["bought"]) == 1 or not (ctx["rec"]["gone"] as Dictionary).is_empty():
		ctx["rec"]["sid"] = sid
		land._ensure_slot(slot)[KEY] = ctx["rec"]
	if id.begins_with("sell:"):                          # the stalls of that town are the fuller for it (ValleyLand's own ledger of it)
		var g := id.get_slice(":", 1)
		land.sell_in_town(sid, StringName(g), int(out["qty"]), int((ctx["board"] as Dictionary).get(g, ValleyLand.BP)), 1 << 30)
	land.upland._settle(slot, ctx)
	return out


# ------------------------------------------------------------------ a day of it (ValleyLand._hands_day)

static func day(land: ValleyLand, slot: int) -> void:
	if not land.slots.has(slot) or not (land.slots[slot] as Dictionary).has(KEY) or land._session() == null:
		return
	var rec := rec_of(land, slot)
	if int(rec["bought"]) == 0:
		return
	var sid := int(rec["sid"])
	var row := land._session()._settlement_record_by_id(sid)
	var up := land.upland
	ValleyUpland.in_town = land._session().settlement_name(sid)
	up._mail(slot, rec, bool(row.get("besieged", false)))
	var n := int(rec["n"]) + 1
	var eid := ValleyUpland.EID ^ SALT
	var board := ValleyShare.of(land.host).board_bp(sid, ValleyUpland.TIMBER)
	for ev: Array in ValleyUpland.live(rec, {"besieged": bool(row.get("besieged", false)), "famine": bool(row.get("famine", false)), "owner": str(int(row.get("owner", 0))),
			"chance": func(salt: int, p: float) -> bool: return p > 0.0 and RealmRng.draw_chance(land._seed(), eid + slot, ValleyLand.STREAM, n, salt, p),
			"draw": func(salt: int, lo: int, hi: int) -> int: return RealmRng.draw_int_range(land._seed(), eid + slot, ValleyLand.STREAM, n, salt, lo, hi),
			"sell": func(qty: int, coin: int) -> Dictionary: return land.sell_in_town(sid, StringName(ValleyUpland.TIMBER), qty, board, coin)}):
		up._post(rec, ValleyUpland.word(String(ev[0]), ev[1]))
	ValleyUpland.in_town = ""


# ------------------------------------------------------------------ ValleyLife provider

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var rec := _near(lv, pos, 8.0)
	if rec.is_empty():
		return []
	var at := spot(lv, rec)
	var out: Array = [{"id": "pines:%d" % int(rec["settlement_id"]), "sid": int(rec["settlement_id"]), "sub": "", "pos": Vector3(at.x, pos.y, at.z), "reach": REACH_M, "fixed": true}]
	if _hand_here(lv, rec):
		out.append({"id": "pines_hand", "sid": int(rec["settlement_id"]), "sub": "hand", "pos": at + HAND_AT, "reach": 2.0, "fixed": false})
	return out


func interact_prompt(lv: Node, t: Dictionary) -> String:
	ValleyUpland.in_town = SettlementServices.place_name(_rec_by_sid(lv, int(t["sid"])))
	var out := ValleyUpland.word("label")
	if String(t["sub"]) == "hand":
		out = ValleyUpland.word("talk", ValleyUpland.args_of(rec_of(ValleyLand.of(lv), int(lv.get(&"local_slot")))))
	ValleyUpland.in_town = ""
	return "[@interact] " + out


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	_open_card(lv, _rec_by_sid(lv, int(t["sid"])), String(t["sub"]))
	return true


func card_open() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


func _hand_here(lv: Node, rec: Dictionary) -> bool:
	var mine := rec_of(ValleyLand.of(lv), int(lv.get(&"local_slot")))
	if int(mine.get("bought", 0)) == 0 or int(mine["sid"]) != int(rec["settlement_id"]) or (mine["hand"] as Dictionary).is_empty():
		return false
	var hrs: Array = (ValleyUpland.data().get("place", {}) as Dictionary).get("hours", [7, 18])
	var hr := TownLife.hour_of(lv)
	return int(mine["hand"]["hurt"]) == 0 and int(mine["hand"]["kept"]) == 0 and hr >= float(hrs[0]) and hr < float(hrs[1])


## Four times a second: the stake, the block and the stack, and the hand at it, while he is near.
func on_valley_tick(lv: Node, dt: float) -> void:
	_acc += dt
	if _acc < 0.25:
		return
	_acc = 0.0
	var pc := lv.get(&"player_actor") as Node3D
	var rec := _near(lv, pc.global_position, NEAR_M) if pc != null and is_instance_valid(pc) and not AwayTown.is_away(lv) else {}
	var land := lv.get_node_or_null(ValleyLand.NODE_NAME) as ValleyLand
	if rec.is_empty() or land == null or land.upland == null:
		_clear()
		return
	var mine := rec_of(land, int(lv.get(&"local_slot")))
	var stack := ValleyUpland.count(mine["stack"]) if int(mine.get("sid", 0)) == int(rec["settlement_id"]) else 0
	var sig := "%s:%d:%d" % [String(rec["id"]), stack, (lv.get(&"world") as Object).get_instance_id()]
	if sig != _sig or _root == null or not is_instance_valid(_root):
		_clear()
		_sig = sig
		_draw(lv, spot(lv, rec), stack)
	if not StandIns.shown():
		return
	var here := _hand_here(lv, rec)
	if here and (_people == null or not is_instance_valid(_people)):
		_people = StandIns.make(lv, "PinesHand")
	if _people == null or not is_instance_valid(_people):
		return
	if not here:
		_people.clear()
	elif not _people.has_person(String(mine["hand"]["key"])):
		_people.clear()
		var p := StandIns.low_ground(lv.get(&"world"), spot(lv, rec) + HAND_AT)
		_people.person(String(mine["hand"]["key"]), {"age_band": &"adult", "role": &"farmhand", "sex": StringName(String(mine["hand"]["sex"])), "culture": StringName(String(rec.get("culture", "hearthfolk")))}, p, PI)


func _clear() -> void:
	_sig = ""
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = null
	if _people != null and is_instance_valid(_people):
		_people.clear()


func _draw(lv: Node, at: Vector3, stack: int) -> void:
	_root = Node3D.new()
	_root.name = "CountryPines"
	lv.add_child(_root)
	_root.global_position = at
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.2, 0.35 + 0.27 * float(mini(2, stack / 8)), 1.3)
	cs.shape = box
	cs.position = Vector3(0.0, box.size.y * 0.5, -1.1)
	body.add_child(cs)
	_root.add_child(body)
	if DisplayServer.get_name() == "headless":
		return
	var parts: Array = []
	for r: Array in (ValleyUpland.data().get("place", {}) as Dictionary).get("props", []):
		parts.append({"model": String(r[0]), "xf": Transform3D(Basis(Vector3.UP, float(int(r[3])) * PI * 0.5), Vector3(float(r[1]), 0.0, float(r[2])))})
	var mi := MeshInstance3D.new()
	mi.mesh = AiVoxelModels.merged(parts)
	_root.add_child(mi)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.36, 0.26, 0.17)
	wood.roughness = 0.95
	for i in clampi((stack + 1) / 2, 2, 12):                 # two logs lie there from the first: the place is known by them
		var m := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.14
		cyl.bottom_radius = 0.16
		cyl.height = 2.2
		cyl.radial_segments = 8
		cyl.material = wood
		m.mesh = cyl
		_root.add_child(m)
		m.transform = Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.0, 0.16 + 0.27 * float(i / 4), -1.5 + 0.31 * float(i % 4) + 0.12 * float((i / 4) % 2)))

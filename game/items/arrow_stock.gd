class_name ArrowStock
extends Node
## A bow is worth the arrows its bearer has. The quiver (or the case of bolts) he carries is counted, shot by shot, in the
## thing itself (craft_spec "left", so the save has it, a sale prices it, and a foe's is as full as he left it). What flew by
## and stands in the ground or a tree he picks up as he walks past; what struck a foe he draws out of the fallen. Some are
## broken (weapons.json ammo recover_chance). A sling's stones lie about everywhere: they are not counted.

const FULL := 24
const REACH_M := 1.4
const SAY_AFTER_S := 1.2
const FEW := 5
static var endless := false          # measures loose for minutes on end

var host: Node
var gear: Object                     # has `gear` (PlayerGear) and `_say`: ValleyGear, and the vault's VaultBow
var _in_foe := {}                    # target id -> {arrow_quiver: n, bolt_case: n} that struck it and may be whole
var _lying: Array[Dictionary] = []   # {at, what, n}: by the fallen
var _got := {}                       # what: n, not told yet
var _said_t := 0.0
var _t := 0.0
var _n := 0                          # shafts that struck a body, so far


func bind(p_gear: Object) -> ArrowStock:
	gear = p_gear
	host = gear.get(&"host") as Node
	name = "ArrowStock"
	return self


## What a ranged weapon is fed from: "arrow_quiver", "bolt_case", or "" (nothing that is counted).
static func feeds(weapon_id: String) -> String:
	return "" if not weapon_id.begins_with("wpn.ranged.") or weapon_id == "wpn.ranged.sling" else ItemSources.shots_for(weapon_id)


static func is_stock(it: ItemModel) -> bool:
	return is_instance_valid(it) and GearCatalog.thing_row(it.base_id).has("holds")


static func in_it(it: ItemModel) -> int:
	return clampi(int(it.craft_spec.get("left", FULL)), 0, FULL)


static func carried(g: PlayerGear, what: String) -> Array[ItemModel]:
	var out: Array[ItemModel] = []
	for it: ItemModel in (g.ledger.list_items(g.slot) if is_instance_valid(g) and g.active() else []):
		if it.base_id.trim_prefix("kit.") == what:
			out.append(it)
	return out


## How many shots he has for what is in his hand; -1: not counted.
static func left(g: PlayerGear) -> int:
	var w := g.in_hand() if g != null and g.active() else null
	var what := feeds(w.base_id) if w != null else ""
	if what == "" or endless:
		return -1
	var n := 0
	for it: ItemModel in carried(g, what):
		n += in_it(it)
	return n


## A bow is not sold, given or found without arrows: the first time one is in the hand of somebody who has none, its quiver
## is there too. Once for each bow.
func outfit() -> void:
	var g: PlayerGear = gear.get(&"gear")
	var w: ItemModel = g.in_hand() if g != null and g.active() else null
	var what := feeds(w.base_id) if w != null else ""
	if what == "" or bool(w.craft_spec.get("outfitted", false)):
		return
	g._do(&"count_shots", {"item_id": w.item_id, "outfitted": true})
	if carried(g, what).is_empty():
		var it := GearMaker.make(g.ledger.data, what, GearMaker.context(host.get("session"), 0, "middling", int(w.item_id) & 0xFFFF))
		if it != null:
			g.take_new(it, false)


## One shot out of the emptiest quiver. False: there is none.
static func spend(g: PlayerGear) -> bool:
	if left(g) < 0:
		return true
	var best: ItemModel = null
	var empty: ItemModel = null
	for it: ItemModel in carried(g, feeds(g.in_hand().base_id)):
		if in_it(it) < 1:
			empty = it
		elif best == null or in_it(it) < in_it(best):
			best = it
	if best == null:
		return false
	if empty != null:
		g._do(&"consume_item", {"item_id": empty.item_id}) if g.submit.is_valid() else g.ledger.remove_item(g.slot, empty.item_id)
	return bool(g._do(&"count_shots", {"item_id": best.item_id, "left": in_it(best) - 1}).get("ok", false))


## Puts up to `n` back; returns how many found room.
static func put_back(g: PlayerGear, what: String, n: int) -> int:
	var done := 0
	for it: ItemModel in carried(g, what):
		var room := mini(FULL - in_it(it), n - done)
		if room > 0 and bool(g._do(&"count_shots", {"item_id": it.item_id, "left": in_it(it) + room}).get("ok", false)):
			done += room
	return done


## Whole after it struck? By the shaft's own number, so a day played again is the same day.
static func whole(number: int, what: String) -> bool:
	return absi(hash([number, "shaft"])) % 100 < int(100.0 * chance(what))


static func chance(what: String) -> float:
	var id := "ammo.bolt.standard" if what == "bolt_case" else "ammo.arrow.broadhead"
	for r: Dictionary in CombatData.file("combat/weapons.json").get("ammo", []):
		if String(r["id"]) == id:
			return float(r.get("recover_chance", 0.0))
	return 0.0


static func stock_of(variant: String) -> String:
	return "bolt_case" if variant == "bolt" else ("arrow_quiver" if variant in ["arrow", "bodkin"] else "")


## A blow of any kind has landed (LivingValley._on_combat_hit): is it a shaft, it stays in him; does he fall, they lie there.
func on_hit(info: Dictionary) -> void:
	var id := String(info.get("target_id", ""))
	if id == "":
		return
	var what := stock_of(String(info.get("source", "")))
	if what != "":
		_n += 1
		if whole(_n * 7919, what):
			var row: Dictionary = _in_foe.get_or_add(id, {})
			row[what] = int(row.get(what, 0)) + 1
	if bool(info.get("defeated", false)) and _in_foe.has(id):
		for w: String in _in_foe[id]:
			_lying.append({at = info.get("spark_pos", Vector3.ZERO), what = w, n = int(_in_foe[id][w])})
		_in_foe.erase(id)
		if _lying.size() > 24:
			_lying.pop_front()


func _process(dt: float) -> void:
	_t += dt
	if _t < 0.2:
		return
	_said_t += _t
	_t = 0.0
	var a: Variant = host.get(&"player_actor") if is_instance_valid(host) else null
	if gear == null or gear.gear == null or not gear.gear.active() or not is_instance_valid(a) or not (a as RigActor).is_inside_tree() or (a as RigActor).is_down():
		return
	gather((a as RigActor).global_position)
	if not _got.is_empty() and _said_t >= SAY_AFTER_S:
		var words := PackedStringArray()
		for w: String in _got:
			words.append("%d %s" % [int(_got[w]), noun(w, int(_got[w]))])
		_got.clear()
		gear._say("You gather %s." % " and ".join(words))


## Where more come from, said when there is none left.
static func none_left(what: String) -> String:
	return "You have no %s left. Every smith and every market stall sells them, and those you loosed stand where they fell." % noun(what, 2)


static func noun(what: String, n: int) -> String:
	return ("bolt" if what == "bolt_case" else "arrow") + ("" if n == 1 else "s")


## Takes up what lies or stands within reach of `at` and still fits into what he carries.
func gather(at: Vector3) -> void:
	for p: RangedArrowProjectile in RangedArrowProjectile.lodged():
		var what := stock_of(p.variant)
		if what == "" or p.in_a_body or not p.is_inside_tree() or absf(p.global_position.y - at.y - 0.9) > 1.6 or Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() > REACH_M:
			continue
		if not whole(p.projectile_id, what):
			p.take_out()                                  # it breaks as he pulls at it
		elif put_back(gear.gear, what, 1) == 1:
			p.take_out()
			_note(what, 1)
	for r: Dictionary in _lying.duplicate():
		if (r.at as Vector3).distance_to(at + Vector3.UP * 0.9) > REACH_M + 0.6:
			continue
		var n := put_back(gear.gear, r.what, r.n)
		if n > 0:
			_note(r.what, n)
		_lying.erase(r)


func _note(what: String, n: int) -> void:
	_got[what] = int(_got.get(what, 0)) + n
	_said_t = 0.0
	var b: Variant = host.get(&"audio_bridge")
	var a: Variant = host.get(&"player_actor")
	if is_instance_valid(b) and is_instance_valid(a):
		(b as WorldAudioBridge).play_layer(&"land_wood", (a as Node3D).global_position, gear.slot, 1.9, -14.0)

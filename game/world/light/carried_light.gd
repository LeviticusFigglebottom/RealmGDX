class_name CarriedLight
extends Node3D
## The light a hero carries in his off hand: it burns down, it lights his way, and the world's LightHere knows it (so foes
## see him by it). One node to a scene, for every player's body; the item is the ledger's (off_hand), its fuel is the item's
## own wear, so it is saved with him. What a light can do stands with the thing in items.json: `light` {reach_m, strength,
## burn_s, energy, color, belt (it burns on at the belt when both hands hold a weapon), fuel (the thing that fills it again;
## without one it is used up)}.
## The hand's pose and the body of the torch are the weapons' lane's; `flame_at` is where the flame stands.

const HOLD := Vector3(-0.42, 1.45, 0.45)    # from the feet, in the body's own axes: the left hand held up and forward
const BELT := Vector3(-0.24, 0.95, 0.12)
const BELT_REACH := 0.75

signal burned_out(slot: int, base_id: String, next: bool)

var host: Node                              # LivingValley
var _lamps: Dictionary = {}                 # slot -> OmniLight3D
var _spent: Dictionary = {}                 # item id -> seconds burned since its last hit of wear
var _t := 0.0
var burn_k := 1.0                           # how fast it burns (tests plant 0)
const TAKES_FROM_S := 0.3                   # what burns so soon after a journey begins burnt before
var _voices: Dictionary = {}                # slot -> {kind, item, going: "burns" | "gutters", loop: LoopVoice or null}
var _held_out := {}                         # slot -> true: he has been told that both his hands are full


func bind(p_host: Node) -> CarriedLight:
	host = p_host
	name = "CarriedLight"
	return self


static func row_of(it: ItemModel) -> Dictionary:
	return GearCatalog.thing_row(it.base_id).get("light", {}) if it != null else {}


## The light burning in slot `gear`'s off hand now: {item, row, belt}, or {}.
static func burning(gear: PlayerGear) -> Dictionary:
	if gear == null or not gear.active():
		return {}
	var it := gear.worn("off_hand")
	var row := row_of(it)
	if row.is_empty() or empty(it, row) or String(it.condition.get("state", "sound")) == "broken":
		return {}
	var hand := gear.in_hand()
	var both := hand != null and GearCatalog.hands_of(hand) == 2
	if both and not bool(row.get("belt", false)):
		return {}                                       # both hands hold the weapon: the torch is stamped out till he has one free
	return {item = it, row = row, belt = both}


## Where the flame stands, for a body.
static func flame_at(actor: RigActor, belt := false) -> Vector3:
	return actor.global_position + actor.global_basis.orthonormalized() * (BELT if belt else HOLD)


## Has the hero of `slot` a flame in his hand that burns now? (The braziers under ground: SitePuzzleStage.)
func is_lit(slot: int) -> bool:
	var lamp: Variant = _lamps.get(slot, null)
	return lamp is OmniLight3D and is_instance_valid(lamp) and (lamp as OmniLight3D).visible


func _here() -> LightHere:
	var w: Variant = host.get(&"world") if is_instance_valid(host) else null
	return (w as ValleyWorld).light_here if w is ValleyWorld and is_instance_valid(w) else null


func _physics_process(dt: float) -> void:
	var here := _here()
	if here == null:
		return
	_t += dt
	var seen := {}
	for a: RigActor in (host.get(&"world") as ValleyWorld).players:
		if a == null or not is_instance_valid(a) or a.slot < 0 or seen.has(a.slot):
			continue
		seen[a.slot] = true
		step(a, PlayerGear.of(host.get(&"session"), a.slot), here, dt)
	var mine: Variant = host.get(&"player_actor")
	var view := (host.get(&"world") as ValleyWorld).dungeon_view
	if view != null and mine is RigActor and is_instance_valid(mine):
		view.lit = lerpf(view.lit, here.light_at((mine as RigActor).global_position + Vector3(0.0, 1.2, 0.0)), 1.0 - exp(-4.0 * dt))
	for s: int in _lamps.keys():
		if not seen.has(s):
			_out(s, here)


## One body's light for `dt` seconds.
func step(a: RigActor, gear: PlayerGear, here: LightHere, dt: float) -> void:
	var dry := gear.worn("off_hand") if gear != null and gear.active() else null
	if dry != null and empty(dry, row_of(dry)):               # he has bought candles since
		_fill(a.slot, gear, dry, String(row_of(dry).get("fuel", "")))
	var b := burning(gear)
	_full_hands(a.slot, gear, b.is_empty())
	if b.is_empty() or a.is_down() or a.is_swimming:
		_out(a.slot, here)
		return
	var row: Dictionary = b.row
	var it: ItemModel = b.item
	var reach := float(row.get("reach_m", 7.0)) * (BELT_REACH if bool(b.belt) else 1.0)
	var left := float(it.condition.get("durability_hits", 1)) / maxf(1.0, float(it.condition.get("max_durability_hits", 1)))
	var low := clampf(left / 0.12, 0.45, 1.0)            # the last eighth of it sinks: he is warned by the light itself
	var at := flame_at(a, bool(b.belt))
	here.carry(a.slot, at, reach * low, float(row.get("strength", 1.0)))
	var lamp := _lamps.get(a.slot, null) as OmniLight3D
	if lamp == null:
		lamp = OmniLight3D.new()
		lamp.name = "Carried_%d" % a.slot
		lamp.omni_attenuation = 0.65          # an even pool round him: the wall at his elbow keeps its stone's colour, the third step is still seen
		lamp.light_specular = 0.3
		add_child(lamp)
		_lamps[a.slot] = lamp
	lamp.light_color = Color.html(String(row.get("color", "ff9446")))
	lamp.omni_range = reach * 1.7 * low
	lamp.light_energy = float(row.get("energy", 2.4)) * low * (1.0 + 0.08 * sin(_t * 9.3 + a.slot) + 0.05 * sin(_t * 17.9))
	lamp.global_position = at
	_sound(a.slot, lamp, it, row, low < 1.0)
	_burn(a.slot, gear, it, row, dt)


## What is heard of it (data/audio/deeds.json `light.*`): it takes, a torch burns on and at the last sinks and spits, it goes
## out. The loop hangs at the flame itself. One that burnt already when he came (a load) does not take again.
func _sound(slot: int, lamp: Node3D, it: ItemModel, row: Dictionary, low: bool) -> void:
	var kind := "torch" if String(row.get("fuel", "")) == "" else "lantern"
	var v: Dictionary = _voices.get(slot, {})
	if v.is_empty() or int(v.item) != it.item_id:
		if _t > TAKES_FROM_S:
			_deed("light.lit." + kind, lamp.global_position, slot)
		if not v.is_empty() and String(v.kind) != kind:
			_hush(v)
			v = {}
		v = {"kind": kind, "item": it.item_id, "going": String(v.get("going", "")), "loop": v.get("loop")}
		_voices[slot] = v
	var going := "gutters" if low else "burns"
	if String(v.going) != going:
		_hush(v)
		v.going = going
		var b := _bridge()
		v.loop = b.deed_loop("light.%s.%s" % [going, kind], lamp) if b != null else null


func _hush(v: Dictionary) -> void:
	if is_instance_valid(v.get("loop")):
		(v.loop as LoopVoice).reparent(host if is_instance_valid(host) and host.is_inside_tree() else self)      # (the lamp goes now; it fades over its 40 ms)
		(v.loop as LoopVoice).leave()
	v["loop"] = null


func _bridge() -> WorldAudioBridge:
	var b: Variant = host.get(&"audio_bridge") if is_instance_valid(host) else null
	return b as WorldAudioBridge if b is WorldAudioBridge and is_instance_valid(b) else null


func _deed(when: String, at: Vector3, slot: int) -> void:
	var b := _bridge()
	if b != null:
		b.deed(when, at, slot)


func _full_hands(slot: int, gear: PlayerGear, dark: bool) -> void:
	var it := gear.worn("off_hand") if dark and gear != null and gear.active() else null
	if it == null or row_of(it).is_empty() or empty(it, row_of(it)) or String(it.condition.get("state", "sound")) == "broken":
		_held_out.erase(slot)
	elif not _held_out.has(slot):
		_held_out[slot] = true
		_say(slot, "Both your hands are full: the torch is out.")


func _burn(slot: int, gear: PlayerGear, it: ItemModel, row: Dictionary, dt: float) -> void:
	var hit_s := float(row.get("burn_s", 420.0)) / maxf(1.0, float(it.condition.get("max_durability_hits", 1)))
	var s := float(_spent.get(it.item_id, 0.0)) + dt * burn_k
	var hits := floori(s / hit_s)
	_spent[it.item_id] = s - hits * hit_s
	if hits <= 0:
		return
	var fuel := String(row.get("fuel", ""))
	var left := int(it.condition.get("durability_hits", 1))
	if fuel != "":                                   # a lantern is never broken by burning: it stands empty (one hit left)
		if left > 1:
			gear.ledger.submit_command(slot, "wear_item", {"item_id": it.item_id, "hits_lost": mini(hits, left - 1), "durability_scale": 1.0})
		if left - hits > 1:
			return
		_spent.erase(it.item_id)
		var filled := _fill(slot, gear, it, fuel)
		_say(slot, "The candle in your lantern is burned down. You set another in it." if filled else "The candle in your lantern is burned down, and you have no other.")
		burned_out.emit(slot, it.base_id, filled)
		return
	var r := gear.ledger.submit_command(slot, "wear_item", {"item_id": it.item_id, "hits_lost": hits, "durability_scale": 1.0})
	if String(r.get("state", "")) != "broken":
		return
	_spent.erase(it.item_id)
	var next := _another(slot, gear, it, it.base_id)
	var cell := gear.quick_cell_of(it.item_id)
	gear.unequip("off_hand")
	_use_up(slot, gear, it)
	if next != null:
		gear.equip(next.item_id, "off_hand")
		if cell != 0:
			gear.set_quick(cell, {"kind": "item", "item_id": next.item_id})
	_say(slot, "Your torch is burned down. You light the next from its last flame." if next != null else "Your torch is burned down. You have no other.")
	burned_out.emit(slot, it.base_id, next != null)


func _another(slot: int, gear: PlayerGear, than: ItemModel, base_id: String) -> ItemModel:
	for o: ItemModel in gear.ledger.list_items(slot):
		if o.item_id != than.item_id and o.base_id == base_id and gear.slot_of(o.item_id) == "" \
				and String(o.condition.get("state", "sound")) != "broken" and not gear.ledger.is_away(slot, o.item_id):
			return o
	return null


## Sets a new candle in an empty lantern, if he has one.
func _fill(slot: int, gear: PlayerGear, it: ItemModel, fuel: String) -> bool:
	var next := _another(slot, gear, it, "kit." + fuel)
	if next == null or not bool(gear.ledger.submit_command(slot, "repair_item", {"item_id": it.item_id}).get("ok", false)):
		return false
	_use_up(slot, gear, next)
	return true


static func empty(it: ItemModel, row: Dictionary) -> bool:
	return String(row.get("fuel", "")) != "" and int(it.condition.get("durability_hits", 1)) <= 1


func _use_up(slot: int, gear: PlayerGear, it: ItemModel) -> void:
	if gear.submit.is_valid():
		gear.submit.call(&"consume_item", {"item_id": it.item_id})
	else:
		gear.ledger.remove_item(slot, it.item_id)


func _out(slot: int, here: LightHere) -> void:
	here.put_out(slot)
	var lamp: Variant = _lamps.get(slot, null)
	if _voices.has(slot):
		_hush(_voices[slot])
		if lamp is OmniLight3D and is_instance_valid(lamp):
			_deed("light.out." + String(_voices[slot].kind), (lamp as OmniLight3D).global_position, slot)
		_voices.erase(slot)
	if lamp is OmniLight3D and is_instance_valid(lamp):
		(lamp as OmniLight3D).queue_free()
	_lamps.erase(slot)


func _say(slot: int, line: String) -> void:
	if not is_instance_valid(host) or slot != int(host.get(&"local_slot")):
		return
	var h: Variant = host.get(&"hud")
	if h is Object and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", line)

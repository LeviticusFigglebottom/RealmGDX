class_name VaultJourney
extends Node
## Dungeons lane: the Sunken Vault as a part of the journey. The traveller's own purse and pack go down with him, his own
## health is the health on the vault's panels, what the saint kept comes into his pack as real things (once in a journey),
## and all of it comes home with the hours the road took.
##
## Out (RealmLauncher, valley to vault): `pack_for(session, slot, minute)` is the `vault_road` of the travel config.
## Down there: one VaultJourney under the vault, seeded from it.
## Home (FlagonDoor.after_world_ready): `come_home(host, road)` puts purse, pack, mark and hours into the valley.
## Per player slot; no RNG.

const MARK := "vault"                         # session.journey[MARK]: {taken, warden, surety_cp}; saved with the valley
const MINUTES_PER_SECOND := 0.8               # 30 real minutes are a day (AtmosphereRig's default)
const SAINT := "Saint Aldric"
const SEAL := "wardens_iron_seal"

var scene: Node3D = null
var slot := 0
var taken := false                            # what the saint kept has been carried off, now or on an earlier visit
var took_now := false
var warden := ""                               # what became of the Warden: "" he keeps his watch, "beaten", "relieved"
var surety_cp := 0                            # what he holds of the traveller's purse, from a fight lost to him
var coin_in := 0
var ledger_in := {}
var ledger: ItemLedger = null
var _secs := 0.0
var _hp_seen := -1
var _purse_seen := -1


# ------------------------------------------------------------------------------------------ the road out and home

## What the traveller has on him as he leaves the valley. Empty when the slot has no purse there.
static func pack_for(session: Object, p_slot: int) -> Dictionary:
	var purse := JourneyPurse.capture(session, p_slot)
	if purse.is_empty():
		return {}
	var j: Dictionary = session.get("journey") if session.get("journey") is Dictionary else {}
	var mark: Dictionary = j.get(MARK, {}) if j.get(MARK) is Dictionary else {}
	return {"purse": purse, "taken": bool(mark.get("taken", false)), "warden": String(mark.get("warden", "")), "surety_cp": int(mark.get("surety_cp", 0))}


## The valley as he comes home: his purse and pack as they are now, the vault's mark, and the hours gone.
static func come_home(host: Node, road: Dictionary) -> Dictionary:
	var session: Object = host.get("session") as Object
	var p_slot := int(host.get("local_slot"))
	var res := {}
	if road.get("purse_out") is Dictionary and not (road["purse_out"] as Dictionary).is_empty():
		res = JourneyPurse.apply_return(session, p_slot, road["purse_out"] as Dictionary)
		var mark := mark_of(road)
		if session.get("journey") is Dictionary:
			if mark.is_empty():
				(session.get("journey") as Dictionary).erase(MARK)
			else:
				(session.get("journey") as Dictionary)[MARK] = mark
	var gone := int(road.get("minutes", 0))
	if gone > 0:
		res["clock"] = FlagonDoor.of(host).pass_time(int(road.get("left_minute", -1)), gone)
		_say_the_hour(host, int((res["clock"] as Dictionary).get("minute_of_day", 0)), gone)
	if host.has_method(&"request_valley_autosave"):
		host.call(&"request_valley_autosave", AutosaveManager.TRIGGER_TRAVEL, "Home from the Sunken Vault", true)
	return res


## What is kept of a visit: only what is so. {} when he left everything as it was.
static func mark_of(road: Dictionary) -> Dictionary:
	var out := {}
	if bool(road.get("taken", false)):
		out["taken"] = true
	if String(road.get("warden", "")) != "":
		out["warden"] = String(road["warden"])
	if int(road.get("surety_cp", 0)) > 0:
		out["surety_cp"] = int(road["surety_cp"])
	return out


static func _say_the_hour(host: Node, minute: int, gone: int) -> void:
	var hud: Variant = host.get("hud")
	if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", "Home from the Sunken Vault. You were gone %d hours; it is %02d:%02d." % [roundi(gone / 60.0), floori(minute / 60.0), posmod(minute, 60)])


# ------------------------------------------------------------------------------------------ in the vault

static func mount(p_scene: Node3D, road: Dictionary, p_ledger: ItemLedger, p_slot: int) -> VaultJourney:
	var n := VaultJourney.new()
	n.name = "VaultJourney"
	n.scene = p_scene
	n.slot = p_slot
	n.ledger = p_ledger
	n._take_in(road)
	p_scene.add_child(n)
	return n


func _take_in(road: Dictionary) -> void:
	var purse: Dictionary = road.get("purse", {}) if road.get("purse") is Dictionary else {}
	taken = bool(road.get("taken", false))
	warden = String(road.get("warden", ""))
	surety_cp = int(road.get("surety_cp", 0))
	if ledger == null:
		return
	if purse.get("ledger") is Dictionary and not (purse["ledger"] as Dictionary).is_empty():
		ledger_in = (purse["ledger"] as Dictionary).duplicate(true)
		var r := ledger.from_slot_save_dict(slot, ledger_in)
		if not bool(r.get("ok", false)):
			push_warning("VaultJourney: the pack could not be taken in: %s" % String(r.get("error", "")))
			ledger_in = {}
	if purse.has("coin_cp"):
		coin_in = int(purse["coin_cp"])
		_set_coin(coin_in)
	else:
		coin_in = coin()


func _ready() -> void:
	var altar := _altar()
	if altar != null:
		altar.vault_unsealed.connect(_on_unsealed)
		if taken:
			altar.show_as_emptied()
	var font := _font()
	if font != null:
		font.font_blessing_granted.connect(_on_font)
	share_vitals()


func _exit_tree() -> void:
	var altar := _altar()
	if altar != null and altar.vault_unsealed.is_connected(_on_unsealed):
		altar.vault_unsealed.disconnect(_on_unsealed)
	var font := _font()
	if font != null and font.font_blessing_granted.is_connected(_on_font):
		font.font_blessing_granted.disconnect(_on_font)


func _process(dt: float) -> void:
	_secs += dt
	share_vitals()


func _altar() -> DungeonReliquaryBridge:
	var a: Variant = scene.get(&"reliquary_bridge") if is_instance_valid(scene) else null
	return a as DungeonReliquaryBridge if is_instance_valid(a) else null


func _font() -> DungeonAlchemyAlcove:
	var a: Variant = scene.get(&"alcove_sanctuary") if is_instance_valid(scene) else null
	return a as DungeonAlchemyAlcove if is_instance_valid(a) else null


func coin() -> int:
	return int(ledger.slot_state(slot).get("coin", 0)) if ledger != null and ledger.is_slot_active(slot) else 0


func _set_coin(c: int) -> void:
	if ledger != null and ledger.is_slot_active(slot):
		ledger.slot_state(slot)["coin"] = maxi(0, c)
		ledger.revision += 1


## The seals are broken: what the saint kept goes into the pack, once.
func _on_unsealed(_record: Dictionary) -> void:
	if taken or ledger == null or not ledger.is_slot_active(slot):
		return
	taken = true
	took_now = true
	for it: ItemModel in relics(ledger.data):
		var r := ledger.add_item(slot, it)
		if not bool(r.get("ok", false)):
			push_error("VaultJourney: %s did not come into the pack: %s" % [it.display_name, String(r.get("error", ""))])


## The four things, new: chalice, signet, codex and coffer, each with its line of story.
static func relics(data: CraftingData) -> Array[ItemModel]:
	var out: Array[ItemModel] = []
	for i in DungeonPuzzleEngine.VAULT_TREASURE_TABLE.size():
		var row: Dictionary = DungeonPuzzleEngine.VAULT_TREASURE_TABLE[i]
		var it := GearMaker.make(data, String(row["item_id"]), {"seed": 1, "person": 0, "salt": i, "place": "the Sunken Vault", "wealth": "middling"})
		if it == null:
			push_error("VaultJourney: items.json does not know %s" % String(row["item_id"]))
			continue
		it.record_event("found", 0, it.crafted_year, 0, "", "The Sunken Vault", String(GearCatalog.thing_row(String(row["item_id"])).get("story", "")))
		out.append(it)
	return out


## The Warden has struck him down: a part of the purse is laid on the plinth. Returns what he took.
func lay_surety(share: float, most: int) -> int:
	var c := mini(floori(coin() * share), most - surety_cp)
	if c <= 0:
		return 0
	_set_coin(coin() - c)
	_purse_seen = -1
	surety_cp += c
	return c


## The Warden is done with his watch: "beaten" or "relieved". The seal goes into the pack, what he held of the purse comes
## back with `more` on top of it. Once in a journey. Returns what he gave back of the traveller's own.
func warden_done(how: String, more: int) -> int:
	if warden != "":
		return 0
	warden = how
	var back := surety_cp
	surety_cp = 0
	_set_coin(coin() + back + more)
	_purse_seen = -1
	if ledger != null and ledger.is_slot_active(slot):
		var it := GearMaker.make(ledger.data, SEAL, {"seed": 1, "person": 0, "salt": 9, "place": "the Sunken Vault", "wealth": "middling"})
		if it == null:
			push_error("VaultJourney: items.json does not know %s" % SEAL)
		else:
			it.record_event("found", 0, it.crafted_year, 0, "", "The Sunken Vault", String(GearCatalog.thing_row(SEAL).get("story", "")))
			var r := ledger.add_item(slot, it)
			if not bool(r.get("ok", false)):
				push_error("VaultJourney: the seal did not come into the pack: %s" % String(r.get("error", "")))
	return back


## One health and one purse. The panels' own fighter carries the hero's health; what the Warden takes from him there, the
## hero loses (never the last of it: beaten in the ring he is on his knees, not dead). The spring gives through `_on_font`.
func share_vitals() -> void:
	if not is_instance_valid(scene):
		return
	var hero: Variant = scene.get(&"vault_hero")
	var warden: Variant = scene.get(&"hazards_warden")
	if is_instance_valid(hero) and is_instance_valid(warden) and (warden as DungeonHazardsWarden).combat_director != null:
		var body := hero as RigActor
		var st := _fighter(warden as DungeonHazardsWarden)
		if not st.is_empty() and body.vitals != null:
			var there := int(st["hp_milli"])
			if _hp_seen >= 0 and there < _hp_seen and body.hp > 1.0:
				body.hp = maxf(1.0, body.hp - float(_hp_seen - there) / 1000.0)
			var mine := roundi(body.hp * 1000.0)
			if there != mine or int(st["max_hp_milli"]) != roundi(body.max_hp * 1000.0):
				# At nought there the duel is lost and says so until the next one: his own health is not written over it.
				if there > 0 or not (warden as DungeonHazardsWarden).is_panel_open:
					st["hp_milli"] = mine
					st["max_hp_milli"] = roundi(body.max_hp * 1000.0)
			_hp_seen = int(st["hp_milli"])
	var font := _font()
	if font != null:
		var prof := font.purse_of(slot)
		if not prof.is_empty():
			var p := int(prof["silver_purse_pence"])
			if _purse_seen >= 0 and p < _purse_seen:
				_set_coin(coin() - (_purse_seen - p))
			prof["silver_purse_pence"] = coin()
			_purse_seen = coin()


func _fighter(w: DungeonHazardsWarden) -> Dictionary:
	var all: Variant = w.combat_director.get("_slots")
	return (all as Dictionary).get(slot, {}) if all is Dictionary else {}


func _on_font(rite: String, p_slot: int, receipt: Dictionary) -> void:
	if p_slot != slot or rite != "drink_spring" or not is_instance_valid(scene.get(&"vault_hero")):
		return
	var body := scene.get(&"vault_hero") as RigActor
	if body.vitals != null and body.hp > 0.0:
		body.hp = minf(body.max_hp, body.hp + float(receipt.get("hp_restored_milli", 0)) / 1000.0)
	_hp_seen = -1


## What he goes home with.
func purse_out() -> Dictionary:
	if ledger == null or not ledger.is_slot_active(slot):
		return {}
	share_vitals()
	return {"slot": slot, "coin_in": coin_in, "coin_out": coin(), "ledger_in": ledger_in.duplicate(true),
		"ledger_out": ledger.to_slot_save_dict(slot), "cp_per_crown": JourneyPurse.CP_PER_CROWN}


func minutes_inside() -> int:
	return floori(_secs * MINUTES_PER_SECOND)

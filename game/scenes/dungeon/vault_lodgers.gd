class_name VaultLodgers
extends Node
## Cloud DB (spec ledger P42, P41): what has moved into the Sunken Vault's gaol since the gaolers left. They are a second
## DungeonBestiary beside the hall's bones (VaultFight.bestiary stays the bones alone), on the stand cells of their own
## rooms, with the same brains, bodies and blows; VaultFight hands the hero's swing and lock both.
##
##   The ooze (P42) lies in the cell block, along the drain. It eats metal: an iron or bronze weapon that strikes it, the
##   metal thing that blocks it and the metal armour it touches each take one step of corrosion through the ledger's own
##   command (corrode_item -> ItemModel.apply_corrosion, five steps at most) and wear with it; wood, bone, leather and
##   cloth take none. Before it, by the guardroom's gate, lies what it left of a sword, and a line says so once.
##
## The pack is the journey's own (VaultJourney), so what it has eaten is eaten at home too. No number of the fight is
## written here (data/combat/encounter_tuning.json has them); randomness is RealmRng's, by the vault's seed.

const FY := DungeonBuilder.FY
const LINES_REL := "dungeons/vault_lodgers.json"
const OOZE := "ooze"
## The rooms they keep to, as the bestiary reads a level's rooms: {lo, hi, floor_y, kind}.
static var WALKS: Array = [DungeonPrison.CORR]          # and all the floor they may walk
static var ROOMS := {
	&"block": {lo = Vector3i(DungeonPrison.CORR.lo.x, FY, 536), hi = DungeonPrison.CORR.hi, floor_y = FY, kind = "hero_room"},   # its far end: from the gate it sleeps out of earshot
}
const ROSTER: Array = [
	{species = OOZE, count = [1, 1], where = "hero_room", matter = ""},
]
const GATE_VOX := Vector3i(514, FY, 390)       # the barred gate from the guardroom into the block
const CLUE_VOX := Vector3(496.0, FY, 382.0)    # what it left of a sword, on the guardroom's side of the gate
const CLUE_M := 2.4                            # so near, the clue is told (once a visit)
const WEAR_SHARE := 0.08                       # of a thing's whole durability, gone with each step of corrosion
const METALS: Array[String] = ["ferrous.", "cuprous."]
const TOUCHED: Array[String] = ["hit", "downed", "killed"]

static var fault := ""                          # planted fault (tests/test_vault_lodgers.gd): "eats_all" makes it eat wood too

var dungeon: Node3D = null
var bestiary: DungeonBestiary = null
var summary: Dictionary = {}
var said: Array[String] = []                    # every line told, in order (tests, tools)
var corroded: Array = []                        # [{item_id, name, steps, by: "blade"|"block"|"armour"}]
var _line: OverPageLine = null
var _told := {}
var _cfg: DungeonSceneConfig = null


## Mounts them under `p_fight`'s dungeon. Nothing (null) when the vault has no volume at the bestiary's scale.
static func mount(p_dungeon: Node3D, parent: Node, vault_seed: int, build_visuals: bool) -> VaultLodgers:
	var n := VaultLodgers.new()
	n.name = "VaultLodgers"
	n.dungeon = p_dungeon
	parent.add_child(n)
	if not n._setup(vault_seed, build_visuals):
		n.queue_free()
		return null
	return n


func _setup(vault_seed: int, build_visuals: bool) -> bool:
	var b: DungeonBuilder = dungeon.get(&"builder")
	_cfg = dungeon.call(&"_ensure_scene_config")
	if b == null or _cfg == null or not is_equal_approx(_cfg.voxel_scale, DungeonBestiary.S):
		return false
	var reach := {}
	for r: Dictionary in WALKS:
		reach.merge(VaultFight._hall_reach(b, r.lo, r.hi))
	bestiary = _new_bestiary()
	add_child(bestiary)
	summary = bestiary.setup({"volume": b.volume, "origin": Vector3i.ZERO, "entrance_pos": GATE_VOX, "rooms": ROOMS}, reach,
		vault_seed, dungeon.global_position, _cfg.voxel_offset, build_visuals, ROSTER)
	summary["reach_cells"] = reach.size()
	bestiary.combat_hit.connect(_on_struck)
	bestiary.enemy_attack_resolved.connect(_on_touched)
	if build_visuals:
		_lay_clue()
	return not bestiary.occupants.is_empty()


func _new_bestiary() -> DungeonBestiary:
	return DungeonBestiary.new()


func to_world(v: Vector3) -> Vector3:
	return dungeon.global_position + (v + _cfg.voxel_offset) * _cfg.voxel_scale


## One frame of them. `rows`: VaultFight.rows().
func tick(dt: float, rows: Array, frozen: bool) -> void:
	bestiary.tick_combat(0.0 if frozen else dt, rows, frozen)
	if frozen:
		return
	for r: Dictionary in rows:
		if (r.actor as Node3D).global_position.distance_to(to_world(CLUE_VOX)) <= CLUE_M:
			tell_once("ooze_clue")


# ------------------------------------------------------------------ words

static func line(key: String) -> String:
	var d: Variant = ThemeData.load_json(LINES_REL)
	return String(((d as Dictionary).get("lines", {}) as Dictionary).get(key, "")) if d is Dictionary else ""


func tell_once(key: String, item := "") -> void:
	if _told.has(key + item):
		return
	_told[key + item] = true
	tell(line(key).replace("{item}", item))


func tell(text: String) -> void:
	if text == "":
		return
	said.append(text)
	if _line == null:
		_line = OverPageLine.new()
		add_child(_line)
	_line.say(text)


# ------------------------------------------------------------------ it eats metal

func _ledger() -> ItemLedger:
	var ctx: Variant = dungeon.get(&"vault_hud_ctx")
	return (ctx as Dictionary).get("ledger") as ItemLedger if ctx is Dictionary else null


func _gear(slot: int) -> PlayerGear:
	var led := _ledger()
	return PlayerGear.new(led, slot) if led != null and led.is_slot_active(slot) else null


## The thing the hero has in hand down here: the loadout's cell, which the pack's quick bar fills.
func in_hand(slot: int) -> ItemModel:
	var g := _gear(slot)
	if g == null:
		return null
	var lo: Variant = dungeon.get(&"vault_loadout")
	var cell := (lo as WeaponLoadoutController).active_slot if lo is WeaponLoadoutController else 0
	var it := g.item(int(g.quick(cell).get("item_id", 0))) if cell > 0 else null
	return it if it != null else g.in_hand()


## Whether there is metal in it that rots: iron, steel, copper and bronze. Silver and gold, wood, bone, hide and cloth do not.
static func eats(it: ItemModel) -> bool:
	if it == null:
		return false
	if fault == "eats_all":
		return true
	var m := String(it.craft_profile.get("dominant_material", it.parts.get("primary", "")))
	for f: String in METALS:
		if m.begins_with(f):
			return true
	return false


## One step of corrosion for `it`, and the wear that goes with it, by the ledger's commands. True when it bit.
func corrode(slot: int, it: ItemModel, by: String) -> bool:
	var led := _ledger()
	if led == null or not eats(it):
		return false
	var before := int(it.condition.get("corrosion_steps", 0))
	var r: Dictionary = led.submit_command(slot, "corrode_item", {"item_id": it.item_id, "steps": 1, "place": "the Sunken Vault", "cause": OOZE})
	if not bool(r.get("ok", false)) or int(it.condition.get("corrosion_steps", 0)) == before:
		return false
	led.submit_command(slot, "wear_item", {"item_id": it.item_id, "hits_lost": maxi(1, roundi(float(it.condition.get("max_durability_hits", 1)) * WEAR_SHARE)),
		"place": "the Sunken Vault"})
	corroded.append({"item_id": it.item_id, "name": it.display_name, "steps": int(it.condition["corrosion_steps"]), "by": by})
	return true


## The hero's blow on it: the blade that struck pays for it.
func _on_struck(hit: Dictionary) -> void:
	if String(hit.get("target_kind", "")) != OOZE or String(hit.get("source", "")) != "melee":
		return
	var slot := int(hit.get("slot", 0))
	var it := in_hand(slot)
	if it == null:
		return
	if corrode(slot, it, "blade"):
		tell_once("ooze_bites_blade", it.display_name)
	elif not eats(it):
		tell_once("ooze_no_bite", it.display_name)


## Its blow on the hero: the metal armour over his chest, or whatever metal he held it off with.
func _on_touched(info: Dictionary) -> void:
	if String(info.get("species", "")) != OOZE:
		return
	var rs: Array = (get_parent() as VaultFight).rows() if get_parent() is VaultFight else []
	var slot := int((rs[0] as Dictionary).slot) if not rs.is_empty() else 0
	var g := _gear(slot)
	if g == null:
		return
	var res := String(info.get("result", ""))
	if res in TOUCHED:
		var it := _worn_metal(g)
		if it != null and corrode(slot, it, "armour"):
			tell_once("ooze_bites_armour", it.display_name)
	elif res in ["blocked", "parried", "guard_break"]:
		var off := g.worn("off_hand")
		var held := off if off != null and eats(off) else in_hand(slot)
		if held != null and corrode(slot, held, "block"):
			tell_once("ooze_bites_blade", held.display_name)


## The metal armour that covers the most of his chest; null when he wears none there.
static func _worn_metal(g: PlayerGear) -> ItemModel:
	var best: ItemModel = null
	var most := 0.0
	var eq: Dictionary = g.ledger.slot_state(g.slot)["equipment"]
	var keys := eq.keys()
	keys.sort()
	for k: String in keys:
		var it := g.item(int(eq[k]))
		if it == null or GearCatalog.kind(it) != &"armour" or not eats(it):
			continue
		var cover := float((GearCatalog.armour_row(GearCatalog.armour_base(it)).get("coverage", {}) as Dictionary).get("torso", 0.0))
		if cover > most:
			most = cover
			best = it
	return best


# ------------------------------------------------------------------ what it left by the gate

## A sword eaten thin, on flags it has pitted, and the wet way it went under the gate. [NEEDS PC GPU REVIEW] its look.
func _lay_clue() -> void:
	var root := Node3D.new()
	root.name = "OozeClue"
	add_child(root)
	var sword := WeaponMeshFactory.build_item(WeaponMeshFactory.model_of("wpn.blade.arming", "arming_sword"), "arming_sword", "iron")
	if sword != null:
		var rot := StandardMaterial3D.new()
		rot.albedo_color = Color(0.30, 0.20, 0.12)
		rot.roughness = 1.0
		for m: Node in sword.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).material_override = rot
		root.add_child(sword)
		sword.global_position = to_world(CLUE_VOX) + Vector3(0.0, 0.03, 0.0)
		sword.rotation = Vector3(PI * 0.5, 0.6, 0.0)
		sword.scale = Vector3(0.45, 0.8, 0.45)          # there is not much left of it
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color(0.17, 0.24, 0.08)
	wet.roughness = 0.2
	for i in 7:
		var at := CLUE_VOX.lerp(Vector3(GATE_VOX) + Vector3(0.0, 0.0, 10.0), float(i) / 6.0)
		var pit := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.10 + 0.07 * VoxelVolume.hash3(i, 3, 5)
		c.bottom_radius = c.top_radius
		c.height = 0.008
		pit.mesh = c
		pit.material_override = wet
		root.add_child(pit)
		pit.global_position = to_world(at + Vector3((VoxelVolume.hash3(i, 1, 9) - 0.5) * 6.0, 0.0, 0.0)) + Vector3(0.0, 0.006, 0.0)


# ------------------------------------------------------------------ as the fight asks (VaultFoes)

func has_foe(id: String) -> bool:
	return not bestiary.find(id).is_empty()

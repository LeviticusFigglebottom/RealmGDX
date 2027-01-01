class_name GearHolds
extends RefCounted
## How a thing is worked in the hands, per model (stage four, round five: the items lane's thirty new weapons share twelve
## archetypes, and an archetype's name no longer says whether what is in the hand has one edge, two or none: a belt knife cut
## with its back, a club was turned to lead with an edge it has not got). Both views and the gates ask here.
##   edge  &"one": +Z leads, always; &"two": whichever edge is nearer; &"none": nothing to lead with
##   roll  a round haft: the edge is brought onto the cut by rolling the haft in the hands, not by the wrist
##   turn  a second face for the heavy blow: the haft is rolled half round as it is wound up (hammer light, beak heavy)

const ROWS := {
	"arming_sword": [&"two"], "bastard_longsword": [&"two"], "falchion": [&"one"], "battle_axe": [&"one", &"roll"],
	"great_dane_axe": [&"one", &"roll"], "flanged_mace": [&"none"], "lucerne_warhammer": [&"one", &"roll", &"turn"],
	"ash_spear": [&"two", &"roll"], "halberd": [&"one", &"roll"], "rondel_dagger": [&"two"], "recurve_bow": [&"none"], "spell_staff": [&"none"],
	"great_sword": [&"two"], "rapier": [&"two"], "chopper": [&"one"], "belt_knife": [&"one"], "stiletto": [&"two"], "sickle": [&"one"],
	"parrying_dagger": [&"two"], "hatchet": [&"one", &"roll"], "war_pick": [&"one", &"roll"], "woodaxe": [&"one", &"roll"],
	"club": [&"none"], "flail": [&"none"], "warhammer": [&"one", &"roll", &"turn"], "maul": [&"two", &"roll"], "quarterstaff": [&"none"],
	"boar_spear": [&"two", &"roll"], "glaive": [&"one", &"roll"], "pitchfork": [&"none"], "billhook": [&"one", &"roll"], "knuckles": [&"none"],
	"shortbow": [&"none"], "longbow": [&"none"], "crossbow": [&"none"], "sling": [&"none"], "throwing_knife": [&"two"],
	"javelin": [&"none"], "throwing_axe": [&"one", &"roll"], "sling_stone": [&"none"], "oil_flask": [&"none"], "casting_net": [&"none"], "waster": [&"two"],
}


## The model in the hand: its own name, else the archetype it was built as.
static func model(item: Node) -> String:
	return String(item.get_meta(&"model", item.get_meta(&"archetype", ""))) if item != null and is_instance_valid(item) else ""


## &"one" | &"two" | &"none". A model nobody listed leads with either edge, as a plain sword.
static func edge(item: Node) -> StringName:
	return edge_of(model(item))


static func edge_of(name: String) -> StringName:
	return (ROWS[name] as Array)[0] if ROWS.has(name) else &"two"


static func rolls(item: Node) -> bool:
	return &"roll" in (ROWS.get(model(item), []) as Array)


static func turns(item: Node) -> bool:
	return &"turn" in (ROWS.get(model(item), []) as Array)


## A sling's cords (item -Y): hanging plumb from the hand (out 0), or streaming level round it at `angle` (out 1).
static func stream(sling: Node3D, body: Basis, out: float, angle: float) -> void:
	var held := sling.get_parent() as Node3D
	if held == null or not held.is_inside_tree():
		return
	var cord := Vector3.DOWN.slerp(body * Vector3(sin(angle), 0.12, cos(angle)).normalized(), clampf(out, 0.0, 0.999))
	var y := -cord.normalized()
	var x := y.cross(body.z)
	x = x.normalized() if x.length_squared() > 0.001 else body.x
	var b := held.global_basis.orthonormalized().inverse() * Basis(x, y, x.cross(y))
	sling.transform = Transform3D(b, Vector3.ZERO)


## Every weapon the game can put in a hand: [model, archetype], the twelve first. For gates, sheets and tools.
static func every_weapon() -> Array:
	var out: Array = []
	for arch: String in WeaponMeshFactory.list_archetypes():
		out.append([arch, arch])
	for id: String in WeaponMeshFactory.MODEL_OF:
		var m := String(WeaponMeshFactory.MODEL_OF[id])
		if VoxelGear.has_item(m) and not id.begins_with("wpn.unarmed."):
			out.append([m, WeaponMeshFactory.map_weapon_id_to_archetype(id)])
	if VoxelGear.has_item("quarterstaff"):
		out.append(["quarterstaff", "ash_spear"])
	if VoxelGear.has_item("waster"):
		out.append(["waster", "flanged_mace"])          # the hero's loan (ValleyGear.lend_practice_arms): a club's weight
	return out


## "model" or "model@archetype" -> the thing itself, held as its archetype is.
static func make(name: String, tier := "steel") -> Node3D:
	return WeaponMeshFactory.build_item(name.get_slice("@", 0), archetype(name), tier)


static func archetype(name: String) -> String:
	if name.contains("@"):
		return name.get_slice("@", 1)
	for e: Array in every_weapon():
		if e[0] == name:
			return e[1]
	return name

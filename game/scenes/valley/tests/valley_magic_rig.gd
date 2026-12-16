extends RefCounted
## Shared rig for the WS6 valley magic tests: a ValleySpellCaster with one Belorgard cottage on MatterSim (the
## valley site plan's `cottage_nw`: CottageGrammar seed 21, a quarter-turn, so every position goes through the
## site's local<->world transform), player bodies keyed by player_slot, residents, and a fixed 30 Hz loop.
## Not a test (no _initialize): the tests preload it.

## world/grammar/valley_site_plan.gd: _structure("cottage_nw", "cottage", Vector2(-27.0, 11.5), 1, 21, ...)
const SITE := {id = "cottage_nw", kind = "structure", type = "cottage", pos = Vector2(-27.0, 11.5), rot = 1, seed = 21, y = 2.25}

var caster: ValleySpellCaster
var site: ValleyMatterSite
var checks := 0
var fails := 0


func setup(knobs := {}, registry: MatterRegistry = null, data: MagicData = null) -> void:
	caster = ValleySpellCaster.new().setup({knobs = knobs, registry = registry, data = data})
	site = caster.add_site({id = SITE.id, kind = SITE.type, seed = SITE.seed, xf = caster.site_xf(SITE)})


## World point on the yard ground, dx/dz metres from the door (+dz = out into the yard, site frame).
func yard(dx: float, dz: float, up := 0.0) -> Vector3:
	return site.to_world(site.yard(dx, dz, up))


func door_world() -> Vector3:
	return site.to_world(site.door_centre())


## The lower part of the door leaf (0.6 m under its centre): fire climbs, so a door lit low burns through and a door
## lit high leaves its bottom boards standing for a long while.
func door_low_world() -> Vector3:
	return site.to_world(site.door_centre() + Vector3(0, -0.6, 0))


func player(player_slot: int, actor_id: int, at_world: Vector3, person := 0) -> void:
	caster.register_player(player_slot, actor_id, person, func() -> Vector3: return at_world)


## Casts the slot's selected spell from the body's hand at a world point.
func cast_at(player_slot: int, at_world: Vector3, touch := false) -> Dictionary:
	var g: Callable = caster.players[player_slot].getter
	return caster.cast(player_slot, (g.call() as Vector3) + Vector3(0, 1.4, 0), at_world, touch)


func run(n: int) -> void:
	for k in n:
		caster.step_once()


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print(("ok   " if c else "FAIL ") + what)


func free_all() -> void:
	if caster != null:
		caster.free()
		caster = null


## Text of a script's code lines (comments and the SPELLS table dropped), for the no-special-case grep.
static func code_of(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var out := PackedStringArray()
	var in_table := false
	for line: String in f.get_as_text().split("\n"):
		var t := line.strip_edges()
		if t.begins_with("const SPELLS"):
			in_table = true
		if in_table:
			if t == "]":
				in_table = false
			continue
		if t.begins_with("#"):
			continue
		var hash_at := line.find("#")
		out.append(line.substr(0, hash_at) if hash_at >= 0 else line)
	return "\n".join(out)

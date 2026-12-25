class_name M9SpellComposer
extends RefCounted
## Systemic Spell Composer executing directly onto live C++ MatterSim (native in `game/`).
## Reads canonical `data/magic/*.json` & `data/themes/fantasy/magic/schools.json` via `DataRoot`.
## Covers ALL 7 M9 schools:
##   - 5 core physical schools: `heat` (`flame`), `cold` (`frost`), `charge` (`storm`), `earth` (`stone`), `water` (`tide`)
##   - Plus `rot` and `sanctity`
## Forms: `bolt`, `touch`, `cone`, `wave`, `rune`, `ward` (plus `aura`).
## All emergent interactions (wet + electric arc chain, oil + heat flash fire, cold + water ice bridge,
## sanctity vs rot neutralization, metal corrosion -> verdigris/tarnish/rust) arise directly from live
## C++ `MatterSim` physics ops with ZERO special-case combo hacks!
## Strictly `slot: int`-keyed (`MULTIPLAYER_READY.md`) with deterministic `RealmRng` & `$i64` persistence.

const SCHEMA_FORMAT := "m9_spell_composer/2"
const MAX_SLOT := 254

const M9_SCHOOLS: Array[String] = ["heat", "cold", "charge", "water", "earth", "rot", "sanctity"]
const M9_FORMS: Array[String] = ["touch", "bolt", "cone", "wave", "rune", "ward", "aura"]
const DEFAULT_CELL_CAP := 20000
const VALID_SPELLMAKING_MODES: Array[String] = ["free", "tutor_only", "off"]
const RANK_CELL_CAPS := {1: 6000, 2: 10000, 3: 14000, 4: 18000, 5: 20000}
const RANK_FLOORS := {1: 1, 2: 3, 3: 6, 4: 10, 5: 15}
const MAX_STABLE_CONDUCTIVITY := 8.0

## Clean school alias table (accepts canonical substance IDs & common school names; never spell IDs).
const SCHOOL_ALIASES := {
	"heat": "heat",
	"flame": "heat",
	"fire": "heat",
	"pyre": "heat",
	"cold": "cold",
	"frost": "cold",
	"ice": "cold",
	"rime": "cold",
	"charge": "charge",
	"storm": "charge",
	"tempest": "charge",
	"electric": "charge",
	"water": "water",
	"tide": "water",
	"aqua": "water",
	"earth": "earth",
	"stone": "earth",
	"earthcraft": "earth",
	"rot": "rot",
	"blight": "rot",
	"decay": "rot",
	"acid": "rot",
	"sanctity": "sanctity",
	"litany": "sanctity",
	"holy": "sanctity",
}

const LEGALITY_SEVERITY := {
	"benign": 0,
	"utility": 1,
	"harmful": 2,
	"destructive": 3,
	"feared": 4,
	"forbidden": 5,
}

# Loaded canonical data registries
var substances: Dictionary = {}       # id -> dict
var forms: Dictionary = {}            # id -> dict
var modifiers: Dictionary = {}        # id -> dict
var reagents: Dictionary = {}         # tag -> dict
var compose_matrix: Dictionary = {}   # "substance:form" -> dict
var catalogue_spells: Dictionary = {} # id -> dict
var interactions: Dictionary = {}     # id -> dict
var theme_schools: Dictionary = {}    # id -> fantasy theme dict
var theme_forms: Dictionary = {}      # id -> fantasy form dict

# Configurable knobs
var cost_scale := 1.0
var cell_cap := DEFAULT_CELL_CAP
var backlash_scale := 1.0
var enabled_schools: Array[String] = ["heat", "cold", "charge", "water", "earth", "rot", "sanctity"]
var profane_allowed: bool = true
var spellmaking_mode: String = "free"
var rng_salt_mag: int = 0

# Optional audio integration (non-owning)
var sound_bank: SoundBank = null
var audio_bridge: WorldAudioBridge = null
var audio_cue_log: Array[Dictionary] = []

# Deterministic runtime state
var world_seed := 909
var current_tick := 0
var _next_rune_id := 1
var _next_ward_id := 1
var _next_cast_seq := 1
var _slots: Dictionary = {}           # int slot -> Dictionary
var _runes: Dictionary = {}           # int rune_id -> Dictionary
var _wards: Dictionary = {}           # int ward_id -> Dictionary
var _cue_seq: Dictionary = {}         # int slot -> int


## Lightweight live C++ MatterSim arena built directly on canonical `MatterRegistry` & `VoxelPalette`.
class MatterArena extends RefCounted:
	var vol: VoxelVolume
	var pal: VoxelPalette
	var registry: MatterRegistry
	var sim: Object
	var arena_size := Vector3i(48, 20, 48)
	var voxel_size := 1.0 / 16.0
	var ambient_temp_c := 18.0
	var mat_ids: Dictionary = {}
	var ticks_run := 0
	var peak_temp_c := 18.0
	var min_temp_c := 18.0
	var peak_energized := 0
	var peak_arc_segments := 0
	var peak_fire_cells := 0
	var conductivity_clamped: Dictionary = {}

	func create(size := Vector3i(48, 20, 48), vox_s := 1.0 / 16.0, ambient_c := 18.0) -> Dictionary:
		if size.x <= 0 or size.y <= 0 or size.z <= 0 or not is_finite(vox_s) or vox_s <= 0.0 or not is_finite(ambient_c):
			return {"ok": false, "error": "invalid_arena_params"}
		arena_size = size
		voxel_size = vox_s
		ambient_temp_c = ambient_c
		ticks_run = 0
		peak_temp_c = ambient_c
		min_temp_c = ambient_c
		peak_energized = 0
		peak_arc_segments = 0
		peak_fire_cells = 0
		conductivity_clamped.clear()

		pal = VoxelPalette.new(&"matter")
		vol = VoxelVolume.new()
		vol.create(arena_size)
		pal.apply_to(vol)

		registry = MatterRegistry.new().load_all()
		# Explicit pairwise diffusion requires 0.16 * k < 2; clamp high-k crafting metals on this local registry copy.
		for nm: String in registry.order:
			var row: Dictionary = registry.rows[nm]
			if row.has("conductivity"):
				var kv := float(row["conductivity"])
				if not is_finite(kv) or kv > MAX_STABLE_CONDUCTIVITY:
					conductivity_clamped[nm] = kv
					row["conductivity"] = MAX_STABLE_CONDUCTIVITY
				elif kv < 0.0:
					conductivity_clamped[nm] = kv
					row["conductivity"] = 0.0

		sim = ClassDB.instantiate(&"MatterSim")
		sim.call(&"set_ambient", ambient_c)
		sim.call(&"create", arena_size, voxel_size)
		sim.call(&"set_step_rate", 20.0)
		mat_ids = registry.define_into(sim, pal, vol)
		sim.call(&"set_target", vol, 16)
		sim.call(&"set_focus", Vector3(arena_size) * 0.5, float(maxi(arena_size.x, arena_size.z)))
		build_stone_floor(2)
		return {
			"ok": mat_ids.has("air") and int(mat_ids["air"]) == 0 and mat_ids.has("verdigris") and mat_ids.has("tarnish"),
			"material_count": mat_ids.size(),
			"conductivity_clamped": conductivity_clamped.duplicate(),
		}

	func mid(mat_name: String) -> int:
		return int(mat_ids.get(mat_name, -1))

	func inside_cell(c: Vector3i) -> bool:
		return c.x >= 0 and c.y >= 0 and c.z >= 0 and c.x < arena_size.x and c.y < arena_size.y and c.z < arena_size.z

	func set_focus_slots(slot_cells: Dictionary, radius: float = 56.0) -> void:
		if sim == null:
			return
		var safe_r := radius if (is_finite(radius) and radius > 0.0) else 56.0
		var valid: Array[int] = []
		for k in slot_cells:
			if k is int and int(k) >= 0 and int(k) <= MAX_SLOT:
				valid.append(int(k))
		valid.sort()
		var pts := PackedVector3Array()
		for s: int in valid:
			var v: Variant = slot_cells[s]
			if v is Vector3 and (v as Vector3).is_finite():
				pts.append(v as Vector3)
		if pts.is_empty():
			sim.call(&"set_focus", Vector3(arena_size) * 0.5, safe_r)
		else:
			sim.call(&"set_focus_points", pts, safe_r)

	func build_stone_floor(thickness := 2) -> void:
		if not is_instance_valid(sim) or thickness <= 0:
			return
		var th := mini(thickness, arena_size.y)
		sim.call(&"set_op_blame", 0)
		sim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(arena_size.x - 1, th - 1, arena_size.z - 1), mid("stone"), true)

	func paint_box_named(from_c: Vector3i, to_c: Vector3i, mat_name: String, fixed := true, blame_slot := 0) -> int:
		if sim == null:
			return 0
		var m := mid(mat_name)
		if m < 0:
			return 0
		sim.call(&"set_op_blame", clampi(blame_slot, 0, 255))
		var lo := Vector3i(
			clampi(mini(from_c.x, to_c.x), 0, arena_size.x - 1),
			clampi(mini(from_c.y, to_c.y), 0, arena_size.y - 1),
			clampi(mini(from_c.z, to_c.z), 0, arena_size.z - 1)
		)
		var hi := Vector3i(
			clampi(maxi(from_c.x, to_c.x), 0, arena_size.x - 1),
			clampi(maxi(from_c.y, to_c.y), 0, arena_size.y - 1),
			clampi(maxi(from_c.z, to_c.z), 0, arena_size.z - 1)
		)
		sim.call(&"paint_box", lo, hi, m, fixed)
		return (hi.x - lo.x + 1) * (hi.y - lo.y + 1) * (hi.z - lo.z + 1)

	func paint_box_open(from_c: Vector3i, to_c: Vector3i, mat_name: String, fixed := true, blame_slot := 0) -> int:
		if sim == null:
			return 0
		var m := mid(mat_name)
		if m <= 0:
			return 0
		sim.call(&"set_op_blame", clampi(blame_slot, 0, 255))
		var lo := Vector3i(
			clampi(mini(from_c.x, to_c.x), 0, arena_size.x - 1),
			clampi(mini(from_c.y, to_c.y), 0, arena_size.y - 1),
			clampi(mini(from_c.z, to_c.z), 0, arena_size.z - 1)
		)
		var hi := Vector3i(
			clampi(maxi(from_c.x, to_c.x), 0, arena_size.x - 1),
			clampi(maxi(from_c.y, to_c.y), 0, arena_size.y - 1),
			clampi(maxi(from_c.z, to_c.z), 0, arena_size.z - 1)
		)
		var painted := 0
		for y in range(lo.y, hi.y + 1):
			for z in range(lo.z, hi.z + 1):
				for x in range(lo.x, hi.x + 1):
					if int(sim.call(&"get_cell", Vector3i(x, y, z))) == 0:
						sim.call(&"set_cell", Vector3i(x, y, z), m, fixed)
						painted += 1
		return painted

	func paint_sphere_air_only(center: Vector3, radius: float, mat_id: int, blame_slot := 0) -> int:
		if sim == null or mat_id <= 0 or radius <= 0.0:
			return 0
		sim.call(&"set_op_blame", clampi(blame_slot, 0, 255))
		var x0 := clampi(int(floor(center.x - radius)), 0, arena_size.x - 1)
		var y0 := clampi(int(floor(center.y - radius)), 0, arena_size.y - 1)
		var z0 := clampi(int(floor(center.z - radius)), 0, arena_size.z - 1)
		var x1 := clampi(int(ceil(center.x + radius)), 0, arena_size.x - 1)
		var y1 := clampi(int(ceil(center.y + radius)), 0, arena_size.y - 1)
		var z1 := clampi(int(ceil(center.z + radius)), 0, arena_size.z - 1)
		var r2 := radius * radius
		var painted := 0
		for y in range(y0, y1 + 1):
			for z in range(z0, z1 + 1):
				for x in range(x0, x1 + 1):
					var dx := center.x - (float(x) + 0.5)
					var dy := center.y - (float(y) + 0.5)
					var dz := center.z - (float(z) + 0.5)
					if dx * dx + dy * dy + dz * dz <= r2:
						if int(sim.call(&"get_cell", Vector3i(x, y, z))) == 0:
							sim.call(&"set_cell", Vector3i(x, y, z), mat_id, false)
							painted += 1
		return painted

	func step_ticks(n: int) -> Dictionary:
		if sim == null or n <= 0:
			return {"ticks_run": ticks_run, "energized": 0, "arcs": 0}
		var last_energized := 0
		var last_arcs := 0
		for _i in n:
			sim.call(&"step_once")
			ticks_run += 1
			var st: Dictionary = sim.call(&"get_stats")
			last_energized = int(st.get("energized", 0))
			peak_energized = maxi(peak_energized, last_energized)
			var arcs: PackedVector3Array = sim.call(&"get_arcs")
			last_arcs = arcs.size() / 2
			peak_arc_segments = maxi(peak_arc_segments, last_arcs)
		var center := Vector3(arena_size) * 0.5
		var rad := float(maxi(arena_size.x, maxi(arena_size.y, arena_size.z))) * 0.6
		var s: Dictionary = sim.call(&"sample", center, rad)
		peak_temp_c = maxf(peak_temp_c, float(s.get("hottest", ambient_temp_c)))
		min_temp_c = minf(min_temp_c, float(s.get("coldest", ambient_temp_c)))
		peak_fire_cells = maxi(peak_fire_cells, count_material("fire"))
		return {
			"ticks_run": ticks_run,
			"energized": last_energized,
			"peak_energized": peak_energized,
			"arcs": last_arcs,
			"peak_arcs": peak_arc_segments,
			"hottest": float(s.get("hottest", ambient_temp_c)),
			"coldest": float(s.get("coldest", ambient_temp_c)),
			"peak_temp_c": peak_temp_c,
			"min_temp_c": min_temp_c,
		}

	func count_material(mat_name: String) -> int:
		return count_material_in_box(mat_name, Vector3i.ZERO, arena_size - Vector3i.ONE)

	func count_material_in_box(mat_name: String, lo: Vector3i, hi: Vector3i) -> int:
		if sim == null:
			return 0
		var target_id := mid(mat_name)
		if target_id < 0:
			return 0
		var x0 := clampi(mini(lo.x, hi.x), 0, arena_size.x - 1)
		var y0 := clampi(mini(lo.y, hi.y), 0, arena_size.y - 1)
		var z0 := clampi(mini(lo.z, hi.z), 0, arena_size.z - 1)
		var x1 := clampi(maxi(lo.x, hi.x), 0, arena_size.x - 1)
		var y1 := clampi(maxi(lo.y, hi.y), 0, arena_size.y - 1)
		var z1 := clampi(maxi(lo.z, hi.z), 0, arena_size.z - 1)
		var cnt := 0
		for y in range(y0, y1 + 1):
			for z in range(z0, z1 + 1):
				for x in range(x0, x1 + 1):
					if int(sim.call(&"get_cell", Vector3i(x, y, z))) == target_id:
						cnt += 1
		return cnt

	func peak_charge_in_box(lo: Vector3i, hi: Vector3i) -> int:
		if sim == null:
			return 0
		var x0 := clampi(mini(lo.x, hi.x), 0, arena_size.x - 1)
		var y0 := clampi(mini(lo.y, hi.y), 0, arena_size.y - 1)
		var z0 := clampi(mini(lo.z, hi.z), 0, arena_size.z - 1)
		var x1 := clampi(maxi(lo.x, hi.x), 0, arena_size.x - 1)
		var y1 := clampi(maxi(lo.y, hi.y), 0, arena_size.y - 1)
		var z1 := clampi(maxi(lo.z, hi.z), 0, arena_size.z - 1)
		var best := 0
		for y in range(y0, y1 + 1):
			for z in range(z0, z1 + 1):
				for x in range(x0, x1 + 1):
					var ch := int(sim.call(&"get_charge", Vector3i(x, y, z)))
					if ch > best:
						best = ch
		return best

	func blame_cells_for(blame_slot: int) -> int:
		if sim == null or blame_slot < 0 or blame_slot > 255:
			return 0
		var hist: PackedInt32Array = sim.call(&"blame_histogram", Vector3i.ZERO, arena_size - Vector3i.ONE)
		return int(hist[blame_slot]) if blame_slot < hist.size() else 0

	func sample_zone(center: Vector3, radius: float) -> Dictionary:
		if sim == null:
			return {}
		return sim.call(&"sample", center, radius)

	func probe_cell(cell: Vector3i) -> Dictionary:
		if sim == null or not inside_cell(cell):
			return {}
		return sim.call(&"probe", cell)


func _init(p_world_seed: int = 909) -> void:
	world_seed = p_world_seed
	load_data()


static func create_matter_arena(size := Vector3i(48, 20, 48), vox_s := 1.0 / 16.0, ambient_c := 18.0) -> MatterArena:
	var a := MatterArena.new()
	a.create(size, vox_s, ambient_c)
	return a


static func is_valid_slot(v: Variant) -> bool:
	return v is int and not (v is bool) and int(v) >= 0 and int(v) <= MAX_SLOT


static func is_valid_finite(v: Variant) -> bool:
	return (v is int or v is float) and not (v is bool) and is_finite(float(v))


static func is_valid_int(v: Variant) -> bool:
	return v is int and not (v is bool)


static func _parse_slot_key(k: Variant) -> Dictionary:
	if k is int and not (k is bool):
		var iv := int(k)
		return {"ok": iv >= 0 and iv <= MAX_SLOT, "slot": iv}
	if k is String or k is StringName:
		var s := String(k).strip_edges()
		if s.is_valid_int():
			var iv := s.to_int()
			return {"ok": iv >= 0 and iv <= MAX_SLOT, "slot": iv}
	return {"ok": false, "slot": -1}


static func normalize_school(raw_school: String) -> String:
	var key := raw_school.strip_edges().to_lower()
	return String(SCHOOL_ALIASES.get(key, ""))


func load_data() -> Dictionary:
	substances.clear()
	forms.clear()
	modifiers.clear()
	reagents.clear()
	compose_matrix.clear()
	catalogue_spells.clear()
	interactions.clear()
	theme_schools.clear()
	theme_forms.clear()

	var sub_doc: Variant = DataRoot.load_json("magic/substances.json")
	if sub_doc is Dictionary:
		for row_v in (sub_doc as Dictionary).get("substances", []):
			if row_v is Dictionary:
				var row: Dictionary = row_v
				var sid := String(row.get("id", ""))
				if sid != "":
					substances[sid] = row

	var form_doc: Variant = DataRoot.load_json("magic/forms.json")
	if form_doc is Dictionary:
		for row_v in (form_doc as Dictionary).get("forms", []):
			if row_v is Dictionary:
				var row: Dictionary = row_v
				var fid := String(row.get("id", ""))
				if fid != "":
					forms[fid] = row

	var mod_doc: Variant = DataRoot.load_json("magic/modifiers.json")
	if mod_doc is Dictionary:
		for row_v in (mod_doc as Dictionary).get("modifiers", []):
			if row_v is Dictionary:
				var row: Dictionary = row_v
				var mid := String(row.get("id", ""))
				if mid != "":
					modifiers[mid] = row

	var reag_doc: Variant = DataRoot.load_json("magic/reagents.json")
	if reag_doc is Dictionary:
		for row_v in (reag_doc as Dictionary).get("reagents", []):
			if row_v is Dictionary:
				var row: Dictionary = row_v
				var tag := String(row.get("tag", ""))
				if tag != "":
					reagents[tag] = row

	var cmp_doc: Variant = DataRoot.load_json("magic/compose.json")
	if cmp_doc is Dictionary:
		for row_v in (cmp_doc as Dictionary).get("matrix", []):
			if row_v is Dictionary:
				var row: Dictionary = row_v
				var key := "%s:%s" % [String(row.get("substance", "")), String(row.get("form", ""))]
				compose_matrix[key] = row

	var sp_doc: Variant = DataRoot.load_json("magic/spells.json")
	if sp_doc is Dictionary:
		for row_v in (sp_doc as Dictionary).get("spells", []):
			if row_v is Dictionary:
				var row: Dictionary = row_v
				var spid := String(row.get("id", ""))
				if spid != "":
					catalogue_spells[spid] = row

	var int_doc: Variant = DataRoot.load_json("magic/interactions.json")
	if int_doc is Dictionary:
		for row_v in (int_doc as Dictionary).get("interactions", []):
			if row_v is Dictionary:
				var row: Dictionary = row_v
				var iid := String(row.get("id", ""))
				if iid != "":
					interactions[iid] = row

	var th_doc: Variant = DataRoot.load_json(DataPacks.theme_rel("magic/schools.json"))
	if th_doc is Dictionary:
		theme_schools = (th_doc as Dictionary).get("schools", {})
		theme_forms = (th_doc as Dictionary).get("forms", {})

	return {
		"ok": m9_school_ids().size() == 7 and forms.size() >= 7 and not catalogue_spells.is_empty(),
		"m9_schools": m9_school_ids(),
		"forms_count": forms.size(),
		"modifiers_count": modifiers.size(),
		"reagents_count": reagents.size(),
		"catalogue_spells": catalogue_spells.size(),
		"interactions_count": interactions.size(),
	}


func m9_school_ids() -> Array[String]:
	var out: Array[String] = []
	for sid: String in M9_SCHOOLS:
		if substances.has(sid):
			out.append(sid)
	return out


func configure(opts: Dictionary) -> Dictionary:
	if opts.has("cost_scale") or opts.has("magic.cost_scale"):
		var raw_cs: Variant = opts.get("cost_scale", opts.get("magic.cost_scale"))
		if not is_valid_finite(raw_cs) or float(raw_cs) <= 0.0:
			return {"ok": false, "error": "invalid_cost_scale"}
		cost_scale = clampf(float(raw_cs), 0.25, 3.0)
	if opts.has("cell_cap") or opts.has("magic.cell_cap"):
		var raw_cc: Variant = opts.get("cell_cap", opts.get("magic.cell_cap"))
		if not is_valid_int(raw_cc) or int(raw_cc) < 100:
			return {"ok": false, "error": "invalid_cell_cap"}
		cell_cap = int(raw_cc)
	if opts.has("backlash_scale") or opts.has("magic.backlash"):
		var raw_bs: Variant = opts.get("backlash_scale", opts.get("magic.backlash"))
		if not is_valid_finite(raw_bs) or float(raw_bs) < 0.0:
			return {"ok": false, "error": "invalid_backlash_scale"}
		backlash_scale = clampf(float(raw_bs), 0.0, 3.0)
	if opts.has("magic.schools") and opts["magic.schools"] is Array:
		var clean_s: Array[String] = []
		for sv in (opts["magic.schools"] as Array):
			var ns := normalize_school(String(sv))
			if ns != "" and not (ns in clean_s):
				clean_s.append(ns)
		enabled_schools = clean_s
	if opts.has("magic.profane") or opts.has("profane_allowed"):
		profane_allowed = bool(opts.get("magic.profane", opts.get("profane_allowed", true)))
	if opts.has("magic.spellmaking") or opts.has("spellmaking_mode"):
		var raw_sm := String(opts.get("magic.spellmaking", opts.get("spellmaking_mode", "free"))).strip_edges().to_lower()
		if not (raw_sm in VALID_SPELLMAKING_MODES):
			return {"ok": false, "error": "invalid_spellmaking_mode", "mode": raw_sm}
		spellmaking_mode = raw_sm
	if opts.has("rng.salt.mag"):
		rng_salt_mag = RealmRng.sanitize_salt(opts["rng.salt.mag"])
	return {
		"ok": true,
		"cost_scale": cost_scale,
		"cell_cap": cell_cap,
		"backlash_scale": backlash_scale,
		"enabled_schools": enabled_schools.duplicate(),
		"profane_allowed": profane_allowed,
		"spellmaking_mode": spellmaking_mode,
	}


func apply_knobs(overrides: Dictionary) -> void:
	if overrides.is_empty():
		return
	configure(overrides)


# ------------------------------------------------------------------ Audio Integration

func attach_sound_bank(bank: SoundBank) -> void:
	sound_bank = bank


func attach_audio_bridge(bridge: WorldAudioBridge) -> void:
	audio_bridge = bridge
	if is_instance_valid(bridge) and is_instance_valid(bridge.sound_bank):
		sound_bank = bridge.sound_bank


func detach_audio() -> void:
	sound_bank = null
	audio_bridge = null


func _emit_spell_cue(cue: StringName, slot: int, pos: Vector3 = Vector3.ZERO, caption: String = "") -> void:
	var safe_slot := maxi(0, slot)
	var seq := int(_cue_seq.get(safe_slot, 0)) + 1
	_cue_seq[safe_slot] = seq
	var rec := {"cue": cue, "slot": safe_slot, "played": false}
	var bank: SoundBank = sound_bank
	if bank == null and is_instance_valid(audio_bridge):
		bank = audio_bridge.sound_bank
	if is_instance_valid(bank):
		var u := RealmRng.draw_f01(world_seed, safe_slot, RealmRng.STREAM_CNT_TEXT, RealmRng.hash_string(String(cue)), seq)
		var receipt := bank.play_3d(cue, pos, SoundBank.BUS_SFX, world_seed, safe_slot, 0.96 + u * 0.08, 0.0, 28.0, caption)
		rec["played"] = bool(receipt.get("ok", false))
	audio_cue_log.append(rec)
	if audio_cue_log.size() > 128:
		audio_cue_log.pop_front()


# ------------------------------------------------------------------ Player Slot Management

func register_slot(slot: int, opts: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot"}
	if _slots.has(slot):
		return {"ok": false, "error": "slot_already_registered"}
	var wits := int(opts.get("wits", 65))
	var presence := int(opts.get("presence", 55))
	var default_skill := int(opts.get("skill", 60))
	if wits < 0 or wits > 100 or presence < 0 or presence > 100 or default_skill < 0 or default_skill > 100:
		return {"ok": false, "error": "invalid_caster_stats"}
	var skills := {}
	for sid: String in M9_SCHOOLS:
		skills[sid] = default_skill
	var max_w := _compute_max_will(wits, presence, skills)
	var start_will := float(opts.get("will", max_w))
	if not is_valid_finite(start_will) or start_will < 0.0:
		return {"ok": false, "error": "invalid_starting_will"}
	var blame_slot := clampi(10 + (slot % 200), 1, 250)
	_slots[slot] = {
		"slot": slot,
		"wits": wits,
		"presence": presence,
		"max_will": max_w,
		"will": minf(start_will, max_w),
		"will_debt": 0.0,
		"blame_slot": blame_slot,
		"skills": skills,
		"casts_total": 0,
		"casts_by_school": {"heat": 0, "cold": 0, "charge": 0, "water": 0, "earth": 0, "rot": 0, "sanctity": 0},
		"backlashes": 0,
		"combos_discovered": [],
		"cast_log": [],
	}
	return {"ok": true, "slot": slot, "max_will": max_w, "blame_slot": blame_slot}


func unregister_slot(slot: int) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	_slots.erase(slot)
	return {"ok": true}


func has_slot(slot: int) -> bool:
	return _slots.has(slot)


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for k in _slots:
		out.append(int(k))
	out.sort()
	return out


func get_slot_state(slot: int) -> Dictionary:
	if not _slots.has(slot):
		return {}
	return (_slots[slot] as Dictionary).duplicate(true)


func set_slot_will(slot: int, amount: float) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not is_valid_finite(amount) or amount < 0.0:
		return {"ok": false, "error": "invalid_will_amount"}
	var st: Dictionary = _slots[slot]
	st["will"] = minf(amount, float(st["max_will"]))
	st["will_debt"] = 0.0
	return {"ok": true, "will": st["will"]}


func _compute_max_will(wits: int, presence: int, skills: Dictionary) -> float:
	var vals: Array[int] = []
	for k in skills:
		vals.append(int(skills[k]))
	vals.sort()
	vals.reverse()
	var best := float(vals[0]) if vals.size() > 0 else 0.0
	var second := float(vals[1]) if vals.size() > 1 else 0.0
	return roundf(30.0 + 0.5 * float(wits) + 0.3 * float(presence) + 0.5 * ((best + second) * 0.5))


# ------------------------------------------------------------------ Spell Composer (Form x Substance + Modifiers + Reagents)

func compose_spell(raw_substance: String, raw_form: String, mod_ids: Array = [], opts: Dictionary = {}) -> Dictionary:
	if spellmaking_mode == "off":
		return {"ok": false, "error": "spellmaking_disabled"}
	if spellmaking_mode == "tutor_only" and not bool(opts.get("with_tutor", false)):
		return {"ok": false, "error": "spellmaking_requires_tutor"}
	var substance_id := normalize_school(raw_substance)
	if substance_id == "" or not (substance_id in M9_SCHOOLS) or not substances.has(substance_id):
		return {"ok": false, "error": "unknown_or_disabled_school", "substance": raw_substance}
	if not (substance_id in enabled_schools):
		return {"ok": false, "error": "school_disabled_by_knob", "substance": substance_id}
	var form_id := raw_form.strip_edges().to_lower()
	if not (form_id in M9_FORMS) or not forms.has(form_id):
		return {"ok": false, "error": "unknown_or_disabled_form", "form": raw_form}

	var sub: Dictionary = substances[substance_id]
	var frm: Dictionary = forms[form_id]

	var clean_mods: Array[String] = []
	var radius_mult := 1.0
	var intensity_mult := 1.0
	var lifetime_mult := 1.0
	var mod_cost_mult := 1.0
	var witness_mult := 1.0
	var is_profane := false
	var min_rank := 2 if form_id in ["cone", "rune", "ward", "wave", "aura"] else 1

	for mv in mod_ids:
		var mid := String(mv)
		if not modifiers.has(mid):
			return {"ok": false, "error": "unknown_modifier", "modifier": mid}
		if mid in clean_mods:
			return {"ok": false, "error": "duplicate_modifier", "modifier": mid}
		var mrow: Dictionary = modifiers[mid]
		if String(mrow.get("rollout", "")) != "M9":
			return {"ok": false, "error": "modifier_not_in_m9", "modifier": mid}
		var eff: Dictionary = mrow.get("effect", {})
		if eff.has("applies_to") and not (form_id in (eff["applies_to"] as Array)):
			return {"ok": false, "error": "modifier_form_mismatch", "modifier": mid, "form": form_id}
		if eff.has("applies_to_substances") and not (substance_id in (eff["applies_to_substances"] as Array)):
			return {"ok": false, "error": "modifier_substance_mismatch", "modifier": mid, "substance": substance_id}
		clean_mods.append(mid)
		min_rank = maxi(min_rank, int(mrow.get("rank", 1)))
		mod_cost_mult *= float(mrow.get("cost_mult", 1.0))
		if eff.has("radius_mult"):
			radius_mult *= float(eff["radius_mult"])
		if eff.has("intensity_mult"):
			intensity_mult *= float(eff["intensity_mult"])
		if eff.has("lifetime_mult"):
			lifetime_mult *= float(eff["lifetime_mult"])
		if eff.has("witness_radius_mult"):
			witness_mult *= float(eff["witness_radius_mult"])
		if mid == "profane":
			if not profane_allowed:
				return {"ok": false, "error": "profane_disabled"}
			is_profane = true

	var bound_reagent := String(opts.get("reagent", "")).strip_edges()
	if bound_reagent != "":
		if not reagents.has(bound_reagent):
			return {"ok": false, "error": "unknown_reagent", "reagent": bound_reagent}
		var rrow: Dictionary = reagents[bound_reagent]
		var rsubs: Array = rrow.get("substances", [])
		var sub_match := ("*" in rsubs) or (substance_id in rsubs) or (is_profane and substance_id == "sanctity" and ("sanctity_profane" in rsubs))
		if not sub_match:
			return {"ok": false, "error": "reagent_substance_mismatch", "reagent": bound_reagent, "substance": substance_id}
		intensity_mult *= float(rrow.get("intensity_mult", 1.0))

	var rank := clampi(int(opts.get("rank", maxi(min_rank, 3))), 1, 5)
	var biome_mult := float(opts.get("biome_mult", 1.0))
	if not is_valid_finite(biome_mult) or biome_mult <= 0.0:
		return {"ok": false, "error": "invalid_biome_mult"}

	var base_radius := float(frm.get("radius_cells", 5))
	var eff_radius := maxf(1.0, base_radius * radius_mult)
	var cells_touched := _estimate_cells(substance_id, form_id, eff_radius, frm)
	var effective_cap := mini(cell_cap, int(RANK_CELL_CAPS.get(rank, DEFAULT_CELL_CAP)))
	if cells_touched > effective_cap:
		return {
			"ok": false,
			"error": "exceeds_cell_cap",
			"cells_touched": cells_touched,
			"cell_cap": effective_cap,
		}

	var size_term := maxf(0.25, float(cells_touched) / 2145.0)
	var base_cost := float(sub.get("base_cost", 6))
	var form_mult := float(frm.get("cost_mult", 1.0))
	var raw_cost := base_cost * form_mult * size_term * mod_cost_mult * biome_mult * cost_scale
	if is_profane:
		raw_cost *= 0.85
	var will_cost := maxi(int(RANK_FLOORS.get(rank, 1)), int(round(raw_cost)))

	var legality_class := String(sub.get("legality_base", "utility"))
	if form_id == "wave" and substance_id in ["heat", "water", "earth"]:
		legality_class = "destructive"
	elif form_id in ["rune", "ward"] and substance_id == "heat":
		legality_class = "destructive"
	if is_profane:
		legality_class = "forbidden"

	var th_sub: Dictionary = theme_schools.get(substance_id, {})
	var th_frm: Dictionary = theme_forms.get(form_id, {})
	var school_name := String(th_sub.get("school", substance_id.capitalize()))
	if is_profane and th_sub.has("profane"):
		school_name = String((th_sub["profane"] as Dictionary).get("school", "Black " + school_name))
	var form_name := String(th_frm.get("name", form_id.capitalize()))
	var display_name := "%s %s" % [school_name, form_name]
	if not clean_mods.is_empty():
		display_name += " (%s)" % ", ".join(clean_mods)

	var matrix_key := "%s:%s" % [substance_id, form_id]
	var matrix_row: Dictionary = compose_matrix.get(matrix_key, {})
	var recipe_hash := RealmRng.hash_variant({
		"substance": substance_id,
		"form": form_id,
		"modifiers": clean_mods,
		"reagent": bound_reagent,
	}).substr(0, 16)

	return {
		"ok": true,
		"id": "custom_%s_%s" % [substance_id, form_id],
		"display_name": display_name,
		"substance": substance_id,
		"school": String(sub.get("school", "school." + substance_id)),
		"school_name": school_name,
		"form": form_id,
		"modifiers": clean_mods,
		"rank": rank,
		"radius_cells": eff_radius,
		"intensity_mult": snappedf(intensity_mult, 0.001),
		"lifetime_mult": snappedf(lifetime_mult, 0.001),
		"cells_touched": cells_touched,
		"will_cost": will_cost,
		"legality_class": legality_class,
		"witness_radius_m": float(frm.get("witness_radius_m", 15.0)) * witness_mult,
		"profane": is_profane,
		"bound_reagent": bound_reagent,
		"counters": (sub.get("counters", []) as Array).duplicate(),
		"op_template": String(matrix_row.get("op_template", "")),
		"act_tag": "spell.custom." + recipe_hash.substr(0, 8),
		"recipe_hash": recipe_hash,
	}


func _estimate_cells(substance_id: String, form_id: String, eff_radius: float, frm: Dictionary) -> int:
	if substance_id == "charge":
		match form_id:
			"touch": return 640
			"bolt": return 2400
			"cone": return 3360
			"wave": return 3840
			"rune": return 1920
			"aura": return 1600
			"ward": return 960
	var sphere_vol := 4.18879 * pow(eff_radius, 3.0)
	match form_id:
		"touch", "bolt", "rune":
			return int(round(sphere_vol))
		"cone":
			var sc := eff_radius / 9.0
			return int(round(4.18879 * (pow(3.0 * sc, 3.0) + pow(5.0 * sc, 3.0) + pow(7.0 * sc, 3.0) + pow(9.0 * sc, 3.0))))
		"wave":
			return int(round(8.0 * sphere_vol))
		"aura":
			return int(frm.get("pulse_cells", 1200))
		"ward":
			var box: Array = frm.get("box_cells", [48, 32, 4])
			return int(box[0]) * int(box[1]) * int(box[2])
	return int(round(sphere_vol))


# ------------------------------------------------------------------ Live MatterSim Execution

func cast_spell(
	slot: int,
	arena: MatterArena,
	recipe: Dictionary,
	origin_cell: Vector3,
	aim_dir: Vector3 = Vector3(1.0, 0.0, 0.0),
	opts: Dictionary = {}
) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if arena == null or arena.sim == null:
		return {"ok": false, "error": "null_arena"}
	if not bool(recipe.get("ok", false)):
		return {"ok": false, "error": String(recipe.get("error", "invalid_recipe"))}
	if not origin_cell.is_finite() or not aim_dir.is_finite():
		return {"ok": false, "error": "non_finite_vector"}

	var substance := String(recipe.get("substance", ""))
	var form := String(recipe.get("form", ""))
	if not (substance in M9_SCHOOLS) or not (form in M9_FORMS):
		return {"ok": false, "error": "invalid_recipe_ids"}

	var st: Dictionary = _slots[slot]
	var cost := float(recipe.get("will_cost", 1))
	var allow_overcast := bool(opts.get("allow_overcast", false))
	var cur_will := float(st["will"])
	var max_will := float(st["max_will"])

	if cur_will < cost:
		if not allow_overcast:
			return {
				"ok": false,
				"error": "insufficient_will",
				"will_available": cur_will,
				"will_cost": cost,
			}
		var overspend := cost - cur_will
		if overspend > max_will * 0.5:
			return {
				"ok": false,
				"error": "overcast_limit_exceeded",
				"overspend": overspend,
				"max_debt": max_will * 0.5,
			}
		st["will"] = 0.0
		st["will_debt"] = float(st["will_debt"]) + overspend
	else:
		st["will"] = cur_will - cost

	var dir := aim_dir.normalized() if aim_dir.length_squared() > 0.0001 else Vector3(1.0, 0.0, 0.0)
	var blame_slot := int(st["blame_slot"])
	var intensity := float(recipe.get("intensity_mult", 1.0))
	var is_profane := bool(recipe.get("profane", false))
	var reagent := String(recipe.get("bound_reagent", ""))

	var backlashed := false
	var backlash_chance := 0.0
	if float(st["will_debt"]) > 0.0 and backlash_scale > 0.0:
		backlash_chance = clampf((float(st["will_debt"]) / maxf(1.0, max_will)) * 2.0 * backlash_scale, 0.0, 1.0)
		var mag_seed := RealmRng.salt_seed(world_seed, rng_salt_mag)
		var roll := RealmRng.draw_f01(mag_seed, slot, RealmRng.STREAM_MAG_BACKLASH, current_tick, _next_cast_seq)
		if roll < backlash_chance:
			backlashed = true
			st["backlashes"] = int(st["backlashes"]) + 1

	var exec_summary := {}
	if form == "rune":
		exec_summary = _arm_rune(slot, blame_slot, arena, recipe, origin_cell)
	elif form == "ward":
		exec_summary = _deploy_ward(slot, blame_slot, arena, recipe, origin_cell, dir)
	else:
		exec_summary = _apply_substance_ops(blame_slot, arena, substance, form, origin_cell, dir, intensity, is_profane, reagent)

	var cast_id := _next_cast_seq
	_next_cast_seq += 1
	st["casts_total"] = int(st["casts_total"]) + 1
	var cbs: Dictionary = st["casts_by_school"]
	cbs[substance] = int(cbs.get(substance, 0)) + 1
	var skills: Dictionary = st["skills"]
	var cur_sk := int(skills.get(substance, 0))
	if cur_sk < 100:
		var gain := maxi(1, int(round((cost * 0.4) / (10.0 + 0.6 * float(cur_sk)) * 10.0)))
		skills[substance] = mini(100, cur_sk + gain)
		st["max_will"] = _compute_max_will(int(st["wits"]), int(st["presence"]), skills)

	var log_arr: Array = st["cast_log"]
	log_arr.append({
		"cast_id": cast_id,
		"tick_i64": RealmRng.to_hex64(current_tick),
		"substance": substance,
		"form": form,
		"will_cost": int(cost),
		"backlashed": backlashed,
	})
	if log_arr.size() > 64:
		log_arr.remove_at(0)

	var world_pos := origin_cell * arena.voxel_size
	_emit_spell_cue(StringName("spell_%s_cast" % substance), slot, world_pos)
	if form == "ward" and substance == "sanctity":
		_emit_spell_cue(&"matter_sanctity_ward", slot, world_pos)
	elif form != "rune":
		_emit_spell_cue(StringName("spell_%s_impact" % substance), slot, world_pos)

	return {
		"ok": true,
		"cast_id": cast_id,
		"slot": slot,
		"blame_slot": blame_slot,
		"substance": substance,
		"form": form,
		"display_name": String(recipe.get("display_name", "")),
		"will_cost": cost,
		"will_remaining": float(st["will"]),
		"will_debt": float(st["will_debt"]),
		"backlash_chance": snappedf(backlash_chance, 0.001),
		"backlashed": backlashed,
		"exec": exec_summary,
	}


func _apply_substance_ops(
	blame_slot: int,
	arena: MatterArena,
	substance: String,
	form: String,
	origin: Vector3,
	dir: Vector3,
	intensity: float,
	is_profane: bool,
	reagent: String
) -> Dictionary:
	var sim := arena.sim
	sim.call(&"set_op_blame", blame_slot)
	var ops_emitted := 0
	var affected_centers: Array[Vector3] = []

	match form:
		"touch", "bolt", "rune":
			affected_centers.append(origin)
		"cone":
			for k in 4:
				affected_centers.append(origin + dir * float(2 + k * 3))
		"wave":
			for k in 8:
				affected_centers.append(origin + dir * float(k * 2.2))
		"aura":
			for k in 4:
				var ang := float(k) * (PI * 0.5)
				affected_centers.append(origin + Vector3(cos(ang) * 3.0, 0.0, sin(ang) * 3.0))

	var r_base := 3.5 if form == "touch" else (4.5 if form == "bolt" else (4.0 if form == "wave" else 5.0))
	if form == "rune":
		r_base = 6.0

	match substance:
		"heat":
			var deg := (520.0 if form != "wave" else 420.0) * intensity
			var flame_mat := arena.mid("profane_fire" if is_profane else "ember_motes")
			for c: Vector3 in affected_centers:
				sim.call(&"add_heat", c, r_base, deg)
				if flame_mat > 0:
					arena.paint_sphere_air_only(c + Vector3(0.0, 1.0, 0.0), maxf(1.5, r_base * 0.45), flame_mat, blame_slot)
				ops_emitted += 2
		"cold":
			var deg := (-340.0 if form != "wave" else -420.0) * intensity
			var mist_mat := arena.mid("frost_mist")
			var ice_mat := arena.mid("rime_ice")
			for c: Vector3 in affected_centers:
				sim.call(&"add_heat", c, r_base, deg)
				if mist_mat > 0:
					arena.paint_sphere_air_only(c + Vector3(0.0, 1.0, 0.0), maxf(1.5, r_base * 0.5), mist_mat, blame_slot)
				if form == "rune" and ice_mat > 0:
					var ci := Vector3i(int(round(c.x)), int(round(c.y)), int(round(c.z)))
					arena.paint_box_open(ci + Vector3i(-3, 0, -3), ci + Vector3i(3, 0, 3), "rime_ice", true, blame_slot)
				ops_emitted += 2
		"charge":
			var base_pwr := 160.0 if form != "wave" else 120.0
			if reagent == "reagent.storm":
				base_pwr += 40.0
			var pwr := clampf(base_pwr * intensity, 40.0, 255.0)
			var dur := 0.40 if form != "touch" else 0.20
			for c: Vector3 in affected_centers:
				sim.call(&"discharge", c, pwr, dur)
				ops_emitted += 1
		"water":
			var liq_name := "brine" if reagent == "reagent.salt" else "spring_water"
			var liq_mat := arena.mid(liq_name)
			for c: Vector3 in affected_centers:
				if liq_mat > 0:
					sim.call(&"paint", c, r_base, liq_mat, false, false)
				ops_emitted += 1
		"earth":
			var mat_name := "loose_earth" if form == "cone" else "conjured_stone"
			var mat_id := arena.mid(mat_name)
			for c: Vector3 in affected_centers:
				if mat_id > 0:
					if form == "rune":
						var ci := Vector3i(int(round(c.x)), int(round(c.y)), int(round(c.z)))
						arena.paint_box_open(ci + Vector3i(-2, 0, -2), ci + Vector3i(2, 3, 2), "conjured_stone", true, blame_slot)
					else:
						sim.call(&"paint", c, minf(3.0, r_base * 0.65), mat_id, false, true)
				ops_emitted += 1
		"rot":
			var ooze_mat := arena.mid("rot_ooze")
			var fume_mat := arena.mid("rot_fumes")
			for c: Vector3 in affected_centers:
				if ooze_mat > 0:
					sim.call(&"paint", c, maxf(2.5, r_base * 0.75), ooze_mat, false, false)
				if fume_mat > 0:
					arena.paint_sphere_air_only(c + Vector3(0.0, 1.8, 0.0), maxf(2.0, r_base * 0.55), fume_mat, blame_slot)
				ops_emitted += 2
		"sanctity":
			var liq_mat := arena.mid("profane_water" if is_profane else "sanctified_water")
			var gas_mat := arena.mid("profane_mist" if is_profane else "sanctity_motes")
			for c: Vector3 in affected_centers:
				if liq_mat > 0:
					sim.call(&"paint", c, maxf(2.5, r_base * 0.65), liq_mat, false, false)
				if gas_mat > 0:
					arena.paint_sphere_air_only(c + Vector3(0.0, 2.0, 0.0), maxf(2.5, r_base * 0.7), gas_mat, blame_slot)
				ops_emitted += 2

	return {
		"ops_emitted": ops_emitted,
		"points": affected_centers.size(),
		"blame_slot": blame_slot,
	}


# ------------------------------------------------------------------ Persistent Armed Runes (`rune` form)

func _arm_rune(slot: int, blame_slot: int, arena: MatterArena, recipe: Dictionary, origin: Vector3) -> Dictionary:
	var rid := _next_rune_id
	_next_rune_id += 1
	var cell := Vector3i(int(round(origin.x)), int(round(origin.y)), int(round(origin.z)))
	var trig_r := 4.0
	var armed_ticks := int(round(600.0 * float(recipe.get("lifetime_mult", 1.0))))
	_runes[rid] = {
		"rune_id": rid,
		"caster_slot": slot,
		"blame_slot": blame_slot,
		"substance": String(recipe["substance"]),
		"modifiers": (recipe["modifiers"] as Array).duplicate(),
		"intensity_mult": float(recipe.get("intensity_mult", 1.0)),
		"profane": bool(recipe.get("profane", false)),
		"bound_reagent": String(recipe.get("bound_reagent", "")),
		"cell_pos": [cell.x, cell.y, cell.z],
		"trigger_radius_cells": trig_r,
		"armed": true,
		"triggered": false,
		"triggered_by": "",
		"armed_ticks_remaining": armed_ticks,
	}
	if arena.inside_cell(cell):
		arena.sim.call(&"set_op_blame", blame_slot)
	return {
		"rune_id": rid,
		"armed": true,
		"triggered": false,
		"cell_pos": [cell.x, cell.y, cell.z],
		"trigger_radius_cells": trig_r,
		"blame_slot": blame_slot,
	}


func step_runes(arena: MatterArena, actors: Array, dt_ticks: int = 1) -> Array[Dictionary]:
	var triggered_events: Array[Dictionary] = []
	var rids: Array[int] = []
	for k in _runes:
		rids.append(int(k))
	rids.sort()
	for rid: int in rids:
		var r: Dictionary = _runes[rid]
		if not bool(r["armed"]) or bool(r["triggered"]):
			continue
		r["armed_ticks_remaining"] = maxi(0, int(r["armed_ticks_remaining"]) - maxi(0, dt_ticks))
		if int(r["armed_ticks_remaining"]) <= 0:
			r["armed"] = false
			continue
		var cp_arr: Array = r["cell_pos"]
		var rpos := Vector3(float(cp_arr[0]), float(cp_arr[1]), float(cp_arr[2]))
		var trig_r := float(r["trigger_radius_cells"])
		var caster_slot := int(r["caster_slot"])
		for a_v in actors:
			if not (a_v is Dictionary):
				continue
			var a: Dictionary = a_v
			var actor_slot := int(a.get("slot", -1))
			if actor_slot == caster_slot and not bool(a.get("trigger_own_runes", false)):
				continue
			var apos_v: Variant = a.get("cell_pos", Vector3.ZERO)
			if not (apos_v is Vector3):
				continue
			var apos := apos_v as Vector3
			if apos.distance_to(rpos) <= trig_r:
				var exec := _apply_substance_ops(
					int(r["blame_slot"]),
					arena,
					String(r["substance"]),
					"rune",
					rpos,
					Vector3(1.0, 0.0, 0.0),
					float(r["intensity_mult"]),
					bool(r["profane"]),
					String(r["bound_reagent"])
				)
				r["armed"] = false
				r["triggered"] = true
				r["triggered_by"] = String(a.get("id", "actor"))
				_emit_spell_cue(StringName("spell_%s_impact" % String(r["substance"])), caster_slot, rpos * arena.voxel_size)
				triggered_events.append({
					"rune_id": rid,
					"caster_slot": caster_slot,
					"blame_slot": int(r["blame_slot"]),
					"substance": String(r["substance"]),
					"triggered_by": String(r["triggered_by"]),
					"cell_pos": cp_arr.duplicate(),
					"exec": exec,
				})
				break
	return triggered_events


func get_rune(rune_id: int) -> Dictionary:
	if not _runes.has(rune_id):
		return {}
	return (_runes[rune_id] as Dictionary).duplicate(true)


# ------------------------------------------------------------------ Protective Wards (`ward` form)

func _deploy_ward(slot: int, blame_slot: int, arena: MatterArena, recipe: Dictionary, origin: Vector3, dir: Vector3) -> Dictionary:
	var wid := _next_ward_id
	_next_ward_id += 1
	var substance := String(recipe["substance"])
	var is_profane := bool(recipe.get("profane", false))
	var c := Vector3i(int(round(origin.x)), int(round(origin.y)), int(round(origin.z)))
	var perp := Vector3(-dir.z, 0.0, dir.x).normalized()
	if perp.length_squared() < 0.01:
		perp = Vector3(0.0, 0.0, 1.0)
	var cells_placed := 0
	var sim := arena.sim
	sim.call(&"set_op_blame", blame_slot)

	match substance:
		"earth":
			var p0 := c - Vector3i(int(round(perp.x * 5.0)), 0, int(round(perp.z * 5.0)))
			var p1 := c + Vector3i(int(round(perp.x * 5.0)), 6, int(round(perp.z * 5.0)))
			cells_placed = arena.paint_box_open(p0, p1, "conjured_stone", true, blame_slot)
		"cold":
			var p0 := c - Vector3i(int(round(perp.x * 5.0)), 0, int(round(perp.z * 5.0)))
			var p1 := c + Vector3i(int(round(perp.x * 5.0)), 5, int(round(perp.z * 5.0)))
			cells_placed = arena.paint_box_open(p0, p1, "rime_ice", true, blame_slot)
		"sanctity":
			var liq := arena.mid("profane_water" if is_profane else "sanctified_water")
			var motes := arena.mid("profane_mist" if is_profane else "sanctity_motes")
			for k in 12:
				var ang := float(k) * (TAU / 12.0)
				var pt := origin + Vector3(cos(ang) * 5.0, 0.5, sin(ang) * 5.0)
				if liq > 0:
					sim.call(&"paint", pt, 2.2, liq, false, false)
				if motes > 0:
					arena.paint_sphere_air_only(pt + Vector3(0.0, 2.5, 0.0), 2.5, motes, blame_slot)
				cells_placed += 16
		"water":
			var liq := arena.mid("spring_water")
			for k in range(-4, 5):
				var pt := origin + perp * float(k) + Vector3(0.0, 3.0, 0.0)
				if liq > 0:
					sim.call(&"paint", pt, 1.8, liq, false, false)
				cells_placed += 12
		"heat":
			var fm := arena.mid("profane_fire" if is_profane else "fire")
			for k in range(-4, 5):
				var pt := origin + perp * float(k) + Vector3(0.0, 1.0, 0.0)
				sim.call(&"add_heat", pt, 2.5, 320.0)
				if fm > 0:
					sim.call(&"paint", pt, 1.6, fm, false, false)
				cells_placed += 12
		"charge":
			for k in [-3, 0, 3]:
				var pt := origin + perp * float(k)
				sim.call(&"discharge", pt, 90.0, 0.5)
				cells_placed += 10
		"rot":
			var ooze := arena.mid("rot_ooze")
			for k in range(-4, 5):
				var pt := origin + perp * float(k)
				if ooze > 0:
					sim.call(&"paint", pt, 2.0, ooze, false, false)
				cells_placed += 12

	var counters: Array[String] = []
	for cv in (recipe.get("counters", []) as Array):
		counters.append(String(cv))
	if substance == "sanctity" and not is_profane:
		for extra: String in ["rot", "profane", "undead"]:
			if not (extra in counters):
				counters.append(extra)
	elif substance == "earth":
		if not ("heat" in counters):
			counters.append("heat")

	var max_hp := 120.0 * float(recipe.get("intensity_mult", 1.0))
	var dur_ticks := int(round(360.0 * float(recipe.get("lifetime_mult", 1.0))))
	_wards[wid] = {
		"ward_id": wid,
		"caster_slot": slot,
		"blame_slot": blame_slot,
		"substance": substance,
		"profane": is_profane,
		"center_cell": [c.x, c.y, c.z],
		"radius_cells": 7.5,
		"hp": max_hp,
		"max_hp": max_hp,
		"remaining_ticks": dur_ticks,
		"counters": counters,
		"cells_placed": cells_placed,
	}
	return {
		"ward_id": wid,
		"substance": substance,
		"cells_placed": cells_placed,
		"counters": counters,
		"radius_cells": 7.5,
		"blame_slot": blame_slot,
	}


func evaluate_ward_mitigation(target_cell: Vector3, incoming_substance: String, raw_damage: float) -> Dictionary:
	if not target_cell.is_finite() or not is_valid_finite(raw_damage) or raw_damage < 0.0:
		return {"ok": false, "error": "invalid_ward_query"}
	var norm_inc := normalize_school(incoming_substance)
	var check_sub := norm_inc if norm_inc != "" else incoming_substance.strip_edges().to_lower()
	var best_wid := -1
	var best_mit := 0.0
	var best_counter := false
	var repelled := false
	var wids: Array[int] = []
	for k in _wards:
		wids.append(int(k))
	wids.sort()
	for wid: int in wids:
		var w: Dictionary = _wards[wid]
		if float(w["hp"]) <= 0.0 or int(w["remaining_ticks"]) <= 0:
			continue
		var cc: Array = w["center_cell"]
		var wpos := Vector3(float(cc[0]), float(cc[1]), float(cc[2]))
		if target_cell.distance_to(wpos) > float(w["radius_cells"]):
			continue
		var is_counter := check_sub in (w["counters"] as Array)
		var mit := 0.75 if is_counter else 0.35
		if mit > best_mit:
			best_mit = mit
			best_wid = wid
			best_counter = is_counter
			repelled = is_counter and String(w["substance"]) == "sanctity" and not bool(w["profane"])

	if best_wid == -1:
		return {
			"ok": true,
			"warded": false,
			"ward_id": -1,
			"mitigation_frac": 0.0,
			"countered": false,
			"repelled": false,
			"final_damage": raw_damage,
		}

	var absorbed := raw_damage * best_mit
	var ward: Dictionary = _wards[best_wid]
	ward["hp"] = maxf(0.0, float(ward["hp"]) - absorbed * 0.5)
	return {
		"ok": true,
		"warded": true,
		"ward_id": best_wid,
		"ward_substance": String(ward["substance"]),
		"mitigation_frac": best_mit,
		"countered": best_counter,
		"repelled": repelled,
		"absorbed": absorbed,
		"final_damage": maxf(0.0, raw_damage - absorbed),
		"ward_hp_remaining": float(ward["hp"]),
	}


func get_ward(ward_id: int) -> Dictionary:
	if not _wards.has(ward_id):
		return {}
	return (_wards[ward_id] as Dictionary).duplicate(true)


func record_combo_discovery(slot: int, combo_id: String) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not interactions.has(combo_id):
		return {"ok": false, "error": "unknown_combo"}
	var st: Dictionary = _slots[slot]
	var arr: Array = st["combos_discovered"]
	var first_time := not (combo_id in arr)
	if first_time:
		arr.append(combo_id)
		arr.sort()
	return {"ok": true, "combo_id": combo_id, "first_time": first_time}


# ------------------------------------------------------------------ Deterministic Hashing & Lossless $i64 Persistence

func slot_hash(slot: int) -> String:
	if not _slots.has(slot):
		return ""
	var slot_runes := {}
	for rid in _runes:
		if int((_runes[rid] as Dictionary)["caster_slot"]) == slot:
			slot_runes[str(rid)] = _runes[rid]
	var slot_wards := {}
	for wid in _wards:
		if int((_wards[wid] as Dictionary)["caster_slot"]) == slot:
			slot_wards[str(wid)] = _wards[wid]
	return RealmRng.hash_variant({
		"slot": _serialize_slot(slot),
		"runes": slot_runes,
		"wards": slot_wards,
	})


func state_hash() -> String:
	return RealmRng.hash_variant(to_dict())


func _serialize_slot(slot: int) -> Dictionary:
	var sd: Dictionary = (_slots[slot] as Dictionary).duplicate(true)
	sd["slot_i64"] = RealmRng.to_hex64(slot)
	return sd


func to_dict() -> Dictionary:
	var slots_out := {}
	for s: int in active_slots():
		slots_out[str(s)] = _serialize_slot(s)
	var runes_out := {}
	var rkeys := _runes.keys()
	rkeys.sort()
	for rid in rkeys:
		runes_out[str(rid)] = (_runes[rid] as Dictionary).duplicate(true)
	var wards_out := {}
	var wkeys := _wards.keys()
	wkeys.sort()
	for wid in wkeys:
		wards_out[str(wid)] = (_wards[wid] as Dictionary).duplicate(true)
	return {
		"format": SCHEMA_FORMAT,
		"world_seed_i64": RealmRng.to_hex64(world_seed),
		"current_tick_i64": RealmRng.to_hex64(current_tick),
		"cost_scale": cost_scale,
		"cell_cap": cell_cap,
		"backlash_scale": backlash_scale,
		"enabled_schools": enabled_schools.duplicate(),
		"next_rune_id": _next_rune_id,
		"next_ward_id": _next_ward_id,
		"next_cast_seq": _next_cast_seq,
		"slots": slots_out,
		"runes": runes_out,
		"wards": wards_out,
	}


func from_dict(snap: Variant) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = snap
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_spell_composer_format"}
	var p_seed := RealmRng.from_hex64(d.get("world_seed_i64", null))
	var p_tick := RealmRng.from_hex64(d.get("current_tick_i64", null))
	if not bool(p_seed["ok"]) or not bool(p_tick["ok"]):
		return {"ok": false, "error": "invalid_hex64_header"}
	if not is_valid_finite(d.get("cost_scale", null)) or float(d["cost_scale"]) <= 0.0:
		return {"ok": false, "error": "invalid_cost_scale"}
	if not is_valid_int(d.get("cell_cap", null)) or int(d["cell_cap"]) < 100:
		return {"ok": false, "error": "invalid_cell_cap"}
	if not is_valid_finite(d.get("backlash_scale", null)) or float(d["backlash_scale"]) < 0.0:
		return {"ok": false, "error": "invalid_backlash_scale"}
	if not (d.get("slots", null) is Dictionary) or not (d.get("runes", null) is Dictionary) or not (d.get("wards", null) is Dictionary):
		return {"ok": false, "error": "missing_tables"}

	var new_slots := {}
	for k in (d["slots"] as Dictionary):
		var pk := _parse_slot_key(k)
		if not bool(pk["ok"]):
			return {"ok": false, "error": "invalid_slot_key"}
		var sv: Variant = (d["slots"] as Dictionary)[k]
		if not (sv is Dictionary):
			return {"ok": false, "error": "slot_entry_not_dict"}
		var sd: Dictionary = (sv as Dictionary).duplicate(true)
		var slot_i := int(pk["slot"])
		var p_shex := RealmRng.from_hex64(sd.get("slot_i64", null))
		if not bool(p_shex["ok"]) or int(p_shex["value"]) != slot_i:
			return {"ok": false, "error": "slot_hex_mismatch"}
		sd.erase("slot_i64")
		if not is_valid_finite(sd.get("will", null)) or float(sd["will"]) < 0.0:
			return {"ok": false, "error": "invalid_slot_will"}
		if not is_valid_finite(sd.get("max_will", null)) or float(sd["max_will"]) <= 0.0:
			return {"ok": false, "error": "invalid_slot_max_will"}
		if not (sd.get("skills", null) is Dictionary) or not (sd.get("cast_log", null) is Array):
			return {"ok": false, "error": "invalid_slot_fields"}
		sd["slot"] = slot_i
		sd["wits"] = int(sd.get("wits", 65))
		sd["presence"] = int(sd.get("presence", 55))
		sd["blame_slot"] = int(sd.get("blame_slot", 10))
		sd["casts_total"] = int(sd.get("casts_total", 0))
		sd["backlashes"] = int(sd.get("backlashes", 0))
		var clean_log: Array = []
		for lv in (sd["cast_log"] as Array):
			if not (lv is Dictionary):
				return {"ok": false, "error": "invalid_cast_log_entry"}
			var le: Dictionary = (lv as Dictionary).duplicate(true)
			var p_lt := RealmRng.from_hex64(le.get("tick_i64", null))
			if not bool(p_lt["ok"]):
				return {"ok": false, "error": "invalid_cast_log_tick_hex"}
			le["cast_id"] = int(le.get("cast_id", 0))
			le["will_cost"] = int(le.get("will_cost", 0))
			clean_log.append(le)
		sd["cast_log"] = clean_log
		new_slots[slot_i] = sd

	var new_runes := {}
	for rk in (d["runes"] as Dictionary):
		var prk := _parse_slot_key(rk)
		if not bool(prk["ok"]) or not ((d["runes"] as Dictionary)[rk] is Dictionary):
			return {"ok": false, "error": "invalid_rune_entry"}
		var rd: Dictionary = ((d["runes"] as Dictionary)[rk] as Dictionary).duplicate(true)
		rd["rune_id"] = int(prk["slot"])
		rd["caster_slot"] = int(rd.get("caster_slot", 0))
		rd["blame_slot"] = int(rd.get("blame_slot", 0))
		rd["armed_ticks_remaining"] = int(rd.get("armed_ticks_remaining", 0))
		new_runes[int(prk["slot"])] = rd

	var new_wards := {}
	for wk in (d["wards"] as Dictionary):
		var pwk := _parse_slot_key(wk)
		if not bool(pwk["ok"]) or not ((d["wards"] as Dictionary)[wk] is Dictionary):
			return {"ok": false, "error": "invalid_ward_entry"}
		var wd: Dictionary = ((d["wards"] as Dictionary)[wk] as Dictionary).duplicate(true)
		wd["ward_id"] = int(pwk["slot"])
		wd["caster_slot"] = int(wd.get("caster_slot", 0))
		wd["blame_slot"] = int(wd.get("blame_slot", 0))
		wd["remaining_ticks"] = int(wd.get("remaining_ticks", 0))
		wd["cells_placed"] = int(wd.get("cells_placed", 0))
		new_wards[int(pwk["slot"])] = wd

	var clean_schools: Array[String] = []
	for sv in (d.get("enabled_schools", M9_SCHOOLS) as Array):
		var ns := normalize_school(String(sv))
		if ns != "" and not (ns in clean_schools):
			clean_schools.append(ns)
	if clean_schools.is_empty():
		clean_schools = M9_SCHOOLS.duplicate()

	world_seed = int(p_seed["value"])
	current_tick = int(p_tick["value"])
	cost_scale = float(d["cost_scale"])
	cell_cap = int(d["cell_cap"])
	backlash_scale = float(d["backlash_scale"])
	enabled_schools = clean_schools
	_next_rune_id = int(d.get("next_rune_id", 1))
	_next_ward_id = int(d.get("next_ward_id", 1))
	_next_cast_seq = int(d.get("next_cast_seq", 1))
	_slots = new_slots
	_runes = new_runes
	_wards = new_wards
	return {"ok": true}

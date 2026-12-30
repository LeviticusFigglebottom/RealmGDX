class_name ValleyM9SpellBridge
extends RefCounted
## Authoritative M9 Spell Composer Backend Bridge for `ValleySpellCaster` & `ValleyMatterSite`.
##
## Compiles ALL 7 M9 schools (`heat`, `cold`, `charge`, `water`, `earth`, `rot`, `sanctity`) and
## ALL 7 forms (`touch`, `bolt`, `cone`, `wave`, `rune`, `ward`, `aura`), plus modifiers & reagents,
## directly onto live C++ `MatterSim` bricks (`MatterRegion`) under `BlameTable` cause attribution,
## with shared Will/overcast budgets, deterministic `RealmRng` backlash, persistent proximity runes,
## counter-mitigating wards, `M9CasterLawMorph` deed progression & regional magic legality, and
## lossless `$i64` Format-3 persistence.
##
## Pure headless logic (ZERO visuals, ZERO UI, ZERO player singletons, ZERO raw RNG).

const SCHEMA_FORMAT := "valley_m9_spell_bridge/1"
const MAX_SLOT := 254
const OP_CAST_COMPOSED := &"cast_composed"
const HARMFUL_CLASSES := ["harmful", "destructive", "feared", "forbidden"]
const WILD_SURGE_KINDS: Array[String] = ["arcane_echo", "thermal_flare", "static_arc", "mana_bloom"]
const BASE_WILD_SURGE_CHANCE := 0.25
## step_site runs once a matter step (MatterRegion.step_hz): a rune's and a ward's life in seconds is this many steps.
const STEPS_PER_S := 30.0
const RUNE_ARMED_S := 600.0          # data/magic/forms.json rune armed_s
const WARD_STANDS_S := 60.0
## Cloud SK magic: the site id of runes and wards laid on open ground, where no matter site is awake. Their `local_pos`
## is a world position; SpellField arms, steps and springs them.
const WORLD_SITE := "world"
var world_ice: Array = []              # ice on open water (RiverIce.pack), kept here for the save
var world_traces: Array = []           # what spells left in the country (SpellTraces: burnt grass, fords, watch-fires), kept here for the save
const SPENT_STEPS := 60              # a spent one is kept this long, so the view can show it go

var composer: M9SpellComposer
var law_morph: M9CasterLawMorph
var _m9_world: M9WorldState = null
var world_seed: int = 909
var current_tick: int = 0
var law_regime: String = "free"
var systems_magic_enabled: bool = true
var knob_wild_surges: float = 1.0
var rng_salt_mag: int = 0

# Per-slot composed spellbooks & selected index: slot (int) -> Array[Dictionary] / int
var _spellbooks: Dictionary = {}
var _selected_composed: Dictionary = {}
var _slot_licensed: Dictionary = {}

# Active site-bound runes & wards (persisted across Format-3 save/load!)
var _runes: Dictionary = {}       # int rune_id -> Dictionary
var _wards: Dictionary = {}       # int ward_id -> Dictionary
var _next_rune_id: int = 1
var _next_ward_id: int = 1
var _next_cast_seq: int = 1
var cast_log: Array[Dictionary] = []
var rune_triggers: Array[Dictionary] = []
var surge_log: Array[Dictionary] = []
var _world_acc := 0.0                 # steps owed to the open-ground runes and wards (step_world)
## Cloud SK magic: Callable(slot, school, form, modifiers) -> error id ("" = may be written). SpellCraft sets it for a
## session's bridge; without it (rigs, tests, the older panels) every recipe may enter the book.
var book_gate: Callable
## Cloud SK magic: Callable(slot, recipe) -> {regime, crime}: the walked valley's own law (MagicLaw), school by school.
## While it is set it is the judge of what is lawful here, and it alone makes the deed (on_cast, once a cast).
var law_fn: Callable
## Cloud SK magic: Callable(recipe) -> the recipe with the Will the walked valley asks for it (SpellCraft.price).
var cost_fn: Callable


static func register_ops() -> bool:
	return CommandOps.register(OP_CAST_COMPOSED, CommandOps.Route.BUBBLE, ["substance", "form"])


func _init(
	p_seed: int = 909,
	p_composer: M9SpellComposer = null,
	p_law_morph: M9CasterLawMorph = null
) -> void:
	world_seed = p_seed
	composer = p_composer if p_composer != null else M9SpellComposer.new(p_seed)
	law_morph = p_law_morph if p_law_morph != null else M9CasterLawMorph.new()
	register_ops()


func bind_m9_world(m9: M9WorldState) -> void:
	if m9 == null:
		return
	_m9_world = m9
	world_seed = m9.world_seed
	composer = m9.spell_composer
	law_morph = m9.caster_law_morph


func sync_knobs(knobs: Dictionary) -> void:
	var cfg := {}
	if knobs.has("magic.cost_scale"):
		cfg["magic.cost_scale"] = float(knobs["magic.cost_scale"])
	if knobs.has("magic.cell_cap"):
		cfg["magic.cell_cap"] = int(knobs["magic.cell_cap"])
	if knobs.has("magic.backlash"):
		cfg["magic.backlash"] = float(knobs["magic.backlash"])
	if knobs.has("magic.schools") and knobs["magic.schools"] is Array:
		cfg["magic.schools"] = (knobs["magic.schools"] as Array).duplicate()
	if knobs.has("magic.profane"):
		cfg["magic.profane"] = bool(knobs["magic.profane"])
	if knobs.has("magic.spellmaking"):
		cfg["magic.spellmaking"] = String(knobs["magic.spellmaking"])
	if knobs.has("rng.salt.mag"):
		rng_salt_mag = RealmRng.sanitize_salt(knobs["rng.salt.mag"])
		cfg["rng.salt.mag"] = rng_salt_mag
	if not cfg.is_empty():
		composer.configure(cfg)
	if knobs.has("magic.legality"):
		set_law_regime(String(knobs["magic.legality"]))
	elif knobs.has("magic.law"):
		set_law_regime(String(knobs["magic.law"]))
	if knobs.has("systems.magic"):
		systems_magic_enabled = bool(knobs["systems.magic"])
	if knobs.has("magic.wild_surges"):
		var raw_ws: Variant = knobs["magic.wild_surges"]
		if (raw_ws is float or raw_ws is int) and not (raw_ws is bool) and is_finite(float(raw_ws)):
			knob_wild_surges = clampf(float(raw_ws), 0.0, 2.0)
	law_morph.apply_knobs(knobs)


func apply_knobs(overrides: Dictionary) -> void:
	if overrides.is_empty():
		return
	if overrides.has("systems.magic"):
		systems_magic_enabled = bool(overrides["systems.magic"])
	sync_knobs(overrides)


func set_law_regime(regime: String) -> String:
	var r := regime.strip_edges().to_lower()
	law_regime = String(M9CasterLawMorph.LAW_ALIASES.get(r, "free"))
	return law_regime


func set_slot_licensed(player_slot: int, licensed: bool) -> void:
	if player_slot >= 0 and player_slot <= MAX_SLOT:
		_slot_licensed[player_slot] = licensed


func ensure_slot(player_slot: int, opts: Dictionary = {}) -> void:
	if player_slot < 0 or player_slot > MAX_SLOT:
		return
	if _m9_world != null and not (player_slot in _m9_world.active_slots()):
		_m9_world.on_join_slot(player_slot, int(opts.get("person_id", 1000 + player_slot)), current_tick)
	if not (player_slot in composer.active_slots()):
		composer.register_slot(player_slot, opts)
	if not (player_slot in law_morph.active_slots()):
		law_morph.register_slot(player_slot)
	if not _spellbooks.has(player_slot):
		_spellbooks[player_slot] = []
	if not _selected_composed.has(player_slot):
		_selected_composed[player_slot] = 0


# ------------------------------------------------------------------ Composing & Spellbooks

func compose_for_slot(
	player_slot: int,
	raw_substance: String,
	raw_form: String,
	modifiers: Array = [],
	opts: Dictionary = {},
	add_to_book: bool = true
) -> Dictionary:
	if not systems_magic_enabled:
		return {"ok": false, "error": "magic_disabled"}
	if player_slot < 0 or player_slot > MAX_SLOT:
		return {"ok": false, "error": "invalid_slot"}
	if composer.spellmaking_mode == "off":
		return {"ok": false, "error": "spellmaking_disabled"}
	if composer.spellmaking_mode == "tutor_only" and not bool(opts.get("with_tutor", false)):
		return {"ok": false, "error": "spellmaking_requires_tutor"}
	ensure_slot(player_slot)
	var recipe := composer.compose_spell(raw_substance, raw_form, modifiers, opts)
	if not bool(recipe.get("ok", false)):
		return recipe
	recipe = _priced(recipe)
	if add_to_book and book_gate.is_valid():
		var shut := String(book_gate.call(player_slot, String(recipe["substance"]), String(recipe["form"]), modifiers))
		if shut != "":
			return {"ok": false, "error": shut}
	if add_to_book:
		var book: Array = _spellbooks[player_slot]
		var found := -1
		var rhash := String(recipe.get("recipe_hash", ""))
		for i in book.size():
			if String((book[i] as Dictionary).get("recipe_hash", "")) == rhash:
				found = i
				break
		if found >= 0:
			book[found] = recipe.duplicate(true)
			_selected_composed[player_slot] = found
		else:
			book.append(recipe.duplicate(true))
			_selected_composed[player_slot] = book.size() - 1
	return recipe


func spellbook_of(player_slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not _spellbooks.has(player_slot):
		return out
	for r_v in (_spellbooks[player_slot] as Array):
		if r_v is Dictionary:
			out.append(_priced((r_v as Dictionary).duplicate(true)))
	return out


func _priced(recipe: Dictionary) -> Dictionary:
	return cost_fn.call(recipe) if cost_fn.is_valid() else recipe


func select_composed(player_slot: int, index: int) -> Dictionary:
	if not _spellbooks.has(player_slot):
		return {}
	var book: Array = _spellbooks[player_slot]
	if book.is_empty():
		return {}
	var idx := posmod(index, book.size())
	_selected_composed[player_slot] = idx
	return _priced((book[idx] as Dictionary).duplicate(true))


## Cloud SK magic: strikes entry `index` out of the slot's book; returns it ({} when there is none).
func forget_composed(player_slot: int, index: int) -> Dictionary:
	var book: Array = _spellbooks.get(player_slot, [])
	if index < 0 or index >= book.size():
		return {}
	var gone: Dictionary = book[index]
	book.remove_at(index)
	_selected_composed[player_slot] = clampi(int(_selected_composed.get(player_slot, 0)), 0, maxi(0, book.size() - 1))
	return gone


func selected_composed_of(player_slot: int) -> Dictionary:
	if not _spellbooks.has(player_slot):
		return {}
	var book: Array = _spellbooks[player_slot]
	if book.is_empty():
		return {}
	var idx := clampi(int(_selected_composed.get(player_slot, 0)), 0, book.size() - 1)
	return _priced((book[idx] as Dictionary).duplicate(true))


# ------------------------------------------------------------------ Validation & Command Execution

func validate_recipe(recipe: Dictionary, knobs: Dictionary, actor_body: Dictionary = {}) -> String:
	if not systems_magic_enabled or (knobs.has("systems.magic") and not bool(knobs["systems.magic"])):
		return "magic_disabled"
	if not bool(recipe.get("ok", false)):
		return String(recipe.get("error", "invalid recipe"))
	var sub := String(recipe.get("substance", ""))
	var form := String(recipe.get("form", ""))
	if not (sub in M9SpellComposer.M9_SCHOOLS):
		return "unknown school"
	if not (form in M9SpellComposer.M9_FORMS):
		return "unknown form"
	if knobs.has("magic.schools") and knobs["magic.schools"] is Array:
		if not (knobs["magic.schools"] as Array).has(sub):
			return "school disabled"
	var cells := int(recipe.get("cells_touched", 0))
	var cap := int(knobs.get("magic.cell_cap", M9SpellComposer.DEFAULT_CELL_CAP))
	if cells > cap:
		return "too many cells (%d > %d)" % [cells, cap]
	if not actor_body.is_empty() and bool(actor_body.get("dead", false)):
		return "caster is down"
	return ""


## Deterministic wild-magic surge evaluation using RealmRng.STREAM_MAG_SURGE (zero raw RNG).
func evaluate_wild_surge(
	slot: int,
	recipe: Dictionary,
	is_arcane_biome: bool,
	tick: int,
	seq: int = -1
) -> Dictionary:
	var use_seq := seq if seq >= 0 else _next_cast_seq
	var base_chance := 0.0
	if is_arcane_biome:
		base_chance = BASE_WILD_SURGE_CHANCE + (0.05 if bool(recipe.get("profane", false)) else 0.0)
	var chance := clampf(base_chance * knob_wild_surges, 0.0, 1.0)
	var mag_seed := RealmRng.salt_seed(world_seed, rng_salt_mag)
	var roll := RealmRng.draw_f01(mag_seed, slot, RealmRng.STREAM_MAG_SURGE, tick, use_seq)
	var surged := chance > 0.0 and roll < chance
	var surge_kind := ""
	if surged:
		var k_idx := RealmRng.draw_int_range(
			mag_seed,
			slot,
			RealmRng.STREAM_MAG_SURGE,
			tick,
			use_seq + 100003,
			0,
			WILD_SURGE_KINDS.size() - 1
		)
		surge_kind = WILD_SURGE_KINDS[k_idx]
	return {
		"ok": true,
		"surged": surged,
		"surge_kind": surge_kind,
		"chance": snappedf(chance, 0.001),
		"base_chance": snappedf(base_chance, 0.001),
		"wild_surges_scale": snappedf(knob_wild_surges, 0.001),
		"is_arcane_biome": is_arcane_biome,
		"roll": snappedf(roll, 0.0001),
		"intensity_bonus": 0.25 if surged else 0.0,
	}


func compose_and_cast(
	player_slot: int,
	actor_id: int,
	raw_substance: String,
	raw_form: String,
	site: ValleyMatterSite,
	local_pt: Vector3 = Vector3.ZERO,
	local_orig: Vector3 = Vector3(0.0, 0.0, -1.0),
	modifiers: Array = [],
	opts: Dictionary = {},
	knobs: Dictionary = {},
	will_pool: Dictionary = {}
) -> Dictionary:
	if knobs.has("systems.magic"):
		systems_magic_enabled = bool(knobs["systems.magic"])
	if not systems_magic_enabled:
		return {"ok": false, "error": "magic_disabled"}
	var recipe := compose_for_slot(player_slot, raw_substance, raw_form, modifiers, opts, true)
	if not bool(recipe.get("ok", false)):
		return recipe
	if site == null:
		return {"ok": false, "error": "null_site"}
	var cmd := GameCommand.make(actor_id, OP_CAST_COMPOSED, {
		"substance": String(recipe.get("substance", raw_substance)),
		"form": String(recipe.get("form", raw_form)),
		"modifiers": modifiers.duplicate(),
		"reagent": String(opts.get("reagent", "")),
		"rank": int(opts.get("rank", 3)),
		"biome_mult": float(opts.get("biome_mult", 1.0)),
		"is_arcane_biome": bool(opts.get("is_arcane_biome", false)),
		"with_tutor": bool(opts.get("with_tutor", false)),
		"point": local_pt,
		"origin": local_orig,
	}, player_slot, 0)
	return execute_on_site(cmd, site, knobs, will_pool)


func cast_from_book(
	player_slot: int,
	actor_id: int,
	book_index: int,
	site: ValleyMatterSite,
	local_pt: Vector3 = Vector3.ZERO,
	local_orig: Vector3 = Vector3(0.0, 0.0, -1.0),
	knobs: Dictionary = {},
	will_pool: Dictionary = {}
) -> Dictionary:
	if knobs.has("systems.magic"):
		systems_magic_enabled = bool(knobs["systems.magic"])
	if not systems_magic_enabled:
		return {"ok": false, "error": "magic_disabled"}
	var recipe := select_composed(player_slot, book_index)
	if recipe.is_empty():
		return {"ok": false, "error": "empty_spellbook"}
	if site == null:
		return {"ok": false, "error": "null_site"}
	var cmd := GameCommand.make(actor_id, OP_CAST_COMPOSED, {
		"substance": String(recipe.get("substance", "")),
		"form": String(recipe.get("form", "")),
		"modifiers": (recipe.get("modifiers", []) as Array).duplicate(),
		"reagent": String(recipe.get("bound_reagent", "")),
		"rank": int(recipe.get("rank", 3)),
		"point": local_pt,
		"origin": local_orig,
	}, player_slot, 0)
	return execute_on_site(cmd, site, knobs, will_pool)


func execute_on_site(
	cmd: GameCommand,
	site: ValleyMatterSite,
	knobs: Dictionary,
	will_pool: Dictionary
) -> Dictionary:
	if knobs.has("systems.magic"):
		systems_magic_enabled = bool(knobs["systems.magic"])
	if not systems_magic_enabled:
		return {"ok": false, "error": "magic_disabled"}
	if cmd == null or cmd.op != OP_CAST_COMPOSED:
		return {"ok": false, "error": "not a composed cast"}
	var slot := cmd.slot
	ensure_slot(slot)
	var a: Dictionary = cmd.args
	var sub := String(a.get("substance", ""))
	var form := String(a.get("form", ""))
	var mods: Array = a.get("modifiers", []) if a.get("modifiers") is Array else []
	var opts := {
		"reagent": String(a.get("reagent", "")),
		"rank": int(a.get("rank", 3)),
		"biome_mult": float(a.get("biome_mult", 1.0)),
		"with_tutor": bool(a.get("with_tutor", false)),
	}
	sync_knobs(knobs)
	var recipe := composer.compose_spell(sub, form, mods, opts)
	if not bool(recipe.get("ok", false)):
		return {"ok": false, "error": String(recipe.get("error", "compose_failed"))}

	var region := site.region
	var local_pt: Vector3 = a.get("point", Vector3.ZERO) as Vector3
	var local_orig: Vector3 = a.get("origin", local_pt - Vector3(0, 0, 1)) as Vector3
	var raw_dir := local_pt - local_orig
	var dir := raw_dir.normalized() if raw_dir.length_squared() > 1e-6 else Vector3(0.0, 0.0, 1.0)

	var act_tag := StringName(String(recipe.get("act_tag", "custom_magic")))
	var blame_slot := region.begin_act(cmd.actor_id, act_tag)
	var cause := {"actor": cmd.actor_id, "act": act_tag, "slot": blame_slot}

	# Deterministic overcast backlash roll via RealmRng (zero raw RNG!)
	var will_over := float(a.get("will_over", 0.0))
	var max_will := maxf(1.0, float(will_pool.get("max", 74.0)))
	var backlashed := false
	var bl_scale := float(knobs.get("magic.backlash", 1.0))
	if will_over > 0.0 and bl_scale > 0.0:
		var chance := clampf((will_over / max_will) * 2.0 * bl_scale, 0.0, 1.0)
		var mag_seed_bl := RealmRng.salt_seed(world_seed, rng_salt_mag)
		var roll := RealmRng.draw_f01(mag_seed_bl, slot, RealmRng.STREAM_MAG_BACKLASH, region.tick, _next_cast_seq)
		if roll < chance:
			backlashed = true
			_apply_backlash_to_actor(site, cmd.actor_id, sub, cause)

	# Hard burning cells cap check for heat
	var burning_est := 0.0
	for h: Dictionary in region.hot_spots(64):
		burning_est += float(h.w) / 0.6
	var heat_cap := float(knobs.get("magic.burning_cells_cap", 6000))
	var hard_cap := burning_est > heat_cap
	var heat_scale := 0.7 if burning_est > heat_cap * 0.5 else 1.0

	var is_arcane_biome := bool(a.get("is_arcane_biome", knobs.get("is_arcane_biome", false)))
	var wild_surge := evaluate_wild_surge(slot, recipe, is_arcane_biome, region.tick, _next_cast_seq)
	var wild_surged := bool(wild_surge.get("surged", false))
	if wild_surged:
		recipe["intensity_mult"] = snappedf(
			float(recipe.get("intensity_mult", 1.0)) + float(wild_surge.get("intensity_bonus", 0.25)),
			0.001
		)
		surge_log.append({
			"cast_seq": _next_cast_seq,
			"slot": slot,
			"tick": region.tick,
			"substance": sub,
			"form": form,
			"surge_kind": String(wild_surge.get("surge_kind", "")),
			"chance": float(wild_surge.get("chance", 0.0)),
		})
		if surge_log.size() > 64:
			surge_log.remove_at(0)

	var exec_info := {}
	if form == "rune":
		exec_info = _arm_site_rune(slot, cmd.actor_id, blame_slot, site, recipe, local_pt)
	elif form == "ward":
		exec_info = _deploy_site_ward(slot, cmd.actor_id, blame_slot, site, recipe, local_pt, dir)
	else:
		exec_info = _apply_site_ops(
			blame_slot,
			site,
			recipe,
			local_pt,
			dir,
			cause,
			heat_scale,
			hard_cap
		)

	# Feed deed into M9CasterLawMorph (strictly per-slot)
	var is_profane := bool(recipe.get("profane", false))
	law_morph.record_spell_deed(slot, sub, is_profane, 1)

	# Legality check: emit MatterDeeds.Kind.ILLEGAL_CASTING when forbidden under regional law
	var illegal := _is_cast_illegal(slot, recipe)
	var law_deed := illegal and site.deeds != null and not law_fn.is_valid()     # cloud SK magic: one cast, one deed
	if law_deed:
		site.deeds.emit(
			MatterDeeds.Kind.ILLEGAL_CASTING,
			act_tag,
			cmd.actor_id,
			[],
			local_orig,
			1.0,
			[],
			"Direct",
			float(recipe.get("witness_radius_m", 20.0))
		)

	var cast_seq := _next_cast_seq
	_next_cast_seq += 1
	current_tick = maxi(current_tick, region.tick)
	var rec := {
		"ok": true,
		"cast_seq": cast_seq,
		"player_slot": slot,
		"actor_id": cmd.actor_id,
		"site_id": site.site_id,
		"substance": sub,
		"form": form,
		"display_name": String(recipe.get("display_name", "")),
		"blame_slot": blame_slot,
		"act_tag": String(act_tag),
		"will_cost": int(recipe.get("will_cost", 1)),
		"backlashed": backlashed,
		"wild_surged": wild_surged,
		"wild_surge": wild_surge,
		"illegal": illegal,
		"law_deed": law_deed,
		"tick": region.tick,
		"exec": exec_info,
	}
	cast_log.append(rec)
	if cast_log.size() > 128:
		cast_log.remove_at(0)
	return rec


func _is_cast_illegal(player_slot: int, recipe: Dictionary) -> bool:
	if law_fn.is_valid():                      # cloud SK magic
		return String((law_fn.call(player_slot, recipe) as Dictionary).get("crime", "")) != ""
	var lcls := String(recipe.get("legality_class", "utility"))
	if bool(recipe.get("profane", false)) or lcls == "forbidden":
		return law_regime != "free"
	match law_regime:
		"banned":
			return true
		"feared":
			return lcls in ["harmful", "destructive", "feared", "forbidden"]
		"licensed":
			return not bool(_slot_licensed.get(player_slot, false)) and (lcls in ["harmful", "destructive", "feared"])
		_:
			return false


func _resolve_mat(region: MatterRegion, candidates: Array) -> String:
	for nm_v in candidates:
		var nm := String(nm_v)
		if region.ids.has(nm) and int(region.ids[nm]) > 0:
			return nm
	return ""


func _apply_site_ops(
	blame_slot: int,
	site: ValleyMatterSite,
	recipe: Dictionary,
	local_pt: Vector3,
	dir: Vector3,
	cause: Dictionary,
	heat_scale: float,
	hard_cap: bool
) -> Dictionary:
	var region := site.region
	var sub := String(recipe.get("substance", ""))
	var form := String(recipe.get("form", "bolt"))
	var intensity := float(recipe.get("intensity_mult", 1.0))
	var is_profane := bool(recipe.get("profane", false))
	var reagent := String(recipe.get("bound_reagent", ""))

	var points: Array[Vector3] = []
	var vox_m := region.voxel_m
	match form:
		"touch", "bolt", "rune":
			points.append(local_pt)
		"cone":
			for k in 4:
				points.append(local_pt + dir * (float(2 + k * 3) * vox_m))
		"wave":
			for k in 6:
				points.append(local_pt + dir * (float(k * 3) * vox_m))
		"aura":
			for k in 4:
				var ang := float(k) * (PI * 0.5)
				points.append(local_pt + Vector3(cos(ang), 0.0, sin(ang)) * (4.0 * vox_m))

	var r_cells := 3.5 if form == "touch" else (4.5 if form == "bolt" else (4.0 if form == "wave" else 5.0))
	if form == "rune":
		r_cells = 5.5
	var cells_touched := 0
	var ops_count := 0

	match sub:
		"heat":
			if not hard_cap:
				var deg := (480.0 if form != "wave" else 390.0) * intensity * heat_scale
				var flame_m := _resolve_mat(region, ["profane_fire", "ember_motes", "fire"] if is_profane else ["ember_motes", "fire"])
				for pt: Vector3 in points:
					cells_touched += region.add_heat(blame_slot, pt, r_cells * heat_scale, deg)
					if flame_m != "":
						cells_touched += region.paint(blame_slot, pt + Vector3(0.0, vox_m, 0.0), maxf(1.5, r_cells * 0.4), flame_m, false, false)
					ops_count += 2
		"cold":
			var deg := (-320.0 if form != "wave" else -400.0) * intensity
			var mist_m := _resolve_mat(region, ["frost_mist", "rime_ice", "ice", "snow"])
			for pt: Vector3 in points:
				cells_touched += region.add_heat(blame_slot, pt, r_cells, deg)
				if mist_m != "":
					cells_touched += region.paint(blame_slot, pt + Vector3(0.0, vox_m, 0.0), maxf(1.5, r_cells * 0.45), mist_m, false, false)
				ops_count += 2
		"charge":
			var base_pwr := 150.0 if form != "wave" else 115.0
			if reagent == "reagent.storm":
				base_pwr += 35.0
			var pwr := clampf(base_pwr * intensity, 40.0, 255.0)
			var dur := 0.35 if form != "touch" else 0.20
			for pt: Vector3 in points:
				cells_touched += region.discharge(blame_slot, pt, pwr, dur)
				ops_count += 1
		"water":
			var liq_m := _resolve_mat(region, ["brine", "spring_water", "water"] if reagent == "reagent.salt" else ["spring_water", "water"])
			for pt: Vector3 in points:
				if liq_m != "":
					cells_touched += region.paint(blame_slot, pt, r_cells, liq_m, false, false)
				ops_count += 1
		"earth":
			var stone_m := _resolve_mat(region, ["loose_earth", "dirt", "stone"] if form == "cone" else ["conjured_stone", "stone", "dirt"])
			for pt: Vector3 in points:
				if stone_m != "":
					cells_touched += region.paint(blame_slot, pt, minf(3.0, r_cells * 0.65), stone_m, false, true)
				ops_count += 1
		"rot":
			var ooze_m := _resolve_mat(region, ["rot_ooze", "slime", "oil", "water"])
			var fume_m := _resolve_mat(region, ["rot_fumes", "smoke"])
			for pt: Vector3 in points:
				if ooze_m != "":
					cells_touched += region.paint(blame_slot, pt, maxf(2.5, r_cells * 0.7), ooze_m, false, false)
				if fume_m != "":
					cells_touched += region.paint(blame_slot, pt + Vector3(0.0, 2.0 * vox_m, 0.0), maxf(1.8, r_cells * 0.5), fume_m, false, false)
				ops_count += 2
		"sanctity":
			var liq_m := _resolve_mat(region, ["profane_water", "sanctified_water", "water"] if is_profane else ["sanctified_water", "water"])
			var mote_m := _resolve_mat(region, ["profane_mist", "sanctity_motes"] if is_profane else ["sanctity_motes"])
			for pt: Vector3 in points:
				if liq_m != "":
					cells_touched += region.paint(blame_slot, pt, maxf(2.5, r_cells * 0.6), liq_m, false, false)
				if mote_m != "":
					cells_touched += region.paint(blame_slot, pt + Vector3(0.0, 2.0 * vox_m, 0.0), maxf(2.0, r_cells * 0.6), mote_m, false, false)
				ops_count += 2

	# Apply substance impact to any nearby non-caster actor bodies on the site
	var hit_actors: Array[int] = []
	if is_instance_valid(site.actors):
		var actor_r_m := maxf(0.8, r_cells * vox_m * 2.2)
		for aid: int in site.actors.bodies:
			if aid == int(cause.get("actor", 0)):
				continue
			var apos := site.actors.position_of(aid)
			for pt: Vector3 in points:
				if apos.distance_to(pt) <= actor_r_m:
					hit_actors.append(aid)
					match sub:
						"heat":
							if not hard_cap:
								site.actors.inject_heat(aid, 220.0 * intensity, cause)
						"cold":
							site.actors.inject_heat(aid, -140.0 * intensity, cause)
						"charge":
							site.actors.inject_charge(aid, clampi(int(round(100.0 * intensity)), 1, 255), 0.35, cause)
						"water":
							site.actors.inject_soak(aid, 0.7, 0.35, cause)
					break

	if not hit_actors.is_empty() and HARMFUL_CLASSES.has(String(recipe.get("legality_class", ""))) and is_instance_valid(site.deeds):
		site.deeds.emit(
			MatterDeeds.Kind.ASSAULT,
			StringName(String(cause.get("act", "custom_magic"))),
			int(cause.get("actor", 0)),
			hit_actors,
			local_pt,
			1.0,
			[],
			"Direct",
			float(recipe.get("witness_radius_m", 20.0))
		)

	return {
		"ops_emitted": ops_count,
		"points": points.size(),
		"cells_touched": cells_touched,
		"hit_actors": hit_actors,
		"blame_slot": blame_slot,
	}


func _apply_backlash_to_actor(site: ValleyMatterSite, actor_id: int, sub: String, cause: Dictionary) -> void:
	if site == null or site.actors == null:
		return
	var bc := {"actor": actor_id, "act": StringName(String(cause.get("act", "magic")) + ".backlash")}
	match sub:
		"heat":
			site.actors.inject_heat(actor_id, 240.0, bc)
		"cold":
			site.actors.inject_heat(actor_id, -160.0, bc)
		"charge":
			site.actors.inject_charge(actor_id, 80, 0.3, bc)
		"water":
			site.actors.inject_soak(actor_id, 0.9, 0.3, bc)


# ------------------------------------------------------------------ Site-Bound Armed Runes & Wards

func _arm_site_rune(
	slot: int,
	actor_id: int,
	blame_slot: int,
	site: ValleyMatterSite,
	recipe: Dictionary,
	local_pt: Vector3
) -> Dictionary:
	var rid := _next_rune_id
	_next_rune_id += 1
	var trig_m := 0.85
	var armed_ticks := int(round(RUNE_ARMED_S * STEPS_PER_S * float(recipe.get("lifetime_mult", 1.0))))
	_runes[rid] = {
		"rune_id": rid,
		"site_id": site.site_id,
		"caster_slot": slot,
		"actor_id": actor_id,
		"blame_slot": blame_slot,
		"recipe": recipe.duplicate(true),
		"local_pos": [snappedf(local_pt.x, 0.001), snappedf(local_pt.y, 0.001), snappedf(local_pt.z, 0.001)],
		"trigger_radius_m": trig_m,
		"armed": true,
		"triggered": false,
		"triggered_by": 0,
		"armed_ticks_remaining": armed_ticks,
	}
	return {
		"rune_id": rid,
		"armed": true,
		"triggered": false,
		"site_id": site.site_id,
		"trigger_radius_m": trig_m,
		"blame_slot": blame_slot,
	}


func _deploy_site_ward(
	slot: int,
	actor_id: int,
	blame_slot: int,
	site: ValleyMatterSite,
	recipe: Dictionary,
	local_pt: Vector3,
	dir: Vector3
) -> Dictionary:
	var wid := _next_ward_id
	_next_ward_id += 1
	var region := site.region
	var sub := String(recipe.get("substance", ""))
	var is_profane := bool(recipe.get("profane", false))
	var cell := region.cell_of(local_pt)
	var perp := Vector3(-dir.z, 0.0, dir.x).normalized()
	if perp.length_squared() < 0.01:
		perp = Vector3(1.0, 0.0, 0.0)

	var cells_placed := 0
	var vox_m := region.voxel_m
	match sub:
		"earth":
			var m_e := _resolve_mat(region, ["conjured_stone", "stone", "dirt"])
			if m_e != "":
				var p0 := (cell - Vector3i(int(round(perp.x * 4.0)), 0, int(round(perp.z * 4.0)))).clamp(Vector3i.ZERO, region.size - Vector3i.ONE)
				var p1 := (cell + Vector3i(int(round(perp.x * 4.0)), 5, int(round(perp.z * 4.0)))).clamp(Vector3i.ZERO, region.size - Vector3i.ONE)
				var lo := Vector3i(mini(p0.x, p1.x), mini(p0.y, p1.y), mini(p0.z, p1.z))
				var hi := Vector3i(maxi(p0.x, p1.x), maxi(p0.y, p1.y), maxi(p0.z, p1.z))
				cells_placed = region.paint_box(blame_slot, lo, hi, m_e, true)
		"cold":
			var m_c := _resolve_mat(region, ["rime_ice", "ice", "snow", "frost_mist"])
			if m_c != "":
				var p0c := (cell - Vector3i(int(round(perp.x * 4.0)), 0, int(round(perp.z * 4.0)))).clamp(Vector3i.ZERO, region.size - Vector3i.ONE)
				var p1c := (cell + Vector3i(int(round(perp.x * 4.0)), 4, int(round(perp.z * 4.0)))).clamp(Vector3i.ZERO, region.size - Vector3i.ONE)
				var loc := Vector3i(mini(p0c.x, p1c.x), mini(p0c.y, p1c.y), mini(p0c.z, p1c.z))
				var hic := Vector3i(maxi(p0c.x, p1c.x), maxi(p0c.y, p1c.y), maxi(p0c.z, p1c.z))
				cells_placed = region.paint_box(blame_slot, loc, hic, m_c, true)
		"sanctity":
			var m_s := _resolve_mat(region, ["profane_water", "sanctified_water", "water"] if is_profane else ["sanctified_water", "water"])
			for k in 8:
				var ang := float(k) * (TAU / 8.0)
				var pt := local_pt + Vector3(cos(ang), 0.1, sin(ang)) * (5.0 * vox_m)
				if m_s != "":
					cells_placed += region.paint(blame_slot, pt, 2.0, m_s, false, false)
		"water":
			var m_w := _resolve_mat(region, ["spring_water", "water"])
			for k in range(-3, 4):
				if m_w != "":
					cells_placed += region.paint(blame_slot, local_pt + perp * (float(k) * vox_m), 1.8, m_w, false, false)
		"heat":
			for k in range(-3, 4):
				cells_placed += region.add_heat(blame_slot, local_pt + perp * (float(k) * vox_m), 2.2, 260.0)
		"charge":
			for k in [-2, 0, 2]:
				cells_placed += region.discharge(blame_slot, local_pt + perp * (float(k) * vox_m), 85.0, 0.4)
		"rot":
			var m_r := _resolve_mat(region, ["rot_ooze", "slime", "water"])
			for k in range(-3, 4):
				if m_r != "":
					cells_placed += region.paint(blame_slot, local_pt + perp * (float(k) * vox_m), 2.0, m_r, false, false)

	var counters: Array[String] = []
	for cv in (recipe.get("counters", []) as Array):
		counters.append(String(cv))
	if sub == "sanctity" and not is_profane:
		for ex: String in ["rot", "profane", "undead"]:
			if not (ex in counters):
				counters.append(ex)
	elif sub == "earth":
		if not ("heat" in counters):
			counters.append("heat")

	var max_hp := 120.0 * float(recipe.get("intensity_mult", 1.0))
	var dur_ticks := int(round(WARD_STANDS_S * STEPS_PER_S * float(recipe.get("lifetime_mult", 1.0))))
	_wards[wid] = {
		"ward_id": wid,
		"site_id": site.site_id,
		"caster_slot": slot,
		"actor_id": actor_id,
		"blame_slot": blame_slot,
		"substance": sub,
		"profane": is_profane,
		"local_pos": [snappedf(local_pt.x, 0.001), snappedf(local_pt.y, 0.001), snappedf(local_pt.z, 0.001)],
		"radius_m": 1.6,
		"face": [snappedf(dir.x, 0.001), snappedf(dir.y, 0.001), snappedf(dir.z, 0.001)],
		"hp": max_hp,
		"max_hp": max_hp,
		"remaining_ticks": dur_ticks,
		"counters": counters,
		"cells_placed": cells_placed,
	}
	return {
		"ward_id": wid,
		"site_id": site.site_id,
		"substance": sub,
		"cells_placed": cells_placed,
		"counters": counters,
		"radius_m": 1.6,
		"blame_slot": blame_slot,
	}


func step_site(site: ValleyMatterSite, knobs: Dictionary = {}) -> Array[Dictionary]:
	var triggered_now: Array[Dictionary] = []
	if not is_instance_valid(site):
		return triggered_now
	current_tick = maxi(current_tick, site.region.tick)
	var rids := _runes.keys()
	rids.sort()
	for rid_v in rids:
		var rid := int(rid_v)
		var r: Dictionary = _runes[rid]
		if String(r.get("site_id", "")) != site.site_id:
			continue
		if not bool(r.get("armed", false)) or bool(r.get("triggered", false)):
			continue
		var rem := maxi(0, int(r.get("armed_ticks_remaining", 0)) - 1)
		r["armed_ticks_remaining"] = rem
		if rem <= 0:
			r["armed"] = false
			continue
		var lp: Array = r["local_pos"]
		var rpos := Vector3(float(lp[0]), float(lp[1]), float(lp[2]))
		var trig_r := float(r.get("trigger_radius_m", 0.85))
		var caster_actor := int(r.get("actor_id", 0))
		if not is_instance_valid(site.actors):
			continue
		var aids := site.actors.bodies.keys()
		aids.sort()
		for aid_v in aids:
			var aid := int(aid_v)
			if aid == caster_actor:
				continue
			var apos := site.actors.position_of(aid)
			if Vector2(apos.x - rpos.x, apos.z - rpos.z).length() <= trig_r and absf(apos.y - rpos.y) <= 2.0:
				var rec: Dictionary = r["recipe"]
				var cause := {
					"actor": caster_actor,
					"act": StringName(String(rec.get("act_tag", "rune_trigger"))),
					"slot": int(r.get("blame_slot", 0)),
				}
				var exec := _apply_site_ops(
					int(r.get("blame_slot", 0)),
					site,
					rec,
					rpos,
					Vector3(0.0, 0.0, 1.0),
					cause,
					1.0,
					false
				)
				r["armed"] = false
				r["triggered"] = true
				r["triggered_by"] = aid
				var ev := {
					"rune_id": rid,
					"site_id": site.site_id,
					"caster_slot": int(r.get("caster_slot", 0)),
					"blame_slot": int(r.get("blame_slot", 0)),
					"substance": String(rec.get("substance", "")),
					"triggered_by": aid,
					"exec": exec,
				}
				triggered_now.append(ev)
				rune_triggers.append(ev)
				break

	var wids := _wards.keys()
	wids.sort()
	for wid_v in wids:
		var w: Dictionary = _wards[int(wid_v)]
		if String(w.get("site_id", "")) != site.site_id:
			continue
		if int(w.get("remaining_ticks", 0)) > 0:
			w["remaining_ticks"] = int(w["remaining_ticks"]) - 1
	return triggered_now


# ------------------------------------------------------------------ cloud SK magic: runes and wards on open ground

## Lays a rune or raises a ward where there is no matter site: the same records as a site's, kept under WORLD_SITE with
## a world position, so saves, the view (standing) and the ward rules read them alike. `keep`: how many of the kind a
## slot may have standing; the oldest goes first. Returns {ok, id, kind}.
func lay_world(slot: int, actor_id: int, recipe: Dictionary, pos: Vector3, dir: Vector3, keep: int, under := false) -> Dictionary:
	if not pos.is_finite():
		return {"ok": false}
	var kind := "rune" if String(recipe.get("form", "")) == "rune" else "ward"
	var src: Dictionary = _runes if kind == "rune" else _wards
	var mine: Array[int] = []
	for id: int in src:
		var r: Dictionary = src[id]
		if String(r.get("site_id", "")) == WORLD_SITE and int(r.get("caster_slot", -1)) == slot and _stands(kind, r):
			mine.append(id)
	mine.sort()
	while mine.size() >= maxi(1, keep):
		src.erase(mine.pop_front())
	var at := [snappedf(pos.x, 0.001), snappedf(pos.y, 0.001), snappedf(pos.z, 0.001)]
	var lasts := STEPS_PER_S * float(recipe.get("lifetime_mult", 1.0))
	var sub := String(recipe.get("substance", ""))
	if kind == "rune":
		var rid := _next_rune_id
		_next_rune_id += 1
		_runes[rid] = {"rune_id": rid, "under": under, "site_id": WORLD_SITE, "caster_slot": slot, "actor_id": actor_id, "blame_slot": 0,
			"recipe": recipe.duplicate(true), "local_pos": at, "trigger_radius_m": 0.85, "armed": true, "triggered": false,
			"triggered_by": 0, "armed_ticks_remaining": int(round(RUNE_ARMED_S * lasts))}
		return {"ok": true, "id": rid, "kind": kind}
	var counters: Array[String] = []
	for cv: Variant in recipe.get("counters", []):
		counters.append(String(cv))
	var wid := _next_ward_id
	_next_ward_id += 1
	var hp := 120.0 * float(recipe.get("intensity_mult", 1.0))
	_wards[wid] = {"ward_id": wid, "under": under, "site_id": WORLD_SITE, "caster_slot": slot, "actor_id": actor_id, "blame_slot": 0,
		"substance": sub, "profane": bool(recipe.get("profane", false)), "local_pos": at, "radius_m": 1.6,
		"face": [snappedf(dir.x, 0.001), 0.0, snappedf(dir.z, 0.001)], "hp": hp, "max_hp": hp,
		"remaining_ticks": int(round(WARD_STANDS_S * lasts)), "counters": counters, "cells_placed": 0}
	return {"ok": true, "id": wid, "kind": kind}


static func _stands(kind: String, r: Dictionary) -> bool:
	if kind == "rune":
		return bool(r.get("armed", false)) and not bool(r.get("triggered", false))
	return float(r.get("hp", 0.0)) > 0.0 and int(r.get("remaining_ticks", 0)) > 0


## Time for the open-ground ones, at a site's own step rate; spent ones are dropped after SPENT_STEPS. True while the
## bridge holds any rune or ward at all (a site's too).
## Forgets what was laid below ground: every dungeon stands in the same place in the world, so a sigil left in one would
## lie in the next. SpellField calls it while the player is above.
func drop_under() -> void:
	for src: Dictionary in [_runes, _wards]:
		for id: int in src.keys():
			if bool((src[id] as Dictionary).get("under", false)):
				src.erase(id)


func step_world(dt: float) -> bool:
	if _runes.is_empty() and _wards.is_empty():
		return false
	_world_acc += maxf(0.0, dt) * STEPS_PER_S
	var n := int(_world_acc)
	if n > 0:
		_world_acc -= n
		_step_world_kind("rune", _runes, "armed_ticks_remaining", n)
		_step_world_kind("ward", _wards, "remaining_ticks", n)
	return true


func _step_world_kind(kind: String, src: Dictionary, clock: String, n: int) -> void:
	for id: int in src.keys():
		var r: Dictionary = src[id]
		if String(r.get("site_id", "")) != WORLD_SITE:
			continue
		if _stands(kind, r):
			r[clock] = maxi(0, int(r.get(clock, 0)) - n)
			if kind == "rune" and int(r[clock]) <= 0:
				r["armed"] = false
			continue
		r["gone"] = int(r.get("gone", 0)) + n
		if int(r["gone"]) > SPENT_STEPS:
			src.erase(id)


## A rune goes off (SpellField: a hostile foot came down on it). Returns its record as it was, or {}.
func spring_rune(id: int) -> Dictionary:
	var r: Dictionary = _runes.get(id, {})
	if r.is_empty() or not _stands("rune", r):
		return {}
	var was := r.duplicate(true)
	r["armed"] = false
	r["triggered"] = true
	return was


## What a ward turned wears it down by half (evaluate_ward_mitigation's own rate).
func wear_ward(id: int, absorbed: float) -> float:
	if not _wards.has(id):
		return 0.0
	var w: Dictionary = _wards[id]
	w["hp"] = maxf(0.0, float(w.get("hp", 0.0)) - maxf(0.0, absorbed) * 0.5)
	return float(w["hp"])


func evaluate_ward_mitigation(site_id: String, local_pt: Vector3, incoming_substance: String, raw_damage: float) -> Dictionary:
	if raw_damage < 0.0 or not is_finite(raw_damage) or not local_pt.is_finite():
		return {"ok": false, "error": "invalid_ward_query"}
	var norm_inc := M9SpellComposer.normalize_school(incoming_substance)
	var check_sub := norm_inc if norm_inc != "" else incoming_substance.strip_edges().to_lower()
	var best_wid := -1
	var best_mit := 0.0
	var best_counter := false
	var repelled := false
	var wids := _wards.keys()
	wids.sort()
	for wid_v in wids:
		var wid := int(wid_v)
		var w: Dictionary = _wards[wid]
		if String(w.get("site_id", "")) != site_id:
			continue
		if float(w.get("hp", 0.0)) <= 0.0 or int(w.get("remaining_ticks", 0)) <= 0:
			continue
		var lp: Array = w["local_pos"]
		var wpos := Vector3(float(lp[0]), float(lp[1]), float(lp[2]))
		if local_pt.distance_to(wpos) > float(w.get("radius_m", 1.6)):
			continue
		var is_c := check_sub in (w.get("counters", []) as Array)
		var mit := 0.75 if is_c else 0.35
		if mit > best_mit:
			best_mit = mit
			best_wid = wid
			best_counter = is_c
			repelled = is_c and String(w.get("substance", "")) == "sanctity" and not bool(w.get("profane", false))
	if best_wid < 0:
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


## What stands on the sites now, for the view (SpellFormVfx.sync_standing): every armed rune or every ward that still
## holds, as {id, site_id, substance, pos (site-local), dir (a ward's facing)}, in id order.
func standing(kind: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var src: Dictionary = _runes if kind == "rune" else _wards
	var ids := src.keys()
	ids.sort()
	for id_v: Variant in ids:
		var r: Dictionary = src[id_v]
		if kind == "rune":
			if not bool(r.get("armed", false)) or bool(r.get("triggered", false)):
				continue
		elif float(r.get("hp", 0.0)) <= 0.0 or int(r.get("remaining_ticks", 0)) <= 0:
			continue
		var lp: Array = r["local_pos"]
		var fc: Array = r.get("face", [0.0, 0.0, 1.0])
		out.append({
			"id": int(id_v), "site_id": String(r.get("site_id", "")),
			"substance": String((r.get("recipe", {}) as Dictionary).get("substance", "")) if kind == "rune" else String(r.get("substance", "")),
			"pos": Vector3(float(lp[0]), float(lp[1]), float(lp[2])), "dir": Vector3(float(fc[0]), float(fc[1]), float(fc[2])),
		})
	return out


## True when rune `id` was stepped on, or ward `id` was beaten down (not merely run out).
func was_spent(kind: String, id: int) -> bool:
	if kind == "rune":
		return bool((_runes.get(id, {}) as Dictionary).get("triggered", false))
	return _wards.has(id) and float((_wards[id] as Dictionary).get("hp", 0.0)) <= 0.0


func get_rune(rune_id: int) -> Dictionary:
	return (_runes[rune_id] as Dictionary).duplicate(true) if _runes.has(rune_id) else {}


func get_ward(ward_id: int) -> Dictionary:
	return (_wards[ward_id] as Dictionary).duplicate(true) if _wards.has(ward_id) else {}


# ------------------------------------------------------------------ Lossless $i64 Persistence

func export_state_dict() -> Dictionary:
	var books := {}
	var sk := _spellbooks.keys()
	sk.sort()
	for s_v in sk:
		books[str(int(s_v))] = (_spellbooks[int(s_v)] as Array).duplicate(true)
	var sel := {}
	for s_v in sk:
		sel[str(int(s_v))] = int(_selected_composed.get(int(s_v), 0))
	var lic := {}
	var lk := _slot_licensed.keys()
	lk.sort()
	for l_v in lk:
		lic[str(int(l_v))] = bool(_slot_licensed[int(l_v)])
	var r_out := {}
	var rk := _runes.keys()
	rk.sort()
	for rid_v in rk:
		r_out[str(int(rid_v))] = (_runes[int(rid_v)] as Dictionary).duplicate(true)
	var w_out := {}
	var wk := _wards.keys()
	wk.sort()
	for wid_v in wk:
		w_out[str(int(wid_v))] = (_wards[int(wid_v)] as Dictionary).duplicate(true)
	var out := {
		"format": SCHEMA_FORMAT,
		"world_seed_i64": RealmRng.to_hex64(world_seed),
		"current_tick_i64": RealmRng.to_hex64(current_tick),
		"law_regime": law_regime,
		"systems_magic_enabled": systems_magic_enabled,
		"knob_wild_surges_milli": clampi(int(round(knob_wild_surges * 1000.0)), 0, 2000),
		"next_rune_id": _next_rune_id,
		"next_ward_id": _next_ward_id,
		"next_cast_seq": _next_cast_seq,
		"spellbooks": books,
		"selected_composed": sel,
		"slot_licensed": lic,
		"runes": r_out,
		"wards": w_out,
	}
	if not world_ice.is_empty():
		out["ice"] = world_ice.duplicate(true)      # absent: open water
	if not world_traces.is_empty():
		out["traces"] = world_traces.duplicate(true)      # absent: nothing left lying (SpellTraces)
	return out


static func _normalize_recipe(raw: Dictionary) -> Dictionary:
	var r := raw.duplicate(true)
	for ik: String in ["rank", "cells_touched", "will_cost"]:
		if r.has(ik):
			r[ik] = int(r[ik])
	for fk: String in ["radius_cells", "intensity_mult", "lifetime_mult", "witness_radius_m"]:
		if r.has(fk):
			r[fk] = float(r[fk])
	return r


func import_state_dict(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {"ok": false, "error": "bridge_state_not_dict"}
	var d: Dictionary = raw
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "bridge_format_mismatch"}
	var p_seed := RealmRng.from_hex64(d.get("world_seed_i64", null))
	var p_tick := RealmRng.from_hex64(d.get("current_tick_i64", null))
	if not bool(p_seed["ok"]) or not bool(p_tick["ok"]):
		return {"ok": false, "error": "bridge_hex64_invalid"}
	if not (d.get("spellbooks") is Dictionary) or not (d.get("runes") is Dictionary) or not (d.get("wards") is Dictionary):
		return {"ok": false, "error": "bridge_sections_malformed"}

	var new_books := {}
	for k in (d["spellbooks"] as Dictionary):
		if not str(k).is_valid_int():
			return {"ok": false, "error": "bridge_bad_slot_key"}
		var arr: Variant = (d["spellbooks"] as Dictionary)[k]
		if not (arr is Array):
			return {"ok": false, "error": "bridge_book_not_array"}
		var norm_arr: Array = []
		for r_v in (arr as Array):
			if r_v is Dictionary:
				norm_arr.append(_normalize_recipe(r_v as Dictionary))
		new_books[str(k).to_int()] = norm_arr

	var new_sel := {}
	if d.get("selected_composed") is Dictionary:
		for k in (d["selected_composed"] as Dictionary):
			if str(k).is_valid_int():
				new_sel[str(k).to_int()] = int((d["selected_composed"] as Dictionary)[k])

	var new_lic := {}
	if d.get("slot_licensed") is Dictionary:
		for k in (d["slot_licensed"] as Dictionary):
			if str(k).is_valid_int():
				new_lic[str(k).to_int()] = bool((d["slot_licensed"] as Dictionary)[k])

	var new_runes := {}
	for k in (d["runes"] as Dictionary):
		if not str(k).is_valid_int() or not ((d["runes"] as Dictionary)[k] is Dictionary):
			return {"ok": false, "error": "bridge_bad_rune"}
		var rd := ((d["runes"] as Dictionary)[k] as Dictionary).duplicate(true)
		for ik: String in ["rune_id", "caster_slot", "actor_id", "blame_slot", "triggered_by", "armed_ticks_remaining", "gone"]:
			if rd.has(ik):
				rd[ik] = int(rd[ik])
		if rd.get("recipe") is Dictionary:
			rd["recipe"] = _normalize_recipe(rd["recipe"] as Dictionary)
		new_runes[str(k).to_int()] = rd

	var new_wards := {}
	for k in (d["wards"] as Dictionary):
		if not str(k).is_valid_int() or not ((d["wards"] as Dictionary)[k] is Dictionary):
			return {"ok": false, "error": "bridge_bad_ward"}
		var wd := ((d["wards"] as Dictionary)[k] as Dictionary).duplicate(true)
		for ik: String in ["ward_id", "caster_slot", "actor_id", "blame_slot", "remaining_ticks", "cells_placed", "gone"]:
			if wd.has(ik):
				wd[ik] = int(wd[ik])
		for fk: String in ["radius_m", "hp", "max_hp"]:
			if wd.has(fk):
				wd[fk] = float(wd[fk])
		new_wards[str(k).to_int()] = wd

	world_seed = int(p_seed["value"])
	current_tick = int(p_tick["value"])
	set_law_regime(String(d.get("law_regime", "free")))
	systems_magic_enabled = bool(d.get("systems_magic_enabled", true))
	knob_wild_surges = clampf(float(int(d.get("knob_wild_surges_milli", 1000))) / 1000.0, 0.0, 2.0)
	_next_rune_id = maxi(1, int(d.get("next_rune_id", 1)))
	_next_ward_id = maxi(1, int(d.get("next_ward_id", 1)))
	_next_cast_seq = maxi(1, int(d.get("next_cast_seq", 1)))
	_spellbooks = new_books
	_selected_composed = new_sel
	_slot_licensed = new_lic
	_runes = new_runes
	_wards = new_wards
	world_ice = (d["ice"] as Array).duplicate(true) if d.get("ice") is Array else []
	world_traces = SpellTraces.read(d.get("traces"))
	return {"ok": true, "slots": _spellbooks.size(), "runes": _runes.size(), "wards": _wards.size()}


func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict())

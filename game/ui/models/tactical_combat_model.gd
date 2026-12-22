class_name TacticalCombatModel
extends SessionCardsModel
## Headless Tactical Combat, Armour Materials, Boss Encounters, Lairs, Dungeon Puzzles,
## Wildlife Ecology & Childhood Hardship Imprint Panel Model.
##
## Binds duck-typed to `ValleySession` (`m9_world.combat`, `m9_world.armour`, `ensure_boss_sim`,
## `ensure_lair_sim`, `ensure_puzzle_engine`, `ensure_ecology`, `get_hardship_record`) and routes
## every combat, armour, lair, boss, and puzzle mutation strictly through `submit_sim_command()`.
##
## MULTIPLAYER_READY: strictly per `player_slot`; zero Nodes, zero Controls, zero singletons, zero raw RNG.

const FORMAT := "realm-tactical-combat-model/1"

var _combat_override: M9DirectionalCombat = null
var _armour_override: M9ArmourMaterials = null
var _boss_override: BossEncounterSim = null
var _lair_override: LairSim = null
var _puzzle_override: DungeonPuzzleEngine = null
var _ecology_override: WildlifeEcologySim = null
var _hardship_override: Dictionary = {}


func _init(p_session: Object, p_slot: int = 0, p_strings: UiStrings = null) -> void:
	super(p_session, p_slot, p_strings)


## Optional standalone backend binder for isolated tests or tactical screens without ValleySession.
func bind_backends(
	p_combat: M9DirectionalCombat = null,
	p_armour: M9ArmourMaterials = null,
	p_boss_sim: BossEncounterSim = null,
	p_lair_sim: LairSim = null,
	p_puzzle_engine: DungeonPuzzleEngine = null,
	p_ecology: WildlifeEcologySim = null,
	p_hardship_record: Dictionary = {}
) -> void:
	_combat_override = p_combat
	_armour_override = p_armour
	_boss_override = p_boss_sim
	_lair_override = p_lair_sim
	_puzzle_override = p_puzzle_engine
	_ecology_override = p_ecology
	_hardship_override = p_hardship_record.duplicate(true)


func _call_ensure(method_name: StringName) -> Variant:
	if session == null or not session.has_method(method_name):
		return null
	var argc := -1
	for m: Dictionary in session.get_method_list():
		if String(m.get("name", "")) == String(method_name):
			argc = (m.get("args", []) as Array).size()
			break
	if argc == 0:
		return session.call(method_name)
	return session.call(method_name, player_slot)


func _m9_world() -> Object:
	if session == null:
		return null
	var mw: Variant = session.get(&"m9_world")
	if mw == null:
		mw = _call_ensure(&"ensure_m9_world")
	return mw as Object if mw is Object else null


func _combat() -> M9DirectionalCombat:
	if _combat_override != null:
		return _combat_override
	var mw := _m9_world()
	if mw != null:
		var c: Variant = mw.get(&"combat")
		if c is M9DirectionalCombat:
			return c as M9DirectionalCombat
	if session != null:
		var sc: Variant = session.get(&"combat")
		if sc is M9DirectionalCombat:
			return sc as M9DirectionalCombat
	return null


func _armour() -> M9ArmourMaterials:
	if _armour_override != null:
		return _armour_override
	var mw := _m9_world()
	if mw != null:
		var a: Variant = mw.get(&"armour")  # theme-lint: ok (M9World field name)
		if a is M9ArmourMaterials:
			return a as M9ArmourMaterials
	if session != null:
		var sa: Variant = session.get(&"armour")  # theme-lint: ok (ValleySession field name)
		if sa is M9ArmourMaterials:
			return sa as M9ArmourMaterials
	return null


func _boss_sim() -> BossEncounterSim:
	if _boss_override != null:
		return _boss_override
	if session == null:
		return null
	var b: Variant = _call_ensure(&"ensure_boss_sim")
	if b is BossEncounterSim:
		return b as BossEncounterSim
	for prop: StringName in [&"boss_sim", &"boss_encounter_sim"]:
		var pv: Variant = session.get(prop)
		if pv is BossEncounterSim:
			return pv as BossEncounterSim
	return null


func _lair_sim() -> LairSim:
	if _lair_override != null:
		return _lair_override
	if session == null:
		return null
	var l: Variant = _call_ensure(&"ensure_lair_sim")
	if l is LairSim:
		return l as LairSim
	for prop: StringName in [&"lair_sim", &"lairs"]:
		var pv: Variant = session.get(prop)
		if pv is LairSim:
			return pv as LairSim
	return null


func _puzzle_engine() -> DungeonPuzzleEngine:
	if _puzzle_override != null:
		return _puzzle_override
	if session == null:
		return null
	var p: Variant = _call_ensure(&"ensure_puzzle_engine")
	if p is DungeonPuzzleEngine:
		return p as DungeonPuzzleEngine
	for prop: StringName in [&"puzzle_engine", &"dungeon_puzzles"]:
		var pv: Variant = session.get(prop)
		if pv is DungeonPuzzleEngine:
			return pv as DungeonPuzzleEngine
	return null


func _ecology() -> WildlifeEcologySim:
	if _ecology_override != null:
		return _ecology_override
	if session == null:
		return null
	var e: Variant = _call_ensure(&"ensure_ecology")
	if e is WildlifeEcologySim:
		return e as WildlifeEcologySim
	for prop: StringName in [&"ecology", &"wildlife_ecology"]:
		var pv: Variant = session.get(prop)
		if pv is WildlifeEcologySim:
			return pv as WildlifeEcologySim
	return null


func _hardship_record() -> Dictionary:
	if not _hardship_override.is_empty():
		return _hardship_override.duplicate(true)
	if session == null:
		return {}
	if session.has_method(&"get_hardship_record"):
		var rec: Variant = _call_ensure(&"get_hardship_record")
		if rec is Dictionary and not (rec as Dictionary).is_empty():
			return (rec as Dictionary).duplicate(true)
	var hmap: Variant = session.get(&"hardship_records")
	if hmap is Dictionary and (hmap as Dictionary).has(player_slot):
		var slot_rec: Variant = (hmap as Dictionary)[player_slot]
		if slot_rec is Dictionary:
			return (slot_rec as Dictionary).duplicate(true)
	var ch: Variant = session.get(&"chronicle")
	if ch is Object:
		var seed_v: Variant = session.get(&"world_seed")
		var wseed := int(seed_v) if seed_v != null else 1
		var pid := player_slot + 1
		var locs: Variant = session.get(&"slot_locations")
		var place_id := int((locs as Dictionary).get(player_slot, 0)) if locs is Dictionary else 0
		var evs := HardshipImprint.events_from_chronicle(ch as Object)
		return HardshipImprint.evaluate(wseed, {"id": pid, "residence": place_id, "birth_year": 1}, evs)
	return {}


func _pick_op(primary: String, fallback: String) -> String:
	if CommandOps.has(StringName(primary)):
		return primary
	if fallback != "" and CommandOps.has(StringName(fallback)):
		return fallback
	return primary


func _key_or_title(prefix: String, raw_id: String) -> String:
	var clean := raw_id.strip_edges().to_lower()
	var k := "%s.%s" % [prefix, clean]
	if clean != "" and strings.has_key(k):
		return t(k)
	return clean.replace("_", " ").capitalize()


# ------------------------------------------------------------------ cards

func combat_stance_card() -> Dictionary:
	var c := _combat()
	var a := _armour()
	var cb: Dictionary = c.get_combatant(player_slot) if c != null else {}
	var ar: Dictionary = a.get_slot_armour(player_slot) if a != null else {}

	if cb.is_empty() and ar.is_empty():
		return card(
			"tactical.combat_stance",
			t("tactical.combat.title"),
			[t("error.action.not_ready")],
			status("idle", "tactical.status.unavailable"),
			false,
			t("error.action.not_ready")
		)

	var style := String(cb.get("combat_style", "simple"))
	var stance := String(cb.get("stance", "guard"))
	var state := String(cb.get("state", "idle"))
	var guard_dir := String(cb.get("guard_dir", ""))
	var guard_active := bool(cb.get("guard_active", false))
	var wid := String(cb.get("weapon_id", ""))
	var fam := String(cb.get("family", ""))
	var hp := int(round(float(cb.get("hp", 0.0))))
	var max_hp := int(round(float(cb.get("max_hp", 0.0))))
	var stam := int(round(float(cb.get("stamina", 0.0))))
	var max_stam := int(round(float(cb.get("max_stamina", 0.0))))
	var poise := int(round(float(cb.get("poise", 0.0))))
	var max_poise := int(round(float(cb.get("max_poise", 0.0))))
	var winded := int(cb.get("winded_ticks", 0))
	var parry_w := int(cb.get("parry_window_ticks", 0))
	var riposte_w := int(cb.get("riposte_window_ticks", 0))
	var chambers := int(cb.get("chambers_landed", 0))
	var hits_landed := int(cb.get("hits_landed", 0))
	var hits_taken := int(cb.get("hits_taken", 0))

	var wname := t("tactical.combat.unarmed")
	if c != null and wid != "" and c.weapons.has(wid):
		wname = String((c.weapons[wid] as Dictionary).get("name", wid))
	if wname.begins_with("wpn."):                    # "wpn.blade.arming": the core's id, until the weapon has a name
		var parts := wname.split(".")
		wname = (" ".join([parts[parts.size() - 1], parts[1]])).replace("_", " ").capitalize()
	elif wid != "":
		wname = wid.replace(".", " ").replace("_", " ").capitalize()

	var pieces_map: Dictionary = ar.get("pieces", {}) if ar.get("pieces") is Dictionary else {}
	var armour_rows: Array[Dictionary] = []
	var lowest_cond_pct := 100
	var max_soak_pct := 0
	var any_burning := false
	var any_frozen := false
	var total_dents := 0
	var total_corr := 0

	for bs: String in M9ArmourMaterials.BODY_SLOTS:
		if not pieces_map.has(bs):
			continue
		var p: Dictionary = pieces_map[bs]
		var cond_pct := clampi(int(round(float(p.get("condition", 1.0)) * 100.0)), 0, 100)
		var soak_pct := clampi(int(round(float(p.get("soak", 0.0)) * 100.0)), 0, 100)
		var burn := bool(p.get("burning", false))
		var froz := bool(p.get("frozen", false))
		var dents := int(p.get("dents", 0))
		var corr := int(p.get("corrosion_steps", 0))
		lowest_cond_pct = mini(lowest_cond_pct, cond_pct)
		max_soak_pct = maxi(max_soak_pct, soak_pct)
		any_burning = any_burning or burn
		any_frozen = any_frozen or froz
		total_dents += dents
		total_corr += corr
		armour_rows.append({
			"body_slot": bs,
			"construction": String(p.get("construction", "")),
			"gear_id": String(p.get("gear_id", "")),
			"material_label": String(p.get("material_label", "")),
			"coverage_pct": clampi(int(round(float(p.get("coverage", 1.0)) * 100.0)), 0, 100),
			"condition_pct": cond_pct,
			"soak_pct": soak_pct,
			"soak_liquid": String(p.get("soak_liquid", "")),
			"temp_c": snappedf(float(p.get("temp_c", 18.0)), 0.1),
			"burning": burn,
			"frozen": froz,
			"dents": dents,
			"corrosion_steps": corr,
			"corrode_product": String(p.get("corrode_product", "")),
			"treatments": (p.get("treatments", []) as Array).duplicate() if p.get("treatments") is Array else [],
		})

	var guard_txt := _key_or_title("tactical.dir", guard_dir) if guard_active and guard_dir != "" else t("tactical.combat.guard_lowered")
	var lines: Array = [
		t("tactical.combat.stance_line", {
			"style": _key_or_title("tactical.style", style),
			"stance": _key_or_title("tactical.stance", stance),
			"guard": guard_txt,
		}),
		t("tactical.combat.weapon_line", {
			"weapon": wname,
			"family": fam.replace("_", " ").capitalize() if fam != "" else t("tactical.combat.unarmed"),
		}),
		t("tactical.combat.vitals_line", {
			"hp": hp,
			"max_hp": max_hp,
			"stamina": stam,
			"max_stamina": max_stam,
			"poise": poise,
			"max_poise": max_poise,
		}),
	]
	if armour_rows.is_empty():
		lines.append(t("tactical.armour.unarmoured"))  # theme-lint: ok (UiStrings key)
	else:
		lines.append(t("tactical.armour.summary_line", {  # theme-lint: ok (UiStrings key)
			"pieces": tp("tactical.count.piece", armour_rows.size()),
			"condition": lowest_cond_pct,
			"soak": max_soak_pct,
		}))
		if any_burning:
			lines.append(t("tactical.armour.burning_alert"))  # theme-lint: ok (UiStrings key)
		elif any_frozen:
			lines.append(t("tactical.armour.frozen_alert"))  # theme-lint: ok (UiStrings key)
		elif total_dents > 0 or total_corr > 0:
			lines.append(t("tactical.armour.wear_line", {"dents": total_dents, "corrosion": total_corr}))  # theme-lint: ok (UiStrings key)

	var badge := status("info", "tactical.combat.status.ready")
	if state == "staggered" or state == "guard_broken" or any_burning:
		badge = status("critical", "tactical.combat.status.staggered")
	elif winded > 0 or any_frozen or (not armour_rows.is_empty() and lowest_cond_pct < 40):
		badge = status("warning", "tactical.combat.status.winded")
	elif riposte_w > 0 or parry_w > 0:
		badge = status("active", "tactical.combat.status.riposte_ready")
	elif guard_active:
		badge = status("ready", "tactical.combat.status.guarded")

	var cd := card("tactical.combat_stance", t("tactical.combat.title"), lines, badge, true)
	cd["combat_style"] = style
	cd["stance"] = stance
	cd["state"] = state
	cd["guard_dir"] = guard_dir
	cd["guard_active"] = guard_active
	cd["weapon_id"] = wid
	cd["weapon_name"] = wname
	cd["family"] = fam
	cd["hp"] = hp
	cd["max_hp"] = max_hp
	cd["stamina"] = stam
	cd["max_stamina"] = max_stam
	cd["poise"] = poise
	cd["max_poise"] = max_poise
	cd["winded_ticks"] = winded
	cd["parry_window_ticks"] = parry_w
	cd["riposte_window_ticks"] = riposte_w
	cd["chambers_landed"] = chambers
	cd["hits_landed"] = hits_landed
	cd["hits_taken"] = hits_taken
	cd["equipped_armour_count"] = armour_rows.size()  # theme-lint: ok (M9ArmourMaterials metadata)
	cd["lowest_condition_pct"] = lowest_cond_pct if not armour_rows.is_empty() else 0
	cd["max_soak_pct"] = max_soak_pct
	cd["armour_pieces"] = armour_rows  # theme-lint: ok (M9ArmourMaterials metadata)
	return cd


func boss_cards() -> Array:
	var out: Array = []
	var bsim := _boss_sim()
	if bsim == null:
		return out

	for b: Dictionary in bsim.list_bosses():
		var bid := int(b.get("boss_id", 0))
		var bname := String(b.get("name", "")).strip_edges()
		if bname == "":
			bname = t("tactical.boss.unnamed", {"id": bid})
		var arch := String(b.get("archetype", ""))
		var anchor := String(b.get("anchor_settlement_name", ""))
		var phase := String(b.get("phase", BossEncounterSim.PHASE_IDLE))
		var hp := int(b.get("hp", 0))
		var max_hp := maxi(1, int(b.get("max_hp", 1)))
		@warning_ignore("integer_division")
		var hp_pct := clampi((hp * 100) / max_hp, 0, 100)
		var poise := int(b.get("poise", 0))
		var max_poise := maxi(1, int(b.get("max_poise", 1)))
		var stag := int(b.get("stagger_ticks_left", 0))
		var tg_act := bool(b.get("telegraph_active", false))
		var tg_dir := String(b.get("telegraph_dir", ""))
		var tg_name := String(b.get("telegraph_name", ""))
		var tg_dmg := int(b.get("telegraph_damage", 0))
		var weak: Array = b.get("weak_tags", []) if b.get("weak_tags") is Array else []
		var resist: Array = b.get("resist_tags", []) if b.get("resist_tags") is Array else []
		var hazard := String(b.get("hazard_label", ""))
		var aggro_slot := int(b.get("aggro_target_slot", -1))
		var engaged_map: Dictionary = b.get("engaged_slots", {}) if b.get("engaged_slots") is Dictionary else {}
		var slot_engaged := engaged_map.has(str(player_slot))
		var defeated := bool(b.get("defeated", false))
		var r_claimed := bool(b.get("relic_claimed", false))  # theme-lint: ok (BossEncounterSim field key)
		var elig: Array = b.get("eligible_claim_slots", []) if b.get("eligible_claim_slots") is Array else []
		var claimable := defeated and not r_claimed and (player_slot in elig)

		var lines: Array = [
			t("tactical.boss.phase_line", {
				"phase": _key_or_title("tactical.boss.phase", phase.to_lower()),
				"place": anchor if anchor != "" else t("tactical.unknown_place"),
			}),
			t("tactical.boss.vitals_line", {
				"hp": hp,
				"max_hp": max_hp,
				"pct": hp_pct,
				"poise": poise,
				"max_poise": max_poise,
			}),
		]
		if tg_act and not defeated:
			lines.append(t("tactical.boss.telegraph_line", {
				"attack": tg_name if tg_name != "" else t("tactical.boss.heavy_blow"),
				"dir": _key_or_title("tactical.dir", tg_dir),
				"damage": tg_dmg,
			}))
		elif stag > 0 and not defeated:
			lines.append(tp("tactical.boss.stagger_line", stag))
		elif hazard != "" and not defeated:
			lines.append(t("tactical.boss.hazard_line", {"hazard": hazard}))

		if not weak.is_empty():
			lines.append(t("tactical.boss.weak_line", {"tags": ", ".join(weak.map(func(w: Variant) -> String: return String(w).replace("_", " ")))}))
		if claimable:
			lines.append(t("tactical.boss.spoil_ready_line", {"item": String(b.get("relic_blueprint_name", ""))}))  # theme-lint: ok (BossEncounterSim field key)

		var badge := status("info", "tactical.boss.status.stalking")
		var actionable := not defeated
		var why := ""
		if defeated:
			if claimable:
				badge = status("ready", "tactical.boss.status.claimable")
				actionable = true
			else:
				badge = status("idle", "tactical.boss.status.defeated")
				why = t("tactical.boss.defeated_reason")
		elif tg_act:
			badge = status("critical", "tactical.boss.status.telegraph")
		elif stag > 0:
			badge = status("ready", "tactical.boss.status.staggered")
		elif phase == BossEncounterSim.PHASE_2_ENRAGED_TELEGRAPH or phase == BossEncounterSim.PHASE_3_DESPERATION_ARENA:
			badge = status("warning", "tactical.boss.status.enraged")
		elif slot_engaged or phase == BossEncounterSim.PHASE_1_STALK:
			badge = status("active", "tactical.boss.status.engaged")

		var cd := card("tactical.boss.%d" % bid, bname, lines, badge, actionable, why)
		cd["boss_id"] = bid
		cd["archetype"] = arch
		cd["name"] = bname
		cd["epitaph"] = String(b.get("epitaph", ""))
		cd["anchor_settlement_name"] = anchor
		cd["phase"] = phase
		cd["hp"] = hp
		cd["max_hp"] = max_hp
		cd["hp_pct"] = hp_pct
		cd["poise"] = poise
		cd["max_poise"] = max_poise
		cd["stagger_ticks_left"] = stag
		cd["telegraph_active"] = tg_act
		cd["telegraph_dir"] = tg_dir
		cd["telegraph_name"] = tg_name
		cd["telegraph_damage"] = tg_dmg
		cd["weak_tags"] = weak.duplicate()
		cd["resist_tags"] = resist.duplicate()
		cd["hazard_label"] = hazard
		cd["aggro_target_slot"] = aggro_slot
		cd["slot_engaged"] = slot_engaged
		cd["defeated"] = defeated
		cd["relic_claimed"] = r_claimed  # theme-lint: ok (BossEncounterSim field key)
		cd["relic_claimable"] = claimable  # theme-lint: ok (BossEncounterSim field key)
		cd["relic_blueprint_name"] = String(b.get("relic_blueprint_name", ""))  # theme-lint: ok (BossEncounterSim field key)
		out.append(cd)
	return out


func lair_cards() -> Array:
	var out: Array = []
	var lsim := _lair_sim()
	if lsim == null:
		return out
	var disc_list: Array = lsim.discovered_lairs_by_slot.get(player_slot, []) if lsim.discovered_lairs_by_slot.has(player_slot) else []
	var clr_list: Array = lsim.cleared_lairs_by_slot.get(player_slot, []) if lsim.cleared_lairs_by_slot.has(player_slot) else []

	var lids: Array = lsim.lairs_by_id.keys()
	lids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))

	for lid_v: Variant in lids:
		var lid := int(lid_v)
		var l: Dictionary = lsim.lairs_by_id[lid_v]
		var sp := String(l.get("species", ""))
		var lkind := String(l.get("kind", ""))
		var lclass := String(l.get("lair_class", "den"))
		var pop := int(l.get("population", 0))
		var cap := maxi(1, int(l.get("capacity", 1)))
		var tier := int(l.get("tier", 0))
		var stage := String(l.get("stage_name", "sign"))
		var pressure := snappedf(float(l.get("pressure", 0.0)), 0.01)
		var rad_km := snappedf(float(l.get("territory_radius", 0.0)), 0.1)
		var raid_days := int(l.get("days_until_raid", -1))
		var promoted := bool(l.get("notable_promoted", false))
		var nname := String(l.get("notable_name", ""))
		var cleared := bool(l.get("cleared", false))
		var cleared_by := int(l.get("cleared_by_slot", -1))
		var discovered := (lid in disc_list) or cleared or (lid in clr_list)

		var title := t("tactical.lair.card_title", {
			"species": sp.replace("_", " ").capitalize(),
			"class": lclass.replace("_", " ").capitalize(),
		})
		var lines: Array = [
			t("tactical.lair.stage_line", {
				"stage": _key_or_title("tactical.lair.stage", stage),
				"pop": pop,
				"cap": cap,
				"radius_km": "%.1f" % rad_km,
			}),
		]
		if cleared:
			lines.append(t("tactical.lair.cleared_line"))
		else:
			if raid_days >= 0:
				lines.append(tp("tactical.lair.raid_countdown", raid_days))
			if promoted and nname != "":
				lines.append(t("tactical.lair.champion_line", {"name": nname.replace("_", " ")}))
			lines.append(t("tactical.lair.discovered_line") if discovered else t("tactical.lair.undiscovered_line"))

		var badge := status("idle", "tactical.lair.status.undiscovered")
		if cleared:
			badge = status("ready", "tactical.lair.status.cleared")
		elif tier >= 4 or (raid_days >= 0 and raid_days <= 1):
			badge = status("critical", "tactical.lair.status.overflowing")
		elif tier >= 3:
			badge = status("warning", "tactical.lair.status.infested")
		elif discovered:
			badge = status("caution", "tactical.lair.status.active")

		var cd := card(
			"tactical.lair.%d" % lid,
			title,
			lines,
			badge,
			not cleared,
			t("tactical.lair.cleared_reason") if cleared else ""
		)
		cd["lair_id"] = lid
		cd["kind"] = lkind
		cd["lair_class"] = lclass
		cd["species"] = sp
		cd["population"] = pop
		cd["capacity"] = cap
		cd["tier"] = tier
		cd["stage_name"] = stage
		cd["pressure"] = pressure
		cd["territory_radius"] = rad_km
		cd["days_until_raid"] = raid_days
		cd["notable_promoted"] = promoted
		cd["notable_name"] = nname
		cd["discovered"] = discovered
		cd["cleared"] = cleared
		cd["cleared_by_slot"] = cleared_by
		cd["cleared_by_player"] = (lid in clr_list) or (cleared and cleared_by == player_slot)
		out.append(cd)
	return out


func puzzle_cards() -> Array:
	var out: Array = []
	var pe := _puzzle_engine()
	if pe == null:
		return out
	var mechs := pe.get_all_mechanisms()
	var vault := pe.get_master_vault_state()

	for mid: String in DungeonPuzzleEngine.MECHANISM_IDS:
		if not mechs.has(mid):
			continue
		var m: Dictionary = mechs[mid]
		var solved := bool(m.get("solved", false))
		var title := _key_or_title("tactical.puzzle.mech", mid)
		var lines: Array = []
		var badge := status("info", "tactical.puzzle.status.unsolved")

		if mid == "rune_dial_obelisk":  # theme-lint: ok (DungeonPuzzleEngine mechanism id)
			var clue := String(m.get("clue_inscription", "")).strip_edges()
			var turns := int(m.get("turns_count", 0))
			if clue != "":
				lines.append(t("tactical.puzzle.hint_line", {"hint": clue}))
			lines.append(tp("tactical.puzzle.turns_line", turns))
			if turns > 0 and not solved:
				badge = status("active", "tactical.puzzle.status.in_progress")
		elif mid == "counterweight_portcullis":
			@warning_ignore("integer_division")
			var load_kg := int(m.get("total_load_milli_kg", 0)) / 1000
			@warning_ignore("integer_division")
			var tgt_kg := int(m.get("target_milli_kg", 150000)) / 1000
			@warning_ignore("integer_division")
			var lift_pct := int(m.get("lift_pct_milli", 0)) / 10
			var jammed := bool(m.get("jammed", false))
			lines.append(t("tactical.puzzle.portcullis_line", {
				"load": load_kg,
				"target": tgt_kg,
				"lift": lift_pct,
			}))
			if jammed:
				lines.append(t("tactical.puzzle.portcullis_jammed"))
				badge = status("warning", "tactical.puzzle.status.jammed")
			elif load_kg > 0 and not solved:
				badge = status("active", "tactical.puzzle.status.in_progress")
		elif mid == "floodgate_sluice_cistern":
			var hmap: Dictionary = m.get("heights_mm", {}) if m.get("heights_mm") is Dictionary else {}
			var fire_on := bool(m.get("fire_curtain_active", true))
			var ledge_ok := bool(m.get("upper_ledge_reachable", false))
			lines.append(t("tactical.puzzle.sluice_levels_line", {
				"upper": int(hmap.get("cistern_upper", 0)),
				"canal": int(hmap.get("cistern_canal", 0)),
				"grate": int(hmap.get("cistern_grate", 0)),
			}))
			lines.append(t("tactical.puzzle.sluice_state_line", {
				"curtain": t("tactical.puzzle.curtain_burning") if fire_on else t("tactical.puzzle.curtain_quenched"),
				"ledge": t("tactical.puzzle.ledge_open") if ledge_ok else t("tactical.puzzle.ledge_low"),
			}))
			if fire_on and not solved:
				badge = status("caution", "tactical.puzzle.status.hazard_active")
			elif int(m.get("valve_turns", 0)) > 0 and not solved:
				badge = status("active", "tactical.puzzle.status.in_progress")
		elif mid == "brazier_mirror_relay":
			var lit := bool(m.get("brazier_lit", false))
			var hit := String(m.get("beam_hit_type", "unlit"))
			var melted := bool(m.get("wax_seal_melted", false))
			lines.append(t("tactical.puzzle.relay_line", {
				"source": t("tactical.puzzle.source_lit") if lit else t("tactical.puzzle.source_unlit"),
				"hit": hit.replace("_", " "),
				"seal": t("tactical.puzzle.seal_melted") if melted else t("tactical.puzzle.seal_intact"),
			}))
			if lit and not solved:
				badge = status("active", "tactical.puzzle.status.in_progress")
		elif mid == "acoustic_bell_flagstones":
			var prog := int(m.get("progress_index", 0))
			var seq_len := (m.get("target_sequence", []) as Array).size() if m.get("target_sequence") is Array else 4
			var glyphs: Array = m.get("target_visual_glyphs", []) if m.get("target_visual_glyphs") is Array else []
			var last_cue := String(m.get("last_visual_cue", "")).strip_edges()
			lines.append(t("tactical.puzzle.flagstones_line", {
				"progress": prog,
				"total": seq_len,
				"glyphs": " ".join(glyphs),
			}))
			if last_cue != "":
				lines.append(last_cue)
			if prog > 0 and not solved:
				badge = status("active", "tactical.puzzle.status.in_progress")

		if solved:
			badge = status("ready", "tactical.puzzle.status.solved")

		var cd := card(
			"tactical.puzzle.%s" % mid,
			title,
			lines,
			badge,
			not solved,
			t("tactical.puzzle.solved_reason") if solved else ""
		)
		cd["card_kind"] = "mechanism"
		cd["mechanism_id"] = mid
		cd["solved"] = solved
		cd["state"] = m.duplicate(true)
		out.append(cd)

	# Master vault seal summary card
	var eng_n := int(vault.get("locks_engaged_count", 0))
	var req_n := int(vault.get("locks_required_count", DungeonPuzzleEngine.MECHANISM_IDS.size()))
	var unlocked := bool(vault.get("vault_unlocked", false))
	var vname := String(vault.get("vault_name", "")).strip_edges()
	var v_badge := status("ready", "tactical.puzzle.status.vault_open") if unlocked else (
		status("active", "tactical.puzzle.status.in_progress") if eng_n > 0 else status("info", "tactical.puzzle.status.sealed")
	)
	var v_cd := card(
		"tactical.puzzle.master_vault",
		vname if vname != "" else t("tactical.puzzle.vault_title"),
		[
			t("tactical.puzzle.vault_seals_line", {"engaged": eng_n, "required": req_n}),
		],
		v_badge,
		not unlocked
	)
	v_cd["card_kind"] = "vault"
	v_cd["locks_engaged_count"] = eng_n
	v_cd["locks_required_count"] = req_n
	v_cd["vault_unlocked"] = unlocked
	out.append(v_cd)

	return out


func wildlife_cards() -> Array:
	var out: Array = []
	var eco := _ecology()
	if eco == null:
		return out
	var trails := eco.get_slot_spoor_trails(player_slot, false)
	var trails_by_biome := {}
	for tr: Dictionary in trails:
		var bid := String(tr.get("biome_id", ""))
		trails_by_biome[bid] = int(trails_by_biome.get(bid, 0)) + 1

	for bid: String in WildlifeEcologySim.BIOME_ORDER:
		if not eco.biomes.has(bid):
			continue
		var b: Dictionary = eco.biomes[bid]
		var bdef: Dictionary = WildlifeEcologySim.BIOME_DEFS.get(bid, {})
		var bname := String(bdef.get("display_name", bid.replace("_", " ").capitalize()))
		@warning_ignore("integer_division")
		var forage_pct := int(b.get("forage_stock", 0)) / 1000
		@warning_ignore("integer_division")
		var herb_n := int(b.get("herbivore_pop", 0)) / WildlifeEcologySim.MILLI
		@warning_ignore("integer_division")
		var pred_n := int(b.get("predator_pop", 0)) / WildlifeEcologySim.MILLI
		@warning_ignore("integer_division")
		var apex_n := int(b.get("apex_pop", 0)) / WildlifeEcologySim.MILLI
		var raid_m := int(b.get("road_raid_pressure", 0))
		@warning_ignore("integer_division")
		var raid_pct := raid_m / 1000
		var mig_in := int(b.get("migration_in_milli", 0))
		var mig_out := int(b.get("migration_out_milli", 0))
		var starv := int(b.get("starvation_days", 0))
		var overg := int(b.get("overgraze_days", 0))
		var spoor_n := int(trails_by_biome.get(bid, 0))

		var lines: Array = [
			t("tactical.wildlife.pops_line", {
				"herbivores": herb_n,
				"predators": pred_n,
				"apex": apex_n,
			}),
			t("tactical.wildlife.pressure_line", {
				"forage": forage_pct,
				"raid": raid_pct,
				"spoor": tp("tactical.count.spoor", spoor_n),
			}),
		]
		if mig_in > 0 or mig_out > 0:
			@warning_ignore("integer_division")
			lines.append(t("tactical.wildlife.migration_line", {
				"inflow": mig_in / WildlifeEcologySim.MILLI,
				"outflow": mig_out / WildlifeEcologySim.MILLI,
			}))

		var badge := status("ready", "tactical.wildlife.status.balanced")
		if raid_m >= WildlifeEcologySim.RAID_PRESSURE_THRESHOLD_MILLI:
			badge = status("critical", "tactical.wildlife.status.raid_alert")
		elif starv > 0 or overg > 0:
			badge = status("warning", "tactical.wildlife.status.stressed")
		elif mig_in > 0 or mig_out > 0:
			badge = status("caution", "tactical.wildlife.status.migrating")

		var cd := card("tactical.wildlife.biome.%s" % bid, bname, lines, badge, true)
		cd["card_kind"] = "biome"
		cd["biome_id"] = bid
		cd["forage_pct"] = forage_pct
		cd["herbivore_count"] = herb_n
		cd["predator_count"] = pred_n
		cd["apex_count"] = apex_n
		cd["road_raid_pressure_pct"] = raid_pct
		cd["migration_in_milli"] = mig_in
		cd["migration_out_milli"] = mig_out
		cd["starvation_days"] = starv
		cd["overgraze_days"] = overg
		cd["spoor_count"] = spoor_n
		out.append(cd)

	for tr: Dictionary in trails:
		var tid := int(tr.get("trail_id", 0))
		var sp_name := String(tr.get("species_name", ""))
		var lbl := String(tr.get("label", ""))
		var tok := String(tr.get("badge_token", ""))
		@warning_ignore("integer_division")
		var fresh_pct := int(tr.get("freshness_milli", 0)) / 10
		@warning_ignore("integer_division")
		var conf_pct := int(tr.get("id_confidence_milli", 0)) / 10
		var age_h := int(tr.get("age_hours", 0))
		var hdg := int(tr.get("heading_deg", 0))

		var lines: Array = [
			t("tactical.spoor.detail_line", {
				"glyph": tok,
				"label": lbl,
				"fresh": fresh_pct,
			}),
			t("tactical.spoor.heading_line", {
				"heading": hdg,
				"age": age_h,
				"confidence": conf_pct,
			}),
		]
		var sbadge := status("active", "tactical.spoor.status.fresh") if fresh_pct >= 60 else status("caution", "tactical.spoor.status.fading")
		var scd := card("tactical.wildlife.spoor.%d" % tid, sp_name if sp_name != "" else lbl, lines, sbadge, true)
		scd["card_kind"] = "spoor_trail"
		scd["trail_id"] = tid
		scd["biome_id"] = String(tr.get("biome_id", ""))
		scd["species_id"] = String(tr.get("species_id", ""))
		scd["species_name"] = sp_name
		scd["kind"] = String(tr.get("kind", ""))
		scd["shape_glyph"] = String(tr.get("shape_glyph", ""))
		scd["badge_token"] = tok
		scd["freshness_pct"] = fresh_pct
		scd["age_hours"] = age_h
		scd["heading_deg"] = hdg
		scd["confidence_pct"] = conf_pct
		scd["gore_remapped"] = bool(tr.get("gore_remapped", false))
		out.append(scd)

	return out


func hardship_scars_card() -> Dictionary:
	var rec := _hardship_record()
	if rec.is_empty():
		return card(
			"tactical.hardship_scars",
			t("tactical.hardship.title"),
			[t("error.action.not_ready")],
			status("idle", "tactical.status.unavailable"),
			false,
			t("error.action.not_ready")
		)
	var matched: Array = rec.get("matched_hardships", []) if rec.get("matched_hardships") is Array else []
	var tags: Array = rec.get("imprint_tags", []) if rec.get("imprint_tags") is Array else []
	var primary := String(rec.get("primary_imprint", "")).strip_edges()
	var deltas: Dictionary = rec.get("trait_deltas", {}) if rec.get("trait_deltas") is Dictionary else {}
	var nudges: Dictionary = rec.get("skill_nudges", {}) if rec.get("skill_nudges") is Dictionary else {}
	var bark := String(rec.get("bark", "")).strip_edges()

	var delta_parts: Array[String] = []
	var dkeys := deltas.keys()
	dkeys.sort()
	for dk_v: Variant in dkeys:
		var dk := String(dk_v)
		var dv := int(deltas[dk_v])
		if dv != 0:
			var sign_s := "+%d" % dv if dv > 0 else "%d" % dv
			delta_parts.append("%s %s" % [dk.capitalize(), sign_s])

	var lines: Array = []
	if matched.is_empty():
		lines.append(t("tactical.hardship.none_line"))
	else:
		lines.append(t("tactical.hardship.primary_line", {
			"imprint": primary.replace("_", " ").capitalize() if primary != "" else t("tactical.hardship.unmarked"),
			"count": tp("tactical.count.scar", matched.size()),
		}))
		if not delta_parts.is_empty():
			lines.append(t("tactical.hardship.traits_line", {"shifts": ", ".join(delta_parts)}))
		if not nudges.is_empty():
			lines.append(tp("tactical.hardship.skills_line", nudges.size()))
		if bark != "":
			lines.append(bark)

	var badge := status("caution", "tactical.hardship.status.scarred") if not matched.is_empty() else status("ready", "tactical.hardship.status.unscathed")
	var cd := card("tactical.hardship_scars", t("tactical.hardship.title"), lines, badge, true)
	cd["person_id"] = int(rec.get("person_id", 0))
	cd["place_id"] = int(rec.get("place_id", 0))
	cd["birth_year"] = int(rec.get("birth_year", 0))
	cd["childhood_years"] = int(rec.get("childhood_years", 14))
	cd["primary_imprint"] = primary
	cd["matched_hardships"] = matched.duplicate()
	cd["imprint_tags"] = tags.duplicate()
	cd["trait_deltas"] = deltas.duplicate(true)
	cd["adjusted_traits"] = (rec.get("adjusted_traits", {}) as Dictionary).duplicate(true) if rec.get("adjusted_traits") is Dictionary else {}
	cd["skill_nudges"] = nudges.duplicate(true)
	cd["bark"] = bark
	cd["digest"] = String(rec.get("digest", ""))
	return cd


# ------------------------------------------------------------------ actions (CommandBus)

func set_combat_style(style: String) -> Dictionary:
	var clean := style.strip_edges().to_lower()
	return submit("m9_combat_style", {"combat_style": clean, "style": clean})


func set_combat_stance(stance: String) -> Dictionary:
	return submit("m9_combat_stance", {"stance": stance.strip_edges().to_lower()})


func set_combat_weapon(weapon_id: String) -> Dictionary:
	return submit("m9_combat_weapon", {"weapon_id": weapon_id.strip_edges()})


func equip_armour(body_slot: String, construction_id: String, material_id: String, opts: Dictionary = {}) -> Dictionary:
	var args := opts.duplicate(true)
	args["body_slot"] = body_slot.strip_edges().to_lower()
	args["construction_id"] = construction_id.strip_edges()
	args["material_id"] = material_id.strip_edges()
	return submit("m9_armour_equip", args)  # theme-lint: ok (M9ArmourMaterials CommandOp)


func repair_armour(body_slot: String, amount: float = 1.0, clear_dents: bool = true) -> Dictionary:
	return submit("m9_armour_repair", {  # theme-lint: ok (M9ArmourMaterials CommandOp)
		"body_slot": body_slot.strip_edges().to_lower(),
		"amount": clampf(amount, 0.01, 1.0),
		"clear_dents": clear_dents,
	})


func discover_lair(lair_id: int) -> Dictionary:
	return submit("lair_discover", {"lair_id": lair_id})


func clear_lair(lair_id: int) -> Dictionary:
	return submit("lair_clear", {"lair_id": lair_id})


func engage_boss(boss_id: int, role: String = "", weapon_material: String = "") -> Dictionary:
	var op := _pick_op("boss_engage", "boss_challenge")
	var args := {"boss_id": boss_id}
	if role.strip_edges() != "":
		args["role"] = role.strip_edges().to_lower()
	if weapon_material.strip_edges() != "":
		args["weapon_material"] = weapon_material.strip_edges().to_lower()
	return submit(op, args)


func strike_boss(
	boss_id: int,
	attack_dir: String = "OVERHEAD",
	heavy: bool = false,
	taunt: bool = false,
	weapon_material: String = "",
	base_damage: int = 64
) -> Dictionary:
	var args := {
		"boss_id": boss_id,
		"attack_dir": attack_dir.strip_edges().to_upper(),
		"heavy": heavy,
		"taunt": taunt,
		"base_damage": maxi(1, base_damage),
	}
	if weapon_material.strip_edges() != "":
		args["weapon_material"] = weapon_material.strip_edges().to_lower()
	return submit("boss_strike", args)


func parry_boss_telegraph(boss_id: int, guard_dir: String) -> Dictionary:
	return submit("boss_parry_telegraph", {
		"boss_id": boss_id,
		"guard_dir": guard_dir.strip_edges().to_upper(),
	})


func cast_boss_counter(boss_id: int, substance: String, form: String = "bolt", base_damage: int = 78) -> Dictionary:
	return submit("boss_cast_counter", {
		"boss_id": boss_id,
		"substance": substance.strip_edges().to_lower(),
		"form": form.strip_edges().to_lower(),
		"base_damage": maxi(1, base_damage),
	})


func claim_boss_relic(boss_id: int) -> Dictionary:  # theme-lint: ok (BossEncounterSim op helper)
	return submit("boss_claim_relic", {"boss_id": boss_id})  # theme-lint: ok (BossEncounterSim CommandOp)


func interact_puzzle(mechanism_id: String, action: String, params: Dictionary = {}) -> Dictionary:
	var args := params.duplicate(true)
	args["mechanism_id"] = mechanism_id.strip_edges().to_lower()
	args["action"] = action.strip_edges().to_lower()
	return submit("puzzle_interact", args)


func snapshot() -> Dictionary:
	return {
		"format": FORMAT,
		"slot": player_slot,
		"funds": coin(),
		"combat_stance": combat_stance_card(),
		"bosses": boss_cards(),
		"lairs": lair_cards(),
		"puzzles": puzzle_cards(),
		"wildlife": wildlife_cards(),
		"hardship_scars": hardship_scars_card(),
	}

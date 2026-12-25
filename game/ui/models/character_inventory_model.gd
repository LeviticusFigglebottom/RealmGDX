class_name CharacterInventoryModel
extends SessionCardsModel
## Headless Character Sheet, Skills, Equipment & Satchel Model (pure RefCounted, per player slot).
##
## Reads live `ValleySession.progression.weapon_skills` (6 canonical weapon families + perk milestones),
## `ValleySession.m9_world.item_ledger` (equipment slots, pack items, encumbrance, durability, provenance,
## and non-combat craft skills), and `ValleySession.purse`.
## Every mutation routes strictly through `ValleySession.submit_sim_command()` via `CommandBus`
## (`equip_item`, `unequip_item`, `repair_item`, `name_item`, `record_weapon_use`).

const PlayerWords := preload("res://ui/kit/player_words.gd")
const FORMAT := "realm-character-inventory-model/1"

const CRAFT_SKILL_ORDER: Array[String] = ["craft", "cooking", "alchemy"]

const EQUIP_SLOT_ALIASES := {
	"weapon": "main_hand",
	"offhand": "off_hand",
	"armour": "torso:over",  # theme-lint: ok (UI equip slot alias)
	"cloak": "cloak:cloak",
	"charm": "neck",
}


func _init(p_session: Object, p_slot: int = 0, p_strings: UiStrings = null) -> void:
	super(p_session, p_slot, p_strings)


# ------------------------------------------------------------------ attributes (cloud SK: the skill trees' own model answers)

var _trees: SkillTreeModel = null


func trees() -> SkillTreeModel:
	if _trees == null:
		_trees = SkillTreeModel.new(session, player_slot, strings)
	return _trees


## Points to spend, then the six attributes; `actions` holds "raise_attribute" while a point can go there.
func attribute_cards() -> Array:
	var tm := trees()
	var cards := tm.attribute_cards()
	if cards.is_empty():
		return cards
	for c: Dictionary in cards:
		c["actions"] = ["raise_attribute"] if bool(c.get("enabled", false)) else []
	return [tm.summary_card()] + cards


func raise_attribute(attr_id: String) -> Dictionary:
	var r := trees().raise_attribute(attr_id)
	if bool(r.get("ok", false)):
		r["message"] = t("skilltree.raised", {"name": SkillBook.of(session).word("attributes", attr_id), "value": int(r["value"])})
	else:
		r["message"] = t("skilltree.reason.attr_full" if String(r.get("reason", "")) == "max" else "skilltree.reason.no_attr_points")
	return r


# ------------------------------------------------------------------ backend readers

func _weapon_skills() -> WeaponSkills:
	if session == null:
		return null
	var prog: Variant = session.get(&"progression")
	return (prog as ProgressionWorld).weapon_skills if prog is ProgressionWorld else null


func _ledger() -> ItemLedger:
	if session == null:
		return null
	var m9: Variant = session.get(&"m9_world")
	return (m9 as M9WorldState).item_ledger if m9 is M9WorldState else null


static func _resolve_equip_slot(slot_name: String) -> String:
	var norm := slot_name.strip_edges()
	if EQUIP_SLOT_ALIASES.has(norm):
		return String(EQUIP_SLOT_ALIASES[norm])
	return norm


func _slot_label(equip_slot: String) -> String:
	var zone := equip_slot.split(":")[0]
	if zone.begins_with("back"):
		zone = "back"
	elif zone.begins_with("belt"):
		zone = "belt"
	elif zone.begins_with("ring"):
		zone = "ring"
	var key := "char.slot.%s" % zone
	return t(key) if strings.has_key(key) else t("char.slot.gear")


func _tier_status(tier: String) -> Dictionary:
	var key := "char.tier.%s" % tier if strings.has_key("char.tier.%s" % tier) else "char.tier.novice"
	if tier == "grandmaster" or tier == "master":
		return status("ready", key)
	if tier == "journeyman":
		return status("active", key)
	if tier == "apprentice":
		return status("info", key)
	return status("idle", key)


func _equipped_map(led: ItemLedger) -> Dictionary:
	if led == null or not led.is_slot_active(player_slot):
		return {}
	var st := led.slot_state(player_slot)
	var eq_v: Variant = st.get("equipment", {})
	return eq_v as Dictionary if eq_v is Dictionary else {}


func _container_lookup(led: ItemLedger) -> Dictionary:
	var out := {}
	if led == null or not led.is_slot_active(player_slot):
		return out
	var st := led.slot_state(player_slot)
	var conts_v: Variant = st.get("containers", {})
	if not (conts_v is Dictionary):
		return out
	var conts: Dictionary = conts_v
	var ckeys := conts.keys()
	ckeys.sort()
	for cid_v: Variant in ckeys:
		var cid := String(cid_v)
		var c: Variant = conts[cid_v]
		if c is Dictionary:
			for iid_v: Variant in ((c as Dictionary).get("item_ids", []) as Array):
				out[int(iid_v)] = cid
	return out


func _item_card(it: ItemModel, equip_slot: String, container_id: String) -> Dictionary:
	var cond: Dictionary = it.condition
	var dur := int(cond.get("durability_hits", 0))
	var max_dur := maxi(1, int(cond.get("max_durability_hits", 1)))
	var dur_pct := clampi(int(round(100.0 * float(dur) / float(max_dur))), 0, 100)
	var cond_state := String(cond.get("state", "sound"))
	var weight := snappedf(it.effective_weight_kg(), 0.01)
	var is_equipped := equip_slot != ""
	var title := it.display_name if it.display_name.strip_edges() != "" else t("char.item.untitled")

	var st: Dictionary
	if cond_state == "broken":
		st = status("critical", "char.item.broken")
	elif cond_state == "damaged":
		st = status("warning", "char.item.damaged")
	elif cond_state == "worn":
		st = status("caution", "char.item.worn")
	elif is_equipped:
		st = status("active", "char.item.equipped")
	else:
		st = status("ready", "char.item.sound")

	var lines: Array = []
	if is_equipped:
		lines.append(t("char.item.slot_line", {"slot": _slot_label(equip_slot)}))
	lines.append(t("char.item.weight_durability", {
		"kg": weight,
		"pct": dur_pct,
		"cur": dur,
		"max": max_dur,
	}))
	if it.maker_name != "" or it.origin_settlement != "":
		lines.append(t("char.item.provenance", {
			"maker": it.maker_name if it.maker_name != "" else t("char.item.unknown_maker"),
			"place": it.origin_settlement if it.origin_settlement != "" else t("char.item.unknown_place"),
			"year": it.crafted_year,
		}))
	if it.promoted:
		lines.append(t("char.item.promoted"))
	if it.is_stolen():
		lines.append(t("char.item.stolen"))
	if it.bulky:
		lines.append(t("char.item.bulky"))
	if not it.history.is_empty():
		lines.append(tp("char.item.history_count", it.history.size()))

	var cid := "char.equip.%s" % equip_slot if is_equipped else "char.pack.%s" % RealmRng.to_hex64(it.item_id)
	var c := card(cid, title, lines, st, cond_state != "broken")
	c["item_id"] = it.item_id
	c["item_id_hex"] = RealmRng.to_hex64(it.item_id)
	c["base_id"] = it.base_id
	c["template_kind"] = it.template_kind
	c["equip_slot"] = equip_slot
	c["container_id"] = container_id
	c["equipped"] = is_equipped
	c["weight_kg"] = weight
	c["durability_hits"] = dur
	c["max_durability_hits"] = max_dur
	c["durability_pct"] = dur_pct
	c["condition_state"] = cond_state
	c["maker_name"] = it.maker_name
	c["origin_settlement"] = it.origin_settlement
	c["crafted_year"] = it.crafted_year
	c["promoted"] = it.promoted
	c["stolen"] = it.is_stolen()
	c["bulky"] = it.bulky
	c["quirks"] = it.quirks.duplicate()
	c["history"] = it.history.duplicate(true)
	c["can_repair"] = cond_state != "broken" and dur < max_dur
	c["actions"] = ["unequip_item", "repair_item", "name_item"] if is_equipped else ["equip_item", "repair_item", "name_item"]
	return c


# ------------------------------------------------------------------ cards

func summary_card() -> Dictionary:
	var ws := _weapon_skills()
	var led := _ledger()
	if ws == null and led == null:
		return card("char.summary", t("char.title"), [t("error.action.not_ready")], status("idle"), false, t("error.action.not_ready"))

	var title := t("char.title")
	var enc_kg := 0.0
	var cap_kg := ItemLedger.CARRY_CAPACITY_KG
	var load_frac := 0.0
	var equipped_n := 0
	var worn_kg := 0.0
	var total_items := 0
	if led != null and led.is_slot_active(player_slot):
		var st := led.slot_state(player_slot)
		var nm := String(st.get("name", "")).strip_edges()
		if nm != "":
			title = PlayerWords.name_for(player_slot, nm)
		enc_kg = snappedf(float(st.get("encumbrance_kg", 0.0)), 0.01)
		load_frac = snappedf(float(st.get("load_frac", 0.0)), 0.001)
		total_items = led.list_items(player_slot).size()
		var eq := _equipped_map(led)
		for es: String in ItemLedger.EQUIP_SLOTS:
			if int(eq.get(es, 0)) != 0:
				equipped_n += 1
				var worn := led.get_item(player_slot, int(eq[es]))
				worn_kg += worn.effective_weight_kg() if worn != null else 0.0
	var pack_n := maxi(0, total_items - equipped_n)

	var total_perks := 0
	var highest_lvl := 0
	if ws != null and ws.has_slot(player_slot):
		var all_sk := ws.get_all_skills(player_slot)
		for fam: String in WeaponSkills.CANONICAL_FAMILIES:
			var sk: Dictionary = all_sk.get(fam, {})
			var lvl := int(sk.get("level", 0))
			if lvl > highest_lvl:
				highest_lvl = lvl
			var perks_v: Variant = sk.get("unlocked_perks", [])
			if perks_v is Array:
				total_perks += (perks_v as Array).size()

	var overloaded := enc_kg > cap_kg
	var swim_heavy := worn_kg > SwimController.HEAVY_ARMOUR_KG      # what is worn sinks him, not the pack
	var st_badge := status("ready", "char.load.light")
	if overloaded:
		st_badge = status("critical", "char.load.overloaded")
	elif swim_heavy:
		st_badge = status("caution", "char.load.heavy")

	var lines: Array = [
		purse_line(),
		t("char.load.line", {"load_kg": enc_kg, "cap_kg": cap_kg}),
		tp("char.equipped_count", equipped_n),
		tp("char.pack_count", pack_n),
		tp("char.perks_unlocked", total_perks),
	]
	var c := card("char.summary", title, lines, st_badge, true)
	c["funds"] = coin()
	c["encumbrance_kg"] = enc_kg
	c["capacity_kg"] = cap_kg
	c["load_frac"] = load_frac
	c["overloaded"] = overloaded
	c["swim_heavy"] = swim_heavy
	c["equipped_count"] = equipped_n
	c["pack_count"] = pack_n
	c["total_items"] = total_items
	c["unlocked_perks_count"] = total_perks
	c["highest_skill_level"] = highest_lvl
	return c


## Weapon mastery cards (6 canonical WeaponSkills families + perk unlocks) and non-combat craft skills (ItemLedger).
func skill_cards() -> Array:
	var out: Array = []
	var ws := _weapon_skills()
	if ws != null and ws.has_slot(player_slot):
		var all_sk := ws.get_all_skills(player_slot)
		for fam: String in WeaponSkills.CANONICAL_FAMILIES:
			var sk: Dictionary = all_sk.get(fam, {})
			var lvl := int(sk.get("level", 0))
			var xp := int(sk.get("xp", 0))
			var xp_in := int(sk.get("xp_in_level", 0))
			var xp_next := int(sk.get("xp_to_next", WeaponSkills.xp_for_level_step(lvl)))
			var tier := String(sk.get("rank_tier", WeaponSkills.rank_tier_for_level(lvl)))
			var raw_unlocked: Array = sk.get("unlocked_perks", []) if sk.get("unlocked_perks") is Array else []

			var unlocked_records: Array = []
			var unlocked_names: Array[String] = []
			for pid_v: Variant in raw_unlocked:
				var pid := String(pid_v)
				var pd: Dictionary = ws.perks_by_id.get(pid, {})
				var pdisp := String(pd.get("display_name", pid))
				unlocked_records.append({
					"id": pid,
					"name": pdisp,
					"verb": String(pd.get("verb", "")),
				})
				unlocked_names.append(pdisp)

			var next_perk := {}
			var fam_perks: Array = ws.perks_by_family.get(fam, [])
			for pd_v: Variant in fam_perks:
				if not (pd_v is Dictionary):
					continue
				var pd: Dictionary = pd_v
				var pid := String(pd.get("id", ""))
				if not raw_unlocked.has(pid):
					next_perk = {
						"id": pid,
						"name": String(pd.get("display_name", pid)),
						"verb": String(pd.get("verb", "")),
						"required_level": ws.milestone_threshold(int(pd.get("base_threshold", 25))),
					}
					break

			var lines: Array = []
			if lvl >= WeaponSkills.MAX_SKILL_LEVEL:
				lines.append(t("char.skill.level_max", {"level": lvl}))
			else:
				lines.append(t("char.skill.level_xp", {"level": lvl, "xp": xp_in, "next": xp_next}))
			lines.append(tp("char.skill.perks", unlocked_records.size()))
			if not unlocked_names.is_empty():
				lines.append(t("char.skill.perk_list", {"perks": ", ".join(PackedStringArray(unlocked_names))}))
			if not next_perk.is_empty():
				lines.append(t("char.skill.next_perk", {
					"perk": String(next_perk["name"]),
					"level": int(next_perk["required_level"]),
				}))
				var ndoc := String((ws.perks_by_id.get(String(next_perk["id"]), {}) as Dictionary).get("doc", ""))
				next_perk["doc"] = ndoc
				if ndoc != "":
					lines.append(t("char.skill.next_perk_doc", {"perk": String(next_perk["name"]), "doc": ndoc}))
			# B2 skills (cloud X): what the level and perks change in a fight now (WeaponSkills.felt_combat_mods, the
			# same numbers the valley puts on the player's body), and how far the drill-master teaches.
			var felt := ws.felt_combat_mods(player_slot, fam)
			lines.append(_felt_line(felt, fam))
			if lvl < ValleySkillLessons.LESSON_MAX_LEVEL:
				lines.append(t("char.skill.lesson_cap", {"level": ValleySkillLessons.LESSON_MAX_LEVEL}))

			var fam_key := "screen.character.family_%s" % fam
			var title := t(fam_key) if strings.has_key(fam_key) else fam.capitalize()
			var c := card("char.skill.weapon.%s" % fam, title, lines, _tier_status(tier), true)
			c["category"] = "weapon"
			c["family"] = fam
			c["level"] = lvl
			c["xp"] = xp
			c["xp_in_level"] = xp_in
			c["xp_to_next"] = xp_next
			c["rank_tier"] = tier
			c["unlocked_perks"] = unlocked_records
			c["next_perk"] = next_perk
			c["felt_mods"] = felt
			c["live_uses"] = int(sk.get("live_uses", 0))
			c["dummy_uses"] = int(sk.get("dummy_uses", 0))
			c["actions"] = ["record_weapon_use"]
			out.append(c)

	var led := _ledger()
	if led != null and led.is_slot_active(player_slot):
		var st := led.slot_state(player_slot)
		var kn: Dictionary = st.get("knowledge", {}) if st.get("knowledge") is Dictionary else {}
		var cskills: Dictionary = kn.get("skills", {}) if kn.get("skills") is Dictionary else {}
		var known_patterns_n := (kn.get("known_patterns", []) as Array).size() if kn.get("known_patterns") is Array else 0
		var quirks_n := (kn.get("discovered_quirks", []) as Array).size() if kn.get("discovered_quirks") is Array else 0
		for sk_id: String in CRAFT_SKILL_ORDER:
			var lvl_f := snappedf(float(cskills.get(sk_id, 0.0)), 0.1)
			var lvl_i := clampi(int(round(lvl_f)), 0, WeaponSkills.MAX_SKILL_LEVEL)
			var tier := WeaponSkills.rank_tier_for_level(lvl_i)
			var lines2: Array = [t("char.craft_skill.level", {"level": lvl_i})]
			if sk_id == "craft":
				lines2.append(tp("char.craft_skill.patterns", known_patterns_n))
			elif sk_id == "alchemy":
				lines2.append(tp("char.craft_skill.quirks", quirks_n))
			var shift_bonus := -1
			if TradeSkills.WORK_FOR_SKILL.values().has(sk_id):
				# B2 skills (cloud X): what the trade is felt as (TradeSkills, the forge shift's pay) and how far plain work teaches.
				shift_bonus = TradeSkills.shift_bonus_cp(lvl_f)
				lines2.append(t("char.craft_skill.shift_bonus", {"money": VoiceWords.money(int(shift_bonus))}))
				var nb := TradeSkills.next_bonus_level(lvl_f)
				if nb > 0:
					lines2.append(t("char.craft_skill.shift_next", {"level": nb}))
				lines2.append(t("char.craft_skill.shift_teach", {"cap": int(TradeSkills.SHIFT_TEACH_CAP)}))
			var sk_key := "char.craft_skill.%s" % sk_id
			var c2 := card("char.skill.craft.%s" % sk_id, t(sk_key), lines2, _tier_status(tier), true)
			c2["category"] = "non_combat"
			c2["skill_id"] = sk_id
			c2["level"] = lvl_i
			c2["level_float"] = lvl_f
			c2["rank_tier"] = tier
			c2["shift_bonus_cp"] = shift_bonus
			out.append(c2)

	return out


## "Felt now: 9% less stamina a swing, +0.12 m reach, ..." for one family's felt_combat_mods.
func _felt_line(felt: Dictionary, fam: String) -> String:
	var parts: PackedStringArray = []
	var stam := roundi((1.0 - float(felt.get("stamina_mult", 1.0))) * 100.0)
	if stam > 0:
		parts.append(t("char.skill.felt.stamina", {"pct": stam}))
	var reach := float(felt.get("reach_add_m", 0.0))
	if reach >= 0.01:
		parts.append(t("char.skill.felt.reach", {"m": "%.2f" % reach}))
	var poise := roundi((float(felt.get("poise_mult", 1.0)) - 1.0) * 100.0)
	if poise > 0:
		parts.append(t("char.skill.felt.poise", {"pct": poise}))
	var pierce := roundi(float(felt.get("pierce_add", 0.0)) * 100.0)
	if pierce > 0:
		parts.append(t("char.skill.felt.pierce", {"pct": pierce}))
	var draw := roundi((float(felt.get("draw_mult", 1.0)) - 1.0) * 100.0)
	if fam == "ranged" and draw > 0:
		parts.append(t("char.skill.felt.draw", {"pct": draw}))
	if parts.is_empty():
		return t("char.skill.felt.none")
	return t("char.skill.felt", {"effects": ", ".join(parts)})


func equipment_cards() -> Array:
	var out: Array = []
	var led := _ledger()
	if led == null or not led.is_slot_active(player_slot):
		return out
	var eq := _equipped_map(led)
	for es: String in ItemLedger.EQUIP_SLOTS:
		var iid := int(eq.get(es, 0))
		if iid == 0:
			continue
		var it := led.get_item(player_slot, iid)
		if it == null:
			continue
		out.append(_item_card(it, es, ""))
	return out


func pack_cards() -> Array:
	var out: Array = []
	var led := _ledger()
	if led == null or not led.is_slot_active(player_slot):
		return out
	var eq := _equipped_map(led)
	var equipped_ids := {}
	for es: String in ItemLedger.EQUIP_SLOTS:
		var iid := int(eq.get(es, 0))
		if iid != 0:
			equipped_ids[iid] = true
	var cont_map := _container_lookup(led)
	for it: ItemModel in led.list_items(player_slot):
		if equipped_ids.has(it.item_id):
			continue
		out.append(_item_card(it, "", String(cont_map.get(it.item_id, ""))))
	return out


# ------------------------------------------------------------------ verbs (CommandBus)

func equip(item_id: int, slot_name: String = "main_hand") -> Dictionary:
	return submit("equip_item", {
		"item_id": item_id,
		"equip_slot": _resolve_equip_slot(slot_name),
	})


func unequip(slot_name: String) -> Dictionary:
	return submit("unequip_item", {
		"equip_slot": _resolve_equip_slot(slot_name),
	})


func repair(item_id: int) -> Dictionary:
	return submit("repair_item", {
		"item_id": item_id,
	})


func rename_item(item_id: int, new_name: String) -> Dictionary:
	return submit("name_item", {
		"item_id": item_id,
		"name": new_name,
	})


func train_weapon(family: String, amount: int = 25, action: String = "light_hit", target_kind: String = "live_foe") -> Dictionary:
	return submit("record_weapon_use", {
		"weapon": family,
		"action": action,
		"opts": {
			"xp_override": float(amount),
			"target_kind": target_kind,
		},
	})


func snapshot() -> Dictionary:
	return {
		"format": FORMAT,
		"slot": player_slot,
		"funds": coin(),
		"summary": summary_card(),
		"skills": skill_cards(),
		"equipment": equipment_cards(),
		"pack": pack_cards(),
	}

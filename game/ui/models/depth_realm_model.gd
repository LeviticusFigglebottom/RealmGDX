class_name DepthRealmModel
extends SessionCardsModel
## Headless M13 Depth Realm Panel Model: Mounted Combat & Stables, Sailing & Naval Warfare,
## Lordship Governance & Free Voxel Building (G-33, G-34, G-35).
##
## Binds live (duck-typed, null-safe) to:
##   - `ValleySession.m13_session` (`M13Session`: `mounted`, `naval`, `civic_mod`)
##   - `HorsemanshipStablesSim` (via `ensure_horsemanship` / `ensure_stables_sim` / `horsemanship_sim`)
##
## Every mutation routes strictly through `ValleySession.submit_sim_command()` (`SessionCardsModel.submit()`).
## MULTIPLAYER_READY: strictly per `player_slot`; zero Nodes, zero Controls, zero singletons, zero raw RNG.

const FORMAT := "realm-depth-realm-model/1"


func _init(p_session: Object, p_slot: int = 0, p_strings: UiStrings = null) -> void:
	super(p_session, p_slot, p_strings)


# ------------------------------------------------------------------ backend readers (duck-typed & null-safe)

func _m13() -> M13Session:
	if session == null:
		return null
	var m_v: Variant = session.get(&"m13_session")
	if m_v == null and session.has_method(&"ensure_m13_session"):
		m_v = session.call(&"ensure_m13_session", player_slot)
	return m_v as M13Session if m_v is M13Session else null


func _mounted() -> MountedCombatSim:
	var m13 := _m13()
	return m13.mounted if (m13 != null and m13.mounted != null) else null


func _naval() -> SailingNavalSim:
	var m13 := _m13()
	return m13.naval if (m13 != null and m13.naval != null) else null


func _civic() -> LordElectionModding:
	var m13 := _m13()
	return m13.civic_mod if (m13 != null and m13.civic_mod != null) else null


func _stables() -> HorsemanshipStablesSim:
	if session == null:
		return null
	var st_v: Variant = null
	if session.has_method(&"ensure_horsemanship"):
		st_v = session.call(&"ensure_horsemanship", player_slot)
	elif session.has_method(&"ensure_stables_sim"):
		st_v = session.call(&"ensure_stables_sim", player_slot)
	elif session.has_method(&"ensure_horsemanship_sim"):
		st_v = session.call(&"ensure_horsemanship_sim", player_slot)
	else:
		st_v = session.get(&"horsemanship_sim")
		if st_v == null:
			st_v = session.get(&"stables_sim")
	return st_v as HorsemanshipStablesSim if st_v is HorsemanshipStablesSim else null


func _label_for(prefix: String, token: String) -> String:
	var key := "%s.%s" % [prefix, token]
	if strings.has_key(key):
		return t(key)
	return token.replace("_", " ").capitalize()


func _naval_slot_ships(nav: SailingNavalSim) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if nav == null:
		return out
	var ships_v: Variant = nav.get(&"_ships")
	if not (ships_v is Dictionary):
		return out
	var ships_map: Dictionary = ships_v
	var sids := ships_map.keys()
	sids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))
	var slot_k := str(player_slot)
	for sid_v: Variant in sids:
		var sd: Dictionary = ships_map[sid_v]
		var cs: Dictionary = sd.get("crew_stations", {}) if sd.get("crew_stations") is Dictionary else {}
		if int(sd.get("owner_slot", -1)) == player_slot or cs.has(slot_k):
			out.append(sd.duplicate(true))
	return out


func _naval_slot_meta(nav: SailingNavalSim) -> Dictionary:
	if nav == null:
		return {}
	var slots_v: Variant = nav.get(&"_slots")
	if slots_v is Dictionary and (slots_v as Dictionary).has(player_slot):
		return ((slots_v as Dictionary)[player_slot] as Dictionary).duplicate(true)
	return {}


# ------------------------------------------------------------------ cards

func summary_card() -> Dictionary:
	var mnt := _mounted()
	var nav := _naval()
	var civ := _civic()
	var stb := _stables()
	if mnt == null and nav == null and civ == null and stb == null:
		return card("depth.summary", t("depth.title"), [t("error.action.not_ready")], status("idle"), false, t("error.action.not_ready"))

	var m_st: Dictionary = mnt.get_slot_state(player_slot) if mnt != null else {}
	var m_mounts: Dictionary = m_st.get("mounts", {}) if m_st.get("mounts") is Dictionary else {}
	var stb_st: Dictionary = stb.get_slot_state(player_slot) if stb != null else {}
	var stb_mounts: Dictionary = stb_st.get("mounts", {}) if stb_st.get("mounts") is Dictionary else {}
	var total_mounts := m_mounts.size() + stb_mounts.size()

	var nav_ships := _naval_slot_ships(nav)
	var nav_meta := _naval_slot_meta(nav)
	var crew_station := String(nav_meta.get("station", ""))

	var civ_st: Dictionary = civ.get_slot_state(player_slot) if civ != null else {}
	var held: Array = civ_st.get("held_settlements", []) if civ_st.get("held_settlements") is Array else []
	var owned_lots: Array = civ_st.get("owned_lots", []) if civ_st.get("owned_lots") is Array else []
	var voxd_deltas: Dictionary = civ.export_voxd_deltas() if civ != null else {}
	var total_voxels := 0
	for lid_v: Variant in owned_lots:
		var lid := String(lid_v)
		if voxd_deltas.has(lid):
			var ld: Dictionary = voxd_deltas[lid]
			var cells: Dictionary = ld.get("cells", {}) if ld.get("cells") is Dictionary else {}
			total_voxels += cells.size()

	var lines: Array = [
		purse_line(),
		t("depth.summary.forces_line", {
			"mounts": total_mounts,
			"ships": nav_ships.size(),
			"holdings": held.size(),
		}),
		t("depth.summary.build_line", {
			"lots": owned_lots.size(),
			"voxels": total_voxels,
		}),
	]
	if crew_station != "":
		lines.append(t("depth.summary.station_line", {"station": _label_for("depth.station", crew_station)}))

	var any_active := total_mounts > 0 or not nav_ships.is_empty() or not held.is_empty() or not owned_lots.is_empty()
	var badge := status("active", "depth.status.active") if any_active else status("idle", "depth.status.unclaimed")
	var c := card("depth.summary", t("depth.title"), lines, badge, true)
	c["mount_count"] = m_mounts.size()
	c["stable_mount_count"] = stb_mounts.size()
	c["active_mount_id"] = int(m_st.get("active_mount_id", stb_st.get("active_mount_id", 0)))
	c["mounted"] = bool(m_st.get("mounted", false))
	c["ship_count"] = nav_ships.size()
	c["active_ship_id"] = int(nav_meta.get("ship_id", 0))
	c["crew_station"] = crew_station
	c["holding_count"] = held.size()
	c["lot_count"] = owned_lots.size()
	c["total_voxels"] = total_voxels
	return c


func mount_cards() -> Array:
	var out: Array = []
	var seen_ids: Dictionary = {}
	var mnt := _mounted()
	var stb := _stables()

	var stb_st: Dictionary = stb.get_slot_state(player_slot) if stb != null else {}
	var stb_mounts: Dictionary = stb_st.get("mounts", {}) if stb_st.get("mounts") is Dictionary else {}
	var vouchers: Array = stb_st.get("vouchers", []) if stb_st.get("vouchers") is Array else []

	if mnt != null:
		var mst := mnt.get_slot_state(player_slot)
		var active_mid := int(mst.get("active_mount_id", 0))
		var is_mounted := bool(mst.get("mounted", false))
		var mounts: Dictionary = mst.get("mounts", {}) if mst.get("mounts") is Dictionary else {}
		var mids := mounts.keys()
		mids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))
		for mid_v: Variant in mids:
			var mid := int(mid_v)
			seen_ids[mid] = true
			var m: Dictionary = mounts[mid_v]
			var speed_mps := snappedf(float(m.get("speed_mps", 0.0)), 0.1)
			var can_couch := speed_mps >= MountedCombatSim.MIN_COUCH_SPEED_MPS
			var couched := bool(m.get("lance_couched", false))  # theme-lint: ok (MountedCombatSim field)
			var rearing := int(m.get("rearing_ticks", 0)) > 0
			var gait := String(m.get("gait", "halt"))
			var hp_pct := clampi(int(round(100.0 * float(m.get("hp", 100.0)) / maxf(1.0, float(m.get("max_hp", 100.0))))), 0, 100)
			var stam_pct := clampi(int(round(100.0 * float(m.get("stamina", 100.0)) / maxf(1.0, float(m.get("max_stamina", 100.0))))), 0, 100)
			var cap_kg := mnt.effective_saddlebag_cap_kg(player_slot, mid)
			var barding: Dictionary = m.get("barding", {}) if m.get("barding") is Dictionary else {}
			var barding_lbl := String(barding.get("material_label", "")) if not barding.is_empty() else t("depth.mount.unbarded")

			var lines: Array = [
				t("depth.mount.vitals_line", {
					"gait": _label_for("depth.gait", gait),
					"speed": speed_mps,
					"hp_pct": hp_pct,
					"stam_pct": stam_pct,
				}),
				t("depth.mount.tack_line", {
					"barding": barding_lbl,
					"cap_kg": cap_kg,
				}),
				t("depth.mount.charge_couched") if couched else (t("depth.mount.charge_ready") if can_couch else t("depth.mount.charge_need_speed", {"min": MountedCombatSim.MIN_COUCH_SPEED_MPS})),
			]
			var badge := status("ready", "depth.mount.stabled")
			if rearing:
				badge = status("warning", "depth.mount.rearing")
			elif couched:
				badge = status("active", "depth.mount.couched")
			elif is_mounted and active_mid == mid:
				badge = status("active", "depth.mount.ridden")

			var actions: Array[String] = ["m13_equip_mount_gear", "m13_mount_accelerate"]
			if rearing:
				actions.append("m13_calm_mount")
			elif can_couch:
				actions.append("m13_couch_lance")  # theme-lint: ok (CommandOps id)

			var c := card("depth.mount.%d" % mid, String(m.get("name", t("depth.mount.untitled"))), lines, badge, hp_pct > 0)
			c["source"] = "mounted_combat"
			c["mount_id"] = mid
			c["breed"] = String(m.get("breed", ""))
			c["active"] = is_mounted and active_mid == mid
			c["gait"] = gait
			c["speed_mps"] = speed_mps
			c["hp_pct"] = hp_pct
			c["stamina_pct"] = stam_pct
			c["can_couch_lance"] = can_couch  # theme-lint: ok (MountedCombatSim field)
			c["lance_couched"] = couched  # theme-lint: ok (MountedCombatSim field)
			c["rearing"] = rearing
			c["barding_label"] = barding_lbl
			c["carry_cap_kg"] = cap_kg
			c["saddlebags"] = String(m.get("saddlebags", "none"))
			c["spurs"] = String(m.get("spurs", "none"))
			c["stirrups"] = String(m.get("stirrups", "none"))  # theme-lint: ok (MountedCombatSim field)
			c["actions"] = actions
			out.append(c)

	if stb != null:
		var active_stb_mid := int(stb_st.get("active_mount_id", 0))
		var smids := stb_mounts.keys()
		smids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))
		for mid_v: Variant in smids:
			var mid := int(mid_v)
			if seen_ids.has(mid):
				continue
			var sm: Dictionary = stb_mounts[mid_v]
			var breed_id := String(sm.get("breed_id", "rouncey_allround"))
			var gait := String(sm.get("gait", "walk"))
			var temp := String(sm.get("temperament", "steady"))
			var bond_tier := String(sm.get("bond_tier", "steadied"))
			var sheen_pct := clampi(int(sm.get("coat_sheen_milli", 650)) / 10, 0, 100)
			var shoe_type := String(sm.get("shoe_type", "unshod"))
			var shoe_dur := int(sm.get("shoe_durability_milli", 0))
			var shoe_max := maxi(1, int(sm.get("shoe_max_durability_milli", 1000)))
			var shoe_pct := clampi(int(round(100.0 * float(shoe_dur) / float(shoe_max))), 0, 100) if shoe_type != "unshod" else 0
			var barding_tier := String(sm.get("barding_tier", "none"))
			var load_kg := snappedf(float(int(sm.get("saddlebag_load_milli_kg", 0))) / 1000.0, 0.1)
			var cap_kg := snappedf(float(int(sm.get("cargo_cap_milli_kg", 100000))) / 1000.0, 0.1)
			var wind_broken := bool(sm.get("wind_broken", false))

			var lines: Array = [
				t("depth.stables.breed_bond_line", {
					"breed": _label_for("depth.breed", breed_id),
					"bond": _label_for("depth.bond", bond_tier),
					"gait": _label_for("depth.gait", gait),
				}),
				t("depth.stables.care_line", {
					"sheen_pct": sheen_pct,
					"shoe": _label_for("depth.shoe", shoe_type),
					"shoe_pct": shoe_pct,
				}),
				t("depth.stables.barding_load_line", {
					"barding": _label_for("depth.barding", barding_tier),
					"load_kg": load_kg,
					"cap_kg": cap_kg,
				}),
			]
			if not vouchers.is_empty():
				lines.append(tp("depth.stables.vouchers_count", vouchers.size()))

			var badge := status("ready", "depth.mount.stabled")
			if wind_broken:
				badge = status("critical", "depth.stables.wind_broken")
			elif temp == "spooked":
				badge = status("warning", "depth.stables.spooked")
			elif active_stb_mid == mid:
				badge = status("active", "depth.mount.ridden")

			var c := card("depth.stable_mount.%d" % mid, String(sm.get("name", t("depth.mount.untitled"))), lines, badge, true)
			c["source"] = "stables"
			c["mount_id"] = mid
			c["breed"] = breed_id
			c["active"] = active_stb_mid == mid
			c["gait"] = gait
			c["temperament"] = temp
			c["bond_tier"] = bond_tier
			c["coat_sheen_pct"] = sheen_pct
			c["shoe_type"] = shoe_type
			c["shoe_durability_pct"] = shoe_pct
			c["barding_tier"] = barding_tier
			c["load_kg"] = load_kg
			c["carry_cap_kg"] = cap_kg
			c["wind_broken"] = wind_broken
			c["voucher_count"] = vouchers.size()
			c["actions"] = ["stables_groom", "stables_shoe", "stables_courier"]
			out.append(c)

	return out


func naval_cards() -> Array:
	var out: Array = []
	var nav := _naval()
	if nav == null:
		return out
	var slot_k := str(player_slot)
	for ship: Dictionary in _naval_slot_ships(nav):
		var sid := int(ship.get("ship_id", 0))
		var sclass := String(ship.get("ship_class", "longship"))
		var hull := float(ship.get("hull_hp", 100.0))
		var hull_max := maxf(1.0, float(ship.get("max_hull_hp", 100.0)))
		var hull_pct := clampi(int(round(100.0 * clampf(hull / hull_max, 0.0, 1.0))), 0, 100)
		var speed_kts := snappedf(float(ship.get("speed_kts", 0.0)), 0.1)
		var trim_pct := clampi(int(round(float(ship.get("sail_trim", 0.8)) * 100.0)), 0, 100)
		var pos_sail := String(ship.get("point_of_sail", "beam_reach"))
		var leaks := int(ship.get("leaks", 0))
		var flood_pct := clampi(int(round(float(ship.get("flooding_pct", 0.0)))), 0, 100)
		var fire_int := int(round(float(ship.get("deck_fire_intensity", 0.0))))
		var sunk := bool(ship.get("sunk", false))
		var grappled := int(ship.get("grappled_to", 0)) != 0
		var fire_pots := int(ship.get("fire_pots", 0))
		var patches := int(ship.get("timber_patches", 0))
		var cs: Dictionary = ship.get("crew_stations", {}) if ship.get("crew_stations") is Dictionary else {}
		var my_station := String(cs.get(slot_k, ""))

		var lines: Array = [
			t("depth.naval.sail_line", {
				"point": _label_for("depth.point_of_sail", pos_sail),
				"kts": speed_kts,
				"trim_pct": trim_pct,
				"wind_kts": snappedf(nav.wind_speed_kts, 0.1),
			}),
			t("depth.naval.hull_line", {
				"hull_pct": hull_pct,
				"leaks": leaks,
				"flood_pct": flood_pct,
			}),
			t("depth.naval.crew_stores_line", {
				"station": _label_for("depth.station", my_station) if my_station != "" else t("depth.station.unassigned"),
				"crew": cs.size(),
				"pots": fire_pots,
				"patches": patches,
			}),
		]
		if fire_int > 0:
			lines.append(t("depth.naval.fire_alert_line", {"intensity": fire_int}))

		var badge := status("ready", "depth.naval.afloat")
		if sunk:
			badge = status("critical", "depth.naval.sunk")
		elif fire_int > 0 or flood_pct >= 50:
			badge = status("critical", "depth.naval.imperiled")
		elif leaks > 0 or pos_sail == "in_irons":
			badge = status("warning", "depth.naval.in_irons" if pos_sail == "in_irons" else "depth.naval.taking_water")
		elif grappled:
			badge = status("active", "depth.naval.grappled")
		elif speed_kts > 0.2:
			badge = status("active", "depth.naval.underway")

		var actions: Array[String] = []
		if not sunk:
			actions = ["m13_ship_station", "m13_ship_helm", "m13_ship_tack", "m13_ship_ram", "m13_ship_bail"]  # theme-lint: ok (CommandOps id)

		var c := card("depth.ship.%d" % sid, String(ship.get("name", _label_for("depth.ship_class", sclass))), lines, badge, not sunk)
		c["ship_id"] = sid
		c["ship_class"] = sclass
		c["hull_pct"] = hull_pct
		c["speed_kts"] = speed_kts
		c["sail_trim_pct"] = trim_pct
		c["point_of_sail"] = pos_sail
		c["wind_from_deg"] = nav.wind_from_deg
		c["wind_speed_kts"] = nav.wind_speed_kts
		c["leaks"] = leaks
		c["flooding_pct"] = flood_pct
		c["deck_fire_intensity"] = fire_int
		c["sunk"] = sunk
		c["grappled"] = grappled
		c["crew_station"] = my_station
		c["crew_count"] = cs.size()
		c["fire_pots"] = fire_pots
		c["timber_patches"] = patches
		c["actions"] = actions
		out.append(c)
	return out


func lordship_cards() -> Array:
	var out: Array = []
	var civ := _civic()
	if civ == null:
		return out
	var cst := civ.get_slot_state(player_slot)
	var held: Array = (cst.get("held_settlements", []) as Array).duplicate() if cst.get("held_settlements") is Array else []
	held.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))

	for sid_v: Variant in held:
		var sid := int(sid_v)
		var h := civ.get_holding(sid)
		if h.is_empty():
			continue
		var treasury := int(round(float(h.get("treasury", 0.0))))
		var tax_pct := int(round(float(h.get("tax_rate", 0.12)) * 100.0))
		var toll_pct := int(round(float(h.get("market_toll", 0.04)) * 100.0))
		var garrison := int(h.get("garrison_troops", 0))
		var security_pct := clampi(int(round(float(h.get("security", 0.5)) * 100.0)), 0, 100)
		var pros_pct := clampi(int(round(float(h.get("prosperity", 0.5)) * 100.0)), 0, 100)
		var unrest_pct := clampi(int(round(float(h.get("unrest", 0.1)) * 100.0)), 0, 100)
		var charters: Array = h.get("charters", []) if h.get("charters") is Array else []  # theme-lint: ok (LordElectionModding field)
		var edicts: Array = h.get("edicts", []) if h.get("edicts") is Array else []

		var lines: Array = [
			t("depth.lord.fiscal_line", {
				"treasury": treasury,
				"tax_pct": tax_pct,
				"toll_pct": toll_pct,
			}),
			t("depth.lord.order_line", {
				"troops": garrison,
				"sec_pct": security_pct,
				"unrest_pct": unrest_pct,
			}),
			t("depth.lord.decrees_line", {
				"grants": charters.size(),
				"edicts": edicts.size(),
				"pros_pct": pros_pct,
			}),
		]
		var badge := status("active", "depth.lord.stable")
		if unrest_pct >= 65:
			badge = status("critical", "depth.lord.restless")
		elif unrest_pct >= 40 or security_pct < 35:
			badge = status("warning", "depth.lord.strained")

		var c := card("depth.holding.%d" % sid, String(h.get("name", t("depth.lord.untitled"))), lines, badge, true)
		c["card_kind"] = "holding"
		c["settlement_id"] = sid
		c["title_name"] = String(h.get("title", ""))
		c["treasury"] = treasury
		c["tax_rate_pct"] = tax_pct
		c["market_toll_pct"] = toll_pct
		c["garrison_troops"] = garrison
		c["security_pct"] = security_pct
		c["prosperity_pct"] = pros_pct
		c["unrest_pct"] = unrest_pct
		c["charters"] = charters.duplicate()  # theme-lint: ok (LordElectionModding field)
		c["edicts"] = edicts.duplicate()
		c["actions"] = ["m13_lord_tax", "m13_lord_garrison", "m13_lord_charter", "m13_lord_edict"]  # theme-lint: ok (CommandOps id)
		out.append(c)

	# Free voxel build lots & VOXD budget
	var owned_lots: Array = (cst.get("owned_lots", []) as Array).duplicate() if cst.get("owned_lots") is Array else []
	owned_lots.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
	var voxd_all := civ.export_voxd_deltas()
	var mats: Dictionary = cst.get("build_materials", {}) if cst.get("build_materials") is Dictionary else {}
	var stock_total := 0
	for mv: Variant in mats.values():
		stock_total += int(mv)

	for lid_v: Variant in owned_lots:
		var lid := String(lid_v)
		var ldelta: Dictionary = voxd_all.get(lid, {}) if voxd_all.get(lid) is Dictionary else {}
		var sz_arr: Array = ldelta.get("size", [16, 16, 16]) if ldelta.get("size") is Array else [16, 16, 16]
		var sx := int(sz_arr[0]) if sz_arr.size() >= 3 else 16
		var sy := int(sz_arr[1]) if sz_arr.size() >= 3 else 16
		var sz := int(sz_arr[2]) if sz_arr.size() >= 3 else 16
		var budget := maxi(1, sx * sy * sz)
		var cells: Dictionary = ldelta.get("cells", {}) if ldelta.get("cells") is Dictionary else {}
		var placed := cells.size()
		var audit := civ.audit_lot_floaters(lid)
		var floaters := int(audit.get("floating_count", 0))

		var lines: Array = [
			t("depth.lot.budget_line", {"placed": placed, "budget": budget}),
			t("depth.lot.dims_line", {"x": sx, "y": sy, "z": sz, "stock": stock_total}),
		]
		var badge := status("warning", "depth.lot.unstable") if floaters > 0 else (status("active", "depth.lot.built") if placed > 0 else status("ready", "depth.lot.open"))
		var lc := card("depth.lot.%s" % lid, t("depth.lot.title", {"lot": lid}), lines, badge, true)
		lc["card_kind"] = "voxel_lot"
		lc["lot_id"] = lid
		lc["size"] = [sx, sy, sz]
		lc["voxels_placed"] = placed
		lc["voxel_budget"] = budget
		lc["floating_count"] = floaters
		lc["material_stock_total"] = stock_total
		lc["actions"] = ["m13_voxel_place", "m13_voxel_remove"]
		out.append(lc)

	return out


# ------------------------------------------------------------------ actions (CommandBus)

func m13_equip_mount_gear(mount_id: int, gear_slot: String, tier_or_spec: Variant) -> Dictionary:
	var args: Dictionary = {
		"mount_id": mount_id,
		"gear_slot": gear_slot,
	}
	if tier_or_spec is Dictionary:
		args["spec"] = (tier_or_spec as Dictionary).duplicate(true)
	else:
		args["tier"] = String(tier_or_spec)
	return submit("m13_equip_mount_gear", args)


func m13_mount_accelerate(gait: String, dt_s: float = 1.0) -> Dictionary:
	return submit("m13_mount_accelerate", {"gait": gait, "dt_s": dt_s})


func m13_couch_lance(weapon_id: String = "wpn.pole.lance") -> Dictionary:  # theme-lint: ok (MountedCombatSim default weapon id)
	return submit("m13_couch_lance", {"weapon_id": weapon_id})  # theme-lint: ok (CommandOps id)


func m13_calm_mount() -> Dictionary:
	return submit("m13_calm_mount", {})


func m13_ship_launch(ship_class: String = "longship", ship_name: String = "", extra: Dictionary = {}) -> Dictionary:
	var args := extra.duplicate(true)
	args["ship_class"] = ship_class
	if ship_name != "":
		args["name"] = ship_name
	return submit("m13_ship_launch", args)


func m13_ship_station(ship_id: int, station: String) -> Dictionary:
	return submit("m13_ship_station", {"ship_id": ship_id, "station": station})


func m13_ship_helm(ship_id: int, rudder_deg: float = 0.0, sail_trim: float = 0.8, oars: bool = false) -> Dictionary:
	return submit("m13_ship_helm", {  # theme-lint: ok (CommandOps id)
		"ship_id": ship_id,
		"rudder_deg": rudder_deg,
		"sail_trim": sail_trim,
		"oars": oars,
	})


func m13_ship_tack(ship_id: int, side: String = "starboard") -> Dictionary:
	return submit("m13_ship_tack", {"ship_id": ship_id, "side": side})


func m13_ship_ram(ship_id: int, target_ship_id: int) -> Dictionary:
	return submit("m13_ship_ram", {"ship_id": ship_id, "target_ship_id": target_ship_id})


func m13_ship_bail(ship_id: int, dt_s: float = 1.0, plug_leak: bool = true) -> Dictionary:
	return submit("m13_ship_bail", {"ship_id": ship_id, "dt_s": dt_s, "plug_leak": plug_leak})


func m13_lord_tax(settlement_id: int, tax_rate: float, market_toll: float = 0.04, hearth_levy: bool = false) -> Dictionary:
	return submit("m13_lord_tax", {
		"settlement_id": settlement_id,
		"tax_rate": tax_rate,
		"market_toll": market_toll,
		"hearth_levy": hearth_levy,
	})


func m13_lord_garrison(settlement_id: int, delta_troops: int) -> Dictionary:
	return submit("m13_lord_garrison", {"settlement_id": settlement_id, "delta_troops": delta_troops})


func m13_lord_charter(settlement_id: int, charter_id: String) -> Dictionary:
	return submit("m13_lord_charter", {"settlement_id": settlement_id, "charter_id": charter_id})  # theme-lint: ok (CommandOps id)


func m13_lord_edict(settlement_id: int, edict_id: String, repeal: bool = false) -> Dictionary:
	return submit("m13_lord_edict", {
		"settlement_id": settlement_id,
		"edict_id": edict_id,
		"repeal": repeal,
	})


func stables_groom(mount_id: int = 0) -> Dictionary:
	return submit("stables_groom", {"mount_id": mount_id})


func stables_shoe(mount_id: int = 0, shoe_type: String = "iron_shoes") -> Dictionary:  # theme-lint: ok (HorsemanshipStablesSim shoe id)
	return submit("stables_shoe", {"mount_id": mount_id, "shoe_type": shoe_type})


func stables_courier(station_name: String = "Relay Post", relay_breed: String = "courser_swift", extra: Dictionary = {}) -> Dictionary:
	var args := extra.duplicate(true)
	var clean_station := station_name.strip_edges()
	args["station_name"] = clean_station if clean_station != "" else "Relay Post"
	args["relay_breed"] = relay_breed
	return submit("stables_courier", args)


func snapshot() -> Dictionary:
	var nav := _naval()
	var civ := _civic()
	var cst: Dictionary = civ.get_slot_state(player_slot) if civ != null else {}
	return {
		"format": FORMAT,
		"slot": player_slot,
		"funds": coin(),
		"summary": summary_card(),
		"mounts": mount_cards(),
		"naval": naval_cards(),
		"lordship": lordship_cards(),
		"wind": {
			"from_deg": nav.wind_from_deg if nav != null else 0.0,
			"speed_kts": nav.wind_speed_kts if nav != null else 0.0,
		},
		"build_materials": (cst.get("build_materials", {}) as Dictionary).duplicate(true) if cst.get("build_materials") is Dictionary else {},
	}

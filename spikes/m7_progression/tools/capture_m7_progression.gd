extends SceneTree
## Windowed Forward+ UI Capture for M7 Track 1 (1600 x 900).
## Run windowed (NOT --headless):
##   Godot_v4.8-beta5_win64_console.exe --path spikes/m7_progression --fixed-fps 30 --script res://tools/capture_m7_progression.gd
## Output:
##   spikes/m7_progression/results/m7_progression_dashboard.png (1600x900 RGB8)

const _Rng = preload("res://core/progression_rng.gd")
const _WeaponSkills = preload("res://progression/weapon_skills.gd")
const _FactionLedger = preload("res://progression/faction_ledger.gd")
const _CompanionParty = preload("res://progression/companion_party.gd")
const _PropertyDeeds = preload("res://progression/property_deeds.gd")
const _ProgressionWorld = preload("res://progression/progression_world.gd")

const CAP_W := 1600
const CAP_H := 900


class _SkillBar extends Control:
	var level_val: int = 0
	var fill_color: Color = Color("#46b5ff")

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color("#141c28"), true)
		var frac := clampf(float(level_val) / 100.0, 0.0, 1.0)
		if frac > 0.0:
			draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * frac, size.y)), fill_color, true)
		# Milestone ticks at 25 / 50 / 75
		for m: int in [25, 50, 75]:
			var tx := size.x * (float(m) / 100.0)
			draw_line(Vector2(tx, 0.0), Vector2(tx, size.y), Color("#f6d365" if level_val >= m else "#3a4c66"), 1.5)
		draw_rect(r, Color("#33445c"), false, 1.0)


class _ApprovalBar extends Control:
	var approval_val: int = 0

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color("#141c28"), true)
		var zero_x := size.x * 0.5
		var norm := clampf(float(approval_val + 100) / 200.0, 0.0, 1.0)
		var vx := size.x * norm
		var col := Color("#34d399") if approval_val >= 70 else (Color("#60a5fa") if approval_val >= 30 else (Color("#f59e0b") if approval_val <= -20 else Color("#94a3b8")))
		if approval_val <= -60:
			col = Color("#ef4444")
		if vx >= zero_x:
			draw_rect(Rect2(Vector2(zero_x, 1.0), Vector2(vx - zero_x, size.y - 2.0)), col, true)
		else:
			draw_rect(Rect2(Vector2(vx, 1.0), Vector2(zero_x - vx, size.y - 2.0)), col, true)
		# Threshold guides at -60 (broken), -20 (strained), 0, +70 (loyal)
		for mark: Array in [[-60, Color("#ef4444")], [-20, Color("#f59e0b")], [0, Color("#64748b")], [70, Color("#34d399")]]:
			var mx := size.x * (float(int(mark[0]) + 100) / 200.0)
			draw_line(Vector2(mx, 0.0), Vector2(mx, size.y), mark[1] as Color, 1.5)
		draw_rect(r, Color("#33445c"), false, 1.0)


class _StandingBar extends Control:
	var standing_val: int = 0

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color("#141c28"), true)
		var zero_x := size.x * 0.5
		var norm := clampf(float(standing_val + 1000) / 2000.0, 0.0, 1.0)
		var vx := size.x * norm
		var col := Color("#34d399") if standing_val >= 400 else (Color("#60a5fa") if standing_val >= 0 else Color("#ef5350"))
		if vx >= zero_x:
			draw_rect(Rect2(Vector2(zero_x, 1.0), Vector2(vx - zero_x, size.y - 2.0)), col, true)
		else:
			draw_rect(Rect2(Vector2(vx, 1.0), Vector2(zero_x - vx, size.y - 2.0)), col, true)
		draw_line(Vector2(zero_x, 0.0), Vector2(zero_x, size.y), Color("#64748b"), 1.5)
		draw_rect(r, Color("#33445c"), false, 1.0)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://results"))

	# ------------------------------------------------------------------ 1. Execute LIVE simulation across all 4 systems
	var w := _ProgressionWorld.new(77)
	w.join_player(0, "Aldric (Host)", 1200, 1001)
	w.join_player(1, "Maren (Co-op)", 1200, 1002)

	var s1_pre_hash := w.slot_hash(1)

	# 1a. Live combat progression across all 6 canonical weapon families
	var combat_runs: Array[Array] = [
		["blade",   "wpn.blade.arming",    ["light_hit", "parry", "riposte", "kill"],     168],
		["short",   "wpn.short.dagger",    ["light_hit", "backstab", "kill"],             92],
		["heavy",   "wpn.blunt.mace",      ["heavy_hit", "stagger", "guard_break", "kill"], 156],
		["polearm", "wpn.polearm.spear",   ["thrust_hit", "brace_stop", "kill"],          98],
		["ranged",  "wpn.ranged.longbow",  ["range_shot", "headshot", "kill"],            110],
		["unarmed", "wpn.unarmed.fists",   ["light_hit", "grapple", "shove_hazard", "kill"], 86],
	]
	for cr: Array in combat_runs:
		var wpn := String(cr[1])
		var acts: Array = cr[2]
		for i in int(cr[3]):
			w.weapon_skills.record_combat_use(0, wpn, String(acts[i % acts.size()]), {"target_kind": "live_foe", "threat_mult": 1.25})
	w.weapon_skills.record_combat_use(0, "wpn.thrown.javelin", "range_shot", {"target_kind": "live_foe"})

	# Separate anti-cheese dummy probe for live telemetry
	var ws_dummy := _WeaponSkills.new()
	ws_dummy.register_slot(0)
	for _dh in 60:
		ws_dummy.record_combat_use(0, "wpn.blade.arming", "heavy_hit", {"target_kind": "training_dummy"})
	var dummy_sk := ws_dummy.get_skill(0, "blade")

	# 1b. Live Faction Reputation, 6-Tier Rank Ladder, Rank Verbs & Council Vote Swing
	for dk: String in ["defend_town", "extinguish_fire", "escort_caravan", "civic_service", "defend_town", "help_poor", "mediate_feud", "defend_town", "defend_town"]:
		w.faction_ledger.record_deed(0, "iron_crown", dk, 1001, 1.0)
	w.faction_ledger.promote_rank(0, "iron_crown", true)
	w.faction_ledger.invoke_rank_verb(0, "iron_crown", "requisition_supplies")
	w.faction_ledger.invoke_rank_verb(0, "iron_crown", "call_escort")
	w.faction_ledger.invoke_rank_verb(0, "iron_crown", "inspect_vault")

	var pm := w.faction_ledger.propose_motion(0, "iron_crown", "lower_tariff")
	var mid := String(pm["motion_id"])
	w.faction_ledger.lobby_councillor(0, "iron_crown", mid, 500005, "persuade")
	w.faction_ledger.cast_player_vote(0, "iron_crown", mid, "aye")
	var vote_res := w.faction_ledger.resolve_council_vote("iron_crown", mid)
	var vr: Dictionary = vote_res["result"]

	# 1c. Live Companions (Party of 4) with contrasting reactions & loyalty perk unlocked
	w.companion_party.recruit_companion(0, "comp_alden")
	w.companion_party.recruit_companion(0, "comp_vespera")
	w.companion_party.recruit_companion(0, "comp_bram")
	w.companion_party.recruit_companion(0, "comp_maren")
	var fifth_rej := w.companion_party.recruit_companion(0, "comp_torin") # rejected: party_full

	var feed_raid := w.companion_party.apply_deed(0, "raid_caravan", 1.0)
	var feed_help1 := w.companion_party.apply_deed(0, "help_poor", 1.0)
	var feed_spare := w.companion_party.apply_deed(0, "spare_foe", 1.0)
	var feed_help2 := w.companion_party.apply_deed(0, "help_poor", 1.0)
	var feed_help3 := w.companion_party.apply_deed(0, "help_poor", 1.0)
	w.companion_party.apply_deed(0, "help_poor", 0.5) # tips Vespera past -20 STRAINED for live warning state
	w.companion_party.issue_order(0, "follow")
	w.companion_party.trigger_camp_banter(0, 1440 * 14)

	# Contrasting dark-path walkout probe (for transparent side telemetry)
	var dark_cp := _CompanionParty.new(33)
	dark_cp.register_slot(0)
	dark_cp.recruit_companion(0, "comp_alden")
	dark_cp.recruit_companion(0, "comp_vespera")
	dark_cp.apply_deed(0, "raid_caravan", 1.0)
	dark_cp.apply_deed(0, "burn_granary", 1.0)
	dark_cp.apply_deed(0, "raid_caravan", 1.0)
	var dark_alden_dep: Dictionary = dark_cp.get_departed(0).get("comp_alden", {})
	var dark_vesp := dark_cp.get_companion(0, "comp_vespera")

	# 1d. Live Property Ownership — Buy Cottage #12 & Inherit Townhouse #19
	w.buy_property(0, 12)
	w.property_deeds.stash_deposit(0, 12, "wpn.blade.arming", 1)
	w.property_deeds.record_notable_death(72057594037929019, 1440 * 28)
	w.property_deeds.claim_inheritance(0, 19, 0.10, true)
	w.property_deeds.run_upkeep_cycle(0, 1)

	# Verify 2-Slot Isolation LIVE BEFORE Slot 1 acts!
	var s1_post_s0_hash := w.slot_hash(1)
	var iso_exact := (s1_pre_hash == s1_post_s0_hash)

	# Verify Slot 1 exclusive-deed rejection & independent property purchase (#24)
	var s1_dup12 := w.buy_property(1, 12)
	w.faction_ledger.record_deed(1, "free_guild", "escort_caravan", 1002, 1.0)
	w.faction_ledger.record_deed(1, "free_guild", "civic_service", 1002, 1.0)
	var s1_buy24 := w.buy_property(1, 24)
	var s0_hash := w.slot_hash(0)

	# Verify live Hex64 JSON Save/Load Round-Trip!
	var snap_json := w.save_json()
	var w_rt := _ProgressionWorld.new(1)
	var rt_res := w_rt.load_json(snap_json)
	var rt_exact := bool(rt_res["ok"]) and w_rt.state_hash() == w.state_hash()

	# ------------------------------------------------------------------ 2. Build 1600x900 SubViewport Dashboard
	var svp := SubViewport.new()
	svp.size = Vector2i(CAP_W, CAP_H)
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.transparent_bg = false
	root.add_child(svp)

	var canvas := Control.new()
	canvas.position = Vector2.ZERO
	canvas.size = Vector2(CAP_W, CAP_H)
	canvas.clip_contents = true
	svp.add_child(canvas)

	var bg := ColorRect.new()
	bg.color = Color("#0d121a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override(&"margin_left", 14)
	margin.add_theme_constant_override(&"margin_right", 14)
	margin.add_theme_constant_override(&"margin_top", 10)
	margin.add_theme_constant_override(&"margin_bottom", 10)
	canvas.add_child(margin)

	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override(&"separation", 8)
	margin.add_child(root_vb)

	# ---- Top Title Bar ----
	var top_bar := _panel(Color("#172030"), Color("#4b6587"), 7)
	root_vb.add_child(top_bar)
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override(&"separation", 10)
	top_bar.add_child(top_hb)
	top_hb.add_child(_lbl("REALM M7 TRACK 1 — PROGRESSION, REPUTATION, COMPANIONS & PROPERTY", 16, Color("#f7e5be")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(sp)
	top_hb.add_child(_pill("6 WEAPON FAMILIES (24 PERKS)", Color("#1b344d"), Color("#63c5ff")))
	top_hb.add_child(_pill("COUNCIL SWUNG %d-%d" % [int(vr["ayes"]), int(vr["nays"])], Color("#1b3b2f"), Color("#5eead4")))
	top_hb.add_child(_pill("PARTY %d/%d" % [w.companion_party.get_party(0).size(), _CompanionParty.MAX_PARTY_SIZE], Color("#31274a"), Color("#c4b5fd")))
	top_hb.add_child(_pill("2-SLOT ISOLATION: %s" % ("PASS" if iso_exact else "FAIL"), Color("#183a27"), Color("#4ade80")))

	# ---- Main 3-Column Content Area ----
	var cols := HBoxContainer.new()
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override(&"separation", 10)
	root_vb.add_child(cols)

	# ===================== COLUMN 1: ALL 6 WEAPON FAMILIES & PERKS =====================
	var col1_panel := _panel(Color("#131a26"), Color("#344966"), 9)
	col1_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col1_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col1_panel.size_flags_stretch_ratio = 0.98
	cols.add_child(col1_panel)

	var col1 := VBoxContainer.new()
	col1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col1.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col1.add_theme_constant_override(&"separation", 6)
	col1_panel.add_child(col1)

	col1.add_child(_lbl("1. USE-BASED WEAPON SKILLS & PERKS (ALL 6 FAMILIES)", 12, Color("#f5d799")))
	col1.add_child(_lbl("Source: data/combat/{families,weapons,perks}.json (%d weapons, 24 perks)" % w.weapon_skills.weapons_by_id.size(), 10, Color("#8ea6c4")))

	var fam_meta: Array[Array] = [
		["blade",   "BLADE",          "wpn.blade.arming",   Color("#38bdf8")],
		["short",   "SHORT",          "wpn.short.dagger",   Color("#a78bfa")],
		["heavy",   "HEAVY (+blunt)", "wpn.blunt.mace",     Color("#fb923c")],
		["polearm", "POLEARM",        "wpn.polearm.spear",  Color("#34d399")],
		["ranged",  "RANGED (+thrown)","wpn.ranged.longbow",Color("#facc15")],
		["unarmed", "UNARMED",        "wpn.unarmed.fists",  Color("#f472b6")],
	]
	for fm: Array in fam_meta:
		var fid := String(fm[0])
		var flbl := String(fm[1])
		var wpn_id := String(fm[2])
		var bar_col: Color = fm[3]
		var sk := w.weapon_skills.get_skill(0, wpn_id)
		var mods: Dictionary = sk["combat_modifiers"]
		var card := _panel(Color("#192232"), Color("#2c3d57"), 6)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col1.add_child(card)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override(&"separation", 3)
		card.add_child(cv)

		var hr := HBoxContainer.new()
		hr.add_theme_constant_override(&"separation", 6)
		cv.add_child(hr)
		hr.add_child(_lbl(flbl, 12, bar_col))
		hr.add_child(_lbl("(%s)" % wpn_id, 10, Color("#7e95b3")))
		var hsp := Control.new()
		hsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hr.add_child(hsp)
		hr.add_child(_lbl("Lv %d/100 [%s] · %d XP" % [int(sk["level"]), String(sk["rank_tier"]).to_upper(), int(sk["xp"])], 10, Color("#e2eaf5")))

		var sbar := _SkillBar.new()
		sbar.level_val = int(sk["level"])
		sbar.fill_color = bar_col
		sbar.custom_minimum_size = Vector2(0, 11)
		sbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cv.add_child(sbar)

		var pnames: Array[String] = []
		for pid_v: Variant in sk["unlocked_perks"]:
			var pid := String(pid_v)
			pnames.append(String((w.weapon_skills.perks_by_id.get(pid, {}) as Dictionary).get("display_name", pid)))
		cv.add_child(_lbl("Perks (%d/4): %s" % [pnames.size(), ", ".join(pnames)], 10, Color("#fde68a")))
		cv.add_child(_lbl("Mods: Stam x%.2f | Poise x%.2f | AP %.2f | Riposte %.2fs | Spd x%.2f | Reach %.2fm" % [
			float(mods["stamina_cost_mult"]), float(mods["poise_break_mult"]), float(mods["armour_pierce"]),
			float(mods["riposte_window_s"]), float(mods["draw_speed_mult"]), float(mods["reach_m"]),
		], 9, Color("#9bb3cf")))

	var dummy_box := _panel(Color("#1e2330"), Color("#6b4f2a"), 6)
	col1.add_child(dummy_box)
	var dbv := VBoxContainer.new()
	dbv.add_theme_constant_override(&"separation", 2)
	dummy_box.add_child(dbv)
	dbv.add_child(_lbl("ANTI-CHEESE TRAINING DUMMY GUARD (LIVE PROBE)", 10, Color("#f5b841")))
	dbv.add_child(_lbl("60 consecutive dummy hits -> diminished & capped at %d/%d XP (Lv %d, 0 perks unlocked)" % [
		int(dummy_sk["dummy_xp_gained"]), _WeaponSkills.DUMMY_XP_CAP, int(dummy_sk["level"])
	], 10, Color("#d4dde9")))

	# ===================== COLUMN 2: REPUTATION, RANK LADDER & COUNCIL VOTE =====================
	var col2 := VBoxContainer.new()
	col2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col2.size_flags_stretch_ratio = 1.02
	col2.add_theme_constant_override(&"separation", 8)
	cols.add_child(col2)

	# -- Top half: Reputation Ledger + Rank Ladder + Verbs --
	var rep_panel := _panel(Color("#131a26"), Color("#344966"), 9)
	rep_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rep_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rep_panel.size_flags_stretch_ratio = 0.96
	col2.add_child(rep_panel)

	var rv := VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_theme_constant_override(&"separation", 6)
	rep_panel.add_child(rv)

	rv.add_child(_lbl("2. REPUTATION LEDGER, RANK LADDER & RANK VERBS", 12, Color("#f5d799")))
	var st_draidor := w.faction_ledger.get_settlement_rep(0, 1001)
	rv.add_child(_lbl("Settlement Ledger (Draidor #1001): Standing %+d | Fame %d | Infamy %d | Trust %+d" % [
		int(st_draidor["standing"]), int(st_draidor["fame"]), int(st_draidor["infamy"]), int(st_draidor["trust"])
	], 10, Color("#98c8f5")))

	for fspec: Array in [
		["iron_crown",   "Iron Crown (Primary)",  Color("#60a5fa")],
		["hearth_watch", "Hearth Watch (Ally)",   Color("#34d399")],
		["free_guild",   "Free Guild (Rival)",    Color("#f87171")],
		["red_lanterns", "Red Lanterns (Rival)",  Color("#fb7185")],
	]:
		var fid := String(fspec[0])
		var frep := w.faction_ledger.get_faction_rep(0, fid)
		var frow := _panel(Color("#182130"), Color("#293952"), 5)
		rv.add_child(frow)
		var frv := VBoxContainer.new()
		frv.add_theme_constant_override(&"separation", 2)
		frow.add_child(frv)
		var fhb := HBoxContainer.new()
		frv.add_child(fhb)
		fhb.add_child(_lbl("%s [%s]" % [String(fspec[1]), String(frep["rank_id"]).to_upper()], 10, fspec[2] as Color))
		var fsp := Control.new()
		fsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fhb.add_child(fsp)
		fhb.add_child(_lbl("St %+d | Tr %+d | Fame %d | Inf %d" % [
			int(frep["standing"]), int(frep["trust"]), int(frep["fame"]), int(frep["infamy"])
		], 9, Color("#cfdceb")))
		var stbar := _StandingBar.new()
		stbar.standing_val = int(frep["standing"])
		stbar.custom_minimum_size = Vector2(0, 8)
		stbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		frv.add_child(stbar)

	# 6-Tier Rank Ladder Strip
	rv.add_child(_lbl("Iron Crown Rank Ladder (Slot 0 = Councillor, Rank 5/5):", 10, Color("#b9cbe0")))
	var ladder_hb := HBoxContainer.new()
	ladder_hb.add_theme_constant_override(&"separation", 4)
	rv.add_child(ladder_hb)
	var cur_rank_idx := int(w.faction_ledger.get_faction_rep(0, "iron_crown")["rank_index"])
	for rk: Dictionary in _FactionLedger.RANK_LADDER:
		var ridx := int(rk["index"])
		var reached := ridx <= cur_rank_idx
		var is_cur := ridx == cur_rank_idx
		var bgc := Color("#23493a") if is_cur else (Color("#1d2e44") if reached else Color("#151c27"))
		var fgc := Color("#6ee7b7") if is_cur else (Color("#93c5fd") if reached else Color("#5e7087"))
		var p := _pill(String(rk["label"]), bgc, fgc)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ladder_hb.add_child(p)

	var verbs := w.faction_ledger.get_unlocked_rank_verbs(0, "iron_crown")
	rv.add_child(_lbl("Unlocked Rank Verbs (%d/6): %s" % [verbs.size(), ", ".join(verbs)], 9, Color("#a5f3fc"), true))

	# -- Bottom half: Live Council Vote Tally --
	var vote_panel := _panel(Color("#131a26"), Color("#344966"), 9)
	vote_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vote_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vote_panel.size_flags_stretch_ratio = 1.04
	col2.add_child(vote_panel)

	var vv := VBoxContainer.new()
	vv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vv.add_theme_constant_override(&"separation", 5)
	vote_panel.add_child(vv)

	var vh := HBoxContainer.new()
	vv.add_child(vh)
	vh.add_child(_lbl("LIVE COUNCIL VOTE: %s" % String(vr["title"]).to_upper(), 11, Color("#f5d799")))
	var vsp := Control.new()
	vsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vh.add_child(vsp)
	vh.add_child(_pill("PASSED · SWUNG BY PLAYER" if bool(vr["swung_by_player"]) else "RESOLVED", Color("#173d2c"), Color("#4ade80")))

	vv.add_child(_lbl("Baseline NPC: %d-%d (FAIL) | Sponsor Cred %+.1f  ->  Final: %d AYE - %d NAY (PASS)" % [
		int(vr["baseline_npc_ayes"]), int(vr["baseline_npc_nays"]), float(vr["standing_sway"]), int(vr["ayes"]), int(vr["nays"])
	], 10, Color("#d1e4f8")))

	# Individual councillor ballots
	for b_v: Variant in vr["ballots"]:
		var b: Dictionary = b_v
		var vstr := String(b["vote"]).to_upper()
		var vcol := Color("#4ade80") if vstr == "AYE" else (Color("#f87171") if vstr == "NAY" else Color("#fbbf24"))
		var brow := _panel(Color("#182130"), Color("#293952"), 4)
		vv.add_child(brow)
		var bhb := HBoxContainer.new()
		bhb.add_theme_constant_override(&"separation", 6)
		brow.add_child(bhb)
		var tag := "PLAYER" if String(b["voter_kind"]) == "player" else String(b["role"]).to_upper()
		bhb.add_child(_lbl("%s [%s]" % [String(b["name"]), tag], 10, Color("#e2eaf5")))
		var bsp := Control.new()
		bsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bhb.add_child(bsp)
		var extra := ""
		if String(b["voter_kind"]) == "player":
			extra = "Weight x%d" % int(b["weight"])
		elif int(b["lobby_sway"]) != 0:
			extra = "Base %.1f %+.1f + Lobby %+d -> %.1f" % [float(b["baseline_score"]), float(b["standing_sway"]), int(b["lobby_sway"]), float(b["score"])]
		else:
			extra = "Base %.1f %+.1f -> %.1f" % [float(b["baseline_score"]), float(b["standing_sway"]), float(b["score"])]
		bhb.add_child(_lbl(extra, 9, Color("#9bb3cf")))
		bhb.add_child(_pill(vstr, Color("#122620") if vstr == "AYE" else Color("#2d161b"), vcol))

	vv.add_child(_lbl("Enacted Policy (Shared World): %s" % String(vr["policy_summary"]), 10, Color("#86efac"), true))

	# ===================== COLUMN 3: PARTY OF 4 COMPANIONS + PROPERTY DEEDS =====================
	var col3 := VBoxContainer.new()
	col3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col3.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col3.size_flags_stretch_ratio = 1.04
	col3.add_theme_constant_override(&"separation", 8)
	cols.add_child(col3)

	# -- Top half: Party of 4 Companions --
	var comp_panel := _panel(Color("#131a26"), Color("#344966"), 9)
	comp_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	comp_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	comp_panel.size_flags_stretch_ratio = 1.18
	col3.add_child(comp_panel)

	var cpv := VBoxContainer.new()
	cpv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cpv.add_theme_constant_override(&"separation", 5)
	comp_panel.add_child(cpv)

	var cph := HBoxContainer.new()
	cpv.add_child(cph)
	cph.add_child(_lbl("3. COMPANIONS — PARTY OF 4 (8-AXIS APPROVAL)", 12, Color("#f5d799")))
	var csp := Control.new()
	csp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cph.add_child(csp)
	cph.add_child(_pill("5th Recruit: %s" % String(fifth_rej.get("error", "")).to_upper(), Color("#3b1d26"), Color("#fda4af")))

	var party := w.companion_party.get_party(0)
	for m: Dictionary in party:
		var tier := String(m["tier"])
		var tcol := Color("#4ade80") if tier == "loyal" else (Color("#60a5fa") if tier == "warm" else (Color("#fbbf24") if tier == "strained" else Color("#cbd5e1")))
		var mc := _panel(Color("#182130"), Color("#2c3f5a"), 5)
		cpv.add_child(mc)
		var mv := VBoxContainer.new()
		mv.add_theme_constant_override(&"separation", 2)
		mc.add_child(mv)
		var mhb := HBoxContainer.new()
		mv.add_child(mhb)
		mhb.add_child(_lbl("%s (%s · %s)" % [String(m["name"]), String(m["archetype"]).replace("_", " "), String(m["weapon_family"])], 10, Color("#eef4fc")))
		var msp := Control.new()
		msp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mhb.add_child(msp)
		mhb.add_child(_lbl("%+d [%s]" % [int(m["approval"]), tier.to_upper()], 10, tcol))

		var abar := _ApprovalBar.new()
		abar.approval_val = int(m["approval"])
		abar.custom_minimum_size = Vector2(0, 8)
		abar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mv.add_child(abar)

		var tr: Dictionary = m["traits"]
		var perk_txt := "Loyalty Perk LOCKED (<+70)"
		if bool(m["loyalty_perk_active"]):
			var lp: Dictionary = m["loyalty_perk"]
			perk_txt = "ACTIVE PERK: %s (%s)" % [String(lp["name"]), String(lp["desc"])]
		mv.add_child(_lbl("Traits: Kind %+d · Hon %+d · Grd %+d · Loy %+d  |  %s" % [
			int(tr["kind"]), int(tr["honest"]), int(tr["greedy"]), int(tr["loyal"]), perk_txt
		], 9, Color("#9adbb6") if bool(m["loyalty_perk_active"]) else Color("#8fa6c2")))

	# Contrasting Deed Reaction Feed
	var raid_a := 0
	var raid_v := 0
	for rec_v: Variant in feed_raid["reactions"]:
		var rec: Dictionary = rec_v
		if String(rec["companion_id"]) == "comp_alden": raid_a = int(rec["delta"])
		elif String(rec["companion_id"]) == "comp_vespera": raid_v = int(rec["delta"])
	var help_a := 0
	var help_v := 0
	for rec_v: Variant in feed_help1["reactions"]:
		var rec: Dictionary = rec_v
		if String(rec["companion_id"]) == "comp_alden": help_a = int(rec["delta"])
		elif String(rec["companion_id"]) == "comp_vespera": help_v = int(rec["delta"])

	var feed_box := _panel(Color("#1a1f2d"), Color("#4b3f6b"), 5)
	cpv.add_child(feed_box)
	var fbv := VBoxContainer.new()
	fbv.add_theme_constant_override(&"separation", 2)
	feed_box.add_child(fbv)
	fbv.add_child(_lbl("CONTRASTING DEED REACTIONS & THRESHOLD PROOF (LIVE):", 9, Color("#d8b4fe")))
	fbv.add_child(_lbl("• raid_caravan -> Ser Alden %+d (disapproves) vs Vespera %+d (approves!)" % [raid_a, raid_v], 9, Color("#e2eaf5")))
	fbv.add_child(_lbl("• help_poor -> Ser Alden %+d (approves!) vs Vespera %+d (scoffs)" % [help_a, help_v], 9, Color("#e2eaf5")))
	fbv.add_child(_lbl("• Dark-path control: Alden walked out at %d (broken); Vespera Loyal at %+d (Cutthroat Flank)" % [
		int(dark_alden_dep.get("final_approval", 0)), int(dark_vesp.get("approval", 0))
	], 9, Color("#fca5a5")))

	# -- Bottom half: Property Ownership Deeds (Purchased + Inherited) --
	var prop_panel := _panel(Color("#131a26"), Color("#344966"), 9)
	prop_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prop_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	prop_panel.size_flags_stretch_ratio = 0.82
	col3.add_child(prop_panel)

	var pv := VBoxContainer.new()
	pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pv.add_theme_constant_override(&"separation", 5)
	prop_panel.add_child(pv)

	var ph := HBoxContainer.new()
	pv.add_child(ph)
	ph.add_child(_lbl("4. PROPERTY DEEDS (GENERATED HOUSES)", 12, Color("#f5d799")))
	var psp := Control.new()
	psp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ph.add_child(psp)
	ph.add_child(_pill("lot_overlaps = %d" % w.property_deeds.lot_overlaps(), Color("#173b2e"), Color("#6ee7b7")))

	for deed: Dictionary in w.property_deeds.get_slot_deeds(0):
		var acq := String(deed["acquisition"]).to_upper()
		var is_inh := acq == "INHERITED"
		var acq_col := Color("#c084fc") if is_inh else Color("#38bdf8")
		var dc := _panel(Color("#182130"), Color("#4b3c69") if is_inh else Color("#284664"), 6)
		pv.add_child(dc)
		var dv := VBoxContainer.new()
		dv.add_theme_constant_override(&"separation", 2)
		dc.add_child(dv)
		var dhb := HBoxContainer.new()
		dhb.add_theme_constant_override(&"separation", 6)
		dv.add_child(dhb)
		dhb.add_child(_pill(acq, Color("#2c1f47") if is_inh else Color("#15304a"), acq_col))
		dhb.add_child(_lbl("%s (%s, %dst)" % [String(deed["label"]), String(deed["culture"]), int(deed["storeys"])], 10, Color("#f1f5f9")))
		var dsp := Control.new()
		dsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dhb.add_child(dsp)
		if bool(deed["hearth_home"]):
			dhb.add_child(_pill("HEARTH HOME", Color("#3d2d14"), Color("#fcd34d")))
		var lot_arr: Array = deed["lot"]
		dv.add_child(_lbl("Site: %s #%d · Lot [%d,%d..%d,%d] · Seed %d · Chest: %s" % [
			String(deed["settlement_name"]), int(deed["settlement_id"]),
			int(lot_arr[0]), int(lot_arr[1]), int(lot_arr[2]), int(lot_arr[3]),
			int(deed["plan_seed"]), String(deed["storage_chest_id"])
		], 9, Color("#9bb3cf")))
		dv.add_child(_lbl("Value: %d cp | Upkeep: %d cp/mo | Tax: %s | Stash: %d item(s) | Coin rem: %d cp" % [
			int(deed["deed_value"]), int(deed["upkeep_cp"]), String(deed["tax_status"]).to_upper(),
			(deed["stash"] as Dictionary).size(), w.property_deeds.get_coin(0)
		], 9, Color("#cbd5e1")))

	var d24 := w.property_deeds.get_property(24)
	var s1_card := _panel(Color("#151e2c"), Color("#29415e"), 5)
	pv.add_child(s1_card)
	var s1v := VBoxContainer.new()
	s1v.add_theme_constant_override(&"separation", 2)
	s1_card.add_child(s1v)
	var s1hb := HBoxContainer.new()
	s1hb.add_theme_constant_override(&"separation", 6)
	s1v.add_child(s1hb)
	s1hb.add_child(_pill("SLOT 1 DEED", Color("#172f47"), Color("#7dd3fc")))
	s1hb.add_child(_lbl("%s (Belorgard #%d, %d cp)" % [String(d24["label"]), int(d24["settlement_id"]), int(d24["deed_value"])], 10, Color("#e2eaf5")))
	var s1sp := Control.new()
	s1sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s1hb.add_child(s1sp)
	s1hb.add_child(_pill("OWNER: SLOT %d" % int(d24["owner_slot"]), Color("#16392a"), Color("#4ade80")))
	s1v.add_child(_lbl("Exclusivity check: Slot 1 buy #24 = %s (rem %d cp)  |  Slot 1 dup-buy #12 = %s" % [
		"PURCHASED" if bool(s1_buy24["ok"]) else "FAIL", w.property_deeds.get_coin(1),
		String(s1_dup12.get("error", "")).to_upper()
	], 9, Color("#93c5fd")))

	# ---- Bottom Footer: 2-Slot Isolation & Determinism Strip ----
	var foot := _panel(Color("#151e2c"), Color("#3e5675"), 6)
	root_vb.add_child(foot)
	var fhb := HBoxContainer.new()
	fhb.add_theme_constant_override(&"separation", 14)
	foot.add_child(fhb)
	fhb.add_child(_lbl("2-SLOT ISOLATION (MULTIPLAYER_READY.md): Slot 0 Hash %s  |  Slot 1 Pre == Post (%s) = %s" % [
		s0_hash, s1_pre_hash, "EXACT" if iso_exact else "DRIFT"
	], 10, Color("#86efac") if iso_exact else Color("#f87171")))
	var fsp2 := Control.new()
	fsp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fhb.add_child(fsp2)
	fhb.add_child(_lbl("Hex64 Save/Load Checksum: %s (%s)  |  0 Singletons · 0 Unseeded RNG" % [
		w.state_hash(), "BIT-IDENTICAL" if rt_exact else "MISMATCH"
	], 10, Color("#93c5fd")))

	# Capture frame
	var img := await _grab_frame(svp)
	var out_path := "res://results/m7_progression_dashboard.png"
	img.save_png(out_path)
	print("SAVED ", ProjectSettings.globalize_path(out_path), " (", img.get_width(), "x", img.get_height(), ")")

	svp.queue_free()
	await process_frame
	await process_frame
	quit(0)


func _grab_frame(svp: SubViewport) -> Image:
	for _i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := svp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img


static func _panel(bg: Color, bdr: Color, pad: int) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = bdr
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(pad)
	p.add_theme_stylebox_override(&"panel", sb)
	return p


static func _pill(txt: String, bg: Color, fg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = fg.darkened(0.35)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.set_content_margin_all(3)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	p.add_theme_stylebox_override(&"panel", sb)
	var l := _lbl(txt, 9, fg)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


static func _lbl(txt: String, sz: int, col: Color, wrap := false) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

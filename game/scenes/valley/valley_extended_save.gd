class_name ValleyExtendedSave
extends RefCounted
## Extended Format-3 RLMSAVE adapters for `ValleySession` (docs/SAVES.md §15.2).
##
## Registers canonical game-layer chunks onto `GameSession` with strict validation,
## lazy-subsystem staging, and transactional rollback on corrupt payloads:
##   - `VOXD` (world): M13Session (`export_state_dict(true)`) + SgSession voxel deltas
##   - `RSCH` (world): PostM14Session (`export_state_dict(true)`) + Core Pillars
##                     (Astronomy, Wildlife Ecology, Bosses, Puzzles, Horsemanship, Retinue, Codex)
##   - `KEYF` (world): EpochScrubber keyframe archive (`export_keyf_chunk_dict()`)
##   - `BUBL` / `STLH`: SgSession Stealth+Pickpocket (`to_stlh_dict()`) + LockpickTrapStealthSim
##   - `GATH` (mixed): SgSession shared environment/excavation + per-slot gather ledgers
##   - `LAIR` (mixed): LairSim shared lairs/settlements + per-slot discovery/clear records
##   - `PLYR` (`valley_ext_plyr`): per-slot HardshipImprint ledger + ClientPrefsStore mirror + DataPacks fingerprint
##
## Strictly MULTIPLAYER_READY: zero player singletons, zero var_to_bytes, lossless $i64 JSON.

const SCHEMA_VERSION := 1

const SUB_VOXD := "valley_voxd"
const SUB_RSCH := "valley_rsch"
const SUB_KEYF := "valley_keyf"
const SUB_STLH := "valley_stlh"
const SUB_GATH := "valley_gath"
const SUB_LAIR := "valley_lair"
const SUB_EXT_PLYR := "valley_ext_plyr"


static func register(session: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd register:32")
	var gs: Variant = session.get(&"game_session")
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd register:33")
	if not (gs is GameSession):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd register:35")
	var g := gs as GameSession
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd register:36")
	var voxd := VoxdAdapter.new(session)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd register:37")
	var rsch := RschAdapter.new(session)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd register:38")
	var keyf := KeyfAdapter.new(session)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd register:39")
	var stlh := StlhAdapter.new(session)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd register:40")
	var gath := GathAdapter.new(session)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd register:41")
	var lair := LairAdapter.new(session)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd register:42")
	var eplyr := ExtPlayerAdapter.new(session)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd register:43")
	g.register_subsystem(SUB_VOXD, voxd)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd register:44")
	g.register_subsystem(SUB_RSCH, rsch)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd register:45")
	g.register_subsystem(SUB_KEYF, keyf)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd register:46")
	g.register_subsystem(SUB_STLH, stlh)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd register:47")
	g.register_subsystem(SUB_GATH, gath)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd register:48")
	g.register_subsystem(SUB_LAIR, lair)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd register:49")
	g.register_subsystem(SUB_EXT_PLYR, eplyr)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd register:50")
	ThemeSitesLedger.of(session)   # B5: PLYR `theme_sites`, the goods each slot carries at the theme's places
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd register:51")
	return {
		"voxd": voxd,
		"rsch": rsch,
		"keyf": keyf,
		"stlh": stlh,
		"gath": gath,
		"lair": lair,
		"ext_plyr": eplyr,
	}


static func _sub(session: Object, sub_name: String) -> Object:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd _sub:65")
	var gs: Variant = session.get(&"game_session")
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd _sub:66")
	if gs is GameSession:
		return (gs as GameSession).get_subsystem(sub_name)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd _sub:68")
	return null


static func begin_load(session: Object) -> void:
	var zzt := Time.get_ticks_usec()
	for sn: String in [SUB_VOXD, SUB_RSCH, SUB_KEYF, SUB_STLH, SUB_GATH, SUB_LAIR, SUB_EXT_PLYR]:
		var ad := _sub(session, sn)
		if ad != null and ad.has_method(&"begin_staged_load"):
			ad.call(&"begin_staged_load")


static func clear_staged(session: Object) -> void:
	var zzt := Time.get_ticks_usec()
	for sn: String in [SUB_VOXD, SUB_RSCH, SUB_KEYF, SUB_STLH, SUB_GATH, SUB_LAIR, SUB_EXT_PLYR]:
		var ad := _sub(session, sn)
		if ad != null and ad.has_method(&"clear_staged_load"):
			ad.call(&"clear_staged_load")


static func snapshot_all(session: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var snap := {}
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd snapshot_all:87")
	if session == null:
		return snap
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd snapshot_all:89")
	var voxd := _sub(session, SUB_VOXD)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd snapshot_all:90")
	if voxd != null:
		snap["voxd"] = voxd.call(&"to_dict")
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd snapshot_all:92")
	var rsch := _sub(session, SUB_RSCH)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd snapshot_all:93")
	if rsch != null:
		snap["rsch"] = rsch.call(&"to_dict")
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd snapshot_all:95")
	var keyf := _sub(session, SUB_KEYF)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd snapshot_all:96")
	if keyf != null:
		snap["keyf"] = keyf.call(&"to_dict")
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd snapshot_all:98")
	var stlh := _sub(session, SUB_STLH)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd snapshot_all:99")
	if stlh != null:
		snap["stlh"] = stlh.call(&"to_dict")
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd snapshot_all:101")
	var gath := _sub(session, SUB_GATH)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd snapshot_all:102")
	if gath != null:
		snap["gath_shared"] = gath.call(&"save_shared_dict")
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd snapshot_all:104")
	var lair := _sub(session, SUB_LAIR)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd snapshot_all:105")
	if lair != null:
		snap["lair_shared"] = lair.call(&"save_shared_dict")
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd snapshot_all:107")
	var hard: Variant = session.get(&"hardship_imprints_by_slot")
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd snapshot_all:108")
	if hard is Dictionary:
		snap["hardship"] = (hard as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd snapshot_all:110")
	var staged: Variant = session.get(&"_staged_extended")
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd snapshot_all:111")
	if staged is Dictionary:
		snap["staged"] = (staged as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd snapshot_all:113")
	return snap


static func restore_snapshot(session: Object, snap: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if session == null or snap.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd restore_snapshot:119")
	clear_staged(session)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd restore_snapshot:120")
	if snap.has("hardship") and snap["hardship"] is Dictionary:
		session.set(&"hardship_imprints_by_slot", (snap["hardship"] as Dictionary).duplicate(true))
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd restore_snapshot:122")
	if snap.has("staged") and snap["staged"] is Dictionary:
		session.set(&"_staged_extended", (snap["staged"] as Dictionary).duplicate(true))
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd restore_snapshot:124")
	var voxd_d: Variant = snap.get("voxd", {})
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd restore_snapshot:125")
	if voxd_d is Dictionary and (voxd_d as Dictionary).get("m13_state") is Dictionary:
		var m13: Variant = session.get(&"m13_session")
		if m13 is M13Session and not ((voxd_d as Dictionary)["m13_state"] as Dictionary).is_empty():
			(m13 as M13Session).import_state_dict((voxd_d as Dictionary)["m13_state"], true)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd restore_snapshot:129")
	var rsch_d: Variant = snap.get("rsch", {})
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd restore_snapshot:130")
	if rsch_d is Dictionary and (rsch_d as Dictionary).get("post_m14_state") is Dictionary:
		var pm14: Variant = session.get(&"post_m14")
		if pm14 is PostM14Session and not ((rsch_d as Dictionary)["post_m14_state"] as Dictionary).is_empty():
			(pm14 as PostM14Session).import_state_dict((rsch_d as Dictionary)["post_m14_state"], true)


static func apply_staged(session: Object, valid_slots: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd apply_staged:139")
	var errs: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd apply_staged:140")
	var staged: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd apply_staged:141")
	var prev_st: Variant = session.get(&"_staged_extended")
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd apply_staged:142")
	if prev_st is Dictionary:
		staged = (prev_st as Dictionary)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd apply_staged:144")
	staged.clear()

	# 1. VOXD: M13Session + SgSession voxel deltas
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd apply_staged:147")
	var voxd := _sub(session, SUB_VOXD) as VoxdAdapter
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd apply_staged:148")
	if voxd != null and not voxd.staged.is_empty():
		var m13_st: Variant = voxd.staged.get("m13_state", {})
		if m13_st is Dictionary and not (m13_st as Dictionary).is_empty():
			var m13: Variant = session.get(&"m13_session")
			if m13 is M13Session:
				var mr := (m13 as M13Session).import_state_dict(m13_st, true)
				if not bool(mr.get("ok", false)):
					errs.append("VOXD.m13: %s" % String(mr.get("error", "import_failed")))
		var gvox: Variant = voxd.staged.get("gather_voxd", {})
		if gvox is Dictionary and not (gvox as Dictionary).is_empty():
			staged["gather_voxd"] = (gvox as Dictionary).duplicate(true)

	# 2. RSCH: PostM14Session + Core Pillars (lazy-staged)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd apply_staged:161")
	var rsch := _sub(session, SUB_RSCH) as RschAdapter
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd apply_staged:162")
	if rsch != null and not rsch.staged.is_empty():
		var pm14_st: Variant = rsch.staged.get("post_m14_state", {})
		if pm14_st is Dictionary and not (pm14_st as Dictionary).is_empty():
			var pm14: Variant = session.get(&"post_m14")
			if pm14 is PostM14Session:
				var pr := (pm14 as PostM14Session).import_state_dict(pm14_st, true)
				if bool(pr.get("ok", false)):
					session.set(&"_post_m14_seeded", not (pm14 as PostM14Session).religion.faiths.is_empty())
					session.set(&"_post_m14_epoch_captured", not (pm14 as PostM14Session).epoch.timelines.is_empty())
				else:
					errs.append("RSCH.post_m14: %s" % String(pr.get("error", "import_failed")))
		for pk: String in ["astronomy_state", "ecology_state", "boss_state", "puzzle_state", "horsemanship_state", "retinue_state", "codex_state", "institutional_state", "enterprise_state", "civic_martial_state", "artisans_state", "agrarian_state", "court_spectacle_state"]:
			var pv: Variant = rsch.staged.get(pk, {})
			if pv is Dictionary and not (pv as Dictionary).is_empty():
				staged[pk] = (pv as Dictionary).duplicate(true)

	# 3. KEYF: EpochScrubber keyframes (informational / fallback if RSCH omitted epoch)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd apply_staged:179")
	var keyf := _sub(session, SUB_KEYF) as KeyfAdapter
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd apply_staged:180")
	if keyf != null and not keyf.staged.is_empty():
		staged["epoch_keyf"] = keyf.staged.duplicate(true)

	# 4. BUBL/STLH: SgSession stealth + LockpickTrapStealthSim
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd apply_staged:184")
	var stlh := _sub(session, SUB_STLH) as StlhAdapter
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd apply_staged:185")
	if stlh != null and not stlh.staged.is_empty():
		var gst: Variant = stlh.staged.get("gather_stlh", {})
		if gst is Dictionary and not (gst as Dictionary).is_empty():
			staged["gather_stlh"] = (gst as Dictionary).duplicate(true)
		var hst: Variant = stlh.staged.get("heist_state", {})
		if hst is Dictionary and not (hst as Dictionary).is_empty():
			staged["heist_state"] = (hst as Dictionary).duplicate(true)

	# 5. GATH: full SgSession shared + per-slot ledgers
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd apply_staged:194")
	var gath := _sub(session, SUB_GATH) as GathAdapter
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd apply_staged:195")
	if gath != null:
		if not gath.staged_shared.is_empty():
			staged["gather_shared"] = gath.staged_shared.duplicate(true)
		if not gath.staged_slots.is_empty():
			staged["gather_slots"] = gath.staged_slots.duplicate(true)

	# 6. LAIR: LairSim shared + per-slot
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd apply_staged:202")
	var lair := _sub(session, SUB_LAIR) as LairAdapter
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd apply_staged:203")
	if lair != null:
		if not lair.staged_shared.is_empty():
			staged["lair_shared"] = lair.staged_shared.duplicate(true)
		if not lair.staged_slots.is_empty():
			staged["lair_slots"] = lair.staged_slots.duplicate(true)

	# 7. PLYR: per-slot HardshipImprint + ClientPrefsStore mirror + DataPacks fingerprint
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd apply_staged:210")
	var eplyr := _sub(session, SUB_EXT_PLYR) as ExtPlayerAdapter
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd apply_staged:211")
	if eplyr != null:
		var hard_map: Dictionary = {}
		var prefs_store: Variant = session.get(&"prefs_store")
		for sl_k: Variant in eplyr.staged_slots.keys():
			var sl_i := int(sl_k)
			if not valid_slots.is_empty() and not valid_slots.has(sl_i):
				continue
			var row: Dictionary = eplyr.staged_slots[sl_k]
			if row.get("hardship_imprint") is Dictionary and not (row["hardship_imprint"] as Dictionary).is_empty():
				hard_map[sl_i] = (row["hardship_imprint"] as Dictionary).duplicate(true)
			if row.get("client_prefs") is Dictionary and not (row["client_prefs"] as Dictionary).is_empty():
				if prefs_store is ClientPrefsStore:
					(prefs_store as ClientPrefsStore).from_dict(sl_i, row["client_prefs"])
				else:
					if not staged.has("client_prefs_slots"):
						staged["client_prefs_slots"] = {}
					(staged["client_prefs_slots"] as Dictionary)[sl_i] = (row["client_prefs"] as Dictionary).duplicate(true)
			var fp := String(row.get("data_packs_fingerprint", ""))
			if fp != "":
				staged["loaded_data_packs_fingerprint"] = fp
		session.set(&"hardship_imprints_by_slot", hard_map)

	# Reset lazy extended sims so next ensure_*() rehydrates cleanly from `staged`
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd apply_staged:234")
	for prop: StringName in [&"heist_sim", &"codex", &"horsemanship_sim", &"retinue_sim", &"ecology_sim", &"puzzle_engine", &"boss_sim", &"astronomy_sim", &"lair_sim", &"institutions_hub", &"enterprise_hub", &"civic_martial_hub", &"artisans_hub", &"agrarian_hub", &"court_spectacle_hub"]:
		session.set(prop, null)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd apply_staged:236")
	session.set(&"_staged_extended", staged)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd apply_staged:237")
	clear_staged(session)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd apply_staged:238")
	return "; ".join(errs)


static func _staged_of(session: Object, key: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd _staged_of:244")
	var st: Variant = session.get(&"_staged_extended")
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd _staged_of:245")
	if st is Dictionary and (st as Dictionary).get(key) is Dictionary:
		return ((st as Dictionary)[key] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd _staged_of:247")
	return {}


static func _is_schema_ok(raw: Variant) -> bool:
	var zzt := Time.get_ticks_usec()
	if not (raw is Dictionary):
		return false
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd _is_schema_ok:253")
	var sv: Variant = (raw as Dictionary).get("schema_version", -1)
	zzt = LoadTrace.zz(zzt, "valley_extended_save.gd _is_schema_ok:254")
	return (not (sv is bool)) and (sv is int or sv is float) and int(sv) == SCHEMA_VERSION


# ==============================================================================
# 1. VOXD Adapter — M13Session + SgSession voxel deltas
# ==============================================================================
class VoxdAdapter extends RefCounted:
	var _session: Object
	var staged: Dictionary = {}

	func _init(session: Object) -> void:
		_session = session

	func save_chunk_tag() -> String:
		return "VOXD"

	func begin_staged_load() -> void:
		staged = {}

	func clear_staged_load() -> void:
		staged = {}

	func to_dict() -> Dictionary:
		var out := {"schema_version": SCHEMA_VERSION}
		var m13: Variant = _session.get(&"m13_session")
		if m13 is M13Session and not (m13 as M13Session).active_slots().is_empty():
			out["m13_state"] = (m13 as M13Session).export_state_dict(true)
		var gsim: Variant = _session.get(&"gather_sim")
		if gsim is SgSession:
			out["gather_voxd"] = (gsim as SgSession).to_voxd_dict()
		else:
			var st_gv := ValleyExtendedSave._staged_of(_session, "gather_voxd")
			if not st_gv.is_empty():
				out["gather_voxd"] = st_gv
		return out

	func from_dict(raw: Variant) -> Dictionary:
		if not ValleyExtendedSave._is_schema_ok(raw):
			return {"ok": false, "error": "VOXD invalid schema_version or payload"}
		var d: Dictionary = raw
		if d.has("m13_state"):
			if not (d["m13_state"] is Dictionary):
				return {"ok": false, "error": "VOXD.m13_state must be a Dictionary"}
			var probe := M13Session.new(1)
			var chk := probe.import_state_dict(d["m13_state"], true)
			if not bool(chk.get("ok", false)):
				return {"ok": false, "error": "VOXD.m13_state invalid: %s" % String(chk.get("error", "bad"))}
		if d.has("gather_voxd") and not (d["gather_voxd"] is Dictionary):
			return {"ok": false, "error": "VOXD.gather_voxd must be a Dictionary"}
		staged = d.duplicate(true)
		return {"ok": true, "error": ""}


# ==============================================================================
# 2. RSCH Adapter — PostM14Session + Core Pillars
# ==============================================================================
class RschAdapter extends RefCounted:
	var _session: Object
	var staged: Dictionary = {}

	func _init(session: Object) -> void:
		_session = session

	func save_chunk_tag() -> String:
		return "RSCH"

	func begin_staged_load() -> void:
		staged = {}

	func clear_staged_load() -> void:
		staged = {}

	func to_dict() -> Dictionary:
		var out := {"schema_version": SCHEMA_VERSION}
		var pm14: Variant = _session.get(&"post_m14")
		if pm14 is PostM14Session and not (pm14 as PostM14Session).active_slots().is_empty():
			out["post_m14_state"] = (pm14 as PostM14Session).export_state_dict(true)
		_emit_pillar(out, &"astronomy_sim", "astronomy_state", true)
		_emit_pillar(out, &"ecology_sim", "ecology_state", false)
		_emit_pillar(out, &"boss_sim", "boss_state", true)
		_emit_pillar(out, &"puzzle_engine", "puzzle_state", false)
		_emit_pillar(out, &"horsemanship_sim", "horsemanship_state", false)
		_emit_pillar(out, &"retinue_sim", "retinue_state", false)
		_emit_pillar(out, &"codex", "codex_state", true)
		var ihub: Variant = _session.get(&"institutions_hub")
		if ihub is Object and (ihub as Object).has_method(&"to_dict"):
			var ih_d: Variant = (ihub as Object).call(&"to_dict")
			if ih_d is Dictionary and (ih_d as Dictionary).get("institutions") is Dictionary and not ((ih_d as Dictionary)["institutions"] as Dictionary).is_empty():
				out["institutional_state"] = ih_d
		else:
			var st_ih := ValleyExtendedSave._staged_of(_session, "institutional_state")
			if not st_ih.is_empty():
				out["institutional_state"] = st_ih
		var ehub: Variant = _session.get(&"enterprise_hub")
		if ehub is Object and (ehub as Object).has_method(&"to_dict"):
			var eh_d: Variant = (ehub as Object).call(&"to_dict")
			if eh_d is Dictionary and (eh_d as Dictionary).get("enterprises") is Dictionary and not ((eh_d as Dictionary)["enterprises"] as Dictionary).is_empty():
				out["enterprise_state"] = eh_d
		else:
			var st_eh := ValleyExtendedSave._staged_of(_session, "enterprise_state")
			if not st_eh.is_empty():
				out["enterprise_state"] = st_eh
		var cmhub: Variant = _session.get(&"civic_martial_hub")
		if cmhub is Object and (cmhub as Object).has_method(&"to_dict"):
			var cm_d: Variant = (cmhub as Object).call(&"to_dict")
			if cm_d is Dictionary and (cm_d as Dictionary).get("civic_martial") is Dictionary and not ((cm_d as Dictionary)["civic_martial"] as Dictionary).is_empty():
				out["civic_martial_state"] = cm_d
		else:
			var st_cm := ValleyExtendedSave._staged_of(_session, "civic_martial_state")
			if not st_cm.is_empty():
				out["civic_martial_state"] = st_cm
		var arhub: Variant = _session.get(&"artisans_hub")
		if arhub is Object and (arhub as Object).has_method(&"to_dict"):
			var ar_d: Variant = (arhub as Object).call(&"to_dict")
			if ar_d is Dictionary and (ar_d as Dictionary).get("artisans") is Dictionary and not ((ar_d as Dictionary)["artisans"] as Dictionary).is_empty():
				out["artisans_state"] = ar_d
		else:
			var st_ar := ValleyExtendedSave._staged_of(_session, "artisans_state")
			if not st_ar.is_empty():
				out["artisans_state"] = st_ar
		var aghub: Variant = _session.get(&"agrarian_hub")
		if aghub is Object and (aghub as Object).has_method(&"to_dict"):
			var ag_d: Variant = (aghub as Object).call(&"to_dict")
			if ag_d is Dictionary and (ag_d as Dictionary).get("agrarian") is Dictionary and not ((ag_d as Dictionary)["agrarian"] as Dictionary).is_empty():
				out["agrarian_state"] = ag_d
		else:
			var st_ag := ValleyExtendedSave._staged_of(_session, "agrarian_state")
			if not st_ag.is_empty():
				out["agrarian_state"] = st_ag
		var cshub: Variant = _session.get(&"court_spectacle_hub")
		if cshub is Object and (cshub as Object).has_method(&"to_dict"):
			var cs_d: Variant = (cshub as Object).call(&"to_dict")
			if cs_d is Dictionary and (cs_d as Dictionary).get("court_spectacle") is Dictionary and not ((cs_d as Dictionary)["court_spectacle"] as Dictionary).is_empty():
				out["court_spectacle_state"] = cs_d
		else:
			var st_cs := ValleyExtendedSave._staged_of(_session, "court_spectacle_state")
			if not st_cs.is_empty():
				out["court_spectacle_state"] = st_cs
		return out

	func _emit_pillar(out: Dictionary, prop: StringName, key: String, with_chk: bool) -> void:
		var obj: Variant = _session.get(prop)
		if obj != null and obj is Object and (obj as Object).has_method(&"export_state_dict"):
			if with_chk:
				out[key] = (obj as Object).call(&"export_state_dict", true)
			else:
				out[key] = (obj as Object).call(&"export_state_dict")
		else:
			var st_d := ValleyExtendedSave._staged_of(_session, key)
			if not st_d.is_empty():
				out[key] = st_d

	func from_dict(raw: Variant) -> Dictionary:
		if not ValleyExtendedSave._is_schema_ok(raw):
			return {"ok": false, "error": "RSCH invalid schema_version or payload"}
		var d: Dictionary = raw
		if d.has("post_m14_state"):
			if not (d["post_m14_state"] is Dictionary):
				return {"ok": false, "error": "RSCH.post_m14_state must be a Dictionary"}
			var probe := PostM14Session.new(1)
			var chk := probe.import_state_dict(d["post_m14_state"], true)
			if not bool(chk.get("ok", false)):
				return {"ok": false, "error": "RSCH.post_m14_state invalid: %s" % String(chk.get("error", "bad"))}
		if d.has("astronomy_state"):
			if not (d["astronomy_state"] is Dictionary):
				return {"ok": false, "error": "RSCH.astronomy_state must be a Dictionary"}
			var achk := AstronomyOmensSim.new(1).import_state_dict(d["astronomy_state"], true)
			if not bool(achk.get("ok", false)):
				return {"ok": false, "error": "RSCH.astronomy_state invalid: %s" % String(achk.get("error", "bad"))}
		if d.has("boss_state"):
			if not (d["boss_state"] is Dictionary):
				return {"ok": false, "error": "RSCH.boss_state must be a Dictionary"}
			var bchk := BossEncounterSim.new(1).import_state_dict(d["boss_state"], true)
			if not bool(bchk.get("ok", false)):
				return {"ok": false, "error": "RSCH.boss_state invalid: %s" % String(bchk.get("error", "bad"))}
		if d.has("codex_state"):
			if not (d["codex_state"] is Dictionary):
				return {"ok": false, "error": "RSCH.codex_state must be a Dictionary"}
			var cchk := WorldCodexModel.new(1, null, false).import_state_dict(d["codex_state"], true)
			if not bool(cchk.get("ok", false)):
				return {"ok": false, "error": "RSCH.codex_state invalid: %s" % String(cchk.get("error", "bad"))}
		for k: String in ["ecology_state", "puzzle_state", "horsemanship_state", "retinue_state"]:
			if d.has(k) and not (d[k] is Dictionary):
				return {"ok": false, "error": "RSCH.%s must be a Dictionary" % k}
		if d.has("institutional_state"):
			if not (d["institutional_state"] is Dictionary):
				return {"ok": false, "error": "RSCH.institutional_state must be a Dictionary"}
			var ih_scr := preload("res://world/institutions/institutional_realm_hub.gd")
			var ih_probe: Object = ih_scr.new(1, 1440, 100)
			if not bool(ih_probe.call(&"from_dict", d["institutional_state"])):
				return {"ok": false, "error": "RSCH.institutional_state invalid or corrupt"}
		if d.has("enterprise_state"):
			if not (d["enterprise_state"] is Dictionary):
				return {"ok": false, "error": "RSCH.enterprise_state must be a Dictionary"}
			var eh_scr := preload("res://world/enterprise/realm_enterprise_hub.gd")
			var eh_probe: Object = eh_scr.new(1, 1440, 100)
			var eh_res: Variant = eh_probe.call(&"from_dict", d["enterprise_state"])
			var eh_ok := bool((eh_res as Dictionary).get("ok", false)) if eh_res is Dictionary else bool(eh_res)
			if not eh_ok:
				return {"ok": false, "error": "RSCH.enterprise_state invalid or corrupt"}
		if d.has("civic_martial_state"):
			if not (d["civic_martial_state"] is Dictionary):
				return {"ok": false, "error": "RSCH.civic_martial_state must be a Dictionary"}
			var cm_scr := preload("res://world/civic_martial/realm_civic_martial_hub.gd")
			var cm_probe: Object = cm_scr.new(1, 1440, 100)
			var cm_res: Variant = cm_probe.call(&"from_dict", d["civic_martial_state"])
			var cm_ok := bool((cm_res as Dictionary).get("ok", false)) if cm_res is Dictionary else bool(cm_res)
			if not cm_ok:
				return {"ok": false, "error": "RSCH.civic_martial_state invalid or corrupt"}
		if d.has("artisans_state"):
			if not (d["artisans_state"] is Dictionary):
				return {"ok": false, "error": "RSCH.artisans_state must be a Dictionary"}
			var ar_scr := preload("res://world/artisans/realm_artisans_hub.gd")
			var ar_probe: Object = ar_scr.new(1, 1440, 100)
			var ar_res: Variant = ar_probe.call(&"from_dict", d["artisans_state"])
			var ar_ok := bool((ar_res as Dictionary).get("ok", false)) if ar_res is Dictionary else bool(ar_res)
			if not ar_ok:
				return {"ok": false, "error": "RSCH.artisans_state invalid or corrupt"}
		if d.has("agrarian_state"):
			if not (d["agrarian_state"] is Dictionary):
				return {"ok": false, "error": "RSCH.agrarian_state must be a Dictionary"}
			var ag_scr := preload("res://world/agrarian/realm_agrarian_hub.gd")
			var ag_probe: Object = ag_scr.new(1, 1440, 100)
			var ag_res: Variant = ag_probe.call(&"from_dict", d["agrarian_state"])
			var ag_ok := bool((ag_res as Dictionary).get("ok", false)) if ag_res is Dictionary else bool(ag_res)
			if not ag_ok:
				return {"ok": false, "error": "RSCH.agrarian_state invalid or corrupt"}
		if d.has("court_spectacle_state"):
			if not (d["court_spectacle_state"] is Dictionary):
				return {"ok": false, "error": "RSCH.court_spectacle_state must be a Dictionary"}
			var cs_scr := preload("res://world/court_spectacle/realm_court_spectacle_hub.gd")
			var cs_probe: Object = cs_scr.new(1, 1440, 100)
			var cs_res: Variant = cs_probe.call(&"from_dict", d["court_spectacle_state"])
			var cs_ok := bool((cs_res as Dictionary).get("ok", false)) if cs_res is Dictionary else bool(cs_res)
			if not cs_ok:
				return {"ok": false, "error": "RSCH.court_spectacle_state invalid or corrupt"}
		staged = d.duplicate(true)
		return {"ok": true, "error": ""}


# ==============================================================================
# 3. KEYF Adapter — EpochScrubber Keyframe Archive
# ==============================================================================
class KeyfAdapter extends RefCounted:
	var _session: Object
	var staged: Dictionary = {}

	func _init(session: Object) -> void:
		_session = session

	func save_chunk_tag() -> String:
		return "KEYF"

	func begin_staged_load() -> void:
		staged = {}

	func clear_staged_load() -> void:
		staged = {}

	func to_dict() -> Dictionary:
		var out := {"schema_version": SCHEMA_VERSION}
		var pm14: Variant = _session.get(&"post_m14")
		if pm14 is PostM14Session and (pm14 as PostM14Session).epoch != null and not (pm14 as PostM14Session).epoch.timelines.is_empty():
			out["epoch_keyf"] = (pm14 as PostM14Session).epoch.export_keyf_chunk_dict()
		else:
			var st_k := ValleyExtendedSave._staged_of(_session, "epoch_keyf")
			if not st_k.is_empty():
				out["epoch_keyf"] = st_k
		return out

	func from_dict(raw: Variant) -> Dictionary:
		if not ValleyExtendedSave._is_schema_ok(raw):
			return {"ok": false, "error": "KEYF invalid schema_version or payload"}
		var d: Dictionary = raw
		if d.has("epoch_keyf") and not (d["epoch_keyf"] is Dictionary):
			return {"ok": false, "error": "KEYF.epoch_keyf must be a Dictionary"}
		staged = (d.get("epoch_keyf", {}) as Dictionary).duplicate(true) if d.get("epoch_keyf") is Dictionary else {}
		return {"ok": true, "error": ""}


# ==============================================================================
# 4. BUBL/STLH Adapter — SgSession Stealth/Pickpocket + LockpickTrapStealthSim
# ==============================================================================
class StlhAdapter extends RefCounted:
	var _session: Object
	var staged: Dictionary = {}

	func _init(session: Object) -> void:
		_session = session

	func save_chunk_tag() -> String:
		return "BUBL"

	func save_section_tag() -> String:
		return "STLH"

	func begin_staged_load() -> void:
		staged = {}

	func clear_staged_load() -> void:
		staged = {}

	func to_dict() -> Dictionary:
		var out := {"schema_version": SCHEMA_VERSION}
		var gsim: Variant = _session.get(&"gather_sim")
		if gsim is SgSession:
			out["gather_stlh"] = (gsim as SgSession).to_stlh_dict()
		else:
			var st_gs := ValleyExtendedSave._staged_of(_session, "gather_stlh")
			if not st_gs.is_empty():
				out["gather_stlh"] = st_gs
		var hsim: Variant = _session.get(&"heist_sim")
		if hsim is LockpickTrapStealthSim:
			out["heist_state"] = (hsim as LockpickTrapStealthSim).export_state_dict()
		else:
			var st_hs := ValleyExtendedSave._staged_of(_session, "heist_state")
			if not st_hs.is_empty():
				out["heist_state"] = st_hs
		return out

	func from_dict(raw: Variant) -> Dictionary:
		if not ValleyExtendedSave._is_schema_ok(raw):
			return {"ok": false, "error": "BUBL.STLH invalid schema_version or payload"}
		var d: Dictionary = raw
		if d.has("gather_stlh") and not (d["gather_stlh"] is Dictionary):
			return {"ok": false, "error": "BUBL.STLH.gather_stlh must be a Dictionary"}
		if d.has("heist_state"):
			if not (d["heist_state"] is Dictionary):
				return {"ok": false, "error": "BUBL.STLH.heist_state must be a Dictionary"}
			var enc: Variant = RealmRng.encode_json_safe(d["heist_state"], true)
			if not (enc is Dictionary):
				return {"ok": false, "error": "BUBL.STLH.heist_state encode failed"}
			var hchk := LockpickTrapStealthSim.new(1).import_state_dict_checked(enc as Dictionary)
			if not bool(hchk.get("ok", false)):
				return {"ok": false, "error": "BUBL.STLH.heist_state invalid: %s" % String(hchk.get("error", "bad"))}
		staged = d.duplicate(true)
		return {"ok": true, "error": ""}


# ==============================================================================
# 5. GATH Adapter — Full SgSession Shared + Per-Slot
# ==============================================================================
class GathAdapter extends RefCounted:
	var _session: Object
	var staged_shared: Dictionary = {}
	var staged_slots: Dictionary = {}

	func _init(session: Object) -> void:
		_session = session

	func save_chunk_tag() -> String:
		return "GATH"

	func save_chunk_scope() -> String:
		return "mixed"

	func begin_staged_load() -> void:
		staged_shared = {}
		staged_slots = {}

	func clear_staged_load() -> void:
		staged_shared = {}
		staged_slots = {}

	func save_shared_dict() -> Dictionary:
		var out := {"schema_version": SCHEMA_VERSION}
		var gsim: Variant = _session.get(&"gather_sim")
		if gsim is SgSession:
			out["shared"] = (gsim as SgSession).save_gath_shared_dict()
		else:
			var st_sh := ValleyExtendedSave._staged_of(_session, "gather_shared")
			if not st_sh.is_empty():
				out["shared"] = st_sh
		return out

	func to_dict(slot: int) -> Dictionary:
		var out := {"schema_version": SCHEMA_VERSION, "present": false}
		var gsim: Variant = _session.get(&"gather_sim")
		if gsim is SgSession and (gsim as SgSession).ledgers_by_slot.has(slot):
			out["present"] = true
			out["slot_ledger"] = (gsim as SgSession).to_gath_slot_dict(slot)
		else:
			var st_sl := ValleyExtendedSave._staged_of(_session, "gather_slots")
			if st_sl.has(slot) or st_sl.has(str(slot)):
				var row: Variant = st_sl.get(slot, st_sl.get(str(slot), {}))
				if row is Dictionary and not (row as Dictionary).is_empty():
					out["present"] = true
					out["slot_ledger"] = (row as Dictionary).duplicate(true)
		return out

	func load_shared_dict(raw: Variant) -> Dictionary:
		if not ValleyExtendedSave._is_schema_ok(raw):
			return {"ok": false, "error": "GATH shared invalid schema_version or payload"}
		var d: Dictionary = raw
		if d.has("shared") and not (d["shared"] is Dictionary):
			return {"ok": false, "error": "GATH.shared must be a Dictionary"}
		staged_shared = (d.get("shared", {}) as Dictionary).duplicate(true) if d.get("shared") is Dictionary else {}
		return {"ok": true, "error": ""}

	func from_dict(slot: int, raw: Variant) -> Dictionary:
		if slot < 0 or slot >= SaveGame.SHARED_SECTION:
			return {"ok": false, "error": "GATH invalid slot %d" % slot}
		if not ValleyExtendedSave._is_schema_ok(raw):
			return {"ok": false, "error": "GATH slot %d invalid schema_version or payload" % slot}
		var d: Dictionary = raw
		if bool(d.get("present", false)):
			if not (d.get("slot_ledger") is Dictionary):
				return {"ok": false, "error": "GATH slot %d slot_ledger must be a Dictionary" % slot}
			staged_slots[slot] = (d["slot_ledger"] as Dictionary).duplicate(true)
		return {"ok": true, "error": ""}


# ==============================================================================
# 6. LAIR Adapter — LairSim Shared + Per-Slot
# ==============================================================================
class LairAdapter extends RefCounted:
	var _session: Object
	var staged_shared: Dictionary = {}
	var staged_slots: Dictionary = {}

	func _init(session: Object) -> void:
		_session = session

	func save_chunk_tag() -> String:
		return "LAIR"

	func save_chunk_scope() -> String:
		return "mixed"

	func begin_staged_load() -> void:
		staged_shared = {}
		staged_slots = {}

	func clear_staged_load() -> void:
		staged_shared = {}
		staged_slots = {}

	func save_shared_dict() -> Dictionary:
		var out := {"schema_version": SCHEMA_VERSION}
		var lsim: Variant = _session.get(&"lair_sim")
		if lsim is LairSim:
			out["shared"] = (lsim as LairSim).save_shared_dict()
		else:
			var st_sh := ValleyExtendedSave._staged_of(_session, "lair_shared")
			if not st_sh.is_empty():
				out["shared"] = st_sh
		return out

	func to_dict(slot: int) -> Dictionary:
		var out := {"schema_version": SCHEMA_VERSION, "present": false}
		var lsim: Variant = _session.get(&"lair_sim")
		if lsim is LairSim:
			out["present"] = true
			out["slot_state"] = (lsim as LairSim).to_slot_save_dict(slot)
		else:
			var st_sl := ValleyExtendedSave._staged_of(_session, "lair_slots")
			if st_sl.has(slot) or st_sl.has(str(slot)):
				var row: Variant = st_sl.get(slot, st_sl.get(str(slot), {}))
				if row is Dictionary and not (row as Dictionary).is_empty():
					out["present"] = true
					out["slot_state"] = (row as Dictionary).duplicate(true)
		return out

	func load_shared_dict(raw: Variant) -> Dictionary:
		if not ValleyExtendedSave._is_schema_ok(raw):
			return {"ok": false, "error": "LAIR shared invalid schema_version or payload"}
		var d: Dictionary = raw
		if d.has("shared") and not (d["shared"] is Dictionary):
			return {"ok": false, "error": "LAIR.shared must be a Dictionary"}
		staged_shared = (d.get("shared", {}) as Dictionary).duplicate(true) if d.get("shared") is Dictionary else {}
		return {"ok": true, "error": ""}

	func from_dict(slot: int, raw: Variant) -> Dictionary:
		if slot < 0 or slot >= SaveGame.SHARED_SECTION:
			return {"ok": false, "error": "LAIR invalid slot %d" % slot}
		if not ValleyExtendedSave._is_schema_ok(raw):
			return {"ok": false, "error": "LAIR slot %d invalid schema_version or payload" % slot}
		var d: Dictionary = raw
		if bool(d.get("present", false)):
			if not (d.get("slot_state") is Dictionary):
				return {"ok": false, "error": "LAIR slot %d slot_state must be a Dictionary" % slot}
			staged_slots[slot] = (d["slot_state"] as Dictionary).duplicate(true)
		return {"ok": true, "error": ""}


# ==============================================================================
# 7. PLYR Extended Adapter — HardshipImprint + ClientPrefsStore + DataPacks
# ==============================================================================
class ExtPlayerAdapter extends RefCounted:
	var _session: Object
	var staged_slots: Dictionary = {}

	func _init(session: Object) -> void:
		_session = session

	func save_chunk_tag() -> String:
		return "PLYR"

	func begin_staged_load() -> void:
		staged_slots = {}

	func clear_staged_load() -> void:
		staged_slots = {}

	func to_dict(slot: int) -> Dictionary:
		var out := {"schema_version": SCHEMA_VERSION}
		var hard: Variant = _session.get(&"hardship_imprints_by_slot")
		if hard is Dictionary and (hard as Dictionary).get(slot) is Dictionary:
			out["hardship_imprint"] = ((hard as Dictionary)[slot] as Dictionary).duplicate(true)
		var ps: Variant = _session.get(&"prefs_store")
		if ps is ClientPrefsStore:
			out["client_prefs"] = (ps as ClientPrefsStore).to_dict(slot)
		else:
			var st_cp := ValleyExtendedSave._staged_of(_session, "client_prefs_slots")
			if st_cp.get(slot) is Dictionary:
				out["client_prefs"] = (st_cp[slot] as Dictionary).duplicate(true)
		var fp := DataPacks.fingerprint()
		if fp != "":
			out["data_packs_fingerprint"] = fp
		return out

	func from_dict(slot: int, raw: Variant) -> Dictionary:
		if slot < 0 or slot >= SaveGame.SHARED_SECTION:
			return {"ok": false, "error": "PLYR.ext invalid slot %d" % slot}
		if not ValleyExtendedSave._is_schema_ok(raw):
			return {"ok": false, "error": "PLYR.ext slot %d invalid schema_version or payload" % slot}
		var d: Dictionary = raw
		if d.has("hardship_imprint") and not (d["hardship_imprint"] is Dictionary):
			return {"ok": false, "error": "PLYR.ext slot %d hardship_imprint must be a Dictionary" % slot}
		if d.has("client_prefs") and not (d["client_prefs"] is Dictionary):
			return {"ok": false, "error": "PLYR.ext slot %d client_prefs must be a Dictionary" % slot}
		if d.has("data_packs_fingerprint") and not (d["data_packs_fingerprint"] is String):
			return {"ok": false, "error": "PLYR.ext slot %d data_packs_fingerprint must be a String" % slot}
		staged_slots[slot] = d.duplicate(true)
		return {"ok": true, "error": ""}

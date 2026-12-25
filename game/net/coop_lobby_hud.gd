class_name CoopLobbyHud
extends PanelContainer
## Live `UiSkin`-themed upright Co-op Lobby & Lockstep Sync Telemetry HUD
## (`docs/MULTIPLAYER_READY.md`, `docs/UI_STYLE.md` §1-§4).
##
## Displays:
##   - Session header, world seed/date, lockstep tick & live SHA-256 sync badge (`✓ IN SYNC` / `⚠ RESYNCING`)
##   - Host & Peer slots (`0..3`) with culture tag, ready state, RTT/jitter/drop stats, and per-slot SHA-256
##   - Aggregate bandwidth budget meter + wire security & recovery telemetry
##   - Invite code readout and ready/invite/sync controls (signal-driven, ZERO raw keys, ZERO player singletons)
##
## Works cleanly with `"neutral"` and any culture skin via `UiSkin.build_theme()`.

signal invite_requested(invite_code: String)
signal ready_toggled(slot: int, is_ready: bool)
signal resync_requested(slot: int)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const PlayerWords := preload("res://ui/kit/player_words.gd")
const MAX_SLOTS := 4
const SYNC_BADGE_OK := "✓ IN SYNC"
const SYNC_BADGE_RESYNC := "⚠ RESYNCING"
const SYNC_BADGE_XFER := "⟳ SNAPSHOT SYNC"

var skin_id: String = "neutral"
var viewport_h: int = 900
var text_scale: float = 1.0
var viewing_slot: int = 0
var local_ready: bool = true

var _skin_spec: Dictionary = {}
var _sync_badge_lbl: Label = null
var _world_sub_lbl: Label = null
var _digest_lbl: Label = null
var _invite_lbl: Label = null
var _bw_label: Label = null
var _bw_bar: ProgressBar = null
var _security_lbl: Label = null
var _ready_btn: Button = null
var _invite_btn: Button = null
var _resync_btn: Button = null
var _slot_widgets: Array[Dictionary] = []
var _last_telemetry: Dictionary = {}


func _init(p_skin_id: String = "neutral", p_viewport_h: int = 900, p_text_scale: float = 1.0, p_viewing_slot: int = 0) -> void:
	skin_id = p_skin_id
	viewport_h = p_viewport_h
	text_scale = p_text_scale
	viewing_slot = p_viewing_slot
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	apply_skin(skin_id, viewport_h, text_scale)
	_build_ui()


func apply_skin(p_skin_id: String = "neutral", p_viewport_h: int = 900, p_text_scale: float = 1.0) -> void:
	skin_id = p_skin_id
	viewport_h = p_viewport_h
	text_scale = p_text_scale
	_skin_spec = UiSkin.get_skin_spec(skin_id)
	theme = UiSkin.build_theme(skin_id, text_scale, viewport_h)


func _status_color(sync_state: String) -> Color:
	var ground: Color = _skin_spec.get("ground_color", Color.html("#16110c"))
	var is_dark := UiSkin.relative_luminance(ground) < 0.25
	match sync_state:
		"SYNCED":
			return Color.html("#7fd99a") if is_dark else Color.html("#1b5e32")
		"RESYNCING", "DESYNCED":
			return Color.html("#f2b66d") if is_dark else Color.html("#8c3b10")
		"SNAPSHOT_XFER":
			return Color.html("#88c8f0") if is_dark else Color.html("#1d4e78")
		_:
			return _skin_spec.get("muted_ink_color", Color.html("#c4b69e"))


func _build_ui() -> void:
	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 8)
	root_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(root_v)

	# Top kicker + sync badge row
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 12)
	root_v.add_child(top_row)

	var kicker := Label.new()
	kicker.text = ScreenWords.w("screen.coop.kicker")
	kicker.theme_type_variation = "SectionLabel"
	kicker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(kicker)

	_sync_badge_lbl = Label.new()
	_sync_badge_lbl.text = SYNC_BADGE_OK
	_sync_badge_lbl.theme_type_variation = "SectionLabel"
	_sync_badge_lbl.add_theme_font_size_override("font_size", 14)
	_sync_badge_lbl.add_theme_color_override("font_color", _status_color("SYNCED"))
	top_row.add_child(_sync_badge_lbl)

	# Title + world subtitle
	var title := Label.new()
	title.text = ScreenWords.w("coop.lobby_hud.shared_realm_ledger")
	title.theme_type_variation = "TitleLabel"
	title.add_theme_font_size_override("font_size", 28)
	root_v.add_child(title)

	_world_sub_lbl = Label.new()
	_world_sub_lbl.text = ScreenWords.w("coop.lobby_hud.lockstep_tick_0_chronicle_year")
	_world_sub_lbl.theme_type_variation = "SubtitleLabel"
	root_v.add_child(_world_sub_lbl)

	_digest_lbl = Label.new()
	_digest_lbl.text = ScreenWords.w("coop.lobby_hud.sha_256_chronicle")
	_digest_lbl.add_theme_font_size_override("font_size", 14)
	_digest_lbl.add_theme_color_override("font_color", _skin_spec.get("muted_ink_color", Color.html("#c4b69e")))
	root_v.add_child(_digest_lbl)

	root_v.add_child(HSeparator.new())

	# Peer slots (0..3)
	var slots_hdr := Label.new()
	slots_hdr.text = ScreenWords.w("screen.coop.seats_header")
	slots_hdr.theme_type_variation = "SectionLabel"
	root_v.add_child(slots_hdr)

	var slots_box := VBoxContainer.new()
	slots_box.add_theme_constant_override("separation", 10)
	slots_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(slots_box)

	_slot_widgets.clear()
	for s in MAX_SLOTS:
		var card := PanelContainer.new()
		card.theme_type_variation = "InnerRecessPanel"
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		slots_box.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 5)
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(cv)

		var r1 := HBoxContainer.new()
		r1.add_theme_constant_override("separation", 8)
		cv.add_child(r1)

		var name_lbl := Label.new()
		name_lbl.text = ScreenWords.w("screen.coop.seat_open", {"seat": ScreenWords.seat(s)})
		name_lbl.add_theme_font_size_override("font_size", 16)
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r1.add_child(name_lbl)

		var ready_lbl := Label.new()
		ready_lbl.text = ScreenWords.w("coop.lobby_hud.open")
		ready_lbl.theme_type_variation = "SectionLabel"
		ready_lbl.add_theme_font_size_override("font_size", 11)
		r1.add_child(ready_lbl)

		var badge_lbl := Label.new()
		badge_lbl.text = "—"
		badge_lbl.theme_type_variation = "SectionLabel"
		badge_lbl.add_theme_font_size_override("font_size", 12)
		r1.add_child(badge_lbl)

		var r2 := HBoxContainer.new()
		r2.add_theme_constant_override("separation", 10)
		cv.add_child(r2)

		var net_lbl := Label.new()
		net_lbl.text = ScreenWords.w("coop.lobby_hud.rtt_0_ms_jitter_0_ms_drop_0_0")
		net_lbl.add_theme_font_size_override("font_size", 14)
		net_lbl.add_theme_color_override("font_color", _skin_spec.get("muted_ink_color", Color.html("#c4b69e")))
		net_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r2.add_child(net_lbl)

		var bw_pb := ProgressBar.new()
		bw_pb.min_value = 0.0
		bw_pb.max_value = 100.0
		bw_pb.value = 0.0
		bw_pb.show_percentage = false
		bw_pb.custom_minimum_size = Vector2(116, 11)
		bw_pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r2.add_child(bw_pb)

		var r3 := Label.new()
		r3.text = ScreenWords.w("coop.lobby_hud.entity_deeds_0_notices_0")
		r3.add_theme_font_size_override("font_size", 13)
		r3.add_theme_color_override("font_color", _skin_spec.get("muted_ink_color", Color.html("#c4b69e")))
		cv.add_child(r3)

		_slot_widgets.append({
			"card": card,
			"name_lbl": name_lbl,
			"ready_lbl": ready_lbl,
			"badge_lbl": badge_lbl,
			"net_lbl": net_lbl,
			"detail_lbl": r3,
			"bw_bar": bw_pb,
		})

	root_v.add_child(HSeparator.new())

	# Bandwidth budget + security telemetry block
	var bw_row := HBoxContainer.new()
	bw_row.add_theme_constant_override("separation", 10)
	root_v.add_child(bw_row)

	_bw_label = Label.new()
	_bw_label.text = ScreenWords.w("coop.lobby_hud.bandwidth_budget_0_0_64_0_kb_s")
	_bw_label.theme_type_variation = "SectionLabel"
	_bw_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bw_row.add_child(_bw_label)

	_bw_bar = ProgressBar.new()
	_bw_bar.min_value = 0.0
	_bw_bar.max_value = 100.0
	_bw_bar.value = 0.0
	_bw_bar.show_percentage = false
	_bw_bar.custom_minimum_size = Vector2(180, 12)
	_bw_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bw_row.add_child(_bw_bar)

	_security_lbl = Label.new()
	_security_lbl.text = ScreenWords.w("screen.coop.security", {"hostile": 0, "spoofs": 0, "resyncs": 0, "snapshots": 0})
	_security_lbl.add_theme_font_size_override("font_size", 13)
	_security_lbl.add_theme_color_override("font_color", _skin_spec.get("muted_ink_color", Color.html("#c4b69e")))
	root_v.add_child(_security_lbl)

	# Invite & Ready controls row
	var ctrl_row := HBoxContainer.new()
	ctrl_row.add_theme_constant_override("separation", 10)
	root_v.add_child(ctrl_row)

	_invite_lbl = Label.new()
	_invite_lbl.text = ScreenWords.w("coop.lobby_hud.invite_rlm_00000000")
	_invite_lbl.theme_type_variation = "SectionLabel"
	_invite_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ctrl_row.add_child(_invite_lbl)

	_invite_btn = Button.new()
	_invite_btn.text = ScreenWords.w("coop.lobby_hud.copy_invite")
	_invite_btn.pressed.connect(_on_invite_pressed)
	ctrl_row.add_child(_invite_btn)

	_ready_btn = Button.new()
	_ready_btn.text = ScreenWords.w("coop.lobby_hud.ready")
	_ready_btn.theme_type_variation = "PrimaryButton"
	_ready_btn.pressed.connect(_on_ready_pressed)
	ctrl_row.add_child(_ready_btn)

	_resync_btn = Button.new()
	_resync_btn.text = ScreenWords.w("coop.lobby_hud.verify_sync")
	_resync_btn.pressed.connect(_on_resync_pressed)
	ctrl_row.add_child(_resync_btn)


func _on_invite_pressed() -> void:
	invite_requested.emit(String(_last_telemetry.get("invite_code", "")))


func _on_ready_pressed() -> void:
	local_ready = not local_ready
	_ready_btn.text = ScreenWords.w("coop.lobby_hud.ready") if local_ready else ScreenWords.w("coop.lobby_hud.mark_ready")
	ready_toggled.emit(viewing_slot, local_ready)


func _on_resync_pressed() -> void:
	resync_requested.emit(viewing_slot)


## Refreshes all lobby slot cards, sync badges, RTT/jitter/drop metrics, and bandwidth bars from Host telemetry.
func update_from_telemetry(telemetry: Dictionary) -> void:
	_last_telemetry = telemetry.duplicate(true)
	var tick := int(telemetry.get("coop_tick", 0))
	var cdate := String(telemetry.get("chronicle_date", ""))
	var full_sha := String(telemetry.get("state_digest", ""))
	var chash := String(telemetry.get("chronicle_hash", ""))
	var invite := String(telemetry.get("invite_code", "RLM-00000000"))
	var all_synced := bool(telemetry.get("all_synced", true))
	var slots: Array = telemetry.get("slots", [])

	var active_count := 0
	var any_xfer := false
	for s_v in slots:
		if s_v is Dictionary and bool((s_v as Dictionary).get("occupied", false)):
			active_count += 1
			if String((s_v as Dictionary).get("sync_state", "")) == "SNAPSHOT_XFER":
				any_xfer = true

	if all_synced:
		_sync_badge_lbl.text = SYNC_BADGE_OK
		_sync_badge_lbl.add_theme_color_override("font_color", _status_color("SYNCED"))
	elif any_xfer:
		_sync_badge_lbl.text = SYNC_BADGE_XFER
		_sync_badge_lbl.add_theme_color_override("font_color", _status_color("SNAPSHOT_XFER"))
	else:
		_sync_badge_lbl.text = SYNC_BADGE_RESYNC
		_sync_badge_lbl.add_theme_color_override("font_color", _status_color("RESYNCING"))

	var date_part := (" · " + cdate) if cdate != "" else ""
	_world_sub_lbl.text = ScreenWords.w("coop.lobby_hud.lockstep_tick_active_slots_cmds", {"tick": tick, "date_part": date_part, "active_count": int(active_count), "max_slots": int(MAX_SLOTS), "total_commands_appli": int(telemetry.get("total_commands_applied", 0)), "total_deeds_applied": int(telemetry.get("total_deeds_applied", 0))})
	_digest_lbl.text = ScreenWords.w("coop.lobby_hud.world_sha_256_chronicle", {"full_sha": full_sha.substr(0, 16) if full_sha.length() >= 16 else "—", "chash": chash if chash != "" else "—"})
	_invite_lbl.text = ScreenWords.w("coop.lobby_hud.invite", {"invite": invite})

	for i in mini(MAX_SLOTS, _slot_widgets.size()):
		var w: Dictionary = _slot_widgets[i]
		var rec: Dictionary = slots[i] if i < slots.size() else {"occupied": false, "slot": i}
		var occ := bool(rec.get("occupied", false))
		var name_lbl: Label = w["name_lbl"]
		var ready_lbl: Label = w["ready_lbl"]
		var badge_lbl: Label = w["badge_lbl"]
		var net_lbl: Label = w["net_lbl"]
		var detail_lbl: Label = w["detail_lbl"]
		var bw_pb: ProgressBar = w["bw_bar"]

		if not occ:
			name_lbl.text = ScreenWords.w("screen.coop.seat_open", {"seat": ScreenWords.seat(i)})
			ready_lbl.text = ScreenWords.w("coop.lobby_hud.open")
			badge_lbl.text = ScreenWords.w("coop.lobby_hud.waiting")
			badge_lbl.add_theme_color_override("font_color", _status_color("OPEN"))
			net_lbl.text = ScreenWords.w("screen.coop.invite")
			detail_lbl.text = ScreenWords.w("screen.coop.waiting")
			bw_pb.value = 0.0
			continue

		var is_h := bool(rec.get("is_host", false))
		var role_tag := ScreenWords.w("screen.coop.role_host") if is_h else (ScreenWords.w("screen.coop.role_late") if String(rec.get("joined_mode", "")) == "late_snapshot" else ScreenWords.w("screen.coop.role_guest"))
		var cult := String(rec.get("culture", "neutral")).capitalize()
		name_lbl.text = ScreenWords.w("screen.coop.seat_taken", {"seat": ScreenWords.seat(i),
			"name": PlayerWords.name_for(i, String(rec.get("display_name", ""))), "role": role_tag, "people": cult})
		ready_lbl.text = ScreenWords.w("coop.lobby_hud.ready_2") if bool(rec.get("ready", false)) else ScreenWords.w("coop.lobby_hud.not_ready")

		var st := String(rec.get("sync_state", "SYNCED"))
		if st == "SYNCED":
			badge_lbl.text = SYNC_BADGE_OK
		elif st == "SNAPSHOT_XFER":
			badge_lbl.text = SYNC_BADGE_XFER
		else:
			badge_lbl.text = SYNC_BADGE_RESYNC
		badge_lbl.add_theme_color_override("font_color", _status_color(st))

		var rtt := int(rec.get("rtt_ms", 0))
		var jit := int(rec.get("jitter_ms", 0))
		var drop_pm := int(rec.get("drop_permille", 0))
		var sha_s := String(rec.get("digest_short", ""))
		var tx_kb := float(int(rec.get("tx_bps", 0)) + int(rec.get("rx_bps", 0))) / 1024.0
		var steady_budget_kb := 8.0
		net_lbl.text = ScreenWords.w("coop.lobby_hud.rtt_ms_jit_ms_drop_kb_s", {"rtt": rtt, "jit": jit, "drop_pm": int(drop_pm / 10), "drop_pm2": int(drop_pm % 10), "tx_kb": "%.1f" % [tx_kb], "sha_s": sha_s if sha_s != "" else "—"})
		var pid_hex := String(rec.get("person_id_hex", ""))
		var pid_short := pid_hex.substr(0, 4) + "…" + pid_hex.substr(12, 4) if pid_hex.length() == 16 else "—"
		detail_lbl.text = ScreenWords.w("coop.lobby_hud.person_ack_tick_deeds_notices", {"pid_short": pid_short, "last_acked_tick": int(rec.get("last_acked_tick", 0)), "deeds_done": int(rec.get("deeds_done", 0)), "notices_pushed": int(rec.get("notices_pushed", 0)), "resync_count": int(rec.get("resync_count", 0))})
		bw_pb.value = clampf((tx_kb / steady_budget_kb) * 100.0, 4.0 if tx_kb > 0.0 else 0.0, 100.0)

	var net_tel: Dictionary = telemetry.get("transport", {})
	var total_bps := int(net_tel.get("total_tx_bps", 0)) + int(net_tel.get("total_rx_bps", 0))
	var total_kb := float(total_bps) / 1024.0
	var cap_kb := 32.0
	_bw_label.text = ScreenWords.w("coop.lobby_hud.wire_bandwidth_kb_s_drops", {"total_kb": "%.1f" % [total_kb], "cap_kb": "%.0f" % [cap_kb], "total_dropped": int(net_tel.get("total_dropped", 0)), "total_retransmitted": int(net_tel.get("total_retransmitted", 0)), "total_reordered": int(net_tel.get("total_reordered", 0))})
	_bw_bar.value = clampf((total_kb / cap_kb) * 100.0, 2.0 if total_kb > 0.0 else 0.0, 100.0)

	_security_lbl.text = ScreenWords.w("screen.coop.security", {
		"hostile": int(telemetry.get("hostile_packets_rejected", 0)),
		"spoofs": int(telemetry.get("spoof_attempts_blocked", 0)),
		"resyncs": int(telemetry.get("desync_reports_count", 0)),
		"snapshots": int(telemetry.get("snapshots_sent", 0)),
	})


func current_sync_badge_text() -> String:
	return _sync_badge_lbl.text if _sync_badge_lbl != null else ""


func is_upright_text_enforced() -> bool:
	return is_zero_approx(rotation)

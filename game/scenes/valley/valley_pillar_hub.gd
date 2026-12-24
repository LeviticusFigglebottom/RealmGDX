class_name ValleyPillarHub
extends Node3D
const ScreenWords := preload("res://ui/kit/screen_words.gd")
const _KeyCapKit = preload("res://ui/kit/ui_keycap.gd")
## Walkable Living-World Guild & Civic Notice Waystones / Steward Shrines inside LivingValley.
##
## Places 5 grounded, reachable architectural Waystones around the open Village Green plaza:
##   1. Grand Guild Hall Notice-Post       -> Chapter VIII (Craftworks & Arts)
##   2. Cathedral & Civic Works Board      -> Chapter IX   (Civic & Livelihoods)
##   3. Admiralty & Caravan Wayfarer Post  -> Chapter X    (Wayfaring, Seas & Almanac)
##   4. Royal Assize & Exchequer Pillar    -> Chapter VII  (Institutions & Realms)
##   5. Apothecary, Bathhouse & Physick    -> Chapter IX   (Civic & Livelihoods: Medicine & Wellness)
##
## Interacting via canonical `interact` InputMap action (ZERO raw KEY_* / MOUSE_BUTTON_*):
##   - Queries live cross-pillar simulator telemetry via WorldHudOrchestrator / DevConsole
##   - Surfaces a live status notice into NoticeFeed & NoticeToastBar
##   - Dispatches real on-disk .mp3 foley via WorldAudioBridge / SoundBank (headless mute safe)
##   - Discovers featured Codex lore for `player_slot` and opens the matching WorldCodex chapter
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO leaked orphan nodes.

signal waystone_interacted(slot: int, waystone_id: String, receipt: Dictionary)

const INTERACT_RADIUS_M := 3.8

const WAYSTONE_SPECS: Array[Dictionary] = [
	{
		"id": "grand_guild_post",
		"title": "valley.pillar_hub.grand_guild_hall_notice_post",
		"short_label": "valley.pillar_hub.guild_hall_post",
		"chapter": "craftworks",
		"kind_filter": "horology",
		"pillars": ["horology", "armoury", "goldsmiths", "ceramics", "luthiers"],
		"voxel": Vector3i(336, 37, 338),
		"accent_hex": "#d69b3a",
		"roof_hex": "#5e3d24",
		"motto": "valley.pillar_hub.cut_for_the_crafts_of_the_town",
		"read": "valley.pillar_hub.you_read_the_guild_waystone",
	},
	{
		"id": "civic_cathedral_board",
		"title": "valley.pillar_hub.cathedral_civic_works_board",
		"short_label": "valley.pillar_hub.cathedral_works",
		"chapter": "livelihoods",
		"kind_filter": "civic_faith",
		"pillars": ["cathedrals", "universities", "monasteries", "mills", "polders"],
		"voxel": Vector3i(432, 37, 338),
		"accent_hex": "#5f8fc4",
		"roof_hex": "#3d4c63",
		"motto": "valley.pillar_hub.cut_for_the_great_works",
		"read": "valley.pillar_hub.you_read_the_abbey_waystone",
	},
	{
		"id": "admiralty_wayfarer_post",
		"title": "valley.pillar_hub.admiralty_caravan_wayfarer_post",
		"short_label": "valley.pillar_hub.admiralty_roads",
		"chapter": "almanac",
		"kind_filter": "wayfaring",
		"pillars": ["shipyards", "postroads", "canals", "caravanserais", "beacons"],
		"voxel": Vector3i(444, 37, 418),
		"accent_hex": "#4ca39b",
		"roof_hex": "#2f5756",
		"motto": "valley.pillar_hub.cut_for_everyone_on_the_way",
		"read": "valley.pillar_hub.you_read_the_wayfarers_waystone",
	},
	{
		"id": "assize_exchequer_pillar",
		"title": "valley.pillar_hub.royal_assize_exchequer_pillar",
		"short_label": "valley.pillar_hub.assize_exchequer",
		"chapter": "institutions",
		"kind_filter": "all",
		"pillars": ["judiciary", "mint", "cadastral", "dynasties", "guilds"],
		"voxel": Vector3i(324, 37, 418),
		"accent_hex": "#c44b45",
		"roof_hex": "#5a2826",
		"motto": "valley.pillar_hub.cut_for_law_and_coin_the_assize",
		"read": "valley.pillar_hub.you_read_the_assize_waystone",
	},
	{
		"id": "apothecary_physick_post",
		"title": "valley.pillar_hub.apothecary_bathhouse_physick",
		"short_label": "valley.pillar_hub.apothecary_baths",
		"chapter": "livelihoods",
		"kind_filter": "medicine",
		"pillars": ["medicine", "bathhouses", "apiaries", "orangeries", "viticulture"],
		"voxel": Vector3i(398, 37, 282),
		"accent_hex": "#5fa664",
		"roof_hex": "#2f5434",
		"motto": "valley.pillar_hub.cut_for_the_sick_and_the_well",
		"read": "valley.pillar_hub.you_read_the_physick_waystone",
	},
]

var _waystones: Array[Dictionary] = []
var _by_id: Dictionary = {}
var _visual_nodes: Array[Node3D] = []
var _interaction_counts: Dictionary = {}   # waystone_id -> int
## The waystone speaks through the shared right-side interaction card; the codex opens only if the player asks.
var _presenter: InteractionCardPresenter = null
var _card_ws_id: String = ""
var _card_orchestrator: WorldHudOrchestrator = null
## P5: the exchequer waystone's deeds office (ValleyManor) needs the session and the slot the card speaks to.
const DEEDS_WAYSTONE := "assize_exchequer_pillar"
var _card_session: ValleySession = null
var _card_slot: int = 0


func _ready() -> void:
	name = "ValleyPillarHub"


func _exit_tree() -> void:
	teardown()


## Clears all procedural waystone nodes cleanly with ZERO leaked orphan nodes.
func teardown() -> void:
	for n: Node3D in _visual_nodes:
		if is_instance_valid(n):
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()
	_visual_nodes.clear()
	for ch in get_children():
		remove_child(ch)
		ch.free()
	_presenter = null
	_card_ws_id = ""
	_card_orchestrator = null
	_waystones.clear()
	_by_id.clear()


## Grounds and mounts all 5 Living-World Guild & Civic Waystones on `world`'s Village Green.
func build_waystones(world: ValleyWorld, build_visuals: bool = true) -> Array[Dictionary]:
	teardown()
	if world == null:
		return []

	for spec: Dictionary in ScreenWords.said(WAYSTONE_SPECS):
		var vox: Vector3i = spec["voxel"] as Vector3i
		var g_info := ValleyGround.grounded_voxel(world, vox)
		var grounded_vox: Vector3i = g_info["voxel"] as Vector3i
		var wpos: Vector3 = g_info["world_pos"] as Vector3
		var rec: Dictionary = {
			"id": String(spec["id"]),
			"title": String(spec["title"]),
			"short_label": String(spec["short_label"]),
			"chapter": String(spec["chapter"]),
			"kind_filter": String(spec["kind_filter"]),
			"pillars": (spec["pillars"] as Array).duplicate(),
			"voxel": grounded_vox,
			"world_pos": wpos,
			"accent_hex": String(spec["accent_hex"]),
			"roof_hex": String(spec["roof_hex"]),
			"motto": String(spec["motto"]),
			"read": String(spec["read"]),
			"grounded": wpos.is_finite(),
			"kiosk_pos": wpos,   # where the legacy kiosk stands; `world_pos` moves onto the waystone's stone
		}
		_waystones.append(rec)
		_by_id[String(rec["id"])] = rec

		if build_visuals:
			var ws_root := _build_waystone_mesh(rec)
			add_child(ws_root)
			_visual_nodes.append(ws_root)

	# polish-r4 (Q5): in the default game the waystones stand on grounded standing stones, not kiosks.
	ValleyWaystoneStones.mount(get_parent(), self, world)
	return list_waystones()


## Moves a waystone's record onto its standing stone (ValleyWaystoneStones): `pos` its ground origin, `use` the
## ground before its face. Grounded by construction (the stone is set on the lowest ground under it).
func set_waystone_ground(ws_id: String, pos: Vector3, use: Vector3) -> void:
	var rec: Dictionary = _by_id.get(ws_id, {})
	if rec.is_empty() or not pos.is_finite():
		return
	rec["world_pos"] = pos
	rec["use_pos"] = use
	rec["grounded"] = true
	rec["on_stone"] = true


func _build_waystone_mesh(rec: Dictionary) -> Node3D:
	var root_n := Node3D.new()
	root_n.name = "Waystone_%s" % String(rec["id"])
	root_n.position = rec["world_pos"] as Vector3

	var accent_col := Color.html(String(rec["accent_hex"]))
	var roof_col := Color.html(String(rec["roof_hex"]))

	var mat_stone := StandardMaterial3D.new()
	mat_stone.albedo_color = Color(0.56, 0.53, 0.48)
	mat_stone.roughness = 0.92

	var mat_timber := StandardMaterial3D.new()
	mat_timber.albedo_color = Color(0.36, 0.24, 0.14)
	mat_timber.roughness = 0.88

	var mat_parchment := StandardMaterial3D.new()
	mat_parchment.albedo_color = Color(0.89, 0.82, 0.67)
	mat_parchment.roughness = 0.90

	var mat_roof := StandardMaterial3D.new()
	mat_roof.albedo_color = roof_col
	mat_roof.roughness = 0.84

	var mat_crest := StandardMaterial3D.new()
	mat_crest.albedo_color = accent_col
	mat_crest.metallic = 0.35
	mat_crest.roughness = 0.35

	var mat_lantern := StandardMaterial3D.new()
	mat_lantern.albedo_color = accent_col.lightened(0.35)
	mat_lantern.emission_enabled = true
	mat_lantern.emission = accent_col.lightened(0.25)
	mat_lantern.emission_energy_multiplier = 1.85

	# 1. Stepped ashlar stone plinth (flush with ground y=0)
	var base_m := MeshInstance3D.new()
	var base_box := BoxMesh.new()
	base_box.size = Vector3(1.06, 0.24, 1.06)
	base_m.mesh = base_box
	base_m.material_override = mat_stone
	base_m.position = Vector3(0.0, 0.12, 0.0)
	root_n.add_child(base_m)

	var step_m := MeshInstance3D.new()
	var step_box := BoxMesh.new()
	step_box.size = Vector3(0.76, 0.34, 0.76)
	step_m.mesh = step_box
	step_m.material_override = mat_stone
	step_m.position = Vector3(0.0, 0.41, 0.0)
	root_n.add_child(step_m)

	# 2. Carved oak steward post + framed notice-board backing
	var post_m := MeshInstance3D.new()
	var post_box := BoxMesh.new()
	post_box.size = Vector3(0.22, 1.86, 0.22)
	post_m.mesh = post_box
	post_m.material_override = mat_timber
	post_m.position = Vector3(0.0, 1.48, 0.0)
	root_n.add_child(post_m)

	var frame_m := MeshInstance3D.new()
	var frame_box := BoxMesh.new()
	frame_box.size = Vector3(1.16, 0.86, 0.16)
	frame_m.mesh = frame_box
	frame_m.material_override = mat_timber
	frame_m.position = Vector3(0.0, 1.56, 0.0)
	root_n.add_child(frame_m)

	var board_m := MeshInstance3D.new()
	var board_box := BoxMesh.new()
	board_box.size = Vector3(0.98, 0.68, 0.19)
	board_m.mesh = board_box
	board_m.material_override = mat_parchment
	board_m.position = Vector3(0.0, 1.56, 0.0)
	root_n.add_child(board_m)

	# Heraldic brass/crest banner trim bar
	var crest_m := MeshInstance3D.new()
	var crest_box := BoxMesh.new()
	crest_box.size = Vector3(1.06, 0.12, 0.22)
	crest_m.mesh = crest_box
	crest_m.material_override = mat_crest
	crest_m.position = Vector3(0.0, 1.94, 0.0)
	root_n.add_child(crest_m)

	# 3. Gabled timber shingle canopy protecting the notices
	var canopy_m := MeshInstance3D.new()
	var canopy_box := BoxMesh.new()
	canopy_box.size = Vector3(1.42, 0.18, 0.68)
	canopy_m.mesh = canopy_box
	canopy_m.material_override = mat_roof
	canopy_m.position = Vector3(0.0, 2.16, 0.0)
	root_n.add_child(canopy_m)

	# 4. Glowing lantern finial beacon
	var lantern_m := MeshInstance3D.new()
	var lantern_box := BoxMesh.new()
	lantern_box.size = Vector3(0.24, 0.30, 0.24)
	lantern_m.mesh = lantern_box
	lantern_m.material_override = mat_lantern
	lantern_m.position = Vector3(0.0, 2.46, 0.0)
	root_n.add_child(lantern_m)

	if DisplayServer.get_name() != "headless":
		var glow_light := OmniLight3D.new()
		glow_light.light_color = accent_col.lightened(0.35)
		glow_light.light_energy = 1.15
		glow_light.omni_range = 4.2
		glow_light.shadow_enabled = false
		glow_light.position = Vector3(0.0, 2.48, 0.0)
		root_n.add_child(glow_light)

		var lbl := Label3D.new()
		lbl.name = "ProximityBillboard"
		InputPrompt.live(lbl, ScreenWords.raw("valley.pillar_hub.read_notices", {"short_label": String(rec["short_label"])}))
		lbl.font_size = 28
		lbl.pixel_size = 0.0042
		lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		lbl.modulate = Color(0.98, 0.94, 0.84)
		lbl.outline_modulate = Color(0.08, 0.06, 0.04, 0.92)
		lbl.outline_size = 6
		lbl.position = Vector3(0.0, 2.72, 0.0)
		lbl.visible = false
		root_n.add_child(lbl)

	return root_n


## Keeps all 3D waystone billboards hidden by default; only reveals one when within <= 3.0m and faced.
func update_proximity_labels(player_pos: Vector3, player_forward: Vector3 = Vector3.ZERO, max_dist_m: float = 3.0) -> void:
	var has_fwd := player_forward.length_squared() > 0.001
	var fwd_xz := Vector2(player_forward.x, player_forward.z).normalized() if has_fwd else Vector2.ZERO
	for n: Node3D in _visual_nodes:
		if not is_instance_valid(n):
			continue
		var lbl := n.get_node_or_null("ProximityBillboard") as Label3D
		if lbl == null:
			continue
		if not player_pos.is_finite():
			lbl.visible = false
			continue
		var delta := Vector2(n.position.x - player_pos.x, n.position.z - player_pos.z)
		var dist := delta.length()
		var facing := true
		if has_fwd and dist > 0.05:
			facing = fwd_xz.dot(delta / dist) >= 0.35
		lbl.visible = (dist <= max_dist_m) and facing


func list_waystones() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for ws: Dictionary in _waystones:
		out.append(ws.duplicate(true))
	return out


func waystone_count() -> int:
	return _waystones.size()


func get_waystone(ws_id: String) -> Dictionary:
	var key := ws_id.strip_edges().to_lower()
	if not _by_id.has(key):
		return {}
	return (_by_id[key] as Dictionary).duplicate(true)


## Finds the nearest walkable Guild/Civic Waystone within `max_dist_m` (meters) of `world_pos`.
func find_nearest_waystone(world_pos: Vector3, max_dist_m: float = INTERACT_RADIUS_M) -> Dictionary:
	if not world_pos.is_finite():
		return {}
	var best: Dictionary = {}
	var best_d := max_dist_m
	for ws: Dictionary in _waystones:
		var wp: Vector3 = ws["world_pos"] as Vector3
		var d := Vector2(world_pos.x - wp.x, world_pos.z - wp.z).length()
		if d <= best_d:
			best_d = d
			best = ws.duplicate(true)
			best["distance_m"] = d
	return best


## Executes a grounded player interaction with a Guild/Civic Waystone:
##   1. Queries live cross-pillar simulator status via WorldHudOrchestrator / DevConsole
##   2. Dispatches real on-disk .mp3 foley via WorldAudioBridge (preserving headless mute)
##   3. Surfaces live status into NoticeFeed & NoticeToastBar
##   4. Discovers featured WorldCodex entries for `slot` and opens the matching Codex chapter!
func interact_waystone(
	ws_id: String,
	slot: int,
	orchestrator: WorldHudOrchestrator,
	session: ValleySession,
	audio_bridge: WorldAudioBridge = null,
	open_codex_overlay: bool = false,
	show_card: bool = true
) -> Dictionary:
	var ws := get_waystone(ws_id)
	if ws.is_empty():
		return {"ok": false, "error": "unknown waystone '%s'" % ws_id}

	var title := String(ws["title"])
	var chapter_id := String(ws["chapter"])
	var pillars: Array = ws.get("pillars", []) as Array
	var pillar_reports: Array[Dictionary] = []

	if orchestrator != null and orchestrator.dev_console != null:
		for i in mini(2, pillars.size()):
			var pid := String(pillars[i])
			if OutOfPlay.pillar_hidden(pid):
				continue   # no player meets it (data/ui/out_of_play.json): the stone says its motto instead
			var insp := orchestrator.dev_console.inspect_subsystem(pid)
			if bool(insp.get("ok", false)):
				var pdata: Dictionary = insp.get("data", {}) as Dictionary
				var ptitle := String(pdata.get("title", pid.capitalize()))
				var phash := String(pdata.get("state_hash", "")).substr(0, 8)
				pillar_reports.append({
					"id": pid,
					"title": ptitle,
					"state_hash": String(pdata.get("state_hash", "")),
				})

	# One short line for the toast and the notice; what the stone says is on its card (QA audit 2: ten names in a toast).
	var status_line := String(ws["read"])

	# 1. Dispatch real on-disk .mp3 UI foley (headless mute preserved)
	var audio_receipt: Dictionary = {}
	var was_muted := AudioServer.is_bus_mute(0)
	if audio_bridge != null and is_instance_valid(audio_bridge):
		audio_receipt = audio_bridge.on_ui_event(&"notice", slot)
	elif orchestrator != null:
		audio_receipt = orchestrator.play_ui_foley(&"notice")
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)

	# 2. Surface live cross-pillar notice into canonical NoticeFeed & poll NoticeToastBar
	var notice_res: Dictionary = {"ok": false}
	if session != null and session.notice_feed != null:
		if not session.notice_feed.has_slot(slot):
			session.notice_feed.register_slot(slot)
		var cur_tick := int(session.chronicle.call(&"get_tick")) if (session.chronicle != null and session.chronicle.has_method(&"get_tick")) else 1440
		notice_res = session.notice_feed.push_event(slot, "TechniqueLearned", {
			"tick": cur_tick,
			"settlement_id": session.active_settlement_id,
			"player_settlement_id": session.active_settlement_id,
			"in_settlement": true,
			"is_actor": true,
			"toast_when_override": true,
			"text": status_line,
		})
		if orchestrator != null and orchestrator.notice_toast_bar != null:
			orchestrator.notice_toast_bar.poll(cur_tick * 1000 + int(_interaction_counts.get(ws_id, 0)) * 5000)

	# 3. Discover featured WorldCodex chapter entries for `slot` & open matching Codex chapter
	var discovered_count := 0
	var codex_res: Dictionary = {"ok": false}
	if orchestrator != null:
		var cm := orchestrator.ensure_codex_model()
		if cm != null:
			cm.register_slot(slot)
			var cids := cm.get_chapter_entry_ids(chapter_id)
			var to_disc: Array[String] = []
			for idx in mini(3, cids.size()):
				to_disc.append(cids[idx])
			if not to_disc.is_empty():
				var cur_t := int(session.chronicle.call(&"get_tick")) if (session != null and session.chronicle != null and session.chronicle.has_method(&"get_tick")) else 1440
				var dr := cm.discover_batch(slot, to_disc, "waystone:" + ws_id, cur_t)
				discovered_count = int(dr.get("newly_discovered", to_disc.size()))
		if open_codex_overlay:
			codex_res = orchestrator.open_codex(chapter_id)
			var kf := String(ws.get("kind_filter", "all"))
			if bool(codex_res.get("ok", false)) and kf != "" and kf != "all" and orchestrator.codex_screen != null and is_instance_valid(orchestrator.codex_screen):
				orchestrator.codex_screen.set_sub_filter(kf)

	# 4. The waystone's own words on the interaction card (never the codex uninvited).
	var card_res: Dictionary = {"ok": false}
	_card_session = session
	_card_slot = slot
	if show_card and not open_codex_overlay and orchestrator != null:
		card_res = _present_waystone_card(ws, slot, orchestrator, discovered_count)

	_interaction_counts[ws_id] = int(_interaction_counts.get(ws_id, 0)) + 1
	var receipt := {
		"ok": true,
		"waystone_id": ws_id,
		"title": title,
		"chapter": chapter_id,
		"slot": slot,
		"status_line": status_line,
		"pillar_reports": pillar_reports,
		"notice_res": notice_res,
		"audio_receipt": audio_receipt,
		"discovered_count": discovered_count,
		"codex_res": codex_res,
		"card_res": card_res,
		"interaction_count": int(_interaction_counts[ws_id]),
	}
	waystone_interacted.emit(slot, ws_id, receipt)
	return receipt


# ==============================================================================
# The waystone on the shared interaction card
# ==============================================================================

func is_card_open() -> bool:
	return _presenter != null and is_instance_valid(_presenter) and _presenter.is_open()


## The card's choice button (0 = "Read more in the codex"), or null when the card is not open.
func get_card_button(index: int) -> Button:
	return _presenter.choice_button_at(index) if is_card_open() else null


func close_card() -> void:
	if _presenter != null and is_instance_valid(_presenter):
		_presenter.dismiss()
	_card_ws_id = ""


func _present_waystone_card(ws: Dictionary, slot: int, orchestrator: WorldHudOrchestrator, discovered_count: int) -> Dictionary:
	if _presenter == null or not is_instance_valid(_presenter):
		_presenter = InteractionCardPresenter.new()
		_presenter.name = "WaystoneCardPresenter"
		add_child(_presenter)
		_presenter.choice_selected.connect(_on_waystone_choice)
		_presenter.dismissed.connect(func() -> void: _card_ws_id = "")
	_presenter.bind(orchestrator, slot)
	_card_orchestrator = orchestrator
	_card_ws_id = String(ws["id"])

	var notice: Dictionary = {}
	if discovered_count > 0:
		notice = {"title": ScreenWords.w("valley.pillar_hub.learned"), "text": ScreenWords.w("valley.pillar_hub.new_page_for_your_codex", {"discovered_count": discovered_count, "discovered_count2": "" if discovered_count == 1 else "s"})}
	return _present_card_body(ws, notice)


func _present_card_body(ws: Dictionary, notice: Dictionary) -> Dictionary:
	var facts: Array[Dictionary] = []
	var choices: Array[Dictionary] = [
		{"id": "open_codex", "text": ScreenWords.w("valley.pillar_hub.read_more_in_the_codex"), "hint": ScreenWords.w("valley.pillar_hub.opens_the_codex_at_this"), "enabled": true},
	]
	if String(ws["id"]) == DEEDS_WAYSTONE and _card_session != null:   # P5: the deeds office (ValleyManor)
		var mc := ValleyManor.of(_card_session).card(_card_slot)
		facts.append_array(mc.get("facts", []) as Array)
		choices.append_array(mc.get("choices", []) as Array)
	var rt := ValleyRoadTravel.find(get_parent())   # W travel: the wayfarers' waystone's roads (fast travel)
	if String(ws["id"]) == ValleyRoadTravel.TRAVEL_WAYSTONE and rt != null:
		var tc := rt.waystone_card(_card_slot)
		facts.append_array(tc.get("facts", []) as Array)
		choices.append_array(tc.get("choices", []) as Array)
	return _presenter.present({
		"title": String(ws["title"]),
		"subtitle": String(ws.get("short_label", "")),
		"body": String(ws["motto"]),
		"facts": facts,
		"notice": notice,
		"choices": choices,
		"realm_material": "forge_iron",
	})


func _on_waystone_choice(choice_id: String) -> void:
	if ValleyManor.is_manor_choice(choice_id) and _card_ws_id == DEEDS_WAYSTONE and _card_session != null:
		var res := ValleyManor.of(_card_session).perform(choice_id, _card_slot)
		_present_card_body(get_waystone(_card_ws_id), {"title": String(res.get("title", "")), "text": String(res.get("text", ""))})
		return
	if ValleyRoadTravel.is_trip_choice(choice_id) and _card_ws_id == ValleyRoadTravel.TRAVEL_WAYSTONE and ValleyRoadTravel.find(get_parent()) != null:
		var slot := _card_slot
		close_card()
		ValleyRoadTravel.find(get_parent()).perform_trip(choice_id, slot)   # W travel: the trip runs from the card
		return
	if choice_id != "open_codex" or _card_ws_id == "":
		return
	var ws := get_waystone(_card_ws_id)
	var orch := _card_orchestrator
	close_card()
	if ws.is_empty() or orch == null or not is_instance_valid(orch):
		return
	var res := orch.open_codex(String(ws["chapter"]))
	var kf := String(ws.get("kind_filter", "all"))
	if bool(res.get("ok", false)) and kf != "" and kf != "all" and orch.codex_screen != null and is_instance_valid(orch.codex_screen):
		orch.codex_screen.set_sub_filter(kf)

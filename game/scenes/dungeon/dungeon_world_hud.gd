class_name DungeonWorldHud
extends RefCounted
## WS8: mounts the shared WorldHudOrchestrator (hub screens, notices, calendar, onboarding, dev console gate) on
## the Sunken Vault scene, the way the hamlet and the inn mount it: a per-slot GameSession, quest log, crafting
## data and item ledger, bound with the vault as the one known site. The vault keeps its own walker and prompts;
## while any orchestrator modal is open the walker stops and gives the mouse back (dungeon.gd).

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const WorldHudT := preload("res://ui/world_hud_orchestrator.gd")
const PLACE_NAME := "dungeon.hazards_warden.the_sunken_vault"
const VAULT_SEED := 0x5A17
const VAULT_SETTLEMENT := (4 << 56) | 0x5A17


static func mount(scene: Node, local_slot: int, actor_id: int, automated: bool) -> Dictionary:
	var hud: WorldHudOrchestrator = WorldHudT.new()
	hud.name = "WorldHudOrchestrator"
	hud.player_slot = local_slot
	hud.manage_mouse_mode = DisplayServer.get_name() != "headless" and not automated
	scene.add_child(hud)

	var wid := AutosaveManager.sanitize_world_id("sunken_vault_%d" % VAULT_SEED)
	var session := GameSession.new(VAULT_SEED, wid, true)
	session.join_slot(actor_id, VAULT_SETTLEMENT, local_slot)
	var quest_log := PlayerQuestLog.new()
	quest_log.attach_notice_feed(session.notice_feed)
	quest_log.ensure_slot(local_slot)
	quest_log.accept_quest(local_slot, {
		"quest_id": "sunken_vault_descent",
		"situation_id": 0x5A17,
		"quest_kind": "rumour",
		"situation_kind": "dark_place_visit",
		"settlement_id": VAULT_SETTLEMENT,
		"settlement_name": ScreenWords.w(PLACE_NAME),
		"giver_name": ScreenWords.w("dungeon.world_hud.the_drowned_stair"),
		"state": "active",
		"state_token": "open",
		"clock": {"clock_kind": "standard", "days_remaining": 3, "urgency_tier": "calm", "stage": "simmer", "urgency": 0.3},
		"surfaces": {
			"title": ScreenWords.w("dungeon.world_hud.beneath_the_sunken_vault"),
			"objective": ScreenWords.w("dungeon.world_hud.find_saint_aldrics_reliquary_in"),
		},
	}, 0)
	var crafting := CraftingData.new()
	var ledger := ItemLedger.new(crafting, VAULT_SEED, VAULT_SETTLEMENT, 0)
	ledger.join_player(local_slot, actor_id, ScreenWords.w("dungeon.world_hud.wayfarer"), ScreenWords.w(PLACE_NAME), "hearthfolk", 45)

	hud.bind_world({
		"player_slot": local_slot,
		"actor_id": actor_id,
		"game_session": session,
		"notice_feed": session.notice_feed,
		"quest_log": quest_log,
		"ledger": ledger,
		"crafting_data": crafting,
		"origin_culture": "hearthfolk",
		"settlement_culture": "hearthfolk",
		"settlement_id": VAULT_SETTLEMENT,
		"place_name": ScreenWords.w(PLACE_NAME),
		"sites": [{
			"id": VAULT_SETTLEMENT,
			"name": ScreenWords.w(PLACE_NAME),
			"kind": "dungeon",
			"culture": "hearthfolk",
			"x": 0.0,
			"y": 0.0,
			"discovered": true,
		}],
		"opening_hook": ScreenWords.w("dungeon.world_hud.cold_water_stands_in_the_nave"),
		"tick": 0,
		"weather": ScreenWords.w("dungeon.world_hud.underground"),
		"save_dir": "",
	})
	if hud.onboarding_overlay != null:
		hud.onboarding_overlay.set_suppressed_reason(&"automated_test", automated)
		hud.onboarding_overlay.put_away(local_slot)
	return {"hud": hud, "session": session, "quest_log": quest_log, "ledger": ledger, "crafting_data": crafting}

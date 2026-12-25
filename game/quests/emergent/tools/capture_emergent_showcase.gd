extends SceneTree
## Windowed Forward+ 1600x900 Visual Showcase Capture for Emergent Rumour Mill,
## Tavern Notice-Board, Investigation Clue Web & 3-Outcome Consequence Ledger.
##
## Drives a real live C++ `Chronicle` world (`old_empire`, seed 1, year 8), synthesizes
## all 6 emergent archetypes, runs all 3 resolution paths (True Conviction + ItemLedger
## relic, False Accusation scandal, Bribe Cover-Up + Culprit Re-Strike) plus 2-player
## isolation, and renders `NoticeBoardView` with authentic live `UiSkin` (`hearthfolk` + `neutral`).
##
## Run:
##   Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --resolution 1600x900 --script res://quests/emergent/tools/capture_emergent_showcase.gd

const _DataRoot = preload("res://core/data_root.gd")
const _NoticeFeed = preload("res://core/notice_feed.gd")
const _PlayerSlots = preload("res://core/commands/player_slots.gd")
const _CommandBus = preload("res://core/commands/command_bus.gd")
const _GameCommand = preload("res://core/commands/game_command.gd")
const _CraftingData = preload("res://crafting/crafting_data.gd")
const _ItemLedger = preload("res://crafting/item_ledger.gd")
const _Engine = preload("res://quests/emergent/rumour_contract_engine.gd")
const _View = preload("res://quests/emergent/notice_board_view.gd")

var _frame := 0
var _out_path := ""
var _seq := {0: 0, 1: 0}


func _next_seq(slot: int) -> int:
	var n := int(_seq.get(slot, 0)) + 1
	_seq[slot] = n
	return n


func _dispatch(bus: _CommandBus, pslots: _PlayerSlots, slot: int, op: StringName, args: Dictionary) -> void:
	var cmd := _GameCommand.make(pslots.person_of(slot), op, args, slot, _next_seq(slot))
	bus.submit(cmd)
	bus.flush()


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out_path = args[0]
	else:
		_out_path = ProjectSettings.globalize_path("res://quests/emergent/tests/results/emergent_contracts_showcase.png")
	DirAccess.make_dir_recursive_absolute(_out_path.get_base_dir())

	# 1. Boot live C++ Chronicle world (old_empire, seed 1, year 8)
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.set_threads(4)
	var ok_ch := bool(ch.create(_DataRoot.preset_path("old_empire"), 1, _DataRoot.schema_path()))
	assert(ok_ch, "Chronicle failed to create old_empire seed 1")
	ch.run_years(8)

	# 2. Wire NoticeFeed, ItemLedger, PlayerSlots, CommandBus & RumourContractEngine
	var nf := _NoticeFeed.new(true)
	nf.register_slot(0)
	nf.register_slot(1)

	var cdata := _CraftingData.new()
	var ledger := _ItemLedger.new(cdata, 1, 8, int(ch.get_tick()))
	var p0_id: int = (1 << 56) | 90101
	var p1_id: int = (1 << 56) | 90102
	ledger.join_player(0, p0_id, "Alden Vance", "Wilarwyn", "hearthfolk", 250)
	ledger.join_player(1, p1_id, "Maren Thorne", "Haloias", "hearthfolk", 250)

	var pslots := _PlayerSlots.new()
	pslots.join(p0_id, int(ch.get_tick()), 0)
	pslots.join(p1_id, int(ch.get_tick()), 1)

	var bus := _CommandBus.new(pslots)
	var eng := _Engine.new(1, int(ch.get_tick()))
	eng.attach_notice_feed(nf)
	eng.join_slot(0, p0_id, "Alden Vance", 250)
	eng.join_slot(1, p1_id, "Maren Thorne", 250)
	eng.bind_command_bus(bus, ledger, ch)

	var synth := eng.synthesize_from_chronicle(ch, {"ensure_all_archetypes": true})
	var cids: Array[int] = synth.get("contract_ids", [])
	assert(cids.size() == 6, "Expected all 6 emergent archetypes")

	# Pick a 4-suspect case with >= 4 clues as the centerpiece Clue Web!
	var center_cid := cids[0]
	for cid: int in cids:
		var ic := eng.get_case(cid)
		if ic != null and ic.suspects.size() == 4 and ic.clues.size() >= 4:
			center_cid = cid
			break

	# Build distinct contract slots for False Accusation, Cover-Up, and 2P Race
	var others: Array[int] = []
	for cid: int in cids:
		if cid != center_cid:
			others.append(cid)
	var false_cid := others[0]
	var cover_cid := others[1]

	# Outcome I: Full Clue Gathering -> True Conviction + Provenance ItemLedger Relic on centerpiece!
	var ic_main := eng.get_case(center_cid)
	_dispatch(bus, pslots, 0, &"emergent_accept_contract", {"contract_id": center_cid})
	for cl: Dictionary in ic_main.clues:
		_dispatch(bus, pslots, 0, &"emergent_investigate_clue", {"contract_id": center_cid, "clue_id": String(cl["clue_id"])})
	var full_ded := eng.evaluate_deduction_for_slot(0, center_cid)
	_dispatch(bus, pslots, 0, &"emergent_deduce_culprit", {
		"contract_id": center_cid,
		"accused_suspect_id": int(full_ded["deduced_culprit_id"]),
	})
	_dispatch(bus, pslots, 0, &"emergent_claim_bounty", {"contract_id": center_cid})
	# Slot 1 attempts late double-claim on exclusive bounty (rejected cleanly!)
	_dispatch(bus, pslots, 1, &"emergent_claim_bounty", {"contract_id": center_cid})

	# Outcome II: False Accusation Negative Control (Slot 0 falls for red herring on false_cid)
	var ic_false := eng.get_case(false_cid)
	_dispatch(bus, pslots, 0, &"emergent_accept_contract", {"contract_id": false_cid})
	_dispatch(bus, pslots, 0, &"emergent_investigate_clue", {"contract_id": false_cid, "clue_id": String(ic_false.clues[0]["clue_id"])})
	_dispatch(bus, pslots, 0, &"emergent_deduce_culprit", {
		"contract_id": false_cid,
		"accused_suspect_id": ic_false.red_herring_suspect_id,
	})

	# Outcome III: Bribe Cover-Up by Slot 1 + 3-Day Re-Strike Escalation!
	_dispatch(bus, pslots, 1, &"emergent_accept_contract", {"contract_id": cover_cid})
	_dispatch(bus, pslots, 1, &"emergent_cover_up", {"contract_id": cover_cid})
	eng.advance_world_days(3)

	# 3. Mount NoticeBoardView onto a CanvasLayer at 1600x900
	var canvas := CanvasLayer.new()
	root.add_child.call_deferred(canvas)

	var view := _View.new()
	view.bind_engine(eng, 0, "hearthfolk", ledger, nf, 900)
	view.set_showcase_focus(center_cid, full_ded)
	canvas.add_child(view)


func _process(_dt: float) -> bool:
	_frame += 1
	if _frame == 14:
		var img := root.get_texture().get_image()
		var err: Error = img.save_png(_out_path)
		if err != OK:
			push_error("capture_emergent_showcase: failed to save PNG (err=%d)" % err)
			quit(1)
		else:
			print("SAVED ", _out_path, " ", img.get_width(), "x", img.get_height())
			quit(0)
	return false

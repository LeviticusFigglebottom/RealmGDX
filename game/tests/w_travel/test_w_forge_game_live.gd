extends SceneTree
## Cloud W: the forge game at Belorgard's own anvil (docs/cloud/w/reach/craft.md; spec A112, P146), played as QA plays:
## New Journey -> "A Merchant's Life" by clicks (seed 11), the body walked to the forge, E, card rows clicked, then the
## bellows, the hammer and the quench by the player's own actions through Input.parse_input_event.
##   FG0  E at the forge opens the card in the simple way: one press makes a knife, nothing of the anvil on it
##   FG1  the standard way sends him to the anvil: the iron and charcoal are taken once, the card is gone, the panel names
##        the keys he has bound now, the pad's own when he holds one, and no key of the HUD's works meanwhile
##   FG2  the bellows' key held: he stands at the hearth and the billet heats into its marks; let go: he is at the anvil
##        and so is the billet
##   FG3  five blows in time on hot iron: sparks fly where the anvil is; a sixth is refused, the shape is there
##   FG4  quenched: the card comes back with the piece, in his ledger, with its quality and worth; two hours have passed
##   FG5  a clumsy smith (cold iron, off the beat) has a knife too, poorer and worth less; planted: a piece that does not
##        hear the hammer is caught by the same check
##   FG6  stepping back with Esc leaves the work: saved and loaded it waits with its blows, and is finished
##   FG7  what he has made sells by the smith's old bounds (three a day)
##   godot --headless --path game --script res://tests/w_travel/test_w_forge_game_live.gd
const QP := preload("res://tests/qa/qa_play_common.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var p: QP
var pt: Dictionary = {}
var _head_off := Vector3.INF       # the hammer's head from the middle of the billet as the last good blow lands
var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail := "") -> void:
	_passed += int(good)
	_failed += int(not good)
	print("  [%s] [%s] %s%s" % ["PASS" if good else "FAIL", id, what, ("  -- " + detail) if detail != "" else ""])


func _sc() -> StationCraft:
	return StationCraft.of(p.v.session)


func _goods(g: StringName) -> int:
	return p.v.session.surfaces.goods_of(p.v.local_slot, g)


func _row(id: String) -> Dictionary:
	for ch: Dictionary in p.read_card().get("choices", []):
		if String(ch.id) == id:
			return ch
	return {}


func _forge_card() -> bool:
	await p.close_all()
	await p.go_to_point(pt)
	await p.press(&"interact")
	await p.frames(4)
	return p.card_open()


func _key(action: StringName, down: bool) -> void:
	Input.parse_input_event(LJ.action_event(action, down))
	Input.flush_buffered_events()


func _tap(action: StringName) -> void:
	_key(action, true)
	await physics_frame
	_key(action, false)
	await physics_frame


func _anvil() -> ValleyAnvil:
	return ValleyAnvil.of(p.v)


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Waits (physics ticks) until `until` says so.
func _ticks(until: Callable, most := 1800) -> bool:
	for _i in most:
		if bool(until.call()):
			return true
		await physics_frame
	return false


## Bellows until the iron is well in its marks, then back to the anvil.
func _heat() -> void:
	_key(&"block", true)
	await _ticks(func() -> bool: return _anvil() == null or _anvil().heat_c() >= float(_anvil().tel["hi_c"]) - 60.0)
	_key(&"block", false)
	await _ticks(func() -> bool: return _anvil() == null or (_anvil().at == "anvil" and _anvil().walking_to == ""))


func _head_to_iron() -> Vector3:
	var held := p.v.player_actor.rig.held(&"weapon_r")
	var mi := held as MeshInstance3D if held is MeshInstance3D else held.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var box := mi.mesh.get_aabb()
	return mi.global_transform * Vector3(box.get_center().x, box.position.y, box.end.z - 0.03) - _anvil().billet.global_position


## `n` blows: in time on hot iron, or off the beat as it comes.
func _blows(n: int, well: bool) -> int:
	var done := 0
	while done < n and _anvil() != null:
		if well and _anvil().heat_c() < float(_anvil().tel["lo_c"]) + 40.0:
			await _heat()
		var edge := 0.04 if well else 0.45
		await _ticks(func() -> bool:
			var off := absf(_anvil().swing() - 0.5)
			return _anvil().can_strike() and (off <= edge if well else off >= edge))
		var had := int(_anvil().tel["strikes"])
		await _tap(&"attack")
		done += int(_anvil().tel["strikes"]) - had
		if well:
			await _ticks(func() -> bool: return _anvil()._blow_t >= 0.12)
			_head_off = _head_to_iron()
	return done


## Starts the work off the card; true at the anvil.
func _begin() -> bool:
	if _row("anvil:begin").is_empty():
		await p.click_choice(["mode:standard"])
	await p.click_choice(["anvil:begin"])
	await p.frames(2)
	return _anvil() != null


func _quench() -> Dictionary:
	await _tap(&"interact")
	await _ticks(func() -> bool: return _anvil() == null)
	await p.frames(6)
	return _sc().last_by_slot.get(p.v.local_slot, {})


## A whole piece by hand from the forge's card.
func _piece(well: bool) -> Dictionary:
	await _forge_card()
	if not await _begin():
		return {"error": "no anvil", "card": p.read_card()}
	if well:
		await _heat()
	await _blows(5, well)
	return await _quench()


static func _hears(good: Dictionary, bad: Dictionary) -> bool:
	return float(good.get("quality01", 0.0)) > float(bad.get("quality01", 1.0)) + 0.03 and int(good.get("fair_cp", 0)) > int(bad.get("fair_cp", 1 << 30))


func _run() -> void:
	p = QP.new(self, "forgegame")
	var b: Dictionary = await p.boot("trade")
	if not bool(b.get("ok", false)):
		_ok("FG0", false, "A Merchant's Life begins", str(b))
		quit(1)
		return
	await p.frames(30)
	p.v.enable_autosave = false
	await p.sleep_flagon()
	await p.survey("forge")
	var found: Array = p.find(["rehost:craft:forge"])
	if found.is_empty():
		_ok("FG0", false, "the forge is found")
		quit(1)
		return
	pt = found[0]
	var slot := p.v.local_slot
	var opened := await _forge_card()
	_ok("FG0", opened and not _row("make").is_empty() and _row("anvil:begin").is_empty(), "E at the forge: the simple way, one press", str(p.read_card()))
	for _i in 4:
		await p.click_choice(["buy"])
	var iron := _goods(&"iron")
	var wood := _goods(&"timber")
	_ok("FG0", iron >= 4 and wood >= 4, "the smith's own iron and charcoal bought off the card", "iron %d timber %d purse %d" % [iron, wood, p.purse()])

	# ---- the first piece, well made
	var on := await _begin()
	_ok("FG1", on and _goods(&"iron") == iron - 1 and _goods(&"timber") == wood - 1 and not p.card_open(), "the standard way sends him to the anvil, the materials taken once",
		"iron %d->%d timber %d->%d" % [iron, _goods(&"iron"), wood, _goods(&"timber")])
	if not on:
		_finish()
		return
	var words := "\n".join(_anvil().gauge.words())
	var named := words.contains("[%s]" % InputPrompt.key_for(&"block", slot)) and words.contains("[%s]" % InputPrompt.key_for(&"attack", slot)) and words.contains("[%s]" % InputPrompt.key_for(&"interact", slot))
	_ok("FG1", named and not words.contains("@"), "the panel names the keys bound now", words.replace("\n", " / "))
	var pad := InputPrompt.cap_text(&"block", true) != InputPrompt.cap_text(&"block", false) and InputPrompt.cap_text(&"attack", true) != InputPrompt.cap_text(&"attack", false)
	_ok("FG1", pad, "each is on the pad too", "%s, %s, %s" % [InputPrompt.cap_text(&"block", true), InputPrompt.cap_text(&"attack", true), InputPrompt.cap_text(&"interact", true)])
	await _tap(&"open_inventory")
	_ok("FG1", _anvil() != null and not p.v.hud_orchestrator.is_screens_open(), "his other keys sleep while he works")
	await _ticks(func() -> bool: return _anvil().walking_to == "")
	var body := p.v.player_actor
	var smithy: Vector3 = p.v.world.smithy_pos
	_ok("FG1", _flat(body.global_position, _anvil().stand_of("anvil")) < 0.4 and _flat(_anvil().billet.global_position, _anvil().billet_at("anvil")) < 0.05 and _flat(_anvil().billet_at("anvil"), smithy) < 1.5
		and body.work_pose == &"anvil" and body.rig.held(&"weapon_r") != null, "he stands at the yard's anvil with the hammer, the billet on it", "body %s, billet %s, forge %s" % [body.global_position, _anvil().billet.global_position, smithy])
	_key(&"block", true)
	await _ticks(func() -> bool: return _anvil().heat_c() > 500.0)
	_ok("FG2", _anvil().at == "fire" and _flat(body.global_position, _anvil().stand_of("fire")) < 0.4 and body.work_pose == &"stoke" and _flat(_anvil().billet.global_position, _anvil().billet_at("fire")) < 0.05,
		"at the bellows he is at the hearth, the billet in the fire", "%s %.0f" % [_anvil().at, _anvil().heat_c()])
	_key(&"block", false)
	await _heat()
	var hot := _anvil().heat_c()
	_ok("FG2", _anvil().at == "anvil" and hot >= float(_anvil().tel["lo_c"]) and hot <= float(_anvil().tel["hi_c"]), "let go in time, it glows between its marks on the anvil", "%.0f of %d..%d" % [hot, _anvil().tel["lo_c"], _anvil().tel["hi_c"]])
	var n := await _blows(5, true)
	await _ticks(func() -> bool: return _anvil().can_strike() or _anvil()._since >= 0.0)
	await _tap(&"attack")
	_ok("FG3", n == 5 and int(_anvil().tel["strikes"]) == 5 and _anvil().sparked == 5, "five blows, five bursts of sparks, and a sixth is not taken: the shape is there", "%d, sparks %d, %s" % [n, _anvil().sparked, _anvil().line])
	_ok("FG3", _head_off.length() < 0.12, "the hammer's head comes down by the iron", "%.2f m off: %s" % [_head_off.length(), _head_off])
	var t0 := p.fine_tick()
	var items0 := p.v.session.m9_world.item_ledger.list_items(slot).size()
	var good := await _quench()
	var it: ItemModel = p.v.session.m9_world.item_ledger.get_item(slot, int(good.get("item_id", 0)))
	var card := p.read_card()
	_ok("FG4", it != null and String(it.craft_profile.get("w_station", {}).get("mode", "")) == "standard" and p.v.session.m9_world.item_ledger.list_items(slot).size() == items0 + 1, "a knife of his own is in the ledger", str(good))
	_ok("FG4", p.card_open() and String(card.get("notice", "")).contains("worth about") and String(card.get("notice", "")).contains("blows rang true"), "the card is back and says what came of it", String(card.get("notice", "")))
	_ok("FG4", p.fine_tick() - t0 >= 110 and body.work_pose == &"", "two hours have gone by and he stands as he did", "%d min" % (p.fine_tick() - t0))

	# ---- a clumsy one, and the planted fault
	var bad := await _piece(false)
	_ok("FG5", bool(bad.get("ok", false)) and int(bad.get("item_id", 0)) != 0 and int(bad.get("fair_cp", 0)) > 0, "who misses has a knife all the same", str(bad))
	_ok("FG5", _hears(good, bad), "his hands are in the quality and the worth", "quality %.3f and %.3f, worth %d and %d" % [good.get("quality01", 0.0), bad.get("quality01", 0.0), good.get("fair_cp", 0), bad.get("fair_cp", 0)])
	StationCraft.planted_deaf_hammer = true
	var deaf := await _piece(false)
	StationCraft.planted_deaf_hammer = false
	_ok("FG5", bool(deaf.get("ok", false)) and not _hears(good, deaf), "planted: a piece deaf to the hammer is caught", "quality %.3f" % float(deaf.get("quality01", 0.0)))

	# ---- the work left, saved, loaded and finished
	await _forge_card()
	await _begin()
	await _heat()
	await _blows(2, true)
	await _tap(&"pause")
	await p.frames(4)
	_ok("FG6", _anvil() == null and not _sc().deep_state(slot).is_empty() and p.v.player_ctrl.input_enabled and not p.v.pause_menu.visible, "Esc lays the work by and he walks free", str(_sc().deep_state(slot)))
	p.v.quick_save_base = OS.get_user_data_dir().path_join("w_forge_game.rlmsav")
	var iron1 := _goods(&"iron")
	await p.press(&"quick_save")
	await p.frames(4)
	await _forge_card()
	_ok("FG6", not _row("anvil:resume").is_empty() and _row("anvil:begin").is_empty(), "the card offers the waiting work, not another", str(p.read_card().get("choices", [])))
	await p.click_choice(["anvil:resume"])
	await _heat()
	await _blows(3, true)
	await _quench()
	await p.close_all()
	await p.press(&"quick_load")
	await p.frames(20)
	await _forge_card()
	await p.click_choice(["anvil:resume"])
	await p.frames(2)
	var kept: int = _anvil().tel["strikes"] if _anvil() != null else -1
	_ok("FG6", kept == 2 and _anvil().heat_c() < 700.0, "saved and loaded, it waits with its two blows, gone cold", "%d blows" % kept)
	if _anvil() != null:
		await _heat()
		await _blows(3, true)
		var after := await _quench()
		_ok("FG6", bool(after.get("ok", false)) and float((after.get("hammer", {}) as Dictionary).get("precision", 0.0)) > 0.7 and _goods(&"iron") == iron1, "and is finished, its iron paid for once", str(after))

	# ---- the smith's bounds are as they were
	await _forge_card()
	var sold := 0
	for _i in 6:
		if not bool(_row("sell").get("on", false)):
			break
		var c0 := p.purse()
		await p.click_choice(["sell"])
		sold += int(p.purse() > c0)
	_ok("FG7", sold >= 1 and sold <= StationCraft.SALES_PER_DAY, "the smith buys them within his day's bounds", "%d sold; %s" % [sold, str(_row("sell"))])
	_finish()


func _finish() -> void:
	print("W FORGE GAME: %d passed, %d failed" % [_passed, _failed])
	if p != null and p.launcher != null and is_instance_valid(p.launcher):
		p.launcher.queue_free()
	await process_frame
	quit(1 if _failed > 0 else 0)

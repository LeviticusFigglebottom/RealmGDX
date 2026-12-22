extends RefCounted
## Cloud SK tests: the Sunken Flagon's night as a player takes it (lane N, audit 1 item 8: the interact key by the
## Flagon asks first; by night a room until first light, by day the rooms are not let and the card offers to wait
## until dusk). Not a test: preload it, never --script it.
##   const SN := preload("res://tests/sk/sk_night.gd")
##   await _press(&"interact")              # by the Flagon, where the HUD says Rest
##   var slept := await SN.answer_inn(self, v)
## The card's buttons are clicked (pressed); a second interact press after a wait goes through Input as a key does.

const LJ := preload("res://tests/life/life_journey.gd")


static func _ids(tree: SceneTree, v: LivingValley, frames := 60) -> PackedStringArray:
	for _i in frames:
		var ids := LJ.card_ids(v)
		if not ids.is_empty():
			return ids
		await tree.process_frame
	return LJ.card_ids(v)


static func _key(tree: SceneTree, action: StringName) -> void:
	Input.parse_input_event(LJ.action_event(action, true))
	await tree.process_frame
	await tree.process_frame
	Input.parse_input_event(LJ.action_event(action, false))
	await tree.process_frame
	await tree.process_frame


## Answers the inn's card: "sleep" if it is offered; by day "wait until dusk" (or hours), then the key again and
## "sleep". True when a night was slept (rest_count rose). No card (an older base where the key rests at once): true
## when the count already rose.
static func answer_inn(tree: SceneTree, v: LivingValley) -> bool:
	var slot := v.local_slot
	var r0 := int(v.session.surfaces.player_state(slot).get("rest_count", 0))
	var ids: PackedStringArray = await _ids(tree, v)
	if ids.is_empty():
		return false
	var guard := 0
	while guard < 14 and not ids.has("sleep"):
		guard += 1
		var w := "wait_dusk" if ids.has("wait_dusk") else ("wait_hour" if ids.has("wait_hour") else "")
		if w == "" or not LJ.press_card(v, w):
			break
		for _i in 6:
			await tree.process_frame
		if LJ.card_ids(v).is_empty():
			await _key(tree, &"interact")
		ids = await _ids(tree, v)
	if not ids.has("sleep") or not LJ.press_card(v, "sleep"):
		var rq := ValleyRest.of(v)
		print("  SkNight: no night taken: ids %s choices %s" % [str(ids), str(rq.card_choices) if rq != null else "-"])
		LJ.press_card(v, "leave")
		return false
	for _i in 20:
		await tree.process_frame
	return int(v.session.surfaces.player_state(slot).get("rest_count", 0)) > r0

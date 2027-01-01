extends SceneTree
## The first day's card stays under 220 du at the usual text size, whatever it holds (it stands over the world he walks in).
##   CH1  the five arrival beats and the five notes
## (the guided road's steps left this card on 31 December; what the first line says fits its own card: test_text_fit_world_cards TR1)
##   godot --headless --path game --script res://ui/tests/test_onboarding_card_height.gd

const LIMIT := 220.0


var _failed := 0
var _checks := 0
var ov: OnboardingOverlay


func _initialize() -> void:
	_run.call_deferred()


func _ok(gid: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("  [%s] %s :: %s -- %s" % ["PASS" if cond else "FAIL", gid, what, str(detail)])


func _tall() -> float:
	for i in 3:
		await process_frame
	return maxf(ov._card.size.y, ov._card.get_combined_minimum_size().y)


func _run() -> void:
	PlayerController._ensure_actions()          # the keys the game binds: without them the card says "(unbound: Move Forward)" four times
	var stage := Control.new()
	stage.size = Vector2(1600, 900)
	root.add_child(stage)
	ov = OnboardingOverlay.new()
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.viewport_h_override = 900
	stage.add_child(ov)
	ov.bind_slot(0, null, null, "Marta at the Sunken Flagon still keeps your father's ledger behind the bar.")
	var worst := 0.0
	var bad: Array = []
	for b in OnboardingOverlay.beat_count():
		var h: float = await _tall()
		worst = maxf(worst, h)
		if h > LIMIT:
			bad.append(["beat %d" % b, h])
		if b < OnboardingOverlay.beat_count() - 1:
			ov.advance_step(0)
	for n: String in OnboardingOverlay.CONTEXTUAL_HINTS:
		ov.trigger_contextual_hint(0, n)
		var h: float = await _tall()
		worst = maxf(worst, h)
		if h > LIMIT:
			bad.append([n, h])
		ov.dismiss_contextual_hint(0)
	_ok("CH1", bad.is_empty() and worst > 80.0, "the arrival beats and the notes, worst %.0f" % worst, bad)

	print("ONBOARDING CARD HEIGHT: %s (%d checks, %d failed)" % ["PASS" if _failed == 0 else "FAIL", _checks, _failed])
	quit(1 if _failed > 0 else 0)


extends "res://tests/wild/test_place_troubles_journey.gd"
## Cloud Y (G128): the trouble found on coming into a town, lived to its end: CM2 to CM7, ET6, ET7 of test_place_troubles_journey.
## Run: godot --headless --path game --script res://tests/wild/test_place_troubles_journey_2.gd   (full profile; keep 5 GB free)
## The nights are waited out where he stands, by the wait key and its card ("Wait until dawn"): the walk home to a bed and back, twice
## over, costs a second town's ground in memory and proves nothing here.


func _to_morning(_inn: Dictionary) -> bool:
	var day := TownLife.today(v)
	for _i in 40:
		if TownLife.today(v) > day and TownLife.hour_of(v) >= 5.0 and TownLife.hour_of(v) < 12.0:
			print("  waited to day %d %.1f h" % [TownLife.today(v), TownLife.hour_of(v)])
			return true
		await D.press(&"rest_wait")
		await D.frames(2)
		var rq := ValleyRest.of(v)
		if not rq.card_open():
			await D.frames(60)
			continue
		for id: String in ["wait_dawn", "wait_dusk", "wait_hour"]:
			if rq.choice_ids().has(id):
				rq._card.choice_selected.emit(id)
				await D.frames(8)
				break
	print("  still day %d %.1f h: %s" % [TownLife.today(v), TownLife.hour_of(v), ValleyRest.of(v).wait_refusal()])
	return false


func _run() -> void:
	whole = true
	await super._run()

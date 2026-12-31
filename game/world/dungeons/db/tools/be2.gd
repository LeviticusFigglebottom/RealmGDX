extends "res://scenes/valley/tests/test_db_barrow_e2e.gd"
func _walk(to: Vector3, stop := 0.6, until := Callable()) -> bool:
	var here := lv.world.barrow
	print("TALLY at ", to, " rooms before %s hall %s refuge %s" % [here.found.before, here.found.hall, (lv.world.dungeon_built.plan as DungeonGrammar.Plan).refuge])
	var ok: bool = await super._walk(to, stop, until)
	await p.frames(10)
	print("GOT THERE %s, me %s, away %.2f, words '%s', use %s, hud '%s', ui %s" % [ok, _me(), _me().distance_to(to), here.words_at(_me()), here.nearest_use(0, _me()), p.hud_prompt(), lv.get(&"ui_open")])
	for i in 6:
		await p.frames(30)
		print("LATER %d me %s hud '%s' words '%s' toasts %s" % [i, _me(), p.hud_prompt(), here.words_at(_me()), p.toasts.slice(-2)])
	quit(0)
	await p.frames(5)
	return ok

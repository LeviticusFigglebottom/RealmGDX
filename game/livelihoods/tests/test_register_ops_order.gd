extends SceneTree
## LivelihoodsSession.register_ops registers its op names in text order and reports them in that order, whichever
## code made the names first: a bare sort() on StringNames orders them by memory address
## (docs/slice/determinism/README.md).
## Run: godot --headless --path game --script res://livelihoods/tests/test_register_ops_order.gd   (exit = failed checks)

var fails := 0
var checks := 0


func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		fails += 1
	print(("    ok " if ok else "    x ") + msg)


func _initialize() -> void:
	var want: Array[String] = []
	for k: StringName in LivelihoodsSession.M11_OP_SPECS:
		want.append(String(k))
	want.sort()
	var res := LivelihoodsSession.register_ops()
	var got: Array = (res["registered"] as Array) + (res["failed"] as Array)
	got.sort()
	check(got == want, "every op is registered or reported (%d)" % want.size())
	var reg: Array = res["registered"]
	var sorted_reg := reg.duplicate()
	sorted_reg.sort()
	check(reg == sorted_reg, "registered in text order: %s" % [reg])
	print("REGISTER OPS ORDER: %d checks, %d failed" % [checks, fails])
	quit(fails)

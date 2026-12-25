extends "res://tests/gauges/depth_choices.gd"
## The planted faults of the depth gauge that need the walked valley (tools/gauges/depth.py --self-test --no-godot has
## the others). One house, one choice: buying it. DG1 two restores of the start are the same world; DG2 the comparison
## sees one spent coin; DG3 the purchase is seen at once and a week later; DG4 a purchase that was undone before the
## world was looked at is seen by nobody; DG5 what was done at a station is gone after a restore (the game itself keeps it).
##   gd --headless --fixed-fps 60 --path game --script res://tests/gauges/test_gauge_depth.gd

const HOUSE := "home:cottage_e"
const PURSE := "property_deeds/coin_cp"
const ROWS := "user://gauge_depth_rows.jsonl"

var failed := 0


func ok(good: bool, words: String) -> void:
	print("%s %s" % ["PASS" if good else "FAIL", words])
	if not good:
		failed += 1


func _run() -> void:
	opt.depth = "1"
	await boot()
	v.session.surfaces.credit_coin(0, int(opt.purse) - v.session.surfaces.coin_of(0))
	v.session.purse.reconcile(0)
	await p.survey()
	await p.frames(30)
	base_path = save_as("depth_test_start")
	base_hamlet = int(v._hamlet_idx)
	await restore(base_path)
	base_tick = p.tick()
	base_snap = snap()
	await restore(base_path)
	ok(base_snap.size() > 1000 and diff(base_snap, snap()).is_empty(), "DG1 two restores of the start are the same world (%d rows)" % base_snap.size())
	v.session.surfaces.credit_coin(0, -1)
	v.session.purse.reconcile(0)
	ok(spent_in(diff(base_snap, snap())), "DG2 a coin spent behind the gauge's back is seen")
	await restore(base_path)
	var struck := await walk("rehost:prop:sparring_ring", ["perfect_parry"])
	var parried := diff(base_snap, snap())
	await restore(base_path)
	ok(struck and not parried.is_empty() and diff(base_snap, snap()).is_empty(), "DG5 a bout at the sparring ring is seen, and the next restore takes it back")
	var bought := await rows_of("0")
	ok(bought.size() == 1 and spent_in(bought[0].get("now", {})) and spent_in(bought[0].get("week", {})), "DG3 the house that was bought is seen at once and a week later")
	var undone := await rows_of("1")
	ok(undone.size() == 1 and bool(undone[0].get("pressed", false)) and not spent_in(undone[0].get("now", {})), "DG4 the purchase that was undone is seen by nobody")
	print("gauge depth: %d failed" % failed)
	quit(1 if failed > 0 else 0)


## The choice rows the gauge writes for the house.
func rows_of(undo: String) -> Array:
	opt.undo = undo
	out = FileAccess.open(ROWS, FileAccess.WRITE)
	await explore(HOUSE)
	out.close()
	var rows: Array = []
	for line: String in FileAccess.get_file_as_string(ROWS).split("\n", false):
		var row: Dictionary = JSON.parse_string(line)
		if String(row.kind) == "choice":
			rows.append(row)
	return rows


static func spent_in(d: Dictionary) -> bool:
	for k: String in d:
		if k.ends_with(PURSE):
			return true
	return false

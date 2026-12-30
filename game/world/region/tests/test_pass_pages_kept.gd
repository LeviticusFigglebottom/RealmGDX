extends SceneTree
## A journey begun before ground 4 keeps the land it has walked: the pages of the passes and gorges, cell for cell.
##   PK1  on grounds 0, 2 and 3 the pages the gaps run through have the digests they had in the build before ground 4 (KEPT, measured
##        there with this same script and `print=1`);
##   PK2  planted: with the broken sides of ground 4 let loose on ground 3 the digests are others;
##   PK3  ground 4 has its broken sides, and GDScript and kernel cut the same cells on ground 3 as on ground 4 (a strip of each page).
##   PK4  so have a page of the river and one of meadow.
##   godot --headless --path game --script res://world/region/tests/test_pass_pages_kept.gd [-- print=1]

const GROUNDS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(1, 2), Vector2i(1, 3), Vector2i(5, 0), Vector2i(5, 2)]      # seed, ground
const PAGES := 4
const SHORE_AND_MEADOW: Array[String] = ["f400cb09fb9e5f59", "741ee671129ff639"]        # seed 1, ground 3, measured as KEPT was
const KEPT := {
	"1/0": ["3ce7a4cac7c3bb3a", "1f30014000310a06", "d3d89b12d88e7a3f", "451856e41c78df14"],
	"1/2": ["3ce7a4cac7c3bb3a", "1f30014000310a06", "d3d89b12d88e7a3f", "451856e41c78df14"],
	"1/3": ["3ce7a4cac7c3bb3a", "1f30014000310a06", "d3d89b12d88e7a3f", "451856e41c78df14"],
	"5/0": ["dbeaab353da994f3", "23e3d1c79a8f75af", "9304abf91adc7696", "491c1e9660beded4"],
	"5/2": ["dbeaab353da994f3", "23e3d1c79a8f75af", "9304abf91adc7696", "491c1e9660beded4"],
}

var fails := 0


func _ok(good: bool, text: String) -> void:
	print("%s  %s" % ["ok  " if good else "FAIL", text])
	if not good:
		fails += 1


func _initialize() -> void:
	_run()
	print("PASS PAGES KEPT: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(mini(fails, 1))


func _design(sv: int, rev: int) -> RegionDesign:
	var land := ValleyLandscapeBuilder.new()
	land.prepare(sv, &"temperate_meadow", false, rev)
	var d := RegionDesign.new()
	if "country_rev" in d:
		d.set("country_rev", 0 if rev < 4 else d.get("country_rev"))      # RegionSwitch.NEAR: those journeys were begun in the first country
	d.setup(land, sv)                    # (its plan by the land's own ground number)
	return d


## The page the river comes in by, above Belorgard, and one of open meadow: the shore's sand and the way's verge lie on them.
func _shore_and_meadow(d: RegionDesign) -> Array[Vector2i]:
	for q in d.river_spline:
		var p := RegionGrid.page_at(q.x, q.y)
		if maxf(absf(q.x), absf(q.y)) < 700.0 and p in d.open_pages():
			return [p, Vector2i(-p.x + 1, -p.y)]
	return []


## The pages the gaps' sides stand on, from the first bend outward: the nearest four, each once.
func _pages(d: RegionDesign) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for along: float in [260.0, 420.0]:
		for g in range(0, d._gaps.size(), 7):
			var p := RegionGrid.page_at(d._gaps[g] + d._gaps[g + 2] * along, d._gaps[g + 1] + d._gaps[g + 3] * along)
			if p in d.open_pages() and not p in out and out.size() < PAGES:
				out.append(p)
	return out


func _page(d: RegionDesign, p: Vector2i, sv: int) -> RegionPageField:
	var f := RegionPageField.new()
	f.setup_page(d, p, sv)
	f.high_priority = true
	return f


func _digest(d: RegionDesign, p: Vector2i, sv: int) -> String:
	var f := _page(d, p, sv)
	f.build_page()
	return f.digest()


func _run() -> void:
	var measure := "print=1" in OS.get_cmdline_user_args()
	VoxelTerrainMesher.ensure_tables()
	for g in GROUNDS:
		var sv := g.x
		var rev := g.y
		var d := _design(sv, rev)
		var pages := _pages(d)
		var got: Array[String] = []
		var more: Array[String] = []
		for p in pages:
			got.append(_digest(d, p, sv))
		var key := "%d/%d" % [sv, rev]
		if rev == 3:
			for p2 in _shore_and_meadow(d):
				more.append(_digest(d, p2, sv))
		if measure:
			print("KEPT	\"%s\": %s," % [key, JSON.stringify(got + more)])
			continue
		_ok(got.size() == PAGES and JSON.stringify(got) == JSON.stringify(KEPT[key]), "PK1 seed %d on ground %d: its pass pages %s are the ones it was begun on" % [sv, rev, got])
		if rev != 3:
			continue
		_ok(more.size() == 2 and JSON.stringify(more) == JSON.stringify(SHORE_AND_MEADOW), "PK4 seed %d on ground %d: its river page and a meadow page %s as well" % [sv, rev, more])
		var new_d := _design(sv, 4)
		for dd: RegionDesign in [d, new_d]:
			var bad := 0
			for p in pages:
				var a := _page(dd, p, sv)
				var b := RegionPageField.new()
				b.setup_page(dd, p, sv, false)
				b.high_priority = true
				bad += int(a.border_strip(Vector2i(1, 0)) != b.border_strip(Vector2i(1, 0)))
			_ok(bad == 0 and dd.broken_sides == (dd == new_d), "PK3 seed %d on ground %d: broken sides %s, the kernel's cells are the script's (%d of %d strips differ)" % [sv, dd.bel.land_rev, dd.broken_sides, bad, PAGES])
		d.broken_sides = true
		if d.native != null:
			d.native.call(&"setup", d._kernel_data())
		var moved := 0
		for k in got.size():
			moved += int(_digest(d, pages[k], sv) != got[k])
		_ok(moved > 0, "PK2 planted: ground 4's broken sides under a journey of ground 3 change %d of %d pages" % [moved, got.size()])

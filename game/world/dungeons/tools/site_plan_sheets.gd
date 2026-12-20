extends SceneTree
## Writes top-down plan sheets of site dungeons: per kind, 6 seeds x 3 tiers (1, 3, 5), one PNG per kind
## (docs/slice/site-dungeons/plans/<kind>.png), rows = seeds, columns = tiers, each cell the levels side by side.
## godot --headless --path game --script res://world/dungeons/tools/site_plan_sheets.gd -- --out <dir> [--kind k]

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := "res://../docs/slice/site-dungeons/plans"
	var only := ""
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
		if args[i] == "--kind" and i + 1 < args.size():
			only = args[i + 1]
	var RU := SiteDungeonPlanner.rules()
	var TH := SiteDungeonPlanner.theme_kinds()
	var knobs := DungeonRoster.resolve_knobs({"dungeon.depth": [1, 6]})
	var kinds: Array = (TH.kinds as Dictionary).keys()
	kinds.sort()
	var biomes := ["mixed_forest", "highland_moor", "fen", "ashlands", "taiga", "necropolis_plain"]
	for kind: String in kinds:
		if only != "" and kind != only:
			continue
		var rows: Array = []
		var w := 0
		var h := 0
		for s in 6:
			var row: Array = []
			for tier: int in [1, 3, 5]:
				var rec := SiteDungeonRecord.from_dict({site_id = "sheet", seed = 31337 + s * 1009, kind = kind, tier = tier, biome = biomes[s]})
				var p := SiteDungeonPlanner.plan(rec, knobs, RU, TH)
				var img := SitePlanPicture.render(p, 4)
				row.append(img)
			rows.append(row)
		var col_w: Array = [0, 0, 0]
		var row_h: Array = []
		for row: Array in rows:
			var rh := 0
			for c in 3:
				col_w[c] = maxi(int(col_w[c]), (row[c] as Image).get_width())
				rh = maxi(rh, (row[c] as Image).get_height())
			row_h.append(rh)
		for c in 3:
			w += int(col_w[c]) + 6
		for rh: int in row_h:
			h += rh + 6
		var sheet := Image.create(w, h, false, Image.FORMAT_RGB8)
		sheet.fill(Color8(40, 40, 44))
		var y := 0
		for r in rows.size():
			var x := 0
			for c in 3:
				var im: Image = rows[r][c]
				sheet.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(x, y))
				x += int(col_w[c]) + 6
			y += int(row_h[r]) + 6
		var path := "%s/%s.png" % [out, kind]
		var err := sheet.save_png(path)
		print("%s %dx%d %s" % [kind, w, h, "ok" if err == OK else "ERR %d" % err])
	quit(0)

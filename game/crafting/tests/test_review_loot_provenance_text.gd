extends SceneTree
## Review (b-review, finding F5): a looted heirloom's provenance line, which the Inventory page shows under
## PROVENANCE, read "Recovered from the Hollowbone Barrow (31 yrs old; original owner=8814)": a debug dump. WS7/WS8
## now roll the barrow's, the bandits' and the caravans' loot into the valley's ledger, so players read it.
## Headless:
##   godot --headless --path game --script res://crafting/tests/test_review_loot_provenance_text.gd

var _passed := 0
var _failed := 0


func _ok(cond: bool, label: String, detail := "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s%s" % [label, (" -- " + detail) if detail != "" else ""])


func _initialize() -> void:
	print("=== review: looted provenance reads as a story, not a dump ===")
	var data := CraftingData.new()
	var lines: Array[String] = []
	var hoards := data.loot_hoards.keys()
	hoards.sort()
	for h: Variant in hoards:
		for lair in range(1, 9):
			var r := LootRoller.roll_hoard(data, String(h), 7, 0x3B00 + lair, "temperate_meadow", "Belorgard", 300, 4000,
				{"looter_id": 1001, "looter_name": "Wayfarer", "found_place": "the Hollowbone Barrow", "victim_ids": [8814, 9921]})
			for it_v: Variant in r.get("items", []):
				var it := it_v as ItemModel
				if it == null:
					continue
				for ev: Dictionary in it.history:
					if String(ev.get("kind", "")) == "looted":
						lines.append(String(ev.get("details", "")))
	_ok(not lines.is_empty(), "looted items were rolled", "%d provenance lines" % lines.size())
	var bad := ""
	for l in lines:
		if l.contains("=") or l.contains("owner") or l.contains("yrs") or l.contains(";"):
			bad = l
			break
	_ok(bad == "", "every looted line reads as prose", bad if bad != "" else (lines[0] if not lines.is_empty() else ""))
	print("RESULT: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)

extends SceneTree
## Tool (docs/cloud/ct/UNLIKE.md): what makes each place of a New Journey's near country unlike the others, slot by slot, before PlaceCharacter
## (raw=1: what every place has of itself) and with it. Counts the pairs of places in one country that are alike.
##   godot --headless --path game --script res://world/townlife/tools/unlike_table.gd -- presets=old_empire,dark_age seeds=1,2,3 [raw=1] [keep=DIR]
## keep: the folder countries are kept in, laid once (JP.kept). Prints one row a place, then the counts by size.

const JP := preload("res://world/townlife/tools/journey_places.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var raw := args.has("raw")
	var pairs := {}                       # "size|slot" -> [alike, of]
	var empty := {}
	var n_places := {}
	var bad := 0
	for pr: String in String(args.get("presets", ",".join(JP.presets()))).split(","):
		for sd: String in String(args.get("seeds", "1,2,3,4,5,6,7,8")).split(","):
			var c: RefCounted = JP.kept(self, pr, int(sd), String(args.get("keep", "")))
			await process_frame
			if c.error != "":
				print("NO COUNTRY %s %s: %s" % [pr, sd, c.error])
				c.done()
				continue
			var all: Dictionary = _own(c) if raw else c.characters()
			bad += PlaceCharacter.faults(all).size()
			_count(all, pairs, empty, n_places)
			for p: Dictionary in c.places:
				_say(c, pr, int(sd), p, all[p["sid"]], raw)
			c.done()
			await process_frame
	print("COUNT places by size: %s" % str(n_places))
	var keys := pairs.keys()
	keys.sort()
	for k: String in keys:
		print("PAIRS | %s | %s | %d of %d alike |" % [k.get_slice("|", 0), k.get_slice("|", 1), pairs[k][0], pairs[k][1]])
	keys = empty.keys()
	keys.sort()
	for k2: String in keys:
		print("EMPTY | %s | %s | %d of %d |" % [k2.get_slice("|", 0), k2.get_slice("|", 1), empty[k2], n_places[k2.get_slice("|", 0)]])
	print("FAULTS %d" % bad)
	quit(0)


## What every place had of itself before PlaceCharacter asked its neighbours: the custom and the sight it would name first by the same
## data, the quirk of its first keeper. (The game said none of the three before; its landmark is TownPride's.)
func _own(c: RefCounted) -> Dictionary:
	var out := {}
	for p: Dictionary in c.places:
		out[p["sid"]] = PlaceCharacter.compose([p], c.sights, c.world_seed, c.design_seed)[p["sid"]]
	return out


func _count(all: Dictionary, pairs: Dictionary, empty: Dictionary, n: Dictionary) -> void:
	var sids := all.keys()
	for i in sids.size():
		var a: Dictionary = all[sids[i]]
		var size := PlaceCharacter.size_of(a["tier"])
		n[size] = int(n.get(size, 0)) + 1
		for s: String in PlaceCharacter.SLOTS:
			if String(a[s]) == "":
				empty["%s|%s" % [size, s]] = int(empty.get("%s|%s" % [size, s], 0)) + 1
		for j in range(i + 1, sids.size()):
			var b: Dictionary = all[sids[j]]
			for s2: String in ["niche", "form", "niche and form", "landmark", "custom", "trait", "poi"]:
				for g: String in ["any two"] + ([size] if size == PlaceCharacter.size_of(b["tier"]) else []):
					var r: Array = pairs.get_or_add("%s|%s" % [g, s2], [0, 0])
					var same: bool = a["niche"] == b["niche"] and a["form"] == b["form"] and a["middle"] == b["middle"] if s2 == "niche and form" else a[s2] == b[s2] and String(a[s2]) != ""
					r[0] = int(r[0]) + int(same)
					r[1] = int(r[1]) + 1


func _say(c: RefCounted, pr: String, sd: int, p: Dictionary, ch: Dictionary, raw: bool) -> void:
	var r: Dictionary = p["rec"]
	print("PLACE | %s %d | %s | %s | %s | %s | %s | %s | %s | %s |" % [pr, sd, r["name"], PlaceCharacter.size_of(ch["tier"]), ch["niche"], (ch["form"] + " " + ch["middle"]).strip_edges(), ch["landmark"], ch["custom"], ch["trait"], ch["poi"]])
	if raw:
		print("  RAW %s %s shape '%s' pattern %s centre %s net %s walls %s houses %d people %d keepers %d pieces %s" % [r["culture"], r["biome"], r.get("shape", ""), r.get("pattern", ""), r.get("centre", ""), str(r.get("net", "")).left(40), str(r.get("walls", "")).length() > 4,
			(r["buildings"] as Array).size(), (p["cast"]["residents"] as Array).size(), PlaceCharacter.people(p, c.design_seed).size(), str((r["centre_pieces"] as Array).map(func(x: Dictionary) -> String: return x["type"]))])
	else:
		print("  SAID " + PlaceCharacter.line(ch, p["town"]))

extends RefCounted
## Cloud SK: plants a fault for the teachers' tests (never run alone).
## SK_TEACH_FAULT=<file>:<path>[=<json>], ";" between. file: "t" data/progression/skill_teachers.json, "s"
## game/items/data/sources.json, "b" the skill book's rules (rules.json `rules`; given by the test). Without a value the
## entry is taken out. A number in the path is a place in a list; a lesson can be named by its skill.


static func plant(book_rules: Dictionary) -> void:
	for f: String in OS.get_environment("SK_TEACH_FAULT").split(";", false):
		var kv := f.split("=", true, 1)
		var file := kv[0].get_slice(":", 0)
		if (file == "b") == book_rules.is_empty():      # asked once without them (the files), and for each book with its own
			continue
		var cur: Variant = {"t": SkillTeachers.rules(), "s": ItemSources.doc(), "b": book_rules}[file]
		var parts := kv[0].get_slice(":", 1).split(".")
		for i in parts.size() - 1:
			cur = _in(cur, parts[i])
		var k := parts[parts.size() - 1]
		if kv.size() > 1:
			cur[int(k) if cur is Array else k] = JSON.parse_string(kv[1])
		elif cur is Array:
			(cur as Array).remove_at(int(k))
		else:
			(cur as Dictionary).erase(k)
		print("planted fault: %s" % f)


static func _in(cur: Variant, part: String) -> Variant:
	if cur is Array:
		for r: Variant in cur:
			if r is Dictionary and String((r as Dictionary).get("skill", "")) == part:
				return r
		return cur[int(part)]
	return cur[part]

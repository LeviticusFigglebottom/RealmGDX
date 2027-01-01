extends SceneTree
## The places SiteComposer lays out, each proved to the rules of one laid out by hand (SitePresetProof), headless.
##   CO1  the document is written, and the plan that stands is made from it, not drawn in its stead
##   CO2  the plan's faults, the walk of every level, room to fight, the view of the end, one play from door to door behind shut doors
##   CO3  the same name writes the same document, another seed another one; no room's row twice in a place
##   CO4  planted: a place whose lord's door asks for a key that lies behind it is caught
## `-- --ids=a,b` proves only those.
## godot --headless --path game --script res://world/dungeons/tests/test_site_composer.gd

const IDS := ["made_bearers_fire_1", "made_pumps_1", "made_undermining_1", "made_bearers_fire_2", "made_pumps_2", "made_undermining_2"]

var _good := 0
var _bad := 0


func _ok(ok: bool, id: String, what: String, got := "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, (" -- " + got) if got != "" else ""])
	_good += int(ok)
	_bad += int(not ok)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ids: Array = IDS
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--ids="):
			ids = Array(a.substr(6).split(","))
	for id: String in ids:
		_one(id)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_good, _good + _bad, _bad])
	quit(0 if _bad == 0 and _good > 0 else 1)


func _one(id: String) -> void:
	var D := SiteComposer.doc(id)
	var p := SitePresetProof.plan_for(id)
	var stands := not D.is_empty() and String(p.get("preset", "")) == id
	_ok(stands, "CO1:" + id, "written, and the plan stands on it", "%d levels, plan by \"%s\"" % [(D.get("levels", []) as Array).size(), String(p.get("preset", ""))])
	if not stands:
		return
	var w := SiteComposer.parts(id)
	var other := SiteComposer.doc(SiteComposer.id_of(String(w.idea), int(w.seed) + 1))
	_ok(str(D) == str(SiteComposer.doc(id)) and str(D.levels) != str(other.get("levels", [])), "CO3:" + id, "the same name, the same place; another seed, another")
	var labels := {}
	var twice: Array = []
	for lv: Dictionary in D.levels:
		for nm: String in lv.rooms:
			var l := String((lv.rooms[nm] as Dictionary).label)
			if labels.has(l):
				twice.append(l)
			labels[l] = true
	_ok(twice.is_empty(), "CO3:" + id, "%d rooms, none by the same name" % labels.size(), str(twice))
	for li in (p.levels as Array).size():
		print(SitePresetProof.draw(p, li))
	_none(id, "plan", SitePresetProof.plan_faults(p))
	var built := SitePresetProof.build(p)
	_none(id, "walk", SitePresetProof.walk_faults(p, built))
	_none(id, "space", SitePresetProof.space_faults(p, built))
	_none(id, "view", SitePresetProof.view_faults(p, built))
	_none(id, "play", SitePresetProof.play(p, built).why)
	var ill := p.duplicate(true)
	var hit := ""
	for lock: Dictionary in (ill.mission as Dictionary).locks:
		if hit == "":
			hit = String(lock.id)
			lock["key_room"] = String((ill.mission as Dictionary).boss.room)
	_ok(hit != "" and not SitePresetProof.plan_faults(ill).is_empty(), "CO4:" + id, "planted: the key of %s lies in the lord's own hall, and it is caught" % hit)


func _none(id: String, what: String, faults: Array) -> void:
	_ok(faults.is_empty(), "CO2:" + id, what, str(faults.slice(0, 12)) if not faults.is_empty() else "")

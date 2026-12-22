extends SceneTree
## ws6b gate (item 3): while a building is a live MatterSim site, exactly one drawable owns it.
## The town is drawn as merged craft chunks (VoxelOverworld: "Craft_%02d" per 64 m cell, Belorgard = cell 64, and the
## valley-wide "CraftGlow_all"). A stand-in overworld carries a town chunk with two buildings in it: a block standing
## where the cottage_nw prefab stands (its footprint box) and a neighbour 20 m away, plus a lit window of each in the
## glow mesh. ValleySiteDraw is bound to the caster (as LivingValley._bind_spells_ws6b binds it to the real overworld).
## Checks: the cottage wakes as a site -> the town chunk and the glow draw no triangle inside the cottage's box and the
## site's ValleyMatterView draws it (one owner); the neighbour is untouched; the site goes -> the town draws the
## cottage again as built and the site's view is gone (one owner).
## Part 2, the real town: the valley built with its visuals (ValleyWorld, seed 1; the town chunk keeps ws5b's `dress`
## index). The same ValleySiteDraw calls go through CraftCellPatch: while cottage_nw is a live site the town chunk
## leaves it out (site_state "hidden", its index range degenerate, collision kept), no main-thread slice of the patch
## is over 33 ms, and when the site goes the chunk draws exactly what it drew before (same digest).
## Run: godot --headless --path game --script res://scenes/valley/tests/test_valley_site_draw.gd  (exit = failures)

const Rig := preload("res://scenes/valley/tests/valley_magic_rig.gd")

var checks := 0
var fails := 0


class FakeOverworld extends Node3D:
	func _cell_key(_x: float, _z: float) -> int:
		return 64


func _initialize() -> void:
	var caster := ValleySpellCaster.new().setup({visuals = true, async_step = true})
	root.add_child(caster)
	var ow := FakeOverworld.new()
	ow.name = "Overworld"
	root.add_child(ow)
	var draw := ValleySiteDraw.new()
	caster.add_child(draw)
	draw.bind(ow, caster)
	# the town as built: needs the cottage's box, which comes from the site's own footprint (the prefab the town
	# draws); a throwaway build gives it, then the town chunk is made and the real site woken after it
	var probe := ValleyMatterSite.new().build({id = Rig.SITE.id, kind = Rig.SITE.type, seed = Rig.SITE.seed, xf = caster.site_xf(Rig.SITE)})
	var box := ValleySiteDraw.building_box_local(probe)
	var house_xf := probe.xf * Transform3D(Basis.from_scale(box.size * 0.9), box.get_center())
	var neighbour_xf := Transform3D(Basis.from_scale(Vector3(6, 5, 6)), probe.xf.origin + Vector3(20.0, 2.0, 0.0))
	var chunk := MeshInstance3D.new()
	chunk.name = "Craft_64"
	chunk.mesh = _boxes([house_xf, neighbour_xf])
	ow.add_child(chunk)
	var glow := MeshInstance3D.new()
	glow.name = "CraftGlow_all"
	glow.mesh = _boxes([probe.xf * Transform3D(Basis.from_scale(Vector3(0.4, 0.4, 0.1)), box.get_center()),
		Transform3D(Basis.from_scale(Vector3(0.4, 0.4, 0.1)), probe.xf.origin + Vector3(20.0, 2.0, 3.1))])
	ow.add_child(glow)
	var tris_total := _tris(chunk) + _tris(glow)
	var site := caster.add_site({id = Rig.SITE.id, kind = Rig.SITE.type, seed = Rig.SITE.seed, xf = caster.site_xf(Rig.SITE)})
	var built_in := draw.town_triangles_in(site)
	_ok(built_in > 0 and built_in < tris_total, "before the cut, the town draws the cottage (%d of %d triangles inside its box)" % [built_in, tris_total])
	var t0 := Time.get_ticks_usec()
	draw.finish()
	var finish_ms := (Time.get_ticks_usec() - t0) / 1000.0
	var view := caster.view_of(site.site_id) as ValleyMatterView
	var town_in := draw.town_triangles_in(site)
	var owners := (1 if town_in > 0 else 0) + (1 if view != null and view.drawn_chunks() > 0 else 0)
	print("draw log %s (worker cut finished in %.1f ms)" % [draw.log, finish_ms])
	_ok(String(draw.backend.get(site.site_id, "")) in ["mesh_cut", "craft_cell_patch"] and String(draw.owner_of.get(site.site_id, "")) == "matter",
		"the site woke: the building is the matter site's to draw (backend %s)" % draw.backend.get(site.site_id, ""))
	_ok(town_in == 0 and owners == 1, "while live, exactly one drawable owns the cottage: town triangles inside %d, matter view chunks %d" % [town_in, view.drawn_chunks() if view else 0])
	_ok(_tris(chunk) + _tris(glow) == tris_total - built_in, "the neighbour and its window are still drawn (%d triangles left of %d)" % [_tris(chunk) + _tris(glow), tris_total])
	var hide_ms := float(draw.log[0].ms) if not draw.log.is_empty() else -1.0
	_ok(hide_ms >= 0.0 and hide_ms < 33.3, "the hide costs the main thread %.2f ms on the frame the site wakes (the cut runs on a worker)" % hide_ms)
	caster.remove_site(site)
	draw.finish()
	var back_in := draw.town_triangles_in(site)
	var owners2 := (1 if back_in > 0 else 0) + (1 if caster.view_of(site.site_id) != null else 0)
	_ok(back_in == built_in and owners2 == 1 and String(draw.owner_of[site.site_id]) == "town",
		"the site went: the town draws the cottage again as built (%d triangles) and is its only drawable" % back_in)
	_ok(_tris(chunk) + _tris(glow) == tris_total, "the town chunk is whole again (%d triangles)" % (_tris(chunk) + _tris(glow)))
	root.remove_child(caster)
	caster.free()
	probe.dispose()
	root.remove_child(ow)
	ow.free()
	_real_town.call_deferred()


func _real_town() -> void:
	var sess := ValleySession.new()
	var boot := sess.boot({"seed": 1, "player_slots": [0]})
	_ok(bool(boot.get("ok", false)), "REAL: the valley session boots %s" % [boot.get("error", "")])
	var w := ValleyWorld.new()
	root.add_child(w)
	var t0 := Time.get_ticks_msec()
	w.build_valley(sess, 0, {region = false, build_visuals = true, enable_streamer = false, build_dungeon = false})
	print("built the valley with visuals in %d ms" % (Time.get_ticks_msec() - t0))
	var town := ValleyWorld._VoxelOverworldT.TOWN_KEY
	var caster := ValleySpellCaster.new().setup({visuals = true, async_step = true})
	root.add_child(caster)
	var draw := ValleySiteDraw.new()
	caster.add_child(draw)
	draw.bind(w.overworld, caster)
	var d0 := CraftCellPatch.cell_digest(w.overworld, town)
	var col0 := CraftCellPatch.cell_collision(w.overworld, town)
	_ok(CraftCellPatch.site_index(w.overworld, Rig.SITE.id) >= 0 and String(d0.hash) != "",
		"REAL: cottage_nw is a building of the town chunk (%d degenerate indices as built)" % int(d0.degenerate))
	var site := caster.add_site({id = Rig.SITE.id, kind = Rig.SITE.type, seed = Rig.SITE.seed, xf = caster.site_xf(Rig.SITE)})
	var slices := []
	while draw.busy():
		var t := Time.get_ticks_usec()
		draw.poll()
		slices.append((Time.get_ticks_usec() - t) / 1000.0)
		await process_frame
	var d1 := CraftCellPatch.cell_digest(w.overworld, town)
	var col1 := CraftCellPatch.cell_collision(w.overworld, town)
	var view := caster.view_of(site.site_id) as ValleyMatterView
	_ok(String(draw.backend.get(site.site_id, "")) == "craft_cell_patch" and CraftCellPatch.site_state(w.overworld, Rig.SITE.id) == "hidden"
		and int(d1.degenerate) > int(d0.degenerate) and d1.hash != d0.hash and view != null and view.drawn_chunks() > 0,
		"REAL: while the site is live the town chunk leaves cottage_nw out (CraftCellPatch, %d -> %d degenerate indices) and the site's view draws it (%d chunks)" % [int(d0.degenerate), int(d1.degenerate), view.drawn_chunks() if view else 0])
	_ok(col1.hash == col0.hash, "REAL: the town still collides with the cottage while MatterSim draws it (collision kept)")
	var worst := 0.0
	for ms: float in slices:
		worst = maxf(worst, ms)
	var applied: Array = draw.log.filter(func(e: Dictionary) -> bool: return String(e.op) == "applied")
	var slice_ms := float(applied[-1].main_max_ms) if not applied.is_empty() else 999.0
	print("REAL hide: %s; frames %d, worst poll %.2f ms" % [applied, slices.size(), worst])
	_ok(not applied.is_empty() and String(applied[-1].error) == "" and slice_ms < 33.3 and worst < 33.3,
		"REAL: the hide never held the main thread a whole frame (longest patch slice %.2f ms, worst poll %.2f ms over %d frames)" % [slice_ms, worst, slices.size()])
	caster.remove_site(site)
	while draw.busy():
		draw.poll()
		await process_frame
	var d2 := CraftCellPatch.cell_digest(w.overworld, town)
	_ok(CraftCellPatch.site_state(w.overworld, Rig.SITE.id) == "prefab" and d2.hash == d0.hash and caster.view_of(site.site_id) == null,
		"REAL: the site went: the town chunk draws cottage_nw exactly as built again (digest %s) and is its only drawable" % String(d2.hash).left(12))
	root.remove_child(caster)
	caster.free()
	w.queue_free()
	await process_frame
	await process_frame
	print("SUMMARY %s %d/%d" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks])
	quit(fails)


## Unit boxes put through each transform, as one indexed surface (a merged chunk).
static func _boxes(xfs: Array) -> ArrayMesh:
	var src := BoxMesh.new().get_mesh_arrays()
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for xf: Transform3D in xfs:
		var base := v.size()
		v.append_array(xf * (src[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		for i: int in (src[Mesh.ARRAY_INDEX] as PackedInt32Array):
			ix.append(base + i)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


static func _tris(mi: MeshInstance3D) -> int:
	var n := 0
	var m := mi.mesh as ArrayMesh
	for k in m.get_surface_count():
		n += (m.surface_get_arrays(k)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return n


func _ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print(("ok   " if c else "FAIL ") + what)

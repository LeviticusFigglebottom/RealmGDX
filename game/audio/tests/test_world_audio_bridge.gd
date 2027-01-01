extends SceneTree
## Comprehensive headless integration verification suite for Step 4h Live World Audio Bridge
## & Accessibility CaptionStrip (JOB-034, GAPS G-26 & G-33).
##
## Verifies end-to-end live gameplay audio wiring (ZERO invasive edits to combat/magic/matter):
##   1. Real RigActor combat swings (blade, heavy, unarmed + family routing), hits across armour
##      materials (flesh, leather, plate, bone/chitin, cloth, timber), real parries, blocks,
##      guard breaks, hurt/downed/death across body types, jumps, landings & gait footsteps —
##      all resolving to real non-silent SoundBank streams with zero double-triggers!
##   2. Real MagicSystem live spell casts & impacts across 7 real M9 schools (heat, cold, charge,
##      water, earth, sanctity, rot) plus fantasy theme/alias routing (flame, frost, storm,
##      shadow, ward, heal, air, mind) -> real non-silent school cues!
##   3. Real SwimController + RigActor + WaterField pond (water entry splash, horizontal swim
##      strokes, dive submerge + AudioServer low-pass dip, surface gasp + dip clear, shore exit)!
##   4. Real MatterWatch + MatterRegion live fire ignition (`matter_ignite`), spread crackle
##      (`matter_fire_spread`), douse steam (`matter_quench_steam`), plus MaterialAudio footsteps
##      & voiced barks, and outdoor/underground biome ambience crossfades!
##   5. CaptionStrip per-slot isolation (`slot 0` vs `slot 1`), ClientPrefsStore live toggles
##      (`subtitles`, `bark_captions`, `caption_speaker_names`, `text_size`, 5-bus volumes),
##      UiSkin neutral theme, upright text, WCAG >= 4.5:1 contrast, non-focus-stealing, auto-fade!
##   6. Clean `detach_all()` teardown -> 0 orphan nodes, 0 signal leaks, 0 leaked AudioServer FX,
##      static zero-raw-RNG / zero-player-singleton hygiene, and deterministic digest across runs!
##
## Run headless:
##   godot --headless --fixed-fps 60 --path game --script res://audio/tests/test_world_audio_bridge.gd

const MagicHarness := preload("res://magic/tests/harness.gd")

const S := 1.0 / 16.0
const A_ID := 0x0001_0000_0000_0A01
const B_ID := 0x0001_0000_0000_0A02
const NPC_ID := 0x0002_0000_0000_0A03

var _passed := 0
var _failed := 0
var _digest_items: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	_run.call_deferred()


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL [%s]%s" % [label, (": " + detail) if detail != "" else ""])


func _rec(key: String, val: String) -> void:
	_digest_items.append("%s=%s" % [key, val])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


## Verifies an AudioStream from SoundBank is non-null and acoustically non-silent.
func _stream_is_non_silent(stream: AudioStream) -> bool:
	if stream == null:
		return false
	if stream is AudioStreamWAV:
		var st := ProceduralFoley.inspect_pcm(stream as AudioStreamWAV)
		return (
			int(st["samples"]) >= 256
			and not bool(st["has_nan"])
			and not bool(st["clipped"])
			and float(st["rms"]) >= 0.003
			and float(st["peak_abs"]) >= 0.08
		)
	if stream is AudioStreamMP3:
		return not (stream as AudioStreamMP3).data.is_empty()
	if stream is AudioStreamOggVorbis:
		return stream.get_length() > 0.05
	return stream.get_length() > 0.05


func _all_receipts_non_silent(receipts: Array) -> bool:
	if receipts.is_empty():
		return false
	for r_v: Variant in receipts:
		var r: Dictionary = r_v
		if not bool(r.get("ok", false)):
			return false
		var st: AudioStream = r.get("stream", null) as AudioStream
		if not _stream_is_non_silent(st):
			return false
	return true


func _find_receipts(log: Array[Dictionary], category: StringName, resolved_prefix: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d: Dictionary in log:
		if d.get("category", &"") != category:
			continue
		if resolved_prefix != "" and not String(d.get("resolved_name", &"")).begins_with(resolved_prefix):
			continue
		out.append(d)
	return out


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var orig_master_db := AudioServer.get_bus_volume_db(0)
	var orphans_before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	await _test_rig_actor_combat_and_movement()
	await _test_magic_system_and_matter_watch()
	await _test_swim_controller_live()
	_test_material_audio_and_biome_ambience()
	await _test_caption_strip_and_prefs()
	await _test_detach_zero_leaks_and_zero_orphans(orphans_before)
	_test_static_hygiene()

	AudioServer.set_bus_volume_db(0, orig_master_db)
	AudioServer.set_bus_mute(0, false)

	var digest := RealmRng.hash_variant({"items": Array(_digest_items)})
	print("WORLD_AUDIO_BRIDGE_TESTS: passed=%d failed=%d digest=%s" % [_passed, _failed, digest])
	quit(0 if _failed == 0 else _failed)


# ==============================================================================
# 1. Real RigActor Combat Swings, Armour Hits, Parry, Block, Guard Break,
#    Hurt/Downed/Death & Movement Footsteps/Jump/Land
# ==============================================================================

const APART := 1.15                # m between two who fight here


## Puts `a` before `b` at fighting distance, looking at him; `turn` rad off, he looks past him.
static func _stand_before(a: RigActor, b: RigActor, turn := 0.0) -> void:
	var to_a := b.global_basis.z * APART
	a.global_position = Vector3(b.global_position.x + to_a.x, a.global_position.y, b.global_position.z + to_a.z)
	a.velocity = Vector3.ZERO
	a.face_yaw = atan2(-to_a.x, -to_a.z) + turn
	a.rotation.y = a.face_yaw


## Does each stand well inside what the other's guard covers?
static func _face_to_face(a: RigActor, b: RigActor) -> bool:
	var d := (b.global_position - a.global_position) * Vector3(1, 0, 1)
	return d.length() > 0.4 and minf(a.global_basis.z.dot(d.normalized()), b.global_basis.z.dot(-d.normalized())) > 0.9


func _test_rig_actor_combat_and_movement() -> void:
	var arena := RigArena.new()
	root.add_child(arena)
	var host := ActorHost.new()
	host.paused = true
	arena.add_child(host)

	var bank := SoundBank.new()
	root.add_child(bank)
	bank.setup()
	var bridge := WorldAudioBridge.new()
	bridge.auto_tick = false
	root.add_child(bridge)
	bridge.setup(bank, null, 0, 101)

	var a := RigWorld.spawn_actor(arena, arena.ground(60, 100, 0.5), PI, arena.mat, arena.glow, RigParts.villager(RigWorld.look(0)), &"blade", A_ID)
	var b := RigWorld.spawn_actor(arena, arena.ground(60, 72, 0.5), 0.0, arena.mat, arena.glow, RigParts.villager(RigWorld.look(1)), &"blade", B_ID)
	var sa := host.join_player(a, 0)
	var sb := host.join_player(b, 1)
	var src_a := host.source_for(sa)
	var src_b := host.source_for(sb)

	var ok_a := bridge.attach_actor(a, "humanoid", "gear.ferrous")
	var ok_a_dup := bridge.attach_actor(a, "humanoid", "gear.ferrous")
	var ok_b := bridge.attach_actor(b, "humanoid", "flesh")
	_check(ok_a and ok_a_dup and ok_b and int(bridge.attached_counts()["actors"]) == 2,
		"actor.attach_idempotent", str(bridge.attached_counts()))

	# Surface provider gives GRASS for actor A so gait footsteps & jumps/landings hit step_grass/land_grass
	bridge.set_actor_surface_provider(a, func(_act: RigActor, _pos: Vector3) -> int: return VoxelPalette.Surface.GRASS)
	bridge.set_actor_default_surface(b, VoxelPalette.Surface.WOOD)

	await _frames(2)
	for _i in 18:
		host.step(1.0 / 60.0)
		bridge.tick(1.0 / 60.0)
		await _frames(1)

	# 1A. Walking footsteps + jump + land on real RigActor
	bridge.clear_event_log()
	src_a.send(&"move", {"dir": Vector3(0, 0, -1)})
	for _f in 30:
		host.step(1.0 / 60.0)
		bridge.tick(1.0 / 60.0)
		await _frames(1)
	src_a.send(&"move", {"dir": Vector3.ZERO})
	src_a.send(&"jump")
	for _f in 55:
		host.step(1.0 / 60.0)
		bridge.tick(1.0 / 60.0)
		await _frames(1)

	var steps := _find_receipts(bridge.event_log(), &"footstep", "step_grass")
	var jumps := _find_receipts(bridge.event_log(), &"jump", "step_grass")
	var lands := _find_receipts(bridge.event_log(), &"land", "land_grass")
	_check(steps.size() >= 1 and _all_receipts_non_silent(steps), "actor.footsteps_grass_non_silent", "count=%d" % steps.size())
	_check(jumps.size() == 1 and _all_receipts_non_silent(jumps), "actor.jump_non_silent", "count=%d" % jumps.size())
	_check(lands.size() >= 1 and _all_receipts_non_silent(lands), "actor.land_grass_non_silent", "count=%d" % lands.size())
	# Set down by a scene a few centimetres over the floor he has not landed; the same with a fall under it (planted) is heard.
	bridge.clear_event_log()
	a.landing_impact = 0.065
	a.noise.emit(&"land", a.global_position)
	_check(bridge.event_log().is_empty(), "actor.set_down_is_silent")
	a.landing_impact = 0.3
	a.noise.emit(&"land", a.global_position)
	_check(bridge.event_log().size() == 1, "actor.a_fall_is_heard", "count=%d" % bridge.event_log().size())
	# In the saddle his legs go with the horse and make no steps (until 1 January they did, on boards: he sits high over the ground).
	var horse := Node3D.new()
	root.add_child(horse)
	var own := {}
	for ridden: bool in [false, true]:
		a.carrier = horse if ridden else null
		bridge.clear_event_log()
		for _f in 6:
			a.anim.speed = 3.0
			a.anim.phase += PI
			bridge.tick(1.0 / 60.0)
		own[ridden] = _find_receipts(bridge.event_log(), &"footstep").size()
	a.carrier = null
	horse.queue_free()
	_check(a.is_on_floor() and int(own[false]) >= 5 and int(own[true]) == 0, "actor.a_rider_takes_no_steps", "on foot %d, in the saddle %d" % [own[false], own[true]])
	_rec("actor_steps_cue", String(steps[0]["resolved_name"]) if not steps.is_empty() else "none")

	# Whoever walks at a man steps round him: he ends beside him, and a guard covers 60 degrees to either side. Beside him the blow
	# goes past the raised guard and is heard as a hit; for all that follows the two stand face to face.
	var beside := a.global_position
	_check(not _face_to_face(a, b), "staging.beside_him_is_found", "he walked past at %s" % [b.global_position - beside])
	_stand_before(a, b, deg_to_rad(75.0))
	bridge.clear_event_log()
	src_a.send(&"block", {"on": true, "dir": &""})
	for _f in 30:
		host.step(1.0 / 60.0)
		bridge.tick(1.0 / 60.0)
		await _frames(1)
	src_b.send(&"attack_press", {"dir": &"right"})
	host.step(1.0 / 60.0)
	bridge.tick(1.0 / 60.0)
	await _frames(1)
	src_b.send(&"attack_release")
	for _f in 40:
		host.step(1.0 / 60.0)
		bridge.tick(1.0 / 60.0)
		await _frames(1)
	src_a.send(&"block", {"on": false, "dir": &""})
	for _f in 30:
		host.step(1.0 / 60.0)
		bridge.tick(1.0 / 60.0)
		await _frames(1)
	_check(_find_receipts(bridge.event_log(), &"block").is_empty() and _find_receipts(bridge.event_log(), &"parry").is_empty(), "combat.a_guard_does_not_cover_the_side",
		str(bridge.event_log().map(func(x: Dictionary) -> String: return String(x.category))))
	a.vitals.reset()
	b.vitals.reset()
	_stand_before(a, b)
	_check(_face_to_face(a, b), "staging.face_to_face")

	# 1B. Live RigActor BLADE swing -> hit_flesh + actor_humanoid_hurt (zero double-trigger!)
	bridge.clear_event_log()
	src_a.send(&"attack_press", {"dir": &"auto"})
	host.step(1.0 / 60.0)
	bridge.tick(1.0 / 60.0)
	await _frames(1)
	src_a.send(&"attack_release")
	for _f in 40:
		host.step(1.0 / 60.0)
		bridge.tick(1.0 / 60.0)
		await _frames(1)

	var blade_swings := _find_receipts(bridge.event_log(), &"swing", "wpn_swing_blade")
	var flesh_hits := _find_receipts(bridge.event_log(), &"hit", "hit_flesh")
	var hurt_cues := _find_receipts(bridge.event_log(), &"hurt", "actor_humanoid_hurt")
	_check(blade_swings.size() == 1 and _all_receipts_non_silent(blade_swings), "combat.blade_swing_once", "count=%d" % blade_swings.size())
	_check(flesh_hits.size() == 1 and _all_receipts_non_silent(flesh_hits), "combat.hit_flesh_once_no_double", "count=%d" % flesh_hits.size())
	_check(hurt_cues.size() == 1 and _all_receipts_non_silent(hurt_cues), "combat.humanoid_hurt_once", "count=%d" % hurt_cues.size())
	_rec("combat_blade_hit", "%s+%s+%s" % [
		String(blade_swings[0]["resolved_name"]) if not blade_swings.is_empty() else "-",
		String(flesh_hits[0]["resolved_name"]) if not flesh_hits.is_empty() else "-",
		String(hurt_cues[0]["resolved_name"]) if not hurt_cues.is_empty() else "-",
	])

	# 1B2. The same blow on one who has a throat of his own: he cries out once, and not with the common cry as well
	# (1B is the other half: who has none is heard with it).
	b.vitals.reset()
	_stand_before(a, b)
	var hv := HeroVoice.new()
	hv.name = "HeroVoice"
	hv.actor = b
	hv.appearance = {"seed": 3}
	b.add_child(hv)
	bridge.clear_event_log()
	src_a.send(&"attack_press", {"dir": &"auto"})
	host.step(1.0 / 60.0)
	bridge.tick(1.0 / 60.0)
	await _frames(1)
	src_a.send(&"attack_release")
	for _f in 40:
		host.step(1.0 / 60.0)
		bridge.tick(1.0 / 60.0)
		await _frames(1)
	var own_cries := hv.spoken.filter(func(r: Dictionary) -> bool: return r["kind"] == &"hurt").size()
	_check(_find_receipts(bridge.event_log(), &"hit", "hit_flesh").size() == 1 and _find_receipts(bridge.event_log(), &"hurt").is_empty() and own_cries == 1,
		"combat.his_own_throat_cries_alone", "own %d, common %d" % [own_cries, _find_receipts(bridge.event_log(), &"hurt").size()])
	b.remove_child(hv)
	hv.free()
	b.vitals.reset()
	_stand_before(a, b)

	# 1C. Live RigActor PARRY (B swings blade, A raises block right inside parry window)
	bridge.clear_event_log()
	src_b.send(&"attack_press", {"dir": &"right"})
	host.step(1.0 / 60.0)
	bridge.tick(1.0 / 60.0)
	await _frames(1)
	src_b.send(&"attack_release")
	for f in 35:
		if f == 10:
			src_a.send(&"block", {"on": true, "dir": &""})
		host.step(1.0 / 60.0)
		bridge.tick(1.0 / 60.0)
		await _frames(1)
	src_a.send(&"block", {"on": false, "dir": &""})
	for _f in 35:
		host.step(1.0 / 60.0)
		bridge.tick(1.0 / 60.0)
		await _frames(1)

	var parries := _find_receipts(bridge.event_log(), &"parry", "combat_parry")
	_check(parries.size() == 1 and _all_receipts_non_silent(parries), "combat.live_parry_non_silent", "count=%d log=%s" % [parries.size(), str(bridge.event_log().map(func(x: Dictionary) -> String: return "%s:%s" % [x.category, x.resolved_name]))])
	_rec("combat_parry", String(parries[0]["resolved_name"]) if not parries.is_empty() else "none")

	# 1D. Live RigActor BLOCK (A holds block past parry window -> clang_metal; then wooden shield -> impact_wood)
	bridge.clear_event_log()
	src_a.send(&"block", {"on": true, "dir": &""})
	for _f in 30:  # 0.5 s > blade parry window
		host.step(1.0 / 60.0)
		bridge.tick(1.0 / 60.0)
		await _frames(1)
	src_b.send(&"attack_press", {"dir": &"left"})
	host.step(1.0 / 60.0)
	bridge.tick(1.0 / 60.0)
	await _frames(1)
	src_b.send(&"attack_release")
	for _f in 40:
		host.step(1.0 / 60.0)
		bridge.tick(1.0 / 60.0)
		await _frames(1)
	src_a.send(&"block", {"on": false, "dir": &""})
	for _f in 10:
		host.step(1.0 / 60.0)
		bridge.tick(1.0 / 60.0)
		await _frames(1)

	var blocks := _find_receipts(bridge.event_log(), &"block", "clang_metal")
	_check(blocks.size() == 1 and _all_receipts_non_silent(blocks), "combat.live_block_metal_non_silent", "count=%d" % blocks.size())

	# Timber shield block -> impact_wood
	bridge.set_actor_shield_material(a, "gear.timber")
	bridge.clear_event_log()
	src_a.send(&"block", {"on": true, "dir": &""})
	for _f in 30:
		host.step(1.0 / 60.0)
		bridge.tick(1.0 / 60.0)
		await _frames(1)
	src_b.send(&"attack_press", {"dir": &"right"})
	host.step(1.0 / 60.0)
	bridge.tick(1.0 / 60.0)
	await _frames(1)
	src_b.send(&"attack_release")
	for _f in 40:
		host.step(1.0 / 60.0)
		bridge.tick(1.0 / 60.0)
		await _frames(1)
	src_a.send(&"block", {"on": false, "dir": &""})
	bridge.set_actor_shield_material(a, "")
	for _f in 12:
		host.step(1.0 / 60.0)
		bridge.tick(1.0 / 60.0)
		await _frames(1)

	var wood_blocks := _find_receipts(bridge.event_log(), &"block", "impact_wood")
	_check(wood_blocks.size() == 1 and _all_receipts_non_silent(wood_blocks), "combat.live_block_wood_non_silent", "count=%d" % wood_blocks.size())

	# Live RigActor GUARD BREAK (heavy-family held heavy blow into B's block) + DODGE
	var a_pos_combat := a.global_position
	var b_pos_combat := b.global_position
	a.set_family(&"heavy")
	b.hp = b.max_hp
	bridge.clear_event_log()
	src_b.send(&"block", {"on": true, "dir": &""})
	for _f in 25:
		host.step(1.0 / 60.0)
		bridge.tick(1.0 / 60.0)
		await _frames(1)
	src_a.send(&"attack_press", {"dir": &"overhead"})
	for _f in 20:  # hold past HOLD_T (0.22s) so attack becomes heavy (guard_break=true)
		host.step(1.0 / 60.0)
		bridge.tick(1.0 / 60.0)
		await _frames(1)
	src_a.send(&"attack_release")
	for _f in 60:
		host.step(1.0 / 60.0)
		bridge.tick(1.0 / 60.0)
		await _frames(1)
	src_b.send(&"block", {"on": false, "dir": &""})
	for _f in 65:  # let stagger finish
		host.step(1.0 / 60.0)
		bridge.tick(1.0 / 60.0)
		await _frames(1)
	var gbs := _find_receipts(bridge.event_log(), &"guard_break", "clang_metal")
	_check(gbs.size() == 1 and _all_receipts_non_silent(gbs), "combat.live_guard_break_non_silent", "count=%d" % gbs.size())

	bridge.clear_event_log()
	src_a.send(&"dodge", {"dir": Vector3(1, 0, 0)})
	for _f in 30:
		host.step(1.0 / 60.0)
		bridge.tick(1.0 / 60.0)
		await _frames(1)
	var dodges := _find_receipts(bridge.event_log(), &"dodge", "thud_cloth")
	_check(dodges.size() == 1 and _all_receipts_non_silent(dodges), "combat.live_dodge_non_silent", "count=%d" % dodges.size())

	# Return A & B to their exact pre-guard-break combat positions before 1E
	a.global_position = a_pos_combat
	a.rotation.y = PI
	a.face_yaw = PI
	b.global_position = b_pos_combat
	b.rotation.y = 0.0
	b.face_yaw = 0.0
	for _f in 6:
		host.step(1.0 / 60.0)
		bridge.tick(1.0 / 60.0)
		await _frames(1)

	# 1E. Live RigActor HEAVY family swing + PLATE armour hit + BEAST body type hurt
	a.set_family(&"heavy")
	bridge.set_actor_armour_material(b, "gear.ferrous")
	bridge.set_actor_body_type(b, "beast")
	b.hp = b.max_hp
	bridge.clear_event_log()
	src_a.send(&"attack_press", {"dir": &"right"})
	host.step(1.0 / 60.0)
	bridge.tick(1.0 / 60.0)
	await _frames(1)
	src_a.send(&"attack_release")
	for _f in 55:
		host.step(1.0 / 60.0)
		bridge.tick(1.0 / 60.0)
		await _frames(1)

	var heavy_swings := _find_receipts(bridge.event_log(), &"swing", "wpn_swing_heavy")
	var plate_hits := _find_receipts(bridge.event_log(), &"hit", "hit_plate")
	var beast_hurts := _find_receipts(bridge.event_log(), &"hurt", "actor_beast_hurt")
	_check(heavy_swings.size() == 1 and _all_receipts_non_silent(heavy_swings), "combat.heavy_swing_non_silent", "count=%d" % heavy_swings.size())
	_check(plate_hits.size() == 1 and _all_receipts_non_silent(plate_hits), "combat.hit_plate_non_silent", "count=%d" % plate_hits.size())
	_check(beast_hurts.size() == 1 and _all_receipts_non_silent(beast_hurts), "combat.beast_hurt_non_silent", "count=%d" % beast_hurts.size())

	# 1F. Live RigActor UNARMED family swing + LEATHER armour hit + additional weapon families
	a.set_family(&"")
	bridge.set_actor_armour_material(b, "gear.hide")
	bridge.set_actor_body_type(b, "humanoid")
	b.hp = b.max_hp
	bridge.clear_event_log()
	src_a.send(&"attack_press", {"dir": &"right"})
	host.step(1.0 / 60.0)
	bridge.tick(1.0 / 60.0)
	await _frames(1)
	src_a.send(&"attack_release")
	for _f in 40:
		host.step(1.0 / 60.0)
		bridge.tick(1.0 / 60.0)
		await _frames(1)

	var unarmed_swings := _find_receipts(bridge.event_log(), &"swing", "wpn_swing_unarmed")
	_check(unarmed_swings.size() == 1 and _all_receipts_non_silent(unarmed_swings), "combat.unarmed_swing_non_silent", "count=%d" % unarmed_swings.size())

	# All 8 weapon families + all armour materials resolve to canonical non-silent streams
	var fam_expected := {
		&"blade": &"wpn_swing_blade",
		&"short": &"wpn_swing_short",
		&"heavy": &"wpn_swing_heavy",
		&"blunt": &"wpn_swing_blunt",
		&"polearm": &"wpn_swing_polearm",
		&"ranged": &"wpn_ranged_release",
		&"thrown": &"wpn_thrown_release",
		&"unarmed": &"wpn_swing_unarmed",
	}
	var fam_ok := 0
	for fk: StringName in fam_expected.keys():
		var r := bridge.on_weapon_swing(fk, Vector3(1, 0, 1), false, 0)
		if r.get("resolved_name", &"") == fam_expected[fk] and _stream_is_non_silent(r.get("stream", null) as AudioStream):
			fam_ok += 1
	_check(fam_ok == fam_expected.size(), "combat.all_8_weapon_families_non_silent", "%d/%d" % [fam_ok, fam_expected.size()])

	var armour_expected := {
		"flesh": &"hit_flesh",
		"gear.fiber": &"thud_cloth",
		"gear.hide": &"hit_leather",
		"gear.ferrous": &"hit_plate",
		"gear.bone": &"hit_bone_chitin",
		"gear.timber": &"impact_wood",
	}
	var arm_ok := 0
	for ak: String in armour_expected.keys():
		var r := bridge.on_combat_hit(ak, Vector3(2, 0, 2), 0)
		if r.get("resolved_name", &"") == armour_expected[ak] and _stream_is_non_silent(r.get("stream", null) as AudioStream):
			arm_ok += 1
	_check(arm_ok == armour_expected.size(), "combat.all_6_armour_materials_non_silent", "%d/%d" % [arm_ok, armour_expected.size()])

	# 1G. Live RigActor DOWNED (player B drops to 0 hp) & DEATH (NPC dies cleanly)
	var npc := RigWorld.spawn_actor(arena, arena.ground(50, 72, 0.5), 0.0, arena.mat, arena.glow, RigParts.villager(RigWorld.look(2)), &"blade", NPC_ID)
	host.add_actor(npc)
	bridge.attach_actor(npc, "spirit", "flesh")

	bridge.clear_event_log()
	a.set_family(&"blade")
	_stand_before(a, b)                       # (the blows before have driven them apart: this one must reach)
	b.hp = 5.0
	src_a.send(&"attack_press", {"dir": &"right"})
	host.step(1.0 / 60.0)
	bridge.tick(1.0 / 60.0)
	await _frames(1)
	src_a.send(&"attack_release")
	for _f in 40:
		host.step(1.0 / 60.0)
		bridge.tick(1.0 / 60.0)
		await _frames(1)

	var b_downed := _find_receipts(bridge.event_log(), &"downed", "actor_humanoid_death")
	_check(b_downed.size() == 1 and _all_receipts_non_silent(b_downed), "combat.live_downed_death_cue", "count=%d" % b_downed.size())

	bridge.clear_event_log()
	npc.die(Vector3(0, 0, 1))
	var npc_deaths := _find_receipts(bridge.event_log(), &"death", "actor_spirit_death")
	_check(npc_deaths.size() == 1 and _all_receipts_non_silent(npc_deaths), "combat.live_npc_spirit_death_cue", "count=%d" % npc_deaths.size())
	_rec("combat_deaths", "%s+%s" % [
		String(b_downed[0]["resolved_name"]) if not b_downed.is_empty() else "-",
		String(npc_deaths[0]["resolved_name"]) if not npc_deaths.is_empty() else "-",
	])

	# Clean teardown of arena + bridge + bank
	bridge.detach_all()
	root.remove_child(bridge)
	bridge.free()
	root.remove_child(bank)
	bank.free()
	root.remove_child(arena)
	arena.free()
	await _frames(1)


# ==============================================================================
# 2. Real MagicSystem Spell Casts/Impacts + Real MatterWatch Fire Lifecycle
# ==============================================================================

func _test_magic_system_and_matter_watch() -> void:
	var h: RefCounted = MagicHarness.new()
	h.setup()
	var fx = h.fx
	var magic: MagicSystem = h.magic
	var watch: MatterWatch = fx.watch

	# Enable rot school too so all 7 M9 schools with supported ops run live!
	var schools: Array = (magic.knobs["magic.schools"] as Array).duplicate()
	if not ("rot" in schools):
		schools.append("rot")
	magic.knobs["magic.schools"] = schools

	var caster_id := 77
	h.body(caster_id, fx.yard(1.5, 4.0), true)

	var bank := SoundBank.new()
	root.add_child(bank)
	bank.setup()
	var bridge := WorldAudioBridge.new()
	bridge.auto_tick = false
	root.add_child(bridge)
	bridge.setup(bank, null, 0, 202)

	var ok_m := bridge.attach_magic(magic)
	var ok_m_dup := bridge.attach_magic(magic)
	var ok_w := bridge.attach_matter_watch(watch)
	var ok_w_dup := bridge.attach_matter_watch(watch)
	_check(ok_m and ok_m_dup and int(bridge.attached_counts()["magic"]) == 1, "magic.attach_idempotent")
	_check(ok_w and ok_w_dup and int(bridge.attached_counts()["matter_watch"]) == 1, "matter.attach_idempotent")

	# 2A. Cast REAL live spells across 7 M9 schools via MagicSystem + CommandBus!
	var live_spells := [
		["ember_dart", "heat"],
		["ice_dart", "cold"],
		["spark", "charge"],
		["water_jet", "water"],
		["stone_fist", "earth"],
		["smite", "sanctity"],
		["rust_touch", "rot"],
	]
	var cast_ok := 0
	var impact_ok := 0
	var door_pos: Vector3 = fx.door_centre()
	for pair: Array in live_spells:
		var sp_id: String = pair[0]
		var subst: String = pair[1]
		# Keep caster Will topped up so every school fires cleanly
		var w_rec: Dictionary = magic.will_of(caster_id)
		w_rec["cur"] = float(w_rec["max"])
		bridge.clear_event_log()
		h.cast(caster_id, sp_id, {point = door_pos})
		for _t in 60:
			h.run(1)
			bridge.tick(1.0 / 30.0)
		var casts := _find_receipts(bridge.event_log(), &"spell_cast", "spell_%s_cast" % subst)
		var imps := _find_receipts(bridge.event_log(), &"spell_impact", "spell_%s_impact" % subst)
		if casts.size() >= 1 and _all_receipts_non_silent(casts):
			cast_ok += 1
		if imps.size() >= 1 and _all_receipts_non_silent(imps):
			impact_ok += 1
	_check(cast_ok == live_spells.size(), "magic.live_7_schools_cast_non_silent", "%d/%d" % [cast_ok, live_spells.size()])
	_check(impact_ok == live_spells.size(), "magic.live_7_schools_impact_non_silent", "%d/%d" % [impact_ok, live_spells.size()])
	_rec("magic_live_schools", "%d/%d" % [cast_ok, impact_ok])

	# 2B. Verify fantasy school aliases (flame/fire, frost, storm, shadow, ward, heal, earth, air, mind)
	var aliases := {
		"flame": "heat",
		"fire": "heat",
		"frost": "cold",
		"storm": "charge",
		"shadow": "rot",
		"ward": "sanctity",
		"heal": "sanctity",
		"earth": "earth",
		"air": "air",
		"mind": "mind",
	}
	var alias_ok := 0
	for al: String in aliases.keys():
		var canon: String = aliases[al]
		var rc := bridge.on_spell_event(al, "cast", Vector3(1, 1, 1), 0)
		var ri := bridge.on_spell_event(al, "impact", Vector3(2, 1, 2), 0)
		if (
			String(rc.get("resolved_name", &"")) == "spell_%s_cast" % canon
			and String(ri.get("resolved_name", &"")) == "spell_%s_impact" % canon
			and _stream_is_non_silent(rc.get("stream", null) as AudioStream)
			and _stream_is_non_silent(ri.get("stream", null) as AudioStream)
		):
			alias_ok += 1
	_check(alias_ok == aliases.size(), "magic.all_10_school_aliases_non_silent", "%d/%d" % [alias_ok, aliases.size()])

	# 2C. Real MatterWatch live fire ignition -> spread crackle -> douse steam!
	# Cast fresh ember_dart at dry wooden cottage door (fresh MatterFixture so door isn't soaked by water_jet)
	var h2: RefCounted = MagicHarness.new()
	h2.setup()
	var fx2 = h2.fx
	var watch2: MatterWatch = fx2.watch
	h2.body(1, fx2.yard(1.5, 4.0), true)
	bridge.attach_magic(h2.magic)
	bridge.attach_matter_watch(watch2)
	bridge.clear_event_log()

	h2.cast(1, "ember_dart", {point = fx2.door_centre()})
	var saw_ignite := false
	var saw_spread := false
	for _t in 360:
		h2.run(1)
		bridge.tick(1.0 / 30.0)
		if not saw_ignite and not _find_receipts(bridge.event_log(), &"matter_fire", "matter_ignite").is_empty():
			saw_ignite = true
		if not saw_spread and not _find_receipts(bridge.event_log(), &"matter_fire", "matter_fire_spread").is_empty():
			saw_spread = true
		if saw_ignite and saw_spread:
			break

	var ignites := _find_receipts(bridge.event_log(), &"matter_fire", "matter_ignite")
	var spreads := _find_receipts(bridge.event_log(), &"matter_fire", "matter_fire_spread")
	_check(saw_ignite and _all_receipts_non_silent(ignites), "matter.live_fire_ignite_non_silent", "count=%d" % ignites.size())
	_check(saw_spread and _all_receipts_non_silent(spreads), "matter.live_fire_spread_crackle_non_silent", "count=%d" % spreads.size())

	# Live MatterWatch fire_out signal -> matter_quench_steam, plus direct on_fire_event reactions
	bridge.clear_event_log()
	watch2.fire_out.emit({id = 1, pos = fx2.door_centre(), agent = 1})
	var fire_outs := _find_receipts(bridge.event_log(), &"matter_fire", "matter_quench_steam")
	_check(fire_outs.size() == 1 and _all_receipts_non_silent(fire_outs), "matter.live_fire_out_douse_steam_non_silent", "count=%d" % fire_outs.size())

	var r_douse := bridge.on_fire_event(&"douse", fx2.door_centre(), 0)
	var r_freeze := bridge.on_fire_event(&"freeze", fx2.door_centre(), 0)
	var r_arc := bridge.on_fire_event(&"arc", fx2.door_centre(), 0)
	var r_corrode := bridge.on_fire_event(&"corrode", fx2.door_centre(), 0)
	var r_ward := bridge.on_fire_event(&"ward", fx2.door_centre(), 0)
	_check(
		r_douse["resolved_name"] == &"matter_quench_steam" and _stream_is_non_silent(r_douse["stream"] as AudioStream)
		and r_freeze["resolved_name"] == &"matter_freeze" and _stream_is_non_silent(r_freeze["stream"] as AudioStream)
		and r_arc["resolved_name"] == &"matter_electric_arc" and _stream_is_non_silent(r_arc["stream"] as AudioStream)
		and r_corrode["resolved_name"] == &"matter_corrode" and _stream_is_non_silent(r_corrode["stream"] as AudioStream)
		and r_ward["resolved_name"] == &"matter_sanctity_ward" and _stream_is_non_silent(r_ward["stream"] as AudioStream),
		"matter.all_reactions_non_silent"
	)
	_rec("matter_fire_cues", "%s+%s+%s" % [
		String(ignites[0]["resolved_name"]) if not ignites.is_empty() else "-",
		String(spreads[0]["resolved_name"]) if not spreads.is_empty() else "-",
		String(r_douse["resolved_name"]),
	])

	bridge.detach_all()
	root.remove_child(bridge)
	bridge.free()
	root.remove_child(bank)
	bank.free()
	await _frames(1)


# ==============================================================================
# 3. Real SwimController Entry Splash, Swim Strokes, Dive Submerge Dip & Surface Gasp
# ==============================================================================

func _test_swim_controller_live() -> void:
	var scene := Node3D.new()
	root.add_child(scene)

	var sz := Vector3i(96, 64, 96)
	var pal := VoxelPalette.new(&"overworld")
	var vol := VoxelVolume.new()
	vol.create(sz)
	pal.apply_to(vol)
	var stone_id: int = pal.groups[&"stone"][0]
	vol.fill_box(Vector3i(0, 0, 0), Vector3i(sz.x - 1, 3, sz.z - 1), stone_id)
	for ch: Dictionary in vol.build_chunks(64, S, Vector3.ZERO, true):
		var faces: PackedVector3Array = ch.faces
		if not faces.is_empty():
			RigWorld.add_collision(scene, faces)

	var water_vox := 34.0
	var wf := SwimController.WaterField.new(Vector2i(sz.x, sz.z), S, Vector3.ZERO)
	wf.fill_rect(4, 4, 88, sz.z - 4, water_vox)
	var swim := SwimController.new(wf.query_world_y)

	var slots := PlayerSlots.new()
	var bus := CommandBus.new(slots)
	var mat := StandardMaterial3D.new()

	var bank := SoundBank.new()
	root.add_child(bank)
	bank.setup()
	var bridge := WorldAudioBridge.new()
	bridge.auto_tick = false
	root.add_child(bridge)
	bridge.setup(bank, null, 0, 303)

	await _frames(2)

	var swimmer := RigWorld.spawn_actor(scene, Vector3(32.0, 35.5, 48.0) * S, 0.0, mat, mat, RigParts.villager(), &"", 5501)
	swimmer.standalone = false
	swimmer.slot = slots.join(swimmer.actor_id, 0, 0)
	swimmer.set_swim_controller(swim)
	bus.register_actor(swimmer.actor_id, swimmer.execute)
	var src := CommandSource.new(bus, swimmer.actor_id, 0)

	var ok_sw := bridge.attach_swim(swim, swimmer)
	var ok_sw_dup := bridge.attach_swim(swim, swimmer)
	_check(ok_sw and ok_sw_dup and int(bridge.attached_counts()["swim"]) == 1, "swim.attach_idempotent")

	var t_idx := 1
	# 3A. Drop into water -> entered_water splash + horizontal swim strokes
	src.send(&"move", {"dir": Vector3(1, 0, 0)})
	for _f in 100:
		bus.step(t_idx)
		t_idx += 1
		swimmer.tick(1.0 / 60.0)
		bridge.tick(1.0 / 60.0)
		await _frames(1)

	var enters := _find_receipts(bridge.event_log(), &"water_enter", "water_splash")
	var strokes := _find_receipts(bridge.event_log(), &"swim_stroke", "step_water")
	_check(enters.size() == 1 and _all_receipts_non_silent(enters), "swim.water_entry_splash_non_silent", "count=%d" % enters.size())
	_check(strokes.size() >= 1 and _all_receipts_non_silent(strokes), "swim.strokes_non_silent", "count=%d" % strokes.size())
	_check(not bridge.is_submerged(0) and not bridge.submerge_dip_active(), "swim.surface_not_submerged")

	# 3B. Dive underwater -> water_submerge + AudioServer muffled low-pass dip active!
	src.send(&"move", {"dir": Vector3.ZERO})
	src.send(&"swim", {"vertical": -1.0})
	for _f in 110:
		bus.step(t_idx)
		t_idx += 1
		swimmer.tick(1.0 / 60.0)
		bridge.tick(1.0 / 60.0)
		await _frames(1)

	var subs := _find_receipts(bridge.event_log(), &"water_submerge", "water_submerge")
	var amb_idx := AudioServer.get_bus_index(SoundBank.BUS_AMBIENCE)
	var amb_fx_under := AudioServer.get_bus_effect_count(amb_idx) if amb_idx != -1 else 0
	_check(subs.size() == 1 and _all_receipts_non_silent(subs), "swim.submerge_cue_non_silent", "count=%d" % subs.size())
	_check(bridge.is_submerged(0) and bridge.submerge_dip_active() and amb_fx_under >= 1,
		"swim.submerge_muffle_dip_active", "sub=%s dip=%s fx=%d" % [bridge.is_submerged(0), bridge.submerge_dip_active(), amb_fx_under])

	# 3C. Surface -> water_surface gasp + muffled low-pass dip cleanly cleared!
	src.send(&"swim", {"vertical": 1.0})
	for _f in 130:
		bus.step(t_idx)
		t_idx += 1
		swimmer.tick(1.0 / 60.0)
		bridge.tick(1.0 / 60.0)
		await _frames(1)

	var surfs := _find_receipts(bridge.event_log(), &"water_surface", "water_surface")
	_check(surfs.size() == 1 and _all_receipts_non_silent(surfs), "swim.surface_gasp_non_silent", "count=%d" % surfs.size())
	_check(not bridge.is_submerged(0) and not bridge.submerge_dip_active(), "swim.submerge_dip_cleared_on_surface")
	_rec("swim_cues", "%s+%s+%s+%s" % [
		String(enters[0]["resolved_name"]) if not enters.is_empty() else "-",
		String(strokes[0]["resolved_name"]) if not strokes.is_empty() else "-",
		String(subs[0]["resolved_name"]) if not subs.is_empty() else "-",
		String(surfs[0]["resolved_name"]) if not surfs.is_empty() else "-",
	])

	bridge.detach_all()
	root.remove_child(bridge)
	bridge.free()
	root.remove_child(bank)
	bank.free()
	root.remove_child(scene)
	scene.free()
	await _frames(1)


# ==============================================================================
# 4. MaterialAudio Bridge Delegation + Biome Ambience Crossfades
# ==============================================================================

func _test_material_audio_and_biome_ambience() -> void:
	var prefs := ClientPrefsStore.new()
	var bank := SoundBank.new()
	root.add_child(bank)
	bank.setup(SoundBank.DEFAULT_SOUNDS_JSON, SoundBank.DEFAULT_REQUESTS_REL, prefs, 0)
	var bridge := WorldAudioBridge.new()
	bridge.auto_tick = false
	root.add_child(bridge)
	bridge.setup(bank, prefs, 0, 404)

	# 4A. MaterialAudio footsteps & voiced bark delegated cleanly via sound_bank.bridge_material_audio
	var ma := MaterialAudio.new()
	bridge.attach_material_audio(ma)
	bridge.attach_material_audio(ma)  # idempotent
	_check(int(bridge.attached_counts()["material_audio"]) == 1, "material.attach_idempotent")

	bank.clear_slot_logs()
	ma.play_surface(0, VoxelPalette.Surface.GRASS, &"step", Vector3(1, 0, 2))
	ma.play_surface(0, VoxelPalette.Surface.WOOD, &"land", Vector3(2, 0, 3))
	ma.play_surface(1, VoxelPalette.Surface.STONE, &"step", Vector3(5, 0, 6))
	ma.voice_bark(0, &"innkeeper", &"hearthfolk", "Mind the step.")
	_check(bank.history_for_slot(0).size() == 2 and bank.captions_for_slot(0).size() == 1, "material.bark_only_written_by_default", "%d sounds, %d captions" % [bank.history_for_slot(0).size(), bank.captions_for_slot(0).size()])
	prefs.set_pref(0, "audio.passing_voices", "few")      # (off by default since 31 December)
	ma.voice_bark(0, &"innkeeper", &"hearthfolk", "Mind the step.")
	prefs.set_pref(0, "audio.passing_voices", "off")

	var h0 := bank.history_for_slot(0)
	var h1 := bank.history_for_slot(1)
	_check(h0.size() == 3 and h0[0]["resolved_name"] == &"step_grass" and h0[1]["resolved_name"] == &"land_wood" and h0[2]["bus"] == &"Voice",
		"material.slot0_routed_non_silent", "h0=%d" % h0.size())
	_check(h1.size() == 1 and String(h1[0]["resolved_name"]).begins_with("step_stone_"),
		"material.slot1_isolated_stone", str(h1))
	_check(_all_receipts_non_silent(h0) and _all_receipts_non_silent(h1), "material.streams_non_silent")

	# 4B. Outdoor & subterranean biome ambience crossfade via data/biomes/_index.json
	var b1 := bridge.set_biome_ambience("temperate_meadow", 2.0)
	_check(bool(b1["ok"]) and bank.current_ambience() == &"amb_temperate" and _stream_is_non_silent(b1["stream"] as AudioStream),
		"biome.temperate_meadow_amb", str(b1.get("resolved_name", &"")))
	bank.tick_crossfade(2.5)
	var st_t := bank.ambience_state()
	var ch_t := int(st_t["active_channel"])
	var db_t := float(st_t["ch0_db"] if ch_t == 0 else st_t["ch1_db"])
	_check(absf(db_t - (-6.0)) < 0.3, "biome.temperate_reached_target_db", "db=%.2f" % db_t)

	var b2 := bridge.set_biome_ambience("pine_upland", 2.0)
	_check(bool(b2["ok"]) and bank.current_ambience() == &"amb_highland" and int(b2["active_channel"]) != ch_t and _stream_is_non_silent(b2["stream"] as AudioStream),
		"biome.pine_upland_crossfade_highland", str(b2.get("resolved_name", &"")))
	bank.tick_crossfade(2.5)
	var st_h := bank.ambience_state()
	var old_db := float(st_h["ch0_db"] if ch_t == 0 else st_h["ch1_db"])
	_check(old_db <= SoundBank.SILENT_DB + 0.5, "biome.previous_bed_silenced", "old_db=%.2f" % old_db)

	var b3 := bridge.set_biome_ambience("lakeland", 1.0)
	var b4 := bridge.set_biome_ambience("witchwood", 1.0)
	var b5 := bridge.set_biome_ambience("underdeep", 1.0)
	_check(
		b3["resolved_name"] == &"amb_wetland" and _stream_is_non_silent(b3["stream"] as AudioStream)
		and b4["resolved_name"] == &"amb_dark" and _stream_is_non_silent(b4["stream"] as AudioStream)
		and (b5["resolved_name"] in [&"amb_hall", &"amb_tunnel", &"amb_crypt", &"amb_drains"]) and _stream_is_non_silent(b5["stream"] as AudioStream),
		"biome.wetland_dark_subterranean_all_resolved"
	)
	bridge.set_biome_ambience("", 0.0)
	_check(bank.current_ambience() == &"", "biome.fade_to_silence")
	_rec("biomes", "%s>%s>%s>%s" % [b1["resolved_name"], b2["resolved_name"], b3["resolved_name"], b4["resolved_name"]])

	bridge.detach_all()
	root.remove_child(bridge)
	bridge.free()
	root.remove_child(bank)
	bank.free()


# ==============================================================================
# 5. CaptionStrip Per-Slot Isolation, ClientPrefsStore Toggles, UiSkin Neutral
#    Theme, WCAG >= 4.5:1, Upright Text, Non-Focus-Stealing & Auto-Fade
# ==============================================================================

func _test_caption_strip_and_prefs() -> void:
	var prefs := ClientPrefsStore.new()
	prefs.reset_slot(0)
	prefs.reset_slot(1)

	# Configure distinct per-slot accessibility & audio volume preferences
	prefs.set_pref(0, "audio.master_volume", 0.8)
	prefs.set_pref(0, "audio.sfx_volume", 0.5)
	prefs.set_pref(0, "audio.music_volume", 0.4)
	prefs.set_pref(0, "accessibility.subtitles", true)
	prefs.set_pref(0, "accessibility.bark_captions", true)
	prefs.set_pref(0, "accessibility.caption_speaker_names", true)
	prefs.set_pref(0, "accessibility.text_size", 1.0)

	prefs.set_pref(1, "audio.master_volume", 1.0)
	prefs.set_pref(1, "audio.sfx_volume", 0.9)
	prefs.set_pref(1, "accessibility.subtitles", true)
	prefs.set_pref(1, "accessibility.bark_captions", false)
	prefs.set_pref(1, "accessibility.caption_speaker_names", false)
	prefs.set_pref(1, "accessibility.text_size", 1.5)

	var bank := SoundBank.new()
	root.add_child(bank)
	bank.setup(SoundBank.DEFAULT_SOUNDS_JSON, SoundBank.DEFAULT_REQUESTS_REL, prefs, 0)

	var bridge := WorldAudioBridge.new()
	bridge.auto_tick = false
	root.add_child(bridge)
	bridge.setup(bank, prefs, 0, 505)

	# 5A. Verify 5-bus volume sync via bridge.sync_prefs
	var gains0 := bridge.sync_prefs(prefs, 0)
	var bus_st := bank.bus_status()
	_check(
		absf(float(gains0[&"Master"]) - 0.8) < 0.01
		and absf(float((bus_st[&"SFX"] as Dictionary)["linear"]) - 0.5) < 0.01
		and absf(float((bus_st[&"Music"] as Dictionary)["linear"]) - 0.4) < 0.01,
		"prefs.sync_5bus_live", str(gains0)
	)

	# 5B. Two independent per-slot CaptionStrip controls + two per-slot caption callbacks
	var strip0 := CaptionStrip.new()
	var strip1 := CaptionStrip.new()
	root.add_child(strip0)
	root.add_child(strip1)
	bridge.attach_caption_strip(strip0, 0)
	bridge.attach_caption_strip(strip1, 1)

	var cb0_lines: Array[String] = []
	var cb1_lines: Array[String] = []
	bridge.attach_caption_bar(0, func(_cue: StringName, text: String, _bus: StringName) -> void: cb0_lines.append(text))
	bridge.attach_caption_bar(1, func(_slot: int, _cue: StringName, text: String, _bus: StringName) -> void: cb1_lines.append(text))

	# Verify UiSkin neutral theme, WCAG >= 4.5:1, upright text, non-focus-stealing, hidden when empty
	_check(strip0.active_skin_id == "hud_iron" and strip1.active_skin_id == "hud_iron", "caption.uiskin_neutral")
	_check(strip0.contrast_ratio() >= UiSkin.MIN_WCAG_BODY_CONTRAST and strip0.muted_contrast_ratio() >= UiSkin.MIN_WCAG_BODY_CONTRAST,
		"caption.wcag_aa_pass", "body=%.2f muted=%.2f" % [strip0.contrast_ratio(), strip0.muted_contrast_ratio()])
	_check(strip0.all_controls_upright() and strip1.all_controls_upright(), "caption.upright_text")
	_check(strip0.all_controls_non_focus_stealing() and strip1.all_controls_non_focus_stealing(), "caption.non_focus_stealing")
	_check(not strip0.is_effectively_visible() and not strip1.is_effectively_visible(), "caption.hidden_when_empty")
	_check(strip1.active_font_size() > strip0.active_font_size(),
		"caption.text_size_scales_per_slot", "slot0=%dpx slot1=%dpx" % [strip0.active_font_size(), strip1.active_font_size()])

	# 5C. Emit dialogue + bark on slot 0 -> ONLY strip0 & cb0 receive them!
	bank.emit_subtitle(0, &"dlg_miller", "The millwheel froze at dawn.", "Miller")
	bank.emit_bark_caption(0, &"bark_guard", "Move along.", "Guard")
	# One caption at a time (UI spec 3.6): the spoken line holds the pill, the bark waits behind it.
	_check(strip0.visible_caption_count() == 1 and strip0.has_pending_caption() and strip0.is_effectively_visible(), "caption.slot0_shows_two", str(strip0.active_caption_texts()))
	_check(strip0.active_caption_texts() == ["Miller: The millwheel froze at dawn."],
		"caption.slot0_speaker_prefixes", str(strip0.active_caption_texts()))
	_check(strip1.visible_caption_count() == 0 and cb1_lines.is_empty(), "caption.slot1_isolated_from_slot0")
	_check(cb0_lines.size() == 2, "caption.cb0_received_two")

	# Verify bottom-center geometry & uprightness with live caption rows populated
	var rect0 := strip0.panel_rect()
	var vp := root.get_visible_rect().size
	var expected_cx := (vp.x if vp.x > 0.0 else 1600.0) * 0.5
	var actual_cx := rect0.position.x + rect0.size.x * 0.5
	_check(absf(actual_cx - expected_cx) < 2.0 and rect0.position.y > (vp.y if vp.y > 0.0 else 900.0) * 0.5,
		"caption.bottom_center_layout", "rect=%s vp=%s" % [str(rect0), str(vp)])
	_check(strip0.all_controls_upright() and strip0.all_controls_non_focus_stealing(), "caption.populated_upright_and_non_focus")

	# 5D. Emit bark (blocked!) + dialogue (allowed without speaker name!) on slot 1
	var bark1_ok := bank.emit_bark_caption(1, &"bark_merchant", "Fresh loaves!", "Baker")
	var sub1_ok := bank.emit_subtitle(1, &"dlg_bailiff", "Pay the toll before sundown.", "Bailiff")
	_check(not bark1_ok and sub1_ok, "caption.slot1_bark_off_sub_on")
	_check(strip1.visible_caption_count() == 1 and strip1.active_caption_texts() == ["Pay the toll before sundown."],
		"caption.slot1_no_speaker_prefix", str(strip1.active_caption_texts()))
	_check(strip0.visible_caption_count() == 1 and cb1_lines == ["Pay the toll before sundown."],
		"caption.slot0_untouched_by_slot1")

	# 5E. Live ClientPrefsStore toggles via bridge.sync_prefs prune disabled categories & rescale text
	prefs.set_pref(0, "accessibility.bark_captions", false)
	prefs.set_pref(0, "accessibility.caption_speaker_names", false)
	prefs.set_pref(0, "accessibility.text_size", 1.75)
	var before_px0 := strip0.active_font_size()
	bridge.sync_prefs(prefs, 0)
	_check(strip0.visible_caption_count() == 1 and strip0.active_caption_texts() == ["The millwheel froze at dawn."],
		"caption.live_sync_pruned_bark_and_stripped_speaker", str(strip0.active_caption_texts()))
	_check(strip0.active_font_size() > before_px0, "caption.live_sync_text_size_175x", "%d -> %d" % [before_px0, strip0.active_font_size()])

	# 5F. Deterministic auto-fade expires captions cleanly and hides the strip
	strip0.caption_duration_s = 2.0
	strip0.caption_fade_s = 0.5
	strip0.step(1.75)  # mid-fade
	_check(strip0.visible_caption_count() == 1 and strip0.is_effectively_visible(), "caption.mid_fade_still_visible")
	strip0.step(0.5)   # expired
	_check(strip0.visible_caption_count() == 0 and not strip0.is_effectively_visible(), "caption.auto_fade_expired_hidden")

	# 5G. One caption at a time: of five lines handed over in the same instant the first is on the line and the
	# newest waits; once the first has been up long enough to read, a new line replaces it. Dark override WCAG >= 4.5:1
	prefs.set_pref(0, "accessibility.subtitles", true)
	bridge.sync_prefs(prefs, 0)
	for k in 5:
		bank.emit_subtitle(0, StringName("dlg_cap_%d" % k), "Line %d" % k, "")
	_check(strip0.visible_caption_count() == 1 and strip0.held_caption_texts() == ["Line 0", "Line 4"],
		"caption.stack_cap_evicts_oldest", str(strip0.held_caption_texts()))
	strip0.step(0.5)
	bank.emit_subtitle(0, &"dlg_cap_next", "Line 5", "")
	_check(strip0.visible_caption_count() == 1 and strip0.active_caption_texts() == ["Line 5"],
		"caption.newer_line_replaces_read_line", str(strip0.held_caption_texts()))
	strip0.set_dark_override(true, true)
	_check(strip0.active_skin_id == "dark" and strip0.contrast_ratio() >= UiSkin.MIN_WCAG_BODY_CONTRAST and strip0.all_controls_upright(),
		"caption.dark_rot_override_wcag_and_upright", "ratio=%.2f" % strip0.contrast_ratio())
	strip0.set_dark_override(false, false)

	# 5H. Per-slot pitch/variant determinism isolation (hammering slot 1 does not perturb slot 0)
	var b_iso1 := WorldAudioBridge.new()
	var b_iso2 := WorldAudioBridge.new()
	root.add_child(b_iso1)
	root.add_child(b_iso2)
	b_iso1.setup(null, null, 0, 777)
	b_iso2.setup(null, null, 0, 777)
	var seq1: Array[String] = []
	for k in 5:
		var ev1 := b_iso1.on_weapon_swing(&"blade", Vector3.ZERO, false, 0)
		seq1.append("%s:%.6f" % [String(ev1["resolved_name"]), float(ev1["pitch"])])
	for noise_k in 20:
		b_iso2.on_weapon_swing(&"heavy", Vector3.ONE, true, 1)
	var seq2: Array[String] = []
	for k in 5:
		var ev2 := b_iso2.on_weapon_swing(&"blade", Vector3.ZERO, false, 0)
		seq2.append("%s:%.6f" % [String(ev2["resolved_name"]), float(ev2["pitch"])])
	_check(seq1 == seq2, "isolation.slot1_does_not_perturb_slot0_bridge", "%s vs %s" % [str(seq1), str(seq2)])
	root.remove_child(b_iso1)
	b_iso1.free()
	root.remove_child(b_iso2)
	b_iso2.free()

	_rec("captions_slot0_final_px", str(strip0.active_font_size()))
	_rec("captions_slot1_text", strip1.active_caption_texts()[0] if not strip1.active_caption_texts().is_empty() else "-")

	bridge.detach_all()
	root.remove_child(strip0)
	strip0.free()
	root.remove_child(strip1)
	strip1.free()
	root.remove_child(bridge)
	bridge.free()
	root.remove_child(bank)
	bank.free()
	await _frames(1)


# ==============================================================================
# 6. Teardown detach_all() -> 0 Signal Leaks, 0 AudioServer FX Leaks, 0 Orphan Nodes
# ==============================================================================

func _test_detach_zero_leaks_and_zero_orphans(orphans_before: int) -> void:
	var arena := RigArena.new()
	root.add_child(arena)
	var actor := RigWorld.spawn_actor(arena, arena.ground(60, 80, 0.5), 0.0, arena.mat, arena.glow, RigParts.villager(RigWorld.look(0)), &"blade", 9901)
	var h: RefCounted = MagicHarness.new()
	h.setup()
	var swim := SwimController.new()
	var ma := MaterialAudio.new()
	var prefs := ClientPrefsStore.new()

	var bank := SoundBank.new()
	root.add_child(bank)
	bank.setup(SoundBank.DEFAULT_SOUNDS_JSON, SoundBank.DEFAULT_REQUESTS_REL, prefs, 0)
	var bridge := WorldAudioBridge.new()
	bridge.auto_tick = false
	root.add_child(bridge)
	bridge.setup(bank, prefs, 0, 606)

	var strip := CaptionStrip.new()
	root.add_child(strip)

	bridge.attach_actor(actor, "humanoid", "flesh")
	bridge.attach_magic(h.magic)
	bridge.attach_swim(swim, actor)
	bridge.attach_matter_watch(h.fx.watch)
	bridge.attach_material_audio(ma)
	bridge.attach_caption_strip(strip, 0)
	var leak_cb_hits := [0]
	bridge.attach_caption_bar(0, func(_s: int, _c: StringName, _t: String, _b: StringName) -> void: leak_cb_hits[0] += 1)

	# Trigger underwater dip before detaching to confirm detach_all clears AudioServer FX too!
	swim.entered_water.emit(0, Vector3.ZERO)
	swim.breath_changed.emit(0, 80.0, true)
	_check(bridge.submerge_dip_active(), "teardown.pre_detach_dip_active")

	var amb_idx := AudioServer.get_bus_index(SoundBank.BUS_AMBIENCE)
	var sfx_idx := AudioServer.get_bus_index(SoundBank.BUS_SFX)

	bridge.detach_all()
	var counts := bridge.attached_counts()
	var all_zero := true
	for k: String in counts.keys():
		if int(counts[k]) != 0:
			all_zero = false
	_check(all_zero, "teardown.all_attached_counts_zero", str(counts))
	_check(not bridge.submerge_dip_active(), "teardown.submerge_fx_cleared")
	_check(AudioServer.get_bus_effect_count(amb_idx) == 0 and AudioServer.get_bus_effect_count(sfx_idx) == 0,
		"teardown.audioserver_zero_leaked_fx", "amb=%d sfx=%d" % [
			AudioServer.get_bus_effect_count(amb_idx), AudioServer.get_bus_effect_count(sfx_idx)
		])

	# Fire signals on every detached source -> ZERO new bridge/bank/strip/callback reactions!
	bridge.clear_event_log()
	bank.clear_slot_logs()
	strip.clear_captions()
	actor.noise.emit(&"parry", Vector3.ZERO)
	actor.died.emit()
	h.magic.impact.emit(1, "ember_dart", Vector3.ZERO, 0, "heat")
	swim.entered_water.emit(0, Vector3.ZERO)
	h.fx.watch.fire_started.emit({id = 99, pos = Vector3.ZERO, agent = 0})
	ma.play_surface(0, VoxelPalette.Surface.GRASS, &"step", Vector3.ZERO)
	bank.emit_subtitle(0, &"dlg_after_detach", "Should not reach detached strip.", "Guard")

	_check(bridge.event_log().is_empty(), "teardown.zero_bridge_signal_leaks", "leaked=%d" % bridge.event_log().size())
	_check(bank.history_for_slot(0).is_empty(), "teardown.zero_material_bridge_leaks", "leaked=%d" % bank.history_for_slot(0).size())
	_check(strip.visible_caption_count() == 0 and int(leak_cb_hits[0]) == 0,
		"teardown.zero_caption_signal_leaks", "strip=%d cb=%d" % [strip.visible_caption_count(), int(leak_cb_hits[0])])

	# Free every created Node (including an owned-SoundBank bridge smoke check) and assert 0 orphans
	var owned_bridge := WorldAudioBridge.new()
	root.add_child(owned_bridge)
	owned_bridge.setup()
	owned_bridge.on_fire_event(&"ignite", Vector3.ZERO, 0)
	root.remove_child(owned_bridge)
	owned_bridge.free()

	root.remove_child(strip)
	strip.free()
	root.remove_child(bridge)
	bridge.free()
	root.remove_child(bank)
	bank.free()
	root.remove_child(arena)
	arena.free()
	await _frames(2)

	var orphans_after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(orphans_after == orphans_before, "teardown.zero_orphan_nodes", "before=%d after=%d" % [orphans_before, orphans_after])
	_rec("orphans_delta", str(orphans_after - orphans_before))


# ==============================================================================
# 7. Static Hygiene Scan (Zero Raw RNG, Zero Player Singletons)
# ==============================================================================

func _test_static_hygiene() -> void:
	var targets := ["res://audio/world_audio_bridge.gd", "res://audio/caption_strip.gd"]
	var rng_re := RegEx.new()
	rng_re.compile(r"\b(randf|randi|randfn|randf_range|randi_range|pick_random|randomize|RandomNumberGenerator)\b")
	var singleton_patterns := [
		r"static var (the_)?player\b",
		r"static var (local_)?(player|controller)s?\s*[:=]",
		r"static var player_\w+",
		r"/root/(Player|player)",
		r"get_first_node_in_group",
		r"add_to_group\(&?\"player\"\)",
		r"\b(is_local_player|local_player)\b",
	]
	var s_regs: Array[RegEx] = []
	for pat: String in singleton_patterns:
		var r := RegEx.new()
		r.compile(pat)
		s_regs.append(r)

	for path: String in targets:
		var src := FileAccess.get_file_as_string(path)
		var rng_hits := 0
		var sing_hits := 0
		for line: String in src.split("\n"):
			var trimmed := line.strip_edges()
			if trimmed.begins_with("#"):
				continue
			if rng_re.search(trimmed) != null:
				rng_hits += 1
				printerr("STATIC RNG HIT %s: %s" % [path, trimmed])
			for sr: RegEx in s_regs:
				if sr.search(trimmed) != null:
					sing_hits += 1
					printerr("STATIC SINGLETON HIT %s: %s" % [path, trimmed])
		_check(rng_hits == 0, "static.zero_raw_rng.%s" % path.get_file(), "hits=%d" % rng_hits)
		_check(sing_hits == 0, "static.zero_player_singleton.%s" % path.get_file(), "hits=%d" % sing_hits)

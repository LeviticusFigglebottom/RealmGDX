class_name ValleyFireCrew
extends RefCounted
## The valley's bucket response (owner decision 8: "NPC firefighting is a required behaviour, visible to the player").
## Bridges the inn's FireResponse brain (matter/fire_response.gd, one per ValleyMatterSite) onto Belorgard's drawn
## residents (ai/valley_residents.gd):
##   - when a site wakes, every resident out and about within ValleySpellCaster.RESIDENT_REACH_M of it joins its fire
##     response, Bold by role (guards and the smith first, children never) and bolder for the house they live in;
##   - while FireResponse has a resident fetching, throwing or fleeing, the crew holds that resident's schedule
##     (ValleyResidents.external_hold) and walks the drawn body where the brain walks it (to the water butt, to
##     throwing range, away), on the ground, at walking speed, facing the intent's target;
##   - when the brain lets go (idle again), the hold is released and the schedule takes the resident back.
## Positions only: the brain's water and its Extinguish credit stay in FireResponse / MatterDeeds.

const BOLD_BY_ROLE := {"guard": 85, "blacksmith": 80, "farmer": 65, "baker": 60, "tavernkeep": 55, "priest": 50,
	"merchant": 45, "noble": 35, "child": 0}
const HOME_BONUS := 15

var caster: ValleySpellCaster
var residents: ValleyResidents
var _was := {}                      # resident id -> where the crew's brain had them a step ago
var by_id := {}                     # resident id (Agent.eid) -> Agent
## A bucket is emptied: from the hands, toward the fire (the scene draws the water and sounds it).
signal thrown(from: Vector3, to: Vector3)
var _buckets := {}                  # resident id -> MeshInstance3D while they fetch and throw
var _was_carrying := {}
static var _bucket_mesh: ArrayMesh


func bind(p_caster: ValleySpellCaster, p_residents: ValleyResidents) -> void:
	var zzt := Time.get_ticks_usec()
	caster = p_caster
	zzt = LoadTrace.zz(zzt, "valley_fire_crew.gd bind:31")
	residents = p_residents
	zzt = LoadTrace.zz(zzt, "valley_fire_crew.gd bind:32")
	caster.crew_sync = sync
	zzt = LoadTrace.zz(zzt, "valley_fire_crew.gd bind:33")
	caster.site_added.connect(_on_site)


func _on_site(site: ValleyMatterSite) -> void:
	var zzt := Time.get_ticks_usec()
	if residents == null or not is_instance_valid(residents):
		return
	zzt = LoadTrace.zz(zzt, "valley_fire_crew.gd _on_site:39")
	for a: ValleyResidents.Agent in residents.agents:
		if a.eid == 0 or caster.residents.has(a.eid) or a.seated:
			continue
		if a.phase != ValleyResidents.PH_WALK and a.phase != ValleyResidents.PH_AT:
			continue
		if a.pos.distance_to(site.xf.origin) > ValleySpellCaster.RESIDENT_REACH_M:
			continue
		var role := String(a.person.get("role", ""))
		var bold := int(BOLD_BY_ROLE.get(role, 50))
		if bold > 0 and String(a.person.get("home", "")) == site.site_id:
			bold += HOME_BONUS
		by_id[a.eid] = a
		caster.add_resident(a.eid, a.pos, {bold = bold, role = "fire_warden" if role == "guard" else ""})


## After every matter step (ValleySpellCaster.crew_sync).
func sync(_c: ValleySpellCaster) -> void:
	var zzt := Time.get_ticks_usec()
	if residents == null or not is_instance_valid(residents):
		return
	zzt = LoadTrace.zz(zzt, "valley_fire_crew.gd sync:58")
	for eid: int in by_id:
		var a: ValleyResidents.Agent = by_id[eid]
		var st := caster.resident_state(eid)
		if st.is_empty():
			continue
		var busy := StringName(st.state) != &"idle"
		if busy:
			residents.external_hold[eid] = true
			var to: Vector3 = st.pos
			# The crew's brain steps with the matter; the drawn body walks there between its steps (lane prod-motion).
			var was: Vector3 = _was.get(eid, a.pos)
			_was[eid] = to
			var look: Vector3 = st.target
			var yaw := a.glide_yaw
			if Vector2(look.x - a.pos.x, look.z - a.pos.z).length() > 0.05:
				yaw = atan2(look.x - a.pos.x, look.z - a.pos.z)
			residents.glide(a, to, Vector2(to.x - was.x, to.z - was.z).length() / ValleySpellCaster.STEP_DT, yaw)
			a.pose_kind = &""
			_carry(eid, a, st)
		else:
			_carry(eid, a, {})
			if residents.external_hold.has(eid):
				residents.external_hold.erase(eid)
				a.speed_now = 0.0
				_was.erase(eid)
			caster.set_resident_position(eid, a.pos)


## The bucket in a responder's hands from the butt to the fire (`st` {} or a flight: none), and the throw when it empties.
func _carry(eid: int, a: ValleyResidents.Agent, st: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var full := bool(st.get("carrying", false))
	zzt = LoadTrace.zz(zzt, "valley_fire_crew.gd _carry:89")
	var hand := a.pos + Vector3(sin(a.yaw), 0.0, cos(a.yaw)) * 0.34 + Vector3(0.0, 0.78, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_fire_crew.gd _carry:90")
	if bool(_was_carrying.get(eid, false)) and not full and not st.is_empty():
		thrown.emit(hand + Vector3(0.0, 0.25, 0.0), st.target as Vector3)
	zzt = LoadTrace.zz(zzt, "valley_fire_crew.gd _carry:92")
	_was_carrying[eid] = full
	zzt = LoadTrace.zz(zzt, "valley_fire_crew.gd _carry:93")
	if not caster.visuals:
		return
	zzt = LoadTrace.zz(zzt, "valley_fire_crew.gd _carry:95")
	var b: Variant = _buckets.get(eid, null)
	zzt = LoadTrace.zz(zzt, "valley_fire_crew.gd _carry:96")
	var want := not st.is_empty() and StringName(st.state) in [&"fetch", &"throw"]
	zzt = LoadTrace.zz(zzt, "valley_fire_crew.gd _carry:97")
	if not want:
		if b is Node and is_instance_valid(b):
			(b as Node).queue_free()
		_buckets.erase(eid)
		return
	zzt = LoadTrace.zz(zzt, "valley_fire_crew.gd _carry:102")
	if not (b is Node3D and is_instance_valid(b)):
		var mi := MeshInstance3D.new()
		mi.name = "Bucket_%d" % eid
		mi.mesh = _bucket()
		(caster.view_parent if caster.view_parent != null else caster as Node).add_child(mi)
		_buckets[eid] = mi
		b = mi
	zzt = LoadTrace.zz(zzt, "valley_fire_crew.gd _carry:109")
	(b as Node3D).global_position = hand
	zzt = LoadTrace.zz(zzt, "valley_fire_crew.gd _carry:110")
	(b as Node3D).rotation.y = a.yaw


## A staved bucket with two hoops and water in it, in 1/32 m voxels.
static func _bucket() -> ArrayMesh:
	var zzt := Time.get_ticks_usec()
	if _bucket_mesh != null:
		return _bucket_mesh
	zzt = LoadTrace.zz(zzt, "valley_fire_crew.gd _bucket:117")
	var pal := VoxelPalette.new(&"dungeon")
	zzt = LoadTrace.zz(zzt, "valley_fire_crew.gd _bucket:118")
	var v := VoxelVolume.new()
	zzt = LoadTrace.zz(zzt, "valley_fire_crew.gd _bucket:119")
	v.create(Vector3i(11, 13, 11))
	zzt = LoadTrace.zz(zzt, "valley_fire_crew.gd _bucket:120")
	pal.apply_to(v)
	zzt = LoadTrace.zz(zzt, "valley_fire_crew.gd _bucket:121")
	for y in 10:
		var r := 3.3 + y * 0.14
		for z in 11:
			for x in 11:
				var d := Vector2(x - 5, z - 5).length()
				if d <= r and (d > r - 1.1 or y == 0):
					v.set_voxel(x, y + 1, z, pal.pick(&"rust" if y in [2, 7] else &"dplank", x, y, z))
				elif d <= r and y == 7:
					v.set_voxel(x, y + 1, z, pal.pick(&"bathwater", x, y, z))
	zzt = LoadTrace.zz(zzt, "valley_fire_crew.gd _bucket:130")
	_bucket_mesh = v.build_mesh(Vector2i.ZERO, Vector2i(11, 11), 1.0 / 32.0, Vector3(-5.5, -6.0, -5.5))
	zzt = LoadTrace.zz(zzt, "valley_fire_crew.gd _bucket:131")
	var m := ShaderMaterial.new()
	zzt = LoadTrace.zz(zzt, "valley_fire_crew.gd _bucket:132")
	m.shader = load("res://shaders/voxel.gdshader")
	zzt = LoadTrace.zz(zzt, "valley_fire_crew.gd _bucket:133")
	for i in _bucket_mesh.get_surface_count():
		_bucket_mesh.surface_set_material(i, m)
	zzt = LoadTrace.zz(zzt, "valley_fire_crew.gd _bucket:135")
	return _bucket_mesh

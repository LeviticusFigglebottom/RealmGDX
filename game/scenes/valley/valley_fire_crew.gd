class_name ValleyFireCrew
extends RefCounted
## The valley's bucket response (owner decision 8: "NPC firefighting is a required behaviour, visible to the player").
## Bridges the inn's FireResponse brain (matter/fire_response.gd, one per ValleyMatterSite) onto Belorgard's drawn
## residents (ai/valley_residents.gd):
##   - when a site wakes, every resident out and about within ValleySpellCaster.RESIDENT_REACH_M of it joins its fire
##     response, Bold by role (guards and the smith first, children never) and bolder for the house they live in;
##   - while it burns, whoever is near NOW is called again every CALL_S: a house is awake long before it is lit, and those who passed it then
##     are elsewhere (a cottage burnt for a minute by daylight and nobody came; cloud SK, 30 December);
##   - while FireResponse has a resident fetching, throwing or fleeing, the crew holds that resident's schedule
##     (ValleyResidents.external_hold) and walks the drawn body where the brain walks it (to the water butt, to
##     throwing range, away), on the ground, at walking speed, facing the intent's target;
##   - when the brain lets go (idle again), the hold is released and the schedule takes the resident back.
## Positions only: the brain's water and its Extinguish credit stay in FireResponse / MatterDeeds.

const BOLD_BY_ROLE := {"guard": 85, "blacksmith": 80, "farmer": 65, "baker": 60, "tavernkeep": 55, "priest": 50,
	"merchant": 45, "noble": 35, "child": 0}
const HOME_BONUS := 15

const CALL_S := 2.0
static var planted_walks_on := false       # tests: as it was, who sees the fire goes on with his day for the twenty seconds before he acts
static var planted_once := false       # tests: only who was near as the house woke, as until 30 December

## The heat of a burning house has had this much of somebody's hundred: he is no helper any more, he is burnt (`burnt` says what follows).
const BURNT_AT := 30.0
var burnt := Callable()                # (ValleyResidents.Agent, harm) -> void
var _heat := {}                        # resident id -> harm taken from the fire so far
var _call_t := 0.0
var called := Callable()               # (ValleyResidents.Agent) -> void: who is in a talk is wanted at the fire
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
	caster = p_caster
	residents = p_residents
	caster.crew_sync = sync
	caster.site_added.connect(_on_site)
	caster.site_added.connect(func(s: ValleyMatterSite) -> void: s.actors.harmed.connect(_harmed))


## The matter's word that a body took harm: added up for the town's people, taken in after the step (sync).
func _harmed(id: int, amount: float, kind: StringName, _agent: int, _act: StringName, _with: Array) -> void:
	if by_id.has(id) and kind == &"heat":
		_heat[id] = float(_heat.get(id, 0.0)) + amount


func _take_the_burnt() -> void:
	for id: int in _heat.keys():
		if float(_heat[id]) < BURNT_AT or not burnt.is_valid():
			continue
		var a: ValleyResidents.Agent = by_id[id]
		var harm := float(_heat[id])
		_heat.erase(id)
		for s in caster.sites:                 # whatever he was at, he drops it
			if s.fire.responders.has(id):
				s.fire.responders[id]["state"] = &"idle"
		_carry(id, a, {})
		caster.release_resident(id)
		residents.external_hold.erase(id)
		a.speed_now = 0.0
		_was.erase(id)
		by_id.erase(id)
		burnt.call(a, harm)


func _on_site(site: ValleyMatterSite) -> void:
	_call(site)


## Those out and about near `site` join its fire response; with `burning` also who sits there, and who had been counted to another house.
func _call(site: ValleyMatterSite, burning := false) -> void:
	if residents == null or not is_instance_valid(residents):
		return
	for a: ValleyResidents.Agent in residents.agents:
		if a.eid == 0 or a.seated and not burning:
			continue
		if burning and called.is_valid() and a.pos.distance_to(site.xf.origin) <= ValleySpellCaster.RESIDENT_REACH_M:
			called.call(a)                       # (also who was counted to this house before: else she runs off and the talk stands open)
		if caster.residents.has(a.eid) and (not burning or String((caster.residents[a.eid] as Dictionary).site) == site.site_id):
			continue
		if burning and (a.hidden_as_duelist or residents.external_hold.has(a.eid)):
			continue
		if a.phase != ValleyResidents.PH_WALK and a.phase != ValleyResidents.PH_AT:
			continue
		if a.pos.distance_to(site.xf.origin) > ValleySpellCaster.RESIDENT_REACH_M:
			continue
		if burning and not caster.release_resident(a.eid):
			continue
		if burning and a.seated:
			residents.places.release_seat(a.key)
			a.seated = false
		var role := String(a.person.get("role", ""))
		var bold := int(BOLD_BY_ROLE.get(role, 50))
		if bold > 0 and String(a.person.get("home", "")) == site.site_id:
			bold += HOME_BONUS
		by_id[a.eid] = a
		caster.add_resident(a.eid, a.pos, {bold = bold, role = "fire_warden" if role == "guard" else ""})


## Is this one counted to a house that burns now?
func wants(eid: int) -> bool:
	var at := String((caster.residents.get(eid, {}) as Dictionary).get("site", "")) if by_id.has(eid) else ""
	return at != "" and caster.sites.any(func(s: ValleyMatterSite) -> bool: return s.site_id == at and not s.watch.fires.is_empty())


## After every matter step (ValleySpellCaster.crew_sync).
func sync(_c: ValleySpellCaster) -> void:
	if residents == null or not is_instance_valid(residents):
		return
	if not _heat.is_empty():
		_take_the_burnt()
	_call_t -= ValleySpellCaster.STEP_DT
	if _call_t <= 0.0 and not planted_once:
		_call_t = CALL_S
		for s in caster.sites:
			if not s.watch.fires.is_empty():
				_call(s, true)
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
		elif (st.looks as Vector3).is_finite() and not planted_walks_on:
			residents.external_hold[eid] = true
			residents.glide(a, a.pos, 0.0, atan2((st.looks as Vector3).x - a.pos.x, (st.looks as Vector3).z - a.pos.z))
			a.pose_kind = &""
			caster.set_resident_position(eid, a.pos)
		else:
			_carry(eid, a, {})
			if residents.external_hold.get(eid, null) is bool:      # (the crew's own hold; a talk's stays)
				residents.external_hold.erase(eid)
				a.speed_now = 0.0
				_was.erase(eid)
			caster.set_resident_position(eid, a.pos)


## The bucket in a responder's hands from the butt to the fire (`st` {} or a flight: none), and the throw when it empties.
func _carry(eid: int, a: ValleyResidents.Agent, st: Dictionary) -> void:
	var full := bool(st.get("carrying", false))
	var hand := a.pos + Vector3(sin(a.yaw), 0.0, cos(a.yaw)) * 0.34 + Vector3(0.0, 0.78, 0.0)
	if bool(_was_carrying.get(eid, false)) and not full and not st.is_empty():
		thrown.emit(hand + Vector3(0.0, 0.25, 0.0), st.target as Vector3)
	_was_carrying[eid] = full
	if not caster.visuals:
		return
	var b: Variant = _buckets.get(eid, null)
	var want := not st.is_empty() and StringName(st.state) in [&"fetch", &"throw"]
	if not want:
		if b is Node and is_instance_valid(b):
			(b as Node).queue_free()
		_buckets.erase(eid)
		return
	if not (b is Node3D and is_instance_valid(b)):
		var mi := MeshInstance3D.new()
		mi.name = "Bucket_%d" % eid
		mi.mesh = _bucket()
		(caster.view_parent if caster.view_parent != null else caster as Node).add_child(mi)
		_buckets[eid] = mi
		b = mi
	(b as Node3D).global_position = hand
	(b as Node3D).rotation.y = a.yaw


## A staved bucket with two hoops and water in it, in 1/32 m voxels.
static func _bucket() -> ArrayMesh:
	if _bucket_mesh != null:
		return _bucket_mesh
	var pal := VoxelPalette.new(&"dungeon")
	var v := VoxelVolume.new()
	v.create(Vector3i(11, 13, 11))
	pal.apply_to(v)
	for y in 10:
		var r := 3.3 + y * 0.14
		for z in 11:
			for x in 11:
				var d := Vector2(x - 5, z - 5).length()
				if d <= r and (d > r - 1.1 or y == 0):
					v.set_voxel(x, y + 1, z, pal.pick(&"rust" if y in [2, 7] else &"dplank", x, y, z))
				elif d <= r and y == 7:
					v.set_voxel(x, y + 1, z, pal.pick(&"bathwater", x, y, z))
	_bucket_mesh = v.build_mesh(Vector2i.ZERO, Vector2i(11, 11), 1.0 / 32.0, Vector3(-5.5, -6.0, -5.5))
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/voxel.gdshader")
	for i in _bucket_mesh.get_surface_count():
		_bucket_mesh.surface_set_material(i, m)
	return _bucket_mesh

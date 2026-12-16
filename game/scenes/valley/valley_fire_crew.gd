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
var by_id := {}                     # resident id (Agent.eid) -> Agent


func bind(p_caster: ValleySpellCaster, p_residents: ValleyResidents) -> void:
	caster = p_caster
	residents = p_residents
	caster.crew_sync = sync
	caster.site_added.connect(_on_site)


func _on_site(site: ValleyMatterSite) -> void:
	if residents == null or not is_instance_valid(residents):
		return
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
	if residents == null or not is_instance_valid(residents):
		return
	for eid: int in by_id:
		var a: ValleyResidents.Agent = by_id[eid]
		var st := caster.resident_state(eid)
		if st.is_empty():
			continue
		var busy := StringName(st.state) != &"idle"
		if busy:
			residents.external_hold[eid] = true
			var to: Vector3 = st.pos
			var step := Vector2(to.x - a.pos.x, to.z - a.pos.z)
			a.speed_now = step.length() / ValleySpellCaster.STEP_DT
			a.pos = residents.places.ground(Vector2(to.x, to.z)) if residents.places != null else to
			var look: Vector3 = st.target
			if Vector2(look.x - a.pos.x, look.z - a.pos.z).length() > 0.05:
				a.yaw = atan2(look.x - a.pos.x, look.z - a.pos.z)
			a.pose_kind = &""
		else:
			if residents.external_hold.has(eid):
				residents.external_hold.erase(eid)
				a.speed_now = 0.0
			caster.set_resident_position(eid, a.pos)

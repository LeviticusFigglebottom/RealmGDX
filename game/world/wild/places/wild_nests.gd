class_name WildNests
extends RefCounted
## Cloud Y part 4: nests, dens and hunting grounds as populations that move with the season, the world and the
## player (data/surfacing/wild_nests.json; docs/cloud/y/PLACES.md). Pure: no nodes, no session, no RNG of its own
## (draws are RealmRng, keyed by the caller's seed, the place, the day and the attempt).
##
## The mean and the loop back (VISION 2.1):
##   N lives on a logistic around K_eff: dN/day = r x season_growth x N x (1 - N / K_eff). A ground hunted thin
##   regrows toward K_eff on that curve (RECOVERY_LOGISTIC), fastest at half K, slowest near empty and near full.
## Disruptions that are causes:
##   season  spring breeds twice as fast (the brood pulse), winter does not breed and thins (winter_dieoff_per_day),
##           and winter hunger makes beasts roam wider (roam: more beasts on the roads);
##   world   famine sends poachers into the woods (K_eff x famine_k), war takes the hunters away (K_eff x war_k);
##   player  hunting takes from N; clearing a nest sets N to 0, stops its raids, and a new brood may settle after
##           resettle_days (founders beasts, once per clearing, never in winter).
## Bounds (fixed rules, named):
##   K_BAND        K_eff stays within k_band of K, so no world state empties or floods a ground on its own;
##   FLOOR_PAIRS   a ground is never hunted below floor_pairs breeding pairs: some always lie hidden, so the
##                 logistic always has something to regrow from (a hunting ground can be thinned, never killed);
##   N <= K_eff    the brood pulse cannot overshoot the land's keep;
##   one resettle  a cleared nest is resettled once per clearing; clearing it again restarts the wait.

const DATA_REL := "surfacing/wild_nests.json"
const SEASONS: Array[String] = ["spring", "summer", "autumn", "winter"]
## The rule's name, as the doc and the tests say it.
const RECOVERY_LOGISTIC := "dN/day = r * season_growth * N * (1 - N / K_eff)"
## LairSim's stage thresholds (lair_sim.gd STAGE_THRESHOLDS): N/K past each is the next stage.
const STAGE_THRESHOLDS: Array[float] = [0.10, 0.35, 0.70, 1.00]

static var _cache: Dictionary = {}

var data: Dictionary = {}
var model: Dictionary = {}
var by_id: Dictionary = {}     # id -> record (nests and grounds), with "kind" = "nest" | "ground"
## What the journey's rules put on the dens (JourneyWilds.den_scales, data/surfacing/journey_wilds.json): {keep, growth,
## raids, resettle, spring, hunger, world, game}, 1 where a rule says nothing. {} in a journey left alone.
var rules: Dictionary = {}
var ids: Array[String] = []    # nests then grounds, in data order


static func load_data(rel := DATA_REL) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = load_data_q119(rel)
	ValleyLife.QE("wild_nests.load_data", _qt)
	return _qr


static func load_data_q119(rel := DATA_REL) -> Dictionary:
	if _cache.has(rel):
		return _cache[rel]
	var d: Variant = DataRoot.load_json(rel)
	var out: Dictionary = d if d is Dictionary else {}
	_cache[rel] = out
	return out


func _init(p_data: Dictionary = {}) -> void:
	data = p_data if not p_data.is_empty() else load_data()
	model = data.get("model", {})
	for kind: String in ["nests", "grounds"]:
		for r_v: Variant in data.get(kind, []):
			if r_v is Dictionary:
				var r: Dictionary = (r_v as Dictionary).duplicate(true)
				r["kind"] = "nest" if kind == "nests" else "ground"
				by_id[String(r["id"])] = r
				ids.append(String(r["id"]))


## The wide country's own dens and grounds (WildCountryNests.plan rows), in place of any set before: they live by the
## same rules as the data's own. A state in the store whose id is not among them is kept there and does nothing.
func set_country(rows: Array) -> void:
	var _qt := ValleyLife.QB()
	set_country_q119(rows)
	ValleyLife.QE("wild_nests.set_country", _qt)


func set_country_q119(rows: Array) -> void:
	for id: String in ids.duplicate():
		if is_country(id):
			by_id.erase(id)
			ids.erase(id)
	for row: Dictionary in rows:
		by_id[String(row["id"])] = row["rec"]
		ids.append(String(row["id"]))


func is_country(id: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_country_q119(id)
	ValleyLife.QE("wild_nests.is_country", _qt)
	return _qr


func is_country_q119(id: String) -> bool:
	return String(rec(id).get("source", "")) == "country"


func rec(id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = rec_q119(id)
	ValleyLife.QE("wild_nests.rec", _qt)
	return _qr


func rec_q119(id: String) -> Dictionary:
	return by_id.get(id, {})


func words() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = words_q119()
	ValleyLife.QE("wild_nests.words", _qt)
	return _qr


func words_q119() -> Dictionary:
	return data.get("words", {})


# ------------------------------------------------------------------ calendar

## The journey's calendar (WeatherClimateSim.season_shift_days): a journey begun in winter has winter's beasts on its first day.
var season_shift := 0
var season_fixed := ""                                   # the one season of a journey without seasons
var season_len := WeatherClimateSim.DAYS_PER_SEASON      # its season's days (time.days_per_season)


func season_at(day: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = season_at_q119(day)
	ValleyLife.QE("wild_nests.season_at", _qt)
	return _qr


func season_at_q119(day: int) -> String:
	return season_fixed if season_fixed != "" else season_of_day(day + season_shift, season_len)


static func season_of_day(day: int, days_per := WeatherClimateSim.DAYS_PER_SEASON) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = season_of_day_q119(day, days_per)
	ValleyLife.QE("wild_nests.season_of_day", _qt)
	return _qr


static func season_of_day_q119(day: int, days_per := WeatherClimateSim.DAYS_PER_SEASON) -> String:
	return SEASONS[(posmod(day, WeatherClimateSim.DAYS_PER_YEAR) / days_per) % 4]


## How much the beasts move at this hour (activity_by_hour): dawn and dusk high, noon quiet.
func activity_at(hour: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = activity_at_q119(hour)
	ValleyLife.QE("wild_nests.activity_at", _qt)
	return _qr


func activity_at_q119(hour: float) -> float:
	for row_v: Variant in model.get("activity_by_hour", []):
		var row: Array = row_v
		if hour >= float(row[0]) and hour < float(row[1]):
			return float(row[2])
	return 1.0


func roam_of(season: String) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = roam_of_q119(season)
	ValleyLife.QE("wild_nests.roam_of", _qt)
	return _qr


func roam_of_q119(season: String) -> float:
	var r := float((model.get("roam", {}) as Dictionary).get(season, 1.0))
	return lerpf(1.0, r, rule("hunger")) if rules.has("hunger") else r


## The journey's multiplier on `what` (1 where its rules say nothing).
func rule(what: String) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = rule_q119(what)
	ValleyLife.QE("wild_nests.rule", _qt)
	return _qr


func rule_q119(what: String) -> float:
	return float(rules.get(what, 1.0))


## How much of its usual number the land keeps here: beasts of the dens and the game of the grounds have a rule each.
func _keep_of(id: String) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _keep_of_q119(id)
	ValleyLife.QE("wild_nests._keep_of", _qt)
	return _qr


func _keep_of_q119(id: String) -> float:
	return rule("game" if String(rec(id).get("kind", "")) == "ground" else "keep")


# ------------------------------------------------------------------ the population

func fresh_state(id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = fresh_state_q119(id)
	ValleyLife.QE("wild_nests.fresh_state", _qt)
	return _qr


func fresh_state_q119(id: String) -> Dictionary:
	var r := rec(id)
	return {"n": float(r.get("start", 0)) * _keep_of(id), "cleared_day": -1, "resettle_day": -1, "paused_until": -1, "hunted": 0, "day": -1}


## The land's keep for this place under the world's pressure, held inside K_BAND.
func k_eff(id: String, world: Dictionary) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = k_eff_q119(id, world)
	ValleyLife.QE("wild_nests.k_eff", _qt)
	return _qr


func k_eff_q119(id: String, world: Dictionary) -> float:
	var r := rec(id)
	var k := float(r.get("capacity", 1))
	var m := 1.0
	if bool(world.get("famine", false)):
		m *= maxf(0.0, lerpf(1.0, float(model.get("famine_k", 0.75)), rule("world")))
	if bool(world.get("war", false)):
		m *= lerpf(1.0, float(model.get("war_k", 1.15)), rule("world"))
	if bool(r.get("history", false)) and world.has("den"):       # as strong as the den is in the Chronicle (ValleyPlaces.history_den)
		m *= 0.8 + 0.4 * clampf(float(world["den"]) / float(model.get("den_full", 24)), 0.0, 1.0)
	var band: Array = model.get("k_band", [0.6, 1.2])
	return k * clampf(m, float(band[0]), float(band[1])) * _keep_of(id)


## The fewest a ground can be hunted down to (FLOOR_PAIRS); nests can be cleared to 0.
func floor_of(id: String) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = floor_of_q119(id)
	ValleyLife.QE("wild_nests.floor_of", _qt)
	return _qr


func floor_of_q119(id: String) -> float:
	return 2.0 * float(model.get("floor_pairs", 2)) if String(rec(id).get("kind", "")) == "ground" else 0.0


## One day of life at `day` (the state's "day" moves to it). Returns events ({kind: "resettled", id}).
func step_day(id: String, st: Dictionary, day: int, world: Dictionary) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = step_day_q119(id, st, day, world)
	ValleyLife.QE("wild_nests.step_day", _qt)
	return _qr


func step_day_q119(id: String, st: Dictionary, day: int, world: Dictionary) -> Array:
	var out: Array = []
	var r := rec(id)
	var season := season_at(day)
	var n := float(st.get("n", 0.0))
	var ke := k_eff(id, world)
	if int(st.get("resettle_day", -1)) >= 0 and day >= int(st["resettle_day"]) and n <= 0.0 and season != "winter" \
			and not (bool(r.get("history", false)) and int(world.get("den", 1)) <= 0):     # nobody lives there in the history yet
		n = float(r.get("founders", 2))
		st["resettle_day"] = -1
		out.append({"kind": "resettled", "id": id, "day": day})
	if n > 0.0:
		var g := float((model.get("season_growth", {}) as Dictionary).get(season, 1.0))
		if String(r.get("kind", "")) == "nest":
			g = (minf(g, 1.0) if rule("spring") <= 0.0 else g) * rule("growth")
		n += float(r.get("growth_r", 0.02)) * g * n * (1.0 - n / maxf(ke, 0.001))
		if season == "winter":
			n -= n * float(model.get("winter_dieoff_per_day", 0.0))
		n = clampf(n, minf(floor_of(id), n), ke)    # never past the land's keep; the floor only holds, never lifts
	st["n"] = snappedf(n, 0.0001)
	st["day"] = day
	return out


## Lives every day from the state's last day to `to_day` (at most max_catchup_days of them; older days are skipped
## as one jump, which the logistic forgives: it has long since come back to its mean).
func advance(id: String, st: Dictionary, to_day: int, world: Dictionary) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = advance_q119(id, st, to_day, world)
	ValleyLife.QE("wild_nests.advance", _qt)
	return _qr


func advance_q119(id: String, st: Dictionary, to_day: int, world: Dictionary) -> Array:
	var out: Array = []
	var from := int(st.get("day", -1))
	if from < 0:
		st["day"] = to_day
		return out
	var cap := int(model.get("max_catchup_days", 720))
	var d := maxi(from + 1, to_day - cap + 1)
	while d <= to_day:
		out.append_array(step_day(id, st, d, world))
		d += 1
	return out


## The player (or anyone) takes up to `count` beasts. Returns how many were taken (FLOOR_PAIRS on a ground).
func take(id: String, st: Dictionary, count: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = take_q119(id, st, count)
	ValleyLife.QE("wild_nests.take", _qt)
	return _qr


func take_q119(id: String, st: Dictionary, count: int) -> int:
	var n := float(st.get("n", 0.0))
	var room := maxf(0.0, n - floor_of(id))
	var got := mini(count, int(floor(room)))
	if got <= 0:
		return 0
	st["n"] = snappedf(n - float(got), 0.0001)
	st["hunted"] = int(st.get("hunted", 0)) + got
	return got


## Clears a nest at `day`: N to 0, raids stop, a new brood may settle after resettle_days.
func clear(id: String, st: Dictionary, day: int) -> void:
	var _qt := ValleyLife.QB()
	clear_q119(id, st, day)
	ValleyLife.QE("wild_nests.clear", _qt)


func clear_q119(id: String, st: Dictionary, day: int) -> void:
	st["n"] = 0.0
	st["cleared_day"] = day
	st["resettle_day"] = day + int(round(float(rec(id).get("resettle_days", 30)) * rule("resettle")))


func is_cleared(st: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_cleared_q119(st)
	ValleyLife.QE("wild_nests.is_cleared", _qt)
	return _qr


func is_cleared_q119(st: Dictionary) -> bool:
	return float(st.get("n", 0.0)) <= 0.0


## Raids paused (driven off) until `day` (exclusive).
func pause(st: Dictionary, until_day: int) -> void:
	var _qt := ValleyLife.QB()
	pause_q119(st, until_day)
	ValleyLife.QE("wild_nests.pause", _qt)


func pause_q119(st: Dictionary, until_day: int) -> void:
	st["paused_until"] = maxi(int(st.get("paused_until", -1)), until_day)


## LairSim's stage for N/K (0 sign .. 4 overflowing).
func stage_of(id: String, st: Dictionary) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = stage_of_q119(id, st)
	ValleyLife.QE("wild_nests.stage_of", _qt)
	return _qr


func stage_of_q119(id: String, st: Dictionary) -> int:
	var frac := float(st.get("n", 0.0)) / maxf(1.0, float(rec(id).get("capacity", 1)))
	var s := 0
	for t: float in STAGE_THRESHOLDS:
		if frac >= t:
			s += 1
	return s


## How much this nest presses on the roads now: N/K x roam(season) x activity(hour), 0 when empty or driven off.
func pressure(id: String, st: Dictionary, day: int, hour: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = pressure_q119(id, st, day, hour)
	ValleyLife.QE("wild_nests.pressure", _qt)
	return _qr


func pressure_q119(id: String, st: Dictionary, day: int, hour: float) -> float:
	if is_cleared(st) or int(st.get("paused_until", -1)) > day:
		return 0.0
	var frac := float(st.get("n", 0.0)) / maxf(1.0, float(rec(id).get("capacity", 1)))
	return frac * roam_of(season_at(day)) * activity_at(hour) * rule("raids")


## The chance a stalk succeeds: thick game and a moving hour help; reading the sign first helps more.
func stalk_chance(id: String, st: Dictionary, hour: float, tracked: bool) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = stalk_chance_q119(id, st, hour, tracked)
	ValleyLife.QE("wild_nests.stalk_chance", _qt)
	return _qr


func stalk_chance_q119(id: String, st: Dictionary, hour: float, tracked: bool) -> float:
	var frac := float(st.get("n", 0.0)) / maxf(1.0, float(rec(id).get("capacity", 1)))
	var p := 0.2 + 0.6 * frac * activity_at(hour)
	if tracked:
		p += 0.2
	return clampf(p, 0.05, 0.9)


## Snares set yesterday (or earlier) catch by how thick the ground is: 0..2.
func snare_catch(id: String, st: Dictionary, roll: float) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = snare_catch_q119(id, st, roll)
	ValleyLife.QE("wild_nests.snare_catch", _qt)
	return _qr


func snare_catch_q119(id: String, st: Dictionary, roll: float) -> int:
	var frac := float(st.get("n", 0.0)) / maxf(1.0, float(rec(id).get("capacity", 1)))
	return clampi(int(floor(frac * 2.0 + roll)), 0, 2)


## A word for how thick a ground is (ground_band).
func band_word(id: String, st: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = band_word_q119(id, st)
	ValleyLife.QE("wild_nests.band_word", _qt)
	return _qr


func band_word_q119(id: String, st: Dictionary) -> String:
	var bands: Array = words().get("ground_band", ["?"])
	var frac := float(st.get("n", 0.0)) / maxf(1.0, float(rec(id).get("capacity", 1)))
	return String(bands[clampi(int(floor(frac * float(bands.size()))), 0, bands.size() - 1)])

class_name TownPressure
extends RefCounted
## The walked town's shared weather of feeling (docs/VISION.md section 2.1, owner decision 2026-12-21): moods hold a
## living band only while nothing big happens. A siege, a famine, a fire, ruins, a war or unrest in the Chronicle's
## settlement push every resident's mood far out of that band; plenty pulls it up a little. PeopleSim eases each
## person toward it: fast into a crisis (about a day), slowly out of it (about a week), so a town remembers hard times.
##
## from_settlement(row, at_war) reads one get_settlements() row (fire, ruined, famine, plague, besieged, food_security,
## prosperity, unrest, bread_short) and whether its realm is at war, and returns {value, reasons}: value is a mood offset in
## [MIN, MAX], reasons the tokens behind it, worst first (presenters word them; the people never see numbers).

const MIN := -90
const MAX := 20

## Mood offset per cause. Hard-coded on purpose (fun first): a siege must feel like a siege in every preset.
const W_SIEGE := -35
const W_FAMINE := -20
const W_PLAGUE := -18        # cloud WE: the Chronicle's plague on the town's province (row.plague)
const W_FIRE := -25
const W_RUINS := -30          # at most; -6 - 4 per burned dwelling not yet rebuilt
const W_WAR := -12
const FOOD_SAFE := 0.6       # below this the larder worries people: (FOOD_SAFE - food_security) x W_HUNGER
const W_HUNGER := 80.0
const UNREST_CALM := 0.2     # above this, (unrest - UNREST_CALM) x W_UNREST
const W_UNREST := 50.0
const W_PLENTY := 30.0       # (prosperity - 0.5) x W_PLENTY, either way
const W_TYRANT := -20        # row.tyrant_fear (0..1, cloud Y VillainRoll.fear_of) x W_TYRANT: a tyrant's men in town
const STORY_CAP := 30        # row.story_mood (cloud MQ StoryEngine.mood: what the great stories' endings left), within +-STORY_CAP


static func from_settlement(row: Dictionary, at_war: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var parts: Array = []      # [offset, token]
	zzt = LoadTrace.zz(zzt, "town_pressure.gd from_settlement:33")
	if bool(row.get("besieged", false)):
		parts.append([W_SIEGE, "siege"])
	zzt = LoadTrace.zz(zzt, "town_pressure.gd from_settlement:35")
	if bool(row.get("famine", false)):
		parts.append([W_FAMINE, "famine"])
	zzt = LoadTrace.zz(zzt, "town_pressure.gd from_settlement:37")
	if bool(row.get("plague", false)):
		parts.append([W_PLAGUE, "plague"])
	zzt = LoadTrace.zz(zzt, "town_pressure.gd from_settlement:39")
	if bool(row.get("fire", false)):
		parts.append([W_FIRE, "fire"])
	zzt = LoadTrace.zz(zzt, "town_pressure.gd from_settlement:41")
	var ruined := int(row.get("ruined", 0))          # dwellings burned and not yet rebuilt
	zzt = LoadTrace.zz(zzt, "town_pressure.gd from_settlement:42")
	if ruined > 0:
		parts.append([maxi(W_RUINS, -6 - 4 * ruined), "ruins"])
	zzt = LoadTrace.zz(zzt, "town_pressure.gd from_settlement:44")
	if at_war:
		parts.append([W_WAR, "war"])
	zzt = LoadTrace.zz(zzt, "town_pressure.gd from_settlement:46")
	var fs := float(row.get("food_security", 1.0))
	zzt = LoadTrace.zz(zzt, "town_pressure.gd from_settlement:47")
	if fs < FOOD_SAFE:
		parts.append([int(round((fs - FOOD_SAFE) * W_HUNGER)), "hunger"])
	zzt = LoadTrace.zz(zzt, "town_pressure.gd from_settlement:49")
	var fear := clampf(float(row.get("tyrant_fear", 0.0)), 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "town_pressure.gd from_settlement:50")
	if fear > 0.0:
		parts.append([int(round(fear * W_TYRANT)), "tyrant"])
	zzt = LoadTrace.zz(zzt, "town_pressure.gd from_settlement:52")
	var story := clampi(int(row.get("story_mood", 0)), -STORY_CAP, STORY_CAP)
	zzt = LoadTrace.zz(zzt, "town_pressure.gd from_settlement:53")
	if story != 0:
		parts.append([story, "story"])
	zzt = LoadTrace.zz(zzt, "town_pressure.gd from_settlement:55")
	var un := float(row.get("unrest", 0.0))
	zzt = LoadTrace.zz(zzt, "town_pressure.gd from_settlement:56")
	if un > UNREST_CALM:
		parts.append([int(round((UNREST_CALM - un) * W_UNREST)), "unrest"])
	zzt = LoadTrace.zz(zzt, "town_pressure.gd from_settlement:58")
	var pr := float(row.get("prosperity", 0.5))
	zzt = LoadTrace.zz(zzt, "town_pressure.gd from_settlement:59")
	var plenty := int(round((pr - 0.5) * W_PLENTY))
	zzt = LoadTrace.zz(zzt, "town_pressure.gd from_settlement:60")
	if plenty != 0:
		parts.append([plenty, "plenty" if plenty > 0 else "want"])
	zzt = LoadTrace.zz(zzt, "town_pressure.gd from_settlement:62")
	parts.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]) or (int(a[0]) == int(b[0]) and String(a[1]) < String(b[1])))
	zzt = LoadTrace.zz(zzt, "town_pressure.gd from_settlement:63")
	var v := 0
	zzt = LoadTrace.zz(zzt, "town_pressure.gd from_settlement:64")
	var reasons: Array = []
	zzt = LoadTrace.zz(zzt, "town_pressure.gd from_settlement:65")
	for p: Array in parts:
		v += int(p[0])
		if int(p[0]) < 0 or String(p[1]) == "plenty":
			reasons.append(String(p[1]))
	# Wealth lifts the mood all the same, but nobody praises the harvest over an empty larder, a sickness, a fire or a siege.
	zzt = LoadTrace.zz(zzt, "town_pressure.gd from_settlement:70")
	for hard: String in ["hunger", "famine", "plague", "fire", "siege"]:
		if hard in reasons:
			reasons.erase("plenty")
	# Nor over a larder that is only just enough, nor while bread is short or dear (row.bread_short: ValleyDeeds): what is
	# said of plenty is said of barns.
	zzt = LoadTrace.zz(zzt, "town_pressure.gd from_settlement:75")
	if fs < FOOD_SAFE + LOOM_HUNGER or bool(row.get("bread_short", false)):
		reasons.erase("plenty")
	zzt = LoadTrace.zz(zzt, "town_pressure.gd from_settlement:77")
	return {"value": clampi(v, MIN, MAX), "reasons": reasons}


## What the town sees coming before it is here (the "it is coming" stage of TownStory): a realm at war whose town is
## not yet besieged fears a siege; a larder below FOOD_SAFE that is not yet a famine fears one; a larder close above
## FOOD_SAFE fears hunger; unrest just under UNREST_CALM fears trouble. Tokens are the same as from_settlement's.
const LOOM_HUNGER := 0.12    # food_security within this above FOOD_SAFE: hunger is coming
const LOOM_UNREST := 0.06    # unrest within this under UNREST_CALM: trouble is coming


static func looming(row: Dictionary, at_war: bool) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_pressure.gd looming:89")
	if at_war and not bool(row.get("besieged", false)):
		out.append("siege")
	zzt = LoadTrace.zz(zzt, "town_pressure.gd looming:91")
	var fs := float(row.get("food_security", 1.0))
	zzt = LoadTrace.zz(zzt, "town_pressure.gd looming:92")
	if fs < FOOD_SAFE and not bool(row.get("famine", false)):
		out.append("famine")
	elif fs >= FOOD_SAFE and fs < FOOD_SAFE + LOOM_HUNGER:
		out.append("hunger")
	zzt = LoadTrace.zz(zzt, "town_pressure.gd looming:96")
	var un := float(row.get("unrest", 0.0))
	zzt = LoadTrace.zz(zzt, "town_pressure.gd looming:97")
	if un <= UNREST_CALM and un > UNREST_CALM - LOOM_UNREST:
		out.append("unrest")
	zzt = LoadTrace.zz(zzt, "town_pressure.gd looming:99")
	return out


## One hour's step of the town's felt mood toward `target`, both in tenths of a mood point (PersonStore.town_mood
## keeps tenths so a slow recovery does not round away): falls fast (1/12 of the gap an hour, about a day), recovers
## slowly (1/96 of the gap an hour, at least 0.2: most of the way back in about a week).
static func ease(cur10: int, target10: int) -> int:
	var zzt := Time.get_ticks_usec()
	if target10 < cur10:
		return cur10 + mini(-1, (target10 - cur10) / 12)
	zzt = LoadTrace.zz(zzt, "town_pressure.gd ease:108")
	if target10 > cur10:
		return mini(target10, cur10 + maxi(2, (target10 - cur10) / 96))
	zzt = LoadTrace.zz(zzt, "town_pressure.gd ease:110")
	return cur10

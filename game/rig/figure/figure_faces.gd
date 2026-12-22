class_name FigureFaces
extends RefCounted
## Who somebody is, in numbers: the bones of a face and what lies on them, read by FigureHead (the skull), FaceMesh (eyes,
## brows, mouth) and FacePlay (how it moves).
##
## Three things make a face. The words of a look (jaw, nose, eyes, brows, mouth: lineage and the creator decide them), a
## TYPE from the table below (a whole face with a character of its own; kin mostly share one), and what is a person's own
## (a little of everything, from the seed). Age, sex and stoutness bend the result. Sizes are the head's units (1/16 m
## before RigPhysique's head size), heights above the neck joint: chin about 1, mouth 1.95, nose 2.9, eyes 3.85, crown 7.2.

const BASE := {
	wide = 1.0, tall = 1.0,                         # the skull: width, height
	brow_w = 2.5, cheek_w = 2.34, bone = 0.5, full = 0.0, hollow = 0.0,   # width at temple and cheek, cheekbone, padding, hollows
	jaw_w = 1.95, chin_w = 1.1, chin_y = 1.1, chin_z = 0.0, cleft = false, jowl = 0.0,
	ridge = 0.27,                                   # the ledge of the brow
	eye_x = 1.24, eye_y = 3.85, eye_w = 0.62, eye_up = 0.37, eye_lo = 0.27, tilt = 0.02, peak = -0.1, hood = 0.0, iris = 0.315, bag = 0.0, lash = 0.0,
	brow_y = 0.78, brow_x = 0.52, brow_l = 1.45, brow_h = 0.15, brow_arch = 0.13, brow_tilt = 0.0, brow_end = 0.35, one_brow = false,
	nose_l = 0.0, nose_z = 0.0, nose_w = 0.46, nose_tip = 0.44, nose_root = 0.29, hump = 0.0, turn = 0.0,
	mouth_y = 1.98, mouth_w = 0.80, lip_up = 0.15, lip_lo = 0.21, corner = 0.05, bow = 0.05, over = 0.0,
	ear = 1.0, ear_out = 0.0,
}

const JAW := {"narrow": {jaw_w = -0.08, chin_w = -0.05}, "square": {jaw_w = 0.26, chin_w = 0.38, chin_y = -0.08}, "round": {jaw_w = 0.12, chin_w = 0.16, chin_y = 0.1, full = 0.3}}
const NOSE := {"straight": {}, "button": {nose_l = 0.2, nose_tip = -0.02, nose_w = -0.04, turn = 0.22, nose_z = -0.1}, "broad": {nose_w = 0.2, nose_tip = 0.1, nose_root = 0.08, nose_z = -0.02},
	"long": {nose_l = -0.26, nose_z = 0.12, nose_w = -0.04}, "hooked": {nose_l = -0.14, hump = 0.24, nose_z = 0.08, turn = -0.14}}
const EYES := {"level": {}, "wide": {eye_up = 0.06, eye_lo = 0.03, iris = 0.02}, "narrow": {eye_up = -0.09, eye_lo = -0.05, eye_w = 0.03, tilt = 0.04}, "heavy": {hood = 0.35, eye_up = -0.05, bag = 0.3},
	"deep": {ridge = 0.07, brow_y = -0.1, eye_up = -0.03, bag = 0.25}, "close": {eye_x = -0.13, eye_w = -0.03}}
const BROWS := {"soft": {}, "thin": {brow_h = -0.06, brow_arch = 0.05}, "thick": {brow_h = 0.07, brow_arch = -0.03}, "heavy": {brow_h = 0.10, brow_arch = -0.06, brow_y = -0.09, brow_x = -0.1, ridge = 0.05}, "arched": {brow_arch = 0.14, brow_y = 0.05, brow_h = -0.02}}
## At rest nobody frowns: a hard life sets the mouth straight, it does not turn it down.
const MOUTH := {"neutral": {}, "thin": {lip_up = -0.07, lip_lo = -0.08, mouth_w = 0.04}, "full": {lip_up = 0.07, lip_lo = 0.09}, "wide": {mouth_w = 0.18}, "smile": {corner = 0.10, mouth_w = 0.05},
	"stern": {corner = -0.05, lip_up = -0.03, brow_tilt = -0.05}, "frown": {corner = -0.07, brow_tilt = -0.06}, "grim": {corner = -0.05, lip_up = -0.07, lip_lo = -0.06, mouth_w = 0.06}}
const CHIN := {"plain": {}, "cleft": {cleft = true}, "jut": {chin_z = 0.24, chin_y = -0.06}}

## Whole faces. `s` m, f or c (a child); the rest is added to the numbers above.
const TYPES := {
	"anvil": {s = "m", jaw_w = 0.32, chin_w = 0.34, chin_y = -0.12, ridge = 0.09, brow_h = 0.05, brow_y = -0.1, nose_w = 0.08, mouth_w = 0.12, eye_up = -0.04, wide = 0.03},
	"fox": {s = "m", jaw_w = -0.3, chin_w = -0.3, chin_y = -0.18, bone = 0.3, tilt = 0.16, eye_up = -0.07, brow_arch = 0.1, brow_tilt = 0.1, brow_h = -0.04, nose_l = -0.12, nose_w = -0.08, nose_z = 0.1, corner = 0.06, mouth_w = 0.08},
	"moon": {s = "m", full = 0.75, jaw_w = 0.2, chin_w = -0.1, chin_y = 0.18, cheek_w = 0.16, eye_w = -0.07, eye_x = -0.05, nose_l = 0.22, nose_tip = 0.05, brow_y = 0.12, mouth_w = -0.14, lip_lo = 0.05, tall = -0.03, jowl = 0.3},
	"hawk": {s = "m", hump = 0.3, nose_l = -0.2, nose_z = 0.2, turn = -0.1, hollow = 0.6, bone = 0.4, ridge = 0.1, brow_y = -0.12, brow_h = 0.05, eye_up = -0.05, eye_x = -0.06, lip_up = -0.06, jaw_w = -0.12, chin_y = -0.08},
	"ox": {s = "m", wide = 0.05, cheek_w = 0.2, jaw_w = 0.4, chin_w = 0.3, eye_x = 0.12, eye_w = -0.09, eye_up = -0.05, nose_w = 0.2, nose_tip = 0.12, nose_l = 0.12, lip_up = 0.08, lip_lo = 0.1, mouth_w = 0.18, brow_h = 0.06, tall = -0.04, jowl = 0.3},
	"heron": {s = "m", wide = -0.05, tall = 0.05, jaw_w = -0.25, cheek_w = -0.14, chin_y = -0.25, mouth_y = -0.12, nose_l = -0.3, nose_z = 0.12, brow_y = 0.12, brow_arch = 0.1, eye_lo = 0.05, tilt = -0.08, hood = 0.2, ear = 0.1},
	"ferret": {s = "m", eye_x = -0.17, eye_w = -0.11, chin_y = 0.22, chin_z = -0.3, chin_w = -0.25, jaw_w = -0.25, nose_l = -0.2, nose_z = 0.3, nose_w = -0.1, nose_tip = -0.06, over = 0.12, ear = 0.25, ear_out = 0.35, brow_h = -0.03, brow_x = -0.12},
	"squire": {s = "m", bone = 0.35, jaw_w = 0.08, cleft = true, eye_w = 0.04, brow_h = 0.03, nose_l = 0.02, lip_lo = 0.03, hollow = 0.15, brow_tilt = 0.03},
	"hound": {s = "m", tilt = -0.2, hood = 0.45, bag = 0.8, jowl = 0.8, chin_y = -0.1, nose_l = -0.22, nose_tip = 0.1, nose_w = 0.08, corner = -0.03, brow_tilt = 0.18, ear = 0.25, eye_lo = 0.05, cheek_w = -0.05},
	"pug": {s = "m", chin_z = 0.34, chin_w = 0.25, chin_y = 0.1, nose_l = 0.3, nose_z = -0.16, nose_w = 0.1, turn = 0.2, mouth_w = 0.2, over = -0.12, jaw_w = 0.2, eye_x = 0.06, eye_up = 0.05, tall = -0.03, brow_y = 0.04},
	"reed": {s = "m", wide = -0.07, cheek_w = -0.2, hollow = 0.8, jaw_w = -0.35, chin_w = -0.2, chin_y = -0.2, tall = 0.04, eye_w = -0.03, eye_up = 0.04, bag = 0.4, lip_up = -0.07, lip_lo = -0.08, mouth_w = -0.04, nose_w = -0.1, nose_root = -0.05, ear_out = 0.25},
	"bear": {s = "m", wide = 0.06, cheek_w = 0.15, ridge = 0.12, jaw_w = 0.25, chin_w = 0.15, full = 0.35, nose_tip = 0.16, nose_w = 0.14, nose_l = 0.05, brow_h = 0.1, brow_x = -0.14, brow_y = -0.04, eye_w = -0.06, corner = 0.05},
	"potter": {s = "m", nose_tip = 0.22, nose_w = 0.1, nose_z = 0.14, turn = 0.1, chin_y = 0.12, chin_w = -0.1, full = 0.4, ear = 0.2, ear_out = 0.3, mouth_w = 0.14, corner = 0.06, brow_arch = 0.1, brow_y = 0.1},
	"wolf": {s = "m", bone = 0.4, hollow = 0.4, tilt = 0.1, eye_up = -0.09, eye_lo = -0.04, ridge = 0.08, brow_tilt = -0.1, brow_h = 0.05, jaw_w = 0.18, chin_w = 0.1, nose_l = -0.1, one_brow = true, mouth_w = 0.1, lip_up = -0.05},
	"heart": {s = "f", brow_w = 0.1, chin_w = -0.3, jaw_w = -0.24, chin_y = 0.06, eye_w = 0.06, eye_up = 0.07, eye_lo = 0.03, nose_l = 0.12, mouth_w = -0.1, lip_lo = 0.05, brow_arch = 0.05},
	"apple": {s = "f", full = 0.7, cheek_w = 0.12, chin_y = 0.16, chin_w = 0.05, nose_l = 0.2, turn = 0.18, nose_tip = 0.03, corner = 0.08, mouth_w = 0.06, eye_up = -0.03, eye_lo = -0.04, brow_y = 0.06, tall = -0.02},
	"swan": {s = "f", wide = -0.05, tall = 0.03, bone = 0.4, chin_y = -0.16, cheek_w = -0.08, nose_l = -0.18, nose_w = -0.06, brow_arch = 0.16, brow_h = -0.03, hood = 0.25, tilt = 0.05, mouth_y = -0.06, hollow = 0.25},
	"cat": {s = "f", tilt = 0.24, eye_w = 0.05, eye_up = -0.02, cheek_w = 0.14, bone = 0.4, chin_w = -0.25, jaw_w = -0.16, chin_y = 0.1, lip_up = 0.05, lip_lo = 0.06, nose_l = 0.14, nose_w = -0.02, brow_tilt = 0.1, peak = 0.15, corner = 0.05},
	"matron": {s = "f", full = 0.5, jowl = 0.6, jaw_w = 0.26, chin_w = 0.2, cheek_w = 0.1, eye_up = -0.03, hood = 0.2, nose_w = 0.08, nose_tip = 0.07, lip_lo = 0.03, mouth_w = 0.08, corner = 0.05, brow_arch = 0.04},
	"flint": {s = "f", jaw_w = 0.24, chin_w = 0.3, brow_arch = -0.1, brow_h = 0.03, brow_y = -0.08, lip_up = -0.06, lip_lo = -0.06, mouth_w = 0.1, eye_up = -0.05, nose_l = -0.08, bone = 0.25, hollow = 0.2},
	"doe": {s = "f", eye_w = 0.1, eye_up = 0.11, eye_lo = 0.05, eye_x = 0.1, iris = 0.05, nose_l = 0.2, nose_tip = -0.05, nose_w = -0.06, mouth_w = -0.12, chin_y = 0.14, brow_y = 0.14, tilt = -0.03, full = 0.25},
	"raven": {s = "f", hump = 0.2, nose_l = -0.16, nose_z = 0.16, brow_h = 0.06, brow_x = -0.12, hood = 0.3, bone = 0.4, hollow = 0.35, lip_up = 0.02, chin_y = -0.08, eye_up = -0.02, brow_arch = 0.06},
	"willow": {s = "f", wide = -0.05, tilt = -0.14, brow_tilt = 0.16, eye_up = 0.03, bag = 0.3, chin_y = -0.18, chin_w = -0.18, jaw_w = -0.2, nose_l = -0.08, mouth_w = -0.08, hollow = 0.3, corner = -0.01},
	"sparrow": {s = "f", eye_x = -0.12, eye_w = -0.06, nose_z = 0.12, nose_w = -0.1, nose_tip = -0.08, turn = 0.12, chin_w = -0.3, jaw_w = -0.3, chin_y = 0.12, mouth_w = -0.16, brow_h = -0.04, brow_y = 0.08, wide = -0.03},
	"lioness": {s = "f", wide = 0.03, cheek_w = 0.12, bone = 0.4, nose_w = 0.14, nose_root = 0.08, nose_tip = 0.05, lip_up = 0.09, lip_lo = 0.12, mouth_w = 0.12, hood = 0.3, tilt = 0.08, jaw_w = 0.1, eye_x = 0.06},
	"goose": {s = "f", nose_z = 0.2, nose_tip = 0.12, nose_l = -0.06, chin_z = -0.22, chin_y = 0.18, chin_w = -0.15, over = 0.1, mouth_w = 0.12, corner = 0.08, brow_y = 0.14, brow_arch = 0.1, ear = 0.12, eye_up = 0.03},
	"imp": {s = "c", tilt = 0.14, nose_l = 0.02, turn = 0.2, corner = 0.1, mouth_w = 0.14, ear = 0.25, ear_out = 0.5, brow_tilt = 0.06, chin_w = -0.15, eye_x = -0.02},
	"dumpling": {s = "c", full = 0.9, cheek_w = 0.12, jaw_w = 0.12, chin_y = 0.08, mouth_w = -0.12, nose_tip = 0.04, eye_w = -0.05, tall = -0.02},
	"owl": {s = "c", eye_w = 0.07, eye_up = 0.09, eye_lo = 0.05, iris = 0.03, brow_y = 0.14, mouth_w = -0.1, chin_w = -0.1, nose_l = 0.04},
	"wren": {s = "c", wide = -0.04, chin_w = -0.25, jaw_w = -0.25, chin_y = -0.1, nose_l = -0.06, over = 0.1, brow_tilt = 0.1, ear = 0.1, mouth_w = 0.02},
	"bramble": {s = "c", brow_h = 0.05, brow_tilt = -0.05, jaw_w = 0.1, chin_w = 0.2, nose_w = 0.08, turn = 0.1, mouth_w = 0.1, lip_lo = 0.03},
}
## What a person's own seed may add to each number, either way.
const OWN := [["wide", 0.025], ["tall", 0.025], ["brow_w", 0.05], ["cheek_w", 0.08], ["jaw_w", 0.12], ["chin_w", 0.12], ["chin_y", 0.1], ["eye_x", 0.05], ["eye_w", 0.035], ["eye_up", 0.03], ["tilt", 0.05],
	["brow_y", 0.06], ["brow_h", 0.02], ["brow_arch", 0.05], ["brow_tilt", 0.05], ["nose_l", 0.1], ["nose_z", 0.07], ["nose_w", 0.05], ["nose_tip", 0.04], ["mouth_y", 0.05], ["mouth_w", 0.07],
	["lip_up", 0.025], ["lip_lo", 0.03], ["corner", 0.02], ["ear", 0.08], ["ear_out", 0.1]]
## What a face can be.
const LIMITS := [["wide", 0.86, 1.1], ["tall", 0.92, 1.08], ["cheek_w", 1.95, 2.62], ["jaw_w", 1.3, 2.7], ["chin_w", 0.6, 1.95], ["chin_y", 0.95, 1.5], ["eye_x", 1.0, 1.42], ["eye_w", 0.46, 0.76],
	["eye_up", 0.2, 0.55], ["eye_lo", 0.16, 0.38], ["tilt", -0.28, 0.3], ["hood", 0.0, 0.8], ["brow_h", 0.05, 0.33], ["brow_y", 0.5, 1.05], ["nose_w", 0.24, 0.78], ["nose_tip", 0.27, 0.66],
	["mouth_w", 0.5, 1.12], ["lip_up", 0.045, 0.3], ["lip_lo", 0.06, 0.34], ["mouth_y", 1.7, 2.15], ["full", 0.0, 1.2], ["hollow", 0.0, 1.0], ["jowl", 0.0, 1.0], ["ridge", 0.05, 0.42], ["bag", 0.0, 1.0],
	["brow_tilt", -0.14, 0.3], ["corner", -0.09, 0.18], ["ear_out", -0.1, 0.7]]

const _TEMPERS := [{}, {smile = 0.22, low = 0.1}, {lid = -0.14, brow = 0.05}, {smile = 0.1, skew = 0.3}, {brow = 0.22, lid = 0.05}, {brow_in = 0.25, lid = -0.05}, {low = 0.22, lid = -0.08}, {smile = 0.14, brow = 0.12}]


static func names_of(s: String) -> Array[String]:
	var out: Array[String] = []
	for k: String in TYPES:
		if str(TYPES[k].s) == s:
			out.append(k)
	return out


static func roll(sd: int, salt: int) -> float:
	var h := absi((sd * 73856093) ^ (salt * 19349663))
	h = (h ^ (h >> 13)) * 1274126177 & 0x7fffffff
	return float((h ^ (h >> 11)) % 10007) / 10007.0


static func _add(n: Dictionary, d: Dictionary, k := 1.0) -> void:
	for key: String in d:
		if d[key] is String:
			continue
		if d[key] is bool:
			n[key] = d[key]
		else:
			n[key] = float(n[key]) + float(d[key]) * k


## The numbers of a face. `f` is FigureSpec's face: sex, age, stout, seed, lineage and the words; `f.type` names a TYPE
## outright and `f.shape` adds to any number by name (named people, foes).
static func numbers(f: Dictionary) -> Dictionary:
	var n: Dictionary = BASE.duplicate()
	var age: String = f.get("age", "adult")
	var fem: bool = str(f.get("sex", "m")) == "f"
	var child := age == "child"
	var old := age == "elder"
	var sd := int(f.get("seed", 0))
	var stout := float(f.get("stout", 0.0))
	if child:
		_add(n, {cheek_w = -0.02, bone = -0.5, full = 0.45, jaw_w = 0.02, chin_w = 0.02, chin_y = 0.24, ridge = -0.19, eye_w = 0.06, eye_up = 0.07, eye_lo = 0.03, eye_y = -0.2, iris = 0.045,
			brow_y = 0.02, brow_h = -0.05, brow_l = -0.15, nose_l = 0.2, nose_z = -0.24, nose_w = -0.14, nose_tip = -0.09, nose_root = -0.05, turn = 0.12, mouth_y = -0.02, mouth_w = -0.13, lip_up = -0.03, lip_lo = -0.03, brow_w = -0.02, peak = 0.05})
	elif fem:
		_add(n, {wide = -0.05, cheek_w = -0.06, bone = -0.1, jaw_w = -0.2, chin_w = -0.2, chin_y = 0.05, ridge = -0.15, eye_w = 0.03, eye_up = 0.05, eye_lo = 0.01, tilt = 0.05, iris = 0.015, lash = 1.0,
			brow_y = 0.07, brow_h = -0.045, brow_arch = 0.06, brow_l = -0.05, nose_z = -0.12, nose_w = -0.08, nose_tip = -0.06, nose_root = -0.05, mouth_w = -0.04, lip_up = 0.06, lip_lo = 0.05, ear = -0.08})
	if age == "youth":
		_add(n, {bone = -0.2, full = 0.15, jaw_w = -0.06, chin_w = -0.06, ridge = -0.05, chin_y = 0.05})
	_add(n, JAW.get(f.get("jaw", "narrow"), {}), 0.8)
	_add(n, NOSE.get(f.get("nose", "straight"), {}), 0.6 if child else 1.0)
	_add(n, EYES.get(f.get("eyes", "level"), {}))
	_add(n, BROWS.get(f.get("brows", "soft"), {}), 0.5 if child else 1.0)
	_add(n, MOUTH.get(f.get("mouth", "neutral"), {}))
	_add(n, CHIN.get(f.get("chin", "plain"), {}))
	var t := type_of(f)
	if t != "":
		_add(n, TYPES[t])
	for i in OWN.size():
		n[OWN[i][0]] = float(n[OWN[i][0]]) + (roll(sd, 7 + i) + roll(sd, 108 + i) - 1.0) * float(OWN[i][1])
	# flesh and years
	n.cheek_w = float(n.cheek_w) + stout * (0.1 if fem else 0.13)
	n.jaw_w = float(n.jaw_w) + stout * (0.15 if fem else 0.2)
	if stout > 0.0:
		n.full = float(n.full) + stout * 0.45
		n.jowl = float(n.jowl) + maxf(stout - 0.3, 0.0) * 0.8
		n.eye_up = float(n.eye_up) - stout * 0.02
	else:
		n.hollow = float(n.hollow) - stout * 0.5
		n.bone = float(n.bone) - stout * 0.2
	if old:
		_add(n, {hollow = 0.35, jowl = 0.3, full = -0.2, hood = 0.3, bag = 0.6, eye_up = -0.03, nose_l = -0.1, nose_tip = 0.05, ear = 0.14, lip_up = -0.06, lip_lo = -0.06, brow_h = 0.03, brow_y = -0.03, tilt = -0.05, lash = -0.5})
		if roll(sd, 77) < 0.3:
			_add(n, {chin_z = 0.16, chin_y = 0.14, mouth_y = 0.08, lip_up = -0.03})     # few teeth left: the chin comes up toward the nose
	if f.get("wrinkles", false):
		n.bag = float(n.bag) + 0.2
	_add(n, f.get("shape", {}))
	if float(f.get("nose_size", 0.0)) > 0.0:
		n.nose_z = float(n.nose_z) + (float(f.nose_size) - 0.95) * 0.7
	for e: Array in LIMITS:
		n[e[0]] = clampf(float(n[e[0]]), e[1], e[2])
	if not ["frown", "grim", "stern"].has(str(f.get("mouth", ""))):
		n.corner = maxf(n.corner, -0.03)
	return n


static func type_of(f: Dictionary) -> String:
	if f.has("type"):
		return String(f.type)
	if f.get("no_type", false):
		return ""                      # the creator's own face: the words are the player's
	var sd := int(f.get("seed", 0))
	var lin := int(f.get("lineage", 0))
	var from := lin if lin != 0 and roll(sd, 3) < 0.6 else sd
	var all := names_of("c" if str(f.get("age", "adult")) == "child" else String(f.get("sex", "m")))
	return all[int(roll(from, 5) * all.size()) % all.size()]


## How a person looks when nothing happens (FacePlay's channels), by temper and seed. Never a frown.
static func temper(f: Dictionary) -> Dictionary:
	var out: Dictionary = (_TEMPERS[int(roll(int(f.get("seed", 0)), 41) * _TEMPERS.size()) % _TEMPERS.size()] as Dictionary).duplicate()
	match String(f.get("mouth", "")):
		"smile":
			out.smile = float(out.get("smile", 0.0)) + 0.25
		"stern", "grim", "frown":
			out = {lid = -0.08, brow_in = -0.18}
	return out

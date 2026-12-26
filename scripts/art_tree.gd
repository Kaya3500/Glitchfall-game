extends RefCounted

const ARTS := {
	"Fire": {"color": "ff6945", "tech": "Ember Bloom", "ult": "Solar Tide", "base": "Flare Cut"},
	"Frost": {"color": "72dfff", "tech": "Rime Field", "ult": "Winter Crown", "base": "Rime Cut"},
	"Lightning": {"color": "ffe16a", "tech": "Arc Relay", "ult": "Thunder Crown", "base": "Arc Cut"},
	"Void": {"color": "c68aff", "tech": "Gravity Well", "ult": "Event Horizon", "base": "Null Cut"},
}
const COMBO_DETAILS := {
	"Fire+Frost": "Inner ring deals extra damage. Burns and slows.",
	"Fire+Lightning": "Aimed targets take extra damage. Burns.",
	"Fire+Void": "Pulls nearby enemies inward and burns.",
	"Frost+Lightning": "Slowed targets take extra damage. Slows.",
	"Frost+Void": "Outer ring deals extra damage. Pulls and slows.",
	"Lightning+Void": "Aimed targets take extra damage. Pulls."
}
const ART_DETAILS := {
	"Fire": "Burns targets and leaves a damaging field.",
	"Frost": "Slows targets and creates a slowing field.",
	"Lightning": "Relays damage to nearby targets.",
	"Void": "Pulls enemies toward the field."
}
const NODES := ["Foundation", "Force", "Control", "Technique", "Ultimate"]
const DESCRIPTIONS := [
	"Starting art and elemental on-hit effect",
	"+25% art damage",
	"+25% art area and reach",
	"Unlock the advanced technique",
	"Unlock the ultimate (both branches required)"
]
const COSTS := [0, 1, 1, 2, 3]
const PAIRS := {
	"Fire+Frost": "Steam Fracture",
	"Fire+Lightning": "Plasma Surge",
	"Fire+Void": "Ash Eclipse",
	"Frost+Lightning": "Stormglass",
	"Frost+Void": "Frozen Rift",
	"Lightning+Void": "Singularity Arc"
}

var equipped: Array[String] = ["Fire", "Frost"]
var unlocked: Dictionary = {}
var points := 2
var locked := false

func _init():
	for art in ARTS:
		unlocked[art] = [true, false, false, false, false]

func can_unlock(art: String, node: int) -> bool:
	if not locked or not equipped.has(art) or not ARTS.has(art) or node < 1 or node > 4 or unlocked[art][node]:
		return false
	if points < COSTS[node]:
		return false
	match node:
		1, 2: return true
		3: return unlocked[art][1] or unlocked[art][2]
		4: return unlocked[art][1] and unlocked[art][2] and unlocked[art][3]
	return false

func unlock(art: String, node: int) -> bool:
	if not can_unlock(art, node):
		return false
	points -= COSTS[node]
	unlocked[art][node] = true
	return true

func equip(slot: int, art: String):
	if locked or slot < 0 or slot > 1 or not ARTS.has(art):
		return
	var other := 1 - slot
	if equipped[other] == art:
		equipped[other] = equipped[slot]
	equipped[slot] = art

func confirm_pair():
	locked = true

func pair_name() -> String:
	var names := equipped.duplicate()
	names.sort()
	return PAIRS.get("+".join(names), "Resonance")

func damage_scale(art: String) -> float:
	return 1.25 if unlocked[art][1] else 1.0

func range_scale(art: String) -> float:
	return 1.25 if unlocked[art][2] else 1.0


func combo_detail() -> String:
	var names := equipped.duplicate()
	names.sort()
	return COMBO_DETAILS.get("+".join(names), "")

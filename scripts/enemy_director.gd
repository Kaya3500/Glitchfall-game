extends RefCounted

# Costs represent pressure, independent of health.
const ROLES := {
	"crawler": {"cost": 1.0, "hp": 20.0, "speed": 70.0, "r": 8.0, "color": "ad62e0"},
	"rusher": {"cost": 2.0, "hp": 14.0, "speed": 90.0, "r": 7.0, "color": "ff9854"},
	"striker": {"cost": 3.0, "hp": 32.0, "speed": 82.0, "r": 10.0, "color": "ff527b"},
	"bulwark": {"cost": 4.0, "hp": 90.0, "speed": 42.0, "r": 14.0, "color": "779bf2"},
	"spitter": {"cost": 3.0, "hp": 24.0, "speed": 52.0, "r": 9.0, "color": "d6e85c"},
	"wraith": {"cost": 3.0, "hp": 22.0, "speed": 100.0, "r": 8.0, "color": "55dfdb"},
	"conductor": {"cost": 5.0, "hp": 38.0, "speed": 48.0, "r": 11.0, "color": "f2ce70"},
	"glitchling": {"cost": 0.5, "hp": 7.0, "speed": 78.0, "r": 5.0, "color": "e27cdb"},
	"elite": {"cost": 6.0, "hp": 110.0, "speed": 82.0, "r": 13.0, "color": "ffdc83"}
}
const PACKS := {
	"Rush Pack": ["rusher", "glitchling", "glitchling"],
	"Fortress": ["bulwark", "spitter"],
	"Ambush": ["wraith", "striker"],
	"Tempo Rush": ["conductor", "rusher", "striker"]
}
var credit := 3.0
var event_timer := 0.0
var event_name := ""
var pending: Array = []
var spawn_delay := 0.0

func reset():
	credit = 3.0
	event_timer = 0.0
	event_name = ""
	pending.clear()
	spawn_delay = 0.0

func tick(delta: float, elapsed: float, floor_num: int, population: Array, rushing: bool) -> String:
	var stage := maxi(0, int(elapsed / 45.0) + floor_num - 1)
	var cap := minf(32.0, 7.0 + stage * 3.0)
	var pressure := 0.0
	var ranged := 0
	var chargers := 0
	var support := 0
	for e in population:
		var role: String = e.get("role", "crawler")
		pressure += float(ROLES.get(role, {}).get("cost", 1.0))
		if role == "spitter": ranged += 1
		if role in ["rusher", "striker", "elite"]: chargers += 1
		if role == "conductor": support += 1
	credit = minf(10.0, credit + delta * minf(5.0, 1.8 + stage * 0.45) * (1.6 if rushing else 1.0))
	event_timer -= delta
	spawn_delay -= delta
	if population.size() >= 100 or spawn_delay > 0.0:
		return ""
	if pending.is_empty() and stage >= 1 and event_timer <= 0.0:
		if rushing:
			event_name = "Rush Pack"
		elif stage >= 4 and support == 0:
			event_name = "Tempo Rush"
		else:
			event_name = ["Rush Pack", "Fortress", "Ambush"].pick_random()
		if stage < 2 and event_name in ["Fortress", "Ambush"]:
			event_name = "Rush Pack"
		pending = PACKS[event_name].duplicate()
		if rushing:
			pending.append_array(["glitchling", "glitchling"])
		event_timer = 10.0
	var choices: Array = ["crawler", "crawler"]
	if stage >= 1: choices.append_array(["rusher", "glitchling"])
	if stage >= 2: choices.append_array(["striker", "spitter", "bulwark"])
	if stage >= 3: choices.append("wraith")
	if stage >= 4 and support == 0: choices.append_array(["conductor", "elite"])
	var role: String = pending[0] if not pending.is_empty() else choices.pick_random()
	if role == "spitter" and ranged >= 2 or role in ["rusher", "striker", "elite"] and chargers >= 3 or role == "conductor" and support >= 1:
		pending.clear()
		return ""
	var cost: float = ROLES[role].cost
	if cost > credit or pressure + cost > cap:
		return ""
	credit -= cost
	if not pending.is_empty(): pending.pop_front()
	spawn_delay = 0.22 if rushing else 0.38
	return role

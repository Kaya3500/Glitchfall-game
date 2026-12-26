extends CanvasLayer

var player: Node2D
var enemies: Node2D
var weapon: Node2D
var sword
var level := 1
var need := 5
var owned := {}
var choices: Array = []
var box := VBoxContainer.new()

const UPGRADES := {
	"Lightning": "Lightning edge: chain hits to nearby enemies",
	"Fire": "Flame edge: burn enemies over time",
	"Bleed": "Bleeding edge: cause lasting damage",
	"Frost": "Frost edge: slow enemies on hit",
	"Blade": "Sharper blade: +4 damage",
	"Capacitor": "Capacitor: +8% attack speed",
	"Boots": "Boots: +7% move speed",
	"Collector": "Collector: +25% pickup range, +10% XP",
	"Reach": "Long reach: +12% slash range",
	"Rift": "Rift Step: +35 range",
	"Nova": "Crescent Nova: +18 radius",
	"Rhythm": "Sword rhythm: +0.08s combo window",
}

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	box.position = Vector2(170, 90)
	box.custom_minimum_size = Vector2(300, 0)
	add_child(box)

func _process(_delta):
	if enemies.chest_taken:
		enemies.chest_taken = false
		open_chest()
	if choices.is_empty() and enemies.xp >= need:
		enemies.xp -= need
		need = int(need * 1.3) + 2
		level += 1
		sword.attack_speed = minf(1.8, sword.attack_speed + 0.05)
		offer()

func available() -> Array:
	var keys = UPGRADES.keys().filter(func(k): return owned.get(k, 0) < 5)
	keys.shuffle()
	return keys.slice(0, 3)

func offer():
	choices = available()
	if choices.is_empty():
		return
	get_tree().paused = true
	box.position = (get_viewport().get_visible_rect().size - Vector2(300, 110)) / 2.0
	for i in choices.size():
		var button = Button.new()
		button.text = "%d. %s (Lv %d)" % [i + 1, UPGRADES[choices[i]], owned.get(choices[i], 0) + 1]
		button.pressed.connect(pick.bind(i))
		box.add_child(button)

func apply(id):
	owned[id] = owned.get(id, 0) + 1
	match id:
		"Lightning", "Fire", "Bleed", "Frost": sword.enchants[id] += 1
		"Blade": weapon.data.damage += 4.0
		"Capacitor": weapon.data.cooldown /= 1.08
		"Boots": player.speed += 15.4
		"Collector":
			enemies.magnet += 18.75
			enemies.xp_gain += 0.1
		"Reach": weapon.data.reach *= 1.12
		"Rift": sword.rift_distance += 35.0
		"Nova": sword.nova_radius += 18.0
		"Rhythm": sword.combo_window += 0.08

func open_chest():
	for i in 3:
		var options = available()
		if not options.is_empty():
			apply(options[0])

func pick(i):
	apply(choices[i])
	for child in box.get_children():
		child.queue_free()
	choices = []
	get_tree().paused = false

func _unhandled_key_input(event):
	if not event.pressed or event.echo:
		return
	if choices.is_empty():
		if event.physical_keycode == KEY_L:
			enemies.xp = need
		elif event.physical_keycode == KEY_G:
			enemies.time = 179.0
	elif event.physical_keycode >= KEY_1 and event.physical_keycode < KEY_1 + choices.size():
		pick(event.physical_keycode - KEY_1)

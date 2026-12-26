extends CanvasLayer

var tree
var overlay := ColorRect.new()
var columns: Array[VBoxContainer] = []
var heading := Label.new()
var combo := Label.new()
var confirm := Button.new()
var footer := Label.new()
var opened := false

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 8
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color("100d1bef")
	add_child(overlay)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right"]:
		margin.add_theme_constant_override(side, 24)
	for side in ["margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 12)
	overlay.add_child(margin)
	var layout := VBoxContainer.new()
	margin.add_child(layout)
	heading.add_theme_font_size_override("font_size", 17)
	heading.add_theme_color_override("font_color", Color("71e6e1"))
	layout.add_child(heading)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 16)
	layout.add_child(row)
	for i in 2:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		columns.append(col)
	combo.add_theme_color_override("font_color", Color("ffe16a"))
	combo.add_theme_font_size_override("font_size", 11)
	layout.add_child(combo)
	confirm.text = "Confirm pair and start run"
	confirm.pressed.connect(confirm_pair)
	layout.add_child(confirm)
	footer.text = "Q / E  Art     Z / X  Ultimate     C  Resonance     K / Esc  Close"
	footer.add_theme_font_size_override("font_size", 11)
	layout.add_child(footer)
	overlay.visible = false

func make_node(art: String, node: int) -> Button:
	var button := Button.new()
	var done: bool = tree.unlocked[art][node]
	var title: String = tree.NODES[node]
	if node == 3:
		title = tree.ARTS[art].tech
	elif node == 4:
		title = tree.ARTS[art].ult
	button.text = "%s %s%s" % ["✓" if done else "◇", title, "" if done else " · %d SP" % tree.COSTS[node]]
	button.tooltip_text = tree.DESCRIPTIONS[node]
	button.disabled = done or not tree.can_unlock(art, node)
	button.pressed.connect(buy.bind(art, node))
	return button

func refresh():
	heading.text = "SWORD ARTS     /     Skill points %d" % tree.points if tree.locked else "CHOOSE TWO ARTS     /     Locked for this run"
	confirm.visible = not tree.locked
	footer.text = "Choose one art per sword. Confirming locks both for the run." if not tree.locked else "Q / E  Art     Z / X  Ultimate     C  Resonance     K / Esc  Close"
	for slot in 2:
		var col := columns[slot]
		for child in col.get_children():
			col.remove_child(child)
			child.queue_free()
		var art: String = tree.equipped[slot]
		var title := Label.new()
		title.text = "SWORD %s" % ["I", "II"][slot]
		title.add_theme_color_override("font_color", Color(tree.ARTS[art].color))
		col.add_child(title)
		var select := OptionButton.new()
		for name in tree.ARTS:
			select.add_item(name)
		select.disabled = tree.locked
		select.select(tree.ARTS.keys().find(art))
		select.item_selected.connect(func(index): change_art(slot, tree.ARTS.keys()[index]))
		col.add_child(select)
		var base := Label.new()
		base.text = "✓ %s" % tree.ARTS[art].base
		base.tooltip_text = tree.ART_DETAILS[art]
		base.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(base)
		var branches := HBoxContainer.new()
		col.add_child(branches)
		for node in [1, 2]:
			var button := make_node(art, node)
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			branches.add_child(button)
		var links := Label.new()
		links.text = "╲                 ╱"
		links.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(links)
		col.add_child(make_node(art, 3))
		col.add_child(make_node(art, 4))
		var desc := Label.new()
		desc.text = "+25% damage / +25% range\nEither branch opens technique. Both open ultimate."
		desc.add_theme_font_size_override("font_size", 10)
		col.add_child(desc)
	combo.text = "C  /  %s   ·   50 gauge   |   %s" % [tree.pair_name(), tree.combo_detail()]

func change_art(slot: int, art: String):
	tree.equip(slot, art)
	refresh()

func buy(art: String, node: int):
	tree.unlock(art, node)
	refresh()

func confirm_pair():
	tree.confirm_pair()
	set_open(false)

func set_open(value: bool):
	if not value and not tree.locked:
		return
	opened = value
	overlay.visible = value
	if value:
		refresh()
	get_tree().paused = value

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_K or (opened and event.physical_keycode == KEY_ESCAPE):
			if (opened and tree.locked) or (not opened and not get_tree().paused):
				set_open(not opened)
				get_viewport().set_input_as_handled()

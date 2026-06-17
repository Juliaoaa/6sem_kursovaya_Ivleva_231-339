extends Node2D

var selected_tube = null
var is_animating = false

var solved_tubes = 0
var total_color_tubes = 0
var active_tubes = []

var tube_scene = preload("res://tube.tscn")

var RED = Color("ff3385")
var BLUE = Color("00d0ff")
var GREEN = Color("00ea8d")
var YELLOW = Color("ffce00")

func _ready():
	load_current_level()
	arrange_tubes()

func load_current_level():
	var level_data = []
	
	if Global.current_level == 1:
		total_color_tubes = 2
		level_data = [
			[RED, BLUE, RED, BLUE],
			[BLUE, RED, BLUE, RED],
			[]
		]
	elif Global.current_level == 2:
		total_color_tubes = 3
		level_data = [
			[GREEN, RED, BLUE, RED],
			[RED, GREEN, GREEN, BLUE],
			[BLUE, BLUE, RED, GREEN],
			[], []
		]
	elif Global.current_level == 3:
		total_color_tubes = 4
		level_data = [
			[GREEN, YELLOW, BLUE, RED],
			[RED, GREEN, YELLOW, BLUE],
			[BLUE, RED, GREEN, YELLOW],
			[YELLOW, BLUE, RED, GREEN],
			[], []
		]
		
	for colors in level_data:
		var new_tube = tube_scene.instantiate()
		add_child(new_tube)
		active_tubes.append(new_tube)
		
		setup_tube(new_tube, colors)
		new_tube.tube_clicked.connect(_on_tube_tube_clicked)

func arrange_tubes():
	var target_scale = Vector2(0.65, 0.65)
	var columns = 3 if active_tubes.size() > 3 else active_tubes.size()
	
	var start_x = 200 if active_tubes.size() > 3 else 250
	var start_y = 40 if active_tubes.size() > 3 else 200
	var spacing_x = 200
	var spacing_y = 300
	
	for i in range(active_tubes.size()):
		var t = active_tubes[i]
		t.scale = target_scale
		var row = i / columns
		var col = i % columns
		t.global_position = Vector2(start_x + (col * spacing_x), start_y + (row * spacing_y))

func setup_tube(tube_node, colors):
	if not tube_node: return
	var liquids = tube_node.get_node("Liquids").get_children()
	
	var w = 82
	var h = 84
	var start_x = 212
	var bottom_y = 375
	
	for i in range(liquids.size()):
		liquids[i].visible = false
		liquids[i].size = Vector2(w, h)
		liquids[i].position = Vector2(start_x, bottom_y - (i * h))
	
	for i in range(colors.size()):
		liquids[i].color = colors[i]
		liquids[i].visible = true

func get_top_liquids_group(tube_node):
	var liquids = tube_node.get_node("Liquids").get_children()
	var group = []
	var top_color = null
	
	for i in range(liquids.size() - 1, -1, -1):
		var l = liquids[i]
		if l.visible:
			if top_color == null:
				top_color = l.color
				group.append(l)
			elif l.color == top_color:
				group.append(l)
			else:
				break
	return group

func get_empty_slots(tube_node):
	var liquids = tube_node.get_node("Liquids").get_children()
	var empties = []
	for i in range(liquids.size()):
		if not liquids[i].visible:
			empties.append(liquids[i])
	return empties

func _on_tube_tube_clicked(tube_node):
	if is_animating: return

	if selected_tube == null:
		if get_top_liquids_group(tube_node).size() == 0: return
		
		selected_tube = tube_node
		selected_tube.modulate = Color(1, 1, 1, 0.5)
		selected_tube.z_index = 10
	else:
		if selected_tube == tube_node:
			selected_tube.modulate = Color(1, 1, 1, 1)
			selected_tube = null
			return

		var source_group = get_top_liquids_group(selected_tube)
		var target_empties = get_empty_slots(tube_node)
		var target_top_group = get_top_liquids_group(tube_node)

		var can_pour = false
		
		if target_empties.size() > 0:
			if target_top_group.size() == 0:
				can_pour = true
			elif target_top_group[0].color == source_group[0].color:
				can_pour = true
		
		if can_pour:
			var amount = min(source_group.size(), target_empties.size())
			start_multi_pour_animation(tube_node, source_group, target_empties, amount)
		else:
			selected_tube.modulate = Color(1, 1, 1, 1)
			selected_tube.z_index = 0
			selected_tube = null

func start_multi_pour_animation(tube_node, source_group, target_empties, amount):
	is_animating = true
	if has_node("AudioPour"): $AudioPour.play()
	
	var start_pos = selected_tube.global_position
	var pour_pos = tube_node.global_position + Vector2(0, -110)
	var tilt = 45.0 if tube_node.global_position.x < selected_tube.global_position.x else -45.0
	
	var tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(selected_tube, "global_position", pour_pos, 0.3)
	tween.tween_property(selected_tube, "rotation_degrees", tilt, 0.2)
	
	var pour_color = source_group[0].color
	
	for i in range(amount):
		var s_liq = source_group[i]
		var t_empty = target_empties[i]
		
		t_empty.color = pour_color
		t_empty.scale = Vector2(1, 0)
		t_empty.visible = true
		
		tween.parallel().tween_property(s_liq, "scale", Vector2(1, 0), 0.4)
		tween.parallel().tween_property(t_empty, "scale", Vector2(1, 1), 0.4)
	
	tween.tween_property(selected_tube, "rotation_degrees", 0.0, 0.2)
	tween.tween_property(selected_tube, "global_position", start_pos, 0.3)
	
	tween.tween_callback(func():
		if not is_instance_valid(selected_tube): return
		
		for i in range(amount):
			if is_instance_valid(source_group[i]):
				source_group[i].hide()
				source_group[i].scale = Vector2(1, 1)
			
		selected_tube.z_index = 0
		selected_tube.modulate = Color(1, 1, 1, 1)
		selected_tube = null
		is_animating = false
		
		if is_instance_valid(tube_node) and tube_node.check_if_solved():
			if has_node("AudioWin"): $AudioWin.play()
			check_total_victory()
	)

func check_total_victory():
	var count = 0
	for child in active_tubes:
		if child.is_locked:
			count += 1
			
	if count == total_color_tubes:
		print("УРОВЕНЬ ПРОЙДЕН!")
		
		if has_node("AudioBGM"):
			$AudioBGM.stop()
		
		if has_node("AudioLevelWin"):
			$AudioLevelWin.play()
		
		if has_node("WinMenu"):
			$WinMenu.visible = true
			
		if has_node("UI/WinLabel"):
			$UI/WinLabel.visible = false

func _on_restart_button_pressed():
	get_tree().paused = true
	$PauseMenu.visible = true

func _on_resume_button_pressed():
	get_tree().paused = false
	$PauseMenu.visible = false

func _on_restart_button_menu_pressed():
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_exit_button_pressed():
	get_tree().paused = false
	get_tree().change_scene_to_file("res://menu.tscn")

func _on_play_again_button_pressed():
	get_tree().reload_current_scene()

func _on_next_level_button_pressed():
	Global.current_level += 1
	
	if Global.current_level > 3:
		print("Игра пройдена! Возвращаемся в главное меню.")
		Global.current_level = 1
		get_tree().change_scene_to_file("res://menu.tscn")
	else:
		get_tree().reload_current_scene()

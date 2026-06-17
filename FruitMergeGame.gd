extends Node2D

var fruit_scene = preload("res://Fruit.tscn")

var preview_textures = [
	preload("res://1.png"), preload("res://2.png"), preload("res://3.png"), 
	preload("res://4.png"), preload("res://5.png"), preload("res://6.png"),
	preload("res://7.png"), preload("res://8.png"), preload("res://9.png"),
	preload("res://10.png"), preload("res://11.png")  
]

var preview_scales = [
	Vector2(0.6, 0.6), Vector2(0.6, 0.6), Vector2(0.7, 0.7),
	Vector2(0.6, 0.6), Vector2(0.6, 0.6), Vector2(0.6, 0.6),
	Vector2(0.5, 0.5), Vector2(0.45, 0.45), Vector2(0.4, 0.4),
	Vector2(0.4, 0.4), Vector2(0.45, 0.45)
]

@onready var preview_sprite = $PreviewSprite
@onready var game_over_screen = $GameOverScreen

@onready var merge_sound = $MergeSound
@onready var game_over_sound = $GameOverSound
@onready var effect_sound = $EffectSound


@export var score_label: Label
@export var high_score_label: Label
@export var coins_label: Label
@export var upgrade_button: TextureButton 
@export var shake_button: TextureButton  
@export var explode_button: TextureButton
@export var pause_button: TextureButton
@export var pause_menu: Control
@export var resume_button: Button
@export var restart_button: Button
@export var quit_button: Button

var can_drop = true
var current_preview_level = 0

var score = 0
var high_score = 0
var coins = 0
var last_coin_score = 0
var is_game_over = false
var is_upgrade_mode = false

var save_path = "user://highscore.save"
var danger_line_y = 230.0 
var game_over_timer = 0.0 

var left_wall_x = 350.0 
var right_wall_x = 855.0

func _ready():
	load_high_score()
	_update_ui()
	spawn_new_preview()
	
	
	if upgrade_button: upgrade_button.pressed.connect(_on_upgrade_pressed)
	if shake_button: shake_button.pressed.connect(_on_shake_pressed)
	if explode_button: explode_button.pressed.connect(_on_explode_pressed)
	
	if pause_button: pause_button.pressed.connect(_on_pause_pressed)
	if resume_button: resume_button.pressed.connect(_on_resume_pressed)
	if restart_button: restart_button.pressed.connect(_on_restart_pressed)
	if quit_button: quit_button.pressed.connect(_on_quit_pressed)
	
	get_tree().paused = false
	if pause_menu: pause_menu.visible = false

func _process(delta):
	if is_game_over: return
	
	if can_drop:
		var mouse_x = get_global_mouse_position().x
		var clamped_x = clamp(mouse_x, left_wall_x, right_wall_x)
		preview_sprite.global_position = Vector2(clamped_x, 100)
		
	var fruit_in_danger = false
	for fruit in _get_all_fruits():
		if fruit.global_position.y < danger_line_y and fruit.linear_velocity.length() < 10.0:
			fruit_in_danger = true
			break
			
	if fruit_in_danger:
		game_over_timer += delta
		if game_over_timer >= 2.0: 
			trigger_game_over()
	else:
		game_over_timer = 0.0


func _unhandled_input(event):
	if is_game_over or get_tree().paused: return 
	
	# Ловим и клик мыши (для компа), и касание пальцем (для телефона)
	var is_click = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	var is_touch = event is InputEventScreenTouch and event.pressed
	
	if is_click or is_touch:
		if is_upgrade_mode:
			await get_tree().create_timer(0.1).timeout
			is_upgrade_mode = false
			_update_ui()
			return
			
		if can_drop:
			var tap_x = get_global_mouse_position().x
			var clamped_x = clamp(tap_x, left_wall_x, right_wall_x)
			preview_sprite.global_position = Vector2(clamped_x, 100)
			
			drop_fruit()

func drop_fruit():
	can_drop = false
	preview_sprite.visible = false 
	
	var new_fruit = fruit_scene.instantiate()
	new_fruit.global_position = preview_sprite.global_position
	add_child(new_fruit)
	new_fruit.set_fruit_level(current_preview_level)
	
	await get_tree().create_timer(1.0).timeout
	if not is_game_over: spawn_new_preview()

func spawn_new_preview():
	current_preview_level = randi() % 3
	preview_sprite.texture = preview_textures[current_preview_level]
	preview_sprite.scale = preview_scales[current_preview_level]
	preview_sprite.modulate.a = 0.6
	preview_sprite.visible = true
	can_drop = true

func spawn_merged_fruit(new_level: int, spawn_pos: Vector2):
	if is_game_over: return
	if merge_sound: merge_sound.play()
	var new_fruit = fruit_scene.instantiate()
	new_fruit.global_position = spawn_pos
	call_deferred("add_child", new_fruit)
	new_fruit.call_deferred("set_fruit_level", new_level)
	
	score += new_level * 10 
	
	if score > high_score:
		high_score = score
		
	while score - last_coin_score >= 100:
		last_coin_score += 100
		coins += 1
	_update_ui()

func _update_ui():
	if is_upgrade_mode:
		if score_label: score_label.text = "Выбери\n" + "фрукт\n"
	else:
		if score_label: score_label.text = "СЧЕТ:\n" + str(score)
		
	if high_score_label: high_score_label.text = str(high_score)
	if coins_label: coins_label.text = str(coins)

func load_high_score():
	if FileAccess.file_exists(save_path):
		var file = FileAccess.open(save_path, FileAccess.READ)
		high_score = file.get_32()

func save_high_score():
	var file = FileAccess.open(save_path, FileAccess.WRITE)
	file.store_32(high_score)

func _on_pause_pressed():
	if is_game_over: return
	get_tree().paused = true
	if pause_menu: pause_menu.visible = true
	if preview_sprite: preview_sprite.visible = false 
	for fruit in _get_all_fruits():
		fruit.visible = false

func _on_resume_pressed():
	get_tree().paused = false
	if pause_menu: pause_menu.visible = false
	if preview_sprite and can_drop: preview_sprite.visible = true 
	for fruit in _get_all_fruits():
		fruit.visible = true

func _on_restart_pressed():
	get_tree().paused = false
	save_high_score()
	get_tree().reload_current_scene()

func _on_quit_pressed():
	save_high_score()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://main_menu.tscn")

func _get_all_fruits() -> Array:
	var fruits = []
	for child in get_children():
		if child is Fruit:
			fruits.append(child)
	return fruits

func _on_upgrade_pressed():
	if coins >= 1 and not is_upgrade_mode:
		is_upgrade_mode = true
		_update_ui()

func upgrade_specific_fruit(clicked_fruit: Fruit):
	if is_upgrade_mode and coins >= 1:
		if clicked_fruit.level < clicked_fruit.textures.size() - 1:
			coins -= 1
			clicked_fruit.set_fruit_level(clicked_fruit.level + 1)
			is_upgrade_mode = false
			_update_ui()

func _on_shake_pressed():
	if coins >= 1 and not is_upgrade_mode:
		coins -= 1
		_update_ui()
		if effect_sound: effect_sound.play()
		for fruit in _get_all_fruits():
			var shake_force = Vector2(randf_range(-150, 150), randf_range(-200, -350))
			fruit.apply_impulse(shake_force)

func _on_explode_pressed():
	if coins >= 1 and not is_upgrade_mode:
		var fruits = _get_all_fruits()
		if effect_sound: effect_sound.play()
		if fruits.size() > 0:
			coins -= 1
			_update_ui()
			if effect_sound: effect_sound.play()
			fruits.shuffle()
			var to_destroy = min(3, fruits.size())
			for i in range(to_destroy):
				fruits[i].queue_free()


func trigger_game_over():
	is_game_over = true
	if game_over_sound: game_over_sound.play()
	can_drop = false
	is_upgrade_mode = false
	preview_sprite.visible = false
	save_high_score()
	if game_over_screen: 
		game_over_screen.visible = true
	
	get_tree().paused = true 


func _on_retry_button_pressed():
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_exit_button_pressed():
	save_high_score()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://main_menu.tscn")

extends Node2D

@export var block_scene: PackedScene 
@onready var drop_sound = $DropSound
@onready var game_over_sound = $GameOverSound
@onready var crane = $Crane
@onready var camera = $Camera2D
@onready var blocks_container = $BlocksContainer
@onready var game_over_screen = $UI/GameOverScreen

@onready var label_floors = $UI/ScoreLabel 
@onready var label_height = $UI/ScoreLabel2 
@onready var label_record = $UI/ScoreLabel3 

var crane_speed = 400.0
var crane_direction = 1
const SAVE_PATH = "user://tower_record.save"

var left_wall = 0.0
var right_wall = 0.0
var target_camera_y = 0.0
var start_ground_y = 600.0 
var is_game_over = false

var current_block_width = 0.0 
var current_highest_y = 0.0 
var max_floors_record = 0 

func _ready():
	load_record()
	var screen_size = get_viewport_rect().size
	left_wall = 280
	right_wall = 900
	
	target_camera_y = screen_size.y / 2
	camera.global_position = Vector2(screen_size.x / 2, target_camera_y)
	crane.global_position = Vector2(screen_size.x / 2, 200)
	start_ground_y = screen_size.y - 50 
	current_highest_y = start_ground_y
	
	if block_scene:
		var dummy = block_scene.instantiate()
		current_block_width = dummy.get_node("Sprite2D").texture.get_size().x
		dummy.queue_free()
		
	update_all_stats()

func _process(delta):
	if is_game_over: return

	var screen_size = get_viewport_rect().size

	crane.global_position.x += crane_speed * crane_direction * delta
	if crane.global_position.x > right_wall:
		crane_direction = -1
		crane.global_position.x = right_wall
	elif crane.global_position.x < left_wall:
		crane_direction = 1
		crane.global_position.x = left_wall

	current_highest_y = start_ground_y
	var child_count = blocks_container.get_child_count()

	for i in range(child_count):
		var block = blocks_container.get_child(i)

		if block.global_position.y > start_ground_y + 100:
			trigger_game_over()
			return

		if i == 0:
			if block.global_position.y < start_ground_y - 200:
				continue
		else:
			var prev_block = blocks_container.get_child(i - 1)
			
			if block.global_position.y >= prev_block.global_position.y - 10:
				trigger_game_over()
				return

			if block.global_position.y < prev_block.global_position.y - 200:
				continue

			if block.linear_velocity.length() < 10.0 and not block.is_sliced:
				block.is_sliced = true
				
				var diff_x = block.global_position.x - prev_block.global_position.x
				
				if abs(diff_x) > 5.0:
					var new_width = current_block_width - abs(diff_x)
					
					if new_width <= 15.0:
						trigger_game_over()
						return
						
					current_block_width = new_width 
					
					block.global_position.x = prev_block.global_position.x + (diff_x / 2.0)
					block.set_width(current_block_width) 
					
					block.linear_velocity = Vector2.ZERO
					block.angular_velocity = 0.0
				else:
					block.global_position.x = prev_block.global_position.x
					block.linear_velocity = Vector2.ZERO
					block.angular_velocity = 0.0

		if block is RigidBody2D and block.linear_velocity.length() > 10.0:
			continue

		if block.global_position.y < current_highest_y:
			current_highest_y = block.global_position.y

	var new_camera_target = current_highest_y + (screen_size.y / 2) - 400
	if new_camera_target < target_camera_y:
		target_camera_y = new_camera_target

	camera.global_position.y = lerp(camera.global_position.y, target_camera_y, 1.0 * delta)
	crane.global_position.y = camera.global_position.y - (screen_size.y / 2) + 200
	
	update_all_stats()

func _unhandled_input(event):
	if is_game_over: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		drop_block()

func drop_block():
	if not block_scene: return
	var new_block = block_scene.instantiate()
	new_block.global_position = $Crane/Marker2D.global_position
	
	if current_block_width > 0:
		new_block.set_width(current_block_width)
		
	blocks_container.add_child(new_block)
	
	update_all_stats()
	drop_sound.play()

func trigger_game_over():
	if is_game_over: return 
	
	is_game_over = true
	update_all_stats()
	
	game_over_sound.play()
	game_over_screen.show()

func update_all_stats():
	var floors_score = blocks_container.get_child_count()
	
	if floors_score > max_floors_record:
		max_floors_record = floors_score
		save_record()
		
	label_floors.text = str(floors_score)
	label_record.text = str(max_floors_record)
	
	var tower_height_px = start_ground_y - current_highest_y
	label_height.text = "%0.1fм" % (tower_height_px / 100.0)

func _on_exit_button_pressed() -> void:
	get_tree().change_scene_to_file("res://main_menu.tscn")
	
func load_record():
	if FileAccess.file_exists(SAVE_PATH):
		var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
		max_floors_record = file.get_32()
		file.close()
	else:
		max_floors_record = 0

func save_record():
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	file.store_32(max_floors_record)
	file.close()

func _on_restart_button_pressed():
	get_tree().reload_current_scene()

func _on_menu_button_pressed():
	get_tree().change_scene_to_file("res://main_menu.tscn")
